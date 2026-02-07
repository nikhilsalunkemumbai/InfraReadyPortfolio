Describe "VM Snapshot Security Check" {
    # Define the path to the script and test CSV
    $scriptPath = Join-Path (Get-Item -Path $PSScriptRoot).Parent.FullName "src\vm_snapshot_security_check.ps1"
    $testCsvPath = Join-Path $PSScriptRoot "test_snapshots.csv"
    $emptyCsvPath = Join-Path $PSScriptRoot "empty.csv"
    $invalidCsvPath = Join-Path $PSScriptRoot "non_existent.csv"

    # Create an empty CSV for testing purposes
    Set-Content -Path $emptyCsvPath -Value "vm_name,snapshot_name,creation_date,description"

    # Load the script functions for testing
    . $scriptPath

    # Clean up created files after all tests
    AfterAll {
        Remove-Item $emptyCsvPath -ErrorAction SilentlyContinue
    }

    Context "Read-SnapshotData Function" {
        It "should read a valid CSV file successfully" {
            $data = Read-SnapshotData -Path $testCsvPath
            $data | Should Not BeNullOrEmpty
            ($data | Measure-Object).Count | Should Be 5
        }

        It "should throw an error for a non-existent CSV file" {
            { Read-SnapshotData -Path $invalidCsvPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "CSV file not found at path: $invalidCsvPath"
        }

        It "should throw an error for an empty CSV file" {
            { Read-SnapshotData -Path $emptyCsvPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "CSV file is empty or could not be parsed."
        }
    }

    Context "Process-SnapshotData Function" {
        $sampleData = @(
            [PSCustomObject]@{ vm_name = "VM01"; snapshot_name = "SnapA"; creation_date = (Get-Date).AddDays(-10).ToString('yyyy-MM-dd'); description = "Recent" },
            [PSCustomObject]@{ vm_name = "VM02"; snapshot_name = "SnapB"; creation_date = (Get-Date).AddDays(-40).ToString('yyyy-MM-dd'); description = "Old" },
            [PSCustomObject]@{ vm_name = "VM03"; snapshot_name = "SnapC"; creation_date = (Get-Date).AddDays(-5).ToString('yyyy-MM-dd'); description = "" },
            [PSCustomObject]@{ vm_name = "VM04"; snapshot_name = "SnapD"; creation_date = "InvalidDate"; description = "Bad Date" },
            [PSCustomObject]@{ vm_name = "VM05"; snapshot_name = "SnapE"; creation_date = (Get-Date).AddDays(-10).ToString('yyyy-MM-dd'); description = "OK" }
        )

        It "should identify snapshots older than MaxAgeDays" {
            $findings = Process-SnapshotData -SnapshotData $sampleData -MaxAge 30
            $findings | Should Not BeNullOrEmpty
            ($findings | Where-Object { $_.VMName -eq "VM02" -and $_.Reasons -like "*OLDER_THAN_MAX_AGE*" }) | Should Not BeNull
        }

        It "should identify snapshots with missing descriptions" {
            $findings = Process-SnapshotData -SnapshotData $sampleData -MaxAge 30
            $findings | Should Not BeNullOrEmpty
            ($findings | Where-Object { $_.VMName -eq "VM03" -and $_.Reasons -like "*MISSING_DESCRIPTION*" }) | Should Not BeNull
        }

        It "should identify snapshots with invalid creation dates" {
            $findings = Process-SnapshotData -SnapshotData $sampleData -MaxAge 30
            $findings | Should Not BeNullOrEmpty
            ($findings | Where-Object { $_.VMName -eq "VM04" -and $_.Reasons -like "*INVALID_CREATION_DATE*" }) | Should Not BeNull
        }

        It "should not flag compliant snapshots" {
            $findings = Process-SnapshotData -SnapshotData $sampleData -MaxAge 30
            ($findings | Where-Object { $_.VMName -eq "VM01" }).Count | Should Be 0
            ($findings | Where-Object { $_.VMName -eq "VM05" }).Count | Should Be 0
        }

        It "should return an empty array if no non-compliant snapshots are found" {
            $compliantData = @(
                [PSCustomObject]@{ vm_name = "VM06"; snapshot_name = "SnapF"; creation_date = (Get-Date).AddDays(-5).ToString('yyyy-MM-dd'); description = "Recent" }
            )
            $findings = Process-SnapshotData -SnapshotData $compliantData -MaxAge 30
            $findings | Should BeEmpty
        }
    }

    Context "Generate-Report Function" {
        $mockFindings = @(
            [PSCustomObject]@{ VMName = "VMTest1"; SnapshotName = "OldSnap"; Reasons = "OLDER_THAN_MAX_AGE" },
            [PSCustomObject]@{ VMName = "VMTest2"; SnapshotName = "NoDesc"; Reasons = "MISSING_DESCRIPTION" }
        )

        It "should print a report for findings to output" {
            $report = Invoke-Command { Generate-Report -Findings $mockFindings } | Out-String
            $report | Should Contain "VMTest1"
            $report | Should Contain "OLDER_THAN_MAX_AGE"
            $report | Should Contain "VMTest2"
            $report | Should Contain "MISSING_DESCRIPTION"
        }

        It "should print a message when no non-compliant snapshots are found" {
            $report = Invoke-Command { Generate-Report -Findings @() } | Out-String
            $report | Should Contain "No non-compliant VM snapshots found."
        }
    }

    Context "End-to-End Script Execution" {
        It "should execute the script successfully with valid data and produce findings" {
            # This test uses the actual script and CSV created previously
            $output = & $scriptPath -CsvPath $testCsvPath -MaxAgeDays 30 | Out-String
            $output | Should Contain "VM Snapshot Security Check started"
            $output | Should Contain "VM02" # Older snapshot
            $output | Should Contain "Old snapshot"
            $output | Should Contain "OLDER_THAN_MAX_AGE"
            $output | Should Contain "VM03" # Missing description
            $output | Should Contain "MISSING_DESCRIPTION"
            $output | Should Contain "VM04" # Invalid date
            $output | Should Contain "INVALID_CREATION_DATE"
            $output | Should Contain "VM Snapshot Security Check completed successfully"
        }

        It "should exit with error for an invalid CSV path" {
            { & $scriptPath -CsvPath $invalidCsvPath -MaxAgeDays 30 } | Should Throw
        }

        It "should exit with error for an empty CSV path" {
            { & $scriptPath -CsvPath $emptyCsvPath -MaxAgeDays 30 } | Should Throw
        }

        It "should handle verbose logging when -Verbose is used" {
            $output = & $scriptPath -CsvPath $testCsvPath -MaxAgeDays 30 -Verbose | Out-String
            $output | Should Contain "[INFO]"
            $output | Should Contain "[WARNING]" # For invalid date
        }
    }
}