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
layout(set = 0, binding = 2) uniform sampler2D Source;              // beam through the mask
layout(set = 0, binding = 3) uniform sampler2D AFTERGLOWFeedback;   // this pass, previous frame

// rgb = last light that was brighter than what remained, a = its age in frames
void main()
{
    vec3 cur = clamp(texture(Source, vTexCoord).rgb, 0.0, 1.0);
    vec4 old = texture(AFTERGLOWFeedback, vTexCoord);
    vec3 lum = vec3(0.299, 0.587, 0.114);

    float t = old.a + 1.0;
    float left = t > 1023.0 ? 0.0 : dot(old.rgb, lum) * pow(t, -global.PPOWER);

    FragColor = dot(cur, lum) >= left ? vec4(cur, 1.0) : vec4(old.rgb, t);
}
