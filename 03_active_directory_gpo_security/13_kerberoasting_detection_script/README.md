# Kerberoasting Detection Script

## Overview
**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
The `Kerberoasting Detection Script` is a Python script designed to identify potential Kerberoasting vulnerabilities within an Active Directory environment. It helps security professionals proactively detect and mitigate a common attack technique where attackers exploit legitimate Kerberos functionality to extract hashed service account passwords for offline cracking.

## Features
*   **SPN Enumeration:** Queries Active Directory to find user accounts that have Service Principal Names (SPNs) registered.
*   **Target Identification:** Helps identify potential service accounts that could be vulnerable to Kerberoasting attacks.
*   **Output to CSV:** Exports the findings to a CSV file for further analysis, reporting, or integration with other security tools.
*   **Command-Line Interface:** Easy to use via command-line arguments for specifying domain controllers and output files.

## Usage

### Arguments
*   `-d`, `--domain_controller`: (Required) Hostname or IP address of a Domain Controller to query.
*   `-o`, `--output_file`: (Optional) Path to a CSV file to save the findings. Defaults to `kerberoasting_report.csv`.

### Example
To scan `dc01.yourdomain.local` and save the report to `kerberoasting_report.csv`:
```bash
python kerberoasting_detection.py -d dc01.yourdomain.local -o kerberoasting_report.csv
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

---

## ⚠️ Important Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments**.
