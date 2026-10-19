using System.CommandLine;
using System.Reflection;

namespace Projectname.Cli;

internal static class VersionCommand
{
    public static Command Create()
    {
        Command command = new("version", "Print the version");
        command.SetAction(result =>
        {
            VersionInfo info = new(Root.AppName, CurrentVersion());
            Output.Emit(result, info, $"{info.Name} {info.Version}");
            return 0;
        });
        return command;
    }

    // <Version> from Directory.Build.props, stamped into the assembly at build time.
    private static string CurrentVersion() =>
        typeof(VersionCommand).Assembly
            .GetCustomAttribute<AssemblyInformationalVersionAttribute>()?.InformationalVersion ?? "dev";

    private sealed record VersionInfo(string Name, string Version);
}
