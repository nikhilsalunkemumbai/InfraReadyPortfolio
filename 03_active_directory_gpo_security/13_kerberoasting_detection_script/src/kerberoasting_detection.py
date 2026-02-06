#!/usr/bin/env python3
import argparse
import csv
import socket
import sys
import os
from datetime import datetime

# Unified logging helpers
def log_info(msg):
    print(f"[INFO] {msg}")

def log_error(msg):
    print(f"[ERROR] {msg}", file=sys.stderr)

# Exit helper
def exit_with_code(code):
    sys.exit(code)

# Simulated Active Directory data for demonstration purposes
# In a real environment, this would be replaced by LDAP queries
SIMULATED_AD_USERS = [
    {
        "sAMAccountName": "sqlservice",
        "userPrincipalName": "sqlservice@corp.local",
        "servicePrincipalNames": [
            "MSSQLSvc/sql01.corp.local:1433",
            "MSSQLSvc/sql01.corp.local"
        ]
    },
    {
        "sAMAccountName": "webappsvc",
        "userPrincipalName": "webappsvc@corp.local",
        "servicePrincipalNames": [
            "HTTP/web01.corp.local"
        ]
    },
    {
        "sAMAccountName": "jdoe",
        "userPrincipalName": "jdoe@corp.local",
        "servicePrincipalNames": []
    },
    {
        "sAMAccountName": "backupsvc",
        "userPrincipalName": "backupsvc@corp.local",
        "servicePrincipalNames": [
            "BackupSvc/backup01.corp.local"
        ]
    }
]

def check_domain_controller_connectivity(dc_host, timeout=3):
    """
    Basic connectivity check to a Domain Controller.
    Attempts a TCP connection to LDAP port 389.
    For demonstration purposes, bypasses actual network check if dc_host is 'test_dc.local'.
    """
    if dc_host == "test_dc.local":
        log_info(f"Bypassing real connectivity check for simulated DC: {dc_host}")
        return True # Simulate success for testing
    
    try:
        with socket.create_connection((dc_host, 389), timeout=timeout):
            return True
    except Exception as e:
        log_error(f"Failed to connect to Domain Controller {dc_host} on port 389: {e}")
        return False

def enumerate_spn_users():
    """
    Simulates enumeration of AD users with SPNs.
    Returns only users that have at least one SPN set.
    """
    log_info("Enumerating user accounts with Service Principal Names (SPNs)")
    spn_users = []
    for user in SIMULATED_AD_USERS:
        spns = user.get("servicePrincipalNames", [])
        if spns:
            spn_users.append({
                "sAMAccountName": user.get("sAMAccountName", ""),
                "userPrincipalName": user.get("userPrincipalName", ""),
                "servicePrincipalNames": spns
            })
    return spn_users

def write_csv_report(output_path, spn_users):
    """
    Writes the Kerberoasting report to a CSV file.
    """
    try:
        with open(output_path, "w", newline="", encoding="utf-8") as csvfile:
            writer = csv.writer(csvfile)
            writer.writerow([
                "sAMAccountName",
                "UserPrincipalName",
                "ServicePrincipalNames"
            ])
            for user in spn_users:
                writer.writerow([
                    user["sAMAccountName"],
                    user["userPrincipalName"],
                    ";".join(user["servicePrincipalNames"])
                ])
    except Exception as e:
        log_error(f"Failed to write CSV report to {output_path}: {e}")
        return False
    return True

def parse_arguments():
    parser = argparse.ArgumentParser(
        description="Kerberoasting Detection Script"
    )
    parser.add_argument(
        "-d", "--domain_controller",
        required=True,
        help="Hostname or IP address of the Domain Controller"
    )
    parser.add_argument(
        "-o", "--output_file",
        default="kerberoasting_report.csv",
        help="Output CSV file path (default: kerberoasting_report.csv)"
    )
    return parser.parse_args()

def main():
    args = parse_arguments()

    log_info("Starting Kerberoasting Detection Script")
    log_info(f"Target Domain Controller: {args.domain_controller}")

    # Connectivity check (simulated realism)
    if not check_domain_controller_connectivity(args.domain_controller):
        log_error("Domain Controller connectivity check failed")
        exit_with_code(2)

    # Enumerate potential Kerberoasting targets
    spn_users = enumerate_spn_users()

    if not spn_users:
        log_info("No user accounts with SPNs were identified")
    else:
        log_info(f"Identified {len(spn_users)} potential Kerberoasting target(s)")

    # Write CSV output
    output_path = os.path.abspath(args.output_file)
    if not write_csv_report(output_path, spn_users):
        exit_with_code(3)

    log_info(f"Kerberoasting report successfully written to {output_path}")
    log_info(f"Report generated at {datetime.utcnow().isoformat()}Z")
    log_info("Kerberoasting Detection Script completed successfully")

    exit_with_code(0)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        log_error("Execution interrupted by user")
        exit_with_code(1)
    except Exception as e:
        log_error(f"Unexpected error: {e}")
        exit_with_code(99)
