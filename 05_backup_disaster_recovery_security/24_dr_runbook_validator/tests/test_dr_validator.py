import pytest
import sys
import os
from pathlib import Path
from unittest.mock import patch, MagicMock

# Adjust the path to import the script
script_dir = Path(__file__).resolve().parent.parent / "src"
sys.path.insert(0, str(script_dir))

import dr_runbook_validator as validator

# Define paths for test files
TESTS_DIR = Path(__file__).resolve().parent
MOCK_RUNBOOK_PATH = TESTS_DIR / "mock_runbook.yaml"
EMPTY_RUNBOOK_PATH = TESTS_DIR / "empty_runbook.yaml"
NON_EXISTENT_RUNBOOK_PATH = TESTS_DIR / "non_existent_runbook.yaml"
SIMPLE_RUNBOOK_PATH = TESTS_DIR / "simple_runbook.yaml"
BLANK_LINES_RUNBOOK_PATH = TESTS_DIR / "blank_lines_runbook.yaml"


# Fixture to create temporary files for testing
@pytest.fixture
def temp_runbook_files():
    # Create empty runbook
    with open(EMPTY_RUNBOOK_PATH, "w", encoding="utf-8") as f:
        f.write("")

    # Create simple runbook
    with open(SIMPLE_RUNBOOK_PATH, "w", encoding="utf-8") as f:
        f.write("""SectionA:
  key: val
SectionB:
  - item1""")

    # Create runbook with blank lines and comments
    with open(BLANK_LINES_RUNBOOK_PATH, "w", encoding="utf-8") as f:
        f.write("""# This is a comment

SectionX:
  val: 1

  # Another comment
SectionY:""")

    yield # Tests run here

    # Clean up
    for p in [EMPTY_RUNBOOK_PATH, SIMPLE_RUNBOOK_PATH, BLANK_LINES_RUNBOOK_PATH]:
        if p.exists():
            p.unlink()


# Test parse_required_sections
def test_parse_required_sections_valid():
    sections = validator.parse_required_sections("Metadata, Objective, Steps")
    assert sections == ["Metadata", "Objective", "Steps"]

def test_parse_required_sections_with_spaces():
    sections = validator.parse_required_sections("  Meta,  Obj , Steps  ")
    assert sections == ["Meta", "Obj", "Steps"]

def test_parse_required_sections_empty():
    with pytest.raises(SystemExit) as excinfo:
        validator.parse_required_sections("")
    assert excinfo.value.code == 1
    assert "No valid required sections were provided." in str(excinfo.value)

def test_parse_required_sections_only_commas():
    with pytest.raises(SystemExit) as excinfo:
        validator.parse_required_sections(", , ,")
    assert excinfo.value.code == 1
    assert "No valid required sections were provided." in str(excinfo.value)


# Test read_runbook_lines
def test_read_runbook_lines_valid(temp_runbook_files):
    lines = validator.read_runbook_lines(str(MOCK_RUNBOOK_PATH), False)
    assert len(lines) > 0
    assert "Metadata:\\n" in lines
    assert "Objective:\\n" in lines

def test_read_runbook_lines_non_existent(temp_runbook_files):
    with pytest.raises(SystemExit) as excinfo:
        validator.read_runbook_lines(str(NON_EXISTENT_RUNBOOK_PATH), False)
    assert excinfo.value.code == 1
    assert "Runbook file not found" in str(excinfo.value)

def test_read_runbook_lines_empty_file(temp_runbook_files):
    lines = validator.read_runbook_lines(str(EMPTY_RUNBOOK_PATH), False)
    assert lines == []


# Test find_top_level_keys
def test_find_top_level_keys_valid():
    lines = [
        "Metadata:",
        "  Version: 1.0",
        "Objective:",
        "Prerequisites:",
        "  - Access to backup systems",
        "Steps:",
        "  - Step1: Verify outage",
        "Testing:",
        "  - LastTested: 2026-01-01"
    ]
    found_keys = validator.find_top_level_keys(lines, False)
    assert found_keys == {"Metadata", "Objective", "Prerequisites", "Steps", "Testing"}

def test_find_top_level_keys_nested_keys_ignored():
    lines = [
        "ParentKey:",
        "  ChildKey:",
        "    GrandchildKey: value",
        "AnotherKey:"
    ]
    found_keys = validator.find_top_level_keys(lines, False)
    assert found_keys == {"ParentKey", "AnotherKey"}

