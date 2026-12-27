#version 450
// SPDX-License-Identifier: GPL-2.0-or-later
// Port of crt_display v1.0 by Laurent de Soras (Firesledge / cretindesalpes),
// AVS+ high bit depth version from realfinder/AVS-Stuff.
// RetroArch slang port and added features: done by Jobima using claude assessment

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
layout(set = 0, binding = 2) uniform sampler2D Source;

vec3 clip_value(vec3 x)
{
    if (global.SOFTCLIP <= 0.0) return min(x, 1.0);
    vec3 p = pow(max(x, 0.0), vec3(1.0 / global.SOFTCLIP));
    return pow(1.0 - 2.0 / (exp(min(p * 2.0, 60.0)) + 1.0), vec3(global.SOFTCLIP));
}

// Part of the spread: the energy above white around each pixel, averaged.
void main()
{
    vec3 r = vec3(0.0);
    for (int j = -1; j <= 1; j++)
    for (int i = -1; i <= 1; i++)
    {
        vec3 raw = texture(Source, vTexCoord + vec2(i, j) * global.SourceSize.zw).rgb;
        r += max(raw - clip_value(raw), 0.0);
    }
    FragColor = vec4(r / 9.0, 1.0);
}
