import pytest
import sys
import os
import csv
from pathlib import Path
from unittest.mock import patch, MagicMock
import argparse

# Adjust the path to import the script
script_dir = Path(__file__).resolve().parent.parent / "src"
sys.path.insert(0, str(script_dir))

import false_positive_tracker as tracker

# Define paths for test files
TESTS_DIR = Path(__file__).resolve().parent
SAMPLE_DATA_DIR = TESTS_DIR.parent / "sample_data"
MOCK_ALERTS_PATH = SAMPLE_DATA_DIR / "mock_alerts.csv" # Will be created by fixture
EMPTY_CSV_PATH = SAMPLE_DATA_DIR / "empty.csv"
MISSING_HEADERS_CSV_PATH = SAMPLE_DATA_DIR / "missing_headers.csv"
NON_EXISTENT_CSV_PATH = SAMPLE_DATA_DIR / "non_existent.csv"


# Fixture to create temporary CSV files for testing
@pytest.fixture(scope="function")
def temp_csv_files():
    # Ensure sample_data dir exists
    SAMPLE_DATA_DIR.mkdir(exist_ok=True)
    
    # Create mock alerts CSV
    with open(MOCK_ALERTS_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["alert_id", "signature_name", "status"])
        writer.writerow(["1", "Suspicious Login", "False Positive"])
        writer.writerow(["2", "Port Scan", "False Positive"])
        writer.writerow(["3", "Malware Activity", "True Positive"])
        writer.writerow(["4", "Suspicious Login", "True Positive"])
        writer.writerow(["5", "Suspicious Login", "Investigating"])
        writer.writerow(["6", "Malware Activity", "True Positive"])
        writer.writerow(["7", "Port Scan", "False Positive"])

    # Create empty CSV
    with open(EMPTY_CSV_PATH, "w", newline="") as f:
        pass # An empty file

    # Create CSV with missing headers
    with open(MISSING_HEADERS_CSV_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["alert_id", "source_ip"]) # Missing signature_name, status
        writer.writerow(["100", "1.1.1.1"])

    yield # Tests run here

    # Clean up
    for p in [MOCK_ALERTS_PATH, EMPTY_CSV_PATH, MISSING_HEADERS_CSV_PATH]:
        if p.exists():
            p.unlink()


# Test read_alerts_csv
def test_read_alerts_csv_valid(temp_csv_files):
    alerts = tracker.read_alerts_csv(MOCK_ALERTS_PATH, False)
    assert len(alerts) == 7
    assert alerts[0]["alert_id"] == "1"
    assert alerts[0]["signature_name"] == "Suspicious Login"
    assert alerts[0]["status"] == "False Positive"

def test_read_alerts_csv_non_existent(temp_csv_files):
    with pytest.raises(SystemExit) as excinfo:
        tracker.read_alerts_csv(NON_EXISTENT_CSV_PATH, False)
    assert excinfo.value.code == 1

def test_read_alerts_csv_empty_file(temp_csv_files):
    with pytest.raises(SystemExit) as excinfo:
        tracker.read_alerts_csv(EMPTY_CSV_PATH, False)
    assert excinfo.value.code == 1

def test_read_alerts_csv_missing_headers(temp_csv_files):
    with pytest.raises(SystemExit) as excinfo:
        tracker.read_alerts_csv(MISSING_HEADERS_CSV_PATH, False)
    assert excinfo.value.code == 1


# Test process_alerts
def test_process_alerts_mixed_data(capsys):
    alerts = [
        {"alert_id": "1", "signature_name": "SigA", "status": "False Positive"},
        {"alert_id": "2", "signature_name": "SigB", "status": "True Positive"},
        {"alert_id": "3", "signature_name": "SigA", "status": "True Positive"},
        {"alert_id": "4", "signature_name": "SigC", "status": "Investigating"}, # Unknown status
        {"alert_id": "5", "signature_name": "SigA", "status": "False Positive"},
        {"alert_id": "6", "signature_name": "", "status": "False Positive"}, # Missing signature
    ]
    stats = tracker.process_alerts(alerts, False)
    
    assert "SigA" in stats
    assert stats["SigA"]["total_alerts"] == 3
    assert stats["SigA"]["false_positives"] == 2

    assert "SigB" in stats
    assert stats["SigB"]["total_alerts"] == 1
    assert stats["SigB"]["false_positives"] == 0

    assert "SigC" in stats
    assert stats["SigC"]["total_alerts"] == 1
    assert stats["SigC"]["false_positives"] == 0

    captured = capsys.readouterr()
    assert "Unrecognized status 'Investigating'" in captured.err
    assert "Missing signature_name; skipping row" in captured.err

