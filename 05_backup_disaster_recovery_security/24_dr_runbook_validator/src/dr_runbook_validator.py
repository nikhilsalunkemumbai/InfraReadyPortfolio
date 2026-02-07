#!/usr/bin/env python3
"""
dr_runbook_validator.py

Demonstration Artifact: DR Runbook Validator
--------------------------------------------
Validates a Disaster Recovery (DR) runbook written in simple YAML by checking
for the presence of required top-level sections.

This script is intended as a portfolio demonstration only.
Standard Library only. Not production-ready software.
"""

import argparse
import os
import re
import sys
from typing import List, Set


# ---------------------------
# Logging Helpers
# ---------------------------

def log_info(message: str, verbose: bool = False) -> None:
    if verbose:
        print(f"[INFO] {message}", file=sys.stderr)


def log_warning(message: str) -> None:
    print(f"[WARNING] {message}", file=sys.stderr)


def fatal_error(message: str, exit_code: int = 1) -> None:
    print(f"[ERROR] {message}", file=sys.stderr)
    sys.exit(exit_code)


# ---------------------------
# Core Functionality
# ---------------------------

def parse_required_sections(raw_sections: str) -> List[str]:
    """
    Parse a comma-separated string of required section names into a list.
    """
    sections = [s.strip() for s in raw_sections.split(",") if s.strip()]
    if not sections:
        fatal_error("No valid required sections were provided.")
    return sections


def read_runbook_lines(runbook_path: str, verbose: bool = False) -> List[str]:
    """
    Read the runbook file line by line.
    """
    log_info(f"Attempting to read runbook file: {runbook_path}", verbose)

    if not os.path.isfile(runbook_path):
        fatal_error(f"Runbook file not found: {runbook_path}")

    try:
        with open(runbook_path, "r", encoding="utf-8") as fh:
            lines = fh.readlines()
            log_info(f"Read {len(lines)} lines from runbook.", verbose)
            return lines
    except PermissionError:
        fatal_error(f"Permission denied when reading file: {runbook_path}")
    except OSError as exc:
        fatal_error(f"Failed to read runbook file: {exc}")

    return []  # Unreachable, but keeps type checkers happy


def find_top_level_keys(lines: List[str], verbose: bool = False) -> Set[str]:
    """
    Identify top-level YAML keys by matching lines that start with optional
    whitespace followed by 'key:'.
    """
    found_keys: Set[str] = set()
    key_pattern = re.compile(r"^\s*([A-Za-z0-9_\-]+)\s*:")

    for line_number, line in enumerate(lines, start=1):
        match = key_pattern.match(line)
        if match:
            key = match.group(1)
            found_keys.add(key)
            log_info(
                f"Found top-level key '{key}' on line {line_number}",
                verbose
            )

    return found_keys


def validate_runbook(
    found_keys: Set[str],
    required_sections: List[str],
    verbose: bool = False
) -> List[str]:
    """
    Determine which required sections are missing.
    """
    missing = []
    for section in required_sections:
        if section not in found_keys:
            missing.append(section)
            log_info(f"Missing required section: {section}", verbose)
        else:
            log_info(f"Required section present: {section}", verbose)

    return missing


def generate_output(missing_sections: List[str]) -> None:
    """
    Print validation results to stdout.
    """
    if not missing_sections:
        print("Validation OK")
    else:
        for section in missing_sections:
            print(f"MISSING_SECTION: {section}")


# ---------------------------
# Argument Parsing
# ---------------------------

def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Validate a DR runbook YAML file for required sections."
    )
    parser.add_argument(
        "--runbook-file",
        required=True,
        help="Path to the YAML-formatted DR runbook file."
    )
    parser.add_argument(
        "--required-sections",
        required=True,
        help="Comma-separated list of required top-level section names."
    )
    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Enable verbose informational output."
    )
    return parser.parse_args()


# ---------------------------
# Entry Point
# ---------------------------

def main() -> None:
    args = parse_arguments()

    log_info("Starting DR Runbook Validator.", args.verbose)

    required_sections = parse_required_sections(args.required_sections)
    log_info(
        f"Required sections parsed: {required_sections}",
        args.verbose
    )

    runbook_lines = read_runbook_lines(args.runbook_file, args.verbose)
    found_keys = find_top_level_keys(runbook_lines, args.verbose)

    log_info(
        f"Top-level keys found in runbook: {sorted(found_keys)}",
        args.verbose
    )

    missing_sections = validate_runbook(
        found_keys,
        required_sections,
        args.verbose
    )

    generate_output(missing_sections)

    log_info("DR Runbook Validator completed.", args.verbose)


if __name__ == "__main__":
    main()
