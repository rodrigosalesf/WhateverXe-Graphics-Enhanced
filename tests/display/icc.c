#include "icc.h"
#include <stdio.h>

int main(int argc, char **argv) {
    if (argc != 3)
        return 2;
    FILE *file = fopen(argv[1], "rb");
    if (!file)
        return 2;
    uint8_t bytes[4096];
    size_t size = fread(bytes, 1, sizeof(bytes), file);
    if (ferror(file) || !feof(file)) {
        fclose(file);
        return 2;
    }
    fclose(file);
    bool expected = strcmp(argv[2], "valid") == 0;
    if (wxgeDisplayICC(bytes, size) != expected) {
        fprintf(stderr, "Unexpected ICC acceptance result for %s\n", argv[1]);
        return 1;
    }
    return 0;
}
