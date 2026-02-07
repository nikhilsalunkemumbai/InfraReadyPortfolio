# Virtual Disk Encryption Checker

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The Virtual Disk Encryption Checker is a Python script designed to audit the encryption status of virtual disks attached to systems. This tool is crucial for ensuring data security and compliance by verifying that sensitive data stored on virtual disks is adequately protected through encryption.

## Features
*   **Disk Information Retrieval:** Gathers details about attached virtual disks (simulated).
*   **Encryption Status Check:** Determines if full-disk encryption (e.g., BitLocker, LUKS, or native VM encryption) is enabled (simulated).
*   **Compliance Reporting:** Generates a report summarizing the encryption status of each virtual disk.

## Getting Started

### Prerequisites
*   Python 3.8+ installed.
*   Access to system or virtualization platform APIs to query disk information (simulated for PoC).

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/04_virtualization_security/20_virtual_disk_encryption_checker
    ```
2.  The script `src/disk_encrypt_checker.py` is ready to be executed.

### Usage
Run the script from its directory, providing the path to system configuration data or target VM information.

```bash
python src/disk_encrypt_checker.py -i "path/to/vm_disk_info.json" -o "sample_output/encryption_report.csv" -v
```

**Arguments:**
*   `-i`, `--input <Path>`: Path to input data (e.g., JSON file with disk details).
*   `-o`, `--output <Path>`: (Optional) Path to save the encryption status report (e.g., `sample_output/encryption_report.csv`). If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To audit virtual disk encryption status from `sample_data/vm_disks.json` and save the report to `sample_output/encryption_report.csv`:

```bash
python src/disk_encrypt_checker.py -i sample_data/vm_disks.json -o sample_output/encryption_report.csv -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction, error handling, and credential management.