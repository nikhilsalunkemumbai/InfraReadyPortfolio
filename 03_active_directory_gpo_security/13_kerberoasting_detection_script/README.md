# Kerberoasting Detection Script

**PORTFOLIO ARTIFACT - DEMONSTRATION ONLY**

This Python script is designed to identify potential Kerberoasting vulnerabilities within an Active Directory environment. Kerberoasting is a common attack technique where an attacker requests a service ticket (TGS) for a service principal name (SPN) associated with a user account. The ticket, encrypted with the service account's NTLM hash, can then be taken offline and brute-forced or cracked to obtain the service account's password.

## Features

*   **SPN Enumeration:** Queries Active Directory to find user accounts that have Service Principal Names (SPNs) registered.
*   **Target Identification:** Helps identify potential service accounts that could be vulnerable to Kerberoasting attacks.
*   **Output to CSV:** Exports the findings to a CSV file for further analysis, reporting, or integration with other security tools.
*   **Command-Line Interface:** Easy to use via command-line arguments for specifying domain controllers and output files.

## How It Relates to Cybersecurity

Kerberoasting is a significant threat in Active Directory environments because it allows attackers to obtain service account passwords without directly interacting with the account. These service accounts often have elevated privileges, making them high-value targets. This tool aids in proactive defense by:

*   **Vulnerability Identification:** Pinpointing accounts that are susceptible to Kerberoasting.
*   **Privilege Escalation Prevention:** Enabling administrators to strengthen passwords for identified service accounts, thus mitigating a common path for privilege escalation.
*   **Security Auditing:** Providing an auditing mechanism to ensure proper configuration of service accounts and their associated SPNs.

By using this script, security professionals can identify and address these weaknesses before they are exploited by malicious actors, thereby enhancing the overall security posture of their Active Directory infrastructure.

## Usage

```bash
python kerberoasting_detection.py --domain_controller <DOMAIN_CONTROLLER_HOSTNAME_OR_IP> --output_file <REPORT_FILE.csv>
```

### Arguments

*   `-d`, `--domain_controller`: (Required) Hostname or IP address of a Domain Controller to query.
*   `-o`, `--output_file`: (Optional) Path to a CSV file to save the findings. Defaults to `kerberoasting_report.csv`.

### Example

To scan `dc01.yourdomain.local` and save the report to `kerberoasting_report.csv`:

```bash
python kerberoasting_detection.py -d dc01.yourdomain.local -o kerberoasting_report.csv
```

## Requirements

*   Python 3.x
*   `python-ldap` library (or similar library for AD interaction)

## Development Status

**Planned** - This tool is currently in the planning phase.
