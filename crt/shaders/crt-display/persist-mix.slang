#version 450
// SPDX-License-Identifier: GPL-2.0-or-later
// Adaptation to this preset: done by Jobima using claude assessment

// Persistence method ported from libretro's crt/crt-effects/phosphor-persistence
// (code from crt-geom-deluxe)
// Copyright (C) 2010-2016 cgwg, Themaister and DOLLS
// GNU General Public License, version 2 or later.
// Modified for this preset: linear light input, float state instead of bit packing.

#include "common.inc"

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
layout(set = 0, binding = 2) uniform sampler2D BEAM;
layout(set = 0, binding = 3) uniform sampler2D AFTERGLOWFeedback;   // state of the previous frame

void main()
{
    vec3 col = texture(BEAM, vTexCoord).rgb;
    vec4 old = texture(AFTERGLOWFeedback, vTexCoord);
    col += old.rgb * global.PAMP * pow(max(old.a, 1.0), -global.PPOWER);
    FragColor = vec4(col, 1.0);
}
