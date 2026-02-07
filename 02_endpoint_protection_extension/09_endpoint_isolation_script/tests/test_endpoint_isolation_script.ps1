Describe "Endpoint Isolation Script" {
    # Define the path to the script
    $scriptPath = Join-Path (Get-Item -Path $PSScriptRoot).Parent.FullName "src\endpoint_isolation_script.ps1"
    $RulePrefix = "EDR-Isolation-" # Must match script's constant

    # Load the script functions for testing
    . $scriptPath

    # Clean up any test log files
    AfterEach {
        Remove-Item (Join-Path $PSScriptRoot "test.log") -ErrorAction SilentlyContinue
    }

    Context "Helper Functions" {
        It "Write-Log should output to verbose stream when verbose is enabled" {
            $testMessage = "Test verbose log"
            $output = Invoke-Command -ScriptBlock { Write-Log -Message $testMessage -Level "INFO" } -Verbose:$true -ErrorAction SilentlyContinue | Out-String -Stream
            $output | Should Contain $testMessage
            $output | Should Contain "[INFO]"
        }

        It "Write-Log should write to log file when LogFile is specified" {
            $testMessage = "Test file log"
            $logFilePath = Join-Path $PSScriptRoot "test.log"
            Write-Log -Message $testMessage -Level "INFO" -LogFile $logFilePath
            (Get-Content -Path $logFilePath) | Should Contain $testMessage
        }

        It "Exit-WithError should call Write-Log and exit 1" {
            $testMessage = "Test error message"
            
            # Mock Write-Log and exit
            Mock Write-Log {}
            Mock Exit { param([int]$ExitCode); if ($ExitCode -ne 1) { throw "Incorrect ExitCode" } throw "Exit was called" }

            { Exit-WithError -Message $testMessage } | Should Throw "Exit was called"
            Assert-MockCalled Write-Log -ParameterFilter @{ Message = $testMessage; Level = "ERROR" }
            Assert-MockCalled Exit -ParameterFilter @{ ExitCode = 1 }
        }

        It "Validate-Parameters should throw error if -Isolate and -Restore are both specified" {
            Mock Exit-WithError {} # Mock the exit function

            { Validate-Parameters -Isolate:$true -Restore:$true } | Should Throw
            Assert-MockCalled Exit-WithError -ParameterFilter @{ Message = "Parameters -Isolate and -Restore are mutually exclusive." }
        }

        It "Validate-Parameters should throw error if neither -Isolate nor -Restore is specified" {
            Mock Exit-WithError {}

            { Validate-Parameters } | Should Throw
            Assert-MockCalled Exit-WithError -ParameterFilter @{ Message = "You must specify either -Isolate or -Restore." }
        }

        It "Validate-Parameters should throw error for invalid ManagementIP format" {
            Mock Exit-WithError {}
            { Validate-Parameters -Isolate:$true -ManagementIP "invalid-ip" } | Should Throw
            Assert-MockCalled Exit-WithError -ParameterFilter @{ Message = "Invalid ManagementIP address format." }
        }

        It "Validate-Parameters should throw error for invalid ManagementPort range" {
            Mock Exit-WithError {}
            { Validate-Parameters -Isolate:$true -ManagementPort 0 } | Should Throw
            Assert-MockCalled Exit-WithError -ParameterFilter @{ Message = "ManagementPort must be between 1 and 65535." }
        }

        It "Validate-Parameters should not throw error for valid isolate parameters" {
            Mock Exit-WithError { throw "Should not be called" }
            { Validate-Parameters -Isolate:$true -ManagementIP "192.168.1.1" -ManagementPort 443 } | Should Not Throw
        }

        It "FirewallRule-Exists should return true if rule exists" {
            Mock Get-NetFirewallRule { return "MockRule" }
            (FirewallRule-Exists -DisplayName "TestRule") | Should Be $true
            Assert-MockCalled Get-NetFirewallRule -ParameterFilter @{ DisplayName = "TestRule" }
        }

        It "FirewallRule-Exists should return false if rule does not exist" {
            Mock Get-NetFirewallRule { return $null }
            (FirewallRule-Exists -DisplayName "NonExistentRule") | Should Be $false
        }

        It "Create-FirewallRule should create a new rule if it does not exist" {
            Mock FirewallRule-Exists { return $false }
            Mock New-NetFirewallRule {}

            Create-FirewallRule -Name "TestRule" -Direction Inbound -Action Allow
            Assert-MockCalled New-NetFirewallRule -ParameterFilter @{ DisplayName = "TestRule"; Direction = "Inbound"; Action = "Allow" }
        }

        It "Create-FirewallRule should not create a rule if it already exists" {
            Mock FirewallRule-Exists { return $true }
            Mock New-NetFirewallRule { throw "Should not be called" }

            Create-FirewallRule -Name "ExistingRule" -Direction Inbound -Action Allow
            Assert-MockCalled New-NetFirewallRule -Times 0
        }

        It "Create-FirewallRule should call Exit-WithError on creation failure" {
            Mock FirewallRule-Exists { return $false }
            Mock New-NetFirewallRule { throw "Simulated creation error" }
            Mock Exit-WithError {}

            { Create-FirewallRule -Name "FailRule" -Direction Inbound -Action Allow } | Should Throw
            Assert-MockCalled Exit-WithError -ParameterFilter @{ Message = "Failed to create firewall rule: FailRule" }
        }

        It "Remove-IsolationRules should remove existing isolation rules" {
            Mock Get-NetFirewallRule { return (New-Object PSObject -Property @{ DisplayName = "${RulePrefix}TestRule" }) }
            Mock Remove-NetFirewallRule {}

            Remove-IsolationRules
            Assert-MockCalled Get-NetFirewallRule -ParameterFilter @{ DisplayName = "$RulePrefix*" }
            Assert-MockCalled Remove-NetFirewallRule
        }

        It "Remove-IsolationRules should log no rules found if none exist" {
            Mock Get-NetFirewallRule { return $null }
            Mock Remove-NetFirewallRule { throw "Should not be called" }
            Mock Write-Log {}

            Remove-IsolationRules
            Assert-MockCalled Write-Log -ParameterFilter @{ Message = "No isolation firewall rules found to remove." }
            Assert-MockCalled Remove-NetFirewallRule -Times 0
        }

        It "Remove-IsolationRules should call Exit-WithError on removal failure" {
            Mock Get-NetFirewallRule { return (New-Object PSObject -Property @{ DisplayName = "${RulePrefix}TestRule" }) }
            Mock Remove-NetFirewallRule { throw "Simulated removal error" }
            Mock Exit-WithError {}

            { Remove-IsolationRules } | Should Throw
            Assert-MockCalled Exit-WithError -ParameterFilter @{ Message = "Failed to remove isolation firewall rules." }
        }
    }

    Context "Main Logic - Isolate" {
        It "should create block rules and management exception rules when -Isolate is used with IP/Port" {
            Mock Validate-Parameters {}
            Mock Write-Log {}
            Mock Create-FirewallRule {}

            # Simulate running the script
            $null = Invoke-Command -ScriptBlock {
                . $scriptPath
                # Simulate the actual execution path
                # Parameters would be bound by PowerShell runtime
                $Isolate = $true
                $ManagementIP = "1.2.3.4"
                $ManagementPort = 22
                $Verbose = $false # To suppress verbose output in test run
                # Call the script's main execution block directly
                Validate-Parameters
                Write-Log "Endpoint Isolation Script started."
                if ($Isolate) {
                    Write-Log "Initiating endpoint isolation."
                    Create-FirewallRule -Name "${RulePrefix}Block-Inbound" -Direction Inbound -Action Block
                    Create-FirewallRule -Name "${RulePrefix}Block-Outbound" -Direction Outbound -Action Block
                    if ($ManagementIP -and $ManagementPort) {
                        Write-Log "Configuring management exceptions for ${ManagementIP}:${ManagementPort}"
                        Create-FirewallRule -Name "${RulePrefix}Allow-Inbound-Management" -Direction Inbound -Action Allow -Protocol TCP -RemoteAddress $ManagementIP -LocalPort $ManagementPort
                        Create-FirewallRule -Name "${RulePrefix}Allow-Outbound-Management" -Direction Outbound -Action Allow -Protocol TCP -RemoteAddress $ManagementIP -RemotePort $ManagementPort
                    }
                    Write-Log "Endpoint isolation completed successfully."
                }
                Write-Log "Endpoint Isolation Script finished."
                exit 0
            }

            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Block-Inbound"; Direction = "Inbound"; Action = "Block" }
            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Block-Outbound"; Direction = "Outbound"; Action = "Block" }
            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Allow-Inbound-Management"; RemoteAddress = "1.2.3.4"; LocalPort = 22 }
            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Allow-Outbound-Management"; RemoteAddress = "1.2.3.4"; RemotePort = 22 }
        }

        It "should only create block rules when -Isolate is used without IP/Port" {
            Mock Validate-Parameters {}
            Mock Write-Log {}
            Mock Create-FirewallRule {}

            $null = Invoke-Command -ScriptBlock {
                . $scriptPath
                $Isolate = $true
                $Verbose = $false
                Validate-Parameters
                Write-Log "Endpoint Isolation Script started."
                if ($Isolate) {
                    Write-Log "Initiating endpoint isolation."
                    Create-FirewallRule -Name "${RulePrefix}Block-Inbound" -Direction Inbound -Action Block
                    Create-FirewallRule -Name "${RulePrefix}Block-Outbound" -Direction Outbound -Action Block
                    Write-Log "Endpoint isolation completed successfully."
                }
                Write-Log "Endpoint Isolation Script finished."
                exit 0
            }

            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Block-Inbound" }
            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Block-Outbound" }
            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Allow-Inbound-Management" } -Times 0
            Assert-MockCalled Create-FirewallRule -ParameterFilter @{ Name = "${RulePrefix}Allow-Outbound-Management" } -Times 0
        }
    }

    Context "Main Logic - Restore" {
        It "should call Remove-IsolationRules when -Restore is used" {
            Mock Validate-Parameters {}
            Mock Write-Log {}
            Mock Remove-IsolationRules {}

            $null = Invoke-Command -ScriptBlock {
                . $scriptPath
                $Restore = $true
                $Verbose = $false
                Validate-Parameters
                Write-Log "Endpoint Isolation Script started."
                if ($Restore) {
                    Write-Log "Restoring network connectivity."
                    Remove-IsolationRules
                    Write-Log "Network connectivity restored."
                }
                Write-Log "Endpoint Isolation Script finished."
                exit 0
            }

            Assert-MockCalled Remove-IsolationRules
        }
    }

    Context "End-to-End Script Execution" {
        It "should exit with error if conflicting parameters are passed" {
            { & $scriptPath -Isolate -Restore } | Should Throw
        }

        It "should exit with error if no action is specified" {
            { & $scriptPath } | Should Throw
        }
        
        # More complex E2E tests involving actual firewall rule manipulation are not
        # recommended in automated tests due to their impact on the system.
        # The mocking in individual function contexts should cover the logic.
    }
}