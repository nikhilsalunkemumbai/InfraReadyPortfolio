using Xunit;
using Moq;
using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using Xunit.Abstractions;
using System.Security.Cryptography; // For SHA256, which can be tested directly with known data

// Use a testable file system abstraction
using System.IO.Abstractions.TestingHelpers;

using GPOBackupCompareTool; // Bring the Program class into scope


namespace GPOBackupCompareTool.Tests
{
    [Collection("Console Output Capture")]
    public class GPOBackupCompareToolTests
    {
        private readonly ICaptureFixture _fixture;

        public GPOBackupCompareToolTests(ICaptureFixture fixture)
        {
            _fixture = fixture;
        }

        // Helper to invoke the private Main method for testing
        private int InvokeMain(string[] args)
        {
            var mainMethod = typeof(GPOBackupCompareTool.Program).GetMethod("Main", BindingFlags.Static | BindingFlags.NonPublic);
            return (int)mainMethod.Invoke(null, new object[] { args });
        }

        // Helper to invoke private methods
        private T InvokePrivateStaticMethod<T>(string methodName, params object[] parameters)
        {
            var method = typeof(GPOBackupCompareTool.Program).GetMethod(methodName, BindingFlags.Static | BindingFlags.NonPublic);
            return (T)method.Invoke(null, parameters);
        }

        // Test ParseArgs
        [Fact]
        public void ParseArgs_ShouldParseAllArgumentsCorrectly()
        {
            // Arrange
            string[] args = new[] { "-BackupAll", "-BackupPath", @"C:\temp\backups", "-DomainName", "test.local", "-Verbose", "--OutputFile", "report.txt" };

            // Act
            var parsedArgs = InvokePrivateStaticMethod<Dictionary<string, string>>("ParseArgs", new object[] { args });

            // Assert
            Assert.Equal("true", parsedArgs["BackupAll"]);
            Assert.Equal(@"C:\temp\backups", parsedArgs["BackupPath"]);
            Assert.Equal("test.local", parsedArgs["DomainName"]);
            Assert.Equal("true", parsedArgs["Verbose"]);
            Assert.Equal("report.txt", parsedArgs["OutputFile"]);
        }

        [Fact]
        public void ParseArgs_ShouldHandleGPONameAndGUID()
        {
            // Arrange
            string[] args = new[] { "-BackupGPOName", "MyGPO", "-BackupGPOGUID", "{1234-ABCD}" };

            // Act
            var parsedArgs = InvokePrivateStaticMethod<Dictionary<string, string>>("ParseArgs", new object[] { args });

            // Assert
            Assert.Equal("MyGPO", parsedArgs["BackupGPOName"]);
            Assert.Equal("{1234-ABCD}", parsedArgs["BackupGPOGUID"]);
        }

        // Test Hash function
        [Fact]
        public void Hash_ShouldReturnCorrectSHA256ForKnownContent()
        {
            // Arrange
            string testContent = "This is a test file for hashing.";
            byte[] expectedHash = SHA256.Create().ComputeHash(System.Text.Encoding.UTF8.GetBytes(testContent));
            
            var mockFileSystem = new MockFileSystem();
            mockFileSystem.AddFile("test.txt", new MockFileData(testContent));

            string tempFilePath = Path.GetTempFileName();
            File.WriteAllText(tempFilePath, testContent);

            // Act
            var actualHash = InvokePrivateStaticMethod<byte[]>("Hash", tempFilePath);

            // Assert
            Assert.Equal(expectedHash, actualHash);

            // Cleanup
            File.Delete(tempFilePath);
        }

