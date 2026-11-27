## -*- texinfo -*-
## @deftypefn {} {} dw_temp_save (@var{name}, @var{table})
## Push exchange table @var{name} to ~temp (as @var{table}, default the same name).
## @end deftypefn
function dw_temp_save (name, table)
  args = {"temp-save", name};
  if (nargin > 1) args = [args, {"--table", table}]; endif
  dw_exchange_ (args);
endfunction
