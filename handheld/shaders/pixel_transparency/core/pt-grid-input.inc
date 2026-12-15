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
                          |_|                   GRID INPUT  |___/
    v3.1 by mattakins
    Copyright (C) 2025-2026 Matt Akins.
    License: MIT

    Shared input pass for every grid except Authentic GBC.
    Reconstructs game pixels and applies the grid when placement is Below.

    A grid's input.slang includes this file, then its own grid.inc, then
    pt-grid-input-main.inc.

*/

layout(std140, set = 0, binding = 0) uniform UBO {
    mat4 MVP;
    vec4 OriginalSize;
    PT_LCD_UNIFORMS
} global;
layout(push_constant) uniform Push { vec4 OutputSize; } param;
#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;
void prepareLCD();
void main() { gl_Position = global.MVP * Position; vTexCoord = TexCoord; prepareLCD(); }
