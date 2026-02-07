# Backup Encryption Status Reporter

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The Backup Encryption Status Reporter is a PowerShell script designed to audit the encryption status of backup files and storage locations. Ensuring that backups are encrypted is a critical security control for data confidentiality and integrity, especially in the context of ransomware protection and regulatory compliance. This tool helps identify unencrypted or inadequately protected backup data.

## Features
*   **Backup Location Scanning:** Targets specified paths for backup files and directories.
*   **Encryption Status Check:** Verifies if encryption is enabled for backup data.
*   **Security Policy Compliance:** Audits against defined standards for backup encryption.
*   **Reporting:** Generates a report detailing encryption status and potential risks.

## Getting Started

### Prerequisites
*   A Windows machine with PowerShell 5.1 or later.
*   Appropriate permissions to access backup storage locations.

### Installation
1.  Navigate to the tool's directory:
    ```powershell
    cd phase0/05_backup_disaster_recovery_security/25_backup_encryption_status_reporter
    ```
2.  The script `src/backup_encryption_status_reporter.ps1` is ready to be executed.

### Usage
Run the script from its directory using PowerShell.

```powershell
.\src\backup_encryption_status_reporter.ps1 -BackupPath "F:\Backups" -OutputFile "sample_output\encryption_report.csv" -Verbose
```

**Arguments:**
*   `-BackupPath <String>`: (Required) Path to the backup files or directories to audit.
*   `-OutputFile <String>`: (Optional) Path to save the encryption status report. If not provided, output is directed to `stdout`.
*   `-Verbose`: (Optional) Enables verbose output, displaying detailed informational messages during execution.

## Example
To audit the encryption status of backups in `F:\Backups` and save the report to `sample_output/encryption_report.csv`:

```powershell
.\src\backup_encryption_status_reporter.ps1 -BackupPath "F:\Backups" -OutputPath "sample_output\encryption_report.csv" -Verbose
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction, error handling, and security.