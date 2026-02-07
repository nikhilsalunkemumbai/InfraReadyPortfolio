# GPO Backup & Compare Tool

## Overview
PORTFOLIO ARTIFACT - DEMONSTRATION ONLY
The `GPO Backup & Compare Tool` is a command-line utility developed in C# that facilitates the management and auditing of Group Policy Objects (GPOs) within an Active Directory environment. It enables users to back up GPOs and compare different versions or backups, which is crucial for change management, disaster recovery, and maintaining security configurations.

## Features
-   **GPO Backup:** Supports backing up all GPOs in a domain or a specific GPO by name or GUID to a designated path.
-   **GPO Comparison:** Compares the contents of two GPO backup directories, identifying missing, changed, or added files.
-   **PowerShell Integration:** Leverages `System.Management.Automation` to invoke native GPO PowerShell cmdlets (`Backup-GPO`), demonstrating robust interoperability.
-   **Output Flexibility:** Comparison results can be displayed on the console or saved to an output file.
-   **Verbose Logging:** Provides detailed informational messages during execution when verbose mode is enabled.

## Design Constraints & Rationale
This tool adheres to strict design principles to ensure it serves as an effective demonstration artifact:
-   **Single-file C# Console Application:** The core logic is contained within a single `Program.cs` file, demonstrating concise and focused development.
-   **CLI-only Interface:** Focuses on core C# scripting capabilities and command-line argument processing.
-   **Standard .NET Libraries + `System.Management.Automation`:** Avoids external NuGet packages beyond what is necessary for interacting with PowerShell cmdlets, emphasizing fundamental C# features and .NET's built-in capabilities.
-   **Single Purpose:** Dedicated exclusively to GPO backup and comparison, promoting modularity and clarity.
-   **Robust Error Handling:** Includes `try/catch` blocks for graceful error management and uses standard exit codes.
-   **Concise Codebase:** The script is optimized to remain under 300 lines of code, demonstrating efficiency and adherence to strict coding standards.

## Usage

### Prerequisites
-   A Windows machine with access to an Active Directory domain and appropriate permissions to manage GPOs.
-   The Group Policy PowerShell cmdlets installed (typically part of RSAT - GPMC).
-   .NET 8.0 Runtime installed.

### Building the Tool
Navigate to the tool's directory (`phase0/03_active_directory_gpo_security/12_gpo_backup_compare_tool`) and run:
```bash
dotnet build --configuration Release
```
The executable will be found in `bin/Release/net8.0/GPOBackupCompareTool.exe`.

### Running the Tool

#### Backup Examples:
```bash
# Backup all GPOs in the current domain
.\GPOBackupCompareTool.exe -BackupAll -BackupPath "C:\GPOBackups\FullBackup" -Verbose

# Backup a specific GPO by name
.\GPOBackupCompareTool.exe -BackupGPOName "Default Domain Policy" -BackupPath "C:\GPOBackups\DefaultDomain"

# Backup a specific GPO by GUID
.\GPOBackupCompareTool.exe -BackupGPOGUID "{31B2F340-016D-11D2-945F-00C04FB984F9}" -BackupPath "C:\GPOBackups\SpecificGPO"
```

#### Compare Examples:
```bash
# Compare two GPO backup folders
.\GPOBackupCompareTool.exe -ComparePath1 "C:\GPOBackups\FullBackup_20260101" -ComparePath2 "C:\GPOBackups\FullBackup_20260108" -OutputFile "GPO_Comparison_Report.txt" -Verbose
```

## Parameters
-   **`-DomainName <string>`**: (Optional) Specifies the Active Directory domain to query. Defaults to the current domain.
-   **`-BackupAll`**: (Optional) Flag to back up all GPOs in the domain.
-   **`-BackupGPOName <string>`**: (Optional) Specifies the name of the GPO to backup.
-   **`-BackupGPOGUID <guid>`**: (Optional) Specifies the GUID of the GPO to backup.
-   **`-BackupPath <string>`**: (Mandatory for backup operations) Specifies the directory where GPO backups will be saved.
-   **`-ComparePath1 <string>`**: (Mandatory for compare operations) Path to the first GPO backup directory for comparison.
-   **`-ComparePath2 <string>`**: (Mandatory for compare operations) Path to the second GPO backup directory for comparison.
-   **`-OutputFile <string>`**: (Optional) Specifies the file path to write comparison results. If omitted, results are written to `stdout`.
-   **`-Verbose`**: (Optional) Enables verbose output, displaying detailed informational messages during execution.

## Output
Backup operations will output informational messages to `stderr` (if `-Verbose` is used).
Comparison operations will output a list of differences (missing or changed files) to `stdout` or the specified `-OutputFile`.

## Error Handling
The tool includes `try/catch` blocks to manage errors gracefully, such as issues with GPO cmdlets, invalid paths, or missing permissions. Errors are written to `stderr`, and the executable returns a non-zero exit code upon failure.

## How It Relates to Your Resume
Please refer to `HOW_IT_RELATES.md` in this directory for a detailed explanation of how this tool demonstrates specific skills and experiences.

---

## ⚠️ Important Disclaimer
This tool is a **portfolio demonstration artifact** and a **proof of concept**. It is for **demonstration only** and should **not be used in production environments**.
