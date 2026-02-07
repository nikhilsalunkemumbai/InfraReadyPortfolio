# Endpoint Isolation Script

**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
**This is a portfolio artifact (for portfolio context) and contains no copyrighted material.**
**Part of the Cybersecurity Tools Portfolio - Phase 0: Infrastructure Tools**

## Overview
The Endpoint Isolation Script is a PowerShell tool designed to automate the rapid isolation of a Windows endpoint from the network. This capability is crucial during a security incident to contain threats and prevent lateral movement. The script leverages Windows Defender Firewall to block network traffic, with configurable exceptions for essential management communication, and includes a mechanism to restore network connectivity.

## Features
*   **Network Isolation:** Configures Windows Defender Firewall to block all inbound and outbound traffic.
*   **Configurable Exceptions:** Allows specifying a management IP address and port to maintain essential communication during isolation.
*   **Network Restoration:** Reverts isolation changes to restore normal network connectivity.
*   **Verbose Output & Logging:** Provides detailed console output and logs actions to a file for auditing.

## Getting Started

### Prerequisites
*   Windows operating system (Workstation or Server).
*   PowerShell 5.1 or PowerShell Core installed.
*   Administrative privileges are required to modify firewall rules.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/02_endpoint_protection_extension/09_endpoint_isolation_script
    ```
2.  The script `src/endpoint_isolation_script.ps1` is ready to be executed.

### Usage
Run the script from its directory using PowerShell. Administrative privileges are required.

**To Isolate an Endpoint:**
This will block all traffic except to `192.168.1.1` on port `5985`.

```powershell
.\src\endpoint_isolation_script.ps1 -Isolate -ManagementIP "192.168.1.1" -ManagementPort 5985 -LogFile "sample_output/isolation_log.txt" -Verbose
```

**To Restore Network Connectivity:**

```powershell
.\src\endpoint_isolation_script.ps1 -Restore -LogFile "sample_output/isolation_log.txt" -Verbose
```

**Arguments:**
*   `-Isolate`: (Switch) Initiates network isolation.
*   `-Restore`: (Switch) Restores network connectivity by removing isolation rules.
*   `-ManagementIP <string>`: (Optional, with `-Isolate`) Specifies an IP address to allow traffic to/from during isolation (e.g., your management server).
*   `-ManagementPort <int>`: (Optional, with `-Isolate`) Specifies a port to allow traffic on during isolation (e.g., for EDR agent communication).
*   `-LogFile <string>`: (Optional) Path to a log file for recording script actions.
*   `-Verbose`: (Switch) Enables detailed console output.

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
