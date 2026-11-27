<?php
$out = [];
foreach (DW::read('smoke_in') as $r) {
    $out[] = ['id' => $r['id'], 'name' => $r['name'], 'doubled' => $r['value'] * 2.0];
}
DW::write('smoke_out', $out);
DW::tempSave('smoke_out');
echo "roundtrip ok\n";
