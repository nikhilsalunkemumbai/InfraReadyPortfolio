Describe "SOC Handover Report Generator" {
    # Define the path to the script and test files/directories
    $scriptPath = Join-Path (Get-Item -Path $PSScriptRoot).Parent.FullName "src\soc_handover_report_generator.ps1"
    $mockTemplatePath = Join-Path $PSScriptRoot "mock_template.md"
    $mockDataDirPath = Join-Path $PSScriptRoot "mock_data"
    $emptyTemplatePath = Join-Path $PSScriptRoot "empty_template.md"
    $nonExistentTemplatePath = Join-Path $PSScriptRoot "non_existent_template.md"
    $nonExistentDataDirPath = Join-Path $PSScriptRoot "non_existent_data"
    $emptyDataDirPath = Join-Path $PSScriptRoot "empty_data"

    # Create empty template and data directory for testing
    Set-Content -Path $emptyTemplatePath -Value ""
    New-Item -ItemType Directory -Path $emptyDataDirPath -ErrorAction SilentlyContinue | Out-Null

    # Load the script functions for testing
    . $scriptPath

    # Clean up created files/directories after all tests
    AfterAll {
        Remove-Item $emptyTemplatePath -ErrorAction SilentlyContinue
        Remove-Item $emptyDataDirPath -Recurse -Force -ErrorAction SilentlyContinue
    }

    Context "Read-Template Function" {
        It "should read a valid template file successfully" {
            $content = Read-Template -Path $mockTemplatePath
            $content | Should Not BeNullOrEmpty
            $content | Should Contain "# SOC Handover Report"
        }

        It "should throw an error for a non-existent template file" {
            { Read-Template -Path $nonExistentTemplatePath } | Should Throw -ErrorType ([System.IO.FileNotFoundException]) -Message "Failed to read template file. Template file not found."
        }

        It "should read an empty template file successfully" {
            $content = Read-Template -Path $emptyTemplatePath
            $content | Should Be ""
        }
    }

    Context "Read-DataFiles Function" {
        It "should read data files from a valid directory" {
            $dataMap = Read-DataFiles -DirectoryPath $mockDataDirPath
            $dataMap.Count | Should Be 4
            $dataMap.ReportDate | Should Be "2026-02-05"
            $dataMap.ActiveIncidents | Should Contain "Malware outbreak"
        }

        It "should throw an error for a non-existent data directory" {
            { Read-DataFiles -DirectoryPath $nonExistentDataDirPath } | Should Throw -ErrorType ([System.IO.DirectoryNotFoundException]) -Message "Failed to process data directory. Data directory not found: $nonExistentDataDirPath"
        }

        It "should return an empty hashtable for an empty data directory" {
            $dataMap = Read-DataFiles -DirectoryPath $emptyDataDirPath
            $dataMap.Count | Should Be 0
        }

        It "should ignore non-.txt files" {
            # Create a non-.txt file in mock_data
            Set-Content -Path (Join-Path $mockDataDirPath "ignore.log") -Value "log content"
            $dataMap = Read-DataFiles -DirectoryPath $mockDataDirPath
            $dataMap.Count | Should Be 4 # Still 4, the .log file should be ignored
            Remove-Item (Join-Path $mockDataDirPath "ignore.log") -ErrorAction SilentlyContinue
        }

        It "should log warning for unreadable files and continue" {
            # Mock Get-ChildItem to return a file, but mock Get-Content to throw error
            Mock Get-ChildItem {
                param($Path, $Filter, $File, $ErrorAction)
                return [PSCustomObject]@{ FullName = "C:\unreadable.txt"; Name = "unreadable.txt" }
            } -ModuleName Microsoft.PowerShell.Management

            Mock Get-Content {
                param($Path, $Raw, $ErrorAction)
                throw "Simulated permission error"
            } -ModuleName Microsoft.PowerShell.Management

            $warnings = @(
                { Read-DataFiles -DirectoryPath $mockDataDirPath } | Invoke-Command -ErrorAction SilentlyContinue -WarningVariable +warningVar
            )
            $warningVar | Should Not BeEmpty
            $warningVar[0].ToString() | Should Contain "Unable to read file 'unreadable.txt'. Simulated permission error"
        }
    }

    Context "Generate-Report Function" {
        $mockTemplate = "Hello {{Name}}, today is {{Date}}. Your task is {{Task}}."
        $fullDataMap = @{ Name = "Alice"; Date = "2026-02-05"; Task = "Review reports" }
        $partialDataMap = @{ Name = "Bob"; Date = "2026-02-05" }
        $emptyDataMap = @{}

        It "should replace all placeholders with data" {
            $report = Generate-Report -TemplateContent $mockTemplate -DataMap $fullDataMap
            $report | Should Be "Hello Alice, today is 2026-02-05. Your task is Review reports."
        }

        It "should leave missing placeholders in template and log warning" {
            $output = Invoke-Command { Generate-Report -TemplateContent $mockTemplate -DataMap $partialDataMap } | Out-String -Stream -WarningVariable +warningVar
            $output | Should Be "Hello Bob, today is 2026-02-05. Your task is {{Task}}." # Output should still contain the placeholder
            $warningVar | Should Not BeEmpty
            $warningVar[0].ToString() | Should Contain "Placeholder '{{Task}}' not found in template"
        }

        It "should return original template if data map is empty" {
            $report = Generate-Report -TemplateContent $mockTemplate -DataMap $emptyDataMap
            $report | Should Be $mockTemplate
        }

        It "should return original template if no placeholders" {
            $templateNoPlaceholders = "Simple report with no dynamic data."
            $report = Generate-Report -TemplateContent $templateNoPlaceholders -DataMap $fullDataMap
            $report | Should Be $templateNoPlaceholders
        }
    }

    Context "End-to-End Script Execution" {
        It "should generate a complete report from mock files" {
            $output = & $scriptPath -TemplatePath $mockTemplatePath -DataDirectory $mockDataDirPath | Out-String
            $output | Should Contain "# SOC Handover Report - 2026-02-05"
            $output | Should Contain "- INC001: Malware outbreak"
            $output | Should Contain "- Alert ID 12345: Brute-force attack"
            $output | Should Contain "- Review INC001 for root cause"
            $output | Should Contain "## Unresolved Issues" # This placeholder was not replaced, as expected
        }

        It "should exit with error if TemplatePath is missing" {
            { & $scriptPath -DataDirectory $mockDataDirPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "Parameter 'TemplatePath' cannot be empty or null."
        }

        It "should exit with error if DataDirectory is missing" {
            { & $scriptPath -TemplatePath $mockTemplatePath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "Parameter 'DataDirectory' cannot be empty or null."
        }

        It "should handle verbose logging when -Verbose is used" {
            $output = & $scriptPath -TemplatePath $mockTemplatePath -DataDirectory $mockDataDirPath -Verbose | Out-String -Stream
            $output | Should Contain "[INFO] SOC Handover Report Generator started"
            $output | Should Contain "[INFO] Reading template file:"
            $output | Should Contain "[INFO] Validating data directory:"
            $output | Should Contain "[INFO] Replacing placeholder: {{ReportDate}}"
            $output | Should Contain "[INFO] Report generation completed successfully"
        }
    }
}