# dw.R - DataWibble pack shim for R (MIT). Loaded by Rprofile.site into the "dw" environment.
#
# Tables move between notebook languages as Parquet files in the shared workspace
# (<workspace>/.dw/exchange/<name>.parquet) through the image's `dw-exchange` tool.
#
#   df <- dw_read("orders")        # data.frame
#   dw_write("totals", df)         # -> totals.parquet
#   dw_temp_save("totals")         # -> ~temp.totals (scoped token only)
#   dw_temp_load("orders")         # ~temp.orders -> orders.parquet

.dw_check <- function(name) {
  if (!is.character(name) || length(name) != 1L || !grepl("^[A-Za-z_][A-Za-z0-9_.-]{0,127}$", name))
    stop("dw: invalid table name: ", name, call. = FALSE)
  name
}

.dw_run <- function(args) {
  err <- tempfile()
  on.exit(unlink(err), add = TRUE)
  out <- suppressWarnings(system2("dw-exchange", shQuote(args), stdout = TRUE, stderr = err))
  status <- attr(out, "status")
  if (!is.null(status) && status != 0L)
    stop("dw-exchange: ", paste(readLines(err, warn = FALSE), collapse = "\n"), call. = FALSE)
  out
}

dw_read <- function(name) {
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp), add = TRUE)
  .dw_run(c("read", .dw_check(name), "--format", "csv", "--output", tmp))
  utils::read.csv(tmp, stringsAsFactors = FALSE, check.names = FALSE)
}

dw_write <- function(name, df) {
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp), add = TRUE)
  utils::write.csv(as.data.frame(df), tmp, row.names = FALSE, na = "")
  invisible(.dw_run(c("write", .dw_check(name), "--format", "csv", "--input", tmp)))
}

dw_temp_save <- function(name, table = NULL) {
  invisible(.dw_run(c("temp-save", .dw_check(name), if (!is.null(table)) c("--table", .dw_check(table)))))
}

dw_temp_load <- function(table, name = NULL) {
  invisible(.dw_run(c("temp-load", .dw_check(table), if (!is.null(name)) c("--name", .dw_check(name)))))
}

dw_path <- function(name) .dw_run(c("path", .dw_check(name)))
