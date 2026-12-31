#version 450
// Horizontal weights of cgwg's lcd-grid-v2.slang, one column per output pixel.
// Row 0: weights of the left DS pixel in rgb, its x coordinate in a.
// Row 1: weights of the right DS pixel in rgb.
// The coordinate is stored so the compose pass cannot round to a different DS
// pixel than the one these weights were computed for.

layout(push_constant) uniform Push
{
    vec4 OriginalSize;
    vec4 OutputSize;
    float BGR;
} params;

#pragma parameter BGR        "BGR"                     0 0 1 1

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

// integral of (1 - x^2 - x^4 + x^6)^2
const float coeffs_x[7] = float[](1.0, -2.0/3.0, -1.0/5.0, 4.0/7.0, -1.0/9.0, -2.0/11.0, 1.0/13.0);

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
    float x = vTexCoord.x * params.OriginalSize.x - 0.4999;
    float left = floor(x);
    float subpix = (x - left) * 3.0;
    float width = params.OriginalSize.x * params.OutputSize.z * 3.0;

    bool leftRow = vTexCoord.y < 0.5;
    float first = leftRow ? 1.0 : -2.0;
    vec3 weights = vec3(intsmear(subpix + first,       width, 1.5, coeffs_x),
                        intsmear(subpix + first - 1.0, width, 1.5, coeffs_x),
                        intsmear(subpix + first - 2.0, width, 1.5, coeffs_x));
    if (params.BGR > 0.5)
        weights = weights.bgr;

    // Zero the weight of a DS pixel outside the screen; the compose pass clamps its fetch.
    bool inside = leftRow ? left >= 0.0 : left + 1.0 < params.OriginalSize.x;
    FragColor = vec4(inside ? weights : vec3(0.0), left);
}
