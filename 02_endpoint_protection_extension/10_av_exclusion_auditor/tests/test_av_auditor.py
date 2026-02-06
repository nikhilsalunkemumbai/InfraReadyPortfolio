import pytest
import sys
import os
import json
import csv
from pathlib import Path
from unittest.mock import patch, MagicMock

# Adjust the path to import the script
script_dir = Path(__file__).resolve().parent.parent / "src"
sys.path.insert(0, str(script_dir))

import av_auditor as auditor

# Define paths for test files and directories
TESTS_DIR = Path(__file__).resolve().parent
MOCK_EXCLUSIONS_PATH = TESTS_DIR / "mock_exclusions.json"
EMPTY_JSON_PATH = TESTS_DIR / "empty.json"
INVALID_JSON_PATH = TESTS_DIR / "invalid.json"
MISSING_KEY_JSON_PATH = TESTS_DIR / "missing_key.json"
NOT_A_LIST_JSON_PATH = TESTS_DIR / "not_a_list.json"
NON_EXISTENT_PATH = TESTS_DIR / "non_existent.json"


# Fixture to create temporary JSON files for testing
@pytest.fixture
def temp_json_files():
    with open(EMPTY_JSON_PATH, "w") as f:
        f.write("{}") # Empty but valid JSON

    with open(INVALID_JSON_PATH, "w") as f:
        f.write("{invalid json}")

    with open(MISSING_KEY_JSON_PATH, "w") as f:
        f.write('{"other_key": []}') # Missing "exclusions" key

    with open(NOT_A_LIST_JSON_PATH, "w") as f:
        f.write('{"exclusions": "not_a_list"}') # "exclusions" is not a list

    yield # Tests run here

    # Clean up
    for p in [EMPTY_JSON_PATH, INVALID_JSON_PATH, MISSING_KEY_JSON_PATH, NOT_A_LIST_JSON_PATH]:
        if p.exists():
            p.unlink()


# Test read_exclusions
def test_read_exclusions_valid(temp_json_files):
    exclusions = auditor.read_exclusions(MOCK_EXCLUSIONS_PATH, False)
    assert len(exclusions) == 12
    assert "C:" in exclusions

def test_read_exclusions_non_existent(temp_json_files):
    with pytest.raises(FileNotFoundError, match="Input file not found"):
        auditor.read_exclusions(NON_EXISTENT_PATH, False)

def test_read_exclusions_invalid_json(temp_json_files):
    with pytest.raises(ValueError, match="Invalid JSON format"):
        auditor.read_exclusions(INVALID_JSON_PATH, False)

def test_read_exclusions_missing_key(temp_json_files):
    with pytest.raises(ValueError, match="JSON must contain a top-level 'exclusions' key"):
        auditor.read_exclusions(MISSING_KEY_JSON_PATH, False)

def test_read_exclusions_not_a_list(temp_json_files):
    with pytest.raises(ValueError, match="'exclusions' must be a list"):
        auditor.read_exclusions(NOT_A_LIST_JSON_PATH, False)

def test_read_exclusions_empty_but_valid(temp_json_files):
    exclusions = auditor.read_exclusions(EMPTY_JSON_PATH, False)
    assert exclusions == []


# Test normalize_path
def test_normalize_path():
    assert auditor.normalize_path(r"C:\Path\To\File.TXT") == "c:/path/to/file.txt"
    assert auditor.normalize_path("/path/to/file.txt") == "/path/to/file.txt" # Already normalized
    assert auditor.normalize_path(r"%PROGRAMFILES%\App\*") == "%programfiles%/app/*"


# Test analyze_exclusion
def test_analyze_exclusion_high_risk():
    assert auditor.analyze_exclusion("C:") == ("High Risk", "Root drive exclusion")
    assert auditor.analyze_exclusion("/") == ("High Risk", "Entire filesystem or wildcard exclusion")
    assert auditor.analyze_exclusion("*") == ("High Risk", "Entire filesystem or wildcard exclusion")
    assert auditor.analyze_exclusion(r"C:\Windows\Temp\*") == ("High Risk", "Windows temporary directory exclusion")
    assert auditor.analyze_exclusion("/users/admin/evil.exe") == ("High Risk", "Executable excluded in user profile")


def test_analyze_exclusion_medium_risk():
    assert auditor.analyze_exclusion(r"C:\Program Files\My App\Temp\*") == ("Medium Risk", "Temporary directory under Program Files")
    assert auditor.analyze_exclusion("/users/jdoe/documents/*") == ("Medium Risk", "User Documents directory exclusion")
    assert auditor.analyze_exclusion(r"C:\Scripts\app.js") == ("Medium Risk", "JavaScript file excluded")

def test_analyze_exclusion_low_risk():
    assert auditor.analyze_exclusion(r"C:\Program Files\My App\Binary.exe") == ("Low Risk", "Specific application directory under Program Files")
    assert auditor.analyze_exclusion(r"C:\Specific\File.txt") == ("Low Risk", "Specific file exclusion")

