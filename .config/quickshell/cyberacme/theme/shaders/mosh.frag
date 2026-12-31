#version 440
// Turns one picture into another by dragging blocks about, like damaged video. Either side can be
// a field of squares instead. With the same picture on both sides it is only shaken up.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    float amount;    // 0 = the old picture, 1 = the new one
    float seed;      // changes how the blocks move
    vec4 color;
    vec2 kind;       // the old side and the new one: 0 = picture, 1 = squares, 2 = nothing
    vec2 grey;       // 1 = shades of the colour, for the old picture and the new one
};
layout(binding = 1) uniform sampler2D before;
layout(binding = 2) uniform sampler2D after;

float random(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 74.7) * 43758.5453); }
float bayer(vec2 c) {
    float v = 0.;
    ivec2 p = ivec2(mod(c, 4.));
    for (int i = 0; i < 2; i++) {
        int x = (p.x >> i) & 1, y = (p.y >> i) & 1;
        v += float((x ^ y) * 2 + y) * pow(4., float(1 - i));
    }
    return (v + .5) / 16.;
}
// Squares of 2 px that get denser towards the bottom.
float field(vec2 p) {
    vec2 c = floor((p - vec2(0., 2.)) / 2.);
    float rows = floor((size.y - 4.) / 2.);
    if (c.x < 0. || c.y < 0. || c.y >= rows || p.x >= size.x) return 0.;
    return step(bayer(c), (c.y + .7) / rows * 1.02);
}
float picture(vec4 c, float shades) {
    float g = c.a > 0. ? dot(c.rgb / c.a, vec3(.299, .587, .114)) : 0.;
    return c.a * mix(1., .25 + .75 * smoothstep(.1, .85, g), shades);
}
void main() {
    vec2 p = floor(qt_TexCoord0 * size);
    vec2 from = p;
    float own = step(.5, amount);
    if (amount > 0. && amount < 1.) {
        vec2 block = floor(p / 4.);
        float row = floor(p.y / 2.);
        // Each block changes over at its own moment and is dragged furthest halfway through.
        float start = random(block) * .55;
        own = smoothstep(start, start + .45, amount);
        vec2 drag = (vec2(random(block + 17.), random(block + 41.)) - .5) * vec2(18., 9.) * sin(own * 3.14159);
        // Some lines tear sideways as well.
        float torn = step(.62, random(vec2(row, floor(amount * 14.)))) * sin(amount * 3.14159);
        drag.x += (random(vec2(row, 5.)) - .5) * 14. * torn;
        from = p - floor(drag + .5);
    }
    float shown = 0.;
    if (from.x >= 0. && from.y >= 0. && from.x < size.x && from.y < size.y) {
        vec2 at = (from + .5) / size;
        float a = kind.x > 1.5 ? 0. : kind.x > .5 ? field(from) : picture(texture(before, at), grey.x);
        float b = kind.y > 1.5 ? 0. : kind.y > .5 ? field(from) : picture(texture(after, at), grey.y);
        shown = own < .5 ? a : b;
    }
    fragColor = vec4(color.rgb, 1.) * shown * qt_Opacity;
}
