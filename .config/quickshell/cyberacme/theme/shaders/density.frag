#version 440
// A field of squares that gets denser to the right. Lit up to `value`.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 cells;
    float value;
    vec4 light;
    vec4 dark;
};
float threshold(vec2 c) {
    float v = 0.;
    ivec2 p = ivec2(mod(c, 8.));
    for (int i = 0; i < 3; i++) {
        int x = (p.x >> i) & 1, y = (p.y >> i) & 1;
        v += float((x ^ y) * 2 + y) * pow(4., float(2 - i));
    }
    return (v + .5) / 64.;
}
void main() {
    vec2 at = qt_TexCoord0 * cells, c = floor(at), f = fract(at);
    float x = (c.x + .5) / cells.x;
    float shown = step(threshold(c), x * 1.25) * step(f.x, .84) * step(f.y, .84);
    fragColor = vec4((x <= value ? light : dark).rgb, 1.) * shown * qt_Opacity;
}
