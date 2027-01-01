#version 440
// A still of the screen that comes loose in blocks and falls, turning to data on the way down.
// Run backwards it puts the screen together again. The bars do not fall: they give way where they are.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    vec4 bars;       // how much they take of each edge: left, top, right, bottom
    float amount;    // 0 = whole, about 1.1 = all of it gone
    float bar;       // the same for the bars, 0 to 1
    float floorAt;   // where the blocks land, in pixels
    float cell;
    float seed;
    vec4 dark;
    vec4 light;
    vec4 hot;
    vec4 spark;
};
layout(binding = 1) uniform sampler2D source;
const float line = 15.;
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
void main() {
    vec2 p = qt_TexCoord0 * size;
    fragColor = vec4(0.);
    if (p.x < bars.x || p.y < bars.y || p.x >= size.x - bars.z || p.y >= size.y - bars.w) {
        if (random(floor(p / cell / vec2(3., 2.))) >= bar) fragColor = texture(source, qt_TexCoord0) * qt_Opacity;
        return;
    }
    // Any block above this spot may be passing it. Looks upwards until it meets one.
    float from = floor(p.y / line), grow = size.y / 1080.;
    for (float i = 0.; i <= from; i++) {
        float y = (from - i + .5) * line;
        vec2 area = floor(vec2(p.x / 336., y / 120.));
        float kind = random(area + 41.);
        vec2 unit = kind > .68 ? vec2(168., 60.) : kind > .3 ? vec2(84., 30.) : vec2(168., 15.);
        vec2 block = floor(vec2(p.x, y) / unit), id = block + floor(kind * 97.) * 31.;
        float mine = random(id + 5.), late = (1. - block.y * unit.y / size.y) * .42 + random(id) * .2, q = max(0., amount - late);
        float drop = floor(q * q * (4600. + mine * 2600.) * grow / cell) * cell, was = p.y - drop;
        if (was < max(block.y * unit.y, bars.y) || was >= (block.y + 1.) * unit.y) continue;
        if (drop == 0.) { fragColor = texture(source, qt_TexCoord0) * qt_Opacity; return; }
        if (p.y > floorAt + (mine - .5) * 40.) return;
        vec2 square = floor(vec2(p.x, was) / cell);
        float done = min(1., drop / 640.);
        if (random(square + 4.) < (done - .45) * .6) continue;
        if (random(square + 2.) < done * .8) {
            vec3 c = texture(source, (square + .5) * cell / size).rgb;
            float grey = dot(c, vec3(.299, .587, .114));
            fragColor = threshold(square) < .16 + grey * .9 ? (mine > .18 ? light : mine > .05 ? hot : spark) : dark;
        } else fragColor = texture(source, vec2(p.x, was) / size);
        fragColor *= qt_Opacity;
        return;
    }
}
