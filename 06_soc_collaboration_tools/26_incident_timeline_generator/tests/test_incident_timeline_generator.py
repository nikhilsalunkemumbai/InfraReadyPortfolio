import pytest
import sys
import os
import csv
from datetime import datetime
from pathlib import Path
from unittest.mock import patch, MagicMock

# Adjust the path to import the script
script_dir = Path(__file__).resolve().parent.parent / "src"
sys.path.insert(0, str(script_dir))

import incident_timeline_generator as generator

# Define paths for test files
TESTS_DIR = Path(__file__).resolve().parent
MOCK_LOGS_DIR = TESTS_DIR / "logs"
NON_EXISTENT_GLOB = TESTS_DIR / "non_existent_logs/*.log"


# Fixture to prepare log files
@pytest.fixture(scope="module")
def setup_log_files():
    # Ensure logs directory exists
    MOCK_LOGS_DIR.mkdir(exist_ok=True)
    
    # Create an empty log file
    with open(MOCK_LOGS_DIR / "empty.log", "w") as f:
        pass

    # Create a log file with only invalid lines
    with open(MOCK_LOGS_DIR / "invalid_timestamps.log", "w") as f:
        f.write("""Just some text
Another line without timestamp
""")

    yield
    # Cleanup (already handled by outer test setup or manual deletion)


# Test discover_log_files
def test_discover_log_files_valid_pattern(setup_log_files):
    files = generator.discover_log_files(str(MOCK_LOGS_DIR / "*.log"))
    assert len(files) >= 3 # log1.log, log2.log, empty.log, invalid_timestamps.log

def test_discover_log_files_no_match(setup_log_files):
    with pytest.raises(SystemExit) as excinfo:
        generator.discover_log_files(str(NON_EXISTENT_GLOB))
    assert excinfo.value.code == 1
    assert "No files matched the glob pattern" in str(excinfo.value)


# Test parse_timestamp_from_line
def test_parse_timestamp_from_line_valid():
    timestamp, line = generator.parse_timestamp_from_line("2026-01-01T12:30:00Z Event happened")
    assert timestamp == datetime(2026, 1, 1, 12, 30, 0)
    assert line == "2026-01-01T12:30:00Z Event happened"

def test_parse_timestamp_from_line_invalid_format():
    with pytest.raises(ValueError):
        generator.parse_timestamp_from_line("Invalid Date String Event happened")

def test_parse_timestamp_from_line_empty_line():
    with pytest.raises(ValueError, match="Empty line"):
        generator.parse_timestamp_from_line("")


# Test read_and_collect_logs
def test_read_and_collect_logs_valid_files(setup_log_files):
    files = [str(MOCK_LOGS_DIR / "log1.log"), str(MOCK_LOGS_DIR / "log2.log")]
    entries = generator.read_and_collect_logs(files)
    assert len(entries) == 4
    # Check that invalid line is skipped
    assert not any("Invalid line" in entry[1] for entry in entries)

def test_read_and_collect_logs_no_valid_entries(setup_log_files):
    files = [str(MOCK_LOGS_DIR / "empty.log"), str(MOCK_LOGS_DIR / "invalid_timestamps.log")]
    with pytest.raises(SystemExit) as excinfo:
        generator.read_and_collect_logs(files)
    assert excinfo.value.code == 1
    assert "No valid log entries with parsable timestamps were found." in str(excinfo.value)

def test_read_and_collect_logs_non_existent_file(setup_log_files, capsys):
    files = [str(MOCK_LOGS_DIR / "log1.log"), str(NON_EXISTENT_GLOB)]
    entries = generator.read_and_collect_logs(files)
    assert len(entries) == 2 # Only log1.log entries
    captured = capsys.readouterr()
    assert "[ERROR] File not found" in captured.err


# Test sort_log_entries
def test_sort_log_entries():
    unsorted = [
        (datetime(2026, 1, 1, 10, 0, 2), "Event B"),
        (datetime(2026, 1, 1, 10, 0, 0), "Event A"),
        (datetime(2026, 1, 1, 10, 0, 1), "Event C"),
    ]
    sorted_entries = generator.sort_log_entries(unsorted)
    assert sorted_entries[0][0] == datetime(2026, 1, 1, 10, 0, 0)
    assert sorted_entries[1][0] == datetime(2026, 1, 1, 10, 0, 1)
    assert sorted_entries[2][0] == datetime(2026, 1, 1, 10, 0, 2)

def test_sort_log_entries_empty():
    assert generator.sort_log_entries([]) == []


# Test output_csv
def test_output_csv(capsys):
    entries = [
        (datetime(2026, 1, 1, 10, 0, 0), "Log Line 1"),
        (datetime(2026, 1, 1, 10, 0, 1), "Log Line 2"),
    ]
    generator.output_csv(entries)
    captured = capsys.readouterr()
    expected_output = """timestamp,event_description
2026-01-01T10:00:00,Log Line 1
2026-01-01T10:00:01,Log Line 2
"""
    assert captured.out == expected_output

def test_output_csv_empty(capsys):
    generator.output_csv([])
    captured = capsys.readouterr()
    assert captured.out == "timestamp,event_description\\n"


# Test end-to-end (main function)
@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_happy_path(mock_exit, mock_parse_args, capsys, setup_log_files):
    mock_parse_args.return_value = MagicMock(
        input_glob=str(MOCK_LOGS_DIR / "*.log"),
        verbose=True
    )
    generator.main()
    captured = capsys.readouterr()
    assert "timestamp,event_description" in captured.out
    assert "2026-01-01T10:00:00,2026-01-01T10:00:00Z Event A occurred" in captured.out
    assert "2026-01-01T10:00:01,2026-01-01T10:00:01Z Event C occurred" in captured.out
    assert "2026-01-01T10:00:02,2026-01-01T10:00:02Z Event B occurred" in captured.out
    assert "2026-01-01T10:00:03,2026-01-01T10:00:03Z Event D occurred" in captured.out
    assert "[INFO] Incident Timeline Generator started" in captured.err
    mock_exit.assert_not_called()

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_no_files_match_glob(mock_exit, mock_parse_args, capsys, setup_log_files):
    mock_parse_args.return_value = MagicMock(
        input_glob=str(NON_EXISTENT_GLOB),
        verbose=False
    )
    generator.main()
    mock_exit.assert_called_with(1)
    captured = capsys.readouterr()
    assert "No files matched the glob pattern" in captured.err

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_no_valid_log_entries(mock_exit, mock_parse_args, capsys, setup_log_files):
    mock_parse_args.return_value = MagicMock(
        input_glob=str(MOCK_LOGS_DIR / "invalid_timestamps.log"),
        verbose=False
    )
    generator.main()
    mock_exit.assert_called_with(1)
    captured = capsys.readouterr()
    assert "No valid log entries with parsable timestamps were found." in captured.err
