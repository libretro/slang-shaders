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
                          |_|              GRID INPUT MAIN  |___/
    v3.1 by mattakins
    Copyright (C) 2025-2026 Matt Akins.
    License: MIT

    Input pass entry point, included after the grid's grid.inc.

    Options a grid's input.slang can define before its includes:
      PT_GRID_SAMPLE_CENTER  Soft samples the game pixel center.
      PT_GRID_READS_SOURCE   The grid reads native neighbors through
                             gridSource(); Soft draws gridImage().
      PT_GRID_CUSTOM_INPUT   The grid supplies its own main().

*/

#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Original;
#ifdef PT_GRID_READS_SOURCE
vec3 gridSource(vec2 uv) { return texture(Original, uv).rgb; }
#endif

#ifndef PT_GRID_CUSTOM_INPUT
void main() {
    if (global.PT_GRID > 0.5) {
        vec2 center = (floor(vTexCoord * global.OriginalSize.xy) + vec2(0.5)) * global.OriginalSize.zw;
        FragColor = vec4(texture(Original, center).rgb, 1.0);
        return;
    }
#ifdef PT_GRID_READS_SOURCE
    // These grids filter across native pixels, so Soft rebuilds them from Original.
    FragColor = vec4(gridImage(vTexCoord), 1.0);
    return;
#endif
#ifdef PT_GRID_SAMPLE_CENTER
    vec2 coord = (floor(vTexCoord * global.OriginalSize.xy) + vec2(0.5)) * global.OriginalSize.zw;
#else
    vec2 coord = vTexCoord;
#endif
    FragColor = vec4(applyGrid(texture(Original, coord).rgb, vTexCoord, param.OutputSize.xy), 1.0);
}
#endif
