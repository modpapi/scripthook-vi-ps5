// The PS5 pad mapping (platforms/ps5/runtime/pad_map.h): controller button edges -> the virtual keys
// plugins see. Moved here from the main repository's engine tests when PS5 was split out.
#include "pad_map.h"

#include <cstdint>
#include <cstdio>
#include <utility>
#include <vector>

static int g_failures = 0;
#define CHECK(c)                                                              \
    do {                                                                      \
        if (!(c)) {                                                           \
            std::printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #c);          \
            ++g_failures;                                                     \
        }                                                                     \
    } while (0)

static std::vector<std::pair<std::uint32_t, int>> g_ev;
static void Emit(std::uint32_t vk, int down, void*) { g_ev.emplace_back(vk, down); }

static void TestPad() {
    g_ev.clear();
    CHECK(shvi_ps5_pad_edges(0, SHVI_PAD_CROSS, Emit, nullptr) == 1);
    CHECK(g_ev.back().first == 0x0D && g_ev.back().second == 1);
    CHECK(shvi_ps5_pad_edges(SHVI_PAD_CROSS, 0, Emit, nullptr) == 1);
    CHECK(g_ev.back().second == 0);
    g_ev.clear();
    // R3 alone does not open the menu; L1 + R3 does (press and release of F4).
    CHECK(shvi_ps5_pad_edges(0, SHVI_PAD_R3, Emit, nullptr) == 0);
    CHECK(shvi_ps5_pad_edges(SHVI_PAD_L1, SHVI_PAD_L1 | SHVI_PAD_R3, Emit, nullptr) == 2);
    CHECK(g_ev.size() == 2 && g_ev[0].first == 0x73 && g_ev[0].second == 1 && g_ev[1].second == 0);
    g_ev.clear();
    CHECK(shvi_ps5_pad_edges(0, SHVI_PAD_UP | SHVI_PAD_LEFT, Emit, nullptr) == 2);
    CHECK(shvi_ps5_pad_edges(5, 5, Emit, nullptr) == 0);
    CHECK(shvi_ps5_pad_edges(0, SHVI_PAD_CROSS, nullptr, nullptr) == 0);
}

int main() {
    TestPad();
    if (g_failures) {
        std::printf("%d failure(s)\n", g_failures);
        return 1;
    }
    std::printf("pad_map: ok\n");
    return 0;
}
