param(
    [Parameter(Mandatory = $true)]
    [Alias("p")]
    [string]$ObjectPath,

    [Parameter(Mandatory = $false)]
    [Alias("o")]
    [string]$OutputFile = "ad_owner_audit_report.csv"
)

$global:ExitCode = 0

function Write-Log {
    param(
        [string]$Level,
        [string]$Message
    )
    Write-Host "[$Level] $Message"
}

if ($env:AD_MOCK_TEST_MODE -eq "true") {
    Write-Log "INFO" "AD_MOCK_TEST_MODE is true. Skipping real ActiveDirectory module import."
    # Mocks for Get-ADObject and others are expected to be set up by the test runner (e.g., via Set-Alias -Scope Global).
} else {
    try {
        Import-Module ActiveDirectory -ErrorAction Stop
        Write-Log "INFO" "ActiveDirectory module loaded successfully."
    } catch {
        Write-Log "ERROR" "Failed to load ActiveDirectory module: $_"
        exit 2
    }
}

$global:results = @()

function Resolve-Owner {
    param(
        [System.Security.Principal.SecurityIdentifier]$Sid
    )
    try {
        $obj = Get-ADObject -Identity $Sid.Value -Properties sAMAccountName,userPrincipalName -ErrorAction Stop
        if ($obj.userPrincipalName) {
            return $obj.userPrincipalName
        }
        elseif ($obj.sAMAccountName) {
            return $obj.sAMAccountName
        }
        else {
            return $Sid.Value
        }
    } catch {
        return $Sid.Value
    }
}

function Process-ADObject {
    param(
        $AdObject
    )

    try {
        $sd = $AdObject.nTSecurityDescriptor
        if (-not $sd) {
            throw "Missing security descriptor"
        }

        $ownerSid = $sd.Owner
        $ownerName = Resolve-Owner -Sid $ownerSid
        $ownershipType = if ($sd.OwnerDefaulted) { "Inherited" } else { "Explicit" }

        $global:results += [PSCustomObject] @{
            ObjectName     = $AdObject.Name
            ObjectType     = $AdObject.ObjectClass
            CurrentOwner   = $ownerName
            OwnershipType  = $ownershipType
        }
    } catch {
        Write-Log "ERROR" "Failed to process object $($AdObject.DistinguishedName): $_"
        $global:ExitCode = 5
    }
}

try {
    if ($ObjectPath -like "*`**") {
        Write-Log "INFO" "Wildcard path detected. Performing subtree search."

        $base = ($ObjectPath -split ",",2)[1]
        $nameFilter = ($ObjectPath -split ",",2)[0] -replace "\*",".*"

        $objects = Get-ADObject `
            -SearchBase $base `
            -SearchScope Subtree `
            -LDAPFilter "(distinguishedName=*)" `
            -Properties nTSecurityDescriptor `
            -ErrorAction Stop | Where-Object {
                $_.DistinguishedName -match $nameFilter
            }
    }
    else {
        try {
            $single = Get-ADObject -Identity $ObjectPath -Properties nTSecurityDescriptor -ErrorAction Stop
            if ($single.ObjectClass -in @("organizationalUnit","container")) {
                Write-Log "INFO" "Container detected. Performing recursive scan."
                $objects = Get-ADObject `
                    -SearchBase $single.DistinguishedName `
                    -SearchScope Subtree `
                    -LDAPFilter "(distinguishedName=*)" `
                    -Properties nTSecurityDescriptor `
                    -ErrorAction Stop
            } else {
                $objects = @($single)
            }
        } catch {
            throw "Invalid object path or object not found."
        }
    }

    foreach ($obj in $objects) {
        Process-ADObject -AdObject $obj
    }

} catch {
    Write-Log "ERROR" "Audit failed: $_"
    exit 3
}

try {
    $results | Export-Csv -Path $OutputFile -NoTypeInformation -Force
    Write-Log "INFO" "Audit completed successfully. Results saved to $OutputFile"
} catch {
    Write-Log "ERROR" "Failed to write CSV output: $_"
    exit 4
}

exit $global:ExitCode