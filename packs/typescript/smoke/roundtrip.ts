import * as dw from "dw";

interface InRow { id: number; name: string; value: number }
const out = dw.read<InRow & Record<string, unknown>>("smoke_in").map((r) => ({ id: r.id, name: r.name, doubled: r.value * 2 }));
dw.write("smoke_out", out);
dw.tempSave("smoke_out");
console.log("roundtrip ok");
