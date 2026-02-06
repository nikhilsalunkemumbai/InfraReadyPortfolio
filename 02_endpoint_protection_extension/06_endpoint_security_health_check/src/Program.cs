using System;
using System.Collections.Generic;
using System.CommandLine;
using System.CommandLine.Invocation;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Management;
using Microsoft.Win32;

namespace EndpointSecurityHealthCheck
{
    internal class Program
    {
        private static bool _verbose;

        static int Main(string[] args)
        {
            var outputOption = new Option<string>(
                new[] { "-o", "--output" },
                description: "Path to save the health report");

            var verboseOption = new Option<bool>(
                new[] { "-v", "--verbose" },
                description: "Enable verbose console output");

            var rootCommand = new RootCommand("Endpoint Security Health Check (Demonstration Tool)");
            rootCommand.AddOption(outputOption);
            rootCommand.AddOption(verboseOption);

            rootCommand.SetHandler((string output, bool verbose) =>
            {
                _verbose = verbose;
                Environment.Exit(Run(output));
            }, outputOption, verboseOption);

            return rootCommand.Invoke(args);
        }

        private static int Run(string outputPath)
        {
            var results = new List<HealthCheckResult>();

            results.Add(RunCheck("Antivirus Status", CheckAntivirus));
            results.Add(RunCheck("Windows Firewall Status", CheckFirewall));
            results.Add(RunCheck("User Account Control (UAC)", CheckUac));
            results.Add(RunCheck("Last System Update", CheckLastUpdate));

            string report = BuildReport(results);

            try
            {
                if (!string.IsNullOrWhiteSpace(outputPath))
                {
                    using var writer = new StreamWriter(outputPath, false);
                    writer.Write(report);
                    LogInfo($"Report written to {outputPath}");
                }
                else
                {
                    Console.WriteLine(report);
                }
            }
            catch (Exception ex)
            {
                LogError($"Failed to write report: {ex.Message}");
                return 1;
            }

            return 0;
        }

        private static HealthCheckResult RunCheck(string name, Func<HealthCheckResult> check)
        {
            try
            {
                LogInfo($"Running check: {name}");
                return check();
            }
            catch (Exception ex)
            {
                return new HealthCheckResult
                {
                    Name = name,
                    Status = HealthStatus.Error,
                    Details = ex.Message
                };
            }
        }

        private static HealthCheckResult CheckAntivirus()
        {
            bool realtimeEnabled = false;
            bool definitionsUpToDate = false;

            using var searcher = new ManagementObjectSearcher(
                @"ROOT\SecurityCenter2",
                "SELECT productState, displayName FROM AntivirusProduct");

            foreach (ManagementObject av in searcher.Get())
            {
                uint state = (uint)(av["productState"] ?? 0);
                realtimeEnabled |= (state & 0x1000) != 0;
                definitionsUpToDate |= (state & 0x10) != 0;
            }

            if (!realtimeEnabled)
            {
                return new HealthCheckResult
                {
                    Name = "Antivirus Status",
                    Status = HealthStatus.Fail,
                    Details = "Real-time protection is disabled."
                };
            }

            if (!definitionsUpToDate)
            {
                return new HealthCheckResult
                {
                    Name = "Antivirus Status",
                    Status = HealthStatus.Warning,
                    Details = "Antivirus definitions are outdated."
                };
            }

            return new HealthCheckResult
            {
                Name = "Antivirus Status",
                Status = HealthStatus.Pass,
                Details = "Antivirus is enabled and up-to-date."
            };
        }

        private static HealthCheckResult CheckFirewall()
        {
            var disabledProfiles = new List<string>();

            using var searcher = new ManagementObjectSearcher(
                @"ROOT\StandardCimv2",
                "SELECT Name, Enabled FROM MSFT_NetFirewallProfile");

            foreach (ManagementObject profile in searcher.Get())
            {
                string name = profile["Name"]?.ToString() ?? "Unknown";
                ushort enabled = (ushort)(profile["Enabled"] ?? 0);

                if (enabled != 1)
                    disabledProfiles.Add(name);
            }

            if (disabledProfiles.Any())
            {
                return new HealthCheckResult
                {
                    Name = "Windows Firewall Status",
                    Status = HealthStatus.Fail,
                    Details = $"Firewall disabled for profiles: {string.Join(", ", disabledProfiles)}"
                };
            }

            return new HealthCheckResult
            {
                Name = "Windows Firewall Status",
                Status = HealthStatus.Pass,
                Details = "All firewall profiles are enabled."
            };
        }

