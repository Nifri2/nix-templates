// Smoke tier: fast and central, runs on every commit (task test).
using System.Text.Json;

namespace Projectname.E2E;

public class VersionTests
{
    [Fact]
    public void VersionPrintsHumanForm()
    {
        Result run = Cli.Run("version");

        Assert.Equal(0, run.ExitCode);
        Assert.Equal($"{Cli.Name} {Cli.Version}\n", run.Stdout);
        Assert.Equal("", run.Stderr);
    }

    [Fact]
    public void VersionJsonIsOneDocument()
    {
        Result run = Cli.Run("version", "--json");

        Assert.Equal(0, run.ExitCode);
        using JsonDocument doc = JsonDocument.Parse(run.Stdout);
        Assert.Equal(Cli.Name, doc.RootElement.GetProperty("name").GetString());
        Assert.Equal(Cli.Version, doc.RootElement.GetProperty("version").GetString());
        Assert.Equal("", run.Stderr);
    }
}
