/*
  ____  _          _
 |  _ \(_)_  _____| |
 | |_) | \ \/ / _ \ |
 |  __/| |>  <  __/ |
 |_|___|_/_/\_\___|_|
 |_   _| __ __ _ _ __  ___ _ __   __ _ _ __ ___ _ __   ___ _   _
   | || '__/ _` | '_ \/ __| '_ \ / _` | '__/ _ \ '_ \ / __| | | |
   | || | | (_| | | | \__ \ |_) | (_| | | |  __/ | | | (__| |_| |
   |_||_|  \__,_|_| |_|___/ .__/ \__,_|_|  \___|_| |_|\___|\__, |
                          |_|        FINAL COMPOSITOR MAIN  |___/
    v3.1 by mattakins
    Copyright (C) 2025-2026 Matt Akins.
    License: MIT

    Final-pass entry logic, included after the grid's own code. Combines
    transparency, optional sunlight, Accurate placement and final dither.

    Options a grid's final pass can define before its includes:
      PT_GRID_READS_SOURCE  The grid reads native neighbors through gridSource().
      PT_GRID_OPAQUE        Accurate placement outputs alpha 1.

    Grids with PT_COMPOSITOR_UNIFORMS supply their own finishGrid().

*/

#pragma stage fragment

#ifdef PT_CUSTOM_LCD
vec4 finishGrid(vec4 color) {
    if (global.PT_GRID > 0.5) {
        // Gamma-based grids require nonnegative display colour.
        color.rgb = applyGrid(max(color.rgb, vec3(0.0)), vTexCoord, param.OutputSize.xy);
#ifdef PT_GRID_OPAQUE
        color.a = 1.0;
#endif
    }
    return color;
}
#endif
#ifdef PT_LIGHT_FIELD
#include "sunlight_shimmer.inc"
#endif
#ifdef PT_CUSTOM_LCD
vec4 sampleLCD() { return texture(LCDInput, vTexCoord); }
#endif
#ifdef PT_GRID_READS_SOURCE
vec3 gridSource(vec2 uv) { return texture(Original, uv).rgb; }
#endif
void main() {
    vec3 original_pixel;
    float original_brightness;
    bool effects_enabled = renderPixelTransparency(original_pixel, original_brightness);
#ifdef PT_LIGHT_FIELD
    // Sunlight places the grid between the rainbow and the front-surface glare.
    FragColor = applyCachedSunlight(FragColor, original_pixel, original_brightness, effects_enabled);
#else
    FragColor = finishGrid(FragColor);
#endif
    // Dither whenever Pixel Transparency runs, including with Sunlight off; nothing when it is disabled.
#ifdef PT_LIGHT_FIELD
    if (effects_enabled)
#else
    if (effects_enabled && param.PT_DEFER_DITHER < 0.5)
#endif
        FragColor.rgb += (hash(floor(vTexCoord * param.OutputSize.xy) + vec2(0.5)) - 0.5) / 255.0;
}
