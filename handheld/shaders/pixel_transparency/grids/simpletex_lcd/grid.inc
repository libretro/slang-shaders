// Simpletex LCD – Grid
// Adapted from handheld/shaders/simpletex_lcd/simpletex_lcd.slang
// by jdgleaver.
// Line weighting derived from zfast_lcd_standard.
// Original zfast_lcd_standard code copyright (C) 2017 Greg Hogan
// (SoltanGris42).
// License: GPL-2.0-or-later.
//
// The files in this folder are under the same license.

#pragma stage vertex
void prepareLCD() {
}
#pragma stage fragment
layout(set = 0, binding = 6) uniform sampler2D BACKGROUND;

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    vec2 coordinate = uv * global.OriginalSize.xy;
    vec2 distance = abs(floor(coordinate) + vec2(0.5) - coordinate);
    float d2 = max(distance.x, distance.y);
    d2 *= d2;
    float d4 = d2 * d2;
    color = pow(color, vec3(1.0 + global.DARKEN_COLOUR));
    float weight = 48.0 * (d4 - (8.0 / 3.0 * d4 * d2));
    weight *= (weight + (1.0 - weight) * global.GRID_WIDTH) * global.GRID_INTENSITY;
    float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
    weight *= luma + (1.0 - luma) * (1.0 - global.GRID_BIAS);
    color = mix(color, vec3(1.0 - global.DARKEN_GRID), weight);
    if (global.BACKGROUND_INTENSITY > 0.0) {
        vec2 paper = (floor(uv * outputSize) + vec2(0.5)) / 2048.0;
        vec3 background = texture(BACKGROUND, paper).rgb * color;
        color = mix(color, background, dot(color, vec3(0.2126, 0.7152, 0.0722)) * global.BACKGROUND_INTENSITY);
    }
    return color;
}
