#version 450
// Vertical weights of cgwg's lcd-grid-v2.slang, one row per output pixel.
// r: weight of the upper DS pixel, g: weight of the lower one, b: y coordinate
// of the upper one, stored for the same reason as in grid-columns.slang.

layout(push_constant) uniform Push
{
    vec4 OriginalSize;
    vec4 OutputSize;
} params;

layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
} global;

#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;

void main()
{
    gl_Position = global.MVP * Position;
    vTexCoord = TexCoord;
}

#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;

// integral of (1 - 2x^4 + x^6)^2
const float coeffs_y[7] = float[](1.0,      0.0, -4.0/5.0, 2.0/7.0,  4.0/9.0, -4.0/11.0, 1.0/13.0);

float intsmear_func(float z, float coeffs[7])
{
    float z2 = z*z;
    float zn = z;
    float ret = 0.0;
    for (int i = 0; i < 7; i++) {
        ret += zn*coeffs[i];
        zn *= z2;
    }
    return ret;
}

float intsmear(float x, float dx, float d, float coeffs[7])
{
    float zl = clamp((x-dx*0.5)/d,-1.0,1.0);
    float zh = clamp((x+dx*0.5)/d,-1.0,1.0);
    return d * ( intsmear_func(zh,coeffs) - intsmear_func(zl,coeffs) )/dx;
}

void main()
{
    float y = vTexCoord.y * params.OriginalSize.y - 0.4999;
    float upper = floor(y);
    float subpix = y - upper;
    float height = params.OriginalSize.y * params.OutputSize.w;

    float upperWeight = upper >= 0.0 ? intsmear(subpix, height, 0.63, coeffs_y) : 0.0;
    float lowerWeight = upper + 1.0 < params.OriginalSize.y
        ? intsmear(subpix - 1.0, height, 0.63, coeffs_y) : 0.0;
    FragColor = vec4(upperWeight, lowerWeight, upper, 1.0);
}
