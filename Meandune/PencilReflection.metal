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
    float3 normal = safeNormalize(input.worldNormal, float3(0.0, 0.0, 1.0));
    float3 viewDirection = safeNormalize(
        eye.xyz - input.worldPosition,
        float3(0.0, 0.0, 1.0)
    );
    float3 pencilAxis = safeNormalize(axis.xyz, float3(0.0, 0.0, 1.0));

    // Neutral studio lighting only. There is deliberately no cast shadow,
    // ground plane, dark fog color, or per-pixel noise in this renderer.
    float3 frontVector = viewDirection
        - 0.9 * dot(viewDirection, pencilAxis) * pencilAxis;
    float3 front = safeNormalize(frontVector, viewDirection);
    float3 above = float3(0.0, 1.0, 0.0)
        - pencilAxis.y * pencilAxis;
    float3 lightVector = front + 1.4 * (above - dot(above, front) * front);
    float3 lightDirection = safeNormalize(lightVector, float3(0.0, 1.0, 0.0));

    float diffuse = pow(
        saturate((dot(normal, lightDirection) + 0.42) / 1.42),
        1.25
    );
    float light = 0.22 + 0.78 * diffuse;
    float3 baseColor;
    if (input.modelPosition.z < -74.48) {
        baseColor = float3(0.8796, 0.8879, 0.9131);
    } else {
        baseColor = float3(0.9131, 0.9216, 0.9387);
    }
    float3 color = baseColor * light;
    float3 halfVector = safeNormalize(
        viewDirection + lightDirection,
        viewDirection
    );
    color += 0.035 * pow(saturate(dot(normal, halfVector)), 24.0);

    // Fog increases transparency, never darkens the model. The depth buffer
    // ensures that overlapping triangles do not accumulate alpha.
    float fog = smoothstep(settings.x, settings.y, input.worldPosition.z);
    float alpha = settings.z * (1.0 - fog);
    return float4(color, alpha);
}
