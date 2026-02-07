#!/usr/bin/env python3
"""
backup_integrity_verifier.py

Demonstration Backup Integrity Verifier
--------------------------------------
This script verifies the integrity of backup files by comparing their current
SHA256 checksums against a stored CSV manifest.

This is a demonstration artifact for a cybersecurity portfolio and is not
intended for production use.
"""

import argparse
import csv
import hashlib
import os
import sys
from pathlib import Path
from typing import Dict, List, Tuple


# ---------------------------
# Logging Helpers
# ---------------------------

def log_info(message: str, verbose: bool = False) -> None:
    if verbose:
        print(f"[INFO] {message}", file=sys.stderr)


def log_warning(message: str) -> None:
    print(f"[WARNING] {message}", file=sys.stderr)


def log_error(message: str) -> None:
    print(f"[ERROR] {message}", file=sys.stderr)


def fatal_error(message: str, exit_code: int = 1) -> None:
    log_error(message)
    sys.exit(exit_code)


# ---------------------------
# Core Functionality
# ---------------------------

def read_manifest(manifest_path: Path, verbose: bool = False) -> List[Dict[str, str]]:
    """
    Read and validate the CSV manifest.
    Expected headers: filepath, sha256_checksum
    """
    log_info(f"Reading manifest: {manifest_path}", verbose)

    if not manifest_path.exists():
        fatal_error(f"Manifest file not found: {manifest_path}")

    if not manifest_path.is_file():
        fatal_error(f"Manifest path is not a file: {manifest_path}")

    entries: List[Dict[str, str]] = []

    try:
        with manifest_path.open(newline="", encoding="utf-8") as csvfile:
            reader = csv.DictReader(csvfile)
            required_fields = {"filepath", "sha256_checksum"}

            if not reader.fieldnames or not required_fields.issubset(reader.fieldnames):
                fatal_error(
                    "Manifest CSV must contain headers: filepath, sha256_checksum"
                )

            for row in reader:
                entries.append(row)

    except PermissionError:
        fatal_error(f"Permission denied when reading manifest: {manifest_path}")
    except csv.Error as exc:
        fatal_error(f"Error parsing manifest CSV: {exc}")

    log_info(f"Loaded {len(entries)} manifest entries", verbose)
    return entries


def calculate_sha256(file_path: Path, verbose: bool = False) -> str:
    """
    Calculate SHA256 checksum of a file using chunked reading.
    """
    log_info(f"Calculating SHA256 for: {file_path}", verbose)

    sha256 = hashlib.sha256()
    chunk_size = 1024 * 1024  # 1 MB

    with file_path.open("rb") as f:
        while True:
            chunk = f.read(chunk_size)
            if not chunk:
                break
            sha256.update(chunk)

    return sha256.hexdigest()


def resolve_file_path(manifest_path: Path, raw_path: str) -> Path:
    """
    Resolve a file path from the manifest.
    Relative paths are resolved relative to the manifest's directory.
    """
    candidate = Path(raw_path)

    if candidate.is_absolute():
        return candidate

    return (manifest_path.parent / candidate).resolve()


def verify_files(
    manifest_entries: List[Dict[str, str]],
    manifest_path: Path,
    verbose: bool = False,
) -> List[Tuple[str, str]]:
    """
    Verify files listed in the manifest.
    Returns a list of (filepath, error_reason) tuples.
    """
    errors: List[Tuple[str, str]] = []

    for entry in manifest_entries:
        raw_path = entry.get("filepath", "").strip()
        expected_checksum = entry.get("sha256_checksum", "").strip()

        if not raw_path or not expected_checksum:
            log_warning(f"Skipping invalid manifest entry: {entry}")
            continue

        file_path = resolve_file_path(manifest_path, raw_path)
        log_info(f"Verifying file: {file_path}", verbose)

        try:
            if not file_path.exists():
                errors.append((raw_path, "FILE_NOT_FOUND"))
                continue

            if not file_path.is_file():
                errors.append((raw_path, "NOT_A_FILE"))
                continue

            actual_checksum = calculate_sha256(file_path, verbose)

            if actual_checksum.lower() != expected_checksum.lower():
                errors.append((raw_path, "CHECKSUM_MISMATCH"))

        except PermissionError:
            errors.append((raw_path, "PERMISSION_DENIED"))
        except OSError as exc:
            log_error(f"OS error while processing {file_path}: {exc}")
            errors.append((raw_path, "OS_ERROR"))

    return errors


def generate_report(errors: List[Tuple[str, str]]) -> None:
    """
    Print verification results to stdout.
    """
    if not errors:
        print("OK")
        return

    for filepath, reason in errors:
        print(f"{filepath}: {reason}")


# ---------------------------
# Argument Parsing & Entry
# ---------------------------

def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Backup Integrity Verifier (Demonstration Tool)"
    )
    parser.add_argument(
        "--manifest",
        required=True,
        help="Path to CSV manifest file",
    )
    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Enable verbose output",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_arguments()
    manifest_path = Path(args.manifest).resolve()

    log_info("Starting backup integrity verification", args.verbose)

    manifest_entries = read_manifest(manifest_path, args.verbose)
    errors = verify_files(manifest_entries, manifest_path, args.verbose)
    generate_report(errors)

    log_info("Verification process completed", args.verbose)


if __name__ == "__main__":
    main()
