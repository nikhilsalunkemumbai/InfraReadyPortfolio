# VM Network Security Check

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The VM Network Security Check is a PowerShell script designed to audit the network configurations of virtual machines within a virtualization environment (simulated). It identifies potential security misconfigurations in VM network adapters, such as insecure firewall rules or unmonitored network interfaces, contributing to a secure and compliant virtual infrastructure.

## Features
*   **Network Configuration Auditing:** Checks critical network settings for virtual machines (simulated).
*   **Firewall Rule Verification:** Audits local firewall rules applied to VM network interfaces.
*   **Isolation Status:** Identifies VMs that may be unintentionally isolated or improperly exposed.
*   **Reporting:** Generates a report detailing network security findings.

## Getting Started

### Prerequisites
*   A Windows machine with PowerShell 5.1 or later.
*   Access to virtualization environment configuration data (simulated or exported for PoC).

### Installation
1.  Navigate to the tool's directory:
    ```powershell
    cd phase0/04_virtualization_security/19_vm_network_security_check
    ```
2.  The script `src/vm_network_security_check.ps1` is ready to be executed.

### Usage
Run the script from its directory using PowerShell.

```powershell
.\src\vm_network_security_check.ps1 -VMName "MyVM" -OutputPath "sample_output\vm_network_report.txt" -Verbose
```

**Arguments:**
*   `-VMName <String>`: (Required) The name of the virtual machine to check.
*   `-OutputPath <Path>`: (Optional) Specifies the path to save the network security report. If not provided, output is directed to `stdout`.
*   `-Verbose`: (Optional) Enables verbose output, displaying detailed informational messages during execution.

## Example
To check the network security for a VM named "WebServer01" and save the report to `sample_output/vm_network_report.txt`:

```powershell
.\src\vm_network_security_check.ps1 -VMName "WebServer01" -OutputPath "sample_output\vm_network_report.txt" -Verbose
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction and error handling.
