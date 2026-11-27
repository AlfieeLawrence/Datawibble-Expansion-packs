#load "/opt/dw/dotnet/Dw.csx"
var input = Dw.Read("smoke_in");
var output = input.Select(r => new Dictionary<string, object?>
{
    ["id"] = r["id"],
    ["name"] = r["name"],
    ["doubled"] = Convert.ToDouble(r["value"]) * 2,
}).ToList();
Dw.Write("smoke_out", output);
Dw.TempSave("smoke_out");
Console.WriteLine("roundtrip ok");
