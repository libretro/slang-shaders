#version 450
// Output half of cgwg's lcd-grid-v2.slang.

layout(push_constant) uniform Push
{
    vec4 OriginalSize;
    vec4 OutputSize;
    float RSUBPIX_R;
    float RSUBPIX_G;
    float RSUBPIX_B;
    float GSUBPIX_R;
    float GSUBPIX_G;
    float GSUBPIX_B;
    float BSUBPIX_R;
    float BSUBPIX_G;
    float BSUBPIX_B;
} params;

#pragma parameter RSUBPIX_R  "Colour of R subpixel: R" 1.0 0.0 1.0 0.01
#pragma parameter RSUBPIX_G  "Colour of R subpixel: G" 0.0 0.0 1.0 0.01
#pragma parameter RSUBPIX_B  "Colour of R subpixel: B" 0.0 0.0 1.0 0.01
#pragma parameter GSUBPIX_R  "Colour of G subpixel: R" 0.0 0.0 1.0 0.01
#pragma parameter GSUBPIX_G  "Colour of G subpixel: G" 1.0 0.0 1.0 0.01
#pragma parameter GSUBPIX_B  "Colour of G subpixel: B" 0.0 0.0 1.0 0.01
#pragma parameter BSUBPIX_R  "Colour of B subpixel: R" 0.0 0.0 1.0 0.01
#pragma parameter BSUBPIX_G  "Colour of B subpixel: G" 0.0 0.0 1.0 0.01
#pragma parameter BSUBPIX_B  "Colour of B subpixel: B" 1.0 0.0 1.0 0.01

layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
} global;

#define outgamma 2.2

#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;
layout(location = 1) flat out vec3 redSubpixel;
layout(location = 2) flat out vec3 greenSubpixel;
layout(location = 3) flat out vec3 blueSubpixel;

void main()
{
    gl_Position = global.MVP * Position;
    vTexCoord = TexCoord;
    redSubpixel   = pow(vec3(params.RSUBPIX_R, params.RSUBPIX_G, params.RSUBPIX_B), vec3(outgamma));
    greenSubpixel = pow(vec3(params.GSUBPIX_R, params.GSUBPIX_G, params.GSUBPIX_B), vec3(outgamma));
    blueSubpixel  = pow(vec3(params.BSUBPIX_R, params.BSUBPIX_G, params.BSUBPIX_B), vec3(outgamma));
}

#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 1) flat in vec3 redSubpixel;
layout(location = 2) flat in vec3 greenSubpixel;
layout(location = 3) flat in vec3 blueSubpixel;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D LcdLinear;
layout(set = 0, binding = 3) uniform sampler2D LcdColumns;
layout(set = 0, binding = 4) uniform sampler2D LcdRows;

void main()
{
    ivec2 outputPixel = ivec2(vTexCoord * params.OutputSize.xy);
    vec4 left  = texelFetch(LcdColumns, ivec2(outputPixel.x, 0), 0);
    vec3 right = texelFetch(LcdColumns, ivec2(outputPixel.x, 1), 0).rgb;
    vec3 rows  = texelFetch(LcdRows, ivec2(0, outputPixel.y), 0).rgb;

    ivec2 last = ivec2(params.OriginalSize.xy) - 1;
    ivec2 cell = ivec2(round(vec2(left.a, rows.b)));
    ivec2 p0 = max(cell, ivec2(0));
    ivec2 p1 = min(cell + 1, last);

    vec3 upper = texelFetch(LcdLinear, p0, 0).rgb * left.rgb
               + texelFetch(LcdLinear, ivec2(p1.x, p0.y), 0).rgb * right;
    vec3 lower = texelFetch(LcdLinear, ivec2(p0.x, p1.y), 0).rgb * left.rgb
               + texelFetch(LcdLinear, p1, 0).rgb * right;
    vec3 grid = upper * rows.r + lower * rows.g;

    grid = clamp(mat3(redSubpixel, greenSubpixel, blueSubpixel) * grid, 0.0, 1.0);
    FragColor = vec4(pow(grid, vec3(1.0 / outgamma)), 1.0);
}
