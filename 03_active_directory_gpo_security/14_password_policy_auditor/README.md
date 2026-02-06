# Password Policy Auditor

**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**

This Go tool is designed to audit Active Directory password policies for compliance with security best practices. Robust password policies are a fundamental layer of defense against unauthorized access and credential-based attacks. This tool helps identify weaknesses in configured policies that could be exploited.

## Features

*   **Policy Analysis:** Evaluates various Active Directory password policy settings, such as:
    *   Minimum password length
    *   Password complexity requirements
    *   Password history enforcement
    *   Maximum password age
    *   Account lockout thresholds and duration
*   **Compliance Reporting:** Generates a report detailing the current policy settings and highlights areas that may deviate from common security recommendations.
*   **Command-Line Interface:** Easy to use via command-line arguments for specifying input policy data and output report files.

## How It Relates to Cybersecurity

Weak password policies are a primary target for attackers. This tool plays a crucial role in strengthening an organization's security posture by:

*   **Vulnerability Identification:** Pinpointing specific password policy configurations that make user accounts susceptible to brute-force, dictionary attacks, or password guessing.
*   **Risk Mitigation:** Providing actionable insights to administrators, enabling them to harden password policies, thereby reducing the risk of account compromise.
*   **Security Baseline Enforcement:** Helping to ensure that Active Directory password settings meet internal security baselines or industry compliance standards.
*   **Proactive Defense:** Moving beyond reactive security measures by proactively identifying and addressing policy weaknesses before they can be exploited.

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

## Requirements

*   Go (Golang) environment

## Development Status

**Planned** - This tool is currently in the planning phase.
