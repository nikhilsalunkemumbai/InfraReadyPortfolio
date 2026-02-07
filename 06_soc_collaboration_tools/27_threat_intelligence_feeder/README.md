# Threat Intelligence Feeder

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The Threat Intelligence Feeder is a Go-based command-line tool designed to fetch threat intelligence data from various sources (simulated) and format it into a unified structure suitable for ingestion into Security Information and Event Management (SIEM) systems or other security platforms. This tool helps automate the process of operationalizing threat intelligence.

## Features
*   **Feed Fetching:** Retrieves data from multiple threat intelligence feeds (simulated).
*   **Data Normalization:** Parses and normalizes indicators (e.g., IPs, hashes, domains) into a consistent format.
*   **SIEM-Ready Output:** Formats the aggregated data into JSON, suitable for SIEM ingestion.
*   **Command-Line Interface:** Easy to use via command-line arguments for specifying feeds and output files.

## Getting Started

### Prerequisites
*   Go (version 1.19 or higher) installed on your system.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/06_soc_collaboration_tools/27_threat_intelligence_feeder
    ```
2.  Build the tool:
    ```bash
    go build -o threat_intelligence_feeder.exe src/main.go
    ```

### Usage
Run the tool from its directory, providing details about the threat intelligence feeds and output format.

```bash
./threat_intelligence_feeder.exe -feeds abuseipdb,virustotal -output splunk_format.json -v
```

**Arguments:**
*   `-feeds <String>`: Comma-separated list of threat intelligence feeds to fetch from (e.g., "abuseipdb,virustotal,urlscan").
*   `-output <Path>`: Path to save the formatted JSON output.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To fetch data from 'abuseipdb' and 'virustotal' feeds, and save the formatted JSON output to `splunk_format.json`:

```bash
./threat_intelligence_feeder.exe -feeds abuseipdb,virustotal -output splunk_format.json -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual feed integration, error handling, and security (e.g., API key management).