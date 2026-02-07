# Backup Integrity Verifier

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The Backup Integrity Verifier is a Python script designed to test the integrity of backups by simulating a restoration process within an isolated environment. This tool is crucial for disaster recovery planning, ensuring that backups are not only stored but are reliably restorable and contain the expected data.

## Features
*   **Backup Restoration Simulation:** Simulates the restoration of backup files to an isolated environment.
*   **Data Verification:** Performs basic checks on the restored data to confirm integrity.
*   **Status Reporting:** Generates a report indicating the success or failure of the restoration and verification process.

## Getting Started

### Prerequisites
*   Python 3.8+ installed.
*   A simulated or isolated environment for restoration testing.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/05_backup_disaster_recovery_security/21_backup_integrity_verifier
    ```
2.  The script `src/backup_verifier.py` is ready to be executed.

### Usage
Run the script from its directory, providing the path to the backup file and isolation environment configuration.

```bash
python src/backup_verifier.py -backup backup.zip -env sandbox -o sample_output/restore_test_report.txt -v
```

**Arguments:**
*   `-backup <Path>`: Path to the backup file to test.
*   `-env <String>`: Name or configuration for the isolated test environment (e.g., 'sandbox', 'vm-template').
*   `-o`, `--output <Path>`: (Optional) Path to save the restoration test report. If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To test the integrity of a backup file named `production_db.bak` using a 'sandbox' environment and save the report to `sample_output/restore_test_report.txt`:

```bash
python src/backup_verifier.py \
    -backup backups/production_db.bak \
    -env sandbox \
    -o sample_output/restore_test_report.txt \
    -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction, error handling, and security (e.g., secure credential management for environment access).