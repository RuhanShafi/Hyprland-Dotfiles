#version 440
// Shows a page coming in from the right, or the left, whose edge has fallen apart into blocks.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    float amount;    // 0 = nothing, 1 = all the way in
    float depth;     // how far the torn edge reaches
    float flip;      // 1 = from the left
};
layout(binding = 1) uniform sampler2D source;
float random(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void main() {
    vec2 p = floor(qt_TexCoord0 * size / 12.) * 12.;
    if (flip > .5) p.x = size.x - p.x;
    float whole = (p.x - 60. - 80. * sin(p.y / 150.) - (size.x + 160.) * (1. - amount)) / depth;
    float loose = random(floor(p / vec2(144., 36.)) + vec2(3., 0.)) * .5 + random(vec2(7., floor(p.y / 24.))) * .25 + random(p / 12.) * .25;
    fragColor = whole > 0. && whole > loose ? texture(source, qt_TexCoord0) * qt_Opacity : vec4(0.);
}
