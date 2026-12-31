#version 440
// A slow ribbon across the page, drawn in squares.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;       // in pixels
    vec4 color;
    float phase;     // where along it is
    float swing;     // how far it goes up and down
};
float order(vec2 c) { // 4 by 4 ordered dither
    vec2 a = mod(c, 2.), b = mod(floor(c / 2.), 2.);
    float fine = a.x * 2. + a.y * 3. - 4. * a.x * a.y, wide = b.x * 2. + b.y * 3. - 4. * b.x * b.y;
    return (fine * 4. + wide + .5) / 16.;
}
void main() {
    vec2 at = qt_TexCoord0 * size, cell = floor(at / 6.), p = cell * 6.;
    if (at.x - p.x > 5. || at.y - p.y > 5.) { fragColor = vec4(0.); return; }
    float middle = size.y * .5;
    float a = middle + swing * sin(p.x / 290. + phase) + swing * .5 * sin(p.x / 130. + phase * 2.);
    float b = middle + swing * .9 * sin(p.x / 350. + 2. + phase * .7) - swing * .3 * sin(p.x / 170. - phase);
    float low = min(a, b), high = max(a, b), near = min(abs(p.y - a), abs(p.y - b));
    float k = near < 5. ? 1. : 0.;
    if (p.y > low && p.y < high) k = max(k, .38 - .32 * (p.y - low) / (high - low + 10.));
    if (near < 70.) k = max(k, .3 * pow(1. - near / 70., 2.));
    fragColor = k > order(cell) ? color * qt_Opacity : vec4(0.);
}
