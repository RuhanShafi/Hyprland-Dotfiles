#version 440
// What is left of the screen: loose data in a heap along the bottom. It can be thrown up around one spot.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    float high;      // of the heap, in squares
    float base;      // what it lies on, in pixels. Filled in below that.
    float lift;      // how hard it is thrown up, 0 to 1
    float at;        // where, in pixels
    float wide;      // how far around it, in squares
    float cell;
    float tick;
    float seed;
    vec4 work;       // plates it lies on: from, to, height, all in pixels
    vec4 pass;
    vec4 song;
    vec4 color;
    vec4 hot;
    vec4 spark;
};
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
float under(vec4 plate, float x) { return plate.z - max(0., max(plate.x - x, x - plate.y)); } // slopes down beside it
void main() {
    vec2 square = floor(vec2(qt_TexCoord0.x, 1. - qt_TexCoord0.y) * size / cell); // counts up from the bottom
    float x = (square.x + .5) * cell;
    square.y -= floor(max(base, max(under(work, x), max(under(pass, x), under(song, x)))) / cell);
    float place = square.x / 10., left = floor(place), step1 = smoothstep(0., 1., fract(place));
    float top = high * (.55 + .4 * mix(random(vec2(left, 1.)), random(vec2(left + 1., 1.)), step1) + .22 * random(vec2(floor(square.x / 4.), 2.)));
    float deep = square.y / max(top, .01);
    bool on = deep < 1.15 && threshold(square) < pow(clamp(1.25 - deep, 0., 1.), .8) && high > .1;
    if (lift > .01) {
        float near = exp(-pow((square.x - at / cell) / wide, 2.)), column = random(vec2(floor(square.x / 2.), tick));
        float tall = lift * (18. + 44. * column) * near, above = square.y - top;
        on = on || (above > 0. && above < tall && column > .25 && random(floor(square / 2.) + tick + 1.) < .75 * pow(1. - above / tall, .7) + .05);
    }
    if (square.y < 0.) on = base > 0. && high > .1;
    if (!on) { fragColor = vec4(0.); return; }
    float kind = random(square + 12.);
    vec4 c = kind < .012 ? spark : kind > .93 ? hot : kind > .45 ? color : vec4(color.rgb * .45, 1.);
    fragColor = c * qt_Opacity;
}
