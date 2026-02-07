# tests/test_ad_object_owner_auditor.ps1

# Mock Active Directory Environment for testing ad_object_owner_auditor.ps1

#region Helper Functions for Mocking
function Assert-OutputContains {
    param(
        [string]$Output,
        [string]$ExpectedContent,
        [string]$Message = "Output did not contain expected content."
    )
    if ($Output -notlike "*$ExpectedContent*") {
        Write-Host "FAIL: $Message" -ForegroundColor Red
        Write-Host "Expected: '$ExpectedContent'" -ForegroundColor Yellow
        Write-Host "Actual Output:" -ForegroundColor Yellow
        Write-Host "$Output"
        exit 1
    }
}

function Assert-ExitCode {
    param(
        [int]$ActualExitCode,
        [int]$ExpectedExitCode,
        [string]$Message = "Incorrect exit code."
    )
    if ($ActualExitCode -ne $ExpectedExitCode) {
        Write-Host "FAIL: $Message" -ForegroundColor Red
        Write-Host "Expected exit code: $ExpectedExitCode" -ForegroundColor Yellow
        Write-Host "Actual exit code: $ActualExitCode" -ForegroundColor Yellow
        exit 1
    }
}

function Assert-FileExists {
    param(
        [string]$FilePath,
        [string]$Message = "File was not created."
    )
    if (-not (Test-Path $FilePath)) {
        Write-Host "FAIL: $Message" -ForegroundColor Red
        Write-Host "Expected file: $FilePath" -ForegroundColor Yellow
        exit 1
    }
}

function Assert-FileDoesNotExist {
    param(
        [string]$FilePath,
        [string]$Message = "File was unexpectedly created."
    )
    if (Test-Path $FilePath) {
        Write-Host "FAIL: $Message" -ForegroundColor Red
        Write-Host "Unexpected file: $FilePath" -ForegroundColor Yellow
        exit 1
    }
}

function Assert-CsvContent {
    param(
        [string]$CsvFilePath,
        [array]$ExpectedRows, # Array of hashtables with PolicyName, CurrentValue, Recommended, Compliance Status
        [string]$Message = "CSV content mismatch."
    )
    Assert-FileExists -FilePath $CsvFilePath -Message "CSV file '$CsvFilePath' not found for content assertion."

    $actualContent = Import-Csv -Path $CsvFilePath
    
    if ($actualContent.Count -ne $ExpectedRows.Count) {
        Write-Host "FAIL: $Message" -ForegroundColor Red
        Write-Host "Expected row count: $($ExpectedRows.Count)" -ForegroundColor Yellow
        Write-Host "Actual row count: $($actualContent.Count)" -ForegroundColor Yellow
        exit 1
    }

    foreach ($expectedRow in $ExpectedRows) {
        $found = $false
        foreach ($actualRow in $actualContent) {
            $match = $true
            foreach ($key in $expectedRow.Keys) {
                # Case-insensitive comparison for property names and values for robustness
                if (-not ($actualRow.PSObject.Properties.Name -contains $key -and $actualRow.$key -eq $expectedRow.$key)) {
                    $match = $false
                    break
                }
            }
            if ($match) {
                $found = $true
                break
            }
        }
        if (-not $found) {
            Write-Host "FAIL: $Message" -ForegroundColor Red
            Write-Host "Expected row not found: $($expectedRow | ConvertTo-Json -Compress)" -ForegroundColor Yellow
            Write-Host "Actual content: $($actualContent | ConvertTo-Json -Compress)" -ForegroundColor Yellow
            exit 1
        }
    }
}

#endregion Helper Functions for Mocking

#region Mock Active Directory Cmdlets

