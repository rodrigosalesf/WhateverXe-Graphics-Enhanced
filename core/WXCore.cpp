#include "WXCore.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <string_view>

namespace {
constexpr bool exact(WXVersion version, WXVersion expected) {
    return version.major == expected.major && version.minor == expected.minor &&
           version.patch == expected.patch;
}

bool parse_component(std::string_view text, uint16_t &out) {
    if (text.empty() || text.size() > 5 || (text.size() > 1 && text.front() == '0')) {
        return false;
    }
    unsigned value = 0;
    for (const char digit : text) {
        if (digit < '0' || digit > '9') return false;
        value = value * 10 + static_cast<unsigned>(digit - '0');
    }
    if (value > UINT16_MAX) return false;
    out = static_cast<uint16_t>(value);
    return true;
}
}

bool wx_parse_version(const char *text, WXVersion *out) {
    if (!text || !out) return false;
    const std::string_view version(text);
    const auto first = version.find('.');
    if (first == version.npos) return false;
    const auto second = version.find('.', first + 1);
    if (second == version.npos) return false;
    WXVersion parsed{};
    if (!parse_component(version.substr(0, first), parsed.major) ||
        !parse_component(version.substr(first + 1, second - first - 1), parsed.minor) ||
        !parse_component(version.substr(second + 1), parsed.patch)) return false;
    *out = parsed;
    return true;
}

uint32_t wx_compatibility(WXCompatibilityInput input) {
    const bool knownOS = (input.osMajor == 15 && input.osMinor == 8) ||
                         (input.osMajor == 26 && input.osMinor == 7);
    uint32_t failures = 0;
    if (!input.nativeIntel) failures |= WXUnsupportedArchitecture;
    if (!knownOS) failures |= WXUnsupportedOS;
    if (!input.referenceGPU) failures |= WXUnknownGPU;
    if (!exact(input.wex, {0, 8, 7})) failures |= WXUnknownWex;
    if (input.lilu.major != 1 || (input.lilu.minor < 7) ||
        (input.lilu.minor == 7 && input.lilu.patch < 2)) failures |= WXUnknownLilu;
    if (!exact(input.graphics, {0, 4, 6})) failures |= WXUnknownGraphics;
    if (!exact(input.compat, {0, 8, 1})) failures |= WXUnknownCompat;
    if (input.activationABI != 1) failures |= WXUnknownABI;
    if (!input.payloadMatches) failures |= WXUnknownPayload;
    return failures;
}

bool wx_statistics(const double *values, size_t count, WXStatistics *out) {
    std::array<double, 4096> sorted{};
    if (!values || !out || count == 0 || count > sorted.size()) return false;
    for (size_t index = 0; index < count; ++index) {
        if (!std::isfinite(values[index]) || values[index] < 0) return false;
        sorted[index] = values[index];
    }
    std::sort(sorted.begin(), sorted.begin() + count);
    *out = {count, sorted[(count - 1) / 2] * 0.5 + sorted[count / 2] * 0.5,
            sorted[(95 * count + 99) / 100 - 1], sorted[(99 * count + 99) / 100 - 1]};
    return true;
}

uint8_t wx_gradient_code(unsigned step) {
    return static_cast<uint8_t>((std::min(step, 63u) * 255u + 31u) / 63u);
}
