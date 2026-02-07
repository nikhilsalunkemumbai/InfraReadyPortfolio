<#
.SYNOPSIS
    Backup File Permission Checker (Demonstration Artifact)

.DESCRIPTION
    Scans a directory of backup files and flags files that have overly permissive
    access rights. This script is intended as a cybersecurity portfolio artifact
    and is not production-ready software.

.NOTES
    - PowerShell 5.1+ / PowerShell Core 7.x+ compatible
    - No external dependencies
    - CLI-only tool
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Directory,

    [Parameter(Mandatory = $false)]
    [string]$MaxPermissions
)

# -----------------------------
# Logging Helper Functions
# -----------------------------

function Write-LogInfo {
    param ([string]$Message)
    Write-Verbose "[INFO] $Message"
}

function Write-LogWarning {
    param ([string]$Message)
    Write-Warning "[WARNING] $Message"
}

function Write-FatalError {
    param ([string]$Message)
    Write-Error "[ERROR] $Message"
}

# -----------------------------
# Utility / Parsing Functions
# -----------------------------

function Test-IsUnixOctal {
    param ([string]$Value)
    return ($Value -match '^[0-7]{3,4}$')
}

function Convert-OctalToInt {
    param ([string]$Octal)
    try {
        return [Convert]::ToInt32($Octal, 8)
    }
    catch {
        return $null
    }
}

# -----------------------------
# Permission Inspection
# -----------------------------

function Get-FilePermissionInfo {
    param (
        [System.IO.FileInfo]$File
    )

    $result = @{
        Path        = $File.FullName
        Platform    = $PSVersionTable.Platform
        Description = ""
        IsPermissive = $false
    }

    # PowerShell Core on Unix-like systems
    if ($File.PSObject.Properties.Name -contains 'UnixMode') {
        $mode = $File.UnixMode
        $result.Description = "Permissions: {0}" -f ([Convert]::ToString($mode, 8))
        $result.UnixMode = $mode
        return $result
    }

    # Windows ACL-based inspection
    try {
        $acl = Get-Acl -Path $File.FullName -ErrorAction Stop
        $writeRules = $acl.Access | Where-Object {
            ($_.IdentityReference -match 'Everyone|Authenticated Users') -and
            ($_.FileSystemRights.ToString() -match 'Write')
        }

        if ($writeRules) {
            $result.IsPermissive = $true
            $result.Description = "Everyone or Authenticated Users have Write access"
        }
        else {
            $result.Description = "No broad write access detected"
        }
    }
    catch {
        throw $_
    }

    return $result
}

function Test-PermissionViolation {
    param (
        [hashtable]$PermissionInfo,
        [string]$MaxPermissions
    )

    # Default behavior: flag broad write access on Windows
    if (-not $MaxPermissions) {
        return $PermissionInfo.IsPermissive
    }

    # Unix-style octal comparison
        if ((Test-IsUnixOctal -Value $MaxPermissions) -and ($PermissionInfo.ContainsKey('UnixMode'))) {

        $max = Convert-OctalToInt -Octal $MaxPermissions
        if ($null -eq $max) {
            return $false
        }

        # More permissive means any bit set above allowed mask
        return (($PermissionInfo.UnixMode -band (-bnot $max)) -ne 0)
    }

    # Simple semantic handling for Windows
    if ($MaxPermissions -match '^ReadOnly$') {
        return $PermissionInfo.IsPermissive
    }

    return $false
}

# -----------------------------
# Main Processing Logic
# -----------------------------

function Invoke-PermissionScan {
    param (
        [string]$RootDirectory,
        [string]$MaxPermissions
    )

    if (-not (Test-Path -Path $RootDirectory -PathType Container)) {
        Write-FatalError "Directory not found: $RootDirectory"
        return
    }

    Write-LogInfo "Starting scan of directory: $RootDirectory"

    try {
        $files = Get-ChildItem -Path $RootDirectory -Recurse -File -ErrorAction Stop
    }
    catch {
        Write-FatalError "Failed to enumerate files: $_"
        return
    }

    foreach ($file in $files) {
        try {
            $permInfo = Get-FilePermissionInfo -File $file
            if (Test-PermissionViolation -PermissionInfo $permInfo -MaxPermissions $MaxPermissions) {
                Write-Output ("[FLAGGED] {0} -> {1}" -f $permInfo.Path, $permInfo.Description)
            }
            else {
                Write-LogInfo "Checked: $($permInfo.Path)"
            }
        }
        catch {
            Write-FatalError "Failed to process file '$($file.FullName)': $_"
        }
    }

    Write-LogInfo "Scan completed."
}

# -----------------------------
# Entry Point
# -----------------------------

Invoke-PermissionScan -RootDirectory $Directory -MaxPermissions $MaxPermissions
