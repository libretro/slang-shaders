// LCD3x – Grid
// Adapted from handheld/shaders/lcd3x.slang by Gigaherz.
// License: Public domain.
//
// The files in this folder are under the same license.

#pragma stage vertex
void prepareLCD() {
}
#pragma stage fragment

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    vec2 angle = uv * (vec2(3.141592654) * vec2(2.0) * global.OriginalSize.xy);
    const vec3 offsets = vec3(3.141592654) * vec3(0.5, 0.5 - 2.0 / 3.0, 0.5 - 4.0 / 3.0);
    float y = (global.brighten_scanlines + sin(angle.y)) / (global.brighten_scanlines + 1.0);
    vec3 x = (global.brighten_lcd + sin(angle.x + offsets)) / (global.brighten_lcd + 1.0);
    return y * x * (color - vec3(global.PT_GRID_BRIGHTNESS))
         + vec3(global.PT_GRID_BRIGHTNESS);
}
