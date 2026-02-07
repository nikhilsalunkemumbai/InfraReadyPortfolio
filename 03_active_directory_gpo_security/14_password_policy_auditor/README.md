# Password Policy Auditor

## Overview
**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
The `Password Policy Auditor` is a Go tool designed to audit Active Directory password policies for compliance with security best practices. Robust password policies are a fundamental layer of defense against unauthorized access and credential-based attacks. This tool helps identify weaknesses in configured policies that could be exploited.

## Features
*   **Policy Analysis:** Evaluates various Active Directory password policy settings, such as:
    *   Minimum password length
    *   Password complexity requirements
    *   Password history enforcement
    *   Maximum password age
    *   Account lockout thresholds and duration
*   **Compliance Reporting:** Generates a report detailing the current policy settings and highlights areas that may deviate from common security recommendations.
*   **Command-Line Interface:** Easy to use via command-line arguments for specifying input policy data and output report files.

## Usage
Given the "Standard Library Only" constraint, this tool will process pre-exported or simulated password policy data (e.g., from `gpresult` or manual configuration review) rather than directly querying Active Directory.

```bash
go run main.go -policy policy_data.json -output password_policy_report.csv
```

### Arguments
*   `-p`, `--policy`: (Required) Path to a JSON or text file containing Active Directory password policy data.
*   `-o`, `--output_file`: (Optional) Path to a CSV file to save the audit report. Defaults to `password_policy_report.csv`.

### Example
To audit a policy defined in `ad_policy.json` and save the report to `audit_report.csv`:
```bash
go run main.go -p ad_policy.json -o audit_report.csv
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

---

## ⚠️ Important Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments**.
