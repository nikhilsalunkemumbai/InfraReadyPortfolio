#!/usr/bin/env python3
"""
av_auditor.py

Demonstration AV Exclusion Auditor.
This script audits antivirus exclusion paths provided via a JSON file and
assigns heuristic risk levels for portfolio demonstration purposes only.
"""

import argparse
import csv
import json
import os
import re
import sys


def log(message, level="INFO", verbose=False):
    """
    Log messages to stderr with a standard prefix.
    INFO messages are shown only if verbose is enabled.
    """
    if level == "INFO" and not verbose:
        return
    sys.stderr.write(f"[{level}] {message}\n")


def read_exclusions(input_path, verbose=False):
    """
    Read and parse the exclusions JSON file.
    Expected format:
    {
        "exclusions": [
            "C:\\Path\\Example",
            "%PROGRAMFILES%\\App\\*"
        ]
    }
    """
    if not os.path.exists(input_path):
        raise FileNotFoundError(f"Input file not found: {input_path}")

    try:
        with open(input_path, "r", encoding="utf-8") as f:
            data = json.load(f)
    except json.JSONDecodeError as exc:
        raise ValueError(f"Invalid JSON format: {exc}") from exc

    if not isinstance(data, dict) or "exclusions" not in data:
        raise ValueError("JSON must contain a top-level 'exclusions' key")

    exclusions = data.get("exclusions")
    if not isinstance(exclusions, list):
        raise ValueError("'exclusions' must be a list")

    log(f"Loaded {len(exclusions)} exclusions from input file", "INFO", verbose)
    return exclusions


def normalize_path(path):
    """
    Normalize paths for matching:
    - Lowercase
    - Convert backslashes to forward slashes
    """
    return path.lower().replace("\\", "/")


def analyze_exclusion(exclusion):
    """
    Analyze a single exclusion path and return:
    (risk_level, reason)
    """
    norm = normalize_path(exclusion)

    high_risk_patterns = [
        (r"^/$|^\*$", "Entire filesystem or wildcard exclusion"),
        (r"^[a-z]:/$", "Root drive exclusion"),
        (r"%systemdrive%", "System drive environment variable exclusion"),
        (r"%windir%", "Windows directory environment variable exclusion"),
        (r"^//\*$", "Network share wildcard exclusion"),
        (r"/windows/system32/.*", "System32 directory exclusion"),
        (r"/windows/temp/.*", "Windows temporary directory exclusion"),
        (r"/users/.*/appdata/local/temp/.*", "User temporary directory exclusion"),
        (r"/programdata/.*", "ProgramData directory exclusion"),
        (r"/users/.*/.*\.exe$", "Executable excluded in user profile"),
        (r"/users/.*/.*\.dll$", "DLL excluded in user profile"),
        (r".*\.ps1$", "PowerShell script excluded globally"),
        (r".*\.vbs$", "VBScript excluded globally"),
    ]

    medium_risk_patterns = [
        (r"/program files/.*/temp/.*", "Temporary directory under Program Files"),
        (r"/program files \(x86\)/.*/temp/.*", "Temporary directory under Program Files (x86)"),
        (r"/users/.*/documents/.*", "User Documents directory exclusion"),
        (r"/temp/.*", "Generic temporary directory exclusion"),
        (r".*\.js$", "JavaScript file excluded"),
    ]

    low_risk_patterns = [
        (r"/program files/.+/.+", "Specific application directory under Program Files"),
        (r"/program files \(x86\)/.+/.+", "Specific application directory under Program Files (x86)"),
        (r".+/[^/]+\.[a-z0-9]{2,4}$", "Specific file exclusion"),
    ]

    for pattern, reason in high_risk_patterns:
        if re.search(pattern, norm):
            return "High Risk", reason

    for pattern, reason in medium_risk_patterns:
        if re.search(pattern, norm):
            return "Medium Risk", reason

    for pattern, reason in low_risk_patterns:
        if re.search(pattern, norm):
            return "Low Risk", reason

    return "Unknown Risk", "No matching risk pattern identified"


def generate_report(exclusions, verbose=False):
    """
    Generate audit results as a list of dictionaries.
    """
    report = []
    for exclusion in exclusions:
        if not isinstance(exclusion, str):
            log(f"Skipping non-string exclusion entry: {exclusion}", "WARNING", verbose)
            continue

        risk, reason = analyze_exclusion(exclusion)
        report.append({
            "Exclusion Path": exclusion,
            "Calculated Risk Level": risk,
            "Reason for Risk": reason
        })

        log(f"Analyzed exclusion '{exclusion}' -> {risk}", "INFO", verbose)

    return report


def write_csv_report(report, output_path):
    """
    Write the report to a CSV file.
    """
    fieldnames = ["Exclusion Path", "Calculated Risk Level", "Reason for Risk"]
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w", newline="", encoding="utf-8") as csvfile:
        writer = csv.DictWriter(csvfile, fieldnames=fieldnames, quoting=csv.QUOTE_ALL)
        writer.writeheader()
        for row in report:
            writer.writerow(row)


def print_csv_report(report):
    """
    Print the report to stdout in CSV format.
    """
    fieldnames = ["Exclusion Path", "Calculated Risk Level", "Reason for Risk"]
    writer = csv.DictWriter(sys.stdout, fieldnames=fieldnames, quoting=csv.QUOTE_ALL)
    writer.writeheader()
    for row in report:
        writer.writerow(row)


def parse_arguments():
    """
    Parse command-line arguments.
    """
    parser = argparse.ArgumentParser(
        description="AV Exclusion Auditor (Demonstration Tool)"
    )
    parser.add_argument(
        "-i", "--input",
        required=True,
        help="Path to input JSON file containing AV exclusions"
    )
    parser.add_argument(
        "-o", "--output",
        help="Optional path to output CSV report"
    )
    parser.add_argument(
        "-v", "--verbose",
        action="store_true",
        help="Enable verbose informational output"
    )
    return parser.parse_args()


def main():
    args = parse_arguments()

    try:
        exclusions = read_exclusions(args.input, args.verbose)
        report = generate_report(exclusions, args.verbose)

        if args.output:
            write_csv_report(report, args.output)
            log(f"Report written to {args.output}", "INFO", args.verbose)
        else:
            print_csv_report(report)

    except FileNotFoundError as exc:
        log(str(exc), "ERROR")
        sys.exit(1)
    except PermissionError as exc:
        log(f"Permission error: {exc}", "ERROR")
        sys.exit(1)
    except ValueError as exc:
        log(str(exc), "ERROR")
        sys.exit(1)
    except Exception as exc:
        log(f"Unexpected error: {exc}", "ERROR")
        sys.exit(1)


if __name__ == "__main__":
    main()
