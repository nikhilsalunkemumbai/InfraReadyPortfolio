# SOC Handover Report Generator

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The SOC Handover Report Generator is a PowerShell script designed to automate the creation of shift handover reports. It aggregates critical information from active security incidents and ticket systems, presenting it in a clear, chronological format for efficient handoff between SOC shifts. This tool aims to improve communication and ensure continuity in incident response.

## Features
*   **Incident Aggregation:** Collects data from active security incidents.
*   **Data Formatting:** Organizes incident details into a structured report.
*   **Shift Handoff Focus:** Prioritizes information crucial for the next shift's awareness.
*   **Output Flexibility:** Supports output to console or a file.

## Getting Started

### Prerequisites
*   A Windows machine with PowerShell 5.1 or later.
*   Access to incident management systems or log data sources (simulated for PoC).

### Installation
1.  Navigate to the tool's directory:
    ```powershell
    cd phase0/06_soc_collaboration_tools/28_soc_handover_report_generator
    ```
2.  The script `src/soc_handover_report_generator.ps1` is ready to be executed.

### Usage
Run the script from its directory using PowerShell.

```powershell
.\src\soc_handover_report_generator.ps1 -Shift "Day" -Analyst "Alice Smith" -OutputFile "sample_output/SOC_Handoff_Day_20260205.txt" -Verbose
```

**Arguments:**
*   `-Shift <String>`: (Required) The shift for which the report is generated (e.g., "Day", "Night", "Weekend").
*   `-Analyst <String>`: (Required) The name of the analyst performing the handover.
*   `-OutputFile <String>`: (Optional) Path to save the handover report. If not provided, output is directed to `stdout`.
*   `-Verbose`: (Optional) Enables verbose output, displaying detailed informational messages during execution.

## Example
To generate a handover report for the 'Day' shift by 'Alice Smith', saving it to `sample_output/SOC_Handoff_Day_20260205.txt`:

```powershell
.\src\soc_handover_report.ps1 -Shift "Day" -Analyst "Alice Smith" -OutputFile "sample_output/SOC_Handoff_Day_20260205.txt" -Verbose
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual system integration, error handling, and security.