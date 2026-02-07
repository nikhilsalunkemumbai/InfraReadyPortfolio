# False Positive Tracker

## Overview
**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
The `False Positive Tracker` is a Python-based command-line tool that analyzes a CSV of security alerts and reports false positive rates grouped by signature name. Its primary goal is to help security teams identify "noisy" alert signatures that are generating a high volume of false positives, enabling them to prioritize tuning efforts.

## Features
*   **CSV Ingestion:** Reads security alerts from a standard CSV file.
*   **False Positive Calculation:** Groups alerts by signature name and calculates the false positive rate for each.
*   **Report Generation:** Outputs a clean, sorted CSV report to standard output, suitable for further analysis or dashboarding.
*   **Verbose Logging:** Includes optional verbose logging to show processing steps and warnings.

## Getting Started

### Prerequisites
*   Python 3.8 or higher installed on your system.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/06_soc_collaboration_tools/29_false_positive_tracker
    ```
2.  The script `src/false_positive_tracker.py` is ready to be executed.

### Usage
```bash
python src/false_positive_tracker.py --alerts-file path/to/your/alerts.csv [-v | --verbose]
```

### Arguments
*   `--alerts-file <path>`: **(Required)** Path to the input CSV file containing security alerts. The CSV must have `alert_id`, `signature_name`, and `status` columns.
*   `-v`, `--verbose`: **(Optional)** Enable verbose informational output to stderr.

## Example
Given an `alerts.csv` with the following content:
```csv
alert_id,signature_name,timestamp,source_ip,dest_ip,status
1,Suspicious Login,2023-10-27T10:00:00Z,1.1.1.1,2.2.2.2,False Positive
2,Port Scan,2023-10-27T10:05:00Z,1.1.1.1,3.3.3.3,False Positive
3,Malware Activity,2023-10-27T10:10:00Z,4.4.4.4,5.5.5.5,True Positive
4,Suspicious Login,2023-10-27T10:15:00Z,1.1.1.1,6.6.6.6,True Positive
5,Suspicious Login,2023-10-27T10:20:00Z,1.1.1.1,7.7.7.7,Investigating
```
Running the tool:
```bash
python src/false_positive_tracker.py --alerts-file alerts.csv
```
Will produce the following output:
```csv
signature_name,total_alerts,false_positives,false_positive_rate
Malware Activity,1,0,0.0000
Port Scan,1,1,1.0000
Suspicious Login,3,1,0.3333
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

---

## ⚠️ Important Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments**.