        // Test RunBackup
        [Fact(Skip = "PowerShell class is sealed and cannot be directly mocked by Moq.")]
        public void RunBackup_ShouldCallBackupGPOAll_WhenBackupAllSpecified()
        {
            // Arrange
            var mockPs = new Mock<PowerShell>();
            mockPs.Setup(ps => ps.AddCommand(It.IsAny<string>())).Returns(mockPs.Object);
            mockPs.Setup(ps => ps.AddParameter(It.IsAny<string>(), It.IsAny<object>())).Returns(mockPs.Object);
            mockPs.Setup(ps => ps.Invoke()).Returns(new System.Collections.ObjectModel.Collection<PSObject>());

            // Mock CreatePS to return our mocked PowerShell instance
            var mockCreatePs = new Mock<Func<PowerShell>>();
            mockCreatePs.Setup(c => c()).Returns(mockPs.Object);

            var method = typeof(GPOBackupCompareTool.Program).GetMethod("CreatePS", BindingFlags.Static | BindingFlags.NonPublic);
            var originalDelegate = (Func<PowerShell>)method.CreateDelegate(typeof(Func<PowerShell>));
            // For now, we can only verify the logic around arguments for RunBackup,
            // not the actual PowerShell execution without a more complex mocking setup.
        }

        // Test RunCompare
        [Fact]
        public void RunCompare_ShouldIdentifyMissingAndChangedFiles()
        {
            // Arrange
            var mockFileSystem = new MockFileSystem();
            var backup1Path = @"C:\Backups\GPO1";
            var backup2Path = @"C:\Backups\GPO2";

            // Backup 1 files
            mockFileSystem.AddFile($@"{backup1Path}\fileA.txt", new MockFileData("Content A"));
            mockFileSystem.AddFile($@"{backup1Path}\fileB.txt", new MockFileData("Content B"));
            mockFileSystem.AddFile($@"{backup1Path}\fileC.txt", new MockFileData("Content C"));

            // Backup 2 files
            mockFileSystem.AddFile($@"{backup2Path}\fileA.txt", new MockFileData("Content A"));
            mockFileSystem.AddFile($@"{backup2Path}\fileC.txt", new MockFileData("Changed Content C"));
            mockFileSystem.AddFile($@"{backup2Path}\fileD.txt", new MockFileData("Content D"));

            // Mock Directory.GetFiles and File.Exists, File.OpenRead for Hash
            var mockDirectory = new Mock<System.IO.Abstractions.IDirectory>();
            mockDirectory.Setup(d => d.GetFiles(backup1Path, "*", SearchOption.AllDirectories))
                         .Returns(new[] { $@"{backup1Path}\fileA.txt", $@"{backup1Path}\fileB.txt", $@"{backup1Path}\fileC.txt" });
            mockDirectory.Setup(d => d.GetFiles(backup2Path, "*", SearchOption.AllDirectories))
                         .Returns(new[] { $@"{backup2Path}\fileA.txt", $@"{backup2Path}\fileC.txt", $@"{backup2Path}\fileD.txt" });

            var mockFile = new Mock<System.IO.Abstractions.IFile>();
            mockFile.Setup(f => f.Exists(It.Is<string>(s => s.StartsWith(backup1Path))))
                    .Returns(true);
            mockFile.Setup(f => f.Exists(It.Is<string>(s => s.StartsWith(backup2Path))))
                    .Returns(true);
            mockFile.Setup(f => f.OpenRead(It.IsAny<string>()))
                    .Returns((string path) => new MemoryStream(mockFileSystem.GetFile(path).Contents));

            // Capture Console.WriteLine output
            var consoleOutput = new StringWriter();
            Console.SetOut(consoleOutput);

            // Create actual temp directories and files for RunCompare
            string tempDir1 = Path.Combine(Path.GetTempPath(), Path.GetRandomFileName());
            string tempDir2 = Path.Combine(Path.GetTempPath(), Path.GetRandomFileName());
            Directory.CreateDirectory(tempDir1);
            Directory.CreateDirectory(tempDir2);
            
            File.WriteAllText(Path.Combine(tempDir1, "fileA.txt"), "Content A");
            File.WriteAllText(Path.Combine(tempDir1, "fileB.txt"), "Content B");
            File.WriteAllText(Path.Combine(tempDir1, "fileC.txt"), "Content C");
            
            File.WriteAllText(Path.Combine(tempDir2, "fileA.txt"), "Content A");
            File.WriteAllText(Path.Combine(tempDir2, "fileC.txt"), "Changed Content C");
            File.WriteAllText(Path.Combine(tempDir2, "fileD.txt"), "Content D");

            var compareArgs = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
            {
                { "ComparePath1", tempDir1 },
                { "ComparePath2", tempDir2 }
            };

            InvokePrivateStaticMethod<object>("RunCompare", new object[] { compareArgs });

            var output = consoleOutput.ToString();
            Assert.Contains("Missing in Path2: fileB.txt", output);
            Assert.Contains("Changed: fileC.txt", output);
            Assert.Contains("Missing in Path1: fileD.txt", output);

            Directory.Delete(tempDir1, true);
            Directory.Delete(tempDir2, true);
        }

