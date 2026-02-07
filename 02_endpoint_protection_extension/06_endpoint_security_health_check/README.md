# Endpoint Security Health Check

**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
**This is a portfolio artifact (for portfolio context) and contains no copyrighted material.**
**Part of the Cybersecurity Tools Portfolio - Phase 0: Infrastructure Tools**

## Overview
The Endpoint Security Health Check is a C# .NET console application designed to perform a basic security health check on a Windows endpoint. It assesses critical security configurations such as antivirus status, firewall settings, basic patch level, and User Account Control (UAC) status, providing a consolidated view of the endpoint's security posture.

## Features
*   **Antivirus Status:** Checks if antivirus is enabled and up-to-date.
*   **Windows Firewall:** Verifies firewall status for different network profiles.
*   **Patch Level:** Reports the last update date of the system.
*   **UAC Status:** Confirms User Account Control is enabled.
*   **Consolidated Reporting:** Generates a summary report of the health checks.

## Getting Started

### Prerequisites
*   .NET 6.0 SDK or higher installed on your system.
*   A Windows operating system (Windows 10/11 or Server) to run the tool.

### Installation
1.  Navigate to the tool's directory:
    ```bash
    cd phase0/02_endpoint_protection_extension/06_endpoint_security_health_check
    ```
2.  Restore NuGet packages:
    ```bash
    dotnet restore
    ```
3.  Build the application:
    ```bash
    dotnet build
    ```

### Usage
Run the compiled application from its `bin/Debug/net6.0/` (or `bin/Release/net6.0/`) directory.

```bash
.\bin\Debug\net6.0\EndpointSecurityHealthCheck.exe -o sample_output\health_report.txt --verbose
```

**Arguments:**
*   `-o`, `--output <Path>`: (Optional) Specifies the path to save the health report (e.g., `sample_output/health_report.txt`). If not provided, output is printed to console.
*   `--verbose`: (Optional) Enable verbose output, showing detailed checks.

## Example
To perform a security health check and save the report to `sample_output/health_report.txt`:

```bash
.\bin\Debug\net6.0\EndpointSecurityHealthCheck.exe -o sample_output\health_report.txt --verbose
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.
