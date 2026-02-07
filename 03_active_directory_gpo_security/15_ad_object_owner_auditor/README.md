# AD Object Owner Auditor

## Overview
**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**
The `AD Object Owner Auditor` is a PowerShell script designed to audit the ownership of specified Active Directory objects. Proper ownership configuration is crucial for maintaining security and accountability within an AD environment. Misconfigured ownership can allow unauthorized users to modify critical objects, leading to privilege escalation or persistence.

## Features
*   **Object Scope Specification:** Allows administrators to define the scope of the audit, from specific objects (e.g., a critical group or user account) to entire Organizational Units (OUs) using Distinguished Names (DNs).
*   **Ownership Reporting:** Identifies the current owner of target AD objects, including details on whether ownership is inherited or explicitly assigned.
*   **Security Misconfiguration Detection:** Helps detect instances where critical AD objects are owned by unauthorized accounts, dormant accounts, or accounts with excessive privileges.
*   **CSV Export:** Outputs the audit findings to a CSV file for easy review, filtering, and integration with other security reporting tools.

## Usage
```powershell
powershell.exe -File AdObjectOwnerAuditor.ps1 -ObjectPath "OU=Sensitive,DC=corp,DC=local" -OutputFile "sensitive_ou_owner_report.csv"
```

### Arguments
*   `-ObjectPath`: (Required) The Distinguished Name (DN) or path to an Active Directory object or container to audit. Wildcards should be supported.
*   `-OutputFile`: (Optional) Path to a CSV file to save the audit report. Defaults to `ad_owner_audit_report.csv`.

### Example
To audit the ownership of the "Domain Admins" group and save the report:
```powershell
powershell.exe -File AdObjectOwnerAuditor.ps1 -ObjectPath "CN=Domain Admins,CN=Users,DC=corp,DC=local" -OutputFile "domain_admins_owner.csv"
```

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

---

## ⚠️ Important Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments**.
