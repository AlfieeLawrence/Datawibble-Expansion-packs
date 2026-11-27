// Dw.csx - DataWibble pack shim for C# (MIT). BCL only.
//
// Tables move between notebook languages as Parquet files in the shared workspace
// (<workspace>/.dw/exchange/<name>.parquet) through the image's dw-exchange tool.
//
//   #load "/opt/dw/dotnet/Dw.csx"
//   var rows = Dw.Read("orders");     // List<Dictionary<string, object?>>
//   Dw.Write("totals", rows);         // -> totals.parquet
//   Dw.TempSave("totals");            // -> ~temp.totals (scoped token only)
//   Dw.TempLoad("orders");            // ~temp.orders -> orders.parquet
using System.Diagnostics;
using System.Text.Json;

public static class Dw
{
    static string Run(string? input, params string[] args)
    {
        var psi = new ProcessStartInfo("dw-exchange")
        {
            RedirectStandardInput = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            UseShellExecute = false,
        };
        foreach (var a in args) psi.ArgumentList.Add(a);
        using var p = Process.Start(psi) ?? throw new InvalidOperationException("dw: cannot run dw-exchange");
        var err = p.StandardError.ReadToEndAsync();
        if (input != null) p.StandardInput.Write(input);
        p.StandardInput.Close();
        var output = p.StandardOutput.ReadToEnd();
        p.WaitForExit();
        if (p.ExitCode != 0) throw new InvalidOperationException("dw-exchange: " + err.Result.Trim());
        return output;
    }

    static object? Plain(JsonElement e) => e.ValueKind switch
    {
        JsonValueKind.String => e.GetString(),
        JsonValueKind.Number => e.TryGetInt64(out var l) ? l : e.GetDouble(),
        JsonValueKind.True => true,
        JsonValueKind.False => false,
        JsonValueKind.Null or JsonValueKind.Undefined => null,
        _ => e.GetRawText(),
    };

    /// <summary>Exchange table <paramref name="name"/> as rows of column -> value.</summary>
    public static List<Dictionary<string, object?>> Read(string name)
    {
        using var doc = JsonDocument.Parse(Run(null, "read", name, "--format", "json"));
        var rows = new List<Dictionary<string, object?>>();
        foreach (var r in doc.RootElement.EnumerateArray())
        {
            var d = new Dictionary<string, object?>();
            foreach (var p in r.EnumerateObject()) d[p.Name] = Plain(p.Value);
            rows.Add(d);
        }
        return rows;
    }

    /// <summary>Write rows (dictionaries or plain objects) as exchange table <paramref name="name"/>.</summary>
    public static void Write<T>(string name, IEnumerable<T> rows) =>
        Run(JsonSerializer.Serialize(rows), "write", name, "--format", "json");

    public static void TempSave(string name, string? table = null)
    {
        if (table == null) Run(null, "temp-save", name); else Run(null, "temp-save", name, "--table", table);
    }

    public static void TempLoad(string table, string? name = null)
    {
        if (name == null) Run(null, "temp-load", table); else Run(null, "temp-load", table, "--name", name);
    }

    public static string Path(string name) => Run(null, "path", name).Trim();
}
