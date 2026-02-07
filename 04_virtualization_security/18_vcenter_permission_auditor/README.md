# vCenter Permission Auditor

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY

The vCenter Permission Auditor is a Go-based command-line tool designed to audit user and group permissions within a VMware vCenter environment. This tool helps identify overly permissive roles or assignments that could pose a security risk, ensuring adherence to the principle of least privilege.

## Features
*   **Permission Enumeration:** Retrieves detailed permission information for users and groups within vCenter (simulated).
*   **Role Analysis:** Identifies custom or predefined roles and their assigned privileges.
*   **Over-Privilege Detection:** Flags roles or direct assignments that grant excessive privileges.
*   **Reporting:** Generates a report detailing permission findings and potential risks.

## Getting Started

### Prerequisites
*   Go (version 1.19 or higher) installed on your system.
*   Access to vCenter API (this PoC may use simulated data or configuration files).

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/04_virtualization_security/18_vcenter_permission_auditor
    ```
2.  Build the tool:
    ```bash
    go build -o vcenter_permission_auditor src/main.go
    ```

### Usage
Run the tool from its directory, providing vCenter connection details or configuration paths.

```bash
./vcenter_permission_auditor -vcenter_url https://your-vcenter.local -username admin -password 'changeme' -output sample_output/vcenter_permissions.csv
```

**Arguments:**
*   `-vcenter_url`: URL of the vCenter server.
*   `-username`: Username for vCenter authentication.
*   `-password`: Password for vCenter authentication.
*   `-output`: (Optional) Path to save the permission report. If not provided, output is printed to console.
*   `-verbose`: (Optional) Enable verbose output.

## Example
To audit permissions for a vCenter server and save the report to `sample_output/vcenter_permissions.csv`:

```bash
./vcenter_permission_auditor -vcenter_url https://vcenter.corp.local -username admin -password 'VMwareAdmin123!' -o sample_output/vcenter_permissions.csv -v
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
---

## Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments** without significant modifications for actual environment interaction, error handling, and security (e.g., credential management).