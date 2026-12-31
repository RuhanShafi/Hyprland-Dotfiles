#version 440
// Builds a panel out of blocks, starting from one side, or takes it apart again.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    vec2 from;       // side it starts from: (-1,0) left, (0,-1) top
    float amount;    // 0 = nothing, 1 = complete
    float cell;      // size of a square
    float seed;
};
layout(binding = 1) uniform sampler2D source;
float random(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 74.7) * 43758.5453); }
void main() {
    vec2 p = qt_TexCoord0 * size, square = floor(p / cell), block = floor(square / vec2(4., 2.));
    vec2 uv = (square + .5) * cell / size;
    float far = abs(from.x) > .5 ? (from.x < 0. ? uv.x : 1. - uv.x) : (from.y < 0. ? uv.y : 1. - uv.y);
    // Blocks arrive in a wave with ragged edges, then settle into place.
    float start = far * .45 + random(block) * .2 + random(square + 9.) * .1;
    float own = clamp((amount - start) / .25, 0., 1.);
    float away = 1. - own * own * (3. - 2. * own);
    vec2 drag = from * cell * 10. * away * (.4 + random(block + 17.));
    drag += (vec2(random(block + 31.), random(block + 53.)) - .5) * cell * 5. * away;
    vec2 at = (p - floor(drag)) / size;
    vec4 c = at.x < 0. || at.y < 0. || at.x > 1. || at.y > 1. ? vec4(0.) : texture(source, at);
    fragColor = c * step(.001, own) * qt_Opacity;
}