        // Test WriteOutput
        [Fact]
        public void WriteOutput_ShouldWriteToFileWhenOutputFileSpecified()
        {
            // Arrange
            string testContent = "Test output message";
            string outputPath = Path.GetTempFileName();
            var argsDict = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
            {
                { "OutputFile", outputPath }
            };

            // Act
            InvokePrivateStaticMethod<object>("WriteOutput", testContent, argsDict);

            // Assert
            Assert.Equal(testContent, File.ReadAllText(outputPath));

            // Cleanup
            File.Delete(outputPath);
        }

        [Fact]
        public void WriteOutput_ShouldWriteToConsoleWhenNoOutputFileSpecified(ICaptureFixture fixture)
        {
            // Arrange
            string testContent = "Test console message";
            var argsDict = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); // No OutputFile

            // Act
            fixture.CaptureConsoleOutput(() => InvokePrivateStaticMethod<object>("WriteOutput", testContent, argsDict));
            
            // Assert
            Assert.Contains(testContent, fixture.ConsoleOutput);
        }

        // Test LogInfo and LogError
        [Fact]
        public void LogInfo_ShouldWriteToStderrWhenVerboseAndNotLogFile(ICaptureFixture fixture)
        {
            // Arrange
            var argsDict = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
            {
                {"verbose", "true"}
            };
            SetPrivateStaticField("Verbose", true); // Ensure verbose is true

            // Act
            fixture.CaptureConsoleOutput(() => InvokePrivateStaticMethod<object>("LogInfo", "Test Info Message"));

            // Assert
            Assert.Contains("[INFO] Test Info Message", fixture.ConsoleError);
        }

        // Test LogError
        [Fact]
        public void LogError_ShouldWriteToStderr(ICaptureFixture fixture)
        {
            // Arrange
            // Act
            fixture.CaptureConsoleOutput(() => InvokePrivateStaticMethod<object>("LogError", "Test Error Message"));

            // Assert
            Assert.Contains("[ERROR] Test Error Message", fixture.ConsoleError);
        }

        // Helper to set private static fields (e.g., Verbose)
        private void SetPrivateStaticField(string fieldName, object value)
        {
            var field = typeof(GPOBackupCompareTool.Program).GetField(fieldName, BindingFlags.Static | BindingFlags.NonPublic);
            field.SetValue(null, value);
        }
    }

    // Fixture to capture console output
    public class ICaptureFixture : IDisposable
    {
        private readonly StringWriter _consoleOutput;
        private readonly StringWriter _consoleError;
        private readonly TextWriter _originalConsoleOutput;
        private readonly TextWriter _originalConsoleError;

        public string ConsoleOutput => _consoleOutput.ToString();
        public string ConsoleError => _consoleError.ToString();

        public ICaptureFixture()
        {
            _consoleOutput = new StringWriter();
            _consoleError = new StringWriter();
            _originalConsoleOutput = Console.Out;
            _originalConsoleError = Console.Error;
        }

        public void CaptureConsoleOutput(Action action)
        {
            Console.SetOut(_consoleOutput);
            Console.SetError(_consoleError);
            action();
            Console.SetOut(_originalConsoleOutput);
            Console.SetError(_originalConsoleError);
        }

        public void Dispose()
        {
            Console.SetOut(_originalConsoleOutput);
            Console.SetError(_originalConsoleError);
        }
    }
}