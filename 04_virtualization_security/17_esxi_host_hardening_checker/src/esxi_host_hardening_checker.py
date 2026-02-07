#!/usr/bin/env python3
"""
esxi_host_hardening_checker.py

Demonstration artifact: ESXi Host Hardening Checker
Audits a simplified ESXi host configuration file against a JSON-defined security baseline.

DISCLAIMER:
This tool is for demonstration and portfolio purposes only.
It is not intended for production use.
"""

import sys
import os
import json
import argparse
from pathlib import Path
from typing import Dict, Tuple, List, Any


# -----------------------------
# Logging helpers
# -----------------------------

VERBOSE_ENABLED = False


def log_info(message: str) -> None:
    if VERBOSE_ENABLED:
        print(f"[INFO] {message}", file=sys.stderr)


def log_warning(message: str) -> None:
    print(f"[WARNING] {message}", file=sys.stderr)


def fatal_error(message: str, exit_code: int = 1) -> None:
    print(f"[ERROR] {message}", file=sys.stderr)
    sys.exit(exit_code)


# -----------------------------
# File parsing functions
# -----------------------------

def read_host_config(config_path: Path) -> Dict[str, str]:
    """
    Read a simplified ESXi host configuration file in key=value format.
    """
    config: Dict[str, str] = {}

    log_info(f"Reading host configuration file: {config_path}")

    try:
        with open(config_path, "r", encoding="utf-8") as f:
            for line_number, raw_line in enumerate(f, start=1):
                line = raw_line.strip()

                if not line or line.startswith("#"):
                    continue

                if "=" not in line:
                    log_warning(
                        f"Malformed line {line_number} in config file (missing '='): {line}"
                    )
                    continue

                key, value = line.split("=", 1)
                key = key.strip()
                value = value.strip()

                if not key:
                    log_warning(
                        f"Malformed line {line_number} in config file (empty key)"
                    )
                    continue

                config[key] = value

    except FileNotFoundError:
        fatal_error(f"Configuration file not found: {config_path}")
    except PermissionError:
        fatal_error(f"Permission denied while reading config file: {config_path}")
    except OSError as exc:
        fatal_error(f"Failed to read config file: {exc}")

    log_info(f"Loaded {len(config)} configuration entries")
    return config


def read_baseline(baseline_path: Path) -> Dict[str, Any]:
    """
    Read a JSON security baseline file.
    """
    log_info(f"Reading baseline file: {baseline_path}")

    try:
        with open(baseline_path, "r", encoding="utf-8") as f:
            data = json.load(f)

        if not isinstance(data, dict):
            fatal_error("Baseline JSON must contain a top-level object (dictionary)")

        return data

    except FileNotFoundError:
        fatal_error(f"Baseline file not found: {baseline_path}")
    except PermissionError:
        fatal_error(f"Permission denied while reading baseline file: {baseline_path}")
    except json.JSONDecodeError as exc:
        fatal_error(f"Invalid JSON in baseline file: {exc}")
    except OSError as exc:
        fatal_error(f"Failed to read baseline file: {exc}")


# -----------------------------
# Comparison logic
# -----------------------------

def compare_config_to_baseline(
    config: Dict[str, str],
    baseline: Dict[str, Any]
) -> List[Tuple[str, Any, Any]]:
    """
    Compare host configuration values against the baseline.
    Returns a list of non-compliant settings:
    (key, expected_value, actual_value)
    """
    non_compliant: List[Tuple[str, Any, Any]] = []

    log_info("Comparing host configuration to baseline")

    for key, expected_value in baseline.items():
        actual_value = config.get(key)

        if actual_value is None:
            non_compliant.append((key, expected_value, "<MISSING>"))
            continue

        # Convert both sides to strings for comparison simplicity
        if str(actual_value) != str(expected_value):
            non_compliant.append((key, expected_value, actual_value))

    return non_compliant


# -----------------------------
# Reporting
# -----------------------------

def generate_report(non_compliant: List[Tuple[str, Any, Any]]) -> None:
    """
    Print non-compliant settings to stdout.
    """
    if not non_compliant:
        print("All checked settings are compliant.")
        return

    print("Non-compliant ESXi host settings detected:")
    print("-" * 60)

    for key, expected, actual in non_compliant:
        print(f"Setting Key   : {key}")
        print(f"Expected Value: {expected}")
        print(f"Actual Value  : {actual}")
        print("-" * 60)


# -----------------------------
# Argument parsing
# -----------------------------

def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="ESXi Host Hardening Checker (Demonstration Tool)"
    )

    parser.add_argument(
        "--config-file",
        required=True,
        help="Path to the ESXi host configuration file (key=value format)"
    )

    parser.add_argument(
        "--baseline-file",
        required=True,
        help="Path to the JSON security baseline file"
    )

    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Enable verbose informational output"
    )

    return parser.parse_args()


# -----------------------------
# Entry point
# -----------------------------

def main() -> None:
    global VERBOSE_ENABLED

    args = parse_arguments()
    VERBOSE_ENABLED = args.verbose

    config_path = Path(args.config_file)
    baseline_path = Path(args.baseline_file)

    if not config_path.is_file():
        fatal_error(f"Config file does not exist or is not a file: {config_path}")

    if not baseline_path.is_file():
        fatal_error(f"Baseline file does not exist or is not a file: {baseline_path}")

    host_config = read_host_config(config_path)
    baseline = read_baseline(baseline_path)

    non_compliant = compare_config_to_baseline(host_config, baseline)
    generate_report(non_compliant)


if __name__ == "__main__":
    main()
