#version 440
// The old workspace smears along the rail's direction and falls apart, uncovering the new one.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    float way;       // 1 = to a workspace further down the rail, -1 = further up
    float amount;    // 0 = the old workspace, 1 = nothing left of it
    float cell;      // size of a square
    float seed;
};
layout(binding = 1) uniform sampler2D source;
float random(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 74.7) * 43758.5453); }
void main() {
    vec2 p = qt_TexCoord0 * size, square = floor(p / cell), block = floor(square / vec2(8., 3.));
    float y = (square.y + .5) * cell / size.y;
    // The new one comes in from the side it is on. Whole blocks go early or late.
    float far = way > 0. ? 1. - y : y;
    float start = far * .5 + random(block) * .16;
    float own = clamp((amount - start) / .34, 0., 1.);
    float pull = own * own * (90. + 260. * random(vec2(block.x, floor(block.y / 3.)) + 17.));
    vec2 at = p + vec2(0., way * floor(pull / cell) * cell);
    // Blocks that have come loose lose detail as well.
    if (own > .35 && random(block + 5.) > .5) at = (floor(at / cell) + .5) * cell;
    vec4 c = texture(source, clamp(at / size, 0., 1.));
    float left = step(own, random(square + 3.) * .55 + .42) * step(own, .999);
    fragColor = c * left * qt_Opacity;
}