# Mock data store
$mockADData = @{
    "CN=Domain Admins,CN=Users,DC=corp,DC=local" = [PSCustomObject]@{
        Name                   = "Domain Admins"
        ObjectClass            = "group"
        DistinguishedName      = "CN=Domain Admins,CN=Users,DC=corp,DC=local"
        nTSecurityDescriptor   = [PSCustomObject]@{
            Owner = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-32-512") # BUILTIN\Administrators
            OwnerDefaulted = $false # Explicit
        }
    }
    "CN=Administrator,CN=Users,DC=corp,DC=local" = [PSCustomObject]@{
        Name                   = "Administrator"
        ObjectClass            = "user"
        DistinguishedName      = "CN=Administrator,CN=Users,DC=corp,DC=local"
        sAMAccountName         = "Administrator"
        userPrincipalName      = "Administrator@corp.local"
        nTSecurityDescriptor   = [PSCustomObject]@{
            Owner = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-21-1234567890-1234567890-1234567890-500") # Administrator SID
            OwnerDefaulted = $true # Inherited from AD structure for built-in accounts
        }
    }
    "OU=IT,DC=corp,DC=local" = [PSCustomObject]@{
        Name                   = "IT"
        ObjectClass            = "organizationalUnit"
        DistinguishedName      = "OU=IT,DC=corp,DC=local"
        nTSecurityDescriptor   = [PSCustomObject]@{
            Owner = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-21-1234567890-1234567890-1234567890-1000") # ITAdminGroup SID
            OwnerDefaulted = $false # Explicit
        }
    }
    "CN=Server Admins,OU=IT,DC=corp,DC=local" = [PSCustomObject]@{
        Name                   = "Server Admins"
        ObjectClass            = "group"
        DistinguishedName      = "CN=Server Admins,OU=IT,DC=corp,DC=local"
        nTSecurityDescriptor   = [PSCustomObject]@{
            Owner = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-21-1234567890-1234567890-1234567890-1000") # ITAdminGroup SID
            OwnerDefaulted = $true # Inherited from OU=IT
        }
    }
    "CN=SQLServiceAccount,OU=Servers,OU=IT,DC=corp,DC=local" = [PSCustomObject]@{
        Name                   = "SQLServiceAccount"
        ObjectClass            = "user"
        DistinguishedName      = "CN=SQLServiceAccount,OU=Servers,OU=IT,DC=corp,DC=local"
        sAMAccountName         = "SQLServiceAccount"
        userPrincipalName      = "SQLServiceAccount@corp.local"
        nTSecurityDescriptor   = [PSCustomObject]@{
            Owner = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-21-1234567890-1234567890-1234567890-1001") # Explicit Owner
            OwnerDefaulted = $false
        }
    }
    "S-1-5-32-512" = [PSCustomObject]@{ # BUILTIN\Administrators
        Name = "Administrators"
        sAMAccountName = "Administrators"
        objectClass = "group"
    } 
    "S-1-5-21-1234567890-1234567890-1234567890-500" = [PSCustomObject]@{ # Administrator SID
        Name = "Administrator"
        sAMAccountName = "Administrator"
        userPrincipalName = "Administrator@corp.local"
        objectClass = "user"
    } 
    "S-1-5-21-AAA-BBB-CCC-1000" = [PSCustomObject]@{ # Dummy IT Admin Group SID
        Name = "ITAdminGroup"
        sAMAccountName = "ITAdminGroup"
        objectClass = "group"
    } 
    "S-1-5-21-AAA-BBB-CCC-1001" = [PSCustomObject]@{ # Another Dummy Admin Group SID
        Name = "DBAdminGroup"
        sAMAccountName = "DBAdminGroup"
        objectClass = "group"
    } 
}

function Mock-Get-ADObject {
    param(
        [string]$Identity = "",
        [string]$SearchBase = "",
        [System.DirectoryServices.ActiveDirectory.SearchScope]$SearchScope = "Base",
        [string]$LDAPFilter = "(objectClass=*)", # Default to return all if not specified
        [array]$Properties = @() # Required to simulate nTSecurityDescriptor
    )

    Write-Host "DEBUG: Mock-Get-ADObject -Identity '$Identity' -SearchBase '$SearchBase' -SearchScope '$SearchScope' -LDAPFilter '$LDAPFilter'"

    $results = @()
    
    # Simulate Get-ADObject -Identity (used by Resolve-Owner and direct identity lookups)
    if ($Identity) {
        # Try finding by DN, sAMAccountName, UPN
        $objFound = $false
        foreach ($dn in $mockADData.Keys) {
            $obj = $mockADData.$dn
            if (($obj.DistinguishedName -eq $Identity) -or 
                ($obj.sAMAccountName -eq $Identity) -or 
                ($obj.userPrincipalName -eq $Identity) -or
                ($dn -eq $Identity)) { # For direct SID lookups from Resolve-Owner
                $results += $obj
                $objFound = $true
                break
            }
        }
        if (-not $objFound) {
            throw "Object with Identity '$Identity' not found in mock AD data."
        }
        return $results | Select-Object -Property $Properties # Select requested properties
    }
    
    # Simulate Get-ADObject with -SearchBase and -SearchScope
    if ($SearchBase) {
        $searchBaseExists = $mockADData.ContainsKey($SearchBase)

        if (-not $searchBaseExists -and $SearchScope -ne "Subtree") { # Only strict check for Base and OneLevel
             throw "SearchBase '$SearchBase' not found in mock AD data."
        }
        
        foreach ($dn in $mockADData.Keys) {
            $obj = $mockADData.$dn
            
            $include = $false
            if ($SearchScope -eq "Base") {
                if ($dn -eq $SearchBase) { $include = $true }
            } elseif ($SearchScope -eq "Subtree") {
                if ($dn -like "*,$SearchBase") { $include = $true } # Direct child or descendant
                if ($dn -eq $SearchBase) { $include = $true } # Also include the base itself
            }

            # Basic LDAPFilter simulation for objectClass
            if ($include) {
                $objectClassMatch = $true
                if ($LDAPFilter -notmatch "\*") { # Simple check if filter is specific
                    $filterClass = $LDAPFilter -replace "^\(objectClass=","" -replace "\)$",""
                    if ($filterClass -ne "*" -and $obj.ObjectClass -ne $filterClass) {
                        $objectClassMatch = $false
                    }
                }
                if ($objectClassMatch) {
                    $results += $obj
                }
            }
        }
        if ($results.Count -eq 0 -and $SearchScope -ne "Subtree") { # If SearchBase exists but no objects found for Base/OneLevel
             # Simulate AD behavior for no objects found under a valid base
             return $null
        }
        return $results | Select-Object -Property $Properties # Select requested properties
    }
    
    # Fallback if no specific identity or searchbase was used (or error)
    throw "Mock-Get-ADObject: Invalid parameters provided for mock."
}

