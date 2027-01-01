#version 440
// An opening onto the wallpaper. Squares of the same wallpaper, in the same place, thin out
// towards the open edge until only the real one is left. Dark squares close both ends.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    vec2 origin;     // where it is on the screen
    vec2 area;       // size of the screen
    float cell;      // size of a square
    float reach;     // how far the dark squares come in from each end
    float blend;     // 0 = first wallpaper, 1 = second
    float exact;     // 0 when the wallpaper moves, so only highlights are drawn
    float turned;    // 1 = the open edge is on the left, or at the top
    vec4 light;
    vec4 dark;
};
layout(binding = 1) uniform sampler2D first;
layout(binding = 2) uniform sampler2D second;
float threshold(vec2 c) {
    float v = 0.;
    ivec2 p = ivec2(mod(c, 8.));
    for (int i = 0; i < 3; i++) {
        int x = (p.x >> i) & 1, y = (p.y >> i) & 1;
        v += float((x ^ y) * 2 + y) * pow(4., float(2 - i));
    }
    return (v + .5) / 64.;
}
float random(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void main() {
    vec2 c = floor(qt_TexCoord0 * size / cell);
    vec2 middle = (c + .5) * cell;
    bool tall = size.y > size.x;
    float along = tall ? middle.y : middle.x, total = max(size.x, size.y);
    float across = tall ? middle.x / size.x : middle.y / size.y;
    if (turned > .5) across = 1. - across;

    // Squares of the wallpaper: solid at the closed edge, gone at the open one.
    vec2 at = (origin + middle) / area;
    vec3 own = (random(c) < blend ? texture(second, at) : texture(first, at)).rgb;
    float solid = 1. - smoothstep(.1, 1.05, across);
    vec4 result = vec4(own, 1.) * step(threshold(c + vec2(3., 5.)), solid) * exact;
    // A few light squares where the wallpaper is bright.
    float grey = dot(own, vec3(.299, .587, .114));
    if (threshold(c + vec2(0., 2.)) < smoothstep(.3, .95, grey) * .34 * (.25 + solid)) result = vec4(light.rgb, 1.);

    float clear = smoothstep(0., reach, min(along, total - along));
    // Cleared squares are tinted near the ends, so the first ones leave no edge.
    float ink = threshold(c) < clear ? 1. - smoothstep(0., .7, clear) : 1.;
    result = mix(result, vec4(dark.rgb, 1.), ink);
    fragColor = result * qt_Opacity;
}
