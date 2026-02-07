# Ransomware Protection Check

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The Ransomware Protection Check is a Go-based command-line tool designed to verify the ransomware protection mechanisms of backup systems. It checks for the presence and proper configuration of features like immutability, air-gapping, or WORM (Write Once, Read Many) compliance, which are critical for ensuring backups remain safe from ransomware encryption and deletion.

## Features
*   **Backup System Checks:** Verifies ransomware protection features on specified backup systems (simulated).
*   **Immutability & Air-Gap Validation:** Checks for configurations that make backups immutable or air-gapped.
*   **WORM Compliance:** Assesses compliance with Write Once, Read Many principles.
*   **Reporting:** Generates a report on the detected protection measures and any identified risks.

## Getting Started

### Prerequisites
*   Go (version 1.19 or higher) installed on your system.
*   Access to backup system APIs or configuration data (simulated for PoC).

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/05_backup_disaster_recovery_security/23_ransomware_protection_check
    ```
2.  Build the tool:
    ```bash
    go build -o ransomware_check.exe src/main.go
    ```

### Usage
Run the tool from its directory, providing details about the backup system to check.

```bash
./ransomware_check.exe -system commvault -report sample_output/ransomware_protection_report.txt -v
```

**Arguments:**
*   `-system <String>`: (Required) Name or identifier of the backup system to check (e.g., "commvault", "veeam", "s3-immutable").
*   `-report <Path>`: (Optional) Path to save the protection report. If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To check ransomware protection for a 'commvault' backup system and save the report to `sample_output/ransomware_protection_report.txt`:

```bash
./ransomware_check.exe -system commvault -report sample_output/ransomware_protection_report.txt -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual system integration, error handling, and security.