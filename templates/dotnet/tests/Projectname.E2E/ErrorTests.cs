// Full tier: runs only in `task e2e`. Mark every test with the Category "full" trait.
using System.Text.Json;

namespace Projectname.E2E;

public class ErrorTests
{
    [Fact]
    [Trait("Category", "full")]
    public void UnknownCommandFailsWithMessageOnStderr()
    {
        Result run = Cli.Run("no-such-command");

        Assert.Equal(1, run.ExitCode);
        Assert.StartsWith("error: ", run.Stderr, StringComparison.Ordinal);
        Assert.Equal("", run.Stdout);
    }

    [Fact]
    [Trait("Category", "full")]
    public void UnknownCommandWithJsonReportsJsonError()
    {
        Result run = Cli.Run("no-such-command", "--json");

        Assert.Equal(1, run.ExitCode);
        using JsonDocument doc = JsonDocument.Parse(run.Stderr);
        Assert.Equal(JsonValueKind.String, doc.RootElement.GetProperty("error").ValueKind);
        Assert.Equal("", run.Stdout);
    }

    [Fact]
    [Trait("Category", "full")]
    public void UnexpectedArgumentsAreRejected()
    {
        Result run = Cli.Run("version", "extra");

        Assert.Equal(1, run.ExitCode);
        Assert.StartsWith("error: ", run.Stderr, StringComparison.Ordinal);
        Assert.Equal("", run.Stdout);
    }
}
