## Internal: run dw-exchange with shell-quoted arguments; error on failure.
function out = dw_exchange_ (args)
  for i = 1:numel (args)
    if (! ischar (args{i}) || any (args{i} == "'"))
      error ("dw: invalid argument");
    endif
  endfor
  cmd = ["dw-exchange", sprintf(" '%s'", args{:}), " 2>&1"];
  [status, out] = system (cmd);
  if (status != 0)
    error ("dw-exchange: %s", strtrim (out));
  endif
endfunction
