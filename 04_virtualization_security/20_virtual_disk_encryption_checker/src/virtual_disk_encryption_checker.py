#!/usr/bin/env python3
"""
virtual_disk_encryption_checker.py

Demonstration Artifact:
A CLI-based cybersecurity portfolio tool that checks a CSV inventory
of virtual machine disks to identify disks that are not confirmed
to be encrypted.

This script is for demonstration purposes only and is not intended
for production use.
"""

import argparse
import csv
import sys
from pathlib import Path


# -----------------------------
# Logging Helpers
# -----------------------------
def log_info(message: str, verbose: bool = False) -> None:
    if verbose:
        print(f"[INFO] {message}", file=sys.stderr)


def log_warning(message: str) -> None:
    print(f"[WARNING] {message}", file=sys.stderr)


def fatal_error(message: str, exit_code: int = 1) -> None:
    print(f"[ERROR] {message}", file=sys.stderr)
    sys.exit(exit_code)


# -----------------------------
# Core Functionality
# -----------------------------
def read_disk_inventory(csv_path: Path, verbose: bool):
    """
    Reads disk inventory data from a CSV file.

    Expected headers:
        vm_name, disk_name, encryption_status
    """
    log_info(f"Attempting to read CSV file: {csv_path}", verbose)

    if not csv_path.exists():
        fatal_error(f"File not found: {csv_path}")

    if not csv_path.is_file():
        fatal_error(f"Path is not a file: {csv_path}")

    records = []

    try:
        with csv_path.open(mode="r", newline="", encoding="utf-8") as file_handle:
            reader = csv.DictReader(file_handle)

            required_fields = {"vm_name", "disk_name", "encryption_status"}
            if not reader.fieldnames:
                fatal_error("CSV file appears to have no header row")

            missing_fields = required_fields - set(reader.fieldnames)
            if missing_fields:
                fatal_error(
                    f"CSV file is missing required columns: {', '.join(sorted(missing_fields))}"
                )

            for row_number, row in enumerate(reader, start=2):
                if not row:
                    log_warning(f"Skipping empty row at line {row_number}")
                    continue
                records.append(row)

    except PermissionError:
        fatal_error(f"Permission denied when reading file: {csv_path}")
    except csv.Error as exc:
        fatal_error(f"CSV parsing error: {exc}")
    except OSError as exc:
        fatal_error(f"I/O error while reading file: {exc}")

    log_info(f"Successfully read {len(records)} disk records", verbose)
    return records


def find_unencrypted_disks(records, verbose: bool):
    """
    Identifies disks that are not confirmed to be encrypted.
    """
    findings = []

    for record in records:
        status = record.get("encryption_status", "").strip().lower()

        if status in {"not encrypted", "unknown"}:
            findings.append(
                {
                    "vm_name": record.get("vm_name", "").strip(),
                    "disk_name": record.get("disk_name", "").strip(),
                    "encryption_status": record.get("encryption_status", "").strip(),
                }
            )

    log_info(
        f"Identified {len(findings)} disks not confirmed as encrypted",
        verbose,
    )
    return findings


def generate_report(findings):
    """
    Prints the findings to stdout.
    """
    if not findings:
        print("All disks are confirmed to be encrypted.")
        return

    print("Disks Not Confirmed as Encrypted:")
    print("-" * 40)
    for item in findings:
        print(
            f"VM: {item['vm_name']} | "
            f"Disk: {item['disk_name']} | "
            f"Status: {item['encryption_status']}"
        )


# -----------------------------
# Argument Parsing
# -----------------------------
def parse_arguments():
    parser = argparse.ArgumentParser(
        description="Virtual Disk Encryption Checker (Demonstration Tool)"
    )
    parser.add_argument(
        "--disk-file",
        required=True,
        help="Path to CSV file containing virtual disk inventory",
    )
    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Enable verbose informational output",
    )
    return parser.parse_args()


# -----------------------------
# Entry Point
# -----------------------------
def main():
    args = parse_arguments()
    csv_path = Path(args.disk_file)

    records = read_disk_inventory(csv_path, args.verbose)
    findings = find_unencrypted_disks(records, args.verbose)
    generate_report(findings)


if __name__ == "__main__":
    main()
