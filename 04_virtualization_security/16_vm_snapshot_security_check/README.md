# VM Snapshot Security Check

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

This PowerShell script is a demonstration tool designed to audit virtual machine snapshots within a virtualization environment (like VMware vCenter or Hyper-V). It identifies snapshots that are older than a specified threshold (e.g., 30 days) and flags them as potential security risks. Old snapshots can pose a security concern as they might represent rollback points to vulnerable system states, or if unmanaged, could become targets for attackers.

## Features
*   **Snapshot Age Analysis:** Identifies virtual machine snapshots based on their creation date.
*   **Risk Assessment:** Flags snapshots older than a configurable threshold (e.g., 30 days) as potential security risks.
*   **Reporting:** Generates a list of identified old snapshots, their age, and the associated VM for review and cleanup.
*   **PowerShell Based:** Leverages native PowerShell cmdlets for interacting with virtualization platforms (simulated for this PoC).

## Getting Started

### Prerequisites
*   A Windows machine with PowerShell 5.1+ and administrative privileges.
*   Access to a virtualization environment (e.g., vCenter, Hyper-V) or the ability to simulate its output.
*   The relevant PowerShell modules for your virtualization platform (e.g., VMware PowerCLI or Hyper-V modules).

### Installation
1.  Navigate to the tool's directory:
    ```powershell
    cd phase0/04_virtualization_security/16_vm_snapshot_security_check
    ```
2.  The script `src/vm_snapshot_security_check.ps1` is ready to be executed.

### Usage
Run the script from an administrative PowerShell prompt.

```powershell
.\src\vm_snapshot_security_check.ps1 -DaysOld 30 -OutputPath "sample_output\snapshot_report.csv" -Verbose
```

**Arguments:**
*   `-DaysOld <Int>`: (Required) The age threshold in days for flagging snapshots (e.g., 30).
*   `-OutputPath <Path>`: (Optional) Specifies the full path to save the snapshot report (e.g., `"sample_output\snapshot_report.csv"`). If not provided, output is directed to `stdout`.
*   `-Verbose`: (Optional) Enables verbose output, displaying detailed informational messages during execution.

## Example
To audit snapshots older than 30 days and save the report to `sample_output/snapshot_report.csv`:

```powershell
.\src\vm_snapshot_security_check.ps1 -DaysOld 30 -OutputPath "sample_output\snapshot_report.csv" -Verbose
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction and error handling.
