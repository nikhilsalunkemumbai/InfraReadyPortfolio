Describe "VM Network Security Check" {
    # Define the path to the script and test CSV
    $scriptPath = Join-Path (Get-Item -Path $PSScriptRoot).Parent.FullName "src\vm_network_security_check.ps1"
    $testVnicPath = Join-Path $PSScriptRoot "mock_vnics.csv"
    $emptyCsvPath = Join-Path $PSScriptRoot "empty.csv"
    $invalidCsvPath = Join-Path $PSScriptRoot "non_existent.csv"
    $malformedCsvPath = Join-Path $PSScriptRoot "malformed.csv"

    # Create empty and malformed CSVs for testing purposes
    Set-Content -Path $emptyCsvPath -Value "vm_name,vnic_name,port_group,promiscuous_mode"
    Set-Content -Path $malformedCsvPath -Value "vm_name,vnic_name,port_group,promiscuous_mode`nVM-Malformed,ethX,PortGroup"

    # Load the script functions for testing
    . $scriptPath

    # Clean up created files after all tests
    AfterAll {
        Remove-Item $emptyCsvPath -ErrorAction SilentlyContinue
        Remove-Item $malformedCsvPath -ErrorAction SilentlyContinue
    }

    Context "Read-Data Function" {
        It "should read a valid CSV file successfully" {
            $data = Read-Data -Path $testVnicPath
            $data | Should Not BeNullOrEmpty
            ($data | Measure-Object).Count | Should Be 6
        }

        It "should throw an error for a non-existent CSV file" {
            { Read-Data -Path $invalidCsvPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "Failed to read input file. Details: File not found: $invalidCsvPath"
        }

        It "should throw an error for an empty CSV file" {
            { Read-Data -Path $emptyCsvPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "Failed to read input file. Details: CSV file is empty or could not be parsed."
        }
    }

    Context "Process-Data Function" {
        $sampleVnicData = @(
            [PSCustomObject]@{ vm_name = "VM01"; vnic_name = "eth0"; port_group = "Prod-Web"; promiscuous_mode = "false" },
            [PSCustomObject]@{ vm_name = "VM02"; vnic_name = "eth0"; port_group = "Dev-Net"; promiscuous_mode = "true" }, # Promiscuous
            [PSCustomObject]@{ vm_name = "VM03"; vnic_name = "eth0"; port_group = "DMZ-Internal"; promiscuous_mode = "false" }, # Insecure
            [PSCustomObject]@{ vm_name = "VM04"; vnic_name = "eth0"; port_group = "Prod-DB"; promiscuous_mode = "true" }, # Both
            [PSCustomObject]@{ vm_name = "VM05"; vnic_name = "eth0"; port_group = "Prod-DMZ"; promiscuous_mode = "false" }, # Compliant
            [PSCustomObject]@{ vm_name = "VM06"; vnic_name = "eth0"; port_group = "Dev-Net"; promiscuous_mode = "False" } # Case insensitive promiscuous
        )
        $insecureGroups = @("DMZ-Internal", "Dev-Net")

        It "should identify vNICs with promiscuous mode enabled" {
            $findings = Process-Data -VnicData $sampleVnicData -InsecurePortGroups $insecureGroups
            $promiscuousFindings = $findings | Where-Object { $_.Finding -eq "PROMISCUOUS_MODE_ENABLED" }
            ($promiscuousFindings | Where-Object { $_.VM_Name -eq "VM02" }).Count | Should Be 1
            ($promiscuousFindings | Where-Object { $_.VM_Name -eq "VM04" }).Count | Should Be 1
        }

        It "should identify vNICs in insecure port groups" {
            $findings = Process-Data -VnicData $sampleVnicData -InsecurePortGroups $insecureGroups
            $insecureGroupFindings = $findings | Where-Object { $_.Finding -eq "INSECURE_PORT_GROUP" }
            ($insecureGroupFindings | Where-Object { $_.VM_Name -eq "VM03" }).Count | Should Be 1
            ($insecureGroupFindings | Where-Object { $_.VM_Name -eq "VM04" }).Count | Should Be 1
            ($insecureGroupFindings | Where-Object { $_.VM_Name -eq "VM06" }).Count | Should Be 1
        }

        It "should correctly identify vNICs with both issues" {
            $findings = Process-Data -VnicData $sampleVnicData -InsecurePortGroups $insecureGroups
            $vm04Findings = $findings | Where-Object { $_.VM_Name -eq "VM04" }
            $vm04Findings.Count | Should Be 2
            $vm04Findings | Should ContainMatch "INSECURE_PORT_GROUP"
            $vm04Findings | Should ContainMatch "PROMISCUOUS_MODE_ENABLED"
        }

        It "should not flag compliant vNICs" {
            $findings = Process-Data -VnicData $sampleVnicData -InsecurePortGroups $insecureGroups
            ($findings | Where-Object { $_.VM_Name -eq "VM01" }).Count | Should Be 0
            ($findings | Where-Object { $_.VM_Name -eq "VM05" }).Count | Should Be 0
        }

        It "should return an empty array if no issues are found" {
            $compliantVnics = @(
                [PSCustomObject]@{ vm_name = "VM07"; vnic_name = "eth0"; port_group = "Secure-Prod"; promiscuous_mode = "false" }
            )
            $findings = Process-Data -VnicData $compliantVnics -InsecurePortGroups @("Other-Insecure")
            $findings | Should BeEmpty
        }

        It "should handle empty InsecurePortGroups list" {
            $findings = Process-Data -VnicData $sampleVnicData -InsecurePortGroups @()
            $findings | Where-Object { $_.Finding -eq "INSECURE_PORT_GROUP" } | Should BeEmpty
            # Still find promiscuous mode
            $promiscuousFindings = $findings | Where-Object { $_.Finding -eq "PROMISCUOUS_MODE_ENABLED" }
            ($promiscuousFindings | Where-Object { $_.VM_Name -eq "VM02" }).Count | Should Be 1
        }

        It "should log warning for rows with missing required fields and continue" {
            $vnicDataMissingFields = @(
                [PSCustomObject]@{ vm_name = "VM01"; vnic_name = "eth0"; port_group = "Prod-Web"; promiscuous_mode = "false" },
                [PSCustomObject]@{ vm_name = "VM_MissingPG"; vnic_name = "eth0"; promiscuous_mode = "false" } # Missing port_group
            )
            # Suppress Write-Warning output for this test, as it's expected
            $warnings = @(
                { Process-Data -VnicData $vnicDataMissingFields -InsecurePortGroups @() } | Invoke-Command -ErrorAction SilentlyContinue -WarningVariable +warningVar
            )
            $warningVar | Should Not BeEmpty
            $warningVar[0].ToString() | Should Contain "Skipping row with missing required fields."
        }
    }

    Context "Generate-Report Function" {
        $mockFindings = @(
            [PSCustomObject]@{ VM_Name = "VMTest1"; vNIC_Name = "eth0"; Finding = "INSECURE_PORT_GROUP"; Details = "DMZ-Group" },
            [PSCustomObject]@{ VM_Name = "VMTest2"; vNIC_Name = "eth1"; Finding = "PROMISCUOUS_MODE_ENABLED"; Details = "promiscuous_mode=True" }
        )

        It "should print a report for findings to output" {
            $report = Invoke-Command { Generate-Report -Findings $mockFindings } | Out-String
            $report | Should Contain "VMTest1"
            $report | Should Contain "INSECURE_PORT_GROUP"
            $report | Should Contain "VMTest2"
            $report | Should Contain "PROMISCUOUS_MODE_ENABLED"
        }

        It "should print a message when no network security misconfigurations are found" {
            $report = Invoke-Command { Generate-Report -Findings @() } | Out-String
            $report | Should Contain "No network security misconfigurations found."
        }
    }

    Context "End-to-End Script Execution" {
        It "should execute the script successfully with valid data and produce findings" {
            # This test uses the actual script and CSV created previously
            $output = & $scriptPath -VnicFile $testVnicPath -InsecureGroups "DMZ-Prod,Legacy-Net" | Out-String
            $output | Should Contain "VM Network Security Check Report"
            $output | Should Contain "VM: VM-WEB01 | vNIC: eth0 | Finding: INSECURE_PORT_GROUP | Details: DMZ-Prod"
            $output | Should Contain "VM: VM-DB01 | vNIC: eth0 | Finding: PROMISCUOUS_MODE_ENABLED | Details: promiscuous_mode=True"
            $output | Should Contain "VM: VM-MGMT01 | vNIC: eth0 | Finding: INSECURE_PORT_GROUP | Details: DMZ-Prod"
            $output | Should Contain "VM: VM-SVC01 | vNIC: eth0 | Finding: PROMISCUOUS_MODE_ENABLED | Details: promiscuous_mode=True"
            $output | Should Contain "VM: VM-SVC02 | vNIC: eth0 | Finding: INSECURE_PORT_GROUP | Details: Legacy-Net"
        }

        It "should exit with error for a non-existent VnicFile" {
            { & $scriptPath -VnicFile $invalidCsvPath } | Should Throw
        }

        It "should exit with error for an empty VnicFile" {
            { & $scriptPath -VnicFile $emptyCsvPath } | Should Throw
        }

        It "should handle verbose logging when -Verbose is used" {
            $output = & $scriptPath -VnicFile $testVnicPath -InsecureGroups "DMZ-Prod" -Verbose | Out-String -Stream
            $output | Should Contain "[INFO] Starting VM Network Security Check tool."
            $output | Should Contain "[INFO] Parsing insecure port groups list."
            $output | Should Contain "[INFO] Insecure port groups configured: DMZ-Prod"
            $output | Should Contain "[INFO] Processing vNIC data for security misconfigurations."
            $output | Should Contain "[INFO] Processing complete. Total findings:"
            $output | Should Contain "[INFO] Generating security report."
            $output | Should Contain "[INFO] VM Network Security Check completed."
        }
    }
}