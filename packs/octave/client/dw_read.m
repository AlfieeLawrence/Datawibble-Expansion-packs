## -*- texinfo -*-
## @deftypefn {} {@var{rows} =} dw_read (@var{name})
## Read DataWibble exchange table @var{name} (Parquet in the shared workspace)
## as a struct array, one element per row. Part of the dw pack shim (MIT).
## @end deftypefn
function rows = dw_read (name)
  tmp = [tempname() ".json"];
  cleanup = onCleanup (@() unlink_quiet (tmp));
  dw_exchange_ ({"read", name, "--format", "json", "--output", tmp});
  rows = jsondecode (fileread (tmp));
endfunction

function unlink_quiet (f)
  if (exist (f, "file"))
    unlink (f);
  endif
endfunction
