#include <metal_stdlib>
using namespace metal;

kernel void square_probe(device uint *output [[buffer(0)]], uint index [[thread_position_in_grid]]) {
    output[index] = index * index + 7u;
}
