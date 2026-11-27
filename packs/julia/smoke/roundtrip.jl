using DW
rows = DW.read("smoke_in")
out = [Dict("id" => r["id"], "name" => r["name"], "doubled" => r["value"] * 2.0) for r in rows]
DW.write("smoke_out", out; columns=["id", "name", "doubled"])
DW.temp_save("smoke_out")
println("roundtrip ok")
