# AD Security Group Analyzer

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY
The `AD Security Group Analyzer` is a command-line PowerShell utility designed to provide detailed insights into Active Directory security groups. It helps administrators and security professionals understand group memberships, identify nested groups, and ascertain a user's direct group affiliations within an AD environment. This tool is crucial for auditing permissions, identifying potential privilege escalation paths, and maintaining a secure Active Directory infrastructure.

## Features
-   **Group Membership Listing:** Displays all direct members of a specified Active Directory security group.
-   **Nested Group Identification:** Clearly identifies any security groups that are nested within the analyzed group.
-   **User Group Affiliation:** Optionally, determine all security groups a specific user is a direct member of.
-   **Flexible Output:** Output results directly to the console or to a specified file.
-   **Verbose Mode:** Provides detailed informational messages during execution for better understanding of the process.

## Design Constraints & Rationale
This tool adheres to strict design principles to ensure it serves as an effective demonstration artifact:
-   **CLI-only Interface:** Focuses on core PowerShell scripting capabilities without the overhead of a graphical interface.
-   **Standard Active Directory Cmdlets Only:** Leverages only cmdlets available in a standard Windows Server Active Directory environment, avoiding external module dependencies.
-   **Single Purpose:** Dedicated solely to AD security group analysis, promoting modularity and clarity.
-   **Robust Error Handling:** Includes `try/catch` blocks for graceful error management and uses standard exit codes.
-   **Concise Codebase:** The script is optimized to remain under 300 lines of code, demonstrating efficiency and adherence to strict coding standards.

## Usage

### Prerequisites
-   A machine with access to an Active Directory domain.
-   The Active Directory PowerShell module installed and available.
-   Sufficient permissions to query Active Directory.

### Running the Tool
```powershell
.\ad_security_group_analyzer.ps1 -GroupName "Domain Admins"
.\ad_security_group_analyzer.ps1 -GroupName "HR-Security" -OutputFile "HR_Security_Report.txt" -Verbose
.\ad_security_group_analyzer.ps1 -UserPrincipalName "user@yourdomain.local"
```

## Parameters
-   **`-GroupName <String>`**: (Optional) Specifies the name (SamAccountName, DN, or CN) of the Active Directory security group to analyze.
-   **`-UserPrincipalName <String>`**: (Optional) Specifies the UserPrincipalName (UPN) of a user to list direct security group memberships for.
-   **`-OutputFile <String>`**: (Optional) Specifies the file path where the output should be written. If omitted, output is directed to `stdout`.
-   **`-Verbose`**: (Optional) Enables verbose output, displaying detailed informational messages during execution.

## Output
The tool outputs structured information about group members, nested groups, or user group memberships. When `-OutputFile` is used, the output is saved to the specified file. Otherwise, it is printed to the console.

## Error Handling
The script includes `try/catch` blocks to manage errors gracefully, such as issues with loading the Active Directory module, inability to find specified groups/users, or permission problems. Errors are written to `stderr`, and the script exits with a non-zero code upon failure.

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

---

## ⚠️ Important Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments**.
