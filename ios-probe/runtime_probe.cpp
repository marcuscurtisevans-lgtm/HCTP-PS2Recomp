#include "ProbeResult.h"
#include "runtime/ps2_memory.h"
#include <chrono>
#include <cstdio>
#include <exception>

extern "C" ProbeResult RunRuntimeProbe(void) {
    ProbeResult result{};
    const auto start = std::chrono::steady_clock::now();

    auto check = [&](uint32_t flag, bool passed) {
        result.completedMask |= flag;
        if (passed) result.passedMask |= flag;
    };

    try {
        PS2Memory memory;
        const bool initialized = memory.initialize();
        const bool allocated = initialized && memory.getRDRAM()
                            && memory.getScratchpad() && memory.getIOPRAM()
                            && memory.getGSVRAM();
        check(ProbeMemoryAllocated, allocated);
        if (allocated) {
            constexpr uint32_t addr = 0x1000u;
            constexpr uint32_t word = 0xa1b2c3d4u;
            memory.write32(addr, word);
            check(ProbeScalarReadWrite,
                  memory.read32(addr) == word && memory.read8(addr) == 0xd4u);

            constexpr uint32_t scratch = PS2_SCRATCHPAD_BASE + addr;
            constexpr uint32_t scratchWord = 0x78b1e2f3u;
            memory.write32(scratch, scratchWord);
            check(ProbeScratchpad, memory.read32(scratch) == scratchWord
                                   && memory.read32(addr) == word);

            const __m128i lanes = _mm_set_epi32(0x01020304, 0x11121314,
                                                0x21222324, 0x31323334);
            memory.write128(0x2000u, lanes);
            const __m128i loaded = memory.read128(0x2000u);
            check(ProbeVectorReadWrite,
                  _mm_extract_epi32(loaded, 0) == 0x31323334
               && _mm_extract_epi32(loaded, 1) == 0x21222324
               && _mm_extract_epi32(loaded, 2) == 0x11121314
               && _mm_extract_epi32(loaded, 3) == 0x01020304);
        } else {
            std::snprintf(result.detail, sizeof(result.detail),
                          "Runtime memory initialization failed.");
        }
    } catch (const std::exception& error) {
        std::snprintf(result.detail, sizeof(result.detail), "%s", error.what());
    } catch (...) {
        std::snprintf(result.detail, sizeof(result.detail), "Unknown runtime exception.");
    }

    result.elapsedMs = std::chrono::duration<double, std::milli>(
        std::chrono::steady_clock::now() - start).count();
    return result;
}
