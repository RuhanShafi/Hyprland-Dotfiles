#version 440
// Squares of data where a window opens or closes.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    float amount;    // 0 to 1
    float way;       // 1 = opening, 0 = closing
    float cell;      // size of a square
    float cut;       // size of the cut corners
    float seed;
    vec4 dark;
    vec4 light;
    vec4 hot;
};
float random(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 74.7) * 43758.5453); }
void main() {
    vec2 p = qt_TexCoord0 * size, edge = min(p, size - p);
    if (edge.x + edge.y < cut) { fragColor = vec4(0.); return; }
    vec2 square = floor(p / cell), block = floor(square / vec2(8., 3.));
    float y = (square.y + .5) * cell / size.y, own = random(square + 3.), wide = random(block);
    float come, go;
    if (way > .5) { // down over the window in whole blocks, then off it again, top first
        come = y * .16 + wide * .08;
        go = .3 + y * .4 + wide * .18 + own * .1;
    } else { // there at once, then it falls apart from the top
        come = -1.;
        go = y * .5 + wide * .32 + own * .16;
    }
    if (amount < come || amount > go) { fragColor = vec4(0.); return; }
    // The nearer to leaving, the more of it lights up.
    float near = 1. - clamp((go - amount) / .22, 0., 1.);
    float noise = random(square + floor(amount * 9.) * 7.);
    vec4 c = dark;
    vec2 in_square = p - square * cell;
    bool face = in_square.x < cell - 2. && in_square.y < cell - 2.;
    if (face && noise < .1 + near * .5) c = light;
    if (face && noise < near * .07) c = hot;
    fragColor = c * qt_Opacity;
}
