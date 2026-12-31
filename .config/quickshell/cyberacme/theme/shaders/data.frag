#version 440
// A picture as data: squares in two tones, plus a third for the brightest parts. It never sits still.
// Blocks slide out of place and a band sweeps down it. Unless `raw`, the real picture shows in between.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    vec2 shape;      // of the picture, in pixels
    float cell;      // size of a square
    float reveal;    // 0 = nothing, 1 = all of it
    float tick;      // counts up while it is on screen
    float raw;       // 1 = only data, 0 = the picture
    float live;      // share of the blocks that are loose
    float seed;
    float jolt;      // tears it sideways, 0 to 1
    vec4 dark;
    vec4 light;
    vec4 hot;
};
layout(binding = 1) uniform sampler2D source;
float random(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 74.7) * 43758.5453); }
float threshold(vec2 c) {
    float v = 0.;
    ivec2 p = ivec2(mod(c, 8.));
    for (int i = 0; i < 3; i++) {
        int x = (p.x >> i) & 1, y = (p.y >> i) & 1;
        v += float((x ^ y) * 2 + y) * pow(4., float(2 - i));
    }
    return (v + .5) / 64.;
}
vec4 at(vec2 p) {
    float grow = max(size.x / shape.x, size.y / shape.y); // fills the space without squashing
    return texture(source, clamp(.5 + (p - size * .5) / (shape * grow), 0., 1.));
}
void main() {
    vec2 p = qt_TexCoord0 * size, square = floor(p / cell);
    // Large, small and thin blocks, by area.
    float kind = random(floor(square / vec2(56., 20.)) + 41.);
    vec2 unit = kind > .72 ? vec2(28., 10.) : kind > .4 ? vec2(14., 5.) : vec2(28., 2.), block = floor(square / unit) + floor(kind * 97.) * 31.;
    // Builds up from the bottom in ragged blocks: data first, then the picture.
    float start = (1. - p.y / size.y) * .4 + random(block) * .22 + random(square + 9.) * .08;
    float own = clamp((reveal - start) / .3, 0., 1.);

    // Every so often each block decides again whether it is loose, and then slides away in steps.
    float turn = tick / 14. + random(block + 3.) * 8., phase = floor(turn), into = fract(turn);
    float loose = step(1. - live, random(block + phase * 5.3));
    vec2 way = random(block + phase * 1.7) > .3 ? vec2(random(block + phase) > .5 ? 1. : -1., 0.) : vec2(0., 1.);
    vec2 drag = way * floor(into * into * 16. * loose + (1. - own) * 12. * random(block + 17.)) * cell;
    // The band drags whole rows along with it.
    float sweep = fract(tick / 110. + seed) * 1.4 - .2, band = (1. - smoothstep(.0, .09, abs(p.y / size.y - sweep))) * step(.001, live);
    drag.x += floor(band * band * (random(vec2(block.y, phase)) - .3) * 14.) * cell;

    float tear = floor(tick / 2.), torn = step(.45, random(vec2(block.y, tear + 5.))) * step(.001, jolt);
    drag.x += floor(jolt * torn * (random(vec2(block.y * 3.1, tear)) - .5) * 34.) * cell;

    vec2 middle = (square + .5) * cell;
    vec4 whole = at(p + drag), one = at(middle + drag);
    float grey = smoothstep(.04, .92, dot(one.rgb, vec3(.299, .587, .114)));
    vec3 data = threshold(square) < grey * .8 ? light.rgb : dark.rgb;
    if (threshold(square + vec2(3., 5.)) < smoothstep(.62, 1.05, grey) * .55) data = hot.rgb;

    float bare = max(max(1. - own, band * .85), loose * step(.45, random(block + phase * 2.9)) * smoothstep(0., .25, into) * (1. - smoothstep(.8, 1., into)));
    bare = max(bare, step(random(vec2(block.y * 1.3, tear + 9.)), jolt * .4) * step(.001, jolt));
    vec4 c = random(square + 71.) < raw || random(square + phase) < bare ? vec4(data, 1.) * one.a : whole;
    fragColor = c * step(.001, own) * qt_Opacity;
}
