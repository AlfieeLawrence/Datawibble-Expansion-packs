import (
	"fmt"

	"dwpack.dev/dw"
)

%%
rows, err := dw.Read("smoke_in")
if err != nil {
	panic(err)
}
out := make([]map[string]any, 0, len(rows))
for _, r := range rows {
	out = append(out, map[string]any{"id": r["id"], "name": r["name"], "doubled": r["value"].(float64) * 2})
}
if err := dw.Write("smoke_out", out); err != nil {
	panic(err)
}
if err := dw.TempSave("smoke_out", ""); err != nil {
	panic(err)
}
fmt.Println("roundtrip ok")
