package main

import (
	"bytes"
	"flag"
	"io"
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

	outBytes, _ := io.ReadAll(rOut)
	errBytes, _ := io.ReadAll(rErr)
	return strings.TrimSpace(string(outBytes)), strings.TrimSpace(string(errBytes))
}

// Mock os.Exit to prevent actual program exit during tests
var exitStatus int

// osExit is the mock function that will be assigned to os.Exit during testing.
// It records the exit code and panics to stop execution.
var osExit = func(code int) {
	exitStatus = code
	panic("os.Exit called")
}

// Test discoverFiles
func TestDiscoverFiles(t *testing.T) {
	// Create a temporary directory structure
	tmpDir, err := os.MkdirTemp("", "test_metric_files")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	// Create some dummy files
	os.WriteFile(filepath.Join(tmpDir, "file1.txt"), []byte(""), 0644)
	os.WriteFile(filepath.Join(tmpDir, "file2.txt"), []byte(""), 0644)
	os.Mkdir(filepath.Join(tmpDir, "subdir"), 0755)
	os.WriteFile(filepath.Join(tmpDir, "subdir", "file3.txt"), []byte(""), 0644)

	// Test 1: Valid glob pattern
	files, err := discoverFiles(filepath.Join(tmpDir, "*.txt"))
	if err != nil {
		t.Errorf("discoverFiles failed for valid pattern: %v", err)
	}
	if len(files) != 2 {
		t.Errorf("Expected 2 files, got %d: %v", len(files), files)
	}

	// Test 2: Glob pattern with subdirectory (explicit path)
	filesRecursive, err := discoverFiles(filepath.Join(tmpDir, "subdir", "*.txt"))
	if err != nil {
		t.Errorf("discoverFiles failed for recursive pattern: %v", err)
	}
	if len(filesRecursive) != 1 {
		t.Errorf("Expected 1 file, got %d: %v", len(filesRecursive), filesRecursive)
	}

	// Test 3: No matching files (should return empty slice)
	noMatchFiles, err := discoverFiles(filepath.Join(tmpDir, "*.csv"))
	if err != nil {
		t.Errorf("discoverFiles failed for no match pattern: %v", err)
	}
	if len(noMatchFiles) != 0 {
		t.Errorf("Expected 0 files for no match, got %d", len(noMatchFiles))
	}

	// Test 4: Invalid glob pattern (e.g., unmatched bracket)
	_, err = discoverFiles(filepath.Join(tmpDir, "[:.txt"))
	if err == nil {
		t.Errorf("Expected error for invalid glob pattern, got nil")
	}
}

// Test parseMetricLine
func TestParseMetricLine(t *testing.T) {
	tests := []struct {
		line           string
		expectedName   string
		expectedValue  string
		expectedOk     bool
	}{
		{"metric_name:metric_value", "metric_name", "metric_value", true},
		{"  key  :  value  ", "key", "value", true},
		{"single_part", "", "", false},                     // Missing colon
		{"key_only:", "key_only", "", false},               // Empty value (parseMetricLine should return false for empty value after trim)
		{":value_only", "", "", false},           // Empty key (parseMetricLine should return false for empty key after trim)
		{"", "", "", false},                                // Empty line
		{"key: value:with:colon", "key", "value:with:colon", true}, // Multiple colons
	}

	for _, test := range tests {
		t.Run(test.line, func(t *testing.T) {
			name, value, ok := parseMetricLine(test.line)
			if name != test.expectedName || value != test.expectedValue || ok != test.expectedOk {
				t.Errorf("parseMetricLine(%q) got (%q, %q, %t), expected (%q, %q, %t)",
					test.line, name, value, ok, test.expectedName, test.expectedValue, test.expectedOk)
			}
		})
	}
}

