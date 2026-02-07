<#
endpoint_isolation_script.ps1
Demonstration Endpoint Isolation Script for Cybersecurity Portfolio
#>

[CmdletBinding()]
param (
    [switch]$Isolate,
    [switch]$Restore,
    [string]$ManagementIP,
    [int]$ManagementPort,
    [string]$LogFile
)

# ---------------------------
# Constants
# ---------------------------
$RulePrefix = "EDR-Isolation-"
$ErrorActionPreference = "Stop"

# ---------------------------
# Helper Functions
# ---------------------------
function Write-Log {
    param (
        [string]$Message,
        [string]$Level = "INFO"
    )

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $entry = "[$timestamp] [$Level] $Message"

    if ($Verbose) {
        Write-Host $entry
    }

    if ($LogFile) {
        try {
            Add-Content -Path $LogFile -Value $entry
        } catch {
            Write-Error "Failed to write to log file: $LogFile"
        }
    }
}

function Exit-WithError {
    param (
        [string]$Message
    )
    Write-Log -Message $Message -Level "ERROR"
    Write-Error $Message
    exit 1
}

function Validate-Parameters {
    if ($Isolate -and $Restore) {
        Exit-WithError "Parameters -Isolate and -Restore are mutually exclusive."
    }

    if (-not $Isolate -and -not $Restore) {
        Exit-WithError "You must specify either -Isolate or -Restore."
    }

    if (-not $Isolate -and ($ManagementIP -or $ManagementPort)) {
        Write-Log "ManagementIP/ManagementPort specified without -Isolate. Ignoring." "WARN"
    }

    if ($Isolate) {
        if ($ManagementIP) {
            $ipObj = $null
            if (-not [System.Net.IPAddress]::TryParse($ManagementIP, [ref]$ipObj)) {
                Exit-WithError "Invalid ManagementIP address format."
            }
        }

        if ($ManagementPort) {
            if ($ManagementPort -lt 1 -or $ManagementPort -gt 65535) {
                Exit-WithError "ManagementPort must be between 1 and 65535."
            }
        }
    }
}

function FirewallRule-Exists {
    param (
        [string]$DisplayName
    )
    return @(Get-NetFirewallRule -DisplayName $DisplayName -ErrorAction SilentlyContinue).Count -gt 0
}

function Create-FirewallRule {
    param (
        [string]$Name,
        [string]$Direction,
        [string]$Action,
        [string]$Protocol = "Any",
        [string]$RemoteAddress = "Any",
        [string]$LocalPort = "Any",
        [string]$RemotePort = "Any"
    )

    if (FirewallRule-Exists -DisplayName $Name) {
        Write-Log "Firewall rule already exists: $Name"
        return
    }

    try {
        New-NetFirewallRule `
            -DisplayName $Name `
            -Direction $Direction `
            -Action $Action `
            -Protocol $Protocol `
            -RemoteAddress $RemoteAddress `
            -LocalPort $LocalPort `
            -RemotePort $RemotePort `
            -Profile Any | Out-Null

        Write-Log "Created firewall rule: $Name"
    } catch {
        Exit-WithError "Failed to create firewall rule: $Name"
    }
}

function Remove-IsolationRules {
    try {
        $rules = Get-NetFirewallRule -DisplayName "$RulePrefix*" -ErrorAction SilentlyContinue
        if ($rules) {
            $rules | Remove-NetFirewallRule
            Write-Log "Removed all isolation firewall rules."
        } else {
            Write-Log "No isolation firewall rules found to remove."
        }
    } catch {
        Exit-WithError "Failed to remove isolation firewall rules."
    }
}

# ---------------------------
# Main Logic
# ---------------------------
Validate-Parameters

Write-Log "Endpoint Isolation Script started."

if ($Isolate) {
    Write-Log "Initiating endpoint isolation."

    # Block all inbound and outbound traffic
    Create-FirewallRule -Name "${RulePrefix}Block-Inbound" -Direction Inbound -Action Block
    Create-FirewallRule -Name "${RulePrefix}Block-Outbound" -Direction Outbound -Action Block

    # Management exceptions (only if provided)
    if ($ManagementIP -and $ManagementPort) {
        Write-Log "Configuring management exceptions for ${ManagementIP}:${ManagementPort}"

        # Inbound management access
        Create-FirewallRule `
            -Name "${RulePrefix}Allow-Inbound-Management" `
            -Direction Inbound `
            -Action Allow `
            -Protocol TCP `
            -RemoteAddress $ManagementIP `
            -LocalPort $ManagementPort

        # Outbound management access
        Create-FirewallRule `
            -Name "${RulePrefix}Allow-Outbound-Management" `
            -Direction Outbound `
            -Action Allow `
            -Protocol TCP `
            -RemoteAddress $ManagementIP `
            -RemotePort $ManagementPort
    } else {
        Write-Log "No management exceptions configured."
    }

    Write-Log "Endpoint isolation completed successfully."
}

if ($Restore) {
    Write-Log "Restoring network connectivity."
    Remove-IsolationRules
    Write-Log "Network connectivity restored."
}

Write-Log "Endpoint Isolation Script finished."
exit 0