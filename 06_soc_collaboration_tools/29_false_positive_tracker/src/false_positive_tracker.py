#!/usr/bin/env python3
"""
false_positive_tracker.py

Demonstration artifact for a cybersecurity tools portfolio.
Analyzes a CSV of security alerts and reports false positive rates
grouped by signature name.

This script is CLI-only, uses only the Python standard library,
and is not intended for production use.
"""

import argparse
import csv
import sys
from pathlib import Path
from typing import Dict, List


# ----------------------------
# Logging helpers
# ----------------------------

def log_info(message: str, verbose: bool = False) -> None:
    if verbose:
        print(f"[INFO] {message}", file=sys.stderr)


def log_warning(message: str) -> None:
    print(f"[WARNING] {message}", file=sys.stderr)


def fatal_error(message: str, exit_code: int = 1) -> None:
    print(f"[ERROR] {message}", file=sys.stderr)
    sys.exit(exit_code)


# ----------------------------
# Data handling
# ----------------------------

def read_alerts_csv(file_path: Path, verbose: bool = False) -> List[Dict[str, str]]:
    """
    Read alerts from a CSV file using csv.DictReader.

    Expected headers:
        - alert_id
        - signature_name
        - status
    """
    log_info(f"Attempting to read alerts file: {file_path}", verbose)

    if not file_path.exists():
        fatal_error(f"Alerts file not found: {file_path}")

    if not file_path.is_file():
        fatal_error(f"Provided path is not a file: {file_path}")

    try:
        with file_path.open(mode="r", newline="", encoding="utf-8") as csvfile:
            reader = csv.DictReader(csvfile)
            required_fields = {"alert_id", "signature_name", "status"}

            if reader.fieldnames is None:
                fatal_error("CSV file appears to be empty or malformed")

            missing = required_fields - set(reader.fieldnames)
            if missing:
                fatal_error(
                    f"CSV file is missing required headers: {', '.join(sorted(missing))}"
                )

            rows = list(reader)
            log_info(f"Read {len(rows)} alert records", verbose)
            return rows

    except PermissionError:
        fatal_error(f"Permission denied when accessing file: {file_path}")
    except csv.Error as exc:
        fatal_error(f"CSV parsing error: {exc}")
    except OSError as exc:
        fatal_error(f"File I/O error: {exc}")

    return []  # Unreachable, but keeps type checkers happy


def process_alerts(alerts: List[Dict[str, str]], verbose: bool = False) -> Dict[str, Dict[str, int]]:
    """
    Group alerts by signature_name and count totals and false positives.
    """
    stats: Dict[str, Dict[str, int]] = {}

    for idx, alert in enumerate(alerts, start=1):
        signature = (alert.get("signature_name") or "").strip()
        status = (alert.get("status") or "").strip()

        if not signature:
            log_warning(f"Row {idx}: Missing signature_name; skipping row")
            continue

        if signature not in stats:
            stats[signature] = {
                "total_alerts": 0,
                "false_positives": 0,
            }

        stats[signature]["total_alerts"] += 1

        if status == "False Positive":
            stats[signature]["false_positives"] += 1
        elif status == "True Positive":
            pass
        else:
            log_warning(
                f"Row {idx}: Unrecognized status '{status}' "
                f"for signature '{signature}'"
            )

    log_info(f"Processed statistics for {len(stats)} signatures", verbose)
    return stats


# ----------------------------
# Reporting
# ----------------------------

def generate_report(stats: Dict[str, Dict[str, int]]) -> None:
    """
    Output a CSV report to stdout with false positive rates.
    """
    writer = csv.writer(sys.stdout)
    writer.writerow(
        ["signature_name", "total_alerts", "false_positives", "false_positive_rate"]
    )

    for signature_name in sorted(stats.keys()):
        total = stats[signature_name]["total_alerts"]
        false_pos = stats[signature_name]["false_positives"]

        if total > 0:
            rate = false_pos / total
        else:
            rate = 0.0

        writer.writerow(
            [
                signature_name,
                total,
                false_pos,
                f"{rate:.4f}",
            ]
        )


# ----------------------------
# CLI
# ----------------------------

def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Analyze security alerts and track false positive rates."
    )
    parser.add_argument(
        "--alerts-file",
        required=True,
        help="Path to the input CSV file containing security alerts",
    )
    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Enable verbose informational output",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    alerts_file = Path(args.alerts_file)
    verbose = args.verbose

    log_info("Starting False Positive Tracker", verbose)

    alerts = read_alerts_csv(alerts_file, verbose=verbose)
    stats = process_alerts(alerts, verbose=verbose)
    generate_report(stats)

    log_info("Report generation completed successfully", verbose)


if __name__ == "__main__":
    main()