function Mock-Import-Module {
    param(
        [string]$Name,
        [string]$ErrorAction
    )
    if ($Name -eq "ActiveDirectory") {
        Write-Host "DEBUG: Mock-Import-Module ActiveDirectory (simulated success)"
        # Simulate successful module import
        return
    }
    throw "Mock-Import-Module: Unknown module '$Name'"
}

# Overwrite native cmdlets with mock functions
# This is usually done in a Pester test context, but for simple script testing:
Set-Alias -Name Get-ADObject -Value Mock-Get-ADObject
Set-Alias -Name Import-Module -Value Mock-Import-Module
#endregion Mock Active Directory Cmdlets

#region Test Scenarios

$testPath = Split-Path -Path $MyInvocation.MyCommand.Path -Parent
$scriptToTest = Join-Path -Path $testPath -ChildPath "..\src\ad_object_owner_auditor.ps1"
$tempOutputFile = Join-Path -Path $testPath -ChildPath "temp_audit_report.csv"

Write-Host "INFO: Running tests for AD Object Owner Auditor" -ForegroundColor Cyan

# Clean up before running tests
Remove-Item $tempOutputFile -ErrorAction SilentlyContinue

# Test 1: Auditing a specific group (Domain Admins)
Write-Host "INFO: Test Case 1: Auditing specific group 'Domain Admins'" -ForegroundColor Green
$expectedOutput1 = @(
    @{ ObjectName = "Domain Admins"; ObjectType = "group"; CurrentOwner = "Administrators"; OwnershipType = "Explicit" }
)
$env:AD_MOCK_TEST_MODE = "true"
. $scriptToTest # Dot-source the main script to bring its functions into scope
$test1Params = @{
    ObjectPath = 'CN=Domain Admins,CN=Users,DC=corp,DC=local'
    OutputFile = $tempOutputFile
}
Invoke-AdObjectOwnerAudit @test1Params
$test1Result = $global:ExitCode
Assert-ExitCode -ActualExitCode $LASTEXITCODE -ExpectedExitCode 0 -Message "Test 1 failed: Script exited with non-zero code."
Assert-FileExists -FilePath $tempOutputFile -Message "Test 1 failed: Output file not created."
Assert-CsvContent -CsvFilePath $tempOutputFile -ExpectedRows $expectedOutput1 -Message "Test 1 failed: CSV content mismatch."
Remove-Item $tempOutputFile -ErrorAction SilentlyContinue
Write-Host "INFO: Test Case 1 Passed." -ForegroundColor Green


# Test 2: Auditing a specific user (Administrator)
Write-Host "INFO: Test Case 2: Auditing specific user 'Administrator'" -ForegroundColor Green
$expectedOutput2 = @(
    @{ ObjectName = "Administrator"; ObjectType = "user"; CurrentOwner = "Administrator@corp.local"; OwnershipType = "Inherited" }
)
$test2Cmd = "powershell.exe -NoProfile -Command `"$env:AD_MOCK_TEST_MODE='true'; & `"$scriptToTest`" -ObjectPath `'CN=Administrator,CN=Users,DC=corp,DC=local`' -OutputFile `"$tempOutputFile`"`""
Write-Host "DEBUG: Executing: $test2Cmd"
$test2Result = Invoke-Expression $test2Cmd 2>&1
Assert-ExitCode -ActualExitCode $LASTEXITCODE -ExpectedExitCode 0 -Message "Test 2 failed: Script exited with non-zero code."
Assert-FileExists -FilePath $tempOutputFile -Message "Test 2 failed: Output file not created."
Assert-CsvContent -CsvFilePath $tempOutputFile -ExpectedRows $expectedOutput2 -Message "Test 2 failed: CSV content mismatch."
Remove-Item $tempOutputFile -ErrorAction SilentlyContinue
Write-Host "INFO: Test Case 2 Passed." -ForegroundColor Green


