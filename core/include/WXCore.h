#ifndef WX_CORE_H
#define WX_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define WX_SCHEMA_VERSION 1
#define WXUnsupportedArchitecture 1u
#define WXUnsupportedOS 2u
#define WXUnknownGPU 4u
#define WXUnknownWex 8u
#define WXUnknownLilu 16u
#define WXUnknownGraphics 32u
#define WXUnknownCompat 64u
#define WXUnknownABI 128u
#define WXUnknownPayload 256u

typedef struct { uint16_t major, minor, patch; } WXVersion;

typedef struct {
    bool nativeIntel;
    uint16_t osMajor, osMinor;
    bool referenceGPU;
    WXVersion wex, lilu, graphics, compat;
    uint32_t activationABI;
    bool payloadMatches;
} WXCompatibilityInput;

typedef struct {
    size_t count;
    double median, p95, p99;
} WXStatistics;

bool wx_parse_version(const char *text, WXVersion *out);
uint32_t wx_compatibility(WXCompatibilityInput input);
bool wx_statistics(const double *values, size_t count, WXStatistics *out);
uint8_t wx_gradient_code(unsigned step);

#ifdef __cplusplus
}
#endif
#endif
