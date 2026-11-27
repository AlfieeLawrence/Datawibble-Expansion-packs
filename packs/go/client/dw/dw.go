// Package dw is the DataWibble pack shim for Go (MIT). Standard library only.
//
// Tables move between notebook languages as Parquet files in the shared workspace
// (<workspace>/.dw/exchange/<name>.parquet) through the image's dw-exchange tool.
//
//	rows, err := dw.Read("orders")      // []map[string]any (numbers are float64)
//	err = dw.Write("totals", rows)      // -> totals.parquet
//	err = dw.TempSave("totals", "")     // -> ~temp.totals (scoped token only)
//	err = dw.TempLoad("orders", "")     // ~temp.orders -> orders.parquet
package dw

import (
	"bytes"
	"encoding/json"
	"fmt"
	"os/exec"
	"strings"
)

func run(input []byte, args ...string) ([]byte, error) {
	cmd := exec.Command("dw-exchange", args...)
	var out, errb bytes.Buffer
	cmd.Stdout, cmd.Stderr = &out, &errb
	if input != nil {
		cmd.Stdin = bytes.NewReader(input)
	}
	if err := cmd.Run(); err != nil {
		msg := strings.TrimSpace(errb.String())
		if msg == "" {
			msg = err.Error()
		}
		return nil, fmt.Errorf("dw-exchange: %s", msg)
	}
	return out.Bytes(), nil
}

// Read returns exchange table name as a slice of rows.
func Read(name string) ([]map[string]any, error) {
	data, err := run(nil, "read", name, "--format", "json")
	if err != nil {
		return nil, err
	}
	var rows []map[string]any
	if err := json.Unmarshal(data, &rows); err != nil {
		return nil, err
	}
	return rows, nil
}

// Write stores rows as exchange table name (Parquet).
func Write(name string, rows []map[string]any) error {
	data, err := json.Marshal(rows)
	if err != nil {
		return err
	}
	_, err = run(data, "write", name, "--format", "json")
	return err
}

// TempSave pushes exchange table name to ~temp (as table, or name when table is "").
func TempSave(name, table string) error {
	args := []string{"temp-save", name}
	if table != "" {
		args = append(args, "--table", table)
	}
	_, err := run(nil, args...)
	return err
}

// TempLoad pulls ~temp.<table> into exchange table name (or table when name is "").
func TempLoad(table, name string) error {
	args := []string{"temp-load", table}
	if name != "" {
		args = append(args, "--name", name)
	}
	_, err := run(nil, args...)
	return err
}

// Path returns the Parquet file path of exchange table name.
func Path(name string) (string, error) {
	out, err := run(nil, "path", name)
	return strings.TrimSpace(string(out)), err
}
