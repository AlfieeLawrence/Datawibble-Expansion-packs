## -*- texinfo -*-
## @deftypefn {} {} dw_temp_load (@var{table}, @var{name})
## Pull ~temp.@var{table} into exchange table @var{name} (default the same name).
## @end deftypefn
function dw_temp_load (table, name)
  args = {"temp-load", table};
  if (nargin > 1) args = [args, {"--name", name}]; endif
  dw_exchange_ (args);
endfunction
