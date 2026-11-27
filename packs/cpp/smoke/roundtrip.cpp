#include <dw.hpp>
#include <iostream>
#include <sstream>

int main() {
    dw::Table in = dw::read("smoke_in");
    dw::Table out;
    out.columns = {"id", "name", "doubled"};
    for (const auto &r : in.rows) {
        std::ostringstream v;
        v.precision(17);
        v << std::stod(r[in.col("value")]) * 2.0;
        out.rows.push_back({r[in.col("id")], r[in.col("name")], v.str()});
    }
    dw::write("smoke_out", out);
    dw::temp_save("smoke_out");
    std::cout << "roundtrip ok" << std::endl;
}
