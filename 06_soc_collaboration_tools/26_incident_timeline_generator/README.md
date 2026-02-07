# Incident Timeline Generator

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The Incident Timeline Generator is a Python script designed to parse log files or other timestamped event data and construct a chronological timeline of an incident. This tool is invaluable for Security Operations Center (SOC) analysts to reconstruct the sequence of events during an investigation, understand the attack progression, and generate concise reports for stakeholders.

## Features
*   **Log Parsing:** Reads and parses various log formats (e.g., CSV, JSON - starting with CSV).
*   **Event Sorting:** Organizes extracted events chronologically based on timestamps.
*   **Timeline Construction:** Formats sorted events into a readable incident timeline.
*   **Output Formats:** Supports outputting the timeline to the console or a file.

## Getting Started

### Prerequisites
*   Python 3.8+ installed.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/06_soc_collaboration_tools/26_incident_timeline_generator
    ```
2.  The script `src/incident_timeline.py` is ready to be executed.

### Usage
Run the script from its directory, providing the path to the log file(s) and an optional output file.

```bash
python src/incident_timeline.py -logs "logs/auth.log,logs/sysmon.evtx" -o timeline.txt -v
```

**Arguments:**
*   `-logs <String>`: (Required) Comma-separated list of paths to log files or directories containing logs.
*   `-o`, `--output <Path>`: (Optional) Path to save the generated timeline report. If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To generate a timeline from authentication and Sysmon logs, saving it to `sample_output/incident_timeline.txt`:

```bash
python src/incident_timeline.py \
    -logs "sample_data/auth.log,sample_data/sysmon.evtx" \
    -o sample_output/incident_timeline.txt \
    -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual log parsing, error handling, and security.