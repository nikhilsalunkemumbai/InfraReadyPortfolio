import pytest
import sys
import os
import csv
import hashlib
from pathlib import Path
from unittest.mock import patch, MagicMock

# Adjust the path to import the script
script_dir = Path(__file__).resolve().parent.parent / "src"
sys.path.insert(0, str(script_dir))

import backup_integrity_verifier as verifier

# Define paths for test files
TESTS_DIR = Path(__file__).resolve().parent
MOCK_FILE_PATH = TESTS_DIR / "mock_file_to_checksum.txt"
MOCK_MANIFEST_PATH = TESTS_DIR / "mock_manifest.csv"
EMPTY_MANIFEST_PATH = TESTS_DIR / "empty_manifest.csv"
MISSING_HEADERS_MANIFEST_PATH = TESTS_DIR / "missing_headers_manifest.csv"
NON_EXISTENT_MANIFEST_PATH = TESTS_DIR / "non_existent_manifest.csv"
DUMMY_DIR_PATH = TESTS_DIR / "directory_instead_of_file"

# Fixture to create temporary CSV files for testing
@pytest.fixture
def temp_manifest_files():
    # Create empty manifest CSV
    with open(EMPTY_MANIFEST_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["filepath", "sha256_checksum"])

    # Create manifest with missing headers
    with open(MISSING_HEADERS_MANIFEST_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["filepath", "other_field"])
        writer.writerow([str(MOCK_FILE_PATH), "some_value"])

    yield # Tests run here

    # Clean up
    for p in [EMPTY_MANIFEST_PATH, MISSING_HEADERS_MANIFEST_PATH]:
        if p.exists():
            p.unlink()


# Test read_manifest
def test_read_manifest_valid(temp_manifest_files):
    entries = verifier.read_manifest(MOCK_MANIFEST_PATH, False)
    assert len(entries) == 4
    assert entries[0]["filepath"] == "mock_file_to_checksum.txt"
    assert entries[0]["sha256_checksum"] == "bf973809edb273449339e03d7c5417855b706c9b3a32f65b83921768853f090d"

def test_read_manifest_non_existent(temp_manifest_files):
    with pytest.raises(SystemExit) as excinfo:
        verifier.read_manifest(NON_EXISTENT_MANIFEST_PATH, False)
    assert excinfo.value.code == 1
    assert "Manifest file not found" in str(excinfo.value)

def test_read_manifest_empty_csv(temp_manifest_files):
    entries = verifier.read_manifest(EMPTY_MANIFEST_PATH, False)
    assert len(entries) == 0

def test_read_manifest_missing_headers(temp_manifest_files):
    with pytest.raises(SystemExit) as excinfo:
        verifier.read_manifest(MISSING_HEADERS_MANIFEST_PATH, False)
    assert excinfo.value.code == 1
    assert "Manifest CSV must contain headers: filepath, sha256_checksum" in str(excinfo.value)


# Test calculate_sha256
def test_calculate_sha256_valid_file():
    expected_checksum = "bf973809edb273449339e03d7c5417855b706c9b3a32f65b83921768853f090d"
    actual_checksum = verifier.calculate_sha256(MOCK_FILE_PATH, False)
    assert actual_checksum == expected_checksum

def test_calculate_sha256_non_existent_file():
    with pytest.raises(FileNotFoundError):
        verifier.calculate_sha256(TESTS_DIR / "non_existent_file_for_checksum.txt")


# Test resolve_file_path
def test_resolve_file_path_absolute():
    abs_path = Path("/tmp/some_file.txt")
    resolved = verifier.resolve_file_path(MOCK_MANIFEST_PATH, str(abs_path))
    assert resolved == abs_path

def test_resolve_file_path_relative():
    resolved = verifier.resolve_file_path(MOCK_MANIFEST_PATH, "mock_file_to_checksum.txt")
    assert resolved == MOCK_FILE_PATH


# Test verify_files
def test_verify_files_all_compliant(temp_manifest_files):
    # Only test entry 0 is compliant
    manifest_entries = [verifier.read_manifest(MOCK_MANIFEST_PATH)[0]]
    errors = verifier.verify_files(manifest_entries, MOCK_MANIFEST_PATH, False)
    assert errors == []

