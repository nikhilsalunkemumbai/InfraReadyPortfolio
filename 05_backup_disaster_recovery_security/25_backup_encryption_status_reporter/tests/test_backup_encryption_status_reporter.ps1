Describe "Backup Encryption Status Reporter" {
    # Define the path to the script and test CSV
    $scriptPath = Join-Path (Get-Item -Path $PSScriptRoot).Parent.FullName "src\backup_encryption_status_reporter.ps1"
    $testManifestPath = Join-Path $PSScriptRoot "mock_manifest.csv"
    $emptyManifestPath = Join-Path $PSScriptRoot "empty_manifest.csv"
    $noHeaderManifestPath = Join-Path $PSScriptRoot "no_header_manifest.csv"
    $missingColManifestPath = Join-Path $PSScriptRoot "missing_col_manifest.csv"
    $nonExistentManifestPath = Join-Path $PSScriptRoot "non_existent.csv"

    # Create empty and malformed manifests for testing purposes
    Set-Content -Path $emptyManifestPath -Value ""
    Set-Content -Path $noHeaderManifestPath -Value "val1,val2,val3,val4"
    Set-Content -Path $missingColManifestPath -Value "backup_set,file_path,encryption_tool`nval1,val2,val3"

    # Load the script functions for testing
    . $scriptPath

    # Clean up created files after all tests
    AfterAll {
        Remove-Item $emptyManifestPath -ErrorAction SilentlyContinue
        Remove-Item $noHeaderManifestPath -ErrorAction SilentlyContinue
        Remove-Item $missingColManifestPath -ErrorAction SilentlyContinue
    }

    Context "Read-ManifestData Function" {
        It "should read a valid manifest CSV file successfully" {
            $data = Read-ManifestData -Path $testManifestPath
            $data | Should Not BeNullOrEmpty
            ($data | Measure-Object).Count | Should Be 6
            $data[0].backup_set | Should Be "DailyFull"
        }

        It "should throw an error for a non-existent manifest file" {
            { Read-ManifestData -Path $nonExistentManifestPath } | Should Throw -ErrorType ([System.IO.FileNotFoundException]) -Message "Manifest file not found: $nonExistentManifestPath"
        }

        It "should throw an error for an empty manifest file" {
            { Read-ManifestData -Path $emptyManifestPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "Manifest file is empty or could not be parsed."
        }

        It "should throw an error for a manifest with no headers" {
            { Read-ManifestData -Path $noHeaderManifestPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException])
        }
    }

    Context "Process-EncryptionStatus Function" {
        It "should correctly process manifest data with mixed statuses" {
            $manifestData = @(
                [PSCustomObject]@{ backup_set = "1"; file_path = "f1"; encryption_tool = "t1"; encryption_status = "Applied" },
                [PSCustomObject]@{ backup_set = "2"; file_path = "f2"; encryption_tool = "t2"; encryption_status = "Not Applied" },
                [PSCustomObject]@{ backup_set = "3"; file_path = "f3"; encryption_tool = "t3"; encryption_status = "Applied" },
                [PSCustomObject]@{ backup_set = "4"; file_path = "f4"; encryption_tool = "t4"; encryption_status = "Failed" },
                [PSCustomObject]@{ backup_set = "5"; file_path = "f5"; encryption_tool = "t5"; encryption_status = "Not Applied" }
            )
            $stats = Process-EncryptionStatus -ManifestData $manifestData

            $stats.Total | Should Be 5
            $stats.Applied | Should Be 2
            $stats.NotApplied | Should Be 2
            $stats.Failed | Should Be 1
        }

        It "should correctly process manifest data with all Applied statuses" {
            $manifestData = @(
                [PSCustomObject]@{ backup_set = "1"; file_path = "f1"; encryption_tool = "t1"; encryption_status = "Applied" },
                [PSCustomObject]@{ backup_set = "2"; file_path = "f2"; encryption_tool = "t2"; encryption_status = "Applied" }
            )
            $stats = Process-EncryptionStatus -ManifestData $manifestData
            $stats.Total | Should Be 2
            $stats.Applied | Should Be 2
            $stats.NotApplied | Should Be 0
            $stats.Failed | Should Be 0
        }

        It "should throw an error if a required column is missing" {
            $manifestData = @(
                [PSCustomObject]@{ backup_set = "1"; file_path = "f1"; encryption_tool = "t1"; status = "Applied" } # Missing encryption_status
            )
            { Process-EncryptionStatus -ManifestData $manifestData } | Should Throw -Message "Required column 'encryption_status' is missing from the manifest."
        }

        It "should handle unknown statuses gracefully with a warning" {
            $manifestData = @(
                [PSCustomObject]@{ backup_set = "1"; file_path = "f1"; encryption_tool = "t1"; encryption_status = "Applied" },
                [PSCustomObject]@{ backup_set = "2"; file_path = "f2"; encryption_tool = "t2"; encryption_status = "Pending" } # Unknown status
            )
            $stats = Process-EncryptionStatus -ManifestData $manifestData -Verbose # Enable verbose to capture warning
            $stats.Total | Should Be 2
            $stats.Applied | Should Be 1
            $stats.NotApplied | Should Be 0
            $stats.Failed | Should Be 0
            # How to assert warning? Pester typically captures to stderr via Write-Warning, which is not directly captured by Should Throw.
            # This is hard to test directly without mocking Write-LogWarning, which is out of scope for simple parameter validation.
        }
    }

    Context "Get-Percentage Function" {
        It "should calculate correct percentage" {
            (Get-Percentage -Part 50 -Whole 100) | Should Be 50.0
            (Get-Percentage -Part 25 -Whole 75) | Should Be 33.3
            (Get-Percentage -Part 0 -Whole 100) | Should Be 0.0
        }

        It "should return 0.0 when Whole is 0" {
            (Get-Percentage -Part 10 -Whole 0) | Should Be 0.0
        }
    }

    Context "Generate-Report Function" {
        It "should generate a report for mixed statistics" {
            $stats = @{ Total = 10; Applied = 5; NotApplied = 3; Failed = 2 }
            $report = Invoke-Command { Generate-Report -Statistics $stats } | Out-String
            $report | Should Contain "Total Files: 10"
            $report | Should Contain "Encrypted: 5 (50.0%)"
            $report | Should Contain "Not Encrypted: 3 (30.0%)"
            $report | Should Contain "Failed: 2 (20.0%)"
        }

        It "should generate a report for all applied" {
            $stats = @{ Total = 10; Applied = 10; NotApplied = 0; Failed = 0 }
            $report = Invoke-Command { Generate-Report -Statistics $stats } | Out-String
            $report | Should Contain "Encrypted: 10 (100.0%)"
        }

        It "should handle zero total files" {
            $stats = @{ Total = 0; Applied = 0; NotApplied = 0; Failed = 0 }
            $report = Invoke-Command { Generate-Report -Statistics $stats } | Out-String
            $report | Should Contain "Total Files: 0"
            $report | Should Contain "Encrypted: 0 (0.0%)"
        }
    }

    Context "End-to-End Script Execution" {
        It "should execute the script successfully with valid manifest and produce report" {
            $output = & $scriptPath -ManifestPath $testManifestPath | Out-String
            $output | Should Contain "Backup Encryption Status Report"
            $output | Should Contain "Total Files: 6"
            $output | Should Contain "Encrypted: 3 (50.0%)"
            $output | Should Contain "Not Encrypted: 2 (33.3%)"
            $output | Should Contain "Failed: 1 (16.7%)"
        }

        It "should exit with error for a non-existent manifest file" {
            { & $scriptPath -ManifestPath $nonExistentManifestPath } | Should Throw
        }

        It "should exit with error for an empty manifest file" {
            { & $scriptPath -ManifestPath $emptyManifestPath } | Should Throw
        }

        It "should exit with error for a manifest with missing required columns" {
            { & $scriptPath -ManifestPath $missingColManifestPath } | Should Throw -Message "Required column 'encryption_status' is missing from the manifest."
        }

        It "should handle verbose logging when -Verbose is used" {
            $output = & $scriptPath -ManifestPath $testManifestPath -Verbose | Out-String -Stream
            $output | Should Contain "[INFO] Backup Encryption Status Reporter started."
            $output | Should Contain "[INFO] Attempting to read manifest file:"
            $output | Should Contain "[INFO] Processing encryption status data."
            $output | Should Contain "[INFO] Generating summary report."
            $output | Should Contain "[INFO] Report generation completed successfully."
        }
    }
}