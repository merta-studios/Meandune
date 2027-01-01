#include <metal_stdlib>
using namespace metal;

struct PencilVertexIn {
    float px;
    float py;
    float pz;
    float nx;
    float ny;
    float nz;
};

struct PencilVertexOut {
    float4 position [[position]];
    float3 worldPosition;
    float3 worldNormal;
    float3 modelPosition;
    float3 modelNormal;
};

struct PencilFragmentIn {
    float4 position [[position]];
    float3 worldPosition;
    float3 worldNormal;
    float3 modelPosition;
    float3 modelNormal;
};

static float3 safeNormalize(float3 value, float3 fallback) {
    float lengthValue = length(value);
    return lengthValue > 0.00001 ? value / lengthValue : fallback;
}

vertex PencilVertexOut pencilVertexShader(
    uint vertexID [[vertex_id]],
    constant PencilVertexIn *vertices [[buffer(0)]],
    constant float4x4 &worldFromModel [[buffer(1)]],
    constant float4x4 &projection [[buffer(2)]]
) {
    PencilVertexIn vertexData = vertices[vertexID];
    float3 modelPosition = float3(vertexData.px, vertexData.py, vertexData.pz);
    float3 modelNormal = float3(vertexData.nx, vertexData.ny, vertexData.nz);
    float4 worldPosition = worldFromModel * float4(modelPosition, 1.0);

    PencilVertexOut output;
    output.position = projection * worldPosition;
    output.worldPosition = worldPosition.xyz;
    output.worldNormal = safeNormalize(
        (worldFromModel * float4(modelNormal, 0.0)).xyz,
        float3(0.0, 0.0, 1.0)
    );
    output.modelPosition = modelPosition;
    output.modelNormal = safeNormalize(modelNormal, float3(0.0, 0.0, 1.0));
    return output;
}

fragment float4 pencilFragmentShader(
    PencilFragmentIn input [[stage_in]],
    constant float4 &eye [[buffer(0)]],
    constant float4 &axis [[buffer(1)]],
    constant float4 &settings [[buffer(2)]]
) {
    float3 normal = safeNormalize(input.worldNormal, float3(0.0, 0.0, 1.0));
    float3 viewDirection = safeNormalize(
        eye.xyz - input.worldPosition,
        float3(0.0, 0.0, 1.0)
    );
    float3 baseColor;
    if (input.modelPosition.z < -74.48) {
        // Neutral white-studio tip material.
        baseColor = float3(0.95, 0.96, 0.98);
    } else {
        baseColor = float3(0.97, 0.98, 1.00);
    }

    // Match the CPU renderer's white-studio key/fill lighting. The old
    // 0.22 ambient floor with a top-down key rendered the shaft a flat
    // mid-gray ("alles grau und dunkel"). Now: high ambient floor and a
    // viewer-side key (like the CPU path) so the white plastic reads
    // bright from every orientation with only a soft edge ramp.
    float3 keyDirection = normalize(float3(-0.18, 0.30, -0.94));
    float3 fillDirection = normalize(float3(0.55, 0.10, -0.83));
    float key = pow(saturate((dot(normal, keyDirection) + 0.30) / 1.30), 1.25);
    float fill = saturate(dot(normal, fillDirection));
    // Balanced (0.0.0.40): bright front, but a soft visible falloff at
    // the silhouette edges — 0.62 floor flattened them to nothing,
    // 0.22 (pre-.39) made the whole shaft grey-dark.
    float light = 0.45 + 0.72 * key + 0.12 * fill;
    // The model's flat side is local -x. This term is intentionally separate
    // from the key light so the flat plane remains visibly shaded.
    float3 modelNormal = safeNormalize(input.modelNormal, float3(0.0, 0.0, 1.0));
    float flatFace = pow(saturate(-modelNormal.x), 12.0);
    float flatShade = 1.0 - 0.10 * flatFace;
    float3 color = baseColor * light * flatShade;
    float3 halfVector = safeNormalize(
        viewDirection + keyDirection,
        float3(0.0, 0.0, 1.0)
    );
    float halfDot = saturate(dot(normal, halfVector));
    float sheen = 0.12 * pow(halfDot, 24.0) + 0.16 * pow(halfDot, 96.0);
    color += float3(sheen, sheen, sheen);

    // A clearly dark seam between tip and shaft, not per-fragment fog.
    float slotDistance = abs(input.modelPosition.z + 74.48);
    float slot = 1.0 - smoothstep(0.03, 0.42, slotDistance);
    color *= 1.0 - 0.78 * slot;
    // Dark cuff at the shaft end next to the seam (parity with the CPU
    // renderer): keeps tip/shaft separation unmistakable.
    if (input.modelPosition.z > -74.48) {
        float cuffDistance = input.modelPosition.z + 74.48;
        float cuff = 1.0 - smoothstep(0.0, 7.0, cuffDistance);
        color *= 1.0 - 0.55 * cuff;
    }
    // settings.w is the shared CPU/Metal shadow tint, not an alpha change.
    color *= settings.w;

    // The scene pass writes unpremultiplied color and the coverage of the
    // nearest visible fragment. The final pass applies this coverage to the
    // completed image, so internal surfaces cannot show through the model.
    float fog = smoothstep(settings.x, settings.y, input.worldPosition.z);
    float alpha = settings.z * (1.0 - fog);
    // Match the CPU rasterizer's linear-light to display gamma conversion.
    float3 displayColor = sqrt(saturate(color));
    return float4(displayColor, alpha);
}

struct PencilPostOut {
    float4 position [[position]];
    float2 textureCoordinate;
};

vertex PencilPostOut pencilPostVertexShader(
    uint vertexID [[vertex_id]]
) {
    float2 positions[3] = {
        float2(-1.0, -1.0),
        float2(3.0, -1.0),
        float2(-1.0, 3.0)
    };
    float2 coordinates[3] = {
        float2(0.0, 1.0),
        float2(2.0, 1.0),
        float2(0.0, -1.0)
    };
    PencilPostOut output;
    output.position = float4(positions[vertexID], 0.0, 1.0);
    output.textureCoordinate = coordinates[vertexID];
    return output;
}

fragment float4 pencilPostFragmentShader(
    PencilPostOut input [[stage_in]],
    texture2d<float> sceneTexture [[texture(0)]]
) {
    constexpr sampler sceneSampler(filter::linear, address::clamp_to_edge);
    float4 scene = sceneTexture.sample(sceneSampler, input.textureCoordinate);
    float alpha = saturate(scene.a);
    // MTKView expects premultiplied alpha on the final drawable.
    return float4(scene.rgb * alpha, alpha);
}
