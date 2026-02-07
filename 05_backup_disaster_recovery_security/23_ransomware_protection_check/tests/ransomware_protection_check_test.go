package main

import (
	"bytes"
	"flag"
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// Helper to capture stdout/stderr for testing main
func captureOutput(f func()) (string, string) {
	oldStdout := os.Stdout
	oldStderr := os.Stderr
	rOut, wOut, _ := os.Pipe()
	rErr, wErr, _ := os.Pipe()
	os.Stdout = wOut
	os.Stderr = wErr

	f()

	wOut.Close()
	wErr.Close()
	os.Stdout = oldStdout
	os.Stderr = oldStderr

	outBytes, _ := ioutil.ReadAll(rOut)
	errBytes, _ := ioutil.ReadAll(rErr)
	return strings.TrimSpace(string(outBytes)), strings.TrimSpace(string(errBytes))
}

// Mock os.Exit to prevent actual program exit during tests
var exitStatus int
var osExit = func(code int) {
	exitStatus = code
	panic("os.Exit called")
}

func TestMain(m *testing.M) {
	// Temporarily replace os.Exit for tests
	oldOsExit := os.Exit
	os.Exit = osExit
	defer func() { os.Exit = oldOsExit }()

	// Run tests
	code := m.Run()

	// Restore original os.Exit after tests
	os.Exit = oldOsExit
	os.Exit(code)
}

// Test isWritable function
func TestIsWritable(t *testing.T) {
	tests := []struct {
		mode     os.FileMode
		expected bool
	}{
		// Writable by owner, group, or others
		{0o755, true}, // owner writable
		{0o664, true}, // group writable
		{0o646, true}, // others writable
		{0o777, true}, // all writable
		// Read-only
		{0o444, false}, // all read-only
		{0o555, false}, // all readable/executable, none writable
		{0o000, false}, // no permissions
	}

	for _, test := range tests {
		t.Run(fmt.Sprintf("Mode_%o", test.mode), func(t *testing.T) {
			mockInfo := &mockFileInfo{mode: test.mode} // Use mockFileInfo for consistent testing
			if isWritable(mockInfo.mode) != test.expected {
				t.Errorf("isWritable(%o) = %t; expected %t", test.mode, isWritable(mockInfo.mode), test.expected)
			}
		})
	}
}

// Test scanDirectory function
func TestScanDirectory(t *testing.T) {
	// Create a temporary directory structure for testing
	tmpDir, err := ioutil.TempDir("", "test_backup_repo")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	// Create test files and directories with various permissions
	// Unprotected (writable)
	ioutil.WriteFile(filepath.Join(tmpDir, "unprotected_file.txt"), []byte("test"), 0777)
	ioutil.WriteFile(filepath.Join(tmpDir, "another_unprotected.txt"), []byte("test"), 0666)

	// Protected (read-only)
	ioutil.WriteFile(filepath.Join(tmpDir, "protected_file.txt"), []byte("test"), 0444)
	ioutil.WriteFile(filepath.Join(tmpDir, "another_protected.txt"), []byte("test"), 0555)

	// Subdirectory with files
	subDir := filepath.Join(tmpDir, "subdir")
	os.Mkdir(subDir, 0755)
	ioutil.WriteFile(filepath.Join(subDir, "unprotected_subdir_file.txt"), []byte("test"), 0777)
	ioutil.WriteFile(filepath.Join(subDir, "protected_subdir_file.txt"), []byte("test"), 0444)

	// Symbolic link (should be skipped)
	symlinkTarget := filepath.Join(tmpDir, "protected_file.txt")
	symlink := filepath.Join(tmpDir, "symlink_to_protected.txt")
	os.Symlink(symlinkTarget, symlink)

	// Test 1: Scan directory with mixed files
	unprotected, err := scanDirectory(tmpDir)
	if err != nil {
		t.Fatalf("scanDirectory failed: %v", err)
	}

	expectedUnprotected := []string{
		filepath.Join(tmpDir, "unprotected_file.txt"),
		filepath.Join(tmpDir, "another_unprotected.txt"),
		filepath.Join(tmpDir, "subdir", "unprotected_subdir_file.txt"),
	}

	if len(unprotected) != len(expectedUnprotected) {
		t.Errorf("Expected %d unprotected files, got %d. Found: %v", len(expectedUnprotected), len(unprotected), unprotected)
	}
	for _, expected := range expectedUnprotected {
		found := false
		for _, u := range unprotected {
			if u == expected {
				found = true
				break
			}
		}
		if !found {
			t.Errorf("Expected to find unprotected file '%s', but it was not in %v", expected, unprotected)
		}
	}

	// Test 2: Scan empty directory
	emptyDir, _ := ioutil.TempDir("", "empty_repo")
	defer os.RemoveAll(emptyDir)
	unprotectedEmpty, err := scanDirectory(emptyDir)
	if err != nil {
		t.Fatalf("scanDirectory failed for empty dir: %v", err)
	}
	if len(unprotectedEmpty) != 0 {
		t.Errorf("Expected 0 unprotected files in empty dir, got %d", len(unprotectedEmpty))
	}

	// Test 3: Non-existent directory
	_, err = scanDirectory("non_existent_dir")
	if err == nil {
		t.Error("Expected error for non-existent directory, got nil")
	}
}

// Test main function
func TestMainFunc(t *testing.T) {
	// Reset flags before each test in TestMainFunc
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	verbose = false // Ensure verbose is off by default for these tests

	// Create a temporary directory structure for main tests
	tmpDir, err := ioutil.TempDir("", "main_test_repo")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	// Create test files
	ioutil.WriteFile(filepath.Join(tmpDir, "writable.txt"), []byte("test"), 0777)
	ioutil.WriteFile(filepath.Join(tmpDir, "readonly.txt"), []byte("test"), 0444)

	originalArgs := os.Args

	// Test case 1: Happy path, some unprotected files
	os.Args = []string{"ransomware_protection_check", "-directory", tmpDir}
	out, errOut := captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				t.Errorf("unexpected panic: %v", r)
			}
		}()
		main()
	})

	if !strings.Contains(out, filepath.Join(tmpDir, "writable.txt")) {
		t.Errorf("Expected writable.txt in output, got: %s", out)
	}
	if !strings.Contains(errOut, "[INFO] Scan completed: 1 unprotected file(s) detected") {
		t.Errorf("Expected scan completion message, got: %s", errOut)
	}
	if exitStatus != 0 { // Should exit with 0 if unprotected files are just reported, not an error
		t.Errorf("Expected exit code 0, got %d", exitStatus)
	}
	exitStatus = 0 // Reset for next test

	// Test case 2: No unprotected files
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError) // Reset flags
	os.Args = []string{"ransomware_protection_check", "-directory", tmpDir}
	// Make all files protected
	os.Chmod(filepath.Join(tmpDir, "writable.txt"), 0444)

	out, errOut = captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				t.Errorf("unexpected panic: %v", r)
			}
		}()
		main()
	})

	if out != "" {
		t.Errorf("Expected empty stdout, got: %s", out)
	}
	if !strings.Contains(errOut, "[INFO] Scan completed: no unprotected files found") {
		t.Errorf("Expected no unprotected files message, got: %s", errOut)
	}
	if exitStatus != 0 {
		t.Errorf("Expected exit code 0, got %d", exitStatus)
	}
	exitStatus = 0 // Reset for next test

	// Test case 3: Missing required -directory argument
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError) // Reset flags
	os.Args = []string{"ransomware_protection_check"}

	out, errOut = captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				// Expected panic due to os.Exit
			} else {
				t.Error("expected os.Exit to be called")
			}
		}()
		main()
	})

	if !strings.Contains(errOut, "[ERROR] Missing required -directory argument") {
		t.Errorf("Expected fatal error for missing argument, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("Expected exit code 1 for missing argument, got %d", exitStatus)
	}
	exitStatus = 0 // Reset for next test

	// Test case 4: Non-existent directory
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError) // Reset flags
	os.Args = []string{"ransomware_protection_check", "-directory", "non_existent_dir"}

	out, errOut = captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				// Expected panic due to os.Exit
			} else {
				t.Error("expected os.Exit to be called")
			}
		}()
		main()
	})

	if !strings.Contains(errOut, "[ERROR] Cannot access directory") {
		t.Errorf("Expected fatal error for non-existent directory, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("Expected exit code 1 for non-existent directory, got %d", exitStatus)
	}
	exitStatus = 0 // Reset for next test


	os.Args = originalArgs // Restore original args
}

// mockFileInfo implements os.FileInfo for testing purposes
type mockFileInfo struct {
	name    string
	size    int64
	mode    os.FileMode
	modTime int
	isDir   bool
	sys     interface{}
}

func (m *mockFileInfo) Name() string       { return m.name }
func (m *mockFileInfo) Size() int64        { return m.size }
func (m *mockFileInfo) Mode() os.FileMode  { return m.mode }
func (m *mockFileInfo) ModTime() os.Time   { return nil } // Not relevant for this test
func (m *mockFileInfo) IsDir() bool        { return m.isDir }
func (m *mockFileInfo) Sys() interface{}   { return m.sys }
