rows = dw_read("smoke_in");
out = struct("id", {}, "name", {}, "doubled", {});
for i = 1:numel(rows)
  out(i).id = rows(i).id;
  out(i).name = rows(i).name;
  out(i).doubled = rows(i).value * 2;
endfor
dw_write("smoke_out", out);
dw_temp_save("smoke_out");
disp("roundtrip ok")