def test_find_top_level_keys_blank_lines_and_comments(temp_runbook_files):
    lines = validator.read_runbook_lines(str(BLANK_LINES_RUNBOOK_PATH), False)
    found_keys = validator.find_top_level_keys(lines, False)
    assert found_keys == {"SectionX", "SectionY"}

def test_find_top_level_keys_empty_content():
    found_keys = validator.find_top_level_keys([], False)
    assert found_keys == set()


# Test validate_runbook
def test_validate_runbook_all_present():
    found = {"Metadata", "Objective", "Steps"}
    required = ["Metadata", "Objective", "Steps"]
    missing = validator.validate_runbook(found, required, False)
    assert missing == []

def test_validate_runbook_some_missing():
    found = {"Metadata", "Steps"}
    required = ["Metadata", "Objective", "Steps"]
    missing = validator.validate_runbook(found, required, False)
    assert missing == ["Objective"]

def test_validate_runbook_none_required():
    found = {"Metadata", "Steps"}
    required = []
    missing = validator.validate_runbook(found, required, False)
    assert missing == []


# Test generate_output
def test_generate_output_no_missing(capsys):
    validator.generate_output([])
    captured = capsys.readouterr()
    assert "Validation OK" in captured.out

def test_generate_output_with_missing(capsys):
    missing = ["SectionA", "SectionB"]
    validator.generate_output(missing)
    captured = capsys.readouterr()
    assert "MISSING_SECTION: SectionA" in captured.out
    assert "MISSING_SECTION: SectionB" in captured.out


# Test end-to-end (main function)
@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print') # Mock print to capture stdout
def test_main_happy_path(mock_print, mock_parse_args, temp_runbook_files):
    mock_parse_args.return_value = MagicMock(
        runbook_file=str(MOCK_RUNBOOK_PATH),
        required_sections="Metadata,Objective,Prerequisites,Steps,Testing",
        verbose=False
    )
    validator.main()
    mock_print.assert_any_call("Validation OK")

@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print')
def test_main_some_missing(mock_print, mock_parse_args, temp_runbook_files):
    mock_parse_args.return_value = MagicMock(
        runbook_file=str(MOCK_RUNBOOK_PATH),
        required_sections="Metadata,Objective,NonExistentSection",
        verbose=False
    )
    validator.main()
    mock_print.assert_any_call("MISSING_SECTION: NonExistentSection")

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit') # Mock sys.exit to prevent exiting during test
def test_main_runbook_not_found(mock_exit, mock_parse_args, temp_runbook_files):
    mock_parse_args.return_value = MagicMock(
        runbook_file=str(NON_EXISTENT_RUNBOOK_PATH),
        required_sections="Metadata",
        verbose=False
    )
    validator.main()
    mock_exit.assert_called_with(1)
    assert "Runbook file not found" in mock_exit.call_args[0][0]

@patch('argparse.ArgumentParser.parse_args')
@patch('sys.exit')
def test_main_missing_required_sections_arg(mock_exit, mock_parse_args, temp_runbook_files):
    # This scenario would be caught by argparse.ArgumentParser by default if it was truly missing
    # But if an empty string was passed, our parse_required_sections catches it
    mock_parse_args.return_value = MagicMock(
        runbook_file=str(MOCK_RUNBOOK_PATH),
        required_sections="",
        verbose=False
    )
    validator.main()
    mock_exit.assert_called_with(1)
    assert "No valid required sections were provided." in mock_exit.call_args[0][0]


@patch('argparse.ArgumentParser.parse_args')
@patch('builtins.print')
def test_main_verbose_output(mock_print, mock_parse_args, capsys, temp_runbook_files):
    mock_parse_args.return_value = MagicMock(
        runbook_file=str(MOCK_RUNBOOK_PATH),
        required_sections="Metadata,Objective",
        verbose=True
    )
    validator.main()
    captured = capsys.readouterr() # Capture stderr for verbose logs
    assert "[INFO] Starting DR Runbook Validator." in captured.err
    assert "[INFO] Required sections parsed: ['Metadata', 'Objective']" in captured.err
    assert "[INFO] Read" in captured.err # specific line count will vary
    assert "[INFO] Found top-level key 'Metadata'" in captured.err
    assert "[INFO] Top-level keys found in runbook:" in captured.err
    assert "[INFO] Required section present: Metadata" in captured.err
    assert "[INFO] DR Runbook Validator completed." in captured.err
