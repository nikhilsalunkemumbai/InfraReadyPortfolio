<#
.SYNOPSIS
AD Security Group Analyzer

.DESCRIPTION
A command-line PowerShell utility for analyzing Active Directory security groups.
This tool lists direct members of a specified security group, identifies nested
security groups, and optionally lists all security groups a specified user is
directly a member of.

DESIGN CONSTRAINTS & RATIONALE
- CLI-only PowerShell script using standard param() and CmdletBinding().
- Uses only standard Active Directory cmdlets available in Windows Server AD environments.
- Focused solely on AD security group analysis (one tool = one problem).
- Robust error handling with clear exit codes.
- Optimized to remain under 300 lines of code including comments and blanks.

.PARAMETER GroupName
Name (SamAccountName, DN, or CN) of the Active Directory security group to analyze.

.PARAMETER UserPrincipalName
UserPrincipalName (UPN) of a user to list direct security group memberships for.

.PARAMETER OutputFile
Optional file path to write output. If not specified, output is written to stdout.

.PARAMETER Verbose
Enables verbose informational output.

.EXAMPLE
.\ad_security_group_analyzer.ps1 -GroupName "Domain Admins"

.EXAMPLE
.\ad_security_group_analyzer.ps1 -GroupName "HR-Security" -OutputFile report.txt -Verbose

.EXAMPLE
.\ad_security_group_analyzer.ps1 -UserPrincipalName user @domain.local
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$GroupName,

    [Parameter(Mandatory = $false)]
    [string]$UserPrincipalName,

    [Parameter(Mandatory = $false)]
    [string]$OutputFile
)

$exitCode = 0
$output = @()

try {
    Import-Module ActiveDirectory -ErrorAction Stop
    Write-Verbose "ActiveDirectory module loaded successfully."

    if (-not $GroupName -and -not $UserPrincipalName) {
        throw "You must specify at least -GroupName or -UserPrincipalName."
    }

    if ($GroupName) {
        Write-Verbose "Analyzing security group: $GroupName"
        $group = Get-ADGroup -Identity $GroupName -Properties GroupCategory -ErrorAction Stop

        if ($group.GroupCategory -ne 'Security') {
            throw "Specified group '$GroupName' is not a security group."
        }

        $output += "=== Security Group Analysis: $GroupName ==="

        $members = Get-ADGroupMember -Identity $group.DistinguishedName -ErrorAction Stop
        $output += ""
        $output += "Direct Members:"
        if ($members.Count -eq 0) {
            $output += "  (No direct members found)"
        } else {
            foreach ($m in $members) {
                $output += "  [$($m.objectClass)] $($m.Name)"
            }
        }

        $nestedGroups = $members | Where-Object {
            $_.objectClass -eq 'group'
        } | ForEach-Object {
            Get-ADGroup -Identity $_.DistinguishedName -Properties GroupCategory
        } | Where-Object {
            $_.GroupCategory -eq 'Security'
        }

        $output += ""
        $output += "Nested Security Groups:"
        if (-not $nestedGroups -or $nestedGroups.Count -eq 0) {
            $output += "  (No nested security groups found)"
        } else {
            foreach ($ng in $nestedGroups) {
                $output += "  $($ng.Name)"
            }
        }
    }

    if ($UserPrincipalName) {
        Write-Verbose "Analyzing security groups for user: $UserPrincipalName"
        $user = Get-ADUser -Filter "UserPrincipalName -eq '$UserPrincipalName'" -ErrorAction Stop

        $groups = Get-ADPrincipalGroupMembership -Identity $user.DistinguishedName -ErrorAction Stop |
            Where-Object { $_.GroupCategory -eq 'Security' }

        $output += ""
        $output += "=== Security Groups for User: $UserPrincipalName ==="

        if ($groups.Count -eq 0) {
            $output += "  (User is not a direct member of any security groups)"
        } else {
            foreach ($g in $groups) {
                $output += "  $($g.Name)"
            }
        }
    }

    if ($OutputFile) {
        Write-Verbose "Writing output to file: $OutputFile"
        $output | Out-File -FilePath $OutputFile -Encoding UTF8 -Force
    } else {
        $output | Write-Output
    }
}
catch {
    Write-Error $_
    $exitCode = 1
}
finally {
    exit $exitCode
}