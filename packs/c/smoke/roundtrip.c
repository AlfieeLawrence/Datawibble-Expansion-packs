#include <dw.h>

int main(void) {
    char line[1024];
    char *f[8];
    FILE *in = dw_read_csv("smoke_in");
    FILE *out = dw_write_csv("smoke_out");
    if (!in || !out) return 1;
    fprintf(out, "id,name,doubled\n");
    if (!fgets(line, sizeof line, in)) return 1; /* header */
    while (fgets(line, sizeof line, in)) {
        if (dw_csv_split(line, f, 8) < 3) continue;
        fprintf(out, "%s,%s,%.17g\n", f[0], f[1], atof(f[2]) * 2.0);
    }
    if (dw_close(in) != 0 || dw_close(out) != 0) return 1;
    if (dw_temp_save("smoke_out", NULL) != 0) return 1;
    printf("roundtrip ok\n");
    return 0;
}
