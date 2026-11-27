var out: [[String: Any]] = []
for r in try DW.read("smoke_in") {
    out.append(["id": r["id"]!, "name": r["name"]!, "doubled": (DW.number(r["value"]) ?? 0) * 2])
}
try DW.write("smoke_out", out)
try DW.tempSave("smoke_out")
print("roundtrip ok")
