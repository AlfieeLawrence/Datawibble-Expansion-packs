// dw - DataWibble pack shim for Node.js (MIT). No dependencies.
//
// Tables move between notebook languages as Parquet files in the shared workspace
// (<workspace>/.dw/exchange/<name>.parquet) through the image's `dw-exchange` tool.
//
//   const dw = require("dw");
//   const rows = dw.read("orders");     // array of plain objects
//   dw.write("totals", rows);           // -> totals.parquet
//   dw.tempSave("totals");              // -> ~temp.totals (scoped token only)
//   dw.tempLoad("orders");              // ~temp.orders -> orders.parquet
"use strict";
const { execFileSync } = require("node:child_process");

function run(args, input) {
  try {
    return execFileSync("dw-exchange", args, {
      input: input === undefined ? "" : input,
      encoding: "utf8",
      maxBuffer: 1 << 30,
      stdio: ["pipe", "pipe", "pipe"],
    });
  } catch (err) {
    const detail = (err.stderr || err.message || "").toString().trim();
    throw new Error(detail || "dw-exchange failed");
  }
}

function read(name) {
  return JSON.parse(run(["read", String(name), "--format", "json"]) || "[]");
}

function write(name, rows) {
  run(["write", String(name), "--format", "json"], JSON.stringify(Array.from(rows)));
}

function tempSave(name, table) {
  run(["temp-save", String(name), ...(table ? ["--table", String(table)] : [])]);
}

function tempLoad(table, name) {
  run(["temp-load", String(table), ...(name ? ["--name", String(name)] : [])]);
}

function path(name) {
  return run(["path", String(name)]).trim();
}

function list() {
  return run(["list"]).split("\n").filter(Boolean);
}

module.exports = { read, write, tempSave, tempLoad, path, list };
