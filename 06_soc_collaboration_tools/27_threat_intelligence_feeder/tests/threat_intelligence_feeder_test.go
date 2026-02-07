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

func TestMain(m *testing.T) {
	// Temporarily replace os.Exit for tests
	oldOsExit := os.Exit
	os.Exit = osExit
	defer func() { os.Exit = oldOsExit }()

	// Run tests
	code := m.Run()

	// Restore original os.Exit after tests if not panicked
	os.Exit = oldOsExit
	os.Exit(code)
}

// Test readThreatIntel function
func TestReadThreatIntel(t *testing.T) {
	// Setup: Create a temporary directory for test CSVs
	tmpDir, err := ioutil.TempDir("", "test_feeds")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	// Test 1: Valid CSV
	validCsvContent := `Indicator,Type
1.1.1.1,IP
malicious.com,Domain
hash123,Hash`
	validCsvPath := filepath.Join(tmpDir, "valid.csv")
	ioutil.WriteFile(validCsvPath, []byte(validCsvContent), 0644)
	iocs, err := readThreatIntel(validCsvPath)
	if err != nil {
		t.Errorf("readThreatIntel failed for valid CSV: %v", err)
	}
	if len(iocs) != 3 {
		t.Errorf("Expected 3 IOCs, got %d", len(iocs))
	}
	if iocs[0].Indicator != "1.1.1.1" || iocs[0].Type != "IP" {
		t.Errorf("IOC content mismatch: %v", iocs[0])
	}

	// Test 2: Non-existent CSV
	_, err = readThreatIntel(filepath.Join(tmpDir, "non_existent.csv"))
	if err == nil {
		t.Error("Expected error for non-existent file, got nil")
	}

	// Test 3: Empty CSV
	emptyCsvPath := filepath.Join(tmpDir, "empty.csv")
	ioutil.WriteFile(emptyCsvPath, []byte(""), 0644)
	_, err = readThreatIntel(emptyCsvPath)
	if err == nil || !strings.Contains(err.Error(), "CSV file") {
		t.Errorf("Expected error for empty CSV, got %v", err)
	}

	// Test 4: Missing required headers
	missingHeadersCsvContent := `SomeHeader,OtherHeader
value1,value2`
	missingHeadersCsvPath := filepath.Join(tmpDir, "missing_headers.csv")
	ioutil.WriteFile(missingHeadersCsvPath, []byte(missingHeadersCsvContent), 0644)
	_, err = readThreatIntel(missingHeadersCsvPath)
	if err == nil || !strings.Contains(err.Error(), "missing required headers") {
		t.Errorf("Expected error for missing headers, got %v", err)
	}

	// Test 5: Malformed rows (too few columns)
	malformedCsvContent := `Indicator,Type
value1
value2,type2`
	malformedCsvPath := filepath.Join(tmpDir, "malformed.csv")
	ioutil.WriteFile(malformedCsvPath, []byte(malformedCsvContent), 0644)
	iocsMalformed, err := readThreatIntel(malformedCsvPath)
	if err != nil {
		t.Errorf("readThreatIntel failed for malformed CSV: %v", err)
	}
	if len(iocsMalformed) != 1 { // Should skip malformed row
		t.Errorf("Expected 1 IOC from malformed CSV, got %d", len(iocsMalformed))
	}

	// Test 6: Empty indicator (should skip with warning)
	emptyIndicatorCsvContent := `Indicator,Type
,,TypeA
IndicatorB,TypeB`
	emptyIndicatorCsvPath := filepath.Join(tmpDir, "empty_indicator.csv")
	ioutil.WriteFile(emptyIndicatorCsvPath, []byte(emptyIndicatorCsvContent), 0644)
	iocsEmptyIndicator, err := readThreatIntel(emptyIndicatorCsvPath)
	if err != nil {
		t.Errorf("readThreatIntel failed for empty indicator CSV: %v", err)
	}
	if len(iocsEmptyIndicator) != 1 {
		t.Errorf("Expected 1 IOC, got %d", len(iocsEmptyIndicator))
	}
	if iocsEmptyIndicator[0].Indicator != "IndicatorB" {
		t.Errorf("Incorrect IOC: %v", iocsEmptyIndicator[0])
	}
}

