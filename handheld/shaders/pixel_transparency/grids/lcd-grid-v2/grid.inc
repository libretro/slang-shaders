// LCD Grid v2 – Grid
// Adapted from handheld/shaders/lcd-cgwg/lcd-grid-v2.slang by cgwg.

#pragma stage vertex
layout(location = 12) flat out vec3 grid_red;
layout(location = 13) flat out vec3 grid_green;
layout(location = 14) flat out vec3 grid_blue;
layout(location = 15) flat out float grid_line_linear;
void prepareLCD() {
    grid_red = pow(vec3(global.RSUBPIX_R, global.RSUBPIX_G, global.RSUBPIX_B), vec3(2.2));
    grid_green = pow(vec3(global.GSUBPIX_R, global.GSUBPIX_G, global.GSUBPIX_B), vec3(2.2));
    grid_blue = pow(vec3(global.BSUBPIX_R, global.BSUBPIX_G, global.BSUBPIX_B), vec3(2.2));
    grid_line_linear = pow(global.PT_GRID_BRIGHTNESS, 2.2);
}
#pragma stage fragment
layout(location = 12) flat in vec3 grid_red;
layout(location = 13) flat in vec3 grid_green;
layout(location = 14) flat in vec3 grid_blue;
layout(location = 15) flat in float grid_line_linear;

layout(set = 0, binding = 6) uniform sampler2D PTIntegratedX;
layout(set = 0, binding = 7) uniform sampler2D PTIntegratedY;
vec3 gridLinear(vec3 color) {
    return pow(global.gain * color + vec3(global.blacklevel), vec3(global.gamma)) + vec3(global.ambient);
}
// Inverse of gridLinear.
vec3 gridDisplay(vec3 color) {
    vec3 encoded = pow(max(color - vec3(global.ambient), vec3(0.0)), vec3(1.0 / global.gamma));
    return (encoded - vec3(global.blacklevel)) / global.gain;
}
vec3 gridEncode(vec3 color) {
    return pow(mat3(grid_red, grid_green, grid_blue) * color, vec3(1.0 / 2.2));
}
// Fill only the uncovered subpixel area; retain the original dark-line path.
vec3 gridEncodeLines(vec3 color, vec4 left, vec4 right, vec4 vertical) {
    if (global.PT_GRID_BRIGHTNESS > 0.0) {
        vec3 coverage = (left.rgb + right.rgb) * (vertical.x + vertical.y);
        vec3 gaps = clamp(vec3(1.0) - coverage, 0.0, 1.0);
        vec3 linear = mat3(grid_red, grid_green, grid_blue) * color;
        return pow(linear + grid_line_linear * gaps, vec3(1.0 / 2.2));
    }
    return gridEncode(color);
}
void gridWeights(vec2 uv, out vec4 left, out vec4 right, out vec4 vertical) {
    ivec2 extent = ivec2(textureSize(PTIntegratedX, 0).x, textureSize(PTIntegratedY, 0).y);
    ivec2 pixel = clamp(ivec2(uv * vec2(extent)), ivec2(0), extent - 1);
    left = texelFetch(PTIntegratedX, ivec2(pixel.x, 0), 0);
    right = texelFetch(PTIntegratedX, ivec2(pixel.x, 1), 0);
    vertical = texelFetch(PTIntegratedY, ivec2(0, pixel.y), 0);
}

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    vec4 left, right, vertical;
    gridWeights(uv, left, right, vertical);
    vec3 linearColor = gridLinear(color);
    // Preserve the source shader's summation order, including non-diagonal matrices.
    vec3 weighted = linearColor * left.rgb * vertical.x + linearColor * right.rgb * vertical.y
                  + linearColor * left.rgb * vertical.y + linearColor * right.rgb * vertical.x;
    return gridEncodeLines(weighted, left, right, vertical);
}
