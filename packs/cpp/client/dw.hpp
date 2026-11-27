// dw.hpp - DataWibble pack shim for C++ (MIT). Header-only, C++17 standard library only.
//
// Tables move between notebook languages as Parquet files in the shared workspace
// (<workspace>/.dw/exchange/<name>.parquet) through the image's `dw-exchange` tool.
//
//   dw::Table t = dw::read("orders");      // t.columns, t.rows (cells as strings)
//   dw::write("totals", t);                // -> totals.parquet (types inferred)
//   dw::temp_save("totals");               // -> ~temp.totals (scoped token only)
//   dw::temp_load("orders");               // ~temp.orders -> orders.parquet
#pragma once
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <stdexcept>
#include <string>
#include <vector>

namespace dw {

struct Table {
    std::vector<std::string> columns;
    std::vector<std::vector<std::string>> rows;
    std::size_t col(const std::string &name) const {
        for (std::size_t i = 0; i < columns.size(); ++i) if (columns[i] == name) return i;
        throw std::out_of_range("no column " + name);
    }
};

namespace detail {
inline std::string checked(const std::string &name) {
    if (name.empty() || name.size() > 128) throw std::invalid_argument("dw: invalid table name");
    for (char c : name)
        if (!(std::isalnum(static_cast<unsigned char>(c)) || c == '_' || c == '.' || c == '-'))
            throw std::invalid_argument("dw: invalid table name: " + name);
    return "'" + name + "'";
}
inline std::vector<std::vector<std::string>> parse_csv(const std::string &text) {
    std::vector<std::vector<std::string>> out;
    std::vector<std::string> row;
    std::string cell;
    bool quoted = false, any = false;
    for (std::size_t i = 0; i < text.size(); ++i) {
        char c = text[i];
        if (quoted) {
            if (c == '"' && i + 1 < text.size() && text[i + 1] == '"') { cell += '"'; ++i; }
            else if (c == '"') quoted = false;
            else cell += c;
        } else if (c == '"') { quoted = true; any = true; }
        else if (c == ',') { row.push_back(cell); cell.clear(); any = true; }
        else if (c == '\n' || c == '\r') {
            if (c == '\r' && i + 1 < text.size() && text[i + 1] == '\n') ++i;
            if (any || !cell.empty()) { row.push_back(cell); out.push_back(row); }
            row.clear(); cell.clear(); any = false;
        } else { cell += c; any = true; }
    }
    if (any || !cell.empty()) { row.push_back(cell); out.push_back(row); }
    return out;
}
inline std::string quote(const std::string &s) {
    if (s.find_first_of(",\"\n\r") == std::string::npos) return s;
    std::string q = "\"";
    for (char c : s) { if (c == '"') q += '"'; q += c; }
    return q + "\"";
}
inline void run(const std::string &cmd) {
    std::fflush(nullptr);
    if (std::system(cmd.c_str()) != 0) throw std::runtime_error("dw-exchange failed: " + cmd);
}
}  // namespace detail

inline Table read(const std::string &name) {
    std::fflush(nullptr);
    FILE *p = popen(("dw-exchange read " + detail::checked(name) + " --format csv").c_str(), "r");
    if (!p) throw std::runtime_error("dw: cannot start dw-exchange");
    std::string text;
    char buf[8192];
    std::size_t n;
    while ((n = std::fread(buf, 1, sizeof buf, p)) > 0) text.append(buf, n);
    if (pclose(p) != 0) throw std::runtime_error("dw: could not read table " + name);
    auto rows = detail::parse_csv(text);
    Table t;
    if (!rows.empty()) { t.columns = rows.front(); rows.erase(rows.begin()); }
    t.rows = std::move(rows);
    return t;
}

inline void write(const std::string &name, const Table &t) {
    std::fflush(nullptr);
    FILE *p = popen(("dw-exchange write " + detail::checked(name) + " --format csv").c_str(), "w");
    if (!p) throw std::runtime_error("dw: cannot start dw-exchange");
    auto line = [&](const std::vector<std::string> &cells) {
        std::string s;
        for (std::size_t i = 0; i < cells.size(); ++i) { if (i) s += ','; s += detail::quote(cells[i]); }
        s += '\n';
        std::fwrite(s.data(), 1, s.size(), p);
    };
    line(t.columns);
    for (const auto &r : t.rows) line(r);
    if (pclose(p) != 0) throw std::runtime_error("dw: could not write table " + name);
}

inline void temp_save(const std::string &name, const std::string &table = "") {
    detail::run("dw-exchange temp-save " + detail::checked(name) +
                (table.empty() ? "" : " --table " + detail::checked(table)) + " >/dev/null");
}

inline void temp_load(const std::string &table, const std::string &name = "") {
    detail::run("dw-exchange temp-load " + detail::checked(table) +
                (name.empty() ? "" : " --name " + detail::checked(name)) + " >/dev/null");
}

}  // namespace dw
