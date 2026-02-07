import pytest
import sys
import os
import json
from pathlib import Path
from unittest.mock import patch, MagicMock

# Adjust the path to import the script
script_dir = Path(__file__).resolve().parent.parent / "src"
sys.path.insert(0, str(script_dir))

import esxi_host_hardening_checker as checker

# Define paths for test files
TESTS_DIR = Path(__file__).resolve().parent
MOCK_CONFIG_PATH = TESTS_DIR / "mock_host_config.txt"
MOCK_BASELINE_PATH = TESTS_DIR / "mock_baseline.json"
EMPTY_CONFIG_PATH = TESTS_DIR / "empty_config.txt"
EMPTY_BASELINE_PATH = TESTS_DIR / "empty_baseline.json"
INVALID_JSON_BASELINE_PATH = TESTS_DIR / "invalid_json_baseline.json"
MALFORMED_CONFIG_PATH = TESTS_DIR / "malformed_config.txt"


# Fixtures for creating temporary files
@pytest.fixture
def temp_files():
    # Create empty config
    with open(EMPTY_CONFIG_PATH, "w") as f:
        f.write("")
    # Create empty baseline
    with open(EMPTY_BASELINE_PATH, "w") as f:
        f.write("{}") # Valid empty JSON
    # Create invalid JSON baseline
    with open(INVALID_JSON_BASELINE_PATH, "w") as f:
        f.write("{invalid json}")
    # Create malformed config
    with open(MALFORMED_CONFIG_PATH, "w") as f:
        f.write("""Setting1=Value1
InvalidLine
Setting2=Value2""")
    yield
    # Clean up
    for p in [EMPTY_CONFIG_PATH, EMPTY_BASELINE_PATH, INVALID_JSON_BASELINE_PATH, MALFORMED_CONFIG_PATH]:
        if p.exists():
            p.unlink()


# Test read_host_config
def test_read_host_config_valid(temp_files):
    config = checker.read_host_config(MOCK_CONFIG_PATH)
    assert config == {
        "SSH_Enabled": "false",
        "NTP_Configured": "true",
        "Password_Policy_Complex": "true",
        "Unknown_Setting": "some_value"
    }

def test_read_host_config_non_existent(temp_files):
    with pytest.raises(SystemExit) as excinfo:
        checker.read_host_config(TESTS_DIR / "non_existent.txt")
    assert excinfo.value.code == 1

def test_read_host_config_empty(temp_files):
    config = checker.read_host_config(EMPTY_CONFIG_PATH)
    assert config == {}

def test_read_host_config_malformed_lines(temp_files, capsys):
    config = checker.read_host_config(MALFORMED_CONFIG_PATH)
    assert config == {"Setting1": "Value1", "Setting2": "Value2"}
    captured = capsys.readouterr()
    assert "[WARNING] Malformed line 2 in config file (missing '='): InvalidLine" in captured.err


# Test read_baseline
def test_read_baseline_valid(temp_files):
    baseline = checker.read_baseline(MOCK_BASELINE_PATH)
    assert baseline == {
        "SSH_Enabled": "false",
        "NTP_Configured": "true",
        "Password_Policy_Complex": "true",
        "VMotion_Enabled": "false"
    }

def test_read_baseline_non_existent(temp_files):
    with pytest.raises(SystemExit) as excinfo:
        checker.read_baseline(TESTS_DIR / "non_existent_baseline.json")
    assert excinfo.value.code == 1

def test_read_baseline_invalid_json(temp_files):
    with pytest.raises(SystemExit) as excinfo:
        checker.read_baseline(INVALID_JSON_BASELINE_PATH)
    assert excinfo.value.code == 1
    assert "Invalid JSON in baseline file" in str(excinfo.value)

def test_read_baseline_empty_json(temp_files):
    baseline = checker.read_baseline(EMPTY_BASELINE_PATH)
    assert baseline == {}


# Test compare_config_to_baseline
def test_compare_config_to_baseline_compliant():
    config = {
        "SSH_Enabled": "false",
        "NTP_Configured": "true",
        "Password_Policy_Complex": "true",
    }
    baseline = {
        "SSH_Enabled": "false",
        "NTP_Configured": "true",
        "Password_Policy_Complex": "true",
    }
    non_compliant = checker.compare_config_to_baseline(config, baseline)
    assert non_compliant == []

