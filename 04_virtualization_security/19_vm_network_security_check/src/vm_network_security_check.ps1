<#
.SYNOPSIS
    VM Network Security Check - Demonstration Artifact

.DESCRIPTION
    Reads a CSV inventory of VM vNICs and flags common network security
    misconfigurations such as insecure port groups and promiscuous mode.

.NOTES
    This script is a demonstration artifact for a cybersecurity portfolio.
    It is not production-ready software.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$VnicFile,

    [Parameter(Mandatory = $false)]
    [string]$InsecureGroups
)

#region Logging Helpers

function Write-LogInfo {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message
    )
    Write-Verbose "[INFO] $Message"
}

function Write-LogWarning {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message
    )
    Write-Warning "[WARNING] $Message"
}

function Write-FatalError {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message
    )
    Write-Error "[ERROR] $Message"
    exit 1
}

#endregion Logging Helpers

#region Core Functions

function Read-Data {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    Write-LogInfo "Attempting to read vNIC inventory from file: $Path"

    try {
        if (-not (Test-Path -Path $Path -PathType Leaf)) {
            throw "File not found: $Path"
        }

        $data = Import-Csv -Path $Path -ErrorAction Stop

        if (-not $data) {
            throw "CSV file is empty or could not be parsed."
        }

        Write-LogInfo "Successfully read $($data.Count) records from CSV."
        return $data
    }
    catch {
        Write-FatalError "Failed to read input file. Details: $($_.Exception.Message)"
    }
}

function Process-Data {
    param (
        [Parameter(Mandatory = $true)]
        [array]$VnicData,

        [Parameter(Mandatory = $true)]
        [string[]]$InsecurePortGroups
    )

    Write-LogInfo "Processing vNIC data for security misconfigurations."

    $findings = @()

    foreach ($row in $VnicData) {
        try {
            $vmName  = $row.vm_name
            $vnic    = $row.vnic_name
            $pg      = $row.port_group
            $promisc = $row.promiscuous_mode

            if (-not $vmName -or -not $vnic -or -not $pg) {
                Write-LogWarning "Skipping row with missing required fields."
                continue
            }

            if ($InsecurePortGroups -and ($InsecurePortGroups -icontains $pg)) {
                $findings += [PSCustomObject]@{
                    VM_Name        = $vmName
                    vNIC_Name      = $vnic
                    Finding        = "INSECURE_PORT_GROUP"
                    Details        = $pg
                }
            }

            if ($promisc -and ($promisc.ToString().ToLowerInvariant() -eq "true")) {
                $findings += [PSCustomObject]@{
                    VM_Name        = $vmName
                    vNIC_Name      = $vnic
                    Finding        = "PROMISCUOUS_MODE_ENABLED"
                    Details        = "promiscuous_mode=True"
                }
            }
        }
        catch {
            Write-LogWarning "Error processing row for VM '$($row.vm_name)': $($_.Exception.Message)"
        }
    }

    Write-LogInfo "Processing complete. Total findings: $($findings.Count)"
    return $findings
}

function Generate-Report {
    param (
        [Parameter(Mandatory = $true)]
        [array]$Findings
    )

    Write-LogInfo "Generating security report."

    if (-not $Findings -or $Findings.Count -eq 0) {
        Write-Output "No network security misconfigurations found."
        return
    }

    Write-Output "VM Network Security Check Report"
    Write-Output "--------------------------------"
    foreach ($finding in $Findings) {
        Write-Output ("VM: {0} | vNIC: {1} | Finding: {2} | Details: {3}" -f `
            $finding.VM_Name,
            $finding.vNIC_Name,
            $finding.Finding,
            $finding.Details
        )
    }
}

#endregion Core Functions

#region Script Entry Point

Write-LogInfo "Starting VM Network Security Check tool."

# Parse insecure port groups
$parsedInsecureGroups = @()
if ($InsecureGroups) {
    Write-LogInfo "Parsing insecure port groups list."
    $parsedInsecureGroups = $InsecureGroups -split "," | ForEach-Object {
        $_.Trim()
    } | Where-Object { $_ -ne "" }

    Write-LogInfo "Insecure port groups configured: $($parsedInsecureGroups -join ', ')"
}
else {
    Write-LogInfo "No insecure port groups specified."
}

# Read input data
$vnicInventory = Read-Data -Path $VnicFile

# Process data
$results = Process-Data -VnicData $vnicInventory -InsecurePortGroups $parsedInsecureGroups

# Generate output report
Generate-Report -Findings $results

Write-LogInfo "VM Network Security Check completed."

#endregion Script Entry Point
