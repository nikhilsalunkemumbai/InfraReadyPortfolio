using Xunit;

namespace GPOBackupCompareTool.Tests
{
    [CollectionDefinition("Console Output Capture")]
    public class ConsoleOutputCollection : ICollectionFixture<ICaptureFixture>
    {
        // This class has no code, and is never created. Its purpose is simply
        // to be the place to apply [CollectionDefinition] and the
        // ICollectionFixture interfaces.
    }
}