        private static HealthCheckResult CheckUac()
        {
            using var key = Registry.LocalMachine.OpenSubKey(
                @"SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System");

            if (key == null)
            {
                return new HealthCheckResult
                {
                    Name = "User Account Control (UAC)",
                    Status = HealthStatus.Error,
                    Details = "Unable to read UAC registry key."
                };
            }

            object value = key.GetValue("EnableLUA");
            if (value is int intValue && intValue == 1)
            {
                return new HealthCheckResult
                {
                    Name = "User Account Control (UAC)",
                    Status = HealthStatus.Pass,
                    Details = "UAC is enabled."
                };
            }

            return new HealthCheckResult
            {
                Name = "User Account Control (UAC)",
                Status = HealthStatus.Fail,
                Details = "UAC is disabled."
            };
        }

        private static HealthCheckResult CheckLastUpdate()
        {
            DateTime latest = DateTime.MinValue;

            using var searcher = new ManagementObjectSearcher(
                "SELECT InstalledOn FROM Win32_QuickFixEngineering");

            foreach (ManagementObject qfe in searcher.Get())
            {
                string installedOn = qfe["InstalledOn"]?.ToString();
                if (string.IsNullOrWhiteSpace(installedOn))
                    continue;

                if (DateTime.TryParse(installedOn, CultureInfo.InvariantCulture, DateTimeStyles.None, out DateTime date))
                {
                    if (date > latest)
                        latest = date;
                }
            }

            if (latest == DateTime.MinValue)
            {
                return new HealthCheckResult
                {
                    Name = "Last System Update",
                    Status = HealthStatus.Warning,
                    Details = "No update information found."
                };
            }

            int days = (DateTime.Now - latest).Days;
            if (days > 30)
            {
                return new HealthCheckResult
                {
                    Name = "Last System Update",
                    Status = HealthStatus.Warning,
                    Details = $"Last update installed {latest:d} ({days} days ago)."
                };
            }

            return new HealthCheckResult
            {
                Name = "Last System Update",
                Status = HealthStatus.Pass,
                Details = $"System updated recently on {latest:d}."
            };
        }

        private static string BuildReport(List<HealthCheckResult> results)
        {
            int passed = results.Count(r => r.Status == HealthStatus.Pass);
            int failed = results.Count(r => r.Status == HealthStatus.Fail);
            int warnings = results.Count(r => r.Status == HealthStatus.Warning);
            int errors = results.Count(r => r.Status == HealthStatus.Error);

            using var sw = new StringWriter();
            sw.WriteLine("Endpoint Security Health Check Report");
            sw.WriteLine("===================================");
            sw.WriteLine();
            sw.WriteLine("Health Check Summary:");
            sw.WriteLine($"  Passed:   {passed}");
            sw.WriteLine($"  Failed:   {failed}");
            sw.WriteLine($"  Warnings: {warnings}");
            sw.WriteLine($"  Errors:   {errors}");
            sw.WriteLine($"  Total:    {results.Count}");
            sw.WriteLine();
            sw.WriteLine("Detailed Results:");
            sw.WriteLine();

            foreach (var r in results)
            {
                sw.WriteLine($"- {r.Name}");
                sw.WriteLine($"  Status : {r.Status}");
                sw.WriteLine($"  Details: {r.Details}");
                sw.WriteLine();
            }

            return sw.ToString();
        }

        private static void LogInfo(string message)
        {
            if (_verbose)
                Console.WriteLine($"[INFO] {message}");
        }

        private static void LogError(string message)
        {
            Console.Error.WriteLine($"[ERROR] {message}");
        }
    }

    internal enum HealthStatus
    {
        Pass,
        Fail,
        Warning,
        Error
    }

    internal class HealthCheckResult
    {
        public string Name { get; set; } = string.Empty;
        public HealthStatus Status { get; set; }
        public string Details { get; set; } = string.Empty;
    }
}