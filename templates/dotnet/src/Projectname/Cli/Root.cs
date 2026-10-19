// Command tree. One file per command.
using System.CommandLine;
using System.CommandLine.Help;

namespace Projectname.Cli;

internal static class Root
{
    public const string AppName = "projectname";

    /// <summary>
    /// Runs the CLI and returns the process exit code.
    /// It is the single entry point for Program.cs.
    /// </summary>
    public static int Run(string[] args)
    {
        // Checked on the raw arguments so that parse errors can honor --json too.
        bool json = args.Contains("--json");

        ParseResult result = Build().Parse(args);
        if (result.Errors.Count > 0)
        {
            Output.PrintError(json, result.Errors[0].Message);
            return 1;
        }

        try
        {
            return result.Invoke(new InvocationConfiguration { EnableDefaultExceptionHandler = false });
        }
        catch (CliException ex)
        {
            Output.PrintError(json, ex.Message);
            return 1;
        }
    }

    private static RootCommand Build()
    {
        RootCommand root = new("TODO: one line description");
        // The `version` command replaces the built-in --version flag.
        root.Options.Remove(root.Options.OfType<VersionOption>().Single());
        root.Options.Add(Output.JsonOption);
        // Without a command: print the help, like --help.
        root.SetAction(result => new HelpAction().Invoke(result));

        // Register commands here, one line per command.
        root.Subcommands.Add(VersionCommand.Create());

        return root;
    }
}
