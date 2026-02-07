import pytest
import sys
import os
import csv
from pathlib import Path
from unittest.mock import patch, MagicMock

# Adjust the path to import the script
script_dir = Path(__file__).resolve().parent.parent / "src"
sys.path.insert(0, str(script_dir))

import virtual_disk_encryption_checker as checker

# Define paths for test files
TESTS_DIR = Path(__file__).resolve().parent
MOCK_DISKS_PATH = TESTS_DIR / "mock_disks.csv"
EMPTY_CSV_PATH = TESTS_DIR / "empty.csv"
MISSING_HEADERS_CSV_PATH = TESTS_DIR / "missing_headers.csv"
MALFORMED_CSV_PATH = TESTS_DIR / "malformed.csv"
NON_EXISTENT_CSV_PATH = TESTS_DIR / "non_existent.csv"


# Fixture to create temporary CSV files for testing
@pytest.fixture
def temp_csv_files():
    # Create empty CSV
    with open(EMPTY_CSV_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["vm_name", "disk_name", "encryption_status"])

    # Create CSV with missing headers
    with open(MISSING_HEADERS_CSV_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["vm_name", "disk_name"])
        writer.writerow(["VM-Test", "disk1"])

    # Create CSV with malformed content
    with open(MALFORMED_CSV_PATH, "w", newline="") as f:
        f.write("""vm_name,disk_name,encryption_status
VM-Test-Malformed,diskX,
VM-Test-Malformed-2,diskY
""")

    yield # Tests run here

    # Clean up
    for p in [EMPTY_CSV_PATH, MISSING_HEADERS_CSV_PATH, MALFORMED_CSV_PATH]:
        if p.exists():
            p.unlink()


# Test read_disk_inventory
def test_read_disk_inventory_valid(temp_csv_files):
    records = checker.read_disk_inventory(MOCK_DISKS_PATH, False)
    assert len(records) == 5
    assert records[0]["vm_name"] == "VM-App01"
    assert records[1]["encryption_status"] == "Not Encrypted"

def test_read_disk_inventory_non_existent(temp_csv_files):
    with pytest.raises(SystemExit) as excinfo:
        checker.read_disk_inventory(NON_EXISTENT_CSV_PATH, False)
    assert excinfo.value.code == 1
    assert "File not found" in str(excinfo.value)

def test_read_disk_inventory_empty_csv(temp_csv_files):
    records = checker.read_disk_inventory(EMPTY_CSV_PATH, False)
    assert len(records) == 0

def test_read_disk_inventory_missing_headers(temp_csv_files):
    with pytest.raises(SystemExit) as excinfo:
        checker.read_disk_inventory(MISSING_HEADERS_CSV_PATH, False)
    assert excinfo.value.code == 1
    assert "CSV file is missing required columns: encryption_status" in str(excinfo.value)

def test_read_disk_inventory_malformed_csv(temp_csv_files, capsys):
    # This scenario doesn't cause a fatal error but logs warnings and might return incomplete data
    records = checker.read_disk_inventory(MALFORMED_CSV_PATH, False)
    # The current implementation of read_disk_inventory includes the row if it's not completely empty,
    # and DictReader handles missing values as None.
    # We should refine expected behavior, but for now, check it doesn't crash
    assert len(records) >= 1 # At least one row should be read, potentially with missing data
    # The script's fatal_error is called if DictReader itself fails or path is wrong.
    # The malformed CSV with missing column is likely to return None for that key

# Test find_unencrypted_disks
def test_find_unencrypted_disks_all_encrypted():
    records = [
        {"vm_name": "VM1", "disk_name": "d1", "encryption_status": "Encrypted"},
        {"vm_name": "VM2", "disk_name": "d2", "encryption_status": "ENCRYPTED"},
    ]
    findings = checker.find_unencrypted_disks(records, False)
    assert len(findings) == 0

def test_find_unencrypted_disks_some_unencrypted():
    records = [
        {"vm_name": "VM1", "disk_name": "d1", "encryption_status": "Encrypted"},
        {"vm_name": "VM2", "disk_name": "d2", "encryption_status": "Not Encrypted"},
        {"vm_name": "VM3", "disk_name": "d3", "encryption_status": "Unknown"},
        {"vm_name": "VM4", "disk_name": "d4", "encryption_status": "Encrypted"},
    ]
    findings = checker.find_unencrypted_disks(records, False)
    assert len(findings) == 2
    assert findings[0]["vm_name"] == "VM2"
    assert findings[1]["vm_name"] == "VM3"

def test_find_unencrypted_disks_all_unencrypted():
    records = [
        {"vm_name": "VM1", "disk_name": "d1", "encryption_status": "Not Encrypted"},
        {"vm_name": "VM2", "disk_name": "d2", "encryption_status": "Unknown"},
    ]
    findings = checker.find_unencrypted_disks(records, False)
    assert len(findings) == 2

def test_find_unencrypted_disks_empty_records():
    records = []
    findings = checker.find_unencrypted_disks(records, False)
    assert len(findings) == 0

# Test generate_report
def test_generate_report_no_findings(capsys):
    checker.generate_report([])
    captured = capsys.readouterr()
    assert "All disks are confirmed to be encrypted." in captured.out

def test_generate_report_with_findings(capsys):
    findings = [
        {"vm_name": "VM-Test1", "disk_name": "disk-a", "encryption_status": "Not Encrypted"},
        {"vm_name": "VM-Test2", "disk_name": "disk-b", "encryption_status": "Unknown"},
    ]
    checker.generate_report(findings)
    captured = capsys.readouterr()
    assert "Disks Not Confirmed as Encrypted:" in captured.out
    assert "VM: VM-Test1 | Disk: disk-a | Status: Not Encrypted" in captured.out
    assert "VM: VM-Test2 | Disk: disk-b | Status: Unknown" in captured.out


# Test end-to-end (main function)
@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print') # Mock print to capture stdout
def test_main_happy_path(mock_print, mock_parse_args, temp_csv_files):
    mock_parse_args.return_value = MagicMock(
        disk_file=str(MOCK_DISKS_PATH),
        verbose=False
    )
    checker.main()
    mock_print.assert_any_call("Disks Not Confirmed as Encrypted:")
    mock_print.assert_any_call("VM: VM-DB01 | Disk: disk02 | Status: Not Encrypted")
    mock_print.assert_any_call("VM: VM-FileSrv01 | Disk: disk04 | Status: Unknown")

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit') # Mock sys.exit to prevent exiting during test
def test_main_disk_file_not_found(mock_exit, mock_parse_args, temp_csv_files):
    mock_parse_args.return_value = MagicMock(
        disk_file=str(NON_EXISTENT_CSV_PATH),
        verbose=False
    )
    checker.main()
    mock_exit.assert_called_with(1)
    assert "File not found" in mock_exit.call_args[0][0] # Access the message passed to sys.exit

@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print')
def test_main_verbose_output(mock_print, mock_parse_args, capsys, temp_csv_files):
    mock_parse_args.return_value = MagicMock(
        disk_file=str(MOCK_DISKS_PATH),
        verbose=True
    )
    checker.main()
    captured = capsys.readouterr() # Capture stderr for verbose logs
    assert "[INFO] Attempting to read CSV file" in captured.err
    assert "[INFO] Successfully read 5 disk records" in captured.err
    assert "[INFO] Identified 2 disks not confirmed as encrypted" in captured.err
