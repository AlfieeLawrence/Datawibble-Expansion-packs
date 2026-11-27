// Dw.java - DataWibble pack shim for Java and Scala (MIT). JDK standard library only.
//
// Tables move between notebook languages as Parquet files in the shared workspace
// (<workspace>/.dw/exchange/<name>.parquet) through the image's dw-exchange tool.
//
//   import dwpack.Dw;
//   List<Map<String, String>> rows = Dw.read("orders");   // cells as strings
//   Dw.write("totals", rows);                              // -> totals.parquet (types inferred)
//   Dw.tempSave("totals", null);                           // -> ~temp.totals (scoped token only)
//   Dw.tempLoad("orders", null);                           // ~temp.orders -> orders.parquet
package dwpack;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public final class Dw {
    private Dw() {}

    public static final class DwException extends RuntimeException {
        public DwException(String message) { super(message); }
    }

    static String run(String input, String... args) {
        List<String> cmd = new ArrayList<>();
        cmd.add("dw-exchange");
        cmd.addAll(Arrays.asList(args));
        try {
            Process p = new ProcessBuilder(cmd).start();
            ByteArrayOutputStream err = new ByteArrayOutputStream();
            Thread errPump = new Thread(() -> pump(p.getErrorStream(), err));
            errPump.start();
            try (OutputStream in = p.getOutputStream()) {
                if (input != null) in.write(input.getBytes(StandardCharsets.UTF_8));
            }
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            pump(p.getInputStream(), out);
            int rc = p.waitFor();
            errPump.join();
            if (rc != 0) throw new DwException("dw-exchange: " + err.toString(StandardCharsets.UTF_8).trim());
            return out.toString(StandardCharsets.UTF_8);
        } catch (IOException e) {
            throw new DwException("dw: cannot run dw-exchange: " + e.getMessage());
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new DwException("dw: interrupted");
        }
    }

    private static void pump(InputStream in, OutputStream out) {
        try (in) { in.transferTo(out); } catch (IOException ignored) { }
    }

    /** Parse CSV text (RFC 4180 quoting) into rows of cells. */
    public static List<List<String>> parseCsv(String text) {
        List<List<String>> rows = new ArrayList<>();
        List<String> row = new ArrayList<>();
        StringBuilder cell = new StringBuilder();
        boolean quoted = false, any = false;
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            if (quoted) {
                if (c == '"' && i + 1 < text.length() && text.charAt(i + 1) == '"') { cell.append('"'); i++; }
                else if (c == '"') quoted = false;
                else cell.append(c);
            } else if (c == '"') { quoted = true; any = true; }
            else if (c == ',') { row.add(cell.toString()); cell.setLength(0); any = true; }
            else if (c == '\n' || c == '\r') {
                if (c == '\r' && i + 1 < text.length() && text.charAt(i + 1) == '\n') i++;
                if (any || cell.length() > 0) { row.add(cell.toString()); rows.add(row); }
                row = new ArrayList<>(); cell.setLength(0); any = false;
            } else { cell.append(c); any = true; }
        }
        if (any || cell.length() > 0) { row.add(cell.toString()); rows.add(row); }
        return rows;
    }

    private static String quote(Object v) {
        String s = v == null ? "" : String.valueOf(v);
        if (s.indexOf(',') < 0 && s.indexOf('"') < 0 && s.indexOf('\n') < 0 && s.indexOf('\r') < 0) return s;
        return '"' + s.replace("\"", "\"\"") + '"';
    }

    /** Exchange table {@code name} as rows of column -> cell text. */
    public static List<Map<String, String>> read(String name) {
        List<List<String>> rows = parseCsv(run(null, "read", name, "--format", "csv"));
        List<Map<String, String>> out = new ArrayList<>();
        if (rows.isEmpty()) return out;
        List<String> header = rows.get(0);
        for (List<String> r : rows.subList(1, rows.size())) {
            Map<String, String> m = new LinkedHashMap<>();
            for (int i = 0; i < header.size(); i++) m.put(header.get(i), i < r.size() ? r.get(i) : "");
            out.add(m);
        }
        return out;
    }

    /** Write rows (same keys, in order) as exchange table {@code name}; column types are inferred. */
    public static void write(String name, List<? extends Map<String, ?>> rows) {
        if (rows.isEmpty()) throw new DwException("dw: no rows to write");
        List<String> cols = new ArrayList<>(rows.get(0).keySet());
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < cols.size(); i++) sb.append(i == 0 ? "" : ",").append(quote(cols.get(i)));
        sb.append('\n');
        for (Map<String, ?> r : rows) {
            for (int i = 0; i < cols.size(); i++) sb.append(i == 0 ? "" : ",").append(quote(r.get(cols.get(i))));
            sb.append('\n');
        }
        run(sb.toString(), "write", name, "--format", "csv");
    }

    /** Push exchange table {@code name} to ~temp as {@code table} (null = same name). */
    public static void tempSave(String name, String table) {
        if (table == null) run(null, "temp-save", name); else run(null, "temp-save", name, "--table", table);
    }

    /** Pull ~temp.{@code table} into exchange table {@code name} (null = same name). */
    public static void tempLoad(String table, String name) {
        if (name == null) run(null, "temp-load", table); else run(null, "temp-load", table, "--name", name);
    }

    public static String path(String name) { return run(null, "path", name).trim(); }
}
