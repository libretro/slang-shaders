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
layout(set = 0, binding = 3) uniform sampler2D GLOW;

vec3 clip_value(vec3 x)
{
    if (global.SOFTCLIP <= 0.0) return min(x, 1.0);
    vec3 p = pow(max(x, 0.0), vec3(1.0 / global.SOFTCLIP));
    return pow(1.0 - 2.0 / (exp(min(p * 2.0, 60.0)) + 1.0), vec3(global.SOFTCLIP));
}

// Two passes of "spread the saturated energy to the neighbours": the first one
// was averaged by residual.slang (Source), GLOW is the picture itself.
void main()
{
    vec3 second = vec3(0.0);   // blurred remainder after the first pass
    for (int y = -1; y <= 1; y++)
    for (int x = -1; x <= 1; x++)
    {
        vec2 p = vTexCoord + vec2(x, y) * global.SourceSize.zw;
        vec3 r = texture(Source, p).rgb;
        second += max(r - (1.0 - clip_value(texture(GLOW, p).rgb)), 0.0);
    }
    vec3 col = min(clip_value(texture(GLOW, vTexCoord).rgb) + texture(Source, vTexCoord).rgb, 1.0);
    FragColor = vec4(min(col + second / 9.0, 1.0), 1.0);
}