// Test readMetricFile
func TestReadMetricFile(t *testing.T) {
	// Setup: Create a temporary directory for test metric files
	tmpDir, err := os.MkdirTemp("", "test_metrics")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	// Test 1: Valid metric file
	validMetricContent := `total_alerts: 1500
critical_alerts: 25
false_pos_rate: 0.05`
	validMetricPath := filepath.Join(tmpDir, "valid_metrics.txt")
	os.WriteFile(validMetricPath, []byte(validMetricContent), 0644)
	metrics, err := readMetricFile(validMetricPath)
	if err != nil {
		t.Errorf("readMetricFile failed for valid file: %v", err)
	}
	if len(metrics) != 3 {
		t.Errorf("Expected 3 metrics, got %d", len(metrics))
	}
	if metrics[0].Name != "total_alerts" || metrics[0].Value != "1500" || metrics[0].Source != "valid_metrics" {
		t.Errorf("Metric content mismatch: %v", metrics[0])
	}

	// Test 2: Non-existent file
	_, err = readMetricFile(filepath.Join(tmpDir, "non_existent.txt"))
	if err == nil || !strings.Contains(err.Error(), "failed to open file") {
		t.Errorf("Expected error for non-existent file, got %v", err)
	}

	// Test 3: Empty file
	emptyMetricPath := filepath.Join(tmpDir, "empty_metrics.txt")
	os.WriteFile(emptyMetricPath, []byte(""), 0644)
	emptyMetrics, err := readMetricFile(emptyMetricPath)
	if err != nil {
		t.Errorf("readMetricFile failed for empty file: %v", err)
	}
	if len(emptyMetrics) != 0 {
		t.Errorf("Expected 0 metrics for empty file, got %d", len(emptyMetrics))
	}

	// Test 4: File with malformed lines (should log warnings and continue)
	malformedContent := `metric1:val1
malformed line
metric3:val3`
	malformedMetricPath := filepath.Join(tmpDir, "malformed_metrics.txt")
	os.WriteFile(malformedMetricPath, []byte(malformedContent), 0644)

	// Capture stderr for logWarning messages within this specific test
	out, errOut := captureOutput(func() {
		_, _ = readMetricFile(malformedMetricPath)
	})

	malformedMetrics, err := readMetricFile(malformedMetricPath)
	if err != nil {
		t.Errorf("readMetricFile failed for malformed file: %v", err)
	}
	if len(malformedMetrics) != 2 { // Should skip the malformed line
		t.Errorf("Expected 2 metrics from malformed file, got %d", len(malformedMetrics))
	}
	if !strings.Contains(errOut, "[WARNING] malformed line 2") {
		t.Errorf("Expected warning for malformed line, got: %s", errOut)
	}
	if out != "" { // stdout should be empty
		t.Errorf("Expected empty stdout, got: %s", out)
	}
}

