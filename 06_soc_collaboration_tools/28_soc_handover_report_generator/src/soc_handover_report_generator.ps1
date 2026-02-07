<#
.SYNOPSIS
    SOC Handover Report Generator (Demonstration Artifact)

.DESCRIPTION
    Generates a SOC shift handover report in Markdown format by populating
    a template with data from text files. This script is intended as a
    portfolio demonstration artifact only.

.NOTES
    - CLI-only
    - No external dependencies
    - PowerShell 5.1+ / 7.x compatible
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$TemplatePath,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$DataDirectory
)

# -------------------------------
# Logging Helper Functions
# -------------------------------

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

# -------------------------------
# Core Functions
# -------------------------------

function Read-Template {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    try {
        Write-LogInfo "Reading template file: $Path"
        if (-not (Test-Path -Path $Path -PathType Leaf)) {
            throw [System.IO.FileNotFoundException]::new("Template file not found.", $Path)
        }

        return Get-Content -Path $Path -Raw -ErrorAction Stop
    }
    catch {
        Write-FatalError "Failed to read template file. $($_.Exception.Message)"
    }
}

function Read-DataFiles {
    param (
        [Parameter(Mandatory = $true)]
        [string]$DirectoryPath
    )

    try {
        Write-LogInfo "Validating data directory: $DirectoryPath"
        if (-not (Test-Path -Path $DirectoryPath -PathType Container)) {
            throw [System.IO.DirectoryNotFoundException]::new("Data directory not found: $DirectoryPath")
        }

        Write-LogInfo "Enumerating .txt data files"
        $files = Get-ChildItem -Path $DirectoryPath -Filter "*.txt" -File -ErrorAction Stop

        $dataMap = @{}

        foreach ($file in $files) {
            try {
                Write-LogInfo "Reading data file: $($file.FullName)"
                $content = Get-Content -Path $file.FullName -Raw -ErrorAction Stop
                $key = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
                $dataMap[$key] = $content
            }
            catch {
                Write-LogWarning "Unable to read file '$($file.Name)'. $($_.Exception.Message)"
            }
        }

        return $dataMap
    }
    catch {
        Write-FatalError "Failed to process data directory. $($_.Exception.Message)"
    }
}

function Generate-Report {
    param (
        [Parameter(Mandatory = $true)]
        [string]$TemplateContent,

        [Parameter(Mandatory = $true)]
        [hashtable]$DataMap
    )

    $report = $TemplateContent

    foreach ($key in $DataMap.Keys) {
        $placeholder = "{{${key}}}"
        if ($report -like "*$placeholder*") {
            Write-LogInfo "Replacing placeholder: $placeholder"
            $report = $report.Replace($placeholder, $DataMap[$key])
        }
        else {
            Write-LogWarning "Placeholder '$placeholder' not found in template"
        }
    }

    return $report
}

# -------------------------------
# Script Entry Point
# -------------------------------

try {
    Write-LogInfo "SOC Handover Report Generator started"

    $templateContent = Read-Template -Path $TemplatePath
    $dataMap = Read-DataFiles -DirectoryPath $DataDirectory
    $finalReport = Generate-Report -TemplateContent $templateContent -DataMap $dataMap

    Write-LogInfo "Report generation completed successfully"
    Write-Output $finalReport
}
catch {
    Write-FatalError "Unexpected failure. $($_.Exception.Message)"
}
