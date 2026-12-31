#version 440
// Part of the lock screen's picture breaking into squares. With `strip` it fades at both ends and keeps
// the colours, for the left bar. Without, it thins out to the right.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    vec4 area;       // of the picture: x, y, width, height, 0 to 1
    float cell;
    float strip;
    vec4 dark;
    vec4 light;
};
layout(binding = 1) uniform sampler2D source;
float threshold(vec2 c) {
    float v = 0.;
    ivec2 p = ivec2(mod(c, 4.));
    for (int i = 0; i < 2; i++) {
        int x = (p.x >> i) & 1, y = (p.y >> i) & 1;
        v += float((x ^ y) * 2 + y) * pow(4., float(1 - i));
    }
    return (v + .5) / 16.;
}
void main() {
    vec2 square = floor(qt_TexCoord0 * size / cell), many = size / cell;
    vec3 c = texture(source, area.xy + (square + .5) / many * area.zw).rgb;
    float grey = smoothstep(.04, .95, dot(c, vec3(.299, .587, .114)));
    float part = strip > .5 ? min(square.y, many.y - 1. - square.y) / many.y * 3.2 : pow(1. - square.x / many.x, 1.3) * 1.05;
    if (part <= threshold(square)) { fragColor = vec4(0.); return; }
    vec4 plain = strip > .5 ? vec4(c, 1.) : dark;
    bool lit = strip > .5 ? grey > threshold(square + vec2(0., 2.)) * .8 + .3 : grey > threshold(square + vec2(1., 2.)) * .9 + .05;
    fragColor = (lit ? light : plain) * qt_Opacity;
}
