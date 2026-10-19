using System.CommandLine;
using System.Text.Encodings.Web;
using System.Text.Json;

namespace Projectname.Cli;

/// <summary>Output contract: results on stdout, errors on stderr, both as JSON with --json.</summary>
internal static class Output
{
    public static readonly Option<bool> JsonOption = new("--json")
    {
        Description = "machine-readable JSON output",
        Recursive = true,
    };

    // camelCase property names: {"name": ..., "version": ...}. The output goes to a terminal
    // or a pipe, never into HTML, so quotes and non-ASCII text stay readable instead of \uXXXX.
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web)
    {
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
    };

    /// <summary>
    /// Writes the result of a command to stdout: <paramref name="value"/> as one JSON document
    /// when --json is set, otherwise the human readable text.
    /// </summary>
    public static void Emit<T>(ParseResult result, T value, string human)
    {
        if (result.GetValue(JsonOption))
        {
            Console.Out.WriteLine(JsonSerializer.Serialize(value, JsonOptions));
        }
        else
        {
            Console.Out.WriteLine(human);
        }
    }

    /// <summary>Writes an error to stderr, as {"error": "..."} when --json is set.</summary>
    public static void PrintError(bool json, string message)
    {
        if (json)
        {
            Console.Error.WriteLine(JsonSerializer.Serialize(new ErrorInfo(message), JsonOptions));
        }
        else
        {
            Console.Error.WriteLine($"error: {message}");
        }
    }

    private sealed record ErrorInfo(string Error);
}

/// <summary>An expected failure of a command. Reported to the user, exit code 1.</summary>
internal sealed class CliException : Exception
{
    public CliException()
    {
    }

    public CliException(string message)
        : base(message)
    {
    }

    public CliException(string message, Exception innerException)
        : base(message, innerException)
    {
    }
}
