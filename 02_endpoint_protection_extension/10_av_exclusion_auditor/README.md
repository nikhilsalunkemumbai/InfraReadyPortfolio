# AV Exclusion Auditor

**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
**This is a portfolio artifact (for portfolio context) and contains no copyrighted material.**
**Part of the Cybersecurity Tools Portfolio - Phase 0: Infrastructure Tools**

## Overview
The AV Exclusion Auditor is a Python script designed to audit Antivirus (AV) exclusions defined in a configuration file (simulating exported exclusions) to identify and report potentially risky configurations. This tool helps security analysts assess the security posture of endpoints by highlighting broad or insecure AV exclusion rules that could be exploited by malware.

## Features
*   **Exclusion Parsing:** Reads AV exclusion paths from a JSON configuration file.
*   **Risk Categorization:** Analyzes each exclusion path and assigns a heuristic risk level (High, Medium, Low, Unknown) based on predefined patterns.
*   **Detailed Reporting:** Generates a CSV report summarizing each exclusion, its calculated risk level, and the reason for that risk.

## Getting Started

### Prerequisites
*   Python 3.8 or higher installed on your system.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/02_endpoint_protection_extension/10_av_exclusion_auditor
    ```
2.  The script `src/av_auditor.py` is ready to be executed.

### Usage
Run the script from its directory, providing the path to the input JSON file containing AV exclusions, and an optional output CSV file.

```bash
python src/av_auditor.py \
    -i sample_data/av_exclusions.json \
    -o sample_output/av_audit_report.csv \
    -v
```

**Arguments:**
*   `-i`, `--input <Path>`: Path to the input JSON file containing AV exclusions.
*   `-o`, `--output <Path>`: (Optional) Path to save the audit report (e.g., `sample_output/av_audit_report.csv`). If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To audit AV exclusions from `sample_data/av_exclusions.json` and save the report to `sample_output/av_audit_report.csv`:

```bash
python src/av_auditor.py \
    -i sample_data/av_exclusions.json \
    -o sample_output/av_audit_report.csv \
    -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

