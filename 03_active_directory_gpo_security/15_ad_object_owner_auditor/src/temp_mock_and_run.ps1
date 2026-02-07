# Set mock mode
$env:AD_MOCK_TEST_MODE = "true"

# Define simulated SID to Name mapping
$SimulatedSids = @{
    "S-1-5-21-12345-67890-12345-500" = "Administrator"
    "S-1-5-21-98765-43210-98765-500" = "SecAdmin"
    "S-1-5-32-544" = "Builtin\Administrators"
}

# Mock Resolve-Owner (called by the script)
# The actual script defines this internally, so we don't need to re-define globally.
# However, if the script were designed to use a global Resolve-Owner, this would be the place.
# For now, we will assume the script's internal Resolve-Owner will use our mocked Get-ADObject.

# Mock Get-ADObject
function global:Get-ADObject {
    param(
        [Parameter(Mandatory = $false)]
        [string]$Identity,

        [Parameter(Mandatory = $false)]
        [string]$SearchBase,

        [Parameter(Mandatory = $false)]
        [string]$SearchScope,

        [Parameter(Mandatory = $false)]
        [string]$LDAPFilter,

        [Parameter(Mandatory = $false)]
        [string[]]$Properties
    )

    $mockObjects = @(
        # CN=User1,CN=Users,DC=contoso,DC=com
        [PSCustomObject]@{
            Name = "User1"
            ObjectClass = "user"
            DistinguishedName = "CN=User1,CN=Users,DC=contoso,DC=com"
            nTSecurityDescriptor = [PSCustomObject]@{ Owner = [System.Security.Principal.SecurityIdentifier]"S-1-5-21-12345-67890-12345-500"; OwnerDefaulted = $false }
            sAMAccountName = "user1"
            userPrincipalName = "user1@contoso.com"
        },
        # OU=Department,DC=contoso,DC=com
        [PSCustomObject]@{
            Name = "Department"
            ObjectClass = "organizationalUnit"
            DistinguishedName = "OU=Department,DC=contoso,DC=com"
            nTSecurityDescriptor = [PSCustomObject]@{ Owner = [System.Security.Principal.SecurityIdentifier]"S-1-5-21-98765-43210-98765-500"; OwnerDefaulted = $false }
            sAMAccountName = "DepartmentOU" # Example
        },
        # CN=Computers,DC=contoso,DC=com
        [PSCustomObject]@{
            Name = "Computers"
            ObjectClass = "container"
            DistinguishedName = "CN=Computers,DC=contoso,DC=com"
            nTSecurityDescriptor = [PSCustomObject]@{ Owner = [System.Security.Principal.SecurityIdentifier]"S-1-5-32-544"; OwnerDefaulted = $true } # Builtin Admins, usually defaulted
            sAMAccountName = "ComputersContainer" # Example
        },
        # Another user within OU=Department
        [PSCustomObject]@{
            Name = "User2"
            ObjectClass = "user"
            DistinguishedName = "CN=User2,OU=Department,DC=contoso,DC=com"
            nTSecurityDescriptor = [PSCustomObject]@{ Owner = [System.Security.Principal.SecurityIdentifier]"S-1-5-21-12345-67890-12345-500"; OwnerDefaulted = $true } # Owned by Administrator, defaulted
            sAMAccountName = "user2"
            userPrincipalName = "user2@contoso.com"
        }
    )

    if ($Identity) {
        $found = $mockObjects | Where-Object { $_.DistinguishedName -eq $Identity -or $_.Name -eq $Identity -or $_.sAMAccountName -eq $Identity -or $_.userPrincipalName -eq $Identity }
        if ($found) { return $found } else { throw "Object '$Identity' not found in mock AD" }
    } elseif ($SearchBase) {
        # Simulate subtree search - return objects whose DN ends with the SearchBase
        return $mockObjects | Where-Object { $_.DistinguishedName -like "*,$SearchBase" }
    } else {
        # If no Identity or SearchBase, this mock returns all.
        # This branch might not be hit by the script's current logic, but useful for robustness.
        return $mockObjects
    }
}

# --- Call the actual script for various scenarios ---

$scriptPath = "F:\RPG_ROLEPLAYING\RAD\phase0\03_active_directory_gpo_security\15_ad_object_owner_auditor\src\ad_object_owner_auditor.ps1"
$outputPathBase = "F:\RPG_ROLEPLAYING\RAD\phase0\03_active_directory_gpo_security\15_ad_object_owner_auditor\sample_output"

# Ensure sample_output directory is clean
Remove-Item -Path "$outputPathBase\*.csv" -ErrorAction SilentlyContinue

# Scenario 1: Audit a single user object
& $scriptPath -ObjectPath "CN=User1,CN=Users,DC=contoso,DC=com" -OutputFile "$outputPathBase\user_owner_report.csv"
Start-Sleep -Milliseconds 100 # Give time for file write

# Scenario 2: Audit an Organizational Unit (subtree search)
& $scriptPath -ObjectPath "OU=Department,DC=contoso,DC=com" -OutputFile "$outputPathBase\ou_owner_report.csv"
Start-Sleep -Milliseconds 100

# Scenario 3: Audit a container (subtree search)
& $scriptPath -ObjectPath "CN=Computers,DC=contoso,DC=com" -OutputFile "$outputPathBase\computers_owner_report.csv"
Start-Sleep -Milliseconds 100

# Scenario 4: Audit a non-existent object
# This will likely cause the script to exit with an error, which is expected for this scenario.
# It also helps verify error handling.
& $scriptPath -ObjectPath "CN=NonExistent,DC=contoso,DC=com" -OutputFile "$outputPathBase\nonexistent_owner_report.csv"

# Reset mock mode
$env:AD_MOCK_TEST_MODE = $null