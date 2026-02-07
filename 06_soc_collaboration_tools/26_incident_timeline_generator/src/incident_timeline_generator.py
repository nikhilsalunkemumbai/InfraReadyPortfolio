#!/usr/bin/env python3
"""
incident_timeline_generator.py

Demonstration artifact for a cybersecurity tools portfolio.
Generates a chronological incident timeline in CSV format from unsorted log files.

This script is CLI-only, uses only the Python standard library, and is not intended
for production use.
"""

import sys
import argparse
import glob
import csv
from datetime import datetime
from typing import List, Tuple


# -----------------------------
# Logging helpers
# -----------------------------

VERBOSE = False


def log_info(message: str) -> None:
    if VERBOSE:
        print(f"[INFO] {message}", file=sys.stderr)


def log_warning(message: str) -> None:
    print(f"[WARNING] {message}", file=sys.stderr)


def log_error(message: str) -> None:
    print(f"[ERROR] {message}", file=sys.stderr)


def fatal_error(message: str, exit_code: int = 1) -> None:
    log_error(message)
    sys.exit(exit_code)


# -----------------------------
# Core functionality
# -----------------------------

def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate a chronological incident timeline (CSV) from log files."
    )
    parser.add_argument(
        "--input-glob",
        required=True,
        help='Glob pattern to locate input log files (e.g., "logs/*.log")',
    )
    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Enable verbose informational output to stderr",
    )
    return parser.parse_args()


def discover_log_files(pattern: str) -> List[str]:
    log_info(f"Discovering files with glob pattern: {pattern}")
    files = glob.glob(pattern)
    if not files:
        fatal_error(f"No files matched the glob pattern: {pattern}")
    log_info(f"Discovered {len(files)} file(s)")
    return files


def parse_timestamp_from_line(line: str) -> Tuple[datetime, str]:
    """
    Attempt to parse an ISO 8601 timestamp from the beginning of a log line.

    Returns:
        (datetime_object, original_line)

    Raises:
        ValueError if timestamp parsing fails.
    """
    stripped = line.rstrip("\n")
    # Split on first whitespace to isolate the timestamp candidate
    parts = stripped.split(maxsplit=1)
    if not parts:
        raise ValueError("Empty line")

    timestamp_candidate = parts[0]
    timestamp = datetime.fromisoformat(timestamp_candidate)
    return timestamp, stripped


def read_and_collect_logs(files: List[str]) -> List[Tuple[datetime, str]]:
    collected_entries: List[Tuple[datetime, str]] = []

    for file_path in files:
        log_info(f"Processing file: {file_path}")
        try:
            with open(file_path, "r", encoding="utf-8", errors="replace") as fh:
                for line_number, line in enumerate(fh, start=1):
                    try:
                        timestamp, original_line = parse_timestamp_from_line(line)
                        collected_entries.append((timestamp, original_line))
                    except ValueError:
                        log_warning(
                            f"Skipped line {line_number} in {file_path}: "
                            "Invalid or missing ISO 8601 timestamp"
                        )
        except FileNotFoundError:
            log_error(f"File not found: {file_path}")
        except PermissionError:
            log_error(f"Permission denied when reading file: {file_path}")
        except OSError as exc:
            log_error(f"OS error while reading {file_path}: {exc}")

    if not collected_entries:
        fatal_error("No valid log entries with parsable timestamps were found.")

    log_info(f"Collected {len(collected_entries)} valid log entrie(s)")
    return collected_entries


def sort_log_entries(
    entries: List[Tuple[datetime, str]]
) -> List[Tuple[datetime, str]]:
    log_info("Sorting log entries chronologically")
    return sorted(entries, key=lambda item: item[0])


def output_csv(entries: List[Tuple[datetime, str]]) -> None:
    log_info("Writing CSV output to stdout")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["timestamp", "event_description"])

    for timestamp, line in entries:
        writer.writerow([timestamp.isoformat(), line])


# -----------------------------
# Entry point
# -----------------------------

def main() -> None:
    global VERBOSE

    args = parse_arguments()
    VERBOSE = args.verbose

    log_info("Incident Timeline Generator started")

    files = discover_log_files(args.input_glob)
    collected_entries = read_and_collect_logs(files)
    sorted_entries = sort_log_entries(collected_entries)
    output_csv(sorted_entries)

    log_info("Incident Timeline Generator completed successfully")


if __name__ == "__main__":
    main()
