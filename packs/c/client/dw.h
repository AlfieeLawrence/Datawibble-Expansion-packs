/* dw.h - DataWibble pack shim for C (MIT). Header-only, standard C only.
 *
 * Tables move between notebook languages as Parquet files in the shared
 * workspace (<workspace>/.dw/exchange/<name>.parquet). This header talks to
 * the `dw-exchange` tool that ships in the pack image, using CSV text:
 *
 *   FILE *in  = dw_read_csv("orders");   // header line first, then rows
 *   FILE *out = dw_write_csv("totals");  // write a header line, then rows
 *   dw_close(out);                       // 0 when the Parquet file was written
 *   dw_temp_save("totals", NULL);        // push to ~temp.totals (scoped token only)
 *   dw_temp_load("orders", NULL);        // pull ~temp.orders into the exchange
 */
#ifndef DW_PACK_H
#define DW_PACK_H

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static inline int dw__name_ok(const char *s) {
    if (!s || !*s || strlen(s) > 128) return 0;
    for (const char *p = s; *p; p++) {
        char c = *p;
        if (!((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '.' || c == '-'))
            return 0;
    }
    return 1;
}

static inline FILE *dw__open(const char *verb, const char *name, const char *mode) {
    char cmd[512];
    if (!dw__name_ok(name)) { fprintf(stderr, "dw: invalid table name\n"); return NULL; }
    snprintf(cmd, sizeof cmd, "dw-exchange %s '%s' --format csv", verb, name);
    fflush(NULL);
    return popen(cmd, mode);
}

/* CSV text of an exchange table (header first). Close with dw_close(). */
static inline FILE *dw_read_csv(const char *name) { return dw__open("read", name, "r"); }

/* Write CSV text (header first); dw_close() turns it into <name>.parquet. */
static inline FILE *dw_write_csv(const char *name) { return dw__open("write", name, "w"); }

/* Returns the exit status of dw-exchange (0 = ok). */
static inline int dw_close(FILE *f) {
    if (!f) return -1;
    int rc = pclose(f);
    return rc == 0 ? 0 : (rc > 255 ? rc >> 8 : rc);
}

static inline int dw__run(const char *verb, const char *a, const char *flag, const char *b) {
    char cmd[640];
    if (!dw__name_ok(a) || (b && !dw__name_ok(b))) { fprintf(stderr, "dw: invalid table name\n"); return -1; }
    if (b) snprintf(cmd, sizeof cmd, "dw-exchange %s '%s' %s '%s' >/dev/null", verb, a, flag, b);
    else snprintf(cmd, sizeof cmd, "dw-exchange %s '%s' >/dev/null", verb, a);
    fflush(NULL);
    return system(cmd);
}

/* Push exchange table `name` to ~temp.<table> (table defaults to name). */
static inline int dw_temp_save(const char *name, const char *table) { return dw__run("temp-save", name, "--table", table); }

/* Pull ~temp.<table> into exchange table `name` (defaults to table). */
static inline int dw_temp_load(const char *table, const char *name) { return dw__run("temp-load", table, "--name", name); }

/* Split one CSV line in place (handles "quoted, fields" and ""). Returns field count. */
static inline int dw_csv_split(char *line, char **fields, int max) {
    int n = 0;
    char *r = line, *w;
    size_t len = strlen(line);
    while (len && (line[len - 1] == '\n' || line[len - 1] == '\r')) line[--len] = '\0';
    while (n < max) {
        w = r;
        fields[n++] = w;
        if (*r == '"') {
            r++;
            while (*r) {
                if (*r == '"' && r[1] == '"') { *w++ = '"'; r += 2; }
                else if (*r == '"') { r++; break; }
                else *w++ = *r++;
            }
        }
        while (*r && *r != ',') *w++ = *r++;
        if (*r == ',') { *w = '\0'; r++; continue; }
        *w = '\0';
        break;
    }
    return n;
}

#endif
