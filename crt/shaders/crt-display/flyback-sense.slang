#version 450
// SPDX-License-Identifier: GPL-2.0-or-later
// done by Jobima using claude assessment (written for this preset)

#include "common.inc"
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
layout(set = 0, binding = 2) uniform sampler2D Original;
layout(set = 0, binding = 3) uniform sampler2D SENSEFeedback;

// Tiny 2x256 buffer that measures how hard the high voltage supply is loaded.
// Left column: load per screen height (bright lines just above count most).
// Right column: load of the whole picture.

float lum(vec2 uv)
{
    vec3 c = pow(texture(Original, uv).rgb, vec3(2.2));
    return dot(c, vec3(0.299, 0.587, 0.114));
}

void main()
{
    float load = 0.0;
    float sum = 0.0;

    if (vTexCoord.x < 0.5)
    {
        float tau = global.FB_RECOVERY / 100.0;
        for (int k = 0; k < 16; k++)
        {
            float d = float(k) * tau / 5.0;          // covers 3 time constants
            float w = exp(-d / tau);
            float y = max(vTexCoord.y - d, 0.0);
            float row = 0.0;
            for (int i = 0; i < 32; i++)
                row += lum(vec2((float(i) + 0.5) / 32.0, y));
            load += w * row / 32.0;
            sum += w;
        }
    }
    else
    {
        for (int j = 0; j < 16; j++)
        for (int i = 0; i < 16; i++)
            load += lum((vec2(i, j) + 0.5) / 16.0);
        sum = 256.0;
    }

    load = sqrt(load / sum);    // more sensitive to medium brightness
    if (global.FrameCount > 0u)
        load = mix(load, texture(SENSEFeedback, vTexCoord).r, global.FB_SMOOTH);
    // the other channels hold the state of the resolution switch glitch
    FragColor = vec4(load, res_state(SENSEFeedback, global.OriginalSize.xy));
    if (int(gl_FragCoord.y) == 1) FragColor.g = global.OriginalFPS;
}