// Test consolidateIOCs function
func TestConsolidateIOCs(t *testing.T) {
	// Test 1: No duplicates
	iocs1 := []IOC{{"a.com", "Domain"}, {"1.1.1.1", "IP"}}
	consolidated1 := consolidateIOCs(iocs1)
	if len(consolidated1) != 2 {
		t.Errorf("Expected 2 IOCs, got %d", len(consolidated1))
	}

	// Test 2: Duplicates, same type
	iocs2 := []IOC{{"a.com", "Domain"}, {"1.1.1.1", "IP"}, {"a.com", "Domain"}}
	consolidated2 := consolidateIOCs(iocs2)
	if len(consolidated2) != 2 {
		t.Errorf("Expected 2 IOCs, got %d", len(consolidated2))
	}

	// Test 3: Duplicates, different types (should warn and keep first)
	var stderrBuffer bytes.Buffer
	oldStderr := os.Stderr
	os.Stderr = &stderrBuffer
	defer func() { os.Stderr = oldStderr }()

	iocs3 := []IOC{{"a.com", "Domain"}, {"1.1.1.1", "IP"}, {"a.com", "Phishing"}}
	consolidated3 := consolidateIOCs(iocs3)
	if len(consolidated3) != 2 {
		t.Errorf("Expected 2 IOCs, got %d", len(consolidated3))
	}
	if !strings.Contains(stderrBuffer.String(), "[WARNING] Duplicate indicator 'a.com' with differing types") {
		t.Error("Expected warning for differing types, got none")
	}

	// Test 4: Empty list
	consolidated4 := consolidateIOCs([]IOC{})
	if len(consolidated4) != 0 {
		t.Errorf("Expected 0 IOCs, got %d", len(consolidated4))
	}
}

