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

void main()
{
    vec3 c = global.HALGAIN > 0.0
        ? hal_blur(Source, vTexCoord, vec2(global.SourceSize.z, 0.0))
        : vec3(0.0);
    FragColor = vec4(c, 1.0);
}
