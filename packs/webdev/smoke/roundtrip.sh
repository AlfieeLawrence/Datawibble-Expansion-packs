# Node reads the table, PHP doubles the values, Node writes the result.
cat > /tmp/double.php <<'PHP'
<?php
$rows = json_decode(stream_get_contents(STDIN), true);
foreach ($rows as &$r) { $r['doubled'] = $r['value'] * 2.0; unset($r['value']); }
echo json_encode($rows, JSON_PRESERVE_ZERO_FRACTION);
PHP
node -e 'process.stdout.write(JSON.stringify(require("dw").read("smoke_in")))' \
  | php /tmp/double.php \
  | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const dw=require("dw");dw.write("smoke_out",JSON.parse(s));dw.tempSave("smoke_out");})'
echo "roundtrip ok"