def test_verify_files_file_not_found(temp_manifest_files):
    # Entry 1 is non_existent_file.txt
    manifest_entries = [verifier.read_manifest(MOCK_MANIFEST_PATH)[1]]
    errors = verifier.verify_files(manifest_entries, MOCK_MANIFEST_PATH, False)
    assert errors == [("non_existent_file.txt", "FILE_NOT_FOUND")]

def test_verify_files_checksum_mismatch(temp_manifest_files):
    # Entry 2 has wrong checksum
    manifest_entries = [verifier.read_manifest(MOCK_MANIFEST_PATH)[2]]
    errors = verifier.verify_files(manifest_entries, MOCK_MANIFEST_PATH, False)
    assert errors == [("mock_file_to_checksum.txt", "CHECKSUM_MISMATCH")]

def test_verify_files_is_directory(temp_manifest_files):
    # Entry 3 points to a directory
    manifest_entries = [
        {"filepath": str(DUMMY_DIR_PATH.name), "sha256_checksum": "dummychecksum"}
    ]
    # Need to correctly resolve the path relative to the manifest, and use the full path in manifest for this test
    # Re-reading the manifest to get the entry that points to the directory (entry 3)
    full_manifest_entries = verifier.read_manifest(MOCK_MANIFEST_PATH)
    dir_entry_from_manifest = full_manifest_entries[3]
    
    errors = verifier.verify_files([dir_entry_from_manifest], MOCK_MANIFEST_PATH, False)
    assert errors == [("directory_instead_of_file", "NOT_A_FILE")]


# Test generate_report
def test_generate_report_no_errors(capsys):
    verifier.generate_report([])
    captured = capsys.readouterr()
    assert "OK" in captured.out

def test_generate_report_with_errors(capsys):
    errors = [
        ("file1.txt", "FILE_NOT_FOUND"),
        ("file2.txt", "CHECKSUM_MISMATCH"),
    ]
    verifier.generate_report(errors)
    captured = capsys.readouterr()
    assert "file1.txt: FILE_NOT_FOUND" in captured.out
    assert "file2.txt: CHECKSUM_MISMATCH" in captured.out


# Test end-to-end (main function)
@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print') # Mock print to capture stdout
def test_main_happy_path(mock_print, mock_parse_args, temp_manifest_files):
    # Create a manifest that leads to no errors
    compliant_manifest_path = TESTS_DIR / "compliant_manifest.csv"
    with open(compliant_manifest_path, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["filepath", "sha256_checksum"])
        writer.writerow(["mock_file_to_checksum.txt", "bf973809edb273449339e03d7c5417855b706c9b3a32f65b83921768853f090d"])
    
    mock_parse_args.return_value = MagicMock(
        manifest=str(compliant_manifest_path),
        verbose=False
    )
    
    verifier.main()
    mock_print.assert_any_call("OK")
    compliant_manifest_path.unlink() # Clean up

@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print')
def test_main_with_errors(mock_print, mock_parse_args, temp_manifest_files):
    mock_parse_args.return_value = MagicMock(
        manifest=str(MOCK_MANIFEST_PATH),
        verbose=False
    )
    
    verifier.main()
    mock_print.assert_any_call("non_existent_file.txt: FILE_NOT_FOUND")
    mock_print.assert_any_call("mock_file_to_checksum.txt: CHECKSUM_MISMATCH")
    mock_print.assert_any_call("directory_instead_of_file: NOT_A_FILE")


@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit') # Mock sys.exit to prevent exiting during test
def test_main_manifest_not_found(mock_exit, mock_parse_args, temp_manifest_files):
    mock_parse_args.return_value = MagicMock(
        manifest=str(NON_EXISTENT_MANIFEST_PATH),
        verbose=False
    )
    verifier.main()
    mock_exit.assert_called_with(1)
    assert "Manifest file not found" in mock_exit.call_args[0][0]

@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print')
def test_main_verbose_output(mock_print, mock_parse_args, capsys, temp_manifest_files):
    mock_parse_args.return_value = MagicMock(
        manifest=str(MOCK_MANIFEST_PATH),
        verbose=True
    )
    verifier.main()
    captured = capsys.readouterr() # Capture stderr for verbose logs
    assert "[INFO] Starting backup integrity verification" in captured.err
    assert "[INFO] Reading manifest" in captured.err
    assert "[INFO] Loaded 4 manifest entries" in captured.err
    assert "[INFO] Verifying file" in captured.err
    assert "[INFO] Calculating SHA256 for" in captured.err
    assert "[INFO] Verification process completed" in captured.err
