# ESXi Host Hardening Checker

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY
The ESXi Host Hardening Checker is a Python script designed to audit the security configuration of VMware ESXi hosts against common hardening best practices. This tool helps virtualization administrators identify misconfigurations that could expose the hypervisor to security risks, ensuring the integrity of the virtualized infrastructure.

## Features
*   **Configuration Auditing:** Checks critical security settings on ESXi hosts (simulated).
*   **Baseline Compliance:** Compares current configurations against a predefined set of secure hardening rules (simulated).
*   **Reporting:** Generates a report detailing compliance status and deviations.

## Getting Started

### Prerequisites
*   Python 3.8+ installed.
*   Access to ESXi host configuration data (e.g., via API, exported files, or simulated data for PoC).

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/04_virtualization_security/17_esxi_host_hardening_checker
    ```
2.  The script `src/esxi_checker.py` is ready to be executed.

### Usage
Run the script from its directory, providing the path to the ESXi configuration data and an optional output file.

```bash
python src/esxi_checker.py -i sample_data/esxi_config.json -o sample_output/esxi_hardening_report.csv -v
```

**Arguments:**
*   `-i`, `--input <Path>`: Path to the input file containing ESXi configuration data (e.g., JSON or YAML).
*   `-o`, `--output <Path>`: (Optional) Path to save the audit report (e.g., `sample_output/esxi_hardening_report.csv`). If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To audit ESXi host hardening from `sample_data/esxi_config.json` and save the report to `sample_output/esxi_hardening_report.csv`:

```bash
python src/esxi_checker.py -i sample_data/esxi_config.json -o sample_output/esxi_hardening_report.csv -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction and error handling.