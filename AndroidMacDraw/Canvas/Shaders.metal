#include <metal_stdlib>
using namespace metal;

// ============================================================
// MARK: - Stroke Rendering (draw into layer textures)
// ============================================================

struct StrokeVertexIn {
    float2 position [[attribute(0)]];
    float4 color    [[attribute(1)]];
};

struct StrokeVertexOut {
    float4 position [[position]];
    float4 color;
};

struct StrokeUniforms {
    float4x4 projection;
    int isEraser;
};

vertex StrokeVertexOut strokeVertex(
    uint vid [[vertex_id]],
    const device StrokeVertexIn* vertices [[buffer(0)]],
    constant StrokeUniforms& uniforms [[buffer(1)]]
) {
    StrokeVertexOut out;
    float4 pos = float4(vertices[vid].position, 0.0, 1.0);
    out.position = uniforms.projection * pos;
    out.color = vertices[vid].color;
    return out;
}

fragment float4 strokeFragment(
    StrokeVertexOut in [[stage_in]],
    constant StrokeUniforms& uniforms [[buffer(0)]]
) {
    if (uniforms.isEraser != 0) {
        // Eraser: write transparent
        return float4(0.0, 0.0, 0.0, 0.0);
    }
    return in.color;
}

// ============================================================
// MARK: - Composite (blend layer textures to screen)
// ============================================================

struct CompositeVertexIn {
    float2 position [[attribute(0)]];
    float2 texCoord [[attribute(1)]];
};

struct CompositeVertexOut {
    float4 position [[position]];
    float2 texCoord;
};

vertex CompositeVertexOut compositeVertex(
    uint vid [[vertex_id]],
    const device CompositeVertexIn* vertices [[buffer(0)]],
    constant float4x4& transform [[buffer(1)]]
) {
    CompositeVertexOut out;
    float4 pos = float4(vertices[vid].position, 0.0, 1.0);
    out.position = transform * pos;
    out.texCoord = vertices[vid].texCoord;
    return out;
}

fragment float4 compositeFragment(
    CompositeVertexOut in [[stage_in]],
    texture2d<float> layerTexture [[texture(0)]],
    sampler texSampler [[sampler(0)]],
    constant float& opacity [[buffer(0)]]
) {
    float4 color = layerTexture.sample(texSampler, in.texCoord);
    color.a *= opacity;
    return color;
}

// ============================================================
// MARK: - Utility Compute Kernels
// ============================================================

/// Clear a texture to transparent black.
kernel void clearTexture(
    texture2d<float, access::write> tex [[texture(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= tex.get_width() || gid.y >= tex.get_height()) return;
    tex.write(float4(0.0, 0.0, 0.0, 0.0), gid);
}
