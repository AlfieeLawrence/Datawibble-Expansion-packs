//! DataWibble pack shim for Rust (MIT). Standard library only, so it builds offline.
//!
//! Tables move between notebook languages as Parquet files in the shared workspace
//! (`<workspace>/.dw/exchange/<name>.parquet`) through the image's `dw-exchange` tool.
//!
//! ```ignore
//! :dep dw = { path = "/opt/dw/rust/dw" }
//! let t = dw::read("orders")?;          // t.columns, t.rows (cells as strings)
//! dw::write("totals", &t)?;             // column types are inferred
//! dw::temp_save("totals", None)?;       // -> ~temp.totals (scoped token only)
//! ```
use std::io::Write;
use std::process::{Command, Stdio};

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Table {
    pub columns: Vec<String>,
    pub rows: Vec<Vec<String>>,
}

impl Table {
    pub fn new(columns: &[&str]) -> Self {
        Table { columns: columns.iter().map(|c| c.to_string()).collect(), rows: Vec::new() }
    }
    pub fn push<I: IntoIterator<Item = S>, S: ToString>(&mut self, row: I) {
        self.rows.push(row.into_iter().map(|c| c.to_string()).collect());
    }
    pub fn col(&self, name: &str) -> Option<usize> {
        self.columns.iter().position(|c| c == name)
    }
}

#[derive(Debug)]
pub struct Error(pub String);
impl std::fmt::Display for Error {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result { f.write_str(&self.0) }
}
impl std::error::Error for Error {}
pub type Result<T> = std::result::Result<T, Error>;

fn run(input: Option<&str>, args: &[&str]) -> Result<String> {
    let mut child = Command::new("dw-exchange")
        .args(args)
        .stdin(if input.is_some() { Stdio::piped() } else { Stdio::null() })
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .map_err(|e| Error(format!("dw: cannot run dw-exchange: {e}")))?;
    if let Some(text) = input {
        let mut stdin = child.stdin.take().expect("stdin");
        stdin.write_all(text.as_bytes()).map_err(|e| Error(e.to_string()))?;
    }
    let out = child.wait_with_output().map_err(|e| Error(e.to_string()))?;
    if !out.status.success() {
        return Err(Error(format!("dw-exchange: {}", String::from_utf8_lossy(&out.stderr).trim())));
    }
    Ok(String::from_utf8_lossy(&out.stdout).into_owned())
}

/// Parse CSV text (RFC 4180 quoting) into rows of cells.
pub fn parse_csv(text: &str) -> Vec<Vec<String>> {
    let mut rows = Vec::new();
    let mut row = Vec::new();
    let mut cell = String::new();
    let (mut quoted, mut any) = (false, false);
    let mut chars = text.chars().peekable();
    while let Some(c) = chars.next() {
        if quoted {
            match c {
                '"' if chars.peek() == Some(&'"') => { cell.push('"'); chars.next(); }
                '"' => quoted = false,
                _ => cell.push(c),
            }
        } else {
            match c {
                '"' => { quoted = true; any = true; }
                ',' => { row.push(std::mem::take(&mut cell)); any = true; }
                '\r' | '\n' => {
                    if c == '\r' && chars.peek() == Some(&'\n') { chars.next(); }
                    if any || !cell.is_empty() { row.push(std::mem::take(&mut cell)); rows.push(std::mem::take(&mut row)); }
                    row.clear(); cell.clear(); any = false;
                }
                _ => { cell.push(c); any = true; }
            }
        }
    }
    if any || !cell.is_empty() { row.push(cell); rows.push(row); }
    rows
}

fn quote(s: &str) -> String {
    if s.contains([',', '"', '\n', '\r']) { format!("\"{}\"", s.replace('"', "\"\"")) } else { s.to_string() }
}

/// Exchange table `name`.
pub fn read(name: &str) -> Result<Table> {
    let mut rows = parse_csv(&run(None, &["read", name, "--format", "csv"])?);
    if rows.is_empty() { return Ok(Table::default()); }
    let columns = rows.remove(0);
    Ok(Table { columns, rows })
}

/// Write `t` as exchange table `name` (Parquet).
pub fn write(name: &str, t: &Table) -> Result<()> {
    let mut csv = t.columns.iter().map(|c| quote(c)).collect::<Vec<_>>().join(",");
    csv.push('\n');
    for r in &t.rows {
        csv.push_str(&r.iter().map(|c| quote(c)).collect::<Vec<_>>().join(","));
        csv.push('\n');
    }
    run(Some(&csv), &["write", name, "--format", "csv"]).map(|_| ())
}

/// Push exchange table `name` to ~temp as `table` (None = same name).
pub fn temp_save(name: &str, table: Option<&str>) -> Result<()> {
    match table {
        Some(t) => run(None, &["temp-save", name, "--table", t]),
        None => run(None, &["temp-save", name]),
    }.map(|_| ())
}

/// Pull ~temp.`table` into exchange table `name` (None = same name).
pub fn temp_load(table: &str, name: Option<&str>) -> Result<()> {
    match name {
        Some(n) => run(None, &["temp-load", table, "--name", n]),
        None => run(None, &["temp-load", table]),
    }.map(|_| ())
}

/// Parquet path of exchange table `name`.
pub fn path(name: &str) -> Result<String> {
    Ok(run(None, &["path", name])?.trim().to_string())
}

#[cfg(test)]
mod tests {
    #[test]
    fn csv() {
        let r = super::parse_csv("a,b\n1,\"x,\"\"y\"\"\"\n");
        assert_eq!(r, vec![vec!["a", "b"], vec!["1", "x,\"y\""]]);
    }
}
