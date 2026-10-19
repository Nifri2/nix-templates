using System.Diagnostics;
using System.Reflection;

namespace Projectname.E2E;

/// <summary>Runs the real program in a separate process and captures the result.</summary>
internal static class Cli
{
    public const string Name = "projectname";

    // Same source as the program: <Version> in Directory.Build.props.
    public static readonly string Version = typeof(Cli).Assembly
        .GetCustomAttribute<AssemblyInformationalVersionAttribute>()!.InformationalVersion;

    // The ProjectReference copies the program into the test output directory.
    private static readonly string Binary =
        Path.Combine(Path.GetDirectoryName(typeof(Cli).Assembly.Location)!, Name);

    public static Result Run(params string[] args)
    {
        ProcessStartInfo start = new(Binary)
        {
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            UseShellExecute = false,
        };
        foreach (string arg in args)
        {
            start.ArgumentList.Add(arg);
        }

        using Process process = Process.Start(start)!;
        // Read both streams before waiting, so a full pipe cannot block the program.
        Task<string> stdout = process.StandardOutput.ReadToEndAsync();
        Task<string> stderr = process.StandardError.ReadToEndAsync();
        process.WaitForExit();
        return new Result(process.ExitCode, stdout.Result, stderr.Result);
    }
}

internal sealed record Result(int ExitCode, string Stdout, string Stderr);