def test_compare_config_to_baseline_non_compliant_values():
    config = {
        "SSH_Enabled": "true",
        "NTP_Configured": "false",
        "Password_Policy_Complex": "false",
    }
    baseline = {
        "SSH_Enabled": "false",
        "NTP_Configured": "true",
        "Password_Policy_Complex": "true",
    }
    non_compliant = checker.compare_config_to_baseline(config, baseline)
    assert ("SSH_Enabled", "false", "true") in non_compliant
    assert ("NTP_Configured", "true", "false") in non_compliant
    assert ("Password_Policy_Complex", "true", "false") in non_compliant
    assert len(non_compliant) == 3

def test_compare_config_to_baseline_missing_config_keys():
    config = {
        "SSH_Enabled": "false",
    }
    baseline = {
        "SSH_Enabled": "false",
        "NTP_Configured": "true",
        "VMotion_Enabled": "false"
    }
    non_compliant = checker.compare_config_to_baseline(config, baseline)
    assert ("NTP_Configured", "true", "<MISSING>") in non_compliant
    assert ("VMotion_Enabled", "false", "<MISSING>") in non_compliant
    assert len(non_compliant) == 2


# Test generate_report
def test_generate_report_no_findings(capsys):
    checker.generate_report([])
    captured = capsys.readouterr()
    assert "All checked settings are compliant." in captured.out

def test_generate_report_with_findings(capsys):
    findings = [
        ("SettingA", "ExpectedA", "ActualA"),
        ("SettingB", "ExpectedB", "ActualB"),
    ]
    checker.generate_report(findings)
    captured = capsys.readouterr()
    assert "Non-compliant ESXi host settings detected:" in captured.out
    assert "Setting Key   : SettingA" in captured.out
    assert "Expected Value: ExpectedA" in captured.out
    assert "Actual Value  : ActualA" in captured.out


# Test end-to-end (main function)
@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print') # Mock print to capture stdout
def test_main_happy_path(mock_print, mock_parse_args, temp_files):
    mock_parse_args.return_value = MagicMock(
        config_file=str(MOCK_CONFIG_PATH),
        baseline_file=str(MOCK_BASELINE_PATH),
        verbose=False
    )
    checker.main()
    mock_print.assert_any_call("Non-compliant ESXi host settings detected:")
    mock_print.assert_any_call("Setting Key   : VMotion_Enabled")
    mock_print.assert_any_call("Expected Value: false")
    mock_print.assert_any_call("Actual Value  : <MISSING>")

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit') # Mock sys.exit to prevent exiting during test
def test_main_config_file_not_found(mock_exit, mock_parse_args, temp_files):
    mock_parse_args.return_value = MagicMock(
        config_file=str(TESTS_DIR / "non_existent_config.txt"),
        baseline_file=str(MOCK_BASELINE_PATH),
        verbose=False
    )
    checker.main()
    mock_exit.assert_called_with(1)

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit') # Mock sys.exit to prevent exiting during test
def test_main_baseline_file_not_found(mock_exit, mock_parse_args, temp_files):
    mock_parse_args.return_value = MagicMock(
        config_file=str(MOCK_CONFIG_PATH),
        baseline_file=str(TESTS_DIR / "non_existent_baseline.json"),
        verbose=False
    )
    checker.main()
    mock_exit.assert_called_with(1)

@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print')
def test_main_verbose_output(mock_print, mock_parse_args, capsys, temp_files):
    mock_parse_args.return_value = MagicMock(
        config_file=str(MOCK_CONFIG_PATH),
        baseline_file=str(MOCK_BASELINE_PATH),
        verbose=True
    )
    checker.main()
    captured = capsys.readouterr() # Capture stderr for verbose logs
    assert "[INFO] Reading host configuration file" in captured.err
    assert "[INFO] Reading baseline file" in captured.err
    assert "[INFO] Comparing host configuration to baseline" in captured.err
