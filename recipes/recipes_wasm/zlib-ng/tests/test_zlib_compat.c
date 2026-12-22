#include <stdio.h>
#include <string.h>
#include <zlib.h>

int main(void) {
    const char *data = "zlib-ng compat test: hello hello hello hello hello";
    uLong len = (uLong)strlen(data) + 1;
    unsigned char comp[1024], out[1024];
    uLongf comp_len = sizeof comp, out_len = sizeof out;

    if (strstr(zlibVersion(), "zlib-ng") == NULL) {
        printf("unexpected zlibVersion: %s\n", zlibVersion());
        return 1;
    }
    if (compress(comp, &comp_len, (const Bytef *)data, len) != Z_OK) return 1;
    if (uncompress(out, &out_len, comp, comp_len) != Z_OK) return 1;
    if (out_len != len || memcmp(out, data, len) != 0) return 1;

    /* gzFile functions must be present: libxml2-static uses them. */
    gzFile f = gzopen("test.gz", "wb");
    if (!f || gzputs(f, data) < 0 || gzclose(f) != Z_OK) return 1;
    char buf[256] = {0};
    f = gzopen("test.gz", "rb");
    if (!f || gzgets(f, buf, sizeof buf) == NULL || gzclose(f) != Z_OK) return 1;
    if (strcmp(buf, data) != 0) return 1;

    printf("zlib-ng compat OK (%s)\n", zlibVersion());
    return 0;
}
