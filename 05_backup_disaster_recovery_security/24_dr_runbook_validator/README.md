# DR Runbook Validator

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The DR Runbook Validator is a Python script designed to validate Disaster Recovery (DR) runbooks. It checks runbooks for completeness, logical flow, and dependencies, and can simulate the execution of steps to verify the runbook's logic. This ensures that DR plans are accurate, actionable, and reliable when needed most.

## Features
*   **Runbook Parsing:** Reads DR runbook files (e.g., YAML, Markdown) to parse steps and dependencies.
*   **Step Validation:** Checks for completeness and clarity of individual DR steps.
*   **Dependency Verification:** Identifies missing prerequisites or inter-step dependencies.
*   **Simulated Execution:** Provides a mechanism to simulate the execution of runbook steps to validate the logic and flow.
*   **Reporting:** Generates a report on the validation results, highlighting potential issues.

## Getting Started

### Prerequisites
*   Python 3.8+ installed.
*   Access to DR runbook files (e.g., YAML, Markdown) and potentially a simulated environment configuration.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/05_backup_disaster_recovery_security/24_dr_runbook_validator
    ```
2.  The script `src/dr_validator.py` is ready to be executed.

### Usage
Run the script from its directory, providing the path to the DR runbook file and isolation environment configuration.

```bash
python src/dr_validator.py -runbook dr_plan.yaml -env sandbox -o sample_output/dr_validation_report.txt -v
```

**Arguments:**
*   `-runbook <Path>`: (Required) Path to the DR runbook file (e.g., YAML, Markdown).
*   `-env <String>`: Name or configuration for the isolated test environment (e.g., 'sandbox', 'vm-template'). Used for simulated execution.
*   `-o`, `--output <Path>`: (Optional) Path to save the validation report. If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To validate a DR runbook `dr_plan.yaml` using a 'sandbox' environment and save the report to `sample_output/dr_validation_report.txt`:

```bash
python src/dr_validator.py \
    -runbook dr_plan.yaml \
    -env sandbox \
    -o sample_output/dr_validation_report.txt \
    -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction, error handling, and security.