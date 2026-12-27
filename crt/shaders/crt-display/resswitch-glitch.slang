#version 450
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Picture shake when the game changes resolution.
// Adapted from crt-resswitch-glitch-koko (libretro slang-shaders)
// Copyright (C) 2024 Antonio Orefice <kokoko3k@gmail.com>
//
// This program is free software; you can redistribute it and/or modify it
// under the terms of the GNU General Public License as published by the Free
// Software Foundation; either version 3 of the License, or any later version.
//
// Changes (Jobima using claude assessment, 2026): the change of resolution is detected from
// a state kept by this preset instead of OriginalHistorySize#, the tilt is
// done in the fragment stage, parameters renamed.

#pragma parameter HDR_GLITCH "=== RESOLUTION SWITCH GLITCH ===" 0.0 0.0 0.0 1.0
#pragma parameter RG_ENABLE "Glitch on resolution change" 1.0 0.0 1.0 1.0
#pragma parameter RG_THRESH "Glitch when the resolution changes by at least" 0.1 0.01 1.0 0.01
#pragma parameter RG_SHAKE "Shake amplitude" 0.25 0.0 1.0 0.01
#pragma parameter RG_TILT "Tilt amplitude" 0.2 0.0 1.0 0.01
#pragma parameter RG_WOBBLE "Wobbling amplitude" 0.1 0.0 1.0 0.01
#pragma parameter RG_BAR_SIZE "Bars size" 0.5 0.0 1.0 0.01
#pragma parameter RG_BAR_SMOOTH "Bars smoothness" 1.0 0.01 1.0 0.01
#pragma parameter RG_BAR_STR "Bars strength" 0.6 0.0 1.0 0.01

layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
    vec4 OriginalSize;
    uint FrameCount;
    float OriginalFPS;
    float RG_ENABLE, RG_THRESH, RG_SHAKE, RG_TILT, RG_WOBBLE;
    float RG_BAR_SIZE, RG_BAR_SMOOTH, RG_BAR_STR;
} global;

#include "resswitch-glitch.inc"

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
layout(set = 0, binding = 3) uniform sampler2D SENSEFeedback;

const float PI = 3.141592653589793;

void main()
{
    int age = int(res_state(SENSEFeedback, global.OriginalSize.xy).z + 0.5);

    // the first frames are skipped: some cores change size while starting
    if (global.RG_ENABLE < 0.5 || age > 4 || global.FrameCount <= 10u)
    {
        FragColor = vec4(texture(Source, vTexCoord).rgb, 1.0);
        return;
    }

    // five frames of a shake that settles
    const float SHAKE[5] = float[](0.5, -1.0, 0.5, -0.5, 0.25);
    const float TILT[5] = float[](1.0, -1.0, 0.5, -0.5, 0.25);
    const float WOBBLE[5] = float[](0.001, 0.01, 0.1, 0.01, 0.001);

    float rx = global.RG_TILT * 0.2 * TILT[age];
    vec2 co = vTexCoord / (1.0 - rx * vTexCoord.y);
    bool outside = co.x > 1.0 || co.y > 1.0;               // uncovered by the tilt
    co.y += global.RG_SHAKE * SHAKE[age];

    // bright bar beyond the edge of the picture
    float size = global.RG_SHAKE * global.RG_BAR_SIZE;
    float past = co.y > 1.0 ? co.y - 1.0 : -co.y;
    float bar = 0.0;
    if (past > 0.0 && past < size)
        bar = pow(sin(PI * past / size), global.RG_BAR_SMOOTH) * global.RG_BAR_STR;

    co.x += sin(co.y * 20.0 + float(global.FrameCount) * 0.01) * global.RG_WOBBLE * WOBBLE[age];

    vec3 col = vec3(0.0);
    if (co.x >= 0.0 && co.x <= 1.0 && co.y >= 0.0 && co.y <= 1.0)
        col = texture(Source, co).rgb;
    col += bar * global.RG_BAR_STR;
    FragColor = vec4(outside ? vec3(0.0) : col, 1.0);
}
