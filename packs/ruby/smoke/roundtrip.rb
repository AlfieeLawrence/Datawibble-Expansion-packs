require "dw"
out = DW.read("smoke_in").map { |r| { "id" => r["id"], "name" => r["name"], "doubled" => r["value"] * 2.0 } }
DW.write("smoke_out", out)
DW.temp_save("smoke_out")
puts "roundtrip ok"
