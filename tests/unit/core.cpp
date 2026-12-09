#include "WXCore.h"

#include <cmath>
#include <cstdlib>
#include <iostream>

void require(bool condition, const char *description) {
    if (!condition) {
        std::cerr << description << '\n';
        std::exit(1);
    }
}

int main() {
    auto valid = WXCompatibilityInput{true, 15, 8, true, {0, 8, 7}, {1, 7, 2},
                                      {0, 4, 6}, {0, 8, 1}, 1, true};
    require(wx_compatibility(valid) == 0, "known tuple permits opt-in diagnostics");
    auto input = valid;
    input.osMinor = 9;
    require(wx_compatibility(input) == WXUnsupportedOS, "Sequoia upper bound");
    input = valid;
    input.osMajor = 26;
    input.osMinor = 7;
    require(wx_compatibility(input) == 0, "Tahoe 26.7");
    input.osMinor = 6;
    require(wx_compatibility(input) == WXUnsupportedOS, "Tahoe lower bound");
    input.osMinor = 8;
    require(wx_compatibility(input) == WXUnsupportedOS, "unknown Tahoe minor");
    input = valid;
    input.wex = {0, 8, 8};
    input.lilu = {1, 7, 1};
    input.graphics = {0, 4, 7};
    input.compat = {0, 8, 2};
    input.activationABI = 2;
    input.payloadMatches = false;
    require(wx_compatibility(input) == (WXUnknownWex | WXUnknownLilu | WXUnknownGraphics |
                                       WXUnknownCompat | WXUnknownABI | WXUnknownPayload),
            "independent evidence gates accumulate");
    input = {};
    require(wx_compatibility(input) == 511, "missing inputs are restrictive");
    WXVersion version{};
    require(wx_parse_version("0.8.7", &version) && version.patch == 7, "parse exact bundle version");
    for (const auto *bad : std::initializer_list<const char *>{"", "0.8", "0.8.7-preview", "0..7", "0.8.7.1", "-1.0.0", "1.99999999999999.0",
                            " 0.8.7", "00.8.7", nullptr}) {
        require(!wx_parse_version(bad, &version), "reject ambiguous version");
    }
    require(!wx_parse_version("1.2.3", nullptr), "reject null output");
    const double timings[]{90, 1, 2, 6, 5, 9, 12, 0};
    WXStatistics result{};
    require(wx_statistics(timings, 8, &result) && result.count == 8 &&
            result.median == 5.5 && result.p95 == 90 && result.p99 == 90, "unsorted timings");
    const double invalid[]{0, NAN, 2};
    require(!wx_statistics(invalid, 3, &result) && !wx_statistics(timings, 0, &result) &&
            !wx_statistics(timings, 4097, &result), "reject invalid samples");
    require(wx_gradient_code(0) == 0 && wx_gradient_code(63) == 255 &&
            wx_gradient_code(64) == 255 && wx_gradient_code(32) == 130, "6-bit ramp endpoints");
    std::cout << "Compatibility, timing and color contracts passed\n";
}
