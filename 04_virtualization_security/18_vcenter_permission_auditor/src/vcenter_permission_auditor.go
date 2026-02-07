// vcenter_permission_auditor.go
//
// Demonstration Artifact: vCenter Permission Auditor
// --------------------------------------------------
// This tool audits a CSV export of vCenter permissions to identify
// potentially risky role assignments. It is intended for portfolio
// demonstration purposes only and is not production-ready.

package main

import (
	"encoding/csv"
	"flag"
	"fmt"
	"os"
	"strings"
)

// PermissionRecord represents a single permission entry from the CSV.
type PermissionRecord struct {
	Entity string
	User   string
	Role   string
}

// Global verbose flag
var verbose bool

func main() {
	// Command-line arguments
	permissionsFile := flag.String("permissions-file", "", "Path to CSV file containing vCenter permissions")
	riskyRolesArg := flag.String("risky-roles", "", "Comma-separated list of risky role names")
	flag.BoolVar(&verbose, "verbose", false, "Enable verbose output")
	flag.BoolVar(&verbose, "v", false, "Enable verbose output (shorthand)")
	flag.Parse()

	// Validate required arguments
	if *permissionsFile == "" {
		fatalError("Missing required argument: -permissions-file")
	}
	if *riskyRolesArg == "" {
		fatalError("Missing required argument: -risky-roles")
	}

	logInfo("Starting vCenter Permission Auditor")

	// Parse risky roles
	riskyRoles := parseRiskyRoles(*riskyRolesArg)
	logInfo(fmt.Sprintf("Loaded %d risky roles", len(riskyRoles)))

	// Read permissions from CSV
	records, err := readPermissionsCSV(*permissionsFile)
	if err != nil {
		fatalError(err.Error())
	}
	logInfo(fmt.Sprintf("Read %d permission records", len(records)))

	// Audit permissions
	riskyFindings := auditPermissions(records, riskyRoles)

	// Output results
	printReport(riskyFindings)

	logInfo("Audit completed")
}

// parseRiskyRoles parses the comma-separated risky roles string.
func parseRiskyRoles(input string) map[string]bool {
	roles := make(map[string]bool)
	parts := strings.Split(input, ",")
	for _, role := range parts {
		normalized := strings.TrimSpace(strings.ToLower(role))
		if normalized != "" {
			roles[normalized] = true
		}
	}
	return roles
}

// readPermissionsCSV reads and parses the permissions CSV file.
func readPermissionsCSV(path string) ([]PermissionRecord, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, fmt.Errorf("[ERROR] failed to open permissions file: %v", err)
	}
	defer file.Close()

	reader := csv.NewReader(file)
	reader.TrimLeadingSpace = true

	rows, err := reader.ReadAll()
	if err != nil {
		return nil, fmt.Errorf("[ERROR] failed to read CSV data: %v", err)
	}

	var records []PermissionRecord
	for i, row := range rows {
		if len(row) < 3 {
			logWarning(fmt.Sprintf("Skipping malformed CSV row %d: %#v", i+1, row))
			continue
		}

		record := PermissionRecord{
			Entity: strings.TrimSpace(row[0]),
			User:   strings.TrimSpace(row[1]),
			Role:   strings.TrimSpace(row[2]),
		}
		records = append(records, record)
	}

	return records, nil
}

// auditPermissions identifies permissions with risky roles.
func auditPermissions(records []PermissionRecord, riskyRoles map[string]bool) []PermissionRecord {
	var findings []PermissionRecord

	for _, record := range records {
		roleKey := strings.ToLower(record.Role)
		if riskyRoles[roleKey] {
			logInfo(fmt.Sprintf("Flagged risky role: user=%s role=%s entity=%s",
				record.User, record.Role, record.Entity))
			findings = append(findings, record)
		}
	}

	return findings
}

// printReport prints the audit findings to stdout.
func printReport(findings []PermissionRecord) {
	if len(findings) == 0 {
		fmt.Println("No risky role assignments found.")
		return
	}

	fmt.Println("Risky vCenter Role Assignments Detected:")
	fmt.Println("--------------------------------------------------")
	for _, f := range findings {
		fmt.Printf("User: %s | Role: %s | Entity: %s\n", f.User, f.Role, f.Entity)
	}
}

// logInfo prints informational messages when verbose mode is enabled.
func logInfo(message string) {
	if verbose {
		fmt.Fprintln(os.Stderr, "[INFO]", message)
	}
}

// logWarning prints warning messages to stderr.
func logWarning(message string) {
	fmt.Fprintln(os.Stderr, "[WARNING]", message)
}

// fatalError prints an error message and exits the program.
func fatalError(message string) {
	fmt.Fprintln(os.Stderr, "[ERROR]", message)
	os.Exit(1)
}
