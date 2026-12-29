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
};

struct PencilFragmentIn {
    float4 position [[position]];
    float3 worldPosition;
    float3 worldNormal;
    float3 modelPosition;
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
    return output;
}

fragment float4 pencilFragmentShader(
    PencilFragmentIn input [[stage_in]],
    constant float4 &eye [[buffer(0)]],
    constant float4 &axis [[buffer(1)]],
    constant float4 &settings [[buffer(2)]]
) {
    // Neutral, view-independent studio color. There is no directional
    // light, self-shadow, specular highlight or internal alpha blending.
    float3 baseColor;
    if (input.modelPosition.z < -74.48) {
        baseColor = float3(0.8796, 0.8879, 0.9131);
    } else {
        baseColor = float3(0.9131, 0.9216, 0.9387);
    }

    // The scene pass writes unpremultiplied color and the coverage of the
    // nearest visible fragment. The final pass applies this coverage to the
    // completed image, so internal surfaces cannot show through the model.
    float fog = smoothstep(settings.x, settings.y, input.worldPosition.z);
    float alpha = settings.z * (1.0 - fog);
    return float4(baseColor, alpha);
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
