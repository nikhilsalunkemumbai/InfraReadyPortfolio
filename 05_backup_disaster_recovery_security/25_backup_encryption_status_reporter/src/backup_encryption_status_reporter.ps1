<#
.SYNOPSIS
    Backup Encryption Status Reporter (Demonstration Artifact)

.DESCRIPTION
    Scans a CSV manifest file and reports on the encryption status of backup files.
    This script is intended as a cybersecurity portfolio demonstration artifact only.

.NOTES
    - No external dependencies.
    - CLI-only.
    - PowerShell 5.1+ / PowerShell Core 7.x+ compatible.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$ManifestPath
)

# -----------------------------
# Logging Helper Functions
# -----------------------------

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
}

# -----------------------------
# Data Access Functions
# -----------------------------

function Read-ManifestData {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    Write-LogInfo "Attempting to read manifest file: $Path"

    try {
        if (-not (Test-Path -Path $Path -PathType Leaf)) {
            throw [System.IO.FileNotFoundException]::new("Manifest file not found.", $Path)
        }

        $data = Import-Csv -Path $Path -ErrorAction Stop

        if (-not $data) {
            throw "Manifest file is empty or could not be parsed."
        }

        return $data
    }
    catch [System.IO.FileNotFoundException] {
        Write-FatalError "Manifest file not found: $Path"
        throw
    }
    catch {
        Write-FatalError "Failed to read manifest file. Details: $($_.Exception.Message)"
        throw
    }
}

# -----------------------------
# Processing Functions
# -----------------------------

function Process-EncryptionStatus {
    param (
        [Parameter(Mandatory = $true)]
        [array]$ManifestData
    )

    Write-LogInfo "Processing encryption status data."

    $requiredColumns = @('backup_set', 'file_path', 'encryption_tool', 'encryption_status')

    foreach ($column in $requiredColumns) {
        if (-not ($ManifestData[0].PSObject.Properties.Name -contains $column)) {
            throw "Required column '$column' is missing from the manifest."
        }
    }

    $totalCount = $ManifestData.Count

    $statusGroups = $ManifestData | Group-Object -Property {
        ($_.encryption_status).Trim()
    }

    $result = @{
        Total          = $totalCount
        Applied        = 0
        NotApplied     = 0
        Failed         = 0
    }

    foreach ($group in $statusGroups) {
        switch -Regex ($group.Name) {
            '^Applied$' {
                $result.Applied = $group.Count
            }
            '^Not Applied$' {
                $result.NotApplied = $group.Count
            }
            '^Failed$' {
                $result.Failed = $group.Count
            }
            default {
                Write-LogWarning "Unknown encryption_status encountered: '$($group.Name)'"
            }
        }
    }

    return $result
}

# -----------------------------
# Reporting Functions
# -----------------------------

function Get-Percentage {
    param (
        [int]$Part,
        [int]$Whole
    )

    if ($Whole -eq 0) {
        return 0.0
    }

    return [Math]::Round(($Part / $Whole) * 100, 1)
}

function Generate-Report {
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Statistics
    )

    Write-LogInfo "Generating summary report."

    $total = $Statistics.Total

    $appliedPct    = Get-Percentage -Part $Statistics.Applied    -Whole $total
    $notAppliedPct = Get-Percentage -Part $Statistics.NotApplied -Whole $total
    $failedPct     = Get-Percentage -Part $Statistics.Failed     -Whole $total

    Write-Output "Backup Encryption Status Report"
    Write-Output "--------------------------------"
    Write-Output ("Total Files: {0}" -f $total)
    Write-Output ("Encrypted: {0} ({1}%)" -f $Statistics.Applied, $appliedPct)
    Write-Output ("Not Encrypted: {0} ({1}%)" -f $Statistics.NotApplied, $notAppliedPct)
    Write-Output ("Failed: {0} ({1}%)" -f $Statistics.Failed, $failedPct)
}

# -----------------------------
# Script Entry Point
# -----------------------------

try {
    Write-LogInfo "Backup Encryption Status Reporter started."

    $manifestData = Read-ManifestData -Path $ManifestPath
    $stats = Process-EncryptionStatus -ManifestData $manifestData
    Generate-Report -Statistics $stats

    Write-LogInfo "Report generation completed successfully."
}
catch {
    Write-FatalError "Script execution failed. Terminating."
    exit 1
}

exit 0
