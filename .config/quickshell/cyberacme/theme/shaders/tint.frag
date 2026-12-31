#version 440
// Paints the shape of an image in one colour, whatever colours the image has.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    fragColor = color * texture(source, qt_TexCoord0).a * qt_Opacity;
}
