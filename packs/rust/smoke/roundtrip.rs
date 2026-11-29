:dep dw = { path = "/opt/dw/rust/dw" }
let t: dw::Table = dw::read("smoke_in").unwrap();
let (i, n, v): (usize, usize, usize) = (t.col("id").unwrap(), t.col("name").unwrap(), t.col("value").unwrap());
let mut out: dw::Table = dw::Table::new(&["id", "name", "doubled"]);
for r in &t.rows {
    let d: f64 = r[v].parse::<f64>().unwrap() * 2.0;
    out.push([r[i].clone(), r[n].clone(), format!("{:.1}", d)]);
}
dw::write("smoke_out", &out).unwrap();
dw::temp_save("smoke_out", None).unwrap();
println!("roundtrip ok");
