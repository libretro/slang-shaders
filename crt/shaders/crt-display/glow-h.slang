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

void main()
{
    if (global.GLOWGAIN <= 0.0) { FragColor = vec4(0.0); return; }

    // sigma in output pixels
    float sigma = 0.321 * global.GLOWH / get_ppp() * get_sw();
    float stp = 3.0 * sigma / 24.0;
    vec3 acc = vec3(0.0);
    float sum = 0.0;

    for (int i = -24; i <= 24; i++)
    {
        float w = exp(-0.5 * pow(float(i) / 8.0, 2.0));
        acc += texture(Source, vTexCoord + vec2(float(i) * stp * global.SourceSize.z, 0.0)).rgb * w;
        sum += w;
    }
    FragColor = vec4(acc / sum, 1.0);
}
