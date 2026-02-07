# Backup File Permission Checker

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The Backup File Permission Checker is a PowerShell script designed to audit the permissions of backup files and directories. Proper permissions are critical for ensuring that backups are protected from unauthorized access, modification, or deletion, thus safeguarding data availability and integrity. This tool helps identify and report on misconfigured permissions.

## Features
*   **Path Auditing:** Accepts a path to backup files or directories for analysis.
*   **Permission Analysis:** Retrieves and inspects file/folder permissions (ACLs).
*   **Security Standard Compliance:** Compares permissions against defined security standards (e.g., no world-readable, appropriate ownership).
*   **Reporting:** Generates a report detailing permission findings and potential security risks.

## Getting Started

### Prerequisites
*   A Windows machine with PowerShell 5.1 or later.
*   Administrative privileges may be required to access all file system objects.

### Installation
1.  Navigate to the tool's directory:
    ```powershell
    cd phase0/05_backup_disaster_recovery_security/22_backup_file_permission_checker
    ```
2.  The script `src/backup_file_permission_checker.ps1` is ready to be executed.

### Usage
Run the script from its directory using PowerShell.

```powershell
.\src\backup_file_permission_checker.ps1 -Path "F:\Backups\ProdData" -OutputFile "sample_output\backup_permissions.csv" -Verbose
```

**Arguments:**
*   `-Path <String>`: (Required) Path to the backup file or directory to audit.
*   `-OutputFile <String>`: (Optional) Path to save the permission audit report. If not provided, output is directed to `stdout`.
*   `-Verbose`: (Optional) Enables verbose output, displaying detailed informational messages during execution.

## Example
To audit permissions for the backup directory `F:\Backups\ProdData` and save the report to `sample_output/backup_permissions.csv`:

```powershell
.\src\backup_file_permission_checker.ps1 -Path "F:\Backups\ProdData" -OutputPath "sample_output\backup_permissions.csv" -Verbose
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction, error handling, and security.