// ransomware_protection_check.go
//
// Demonstration Artifact: Ransomware Protection Check
// ---------------------------------------------------
// This tool simulates a basic ransomware protection check by scanning a backup
// repository and flagging files that appear writable (i.e., not adequately
// protected via read-only or immutable-like permissions).
//
// NOTE: This is a portfolio demonstration artifact only.
// It is not production-ready security software.

package main

import (
	"flag"
	"fmt"
	"os"
	"path/filepath"
)

var (
	targetDir string
	verbose   bool
)

// -------------------- Logging Helpers --------------------

func logInfo(format string, args ...interface{}) {
	if verbose {
		fmt.Fprintf(os.Stderr, "[INFO] "+format+"\n", args...)
	}
}

func logWarning(format string, args ...interface{}) {
	fmt.Fprintf(os.Stderr, "[WARNING] "+format+"\n", args...)
}

func fatalError(format string, args ...interface{}) {
	fmt.Fprintf(os.Stderr, "[ERROR] "+format+"\n", args...)
	os.Exit(1)
}

// -------------------- Core Logic --------------------

// isWritable checks whether a file mode indicates that the file is writable by
// owner, group, or others. If any write bit is set, the file is considered
// unprotected for this demonstration.
func isWritable(mode os.FileMode) bool {
	return mode.Perm()&0222 != 0
}

// scanDirectory walks the directory tree and returns a list of unprotected files.
func scanDirectory(root string) ([]string, error) {
	var unprotected []string

	err := filepath.WalkDir(root, func(path string, d os.DirEntry, err error) error {
		if err != nil {
			logWarning("Skipping path due to error: %s (%v)", path, err)
			return nil
		}

		// Skip symbolic links for safety and predictability
		if d.Type()&os.ModeSymlink != 0 {
			logInfo("Skipping symbolic link: %s", path)
			return nil
		}

		if d.IsDir() {
			return nil
		}

		info, err := d.Info()
		if err != nil {
			logWarning("Unable to stat file: %s (%v)", path, err)
			return nil
		}

		if !info.Mode().IsRegular() {
			return nil
		}

		if isWritable(info.Mode()) {
			unprotected = append(unprotected, path)
			logInfo("Writable (unprotected) file detected: %s", path)
		}

		return nil
	})

	if err != nil {
		return nil, err
	}

	return unprotected, nil
}

// -------------------- Entry Point --------------------

func main() {
	flag.StringVar(&targetDir, "directory", "", "Path to the backup repository directory to scan")
	flag.BoolVar(&verbose, "verbose", false, "Enable verbose output")
	flag.Parse()

	if targetDir == "" {
		fatalError("Missing required -directory argument")
	}

	absDir, err := filepath.Abs(targetDir)
	if err != nil {
		fatalError("Failed to resolve directory path: %v", err)
	}

	info, err := os.Stat(absDir)
	if err != nil {
		fatalError("Cannot access directory: %v", err)
	}

	if !info.IsDir() {
		fatalError("Provided path is not a directory: %s", absDir)
	}

	logInfo("Starting ransomware protection check on directory: %s", absDir)

	unprotectedFiles, err := scanDirectory(absDir)
	if err != nil {
		fatalError("Directory scan failed: %v", err)
	}

	if len(unprotectedFiles) == 0 {
		logInfo("Scan completed: no unprotected files found")
		return
	}

	for _, file := range unprotectedFiles {
		fmt.Println(file)
	}

	logInfo("Scan completed: %d unprotected file(s) detected", len(unprotectedFiles))
}