def test_analyze_exclusion_unknown_risk():
    assert auditor.analyze_exclusion(r"C:\NonStandard\Path\App.data") == ("Unknown Risk", "No matching risk pattern identified")

def test_analyze_exclusion_env_vars():
    assert auditor.analyze_exclusion("%SYSTEMDRIVE%") == ("High Risk", "System drive environment variable exclusion")


# Test generate_report
def test_generate_report_mixed_exclusions(temp_json_files):
    exclusions = auditor.read_exclusions(MOCK_EXCLUSIONS_PATH, False)
    report = auditor.generate_report(exclusions, False)

    high_risks = [r for r in report if r["Calculated Risk Level"] == "High Risk"]
    medium_risks = [r for r in report if r["Calculated Risk Level"] == "Medium Risk"]
    low_risks = [r for r in report if r["Calculated Risk Level"] == "Low Risk"]
    unknown_risks = [r for r in report if r["Calculated Risk Level"] == "Unknown Risk"]

    assert len(report) == 12
    assert len(high_risks) >= 6 # C:\, /, Windows\Temp, %SYSTEMDRIVE%, users/admin/evil.exe (malware.exe), ps1
    assert len(medium_risks) >= 2 # temp in Program Files, User Docs
    assert len(low_risks) >= 2 # Specific application directory, specific file
    assert len(unknown_risks) >= 0

def test_generate_report_empty_exclusions():
    report = auditor.generate_report([], False)
    assert report == []

def test_generate_report_non_string_exclusion(capsys):
    exclusions = ["valid", 123, "another_valid"] # 123 is not a string
    report = auditor.generate_report(exclusions, True) # verbose to capture warning
    assert len(report) == 2 # Only valid ones are processed
    captured = capsys.readouterr()
    assert "Skipping non-string exclusion entry: 123" in captured.err


# Test write_csv_report and print_csv_report
def test_write_csv_report(tmp_path):
    output_file = tmp_path / "report.csv"
    report_data = [
        {"Exclusion Path": "C:	emp", "Calculated Risk Level": "Medium Risk", "Reason for Risk": "Temporary directory"},
    ]
    auditor.write_csv_report(report_data, output_file)
    with open(output_file, "r") as f:
        content = f.read()
    assert "Exclusion Path,Calculated Risk Level,Reason for Risk" in content
    assert '"C:	emp","Medium Risk","Temporary directory"' in content

def test_print_csv_report(capsys):
    report_data = [
        {"Exclusion Path": "/etc", "Calculated Risk Level": "High Risk", "Reason for Risk": "Critical system path"},
    ]
    auditor.print_csv_report(report_data)
    captured = capsys.readouterr()
    assert "Exclusion Path,Calculated Risk Level,Reason for Risk" in captured.out
    assert '"/etc","High Risk","Critical system path"' in captured.out


# Test end-to-end (main function)
@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_to_stdout(mock_exit, mock_parse_args, capsys, temp_json_files):
    mock_parse_args.return_value = MagicMock(
        input=str(MOCK_EXCLUSIONS_PATH),
        output=None,
        verbose=False
    )
    auditor.main()
    captured = capsys.readouterr()
    output = captured.out
    assert "Exclusion Path,Calculated Risk Level,Reason for Risk" in output
    assert '"C:","High Risk","Root drive exclusion"' in output
    assert r'"C:\Users\Guest\Downloads\malware.exe","High Risk","Executable excluded in user profile"' in output # Example of inferred
    assert '"D:/Specific/Application/Path/app.exe","Low Risk","Specific application directory under Program Files"' in output
    mock_exit.assert_not_called()

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_to_file(mock_exit, mock_parse_args, tmp_path, temp_json_files):
    output_file = tmp_path / "audit_report.csv"
    mock_parse_args.return_value = MagicMock(
        input=str(MOCK_EXCLUSIONS_PATH),
        output=str(output_file),
        verbose=False
    )
    auditor.main()
    assert output_file.exists()
    content = output_file.read_text()
    assert "Exclusion Path,Calculated Risk Level,Reason for Risk" in content
    assert '"C:","High Risk","Root drive exclusion"' in content
    mock_exit.assert_not_called()

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_non_existent_input_file(mock_exit, mock_parse_args, capsys):
    mock_parse_args.return_value = MagicMock(
        input=str(NON_EXISTENT_PATH),
        output=None,
        verbose=False
    )
    auditor.main()
    mock_exit.assert_called_with(1)
    captured = capsys.readouterr()
    assert "Input file not found" in captured.err

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_verbose_output(mock_exit, mock_parse_args, capsys, temp_json_files):
    mock_parse_args.return_value = MagicMock(
        input=str(MOCK_EXCLUSIONS_PATH),
        output=None,
        verbose=True
    )
    auditor.main()
    captured = capsys.readouterr()
    assert "[INFO] Loaded 12 exclusions from input file" in captured.err
    assert "[INFO] Analyzed exclusion 'C:' -> High Risk" in captured.err
    mock_exit.assert_not_called()
