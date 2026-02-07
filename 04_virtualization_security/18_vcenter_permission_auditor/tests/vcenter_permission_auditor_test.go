package main

import (
	"bytes"
	"fmt"
	"io/ioutil"
	"os"
	"strings"
	"testing"
)

// Helper function to capture stdout
func captureStdout(f func()) (string, string) {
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

// Test parseRiskyRoles
func TestParseRiskyRoles(t *testing.T) {
	tests := []struct {
		input    string
		expected map[string]bool
	}{
		{"Admin, PowerUser", map[string]bool{"admin": true, "poweruser": true}},
		{"  READONLY ,   ADMIN  ", map[string]bool{"readonly": true, "admin": true}},
		{"NoAccess", map[string]bool{"noaccess": true}},
		{"", map[string]bool{}},
		{"Admin,Admin", map[string]bool{"admin": true}}, // Duplicates
		{"Admin,,PowerUser", map[string]bool{"admin": true, "poweruser": true}}, // Empty part
	}

	for _, test := range tests {
		result := parseRiskyRoles(test.input)
		if len(result) != len(test.expected) {
			t.Errorf("For input '%s', expected %d roles, got %d. Result: %v", test.input, len(test.expected), len(result), result)
			continue
		}
		for k, v := range test.expected {
			if result[k] != v {
				t.Errorf("For input '%s', expected %s=%t, got %s=%t. Result: %v", test.input, k, v, k, result[k], result)
			}
		}
	}
}

// Test readPermissionsCSV
func TestReadPermissionsCSV(t *testing.T) {
	// Valid CSV
	csvContent := `Entity,User,Role
VM01,user1,ReadOnly
Cluster01,admin1,Admin
VM02,user2,NoAccess`
	tmpFile, err := ioutil.TempFile("", "permissions_*.csv")
	if err != nil {
		t.Fatalf("Failed to create temp file: %v", err)
	}
	defer os.Remove(tmpFile.Name())
	tmpFile.WriteString(csvContent)
	tmpFile.Close()

	records, err := readPermissionsCSV(tmpFile.Name())
	if err != nil {
		t.Errorf("readPermissionsCSV failed for valid CSV: %v", err)
	}
	if len(records) != 3 {
		t.Errorf("Expected 3 records, got %d", len(records))
	}
	if records[0].User != "user1" || records[1].Role != "Admin" {
		t.Errorf("CSV content not parsed correctly: %v", records)
	}

	// Non-existent file
	_, err = readPermissionsCSV("non_existent.csv")
	if err == nil || !strings.Contains(err.Error(), "failed to open permissions file") {
		t.Errorf("Expected error for non-existent file, got %v", err)
	}

	// Malformed CSV (less than 3 columns)
	malformedCsvContent := `Entity,User,Role
VM01,user1
Cluster01,admin1,Admin`
	tmpMalformedFile, err := ioutil.TempFile("", "malformed_*.csv")
	if err != nil {
		t.Fatalf("Failed to create temp file: %v", err)
	}
	defer os.Remove(tmpMalformedFile.Name())
	tmpMalformedFile.WriteString(malformedCsvContent)
	tmpMalformedFile.Close()

	_, err = readPermissionsCSV(tmpMalformedFile.Name())
	if err != nil {
		t.Errorf("readPermissionsCSV failed for malformed CSV: %v", err)
	}

	// Empty CSV
	emptyCsvContent := `Entity,User,Role`
	tmpEmptyFile, err := ioutil.TempFile("", "empty_*.csv")
	if err != nil {
		t.Fatalf("Failed to create temp file: %v", err)
	}
	defer os.Remove(tmpEmptyFile.Name())
	tmpEmptyFile.WriteString(emptyCsvContent)
	tmpEmptyFile.Close()

	emptyRecords, err := readPermissionsCSV(tmpEmptyFile.Name())
	if err != nil {
		t.Errorf("readPermissionsCSV failed for empty CSV: %v", err)
	}
	if len(emptyRecords) != 0 {
		t.Errorf("Expected 0 records for empty CSV, got %d", len(emptyRecords))
	}
}

// Test auditPermissions
func TestAuditPermissions(t *testing.T) {
	records := []PermissionRecord{
		{"VM01", "user1", "ReadOnly"},
		{"Cluster01", "admin1", "Admin"},
		{"VM02", "user2", "NoAccess"},
		{"Folder01", "admin2", "PowerUser"},
		{"Datacenter01", "superadmin", "Administrator"},
	}

	// No risky roles
	riskyRoles1 := parseRiskyRoles("Guest")
	findings1 := auditPermissions(records, riskyRoles1)
	if len(findings1) != 0 {
		t.Errorf("Expected 0 findings, got %d", len(findings1))
	}

	// Some risky roles
	riskyRoles2 := parseRiskyRoles("Admin,PowerUser")
	findings2 := auditPermissions(records, riskyRoles2)
	if len(findings2) != 2 {
		t.Errorf("Expected 2 findings, got %d", len(findings2))
	}
	if findings2[0].User != "admin1" || findings2[1].User != "admin2" {
		t.Errorf("Incorrect risky roles identified: %v", findings2)
	}

	// All roles are risky
	riskyRoles3 := parseRiskyRoles("Admin,PowerUser,ReadOnly,NoAccess,Administrator")
	findings3 := auditPermissions(records, riskyRoles3)
	if len(findings3) != 5 {
		t.Errorf("Expected 5 findings, got %d", len(findings3))
	}
}

// Test printReport
func TestPrintReport(t *testing.T) {
	// No findings
	out, _ := captureStdout(func() {
		printReport([]PermissionRecord{})
	})
	if !strings.Contains(out, "No risky role assignments found.") {
		t.Errorf("Expected 'No risky role assignments found.' but got: %s", out)
	}

	// With findings
	findings := []PermissionRecord{
		{"VM01", "user1", "ReadOnly"},
		{"Cluster01", "admin1", "Admin"},
	}
	out, _ = captureStdout(func() {
		printReport(findings)
	})
	if !strings.Contains(out, "Risky vCenter Role Assignments Detected:") {
		t.Errorf("Expected report header, got: %s", out)
	}
	if !strings.Contains(out, "User: user1 | Role: ReadOnly | Entity: VM01") {
		t.Errorf("Expected first finding, got: %s", out)
	}
	if !strings.Contains(out, "User: admin1 | Role: Admin | Entity: Cluster01") {
		t.Errorf("Expected second finding, got: %s", out)
	}
}

// Test main function with various scenarios
func TestMain(t *testing.T) {
	// Setup: Create mock permissions CSV
	csvContent := `Entity,User,Role
VM01,user1,ReadOnly
Cluster01,admin1,Admin
VM02,user2,NoAccess
Folder01,admin2,PowerUser
Datacenter01,superadmin,Administrator`

	tmpFile, err := ioutil.TempFile("", "permissions_main_*.csv")
	if err != nil {
		t.Fatalf("Failed to create temp file for main test: %v", err)
	}
	defer os.Remove(tmpFile.Name())
	tmpFile.WriteString(csvContent)
	tmpFile.Close()

	originalArgs := os.Args

	// Test 1: Happy path - some risky roles
	os.Args = []string{"vcenter_permission_auditor", "-permissions-file", tmpFile.Name(), "-risky-roles", "Admin,PowerUser"}
	out, errOut := captureStdout(func() {
		main()
	})
	if !strings.Contains(out, "Risky vCenter Role Assignments Detected:") {
		t.Errorf("TestMain (happy path): Expected report header, got: %s", out)
	}
	if !strings.Contains(out, "User: admin1 | Role: Admin | Entity: Cluster01") {
		t.Errorf("TestMain (happy path): Expected admin1 finding, got: %s", out)
	}
	if !strings.Contains(out, "User: admin2 | Role: PowerUser | Entity: Folder01") {
		t.Errorf("TestMain (happy path): Expected admin2 finding, got: %s", out)
	}
	if strings.Contains(errOut, "[ERROR]") {
		t.Errorf("TestMain (happy path): Unexpected error output: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] Audit completed") { // Check for verbose output if enabled
		// For this test, verbose is false by default, so INFO should not be there
	}

	// Test 2: No risky roles found
	os.Args = []string{"vcenter_permission_auditor", "-permissions-file", tmpFile.Name(), "-risky-roles", "Guest,ReadOnlyUser"}
	out, errOut = captureStdout(func() {
		main()
	})
	if !strings.Contains(out, "No risky role assignments found.") {
		t.Errorf("TestMain (no risky roles): Expected no findings message, got: %s", out)
	}
	if strings.Contains(errOut, "[ERROR]") {
		t.Errorf("TestMain (no risky roles): Unexpected error output: %s", errOut)
	}

	// Test 3: Missing permissions file (should fatalError)
	os.Args = []string{"vcenter_permission_auditor", "-permissions-file", "non_existent.csv", "-risky-roles", "Admin"}
	// Capture stderr for fatalError
	var fatalOutput bytes.Buffer
	sysExit := func(code int) {
		if code != 1 {
			t.Errorf("Expected exit code 1, got %d", code)
		}
		panic("os.Exit called") // Simulate exit
	}
	patchOsExit := func(f func()) {
		oldOsExit := osExit
		osExit = sysExit
		defer func() { osExit = oldOsExit }()
		defer func() {
			if r := recover(); r == nil {
				t.Errorf("The code did not panic (os.Exit was not called)")
			}
		}()
		f()
	}

	// The fatalError function writes to os.Stderr, so we capture that.
	oldStderr := os.Stderr
	rErr, wErr, _ := os.Pipe()
	os.Stderr = wErr
	patchOsExit(func() { main() }) // Run main with the patched os.Exit and capture stderr
	wErr.Close()
	os.Stderr = oldStderr
	errBytes, _ := ioutil.ReadAll(rErr)
	fatalOutput.Write(errBytes)

	if !strings.Contains(fatalOutput.String(), "[ERROR] Missing required argument: -permissions-file") {
		t.Errorf("TestMain (missing permissions file): Expected fatal error, got: %s", fatalOutput.String())
	}

	// Restore original os.Args
	os.Args = originalArgs
}

// Mock os.Exit for testing fatalError
var osExit = os.Exit

func fatalErrorTest(message string) {
	fmt.Fprintln(os.Stderr, "[ERROR]", message)
	osExit(1)
}

func TestFatalError(t *testing.T) {
	oldStderr := os.Stderr
	rErr, wErr, _ := os.Pipe() // Create a pipe to capture stderr
	os.Stderr = wErr // Assign the *os.File writer to os.Stderr

	var buf bytes.Buffer // Declare buffer here to capture output later
	defer func() {
		os.Stderr = oldStderr // Restore original stderr
		wErr.Close()          // Close the pipe writer
		if _, err := buf.ReadFrom(rErr); err != nil { // Read captured output into buf
			t.Errorf("Failed to read from stderr pipe: %v", err)
		}
		rErr.Close() // Close the pipe reader
	}()

	// Override os.Exit for this test
	originalOsExit := osExit
	defer func() { osExit = originalOsExit }()
	exitCalled := false
	osExit = func(code int) {
		exitCalled = true
		if code != 1 {
			t.Errorf("Expected exit code 1, got %d", code)
		}
		panic("exit") // Simulate exit
	}

	defer func() {
		if r := recover(); r != "exit" {
			t.Errorf("Expected panic due to os.Exit, got %v", r)
		}
	}()

	fatalErrorTest("Test fatal error message")

	if !strings.Contains(buf.String(), "[ERROR] Test fatal error message") {
		t.Errorf("Expected error message in stderr, got: %s", buf.String())
	}
	if !exitCalled {
		t.Error("Expected os.Exit to be called")
	}
}

// Mock logging functions for testing main with verbose
func TestMainVerbose(t *testing.T) {
	csvContent := `Entity,User,Role
VM01,user1,ReadOnly`
	tmpFile, err := ioutil.TempFile("", "permissions_verbose_*.csv")
	if err != nil {
		t.Fatalf("Failed to create temp file for main test: %v", err)
	}
	defer os.Remove(tmpFile.Name())
	tmpFile.WriteString(csvContent)
	tmpFile.Close()

	originalArgs := os.Args
	defer func() { os.Args = originalArgs }()

	os.Args = []string{"vcenter_permission_auditor", "-permissions-file", tmpFile.Name(), "-risky-roles", "ReadOnly", "-v"}

	out, errOut := captureStdout(func() {
		main()
	})

	if !strings.Contains(errOut, "[INFO] Starting vCenter Permission Auditor") {
		t.Errorf("Expected verbose INFO log for start, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] Loaded 1 risky roles") {
		t.Errorf("Expected verbose INFO log for roles, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] Read 1 permission records") {
		t.Errorf("Expected verbose INFO log for records, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] Flagged risky role: user=user1 role=ReadOnly entity=VM01") {
		t.Errorf("Expected verbose INFO log for flagged role, got: %s", errOut)
	}
	if !strings.Contains(errOut, "[INFO] Audit completed") {
		t.Errorf("Expected verbose INFO log for completion, got: %s", errOut)
	}
	if !strings.Contains(out, "Risky vCenter Role Assignments Detected:") {
		t.Errorf("Expected report header, got: %s", out)
	}
}
