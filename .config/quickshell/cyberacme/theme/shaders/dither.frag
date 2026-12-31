#version 440
// Breaks an image into squares. One ordered 8x8 pattern decides which squares show.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 cells;      // squares across and down
    vec2 fade;       // direction the squares thin out: (1,0) right, (0,1) down, (0,0) none
    vec4 light;
    vec4 dark;
    float colour;    // 0 = only light and dark, 1 = the image's colours with light squares in bright areas
    float ends;      // 1 = fade at both ends of the longer side instead
    vec2 crop;       // how much of the image is shown, from its middle
    float blend;     // 0 = first image, 1 = second. In between while the wallpaper changes
};
layout(binding = 1) uniform sampler2D first;
layout(binding = 2) uniform sampler2D second;

// 0 to 63, from the usual recursive pattern
float bayer(vec2 c) {
    float v = 0.;
    ivec2 p = ivec2(mod(c, 8.));
    for (int i = 0; i < 3; i++) {
        int x = (p.x >> i) & 1, y = (p.y >> i) & 1;
        v += float((x ^ y) * 2 + y) * pow(4., float(2 - i));
    }
    return v;
}
float threshold(vec2 c) { return (bayer(c) + .5) / 64.; }

void main() {
    vec2 cell = floor(qt_TexCoord0 * cells);
    vec2 uv = (cell + .5) / cells;
    vec2 at = (uv - .5) * crop + .5;
    vec3 c = mix(texture(first, at).rgb, texture(second, at).rgb, blend);
    float grey = dot(c, vec3(.299, .587, .114));

    // How solid the strip is here, from 0 to 1
    float solid = 1.;
    if (ends > .5) {
        float along = cells.y > cells.x ? uv.y : uv.x;
        solid = smoothstep(0., .42, min(along, 1. - along));
    } else if (fade != vec2(0.)) {
        float along = dot(uv, abs(fade));
        if (fade.x + fade.y < 0.) along = 1. - along;
        solid = 1. - smoothstep(0., 1., along);
    }
    float shown = step(threshold(cell), solid);

    vec3 two = grey > threshold(cell + vec2(1., 2.)) * .8 + .1 ? light.rgb : dark.rgb;
    vec3 own = grey > threshold(cell + vec2(0., 2.)) * .7 + .35 ? light.rgb : c;
    vec3 square = mix(two, own, colour);
    // The squares sink into the background as they thin out, so the last ones leave no edge.
    square = mix(dark.rgb, square, smoothstep(0., .7, solid));
    fragColor = vec4(square, 1.) * shown * qt_Opacity;
}
