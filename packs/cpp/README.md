# C++ pack (`cpp`)

g++ compiles and runs each cell as a complete program; cells do not share variables.

| | |
| --- | --- |
| Pack id | `cpp` |
| Image | `kernel-cpp:1.0.0` |
| Kernel | dwpack-kernel (this repo) compiling each cell with g++ -std=c++20 (kernelspec `cpp`) |
| Notebook magics | `%%cpp` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `/opt/dw/cpp/dw.hpp` (included automatically in cells) |

Why it looks like this: xeus-cling is unmaintained and very large; a compile-and-run kernel with Debian's g++ keeps full C++20.

## Use in a notebook

```
#include <dw.hpp>
auto t = dw::read("orders");   // t.columns, t.rows (strings)
dw::write("totals", t);
dw::temp_save("totals");
```

Header-only shim in /opt/dw/cpp; each cell is compiled with g++ -std=c++20 and run (statements are wrapped in main()).

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.cpp` | `g++ -std=c++20 -O2 -I/opt/dw/cpp -o /tmp/dwpack-run {file} && /tmp/dwpack-run` |
| `.cc` | `g++ -std=c++20 -O2 -I/opt/dw/cpp -o /tmp/dwpack-run {file} && /tmp/dwpack-run` |
| `.cxx` | `g++ -std=c++20 -O2 -I/opt/dw/cpp -o /tmp/dwpack-run {file} && /tmp/dwpack-run` |

## Build and test

```bash
bash scripts/build.sh cpp     # -> kernel-cpp:1.0.0
bash scripts/smoke.sh cpp     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh cpp    # -> dist/cpp-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
