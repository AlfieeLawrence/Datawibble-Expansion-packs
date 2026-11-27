// DW.swift - DataWibble pack shim for Swift (MIT). Prepended to every cell.
//
// Tables move between notebook languages as Parquet files in the shared workspace
// (<workspace>/.dw/exchange/<name>.parquet) through the image's `dw-exchange` tool.
//
//   let rows = try DW.read("orders")      // [[String: Any]]
//   try DW.write("totals", rows)          // -> totals.parquet
//   try DW.tempSave("totals")             // -> ~temp.totals (scoped token only)
//   try DW.tempLoad("orders")             // ~temp.orders -> orders.parquet
import Foundation

enum DW {
    struct Failure: Error, CustomStringConvertible { let description: String }

    @discardableResult
    static func run(_ args: [String], input: Data? = nil) throws -> Data {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/local/bin/dw-exchange")
        p.arguments = args
        let out = Pipe(), err = Pipe(), inp = Pipe()
        p.standardOutput = out
        p.standardError = err
        p.standardInput = inp
        try p.run()
        if let input { inp.fileHandleForWriting.write(input) }
        try inp.fileHandleForWriting.close()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        let errData = err.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        if p.terminationStatus != 0 {
            throw Failure(description: String(decoding: errData, as: UTF8.self))
        }
        return data
    }

    static func read(_ name: String) throws -> [[String: Any]] {
        let data = try run(["read", name, "--format", "json"])
        return (try JSONSerialization.jsonObject(with: data) as? [[String: Any]]) ?? []
    }

    static func write(_ name: String, _ rows: [[String: Any]]) throws {
        try run(["write", name, "--format", "json"], input: try JSONSerialization.data(withJSONObject: rows))
    }

    static func tempSave(_ name: String, table: String? = nil) throws {
        try run(["temp-save", name] + (table.map { ["--table", $0] } ?? []))
    }

    static func tempLoad(_ table: String, name: String? = nil) throws {
        try run(["temp-load", table] + (name.map { ["--name", $0] } ?? []))
    }

    static func number(_ value: Any?) -> Double? {
        if let d = value as? Double { return d }
        if let n = value as? NSNumber { return n.doubleValue }
        if let s = value as? String { return Double(s) }
        return nil
    }
}
