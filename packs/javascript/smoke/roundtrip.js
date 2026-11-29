const dw = require("dw");
const out = dw.read("smoke_in").map((r) => ({
  id: r.id,
  name: r.name,
  doubled: Number(r.value) * 2,
}));
dw.write("smoke_out", out);
dw.tempSave("smoke_out");
console.log("roundtrip ok");