# Test 3: Auditing an OU (IT) - recursive
Write-Host "INFO: Test Case 3: Auditing OU 'IT' recursively" -ForegroundColor Green
$expectedOutput3 = @(
    @{ ObjectName = "IT"; ObjectType = "organizationalUnit"; CurrentOwner = "ITAdminGroup"; OwnershipType = "Explicit" },
    @{ ObjectName = "Server Admins"; ObjectType = "group"; CurrentOwner = "ITAdminGroup"; OwnershipType = "Inherited" },
    @{ ObjectName = "SQLServiceAccount"; ObjectType = "user"; CurrentOwner = "DBAdminGroup"; OwnershipType = "Explicit" }
)
$test3Cmd = "powershell.exe -NoProfile -Command `"$env:AD_MOCK_TEST_MODE='true'; & `"$scriptToTest`" -ObjectPath `'OU=IT,DC=corp,DC=local`' -OutputFile `"$tempOutputFile`"`""
Write-Host "DEBUG: Executing: $test3Cmd"
$test3Result = Invoke-Expression $test3Cmd 2>&1
Assert-ExitCode -ActualExitCode $LASTEXITCODE -ExpectedExitCode 0 -Message "Test 3 failed: Script exited with non-zero code."
Assert-FileExists -FilePath $tempOutputFile -Message "Test 3 failed: Output file not created."
Assert-CsvContent -CsvFilePath $tempOutputFile -ExpectedRows $expectedOutput3 -Message "Test 3 failed: CSV content mismatch."
Remove-Item $tempOutputFile -ErrorAction SilentlyContinue
Write-Host "INFO: Test Case 3 Passed." -ForegroundColor Green


# Test 4: Object Not Found
Write-Host "INFO: Test Case 4: Object Not Found" -ForegroundColor Green
$test4Cmd = "powershell.exe -NoProfile -Command `"$env:AD_MOCK_TEST_MODE='true'; & `"$scriptToTest`" -ObjectPath `'CN=NonExistent,CN=Users,DC=corp,DC=local`' -OutputFile `"$tempOutputFile`"`""
Write-Host "DEBUG: Executing: $test4Cmd"
$test4Result = Invoke-Expression $test4Cmd 2>&1
Assert-ExitCode -ActualExitCode $LASTEXITCODE -ExpectedExitCode 3 -Message "Test 4 failed: Script exited with incorrect code for object not found."
Assert-FileDoesNotExist -FilePath $tempOutputFile -Message "Test 4 failed: Output file unexpectedly created."
Assert-OutputContains -Output $test4Result -ExpectedContent "ERROR] Audit failed: Object with Identity 'CN=NonExistent,CN=Users,DC=corp,DC=local' not found in mock AD data." -Message "Test 4 failed: Error message not found."
Remove-Item $tempOutputFile -ErrorAction SilentlyContinue
Write-Host "INFO: Test Case 4 Passed." -ForegroundColor Green


# Test 5: Wildcard Path (e.g., OU=*,DC=corp,DC=local)
Write-Host "INFO: Test Case 5: Wildcard path OU=*,DC=corp,DC=local" -ForegroundColor Green
$expectedOutput5 = @(
    @{ ObjectName = "IT"; ObjectType = "organizationalUnit"; CurrentOwner = "ITAdminGroup"; OwnershipType = "Explicit" }
)
$test5Cmd = "powershell.exe -NoProfile -Command `"$env:AD_MOCK_TEST_MODE='true'; & `"$scriptToTest`" -ObjectPath `'OU=*,DC=corp,DC=local`' -OutputFile `"$tempOutputFile`"`""
Write-Host "DEBUG: Executing: $test5Cmd"
$test5Result = Invoke-Expression $test5Cmd 2>&1
Assert-ExitCode -ActualExitCode $LASTEXITCODE -ExpectedExitCode 0 -Message "Test 5 failed: Script exited with non-zero code."
Assert-FileExists -FilePath $tempOutputFile -Message "Test 5 failed: Output file not created."
# The wildcard search simulation is very basic, only matching "IT" OU here. Adjust mockADData and expectedOutput as needed.
Assert-CsvContent -CsvFilePath $tempOutputFile -ExpectedRows $expectedOutput5 -Message "Test 5 failed: CSV content mismatch."
Remove-Item $tempOutputFile -ErrorAction SilentlyContinue
Write-Host "INFO: Test Case 5 Passed." -ForegroundColor Green


Write-Host "INFO: All tests passed for AD Object Owner Auditor!" -ForegroundColor Green

#endregion Test Scenarios
