package main

import (
	"bufio"
	"encoding/csv"
	"errors"
	"flag"
	"fmt"
	"os"
	"strconv"
	"strings"
)

type Policy struct {
	Name           string
	CurrentValue   string
	Recommended    string
	Compliant      bool
	ComplianceNote string
}

func logInfo(msg string) {
	fmt.Println("[INFO]", msg)
}

func logError(msg string) {
	fmt.Fprintln(os.Stderr, "[ERROR]", msg)
}

func parsePolicyFile(path string) (map[string]string, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()

	policies := make(map[string]string)
	scanner := bufio.NewScanner(file)
	lineNum := 0

	for scanner.Scan() {
		lineNum++
		line := strings.TrimSpace(scanner.Text())
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		parts := strings.SplitN(line, ":", 2)
		if len(parts) != 2 {
			return nil, fmt.Errorf("invalid format at line %d", lineNum)
		}
		key := strings.TrimSpace(parts[0])
		val := strings.TrimSpace(parts[1])
		policies[key] = val
	}

	if err := scanner.Err(); err != nil {
		return nil, err
	}

	return policies, nil
}

func atoi(val string) (int, error) {
	return strconv.Atoi(strings.TrimSpace(val))
}

func boolFromString(val string) (bool, error) {
	switch strings.ToLower(strings.TrimSpace(val)) {
	case "true", "yes", "enabled", "1":
		return true, nil
	case "false", "no", "disabled", "0":
		return false, nil
	default:
		return false, errors.New("invalid boolean value")
	}
}

func evaluatePolicies(input map[string]string) []Policy {
	var results []Policy

	// Minimum Password Length
	if v, ok := input["MinPasswordLength"]; ok {
		cur, err := atoi(v)
		rec := ">= 12"
		compliant := err == nil && cur >= 12
		note := "Recommendation Met"
		if !compliant {
			note = "Recommendation Not Met"
		}
		results = append(results, Policy{
			Name:           "Minimum Password Length",
			CurrentValue:   v,
			Recommended:    rec,
			Compliant:      compliant,
			ComplianceNote: note,
		})
	}

	// Password Complexity
	if v, ok := input["PasswordComplexity"]; ok {
		cur, err := boolFromString(v)
		rec := "Enabled"
		compliant := err == nil && cur
		note := "Recommendation Met"
		if !compliant {
			note = "Recommendation Not Met"
		}
		results = append(results, Policy{
			Name:           "Password Complexity",
			CurrentValue:   v,
			Recommended:    rec,
			Compliant:      compliant,
			ComplianceNote: note,
		})
	}

	// Password History
	if v, ok := input["PasswordHistory"]; ok {
		cur, err := atoi(v)
		rec := ">= 24"
		compliant := err == nil && cur >= 24
		note := "Recommendation Met"
		if !compliant {
			note = "Recommendation Not Met"
		}
		results = append(results, Policy{
			Name:           "Password History",
			CurrentValue:   v,
			Recommended:    rec,
			Compliant:      compliant,
			ComplianceNote: note,
		})
	}

	// Maximum Password Age
	if v, ok := input["MaxPasswordAgeDays"]; ok {
		cur, err := atoi(v)
		rec := "<= 90"
		compliant := err == nil && cur > 0 && cur <= 90
		note := "Recommendation Met"
		if !compliant {
			note = "Recommendation Not Met"
		}
		results = append(results, Policy{
			Name:           "Maximum Password Age (Days)",
			CurrentValue:   v,
			Recommended:    rec,
			Compliant:      compliant,
			ComplianceNote: note,
		})
	}

	// Account Lockout Threshold
	if v, ok := input["AccountLockoutThreshold"]; ok {
		cur, err := atoi(v)
		rec := "<= 5"
		compliant := err == nil && cur > 0 && cur <= 5
		note := "Recommendation Met"
		if !compliant {
			note = "Recommendation Not Met"
		}
		results = append(results, Policy{
			Name:           "Account Lockout Threshold",
			CurrentValue:   v,
			Recommended:    rec,
			Compliant:      compliant,
			ComplianceNote: note,
		})
	}

	// Account Lockout Duration
	if v, ok := input["AccountLockoutDurationMinutes"]; ok {
		cur, err := atoi(v)
		rec := ">= 15"
		compliant := err == nil && cur >= 15
		note := "Recommendation Met"
		if !compliant {
			note = "Recommendation Not Met"
		}
		results = append(results, Policy{
			Name:           "Account Lockout Duration (Minutes)",
			CurrentValue:   v,
			Recommended:    rec,
			Compliant:      compliant,
			ComplianceNote: note,
		})
	}

	// Reset Lockout Counter
	if v, ok := input["ResetLockoutCounterMinutes"]; ok {
		cur, err := atoi(v)
		rec := ">= 15"
		compliant := err == nil && cur >= 15
		note := "Recommendation Met"
		if !compliant {
			note = "Recommendation Not Met"
		}
		results = append(results, Policy{
			Name:           "Reset Lockout Counter (Minutes)",
			CurrentValue:   v,
			Recommended:    rec,
			Compliant:      compliant,
			ComplianceNote: note,
		})
	}

	return results
}

func writeCSV(path string, policies []Policy) error {
	file, err := os.Create(path)
	if err != nil {
		return err
	}
	defer file.Close()

	writer := csv.NewWriter(file)
	defer writer.Flush()

	header := []string{"Policy Name", "Current Value", "Recommended Value", "Compliance Status"}
	if err := writer.Write(header); err != nil {
		return err
	}

	for _, p := range policies {
		status := "Non-Compliant"
		if p.Compliant {
			status = "Compliant"
		}
		row := []string{p.Name, p.CurrentValue, p.Recommended, status}
		if err := writer.Write(row); err != nil {
			return err
		}
	}

	return nil
}

func main() {
	policyPath := flag.String("policy", "", "Path to policy input file")
	policyPathShort := flag.String("p", "", "Path to policy input file (shorthand)")
	outputPath := flag.String("output", "password_policy_report.csv", "Output CSV file")
	outputPathShort := flag.String("o", "", "Output CSV file (shorthand)")
	flag.Parse()

	if *policyPath == "" && *policyPathShort == "" {
		logError("Policy file path is required")
		os.Exit(1)
	}

	inputPath := *policyPath
	if inputPath == "" {
		inputPath = *policyPathShort
	}

	outPath := *outputPath
	if *outputPathShort != "" {
		outPath = *outputPathShort
	}

	logInfo("Reading policy file")
	policies, err := parsePolicyFile(inputPath)
	if err != nil {
		logError(err.Error())
		os.Exit(2)
	}

	logInfo("Evaluating policies")
	results := evaluatePolicies(policies)

	if len(results) == 0 {
		logError("No valid policies found to evaluate")
		os.Exit(3)
	}

	logInfo("Writing CSV report")
	if err := writeCSV(outPath, results); err != nil {
		logError(err.Error())
		os.Exit(4)
	}

	logInfo("Audit completed successfully")
	os.Exit(0)
}