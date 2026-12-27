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
#include "halation.inc"
layout(set = 0, binding = 2) uniform sampler2D Source;
layout(set = 0, binding = 3) uniform sampler2D SPREAD;
layout(set = 0, binding = 4) uniform sampler2D Original;
layout(set = 0, binding = 5) uniform sampler2D SENSE;

#include "flyback.inc"

void main()
{
    vec3 col = texture(SPREAD, vTexCoord).rgb;
    if (global.HALGAIN > 0.0)
        col = min(col + global.HALGAIN * hal_blur(Source, vTexCoord, vec2(0.0, global.SourceSize.w)), 1.0);

    if (global.MIXAMT < 1.0)
    {
        vec2 face = tube_curve(vTexCoord);
        vec2 p = flyback_warp(face);
        vec2 uv = (floor(p * global.OriginalSize.xy) + 0.5) * global.OriginalSize.zw;
        col = mix(to_linear(texture(Original, uv).rgb) * inside(p) * tube_edge(face), col, global.MIXAMT);
    }
    // glow and halation come after the curve: keep them inside the glass
    col *= tube_edge(tube_curve(vTexCoord));
    FragColor = vec4(to_srgb(col), 1.0);
}
