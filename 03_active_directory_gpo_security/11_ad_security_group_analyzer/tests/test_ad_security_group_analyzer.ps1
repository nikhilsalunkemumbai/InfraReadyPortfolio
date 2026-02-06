# tests/test_ad_security_group_analyzer.ps1
# This script serves as a test harness to demonstrate the functionality of
# ad_security_group_analyzer.ps1 using mocked Active Directory cmdlets.
# It simulates an AD environment by overriding core AD functions with local mock versions.

#region Mock Active Directory Cmdlets

function Import-Module {
    param([string]$Name)
    Write-Host "MOCK: Imported module '$Name'"
}

function Get-ADGroup {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Identity,
        [string[]]$Properties
    )
    Write-Host "MOCK: Get-ADGroup -Identity '$Identity' -Properties $($Properties -join ',')"

    switch ($Identity) {
        "Domain Admins" {
            [PSCustomObject] @{
                Name              = "Domain Admins"
                DistinguishedName = "CN=Domain Admins,CN=Users,DC=mock,DC=local"
                GroupCategory     = "Security"
                objectClass       = "group"
            }
        }
        "Enterprise Admins" {
            [PSCustomObject] @{
                Name              = "Enterprise Admins"
                DistinguishedName = "CN=Enterprise Admins,CN=Users,DC=mock,DC=local"
                GroupCategory     = "Security"
                objectClass       = "group"
            }
        }
        "CN=Enterprise Admins,CN=Users,DC=mock,DC=local" {
            [PSCustomObject] @{
                Name              = "Enterprise Admins"
                DistinguishedName = "CN=Enterprise Admins,CN=Users,DC=mock,DC=local"
                GroupCategory     = "Security"
                objectClass       = "group"
            }
        }
        "HR-Security" {
             [PSCustomObject] @{
                Name              = "HR-Security"
                DistinguishedName = "CN=HR-Security,OU=Groups,DC=mock,DC=local"
                GroupCategory     = "Security"
                objectClass       = "group"
            }
        }
        "Distribution Group" { # A non-security group for testing
             [PSCustomObject] @{
                Name              = "Distribution Group"
                DistinguishedName = "CN=Distribution Group,OU=Groups,DC=mock,DC=local"
                GroupCategory     = "Distribution"
                objectClass       = "group"
            }
        }
        default {
            throw "MOCK ERROR: Get-ADGroup: Group '$Identity' not found in mock data."
        }
    }
}

function Get-ADGroupMember {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Identity
    )
    Write-Host "MOCK: Get-ADGroupMember -Identity '$Identity'"

    switch ($Identity) {
        "CN=Domain Admins,CN=Users,DC=mock,DC=local" {
            @(
                [PSCustomObject] @{
                    Name        = "Administrator"
                    objectClass = "user"
                    DistinguishedName = "CN=Administrator,CN=Users,DC=mock,DC=local"
                },
                [PSCustomObject] @{
                    Name        = "Enterprise Admins"
                    objectClass = "group" # Nested Group
                    DistinguishedName = "CN=Enterprise Admins,CN=Users,DC=mock,DC=local"
                }
            )
        }
        "CN=HR-Security,OU=Groups,DC=mock,DC=local" {
            @(
                [PSCustomObject] @{
                    Name        = "Alice Smith"
                    objectClass = "user"
                    DistinguishedName = "CN=Alice Smith,OU=Users,DC=mock,DC=local"
                }
            )
        }
        "CN=Enterprise Admins,CN=Users,DC=mock,DC=local" {
             @(
                [PSCustomObject] @{
                    Name        = "AdminUser"
                    objectClass = "user"
                    DistinguishedName = "CN=AdminUser,CN=Users,DC=mock,DC=local"
                }
            )
        }
        default {
            # Return empty array for groups not in mock
            @()
        }
    }
}

function Get-ADUser {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Filter
    )
    Write-Host "MOCK: Get-ADUser -Filter '$Filter'"

    switch -Wildcard ($Filter) {
        "*UserPrincipalName -eq 'generic_user_upn'*" {
            [PSCustomObject] @{
                SamAccountName    = "generic_user"
                DistinguishedName = "CN=Generic User,OU=Users,DC=mock,DC=local"
            }
        }
        "*UserPrincipalName -eq 'alice.smith@mock.local'*" {
            [PSCustomObject] @{
                SamAccountName    = "asmith"
                DistinguishedName = "CN=Alice Smith,OU=Users,DC=mock,DC=local"
            }
        }
        default {
            throw "MOCK ERROR: Get-ADUser: User with filter '$Filter' not found in mock data."
        }
    }
}

