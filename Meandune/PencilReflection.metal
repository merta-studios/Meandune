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
    float3 axisDirection = safeNormalize(axis.xyz, float3(0.0, 0.0, 1.0));
    // White/light-gray albedo is independent of the illumination.
    float3 baseColor;
    if (input.modelPosition.z < -74.48) {
        baseColor = float3(0.84, 0.87, 0.92);
    } else {
        baseColor = float3(0.94, 0.95, 0.97);
    }

    // Match the CPU renderer's above/front key, broad fill, ambient and rim.
    // axis.w carries normalized hover height; the small orientation term keeps
    // the specular highlight attached to the moving Pencil.
    float hover = saturate(axis.w);
    float3 keyDirection = normalize(float3(
        -0.35 + 0.10 * axisDirection.x,
        0.82 + 0.10 * axisDirection.y,
        -0.45 - 0.10 * hover
    ));
    float3 fillDirection = normalize(float3(0.65, 0.25, -0.72));
    float keyDiffuse = saturate(dot(normal, keyDirection));
    float fillDiffuse = saturate(dot(normal, fillDirection));
    float diffuse = 0.58 * keyDiffuse + 0.16 * fillDiffuse;
    float3 halfVector = safeNormalize(
        viewDirection + keyDirection,
        float3(0.0, 0.0, 1.0)
    );
    float specular = 0.20 * pow(saturate(dot(normal, halfVector)), 48.0);
    float rim = 0.10 * pow(1.0 - saturate(dot(normal, viewDirection)), 3.0);
    float3 acrossAxis = safeNormalize(
        cross(axisDirection, keyDirection),
        float3(0.0, 0.0, 1.0)
    );
    float longitudinal = 0.08 * pow(
        saturate(1.0 - abs(dot(normal, acrossAxis))),
        24.0
    );
    float3 modelNormal = safeNormalize(input.modelNormal, float3(0.0, 0.0, 1.0));
    float flatFace = pow(saturate(-modelNormal.x), 12.0);
    float flatShade = 1.0 - 0.08 * flatFace;
    float3 color = baseColor * (0.32 + diffuse) * flatShade;
    color += float3(specular + longitudinal, specular + longitudinal, specular + longitudinal);
    color += baseColor * rim;

    // Smooth local contact/collar shading; no global gray material filter.
    float collarDistance = abs(input.modelPosition.z + 74.5);
    float collar = 1.0 - smoothstep(0.04, 0.42, collarDistance);
    float tipDistance = abs(input.modelPosition.z + 83.0);
    float tipContact = 1.0 - smoothstep(0.0, 0.65, tipDistance);
    float contactShade = max(collar * 0.55, tipContact * 0.22);
    color *= 1.0 - contactShade;
    color *= settings.w;

    // The scene pass writes premultiplied color. MSAA resolve averages both
    // color and coverage, so the final pass must not apply alpha a second time.
    // This is what keeps tip, collar and lower-end silhouettes free of dark rims.
    float fog = smoothstep(settings.x, settings.y, input.worldPosition.z);
    float alpha = settings.z * (1.0 - fog);
    // Match the CPU rasterizer's linear-light to display gamma conversion.
    float3 displayColor = sqrt(saturate(color));
    return float4(displayColor * alpha, alpha);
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
    // The resolved offscreen texture is already premultiplied by coverage and
    // fog alpha. MTKView expects that same representation on the drawable.
    return float4(scene.rgb, saturate(scene.a));
}
