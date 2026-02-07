<#
.SYNOPSIS
    VM Snapshot Security Check (Demonstration Artifact)

.DESCRIPTION
    Analyzes a CSV inventory of virtual machine snapshots to identify potential
    security risks based on snapshot age and missing descriptions.

.NOTES
    - Demonstration artifact for a cybersecurity portfolio.
    - Not production-ready software.
    - Uses only built-in PowerShell cmdlets.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 36500)]
    [int]$MaxAgeDays = 30
)

# =========================
# Logging Helper Functions
# =========================

function Write-LogInfo {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message
    )
    Write-Verbose "[INFO] $Message"
}

function Write-LogWarning {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message
    )
    Write-Warning "[WARNING] $Message"
}

function Write-FatalError {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message
    )
    Write-Error "[ERROR] $Message"
}

# =========================
# Data Handling Functions
# =========================

function Read-SnapshotData {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    Write-LogInfo "Attempting to read CSV file: $Path"

    try {
        if (-not (Test-Path -Path $Path -PathType Leaf)) {
            throw "CSV file not found at path: $Path"
        }

        $data = Import-Csv -Path $Path -ErrorAction Stop

        if (-not $data) {
            throw "CSV file is empty or could not be parsed."
        }

        Write-LogInfo "Successfully read CSV data. Records found: $($data.Count)"
        return $data
    }
    catch {
        Write-FatalError $_
        throw
    }
}

function Process-SnapshotData {
    param(
        [Parameter(Mandatory = $true)]
        [array]$SnapshotData,

        [Parameter(Mandatory = $true)]
        [int]$MaxAge
    )

    $results = @()
    $currentDate = Get-Date

    Write-LogInfo "Processing snapshot data with MaxAgeDays = $MaxAge"

    foreach ($record in $SnapshotData) {
        $nonComplianceReasons = @()

        try {
            if (-not $record.creation_date) {
                throw "Missing creation_date field."
            }

            $creationDate = [DateTime]::ParseExact(
                $record.creation_date,
                'yyyy-MM-dd',
                $null
            )

            $ageDays = (New-TimeSpan -Start $creationDate -End $currentDate).Days

            if ($ageDays -gt $MaxAge) {
                $nonComplianceReasons += "OLDER_THAN_MAX_AGE"
            }
        }
        catch {
            Write-LogWarning "Date parsing failed for VM '$($record.vm_name)', Snapshot '$($record.snapshot_name)': $_"
            $nonComplianceReasons += "INVALID_CREATION_DATE"
        }

        if ([string]::IsNullOrWhiteSpace($record.description)) {
            $nonComplianceReasons += "MISSING_DESCRIPTION"
        }

        if ($nonComplianceReasons.Count -gt 0) {
            $results += [PSCustomObject]@{
                VMName        = $record.vm_name
                SnapshotName  = $record.snapshot_name
                Reasons       = ($nonComplianceReasons -join ',')
            }
        }
    }

    Write-LogInfo "Processing complete. Non-compliant snapshots found: $($results.Count)"
    return $results
}

function Generate-Report {
    param(
        [Parameter(Mandatory = $true)]
        [array]$Findings
    )

    Write-LogInfo "Generating console report"

    if (-not $Findings -or $Findings.Count -eq 0) {
        Write-Output "No non-compliant VM snapshots found."
        return
    }

    Write-Output "==== VM Snapshot Security Check Report ===="
    Write-Output "Generated On: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    Write-Output ""

    foreach ($item in $Findings) {
        Write-Output "VM Name       : $($item.VMName)"
        Write-Output "Snapshot Name : $($item.SnapshotName)"
        Write-Output "Issues        : $($item.Reasons)"
        Write-Output "------------------------------------------"
    }
}

# =========================
# Script Entry Point
# =========================

try {
    Write-LogInfo "VM Snapshot Security Check started"

    $snapshotData = Read-SnapshotData -Path $CsvPath
    $findings = Process-SnapshotData -SnapshotData $snapshotData -MaxAge $MaxAgeDays
    Generate-Report -Findings $findings

    Write-LogInfo "VM Snapshot Security Check completed successfully"
}
catch {
    Write-FatalError "Script execution failed: $_"
    exit 1
}