function Get-ADPrincipalGroupMembership {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Identity
    )
    Write-Host "MOCK: Get-ADPrincipalGroupMembership -Identity '$Identity'"

    switch ($Identity) {
        "CN=Generic User,OU=Users,DC=mock,DC=local" {
            @(
                [PSCustomObject] @{
                    Name          = "Domain Users"
                    GroupCategory = "Security"
                },
                [PSCustomObject] @{
                    Name          = "HR-Group"
                    GroupCategory = "Security"
                },
                [PSCustomObject] @{
                    Name          = "All Staff"
                    GroupCategory = "Distribution" # Non-security group
                }
            )
        }
        "CN=Alice Smith,OU=Users,DC=mock,DC=local" {
            @(
                [PSCustomObject] @{
                    Name          = "HR-Security"
                    GroupCategory = "Security"
                },
                [PSCustomObject] @{
                    Name          = "All Employees"
                    GroupCategory = "Distribution"
                }
            )
        }
        default {
            @() # Return empty for unknown users
        }
    }
}

#endregion Mock Active Directory Cmdlets

#region Test Scenarios

$ScriptPath = Join-Path $PSScriptRoot "..\src\ad_security_group_analyzer.ps1"
Write-Host "DEBUG: ScriptPath = '$ScriptPath'"

# Test Case 1: Analyze a security group (Domain Admins)
Write-Host "`n=== Running Test Scenario 1: Analyze 'Domain Admins' group ==="
& "$ScriptPath" -GroupName "Domain Admins" -Verbose

# Test Case 2: Analyze another security group (HR-Security)
Write-Host "`n=== Running Test Scenario 2: Analyze 'HR-Security' group ==="
& "$ScriptPath" -GroupName "HR-Security"

# Test Case 3: Find groups for a user
Write-Host "`n=== Running Test Scenario 3: Find groups for 'generic_user_upn' ==="
& "$ScriptPath" -UserPrincipalName "generic_user_upn" -Verbose

# Test Case 4: Analyze a group that contains only users
Write-Host "`n=== Running Test Scenario 4: Analyze 'Enterprise Admins' group ==="
& "$ScriptPath" -GroupName "Enterprise Admins"

# Test Case 5: Analyze a non-security group (should throw error)
Write-Host "`n=== Running Test Scenario 5: Analyze a non-security group ==="
try {
    & "$ScriptPath" -GroupName "Distribution Group" -ErrorAction Stop
} catch {
    Write-Host "EXPECTED MOCK ERROR: $($_.Exception.Message)"
}

# Test Case 6: Invalid GroupName (should throw error)
Write-Host "`n=== Running Test Scenario 6: Invalid GroupName ==="
try {
    & "$ScriptPath" -GroupName "NonExistentGroup" -ErrorAction Stop
} catch {
    Write-Host "EXPECTED MOCK ERROR: $($_.Exception.Message)"
}

# Test Case 7: Invalid UserPrincipalName (should throw error)
Write-Host "`n=== Running Test Scenario 7: Invalid UserPrincipalName ==="
try {
    & "$ScriptPath" -UserPrincipalName "nonexistent@mock.local" -ErrorAction Stop
} catch {
    Write-Host "EXPECTED MOCK ERROR: $($_.Exception.Message)"
}

# Test Case 8: No parameters provided (should throw error)
Write-Host "`n=== Running Test Scenario 8: No parameters ==="
try {
    & "$ScriptPath" -ErrorAction Stop
} catch {
    Write-Host "EXPECTED MOCK ERROR: $($_.Exception.Message)"
}

# Test Case 9: Analyze a group and output to file
Write-Host "`n=== Running Test Scenario 9: Output to file ==="
$OutputDir = Join-Path $PSScriptRoot "..\sample_output"
if (-not (Test-Path $OutputDir)) { New-Item -Path $OutputDir -ItemType Directory | Out-Null }
$OutputFilePath = Join-Path $OutputDir "mock_domain_admins_report.txt"
& "$ScriptPath" -GroupName "Domain Admins" -OutputFile $OutputFilePath -Verbose

Write-Host "`n--- MOCK TESTING COMPLETE ---"
Write-Host "Review console output for results of each scenario."
Write-Host "Check 'sample_output/mock_domain_admins_report.txt' for file output test."

#endregion Test Scenarios