// Test writeCSV
func TestWriteCSV(t *testing.T) {
	metrics := []Metric{
		{"source1", "name1", "value1"},
		{"source2", "name2", "value2"},
	}

	// Test with buffer
	tempFile, err := os.CreateTemp("", "test_csv")
	if err != nil {
		t.Fatalf("Failed to create temp file: %v", err)
	}
	defer os.Remove(tempFile.Name())

	err = writeCSV(tempFile, metrics)
	tempFile.Close()
	if err != nil {
		t.Errorf("writeCSV failed: %v", err)
	}

	content, _ := os.ReadFile(tempFile.Name())
	expected := "metric_source,metric_name,metric_value
" +
		"source1,name1,value1
" +
		"source2,name2,value2
"
	
	if string(content) != expected {
		t.Errorf("writeCSV output mismatch.
Expected:
%s
Got:
%s", expected, string(content))
	}

	// Test empty metrics
	tempFile2, err := os.CreateTemp("", "test_csv_empty")
	if err != nil {
		t.Fatalf("Failed to create temp file: %v", err)
	}
	defer os.Remove(tempFile2.Name())

	err = writeCSV(tempFile2, []Metric{})
	tempFile2.Close()
	if err != nil {
		t.Errorf("writeCSV failed for empty metrics: %v", err)
	}
	
	content2, _ := os.ReadFile(tempFile2.Name())
	expected2 := "metric_source,metric_name,metric_value
"
	if string(content2) != expected2 {
		t.Errorf("writeCSV output mismatch for empty metrics.
Expected:
%s
Got:
%s", expected2, string(content2))
	}
}

// Test main function
func TestMainFunc(t *testing.T) {
	// Reset flags before each test
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	verbose = false // Ensure verbose is off by default

	// Create a temporary directory structure for main tests
	tmpDir, err := os.MkdirTemp("", "main_test_metrics")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	// Create test files
	metric1Path := filepath.Join(tmpDir, "metric1.txt")
	metric2Path := filepath.Join(tmpDir, "metric2.txt")
	emptyPath := filepath.Join(tmpDir, "empty.txt")
	
	os.WriteFile(metric1Path, []byte(`total_alerts: 100
critical_alerts: 10`), 0644)
	os.WriteFile(metric2Path, []byte(`incidents: 5
resolution_time: 2.5`), 0644)
	os.WriteFile(emptyPath, []byte(""), 0644)

	originalArgs := os.Args

	// Test 1: Happy path with multiple files
	os.Args = []string{"exporter", "-input-glob", filepath.Join(tmpDir, "*.txt")}
	out, errOut := captureOutput(func() {
		// Replace os.Exit with our mock for this test execution
		oldOsExit := os.Exit
		os.Exit = osExit
		defer func() { os.Exit = oldOsExit }() // Ensure it's restored
		main()
	})

	expectedCsvOutput := "metric_source,metric_name,metric_value
" +
		"metric1,total_alerts,100
" +
		"metric1,critical_alerts,10
" +
		"metric2,incidents,5
" +
		"metric2,resolution_time,2.5
"
	
	if strings.TrimSpace(out) != strings.TrimSpace(expectedCsvOutput) {
		t.Errorf("TestMain (happy path): Output mismatch.
Expected:
%s
Got:
%s", expectedCsvOutput, out)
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
	os.Args = []string{"exporter"}
	out, errOut = captureOutput(func() {
		oldOsExit := os.Exit
		os.Exit = osExit
		defer func() { os.Exit = oldOsExit }()
		main()
	})
	if !strings.Contains(errOut, "[ERROR] missing required -input-glob argument") {
		t.Errorf("TestMain (missing arg): Expected fatal error, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("TestMain (missing arg): Expected exit code 1, got %d", exitStatus)
	}
	exitStatus = 0

	// Test 3: No files matched glob pattern
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	os.Args = []string{"exporter", "-input-glob", filepath.Join(tmpDir, "*.json")}
	out, errOut = captureOutput(func() {
		oldOsExit := os.Exit
		os.Exit = osExit
		defer func() { os.Exit = oldOsExit }()
		main()
	})
	if !strings.Contains(errOut, "[ERROR] no files matched glob pattern") {
		t.Errorf("TestMain (no files): Expected fatal error, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("TestMain (no files): Expected exit code 1, got %d", exitStatus)
	}
	exitStatus = 0

	// Test 4: Verbose output
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	os.Args = []string{"exporter", "-input-glob", filepath.Join(tmpDir, "metric1.txt"), "-verbose"}
	out, errOut = captureOutput(func() {
		oldOsExit := os.Exit
		os.Exit = osExit
		defer func() { os.Exit = oldOsExit }()
		main()
	})
	if !strings.Contains(errOut, "[INFO] starting Security Metric Dashboard Exporter") {
		t.Errorf("TestMain (verbose): Expected INFO log for start, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] found 1 file(s)") {
		t.Errorf("TestMain (verbose): Expected INFO log for files found, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] processing file:") {
		t.Errorf("TestMain (verbose): Expected INFO log for file processing, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] parsed 2 metric(s) total") {
		t.Errorf("TestMain (verbose): Expected INFO log for total metrics, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] export completed successfully") {
		t.Errorf("TestMain (verbose): Expected INFO log for completion, got: %s", errOut)
	}
	if exitStatus != 0 {
		t.Errorf("TestMain (verbose): Expected exit code 0, got %d", exitStatus)
	}
	exitStatus = 0

	// Test 5: Empty file glob
	flag.CommandLine = flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	os.Args = []string{"exporter", "-input-glob", filepath.Join(tmpDir, "empty.txt")}
	out, errOut = captureOutput(func() {
		oldOsExit := os.Exit
		os.Exit = osExit
		defer func() { os.Exit = oldOsExit }()
		main()
	})
	if !strings.Contains(errOut, "[ERROR] no valid metrics parsed from input files") {
		t.Errorf("TestMain (empty file): Expected fatal error, got: %s", errOut)
	}
	if exitStatus != 1 {
		t.Errorf("TestMain (empty file): Expected exit code 1, got %d", exitStatus)
	}
	exitStatus = 0


	os.Args = originalArgs // Restore original args
}
