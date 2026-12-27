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

// Mitchell-Netravali bicubic (B = C = 1/3)
float bicubic(float x)
{
    x = abs(x);
    if (x < 1.0) return (7.0 * x * x * x - 12.0 * x * x + 16.0 / 3.0) / 6.0;
    if (x < 2.0) return (-7.0 / 3.0 * x * x * x + 12.0 * x * x - 20.0 * x + 32.0 / 3.0) / 6.0;
    return 0.0;
}

// A worn or overdriven gun is slow to let go of a strong signal, so bright
// parts leave a fading tail to their right.
// Each source pixel on the left is integrated exactly over an exponential
// decay, so the tail is smooth at any length (no sampling steps).
vec3 gun_smear(float x, vec3 col)          // x: source pixels, centers at integers
{
    if (global.GUN_SMEAR <= 0.0) return col;
    // Source can be wider than the game picture (analog TV pass before this)
    float len = global.GUN_LENGTH * global.SourceSize.x * global.OriginalSize.z;
    float start = x - 3.0 * len;
    float first = floor(x + 0.5);          // pixel under the beam
    int count = int(ceil(3.0 * len)) + 1;
    vec3 tail = vec3(0.0);

    for (int i = 0; i < count; i++)
    {
        float n = first - float(i);
        float lo = max(n - 0.5, start);
        float hi = min(n + 0.5, x);
        if (hi <= lo) continue;
        float w = exp((hi - x) / len) - exp((lo - x) / len);
        vec3 s = to_linear(texture(Source, vec2((n + 0.5) * global.SourceSize.z, vTexCoord.y)).rgb);
        tail += max(s - global.GUN_THRESH, 0.0) / (1.0 - global.GUN_THRESH) * w;
    }
    tail /= 1.0 - exp(-3.0);
    return col + global.GUN_SMEAR * max(tail - col, 0.0);
}

void main()
{
    float ratio = global.SourceSize.x * global.OriginalSize.z;
    float x = vTexCoord.x * global.SourceSize.x - 0.5;
    float base = floor(x);
    bool lowpass = global.CUTOFF < 1.0;
    vec3 acc = vec3(0.0);
    float sum = 0.0;

    int reach = int(ceil(2.0 * ratio));
    for (int i = -reach - 1; i <= reach + 2; i++)
    {
        float pos = base + float(i);
        float d = (pos - x) / ratio;               // in game pixels
        vec3 c = texture(Source, vec2((pos + 0.5) * global.SourceSize.z, vTexCoord.y)).rgb;
        float w;
        if (lowpass)
            w = bicubic(d * 1.5 * global.CUTOFF);   // filtered in gamma space
        else
        {
            float t = d * global.SHARPH;
            w = exp2(-10.0 * t * t);                // fmtconv gauss, a1 = 100
            c = to_linear(c);
        }
        acc += c * w;
        sum += w;
    }
    acc /= sum;
    vec3 col = lowpass ? to_linear(acc) : max(acc, 0.0);
    FragColor = vec4(gun_smear(x, col), 1.0);
}
