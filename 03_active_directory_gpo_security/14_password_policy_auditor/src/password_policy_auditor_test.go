package main_test

import (
	"encoding/csv"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
)

// Add local logInfo/logError for tests
func logInfo(msg string) {
	fmt.Println("[INFO]", msg)
}

func logError(msg string) {
	fmt.Fprintln(os.Stderr, "[ERROR]", msg)
}

const (
	testPolicyFile  = "test_policy.txt"
	testOutputFile  = "test_report.csv"
	exeName         = "password_policy_auditor"
	srcMainGo       = "main.go"
)

// Helper to create a dummy policy file for testing
func createTestPolicyFile(t *testing.T, content string) string {
	filePath := filepath.Join(os.TempDir(), testPolicyFile)
	if err := os.WriteFile(filePath, []byte(content), 0644); err != nil {
		t.Fatalf("Failed to create test policy file: %v", err)
	}
	return filePath
}

func TestPasswordPolicyAuditor(t *testing.T) {
	// Determine paths
	testDir := t.TempDir() // Create a temporary directory for this test
	
	// Define test cases
	testCases := []struct {
		name              string
		policyContent     string
		expectedExitCode  int
		expectedCsvRows   map[string]string // PolicyName -> Compliance Status
		expectOutputExist bool
		shouldPass        bool
	}{
		{
			name: "Compliant Policies",
			policyContent: `MinPasswordLength: 12
PasswordComplexity: True
PasswordHistory: 24
MaxPasswordAgeDays: 90
AccountLockoutThreshold: 5
AccountLockoutDurationMinutes: 15
ResetLockoutCounterMinutes: 15`,
			expectedExitCode: 0,
			expectedCsvRows: map[string]string{
				"Minimum Password Length":      "Compliant",
				"Password Complexity":          "Compliant",
				"Password History":             "Compliant",
				"Maximum Password Age (Days)":    "Compliant",
				"Account Lockout Threshold":    "Compliant",
				"Account Lockout Duration (Minutes)": "Compliant",
				"Reset Lockout Counter (Minutes)":    "Compliant",
			},
			expectOutputExist: true,
			shouldPass:        true,
		},
		{
			name: "Non-Compliant Policies",
			policyContent: `MinPasswordLength: 6
PasswordComplexity: False
PasswordHistory: 10
MaxPasswordAgeDays: 180
AccountLockoutThreshold: 10
AccountLockoutDurationMinutes: 5
ResetLockoutCounterMinutes: 5`,
			expectedExitCode: 0, // Should still exit with 0 if report is written successfully
			expectedCsvRows: map[string]string{
				"Minimum Password Length":      "Non-Compliant",
				"Password Complexity":          "Non-Compliant",
				"Password History":             "Non-Compliant",
				"Maximum Password Age (Days)":    "Non-Compliant",
				"Account Lockout Threshold":    "Non-Compliant",
				"Account Lockout Duration (Minutes)": "Non-Compliant",
				"Reset Lockout Counter (Minutes)":    "Non-Compliant",
			},
			expectOutputExist: true,
			shouldPass:        true,
		},
		{
			name: "Missing Policy File",
			policyContent: "", // Will not create file, simulating missing
			expectedExitCode: 1,
			expectOutputExist: false,
			shouldPass:        false,
		},
		{
			name: "Invalid Policy Format",
			policyContent: `MinPasswordLength 8
PasswordComplexity: True`,
			expectedExitCode: 2,
			expectOutputExist: false,
			shouldPass:        false,
		},
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			var policyFilePath string
			if tc.name != "Missing Policy File" {
				policyFilePath = createTestPolicyFile(t, tc.policyContent)
				defer os.Remove(policyFilePath) // Clean up policy file
			} else {
				// For missing file test case, policyFilePath remains empty
				// This ensures `exec.Command` gets an empty string, simulating missing file
				policyFilePath = "" 
			}

			outputCsvPath := filepath.Join(testDir, testOutputFile)
			defer os.Remove(outputCsvPath) // Clean up output CSV file

			cmdArgs := []string{"run", srcMainGo}
			if policyFilePath != "" {
				cmdArgs = append(cmdArgs, "-p", policyFilePath)
			}
			cmdArgs = append(cmdArgs, "-o", outputCsvPath)
			
			cmd := exec.Command("go", cmdArgs...)
			
			// Capture stdout and stderr
			stdoutStderr, err := cmd.CombinedOutput()
			
			if tc.shouldPass {
				if err != nil {
					t.Fatalf("Test '%s' failed unexpectedly: %v\nOutput: %s", tc.name, err, stdoutStderr)
				}
				if cmd.ProcessState.ExitCode() != tc.expectedExitCode {
					t.Fatalf("Test '%s' exited with code %d, expected %d\nOutput: %s", tc.name, cmd.ProcessState.ExitCode(), tc.expectedExitCode, stdoutStderr)
				}
				if tc.expectOutputExist && !fileExists(outputCsvPath) {
					t.Fatalf("Test '%s' failed: Output CSV file '%s' was not created.", tc.name, outputCsvPath)
				} else if !tc.expectOutputExist && fileExists(outputCsvPath) {
					t.Fatalf("Test '%s' failed: Output CSV file '%s' was unexpectedly created.", tc.name, outputCsvPath)
				}
				
				// Validate CSV content if expected
				if tc.expectOutputExist {
					file, err := os.Open(outputCsvPath)
					if err != nil {
						t.Fatalf("Failed to open output CSV file: %v", err)
					}
					defer file.Close()

					reader := csv.NewReader(file)
					records, err := reader.ReadAll()
					if err != nil {
						t.Fatalf("Failed to read CSV records: %v", err)
					}

					if len(records) < 1 {
						t.Fatalf("Output CSV has no records.")
					}
					
					// Check header
					expectedHeader := []string{"Policy Name", "Current Value", "Recommended Value", "Compliance Status"}
					if !testStringsEqual(records[0], expectedHeader) {
						t.Fatalf("CSV header mismatch. Got: %v, Expected: %v", records[0], expectedHeader)
					}

					// Validate content rows
					foundPolicies := make(map[string]string)
					for i, row := range records[1:] {
						if len(row) != 4 {
							t.Fatalf("Row %d has unexpected number of columns: %v", i+1, row)
						}
						foundPolicies[row[0]] = row[3] // Map Policy Name to Compliance Status
					}

					if len(foundPolicies) != len(tc.expectedCsvRows) {
						t.Fatalf("Number of policies in report mismatch. Got %d, Expected %d", len(foundPolicies), len(tc.expectedCsvRows))
					}

					for policyName, expectedStatus := range tc.expectedCsvRows {
						if actualStatus, ok := foundPolicies[policyName]; !ok || actualStatus != expectedStatus {
							t.Fatalf("Policy '%s' compliance status mismatch. Got: '%s', Expected: '%s'", policyName, actualStatus, expectedStatus)
						}
					}
				}
				logInfo(fmt.Sprintf("Test '%s' passed. Output:\n%s", tc.name, stdoutStderr))
			} else {
				// For failing test cases
				if cmd.ProcessState.ExitCode() == 0 {
					t.Fatalf("Test '%s' passed unexpectedly. Expected non-zero exit code.\nOutput: %s", tc.name, stdoutStderr)
				}
				logInfo(fmt.Sprintf("Test '%s' correctly failed as expected. Exit Code: %d. Output:\n%s", tc.name, cmd.ProcessState.ExitCode(), stdoutStderr))
			}
		})
	}
}

// fileExists checks if a file exists and is not a directory.
func fileExists(filename string) bool {
    info, err := os.Stat(filename)
    if os.IsNotExist(err) {
        return false
    }
    return !info.IsDir()
}

// stringsEqual compares two string slices for equality
func testStringsEqual(a, b []string) bool {
    if len(a) != len(b) {
        return false
    }
    for i, v := range a {
        if v != b[i] {
            return false
        }
    }
    return true
}