def test_process_alerts_no_false_positives():
    alerts = [
        {"alert_id": "1", "signature_name": "SigA", "status": "True Positive"},
        {"alert_id": "2", "signature_name": "SigA", "status": "True Positive"},
    ]
    stats = tracker.process_alerts(alerts, False)
    assert stats["SigA"]["total_alerts"] == 2
    assert stats["SigA"]["false_positives"] == 0

def test_process_alerts_all_false_positives():
    alerts = [
        {"alert_id": "1", "signature_name": "SigA", "status": "False Positive"},
        {"alert_id": "2", "signature_name": "SigA", "status": "False Positive"},
    ]
    stats = tracker.process_alerts(alerts, False)
    assert stats["SigA"]["total_alerts"] == 2
    assert stats["SigA"]["false_positives"] == 2

def test_process_alerts_empty_list():
    stats = tracker.process_alerts([], False)
    assert stats == {}


# Test generate_report
def test_generate_report_mixed_stats(capsys):
    stats = {
        "SigA": {"total_alerts": 10, "false_positives": 2},
        "SigB": {"total_alerts": 5, "false_positives": 5},
        "SigC": {"total_alerts": 1, "false_positives": 0},
    }
    tracker.generate_report(stats)
    captured = capsys.readouterr()
    lines = captured.out.strip().split("
")
    assert len(lines) == 4 # Header + 3 data rows
    assert "signature_name,total_alerts,false_positives,false_positive_rate" == lines[0]
    assert "SigA,10,2,0.2000" in lines
    assert "SigB,5,5,1.0000" in lines
    assert "SigC,1,0,0.0000" in lines

def test_generate_report_zero_total_alerts(capsys):
    stats = {
        "SigA": {"total_alerts": 0, "false_positives": 0},
    }
    tracker.generate_report(stats)
    captured = capsys.readouterr()
    lines = captured.out.strip().split("
")
    assert "SigA,0,0,0.0000" in lines

def test_generate_report_empty_stats(capsys):
    tracker.generate_report({})
    captured = capsys.readouterr()
    assert captured.out.strip() == "signature_name,total_alerts,false_positives,false_positive_rate"


# Test end-to-end (main function)
@patch('false_positive_tracker.parse_args')
@patch('sys.exit')
def test_main_happy_path(mock_exit, mock_parse_args, capsys, temp_csv_files):
    mock_parse_args.return_value = argparse.Namespace(
        alerts_file=str(MOCK_ALERTS_PATH),
        verbose=False
    )
    tracker.main()
    captured = capsys.readouterr()
    output = captured.out.strip()
    lines = output.split("
")
    assert "signature_name,total_alerts,false_positives,false_positive_rate" in lines[0]
    assert "Malware Activity,2,0,0.0000" in lines
    assert "Port Scan,2,2,1.0000" in lines
    assert "Suspicious Login,3,1,0.3333" in lines
    mock_exit.assert_not_called()

@patch('false_positive_tracker.parse_args')
@patch('sys.exit')
def test_main_alerts_file_not_found(mock_exit, mock_parse_args, capsys, temp_csv_files):
    mock_parse_args.return_value = argparse.Namespace(
        alerts_file=str(NON_EXISTENT_CSV_PATH),
        verbose=False
    )
    tracker.main()
    mock_exit.assert_called_with(1)

@patch('false_positive_tracker.parse_args')
@patch('sys.exit')
def test_main_empty_alerts_file(mock_exit, mock_parse_args, capsys, temp_csv_files):
    mock_parse_args.return_value = argparse.Namespace(
        alerts_file=str(EMPTY_CSV_PATH),
        verbose=False
    )
    tracker.main()
    mock_exit.assert_called_with(1)

@patch('false_positive_tracker.parse_args')
@patch('sys.exit')
def test_main_verbose_output(mock_exit, mock_parse_args, capsys, temp_csv_files):
    mock_parse_args.return_value = argparse.Namespace(
        alerts_file=str(MOCK_ALERTS_PATH),
        verbose=True
    )
    tracker.main()
    captured = capsys.readouterr() # Capture stderr for verbose logs
    assert "[INFO] Starting False Positive Tracker" in captured.err
    assert "[INFO] Attempting to read alerts file:" in captured.err
    assert "[INFO] Read 7 alert records" in captured.err
    assert "[INFO] Processed statistics for 3 signatures" in captured.err
    assert "[WARNING] Unrecognized status 'Investigating'" in captured.err
    assert "[INFO] Report generation completed successfully" in captured.err
    mock_exit.assert_not_called()
