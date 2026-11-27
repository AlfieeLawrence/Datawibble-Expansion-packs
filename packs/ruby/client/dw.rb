# dw.rb - DataWibble pack shim for Ruby (MIT). On RUBYLIB in the pack image.
#
# Tables move between notebook languages as Parquet files in the shared workspace
# (<workspace>/.dw/exchange/<name>.parquet) through the image's `dw-exchange` tool.
#
#   require "dw"
#   rows = DW.read("orders")      # array of hashes (string keys)
#   DW.write("totals", rows)      # -> totals.parquet
#   DW.temp_save("totals")        # -> ~temp.totals (scoped token only)
#   DW.temp_load("orders")        # ~temp.orders -> orders.parquet
require "json"
require "open3"

module DW
  class Error < StandardError; end

  module_function

  def run(*args, input: nil)
    out, err, status = Open3.capture3("dw-exchange", *args.map(&:to_s), stdin_data: input.to_s)
    raise Error, (err.strip.empty? ? "dw-exchange failed" : err.strip) unless status.success?
    out
  end

  def read(name)
    JSON.parse(run("read", name, "--format", "json"))
  end

  def write(name, rows)
    run("write", name, "--format", "json", input: JSON.generate(rows.to_a))
    nil
  end

  def temp_save(name, table = nil)
    run("temp-save", name, *(table ? ["--table", table] : []))
    nil
  end

  def temp_load(table, name = nil)
    run("temp-load", table, *(name ? ["--name", name] : []))
    nil
  end

  def path(name)
    run("path", name).strip
  end
end
