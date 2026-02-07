# EDR Alert Enricher

**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
**This is a portfolio artifact (for portfolio context) and contains no copyrighted material.**
**Part of the Cybersecurity Tools Portfolio - Phase 0: Infrastructure Tools**

## Overview
The EDR Alert Enricher is a Go-based command-line tool designed to enhance Endpoint Detection and Response (EDR) alerts with valuable contextual information. By integrating simulated threat intelligence and asset management data, this tool transforms raw alerts into actionable insights, aiding security analysts in faster triage and incident response.

## Features
*   **EDR Alert Ingestion:** Processes simulated EDR alerts provided in JSON format.
*   **Threat Intelligence Lookup:** Enriches alerts with simulated threat intelligence, flagging known malicious indicators.
*   **Asset Context Integration:** Adds details about affected assets (e.g., owner, criticality) using simulated asset management data.
*   **JSON Output:** Generates a new JSON file with the original alert and all enriched data, or prints to console.

## Getting Started

### Prerequisites
*   Go (version 1.19 or higher) installed on your system.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/02_endpoint_protection_extension/08_edr_alert_enricher
    ```
2.  Build the tool:
    ```bash
    go build -o edr_alert_enricher.exe src/main.go
    ```

### Usage
Run the tool from its directory, providing the path to the input EDR alert JSON file and an optional output file.

```bash
./edr_alert_enricher.exe \
    -i sample_data/alert.json \
    -o sample_output/enriched_alert.json \
    -v
```

**Arguments:**
*   `-i`, `--input <Path>`: Path to the input JSON EDR alert file.
*   `-o`, `--output <Path>`: (Optional) Path to save the enriched JSON EDR alert file. If not provided, output is printed to console.
*   `-v`, `--verbose`: (Optional) Enable verbose output, showing detailed processing steps.

## Example
To enrich an alert from `sample_data/alert.json` and save the result to `sample_output/enriched_alert.json`:

```bash
./edr_alert_enricher.exe \
    -i sample_data/alert.json \
    -o sample_output/enriched_alert.json \
    -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

