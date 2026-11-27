## -*- texinfo -*-
## @deftypefn {} {} dw_write (@var{name}, @var{rows})
## Write @var{rows} (a struct array, or a struct of equal-length column vectors)
## as DataWibble exchange table @var{name}. Part of the dw pack shim (MIT).
## @end deftypefn
function dw_write (name, rows)
  if (isstruct (rows) && isscalar (rows))
    f = fieldnames (rows);
    lens = cellfun (@(k) numel (rows.(k)), f);
    if (any (lens > 1))
      cols = rows;
      rows = struct ();
      for i = 1:max (lens)
        for j = 1:numel (f)
          v = cols.(f{j});
          if (iscell (v)) rows(i).(f{j}) = v{i}; else rows(i).(f{j}) = v(i); endif
        endfor
      endfor
    endif
  endif
  tmp = [tempname() ".json"];
  fid = fopen (tmp, "w");
  fputs (fid, jsonencode (rows(:)', "ConvertInfAndNaN", true));
  fclose (fid);
  unwind_protect
    dw_exchange_ ({"write", name, "--format", "json", "--input", tmp});
  unwind_protect_cleanup
    unlink (tmp);
  end_unwind_protect
endfunction
