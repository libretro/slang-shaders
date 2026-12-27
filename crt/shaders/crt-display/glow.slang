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
layout(set = 0, binding = 2) uniform sampler2D Source;    // horizontally blurred
layout(set = 0, binding = 3) uniform sampler2D PERSIST;

void main()
{
    vec3 col = texture(PERSIST, vTexCoord).rgb;

    if (global.GLOWGAIN > 0.0 && (global.GLOWH > 0.0 || global.GLOWV > 0.0))
    {
        float sigma = 0.321 * global.GLOWV * get_sh();   // output pixels
        float stp = 3.0 * sigma / 16.0;
        vec3 acc = vec3(0.0);
        float sum = 0.0;
        for (int i = -16; i <= 16; i++)
        {
            float w = exp(-0.5 * pow(float(i) * 3.0 / 16.0, 2.0));
            acc += texture(Source, vTexCoord + vec2(0.0, float(i) * stp * global.SourceSize.w)).rgb * w;
            sum += w;
        }
        // blur first, then emphasize bright areas; keep only the added light
        vec3 blurred = pow(clamp(acc / sum, 0.0, 1.0), vec3(global.GLOWSENS));
        vec3 own = pow(clamp(col, 0.0, 1.0), vec3(global.GLOWSENS));
        col += global.GLOWGAIN * max(blurred - own, 0.0);
    }
    FragColor = vec4(col, 1.0);
}
