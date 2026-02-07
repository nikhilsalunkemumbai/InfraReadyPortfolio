// threat_intelligence_feeder.go
//
// Demonstration Artifact: Threat Intelligence Feeder
// Language: Go (1.19+), Standard Library only
//
// Purpose:
//   Consumes multiple CSV-based threat intelligence feeds and consolidates them
//   into a single, deduplicated list of Indicators of Compromise (IOCs).
//
// NOTE:
//   This is a portfolio demonstration artifact and not production-ready software.

package main

import (
	"encoding/csv"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

// IOC represents a single Indicator of Compromise.
type IOC struct {
	Indicator string
	Type      string
}

var (
	verbose bool
)

// ---------------------------
// Logging Helpers
// ---------------------------

func logInfo(format string, args ...interface{}) {
	if !verbose {
		return
	}
	fmt.Fprintf(os.Stderr, "[INFO] "+format+"\n", args...)
}

func logWarning(format string, args ...interface{}) {
	fmt.Fprintf(os.Stderr, "[WARNING] "+format+"\n", args...)
}

func fatalError(format string, args ...interface{}) {
	fmt.Fprintf(os.Stderr, "[ERROR] "+format+"\n", args...)
	os.Exit(1)
}

// ---------------------------
// CSV / Threat Intel Handling
// ---------------------------

// readThreatIntel reads a CSV file and extracts IOCs.
// Expected headers: Indicator, Type
func readThreatIntel(path string) ([]IOC, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()

	reader := csv.NewReader(file)
	reader.TrimLeadingSpace = true

	records, err := reader.ReadAll()
	if err != nil {
		return nil, err
	}

	if len(records) < 1 {
		return nil, fmt.Errorf("CSV file %s is empty", path)
	}

	header := records[0]
	indicatorIdx, typeIdx := -1, -1

	for i, h := range header {
		switch strings.ToLower(strings.TrimSpace(h)) {
		case "indicator":
			indicatorIdx = i
		case "type":
			typeIdx = i
		}
	}

	if indicatorIdx == -1 || typeIdx == -1 {
		return nil, fmt.Errorf("CSV file %s missing required headers", path)
	}

	var iocs []IOC
	for lineNum, row := range records[1:] {
		if indicatorIdx >= len(row) || typeIdx >= len(row) {
			logWarning("Skipping malformed row %d in %s", lineNum+2, path)
			continue
		}

		indicator := strings.TrimSpace(row[indicatorIdx])
		iocType := strings.TrimSpace(row[typeIdx])

		if indicator == "" {
			logWarning("Skipping empty indicator at row %d in %s", lineNum+2, path)
			continue
		}

		iocs = append(iocs, IOC{
			Indicator: indicator,
			Type:      iocType,
		})
	}

	return iocs, nil
}

// consolidateIOCs deduplicates IOCs by Indicator value.
func consolidateIOCs(allIOCs []IOC) []IOC {
	seen := make(map[string]IOC)
	for _, ioc := range allIOCs {
		if existing, ok := seen[ioc.Indicator]; ok {
			if existing.Type != ioc.Type && ioc.Type != "" {
				logWarning(
					"Duplicate indicator '%s' with differing types ('%s' vs '%s'); keeping first",
					ioc.Indicator,
					existing.Type,
					ioc.Type,
				)
			}
			continue
		}
		seen[ioc.Indicator] = ioc
	}

	result := make([]IOC, 0, len(seen))
	for _, ioc := range seen {
		result = append(result, ioc)
	}
	return result
}

// writeIOCs writes consolidated IOCs to stdout in CSV format.
func writeIOCs(iocs []IOC) error {
	writer := csv.NewWriter(os.Stdout)
	defer writer.Flush()

	if err := writer.Write([]string{"Indicator", "Type"}); err != nil {
		return err
	}

	for _, ioc := range iocs {
		if err := writer.Write([]string{ioc.Indicator, ioc.Type}); err != nil {
			return err
		}
	}

	return nil
}

// ---------------------------
// Main Entry Point
// ---------------------------

func main() {
	inputGlob := flag.String("input-glob", "", "Glob pattern for input Threat Intelligence CSV files")
	flag.BoolVar(&verbose, "verbose", false, "Enable verbose output")
	flag.Parse()

	if strings.TrimSpace(*inputGlob) == "" {
		fatalError("Missing required argument: -input-glob")
	}

	logInfo("Using input glob pattern: %s", *inputGlob)

	paths, err := filepath.Glob(*inputGlob)
	if err != nil {
		fatalError("Invalid glob pattern: %v", err)
	}

	if len(paths) == 0 {
		fatalError("No input files matched pattern: %s", *inputGlob)
	}

	logInfo("Discovered %d input file(s)", len(paths))

	var allIOCs []IOC
	for _, path := range paths {
		logInfo("Reading threat intelligence feed: %s", path)
		iocs, err := readThreatIntel(path)
		if err != nil {
			fatalError("Failed to read %s: %v", path, err)
		}
		logInfo("Extracted %d IOC(s) from %s", len(iocs), path)
		allIOCs = append(allIOCs, iocs...)
	}

	logInfo("Total IOCs before deduplication: %d", len(allIOCs))

	consolidated := consolidateIOCs(allIOCs)

	logInfo("Total unique IOCs after deduplication: %d", len(consolidated))

	if err := writeIOCs(consolidated); err != nil {
		fatalError("Failed to write output CSV: %v", err)
	}
}