// Test writeIOCs function
func TestWriteIOCs(t *testing.T) {
	var stdoutBuffer bytes.Buffer
	oldStdout := os.Stdout
	os.Stdout = &stdoutBuffer
	defer func() { os.Stdout = oldStdout }()

	iocs := []IOC{{"a.com", "Domain"}, {"1.1.1.1", "IP"}}
	err := writeIOCs(iocs)
	if err != nil {
		t.Errorf("writeIOCs failed: %v", err)
	}

	expected := "Indicator,Type
" +
		"a.com,Domain
" +
		"1.1.1.1,IP
"
	if strings.TrimSpace(stdoutBuffer.String()) != strings.TrimSpace(expected) {
		t.Errorf("Expected output:
%s
Got:
%s", expected, stdoutBuffer.String())
	}

	// Test empty IOCs
	stdoutBuffer.Reset()
	err = writeIOCs([]IOC{})
	if err != nil {
		t.Errorf("writeIOCs failed for empty list: %v", err)
	}
	if strings.TrimSpace(stdoutBuffer.String()) != "Indicator,Type" {
		t.Errorf("Expected only header for empty list, got:
%s", stdoutBuffer.String())
	}
}

// Test main function
func TestMainFunc(t *testing.T) {
	// Reset flags before each test in TestMainFunc
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	verbose = false // Ensure verbose is off by default for these tests

	// Setup: Create a temporary directory structure for test CSVs
	tmpDir, err := ioutil.TempDir("", "main_test_feeds")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	feed1Path := filepath.Join(tmpDir, "feed1.csv")
	feed2Path := filepath.Join(tmpDir, "feed2.csv")
	emptyPath := filepath.Join(tmpDir, "empty.csv")
	malformedPath := filepath.Join(tmpDir, "malformed.csv")
	
	ioutil.WriteFile(feed1Path, []byte(`Indicator,Type
1.1.1.1,IP
malicious.com,Domain
hash123,Hash`), 0644)
	ioutil.WriteFile(feed2Path, []byte(`Indicator,Type
2.2.2.2,IP
malicious.com,Domain
hash456,Hash`), 0644)
	ioutil.WriteFile(emptyPath, []byte("Indicator,Type"), 0644) // Empty but with header
	ioutil.WriteFile(malformedPath, []byte(`Indicator,Type
3.3.3.3`), 0644) // Missing type


	originalArgs := os.Args

	// Test 1: Happy path with multiple files, some duplicates
	os.Args = []string{"threat_intelligence_feeder", "-input-glob", filepath.Join(tmpDir, "feed*.csv")}
	out, errOut := captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				t.Errorf("unexpected panic: %v", r)
			}
		}()
		main()
	})

	expectedOut := `Indicator,Type
1.1.1.1,IP
malicious.com,Domain
hash123,Hash
2.2.2.2,IP
hash456,Hash`
// malicious.com is deduplicated

	if !strings.Contains(out, "Indicator,Type") || !strings.Contains(out, "malicious.com,Domain") || !strings.Contains(out, "hash123,Hash") {
		t.Errorf("TestMain (happy path): Output mismatch. Got:
%s", out)
	}
	if strings.Contains(errOut, "[ERROR]") {
		t.Errorf("TestMain (happy path): Unexpected error output: %s", errOut)
	}
	if exitStatus != 0 {
		t.Errorf("TestMain (happy path): Expected exit code 0, got %d", exitStatus)
	}
	exitStatus = 0

	// Test 2: Missing required -input-glob argument
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	os.Args = []string{"threat_intelligence_feeder"}
	out, errOut = captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				// Expected panic
			} else {
				t.Error("Expected os.Exit to be called")
			}
		}()
		main()
	})
	if !strings.Contains(errOut, "[ERROR] Missing required argument: -input-glob") {
		t.Errorf("TestMain (missing arg): Expected fatal error, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("TestMain (missing arg): Expected exit code 1, got %d", exitStatus)
	}
	exitStatus = 0

	// Test 3: No files matched pattern
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	os.Args = []string{"threat_intelligence_feeder", "-input-glob", filepath.Join(tmpDir, "non_existent_*.csv")}
	out, errOut = captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				// Expected panic
			} else {
				t.Error("Expected os.Exit to be called")
			}
		}()
		main()
	})
	if !strings.Contains(errOut, "[ERROR] No input files matched pattern") {
		t.Errorf("TestMain (no files): Expected fatal error, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("TestMain (no files): Expected exit code 1, got %d", exitStatus)
	}
	exitStatus = 0

	// Test 4: Verbose output
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	os.Args = []string{"threat_intelligence_feeder", "-input-glob", filepath.Join(tmpDir, "feed1.csv"), "-verbose"}
	out, errOut = captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				// Expected panic
			} else {
				t.Error("Expected os.Exit to be called")
			}
		}()
		main()
	})
	if !strings.Contains(errOut, "[INFO] Using input glob pattern") {
		t.Errorf("TestMain (verbose): Expected INFO log, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] Discovered 1 input file(s)") {
		t.Errorf("TestMain (verbose): Expected INFO log, got: %s", errOut)
	}
	exitStatus = 0

	// Test 5: Error reading one of the files (e.g., malformed)
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	os.Args = []string{"threat_intelligence_feeder", "-input-glob", filepath.Join(tmpDir, "malformed.csv")}
	out, errOut = captureOutput(func() {
		defer func() {
			if r := recover(); r != nil && r != "os.Exit called" {
				// Expected panic
			} else {
				t.Error("Expected os.Exit to be called")
			}
		}()
		main()
	})
	if !strings.Contains(errOut, "[ERROR] Failed to read") {
		t.Errorf("TestMain (malformed): Expected fatal error, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("TestMain (malformed): Expected exit code 1, got %d", exitStatus)
	}
	exitStatus = 0


	os.Args = originalArgs // Restore original args
}