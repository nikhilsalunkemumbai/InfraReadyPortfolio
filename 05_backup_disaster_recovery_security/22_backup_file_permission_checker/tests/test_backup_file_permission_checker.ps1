Describe "Backup File Permission Checker" {
    # Define the path to the script and test directory
    $scriptPath = Join-Path (Get-Item -Path $PSScriptRoot).Parent.FullName "src\backup_file_permission_checker.ps1"
    $mockBackupDirPath = Join-Path $PSScriptRoot "mock_backup_dir"
    $nonExistentPath = Join-Path $PSScriptRoot "non_existent_dir"
    $emptyDirPath = Join-Path $PSScriptRoot "empty_dir"

    # Create empty directory for testing
    New-Item -ItemType Directory -Path $emptyDirPath -ErrorAction SilentlyContinue | Out-Null

    # Load the script functions for testing
    . $scriptPath

    # Clean up created files/directories after all tests
    AfterAll {
        Remove-Item $emptyDirPath -Recurse -Force -ErrorAction SilentlyContinue
    }

    Context "Utility / Parsing Functions" {
        It "Test-IsUnixOctal should return true for valid octal strings" {
            (Test-IsUnixOctal "755") | Should Be $true
            (Test-IsUnixOctal "0644") | Should Be $true
            (Test-IsUnixOctal "777") | Should Be $true
        }

        It "Test-IsUnixOctal should return false for invalid octal strings" {
            (Test-IsUnixOctal "abc") | Should Be $false
            (Test-IsUnixOctal "800") | Should Be $false # Contains invalid digit
            (Test-IsUnixOctal "77") | Should Be $false # Too short
            (Test-IsUnixOctal "77777") | Should Be $false # Too long
        }

        It "Convert-OctalToInt should convert valid octal strings to int" {
            (Convert-OctalToInt "755") | Should Be 493 # 7*64 + 5*8 + 5*1
            (Convert-OctalToInt "0644") | Should Be 420 # 6*64 + 4*8 + 4*1
        }

        It "Convert-OctalToInt should return null for invalid octal strings" {
            (Convert-OctalToInt "800") | Should Be $null
            (Convert-OctalToInt "abc") | Should Be $null
        }
    }

    Context "Get-FilePermissionInfo Function" {
        # Mocking Get-Acl for Windows
        Mock Get-Acl {
            param($Path)
            if ($Path -like "*overly_permissive_file.txt") {
                # Simulate Everyone having Write access
                return [PSCustomObject]@{
                    Access = @(
                        [PSCustomObject]@{ IdentityReference = "Everyone"; FileSystemRights = "FullControl" }
                    )
                }
            }
            # Simulate compliant file
            return [PSCustomObject]@{
                Access = @(
                    [PSCustomObject]@{ IdentityReference = "Administrators"; FileSystemRights = "FullControl" }
                )
            }
        } -ModuleName "Microsoft.PowerShell.Security"

        # Mock FileInfo for UnixMode property for non-Windows platforms
        Mock Get-Item {
            param($Path)
            $mockFile = [PSCustomObject]@{ FullName = $Path }
            if ($Path -like "*permissive_unix.txt") {
                $mockFile | Add-Member -MemberType NoteProperty -Name UnixMode -Value 0777
            }
            elseif ($Path -like "*compliant_unix.txt") {
                $mockFile | Add-Member -MemberType NoteProperty -Name UnixMode -Value 0644
            }
            return $mockFile
        }

        It "should correctly identify permissive file on Windows" {
            # Simulate Windows platform
            $PSVersionTable.Platform = "Windows"
            $fileInfo = Get-Item -Path (Join-Path $mockBackupDirPath "overly_permissive_file.txt")
            $permInfo = Get-FilePermissionInfo -File $fileInfo
            $permInfo.IsPermissive | Should Be $true
            $permInfo.Description | Should Contain "Everyone or Authenticated Users have Write access"
        }

        It "should correctly identify compliant file on Windows" {
            # Simulate Windows platform
            $PSVersionTable.Platform = "Windows"
            $fileInfo = Get-Item -Path (Join-Path $mockBackupDirPath "compliant_file.txt")
            $permInfo = Get-FilePermissionInfo -File $fileInfo
            $permInfo.IsPermissive | Should Be $false
            $permInfo.Description | Should Contain "No broad write access detected"
        }

        It "should return UnixMode on Unix-like platform" {
            # Simulate Unix platform
            $PSVersionTable.Platform = "Unix"
            $fileInfo = Get-Item -Path (Join-Path $mockBackupDirPath "permissive_unix.txt")
            $permInfo = Get-FilePermissionInfo -File $fileInfo
            $permInfo.UnixMode | Should Be 0777
            $permInfo.Description | Should Contain "Permissions: 777"
        }
    }

    Context "Test-PermissionViolation Function" {
        It "should flag permissive Windows info when MaxPermissions is not set" {
            $permInfo = @{ Path = "C:\file.txt"; IsPermissive = $true }
            (Test-PermissionViolation -PermissionInfo $permInfo -MaxPermissions $null) | Should Be $true
        }

        It "should not flag compliant Windows info when MaxPermissions is not set" {
            $permInfo = @{ Path = "C:\file.txt"; IsPermissive = $false }
            (Test-PermissionViolation -PermissionInfo $permInfo -MaxPermissions $null) | Should Be $false
        }

        It "should flag Unix mode more permissive than MaxPermissions" {
            $permInfo = @{ Path = "/file.txt"; UnixMode = 0777 } # octal 0o777 = 511
            (Test-PermissionViolation -PermissionInfo $permInfo -MaxPermissions "755") | Should Be $true # 0o777 > 0o755
        }

        It "should not flag Unix mode less or equally permissive than MaxPermissions" {
            $permInfo = @{ Path = "/file.txt"; UnixMode = 0644 } # octal 0o644 = 420
            (Test-PermissionViolation -PermissionInfo $permInfo -MaxPermissions "644") | Should Be $false # 0o644 <= 0o644
        }

        It "should flag permissive Windows info when MaxPermissions is 'ReadOnly'" {
            $permInfo = @{ Path = "C:\file.txt"; IsPermissive = $true }
            (Test-PermissionViolation -PermissionInfo $permInfo -MaxPermissions "ReadOnly") | Should Be $true
        }

        It "should not flag compliant Windows info when MaxPermissions is 'ReadOnly'" {
            $permInfo = @{ Path = "C:\file.txt"; IsPermissive = $false }
            (Test-PermissionViolation -PermissionInfo $permInfo -MaxPermissions "ReadOnly") | Should Be $false
        }
    }

    Context "Invoke-PermissionScan Function" {
        Mock Get-ChildItem {
            param($Path, $Recurse, $File, $ErrorAction)
            # Simulate files within the mock backup dir
            if ($Path -eq $mockBackupDirPath) {
                return @(
                    [System.IO.FileInfo]@{ FullName = (Join-Path $Path "compliant_file.txt"); PSIsContainer = $false },
                    [System.IO.FileInfo]@{ FullName = (Join-Path $Path "overly_permissive_file.txt"); PSIsContainer = $false },
                    [System.IO.FileInfo]@{ FullName = (Join-Path $Path "another_compliant_file.txt"); PSIsContainer = $false }
                )
            }
            throw "Simulated Get-ChildItem error for path: $Path"
        }

        # Mock Get-FilePermissionInfo to control test outcomes explicitly
        Mock Get-FilePermissionInfo {
            param($File)
            if ($File.FullName -like "*overly_permissive_file.txt") {
                return @{ Path = $File.FullName; IsPermissive = $true; Description = "Everyone Write Access" }
            }
            if ($File.FullName -like "*compliant_file.txt" -or $File.FullName -like "*another_compliant_file.txt") {
                return @{ Path = $File.FullName; IsPermissive = $false; Description = "Standard Permissions" }
            }
            return @{ Path = $File.FullName; IsPermissive = $false; Description = "Default" }
        }

        It "should exit with error if directory not found" {
            { Invoke-PermissionScan -RootDirectory $nonExistentPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "Directory not found: $nonExistentPath"
        }

        It "should process files and flag non-compliant ones" {
            $PSVersionTable.Platform = "Windows" # Simulate Windows
            $output = Invoke-Command { Invoke-PermissionScan -RootDirectory $mockBackupDirPath -MaxPermissions $null } | Out-String
            $output | Should Contain "[FLAGGED] $mockBackupDirPath\overly_permissive_file.txt -> Everyone Write Access"
            $output | Should Not Contain "$mockBackupDirPath\compliant_file.txt"
        }

        It "should process files and flag non-compliant ones with Unix octal" {
            $PSVersionTable.Platform = "Unix" # Simulate Unix
            Mock Get-FilePermissionInfo {
                param($File)
                if ($File.FullName -like "*overly_permissive_file.txt") {
                    return @{ Path = $File.FullName; UnixMode = 0777; Description = "rwxrwxrwx" }
                }
                if ($File.FullName -like "*compliant_file.txt") {
                    return @{ Path = $File.FullName; UnixMode = 0644; Description = "rw-r--r--" }
                }
                return @{ Path = $File.FullName; UnixMode = 0644; Description = "rw-r--r--" }
            }
            $output = Invoke-Command { Invoke-PermissionScan -RootDirectory $mockBackupDirPath -MaxPermissions "755" } | Out-String
            $output | Should Contain "[FLAGGED] $mockBackupDirPath\overly_permissive_file.txt -> rwxrwxrwx"
            $output | Should Not Contain "$mockBackupDirPath\compliant_file.txt"
        }

        It "should log info for compliant files when verbose is enabled" {
            $PSVersionTable.Platform = "Windows"
            $output = Invoke-Command { Invoke-PermissionScan -RootDirectory $mockBackupDirPath -MaxPermissions $null -Verbose } | Out-String -Stream
            $output | Should Contain "[INFO] Checked: $mockBackupDirPath\compliant_file.txt"
        }
    }

    Context "End-to-End Script Execution" {
        # Mock system calls for end-to-end testing, as real FS ops are tricky
        Mock Test-Path { return $true } # Always assume paths exist for these tests
        Mock Get-ChildItem {
            param($Path, $Recurse, $File, $ErrorAction)
            return @(
                [System.IO.FileInfo]@{ FullName = "C:\TestBackup\file_permissive.txt"; PSIsContainer = $false },
                [System.IO.FileInfo]@{ FullName = "C:\TestBackup\file_compliant.txt"; PSIsContainer = $false }
            )
        }
        Mock Get-FilePermissionInfo {
            param($File)
            if ($File.FullName -like "*file_permissive.txt") {
                # Simulate Windows overly permissive
                return @{ Path = $File.FullName; IsPermissive = $true; Description = "Everyone Write Access" }
            }
            if ($File.FullName -like "*file_compliant.txt") {
                # Simulate Windows compliant
                return @{ Path = $File.FullName; IsPermissive = $false; Description = "Standard Permissions" }
            }
            return @{ Path = $File.FullName; IsPermissive = $false; Description = "Default" }
        }
        Mock Write-FatalError { param($Message); throw $Message } # Reroute fatal error for testing

        It "should execute script and report permissive files on Windows" {
            $PSVersionTable.Platform = "Windows"
            $output = & $scriptPath -Directory "C:\TestBackup" | Out-String
            $output | Should Contain "[FLAGGED] C:\TestBackup\file_permissive.txt -> Everyone Write Access"
            $output | Should Not Contain "file_compliant.txt"
        }

        It "should execute script and report permissive files on Unix with octal" {
            $PSVersionTable.Platform = "Unix"
            Mock Get-FilePermissionInfo {
                param($File)
                if ($File.FullName -like "*file_permissive.txt") {
                    return @{ Path = $File.FullName; UnixMode = 0777; Description = "rwxrwxrwx" }
                }
                return @{ Path = $File.FullName; UnixMode = 0644; Description = "rw-r--r--" }
            }
            $output = & $scriptPath -Directory "/var/backups" -MaxPermissions "755" | Out-String
            $output | Should Contain "[FLAGGED] /var/backups/file_permissive.txt -> rwxrwxrwx"
        }

        It "should exit with error if Directory argument is missing" {
            { & $scriptPath } | Should Throw -ErrorType ([System.Management.Automation.RuntimeException]) -Message "Parameter 'Directory' cannot be empty or null."
        }
    }
}