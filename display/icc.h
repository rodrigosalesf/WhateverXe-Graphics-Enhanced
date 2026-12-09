#ifndef WXGE_DISPLAY_ICC_H
#define WXGE_DISPLAY_ICC_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

enum { WXGEICCMaxSize = 4 * 1024 * 1024 };

static inline uint32_t iccWord(const uint8_t *p) {
    return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3];
}

// Admit characterization for a matrix/TRC display profile only. ColorSync
// also verifies the complete file before it can be assigned to the display.
static inline bool wxgeDisplayICC(const uint8_t *bytes, size_t size) {
    if (size < 132 || size > WXGEICCMaxSize || iccWord(bytes) != size ||
        (bytes[8] != 2 && bytes[8] != 4) ||
        memcmp(bytes + 12, "mntrRGB XYZ ", 12) != 0 ||
        memcmp(bytes + 36, "acsp", 4) != 0)
        return false;

    const uint32_t count = iccWord(bytes + 128);
    if (count > (size - 132) / 12)
        return false;

    const size_t tableEnd = 132 + (size_t)count * 12;
    static const char required[][5] = {
        "rXYZ", "gXYZ", "bXYZ", "wtpt", "rTRC", "gTRC", "bTRC",
    };
    unsigned present = 0;
    for (uint32_t i = 0; i < count; ++i) {
        const uint8_t *tag = bytes + 132 + (size_t)i * 12;
        const uint32_t offset = iccWord(tag + 4);
        const uint32_t length = iccWord(tag + 8);
        if (offset < tableEnd || offset > size || offset % 4 ||
            length < 8 || length > size - offset ||
            memcmp(tag, "vcgt", 4) == 0 || memcmp(tag, "MS00", 4) == 0 ||
            memcmp(tag, "A2B", 3) == 0 || memcmp(tag, "B2A", 3) == 0 ||
            memcmp(tag, "D2B", 3) == 0 || memcmp(tag, "B2D", 3) == 0)
            return false;

        for (unsigned j = 0; j < sizeof(required) / sizeof(required[0]); ++j) {
            if (memcmp(tag, required[j], 4) != 0)
                continue;
            if (present & (1u << j))
                return false;
            const uint8_t *value = bytes + offset;
            if (j < 4) {
                if (length != 20 || memcmp(value, "XYZ ", 4) != 0)
                    return false;
            } else if (length < 12 ||
                       (memcmp(value, "curv", 4) != 0 && memcmp(value, "para", 4) != 0)) {
                return false;
            }
            present |= 1u << j;
        }
    }
    return present == (1u << (sizeof(required) / sizeof(required[0]))) - 1;
}

#endif
