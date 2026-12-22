#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    vec4 color1;
    vec4 color2;
    vec2 size;
    vec2 cardSize;
    vec2 offset1;
    vec2 offset2;
    float qt_Opacity;
    float radius;
    float blur1;
    float blur2;
    float cutout;
};

float sdRoundedBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float shadowFalloff(float d, float blur) {
    float sigma = max(blur * 0.45, 0.5);
    float u = clamp(d / sigma, -6.0, 6.0);
    return 0.5 * (1.0 - tanh(0.85 * u));
}

void main() {
    vec2 pos = (qt_TexCoord0 - 0.5) * size;
    vec2 halfSize = cardSize * 0.5;
    float r = clamp(radius, 0.0, min(halfSize.x, halfSize.y));

    float d1 = sdRoundedBox(pos - offset1, halfSize, r);
    float d2 = sdRoundedBox(pos - offset2, halfSize, r);

    float a1 = color1.a * shadowFalloff(d1, blur1);
    float a2 = color2.a * shadowFalloff(d2, blur2);

    // Composite shadow2 over shadow1 in premultiplied alpha.
    float outAlpha = a2 + a1 * (1.0 - a2);
    vec3 outRgb = color2.rgb * a2 + color1.rgb * a1 * (1.0 - a2);

    // Smoothly cut out the card interior when the card surface is translucent.
    float cardDist = sdRoundedBox(pos, halfSize, r);
    float outsideMask = smoothstep(-0.75, 0.75, cardDist);
    float mask = mix(1.0, outsideMask, cutout);

    fragColor = vec4(outRgb, outAlpha) * (mask * qt_Opacity);
}
