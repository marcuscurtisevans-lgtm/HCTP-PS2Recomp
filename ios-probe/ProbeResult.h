#pragma once
#include <stdint.h>

enum {
    ProbeMemoryAllocated = 1u << 0,
    ProbeScalarReadWrite = 1u << 1,
    ProbeScratchpad = 1u << 2,
    ProbeVectorReadWrite = 1u << 3
};

typedef struct {
    uint32_t completedMask;
    uint32_t passedMask;
    double elapsedMs;
    char detail[256];
} ProbeResult;

#ifdef __cplusplus
extern "C" {
#endif
ProbeResult RunRuntimeProbe(void);
#ifdef __cplusplus
}
#endif
