/*
 GPO Backup & Compare Tool
 ------------------------------------------------------------
 Purpose:
  - Command-line utility to back up Group Policy Objects (GPOs)
    from Active Directory and compare different GPO backups
    for auditing and change management.

 Design Constraints & Rationale:
  - Single-file C# console application (<= 300 lines).
  - CLI-only interface with manual argument parsing.
  - Standard .NET libraries only, plus System.Management.Automation
    for invoking native GPO PowerShell cmdlets.
  - Focused exclusively on GPO backup and comparison.
  - Uses robust error handling, clear exit codes, and
    standardized logging output.

 Usage:
  --help
  -DomainName <name>
  -BackupAll
  -BackupGPOName <name>
  -BackupGPOGUID <guid>
  -BackupPath <path>
  -ComparePath1 <path>
  -ComparePath2 <path>
  -OutputFile <path>
  -Verbose
*/

using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Security.Cryptography;

namespace GPOBackupCompareTool
{
    public class Program
{
    static bool Verbose;
    static int Main(string[] args)
    {
        try
        {
            var a = ParseArgs(args);
            if (a.ContainsKey("help")) { PrintHelp(); return 0; }

            Verbose = a.ContainsKey("verbose");
            if (a.ContainsKey("backuppath"))
                RunBackup(a);
            else if (a.ContainsKey("comparepath1") && a.ContainsKey("comparepath2"))
                RunCompare(a);
            else
                throw new ArgumentException("No valid operation specified. Use --help.");

            return 0;
        }
        catch (Exception ex)
        {
            LogError(ex.Message);
            return 1;
        }
    }

    static Dictionary<string, string> ParseArgs(string[] args)
    {
        var d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        for (int i = 0; i < args.Length; i++)
        {
            var k = args[i].TrimStart('-');
            if (k == "BackupAll" || k == "Verbose" || k == "help")
                d[k] = "true";
            else if (i + 1 < args.Length)
                d[k] = args[++i];
        }
        return d;
    }

    static void RunBackup(Dictionary<string, string> a)
    {
        string path = a["BackupPath"];
        Directory.CreateDirectory(path);
        using var ps = CreatePS();

        if (a.ContainsKey("BackupAll"))
        {
            LogInfo("Backing up all GPOs...");
            ps.AddCommand("Backup-GPO")
              .AddParameter("All")
              .AddParameter("Path", path)
              .AddParameter("ErrorAction", "Stop");
        }
        else if (a.ContainsKey("BackupGPOName"))
        {
            LogInfo("Backing up GPO by name...");
            ps.AddCommand("Backup-GPO")
              .AddParameter("Name", a["BackupGPOName"])
              .AddParameter("Path", path)
              .AddParameter("ErrorAction", "Stop");
        }
        else if (a.ContainsKey("BackupGPOGUID"))
        {
            LogInfo("Backing up GPO by GUID...");
            ps.AddCommand("Backup-GPO")
              .AddParameter("Guid", new Guid(a["BackupGPOGUID"]))
              .AddParameter("Path", path)
              .AddParameter("ErrorAction", "Stop");
        }
        else throw new ArgumentException("Backup requested but no GPO specified.");

        ps.Invoke();
        LogInfo("Backup completed.");
    }

    static void RunCompare(Dictionary<string, string> a)
    {
        string p1 = a["ComparePath1"], p2 = a["ComparePath2"];
        var diffs = new List<string>();

        foreach (var f1 in Directory.GetFiles(p1, "*", SearchOption.AllDirectories))
        {
            var rel = f1.Substring(p1.Length).TrimStart(Path.DirectorySeparatorChar);
            var f2 = Path.Combine(p2, rel);
            if (!File.Exists(f2))
                diffs.Add($"Missing in Path2: {rel}");
            else if (!Hash(f1).SequenceEqual(Hash(f2)))
                diffs.Add($"Changed: {rel}");
        }
        foreach (var f2 in Directory.GetFiles(p2, "*", SearchOption.AllDirectories))
        {
            var rel = f2.Substring(p2.Length).TrimStart(Path.DirectorySeparatorChar);
            if (!File.Exists(Path.Combine(p1, rel)))
                diffs.Add($"Missing in Path1: {rel}");
        }

        WriteOutput(string.Join(Environment.NewLine, diffs), a);
        LogInfo("Comparison completed.");
    }

    static byte[] Hash(string f)
    {
        using var h = SHA256.Create();
        using var s = File.OpenRead(f);
        return h.ComputeHash(s);
    }

    static void WriteOutput(string text, Dictionary<string, string> a)
    {
        if (a.ContainsKey("OutputFile"))
            File.WriteAllText(a["OutputFile"], text);
        else
            Console.WriteLine(text);
    }

    static PowerShell CreatePS()
    {
        var rs = RunspaceFactory.CreateRunspace();
        rs.Open();
        var ps = PowerShell.Create();
        ps.Runspace = rs;
        return ps;
    }

    static void LogInfo(string m)
    {
        if (Verbose) Console.Error.WriteLine("[INFO] " + m);
    }

    static void LogError(string m)
    {
        Console.Error.WriteLine("[ERROR] " + m);
    }

    static void PrintHelp()
    {
        Console.WriteLine(@"
GPO Backup & Compare Tool

Backup:
  -BackupAll
  -BackupGPOName <name>
  -BackupGPOGUID <guid>
  -BackupPath <path>

Compare:
  -ComparePath1 <path>
  -ComparePath2 <path>

Optional:
  -DomainName <name>
  -OutputFile <path>
  -Verbose
");
    }
}
}

// ⚙️ [E]: Expand code
// ⚡️ [X]: Execute code