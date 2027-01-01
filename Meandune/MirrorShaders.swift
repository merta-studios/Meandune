// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul) übernommen
// und für den Einsatz als transparentes Overlay angepasst (0.0.0.43):
// Kein Hintergrund-Pass mehr (das Paket zeichnet dort dunkles Glas, ein
// Foto oder Weiß — in Meandune liegt der Schatten über der App), der
// Pencil-Fragment gibt gerade Farbe + Alpha aus und wird per Blending
// auf das Overlay komponiert. Lichtmodell, Schriftzug, Spalt-Schattierung
// und Nebel-Alpha unverändert aus dem Paket.
let shaderSource = """
#include <metal_stdlib>
using namespace metal;

struct Vertex {
    packed_float3 position;
    packed_float3 normal;
};

struct Uniforms {
    float4x4 clipFromModel;
    float4x4 worldFromModel;
    float4 eye;        // xyz: am Glas gespiegeltes Auge
    float4 tint;       // rgb: Farbe der Ueberlagerung, a: ihr Anteil
    float2 fog;        // Beginn und Ende in mm hinter dem Glas
    float opacity;
    float2 viewport;   // Anzahl Pixel je Richtung
    float2 photo;      // ungenutzt (frueher Hintergrundfoto)
    float2 variant;    // x: 1 = Modell schwarz (alle Texturen umgekehrt), y: 1 = rund, ohne flache Seite und Schriftzug
    float2 paper;      // ungenutzt (frueher Hintergrund weiss)
};

struct Fragment {
    float4 position [[position]];
    float3 world;
    float3 normal;
    float3 model;      // Ort auf dem Stift in mm
};

// Mischt so, wie das Auge es erwartet: 50 % sehen halb durchsichtig aus.
static float3 blend(float3 from, float3 to, float amount) {
    float3 mixed = mix(sqrt(from), sqrt(to), float3(amount));
    return mixed * mixed;
}

vertex Fragment pencilVertex(uint id [[vertex_id]],
                             const device Vertex *vertices [[buffer(0)]],
                             constant Uniforms &u [[buffer(1)]]) {
    float4 position = float4(float3(vertices[id].position), 1.0);
    Fragment out;
    out.position = u.clipFromModel * position;
    out.world = (u.worldFromModel * position).xyz;
    out.normal = (u.worldFromModel * float4(float3(vertices[id].normal), 0.0)).xyz;
    out.model = position.xyz;
    return out;
}

// Richtung einer grossen, weichen Lampe. Sie scheint von vorn auf die sichtbare Seite des Stifts, etwas vom oberen
// Rand des Displays her. So wirkt er in jeder Lage rund und nie flach oder grau.
static float3 lamp(float3 axis, float3 v) {
    float3 front = normalize(v - 0.9 * dot(v, axis) * axis);
    float3 above = float3(0.0, 1.0, 0.0) - axis.y * axis;
    return normalize(front + 1.4 * (above - dot(above, front) * front));
}

fragment float4 pencilFragment(Fragment in [[stage_in]],
                               constant Uniforms &u [[buffer(0)]],
                               texture2d<float> lettering [[texture(0)]]) {
    // Farben aus den Materialien der FBX-Datei.
    float3 base = in.model.z < -74.48 ? float3(0.8796, 0.8879, 0.9131) : float3(0.9131, 0.9216, 0.9387);

    // Der Schriftzug sitzt auf der flachen Seite: 18 mm lang, 3,5 mm hoch.
    constexpr sampler trilinear(filter::linear, mip_filter::linear, max_anisotropy(8), address::clamp_to_edge);
    float2 uv = float2((in.model.z - 60.0) / 18.0, 0.5 - in.model.y / 3.5);
    float3 ink = lettering.sample(trilinear, uv).rgb;
    if (u.variant.y < 0.5 && in.model.x < 0.0 && all(uv > 0.0) && all(uv < 1.0)) { base = ink; }
    // Schwarz: alles umgekehrt, Grundfarbe und Schriftzug.
    if (u.variant.x > 0.5) { base = float3(1.0, 1.0, 1.0) - base; }

    float3 n = normalize(in.normal);
    float3 v = normalize(u.eye.xyz - in.world);
    float3 l = lamp(normalize(u.worldFromModel[2].xyz), v);
    float light = 0.13 + 0.80 * pow(saturate((dot(n, l) + 0.42) / 1.42), 1.25);
    float sheen = 0.08 * pow(saturate(dot(n, normalize(v + l))), 28.0);
    float edge = 0.12 * pow(1.0 - saturate(dot(n, v)), 4.0);
    float3 color = base * light + float3(sheen + edge);

    // In den Spalt zwischen Spitze und Schaft gelangt kaum Licht. Seine Tiefe zaehlt ab dem Kegel, den beide bilden.
    if (in.model.z > -74.8 && in.model.z < -74.2) {
        float depth = 2.434 + 0.2186 * (in.model.z + 74.799) - length(in.model.xy);
        color *= 1.0 - 0.85 * smoothstep(0.02, 0.12, depth);
    }

    color = blend(saturate(color), u.tint.rgb, u.tint.a);
    // Depth BEHIND the glass: the mirrored pose may run toward
    // negative z in this integration (eye z is negated in the surface),
    // which left smoothstep at 0 forever — the fog never engaged and
    // the bright tail stayed solid white (0.0.0.46). abs() makes the
    // fog engage under either convention; positive-z setups unchanged.
    float hidden = smoothstep(u.fog.x, u.fog.y, abs(in.world.z));
    float alpha = saturate(u.opacity * (1.0 - hidden));
    // Premultiplied output (0.0.0.44): the pipeline blends with
    // factors one/oneMinusSourceAlpha, so the stored RGB is already
    // color*alpha and the stored alpha is alpha itself. Returning
    // straight color with an alpha-squared store washed every
    // fogged/fading pixel toward white instead of real transparency.
    return float4(color * alpha, alpha);
}
"""
