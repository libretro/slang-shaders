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
layout(set = 0, binding = 3) uniform sampler2D HBEAM;
layout(set = 0, binding = 4) uniform sampler2D SENSE;

#include "flyback.inc"

vec2 warped;    // where the beam reads the picture; the mask does not move

// Interlacing: each field holds every other source line.
// step_ = source lines per scanline (1 progressive, 2 interlaced)
vec3 line_color(float line, float step_, float field)
{
    line = line * step_ + field;
    float y = (clamp(line, 0.0, global.OriginalSize.y - 1.0) + 0.5) * global.OriginalSize.w;
    // Blend the two nearest columns: the bloom moves the picture by fractions
    // of a pixel, and nearest sampling would repeat or drop whole columns.
    float x = warped.x * global.OutputSize.x - 0.5;    // HBEAM is as wide as the output
    float x0 = (floor(x) + 0.5) * global.OutputSize.z;
    vec3 c = mix(texture(HBEAM, vec2(x0, y)).rgb,
                 texture(HBEAM, vec2(x0 + global.OutputSize.z, y)).rgb, fract(x));

    // raised black level while the picture is bright
    float k = global.FB_CRUSH * sense_picture();
    if (k > 0.0)
        c = pow(max(pow(c, vec3(1.0 / 2.2)) - k, 0.0) / (1.0 - k), vec3(2.2));
    return c;
}

// Light emitted at height "pos" (in scanline units) by one color channel.
float beam(float pos, int ch, float step_, float field)
{
    float lines = floor(global.OriginalSize.y / step_);
    int ssy = int(min(floor(global.SCANDIST * 7.0 + 0.5), 13.0));
    int rad = int(clamp(floor((float(ssy) / global.SCANDIST - 1.0) * 0.5 + 0.5), 0.0, 3.0));
    float center = float((ssy - 7) - (ssy - 7) / 2) + 3.5;   // in sub-lines
    float vblur = global.SHARPV * global.SCANDIST / float(ssy - rad);
    float s = vblur < 1.0 ? 0.3003 / vblur : 0.0;             // gauss, a1 = 80
    float foot = float(ssy) / (get_sh() * step_);             // output pixel height
    float sigma = sqrt(s * s + foot * foot / 12.0);
    // Scanlines that do not fall on whole screen pixels, or are only two or
    // three pixels apart, beat against them. A slightly softer beam hides it.
    float pitch = get_sh() * step_;                           // pixels per scanline
    float uneven = max(smoothstep(0.02, 0.15, abs(pitch - floor(pitch + 0.5))),
                       1.0 - smoothstep(2.0, 3.0, pitch));
    uneven *= 1.0 - smoothstep(3.0, 4.5, pitch);              // wide pitches do not beat
    float soft = global.ANTIMOIRE * uneven * 0.5 * foot;
    sigma = sqrt(sigma * sigma + soft * soft);
    float part = 1.0 / float(rad * 2 + 1);
    float line = floor(pos);
    float total = 0.0;

    for (int l = -1; l <= 1; l++)
    {
        float cur = line + float(l);
        if (cur < 0.0 || cur >= lines) continue;
        float v = line_color(cur, step_, field)[ch];
        float ysub = (pos - cur) * float(ssy);
        float lo = 0.0;

        // The brighter the pixel, the wider the beam.
        for (int k = 0; k <= rad; k++)
        {
            float hi = k == rad ? 1.0 : pow(float(2 * k + 1) * part, 1.0 / global.BEAMSHAPE);
            float z = clamp(v - lo, 0.0, hi - lo) * (k == 0 ? 1.0 : 0.5);
            lo = hi;
            float a = (ysub - center - float(k)) / sigma;
            float g = exp(-0.5 * a * a);
            if (k > 0)
            {
                float b = (ysub - center + float(k)) / sigma;
                g += exp(-0.5 * b * b);
            }
            total += z * g;
        }
    }
    return total * float(ssy) / (sigma * 2.5066283);
}

// Beam color of one field (or of the whole frame when progressive).
// pos is in source lines.
vec3 field_color(float pos, float step_, float field)
{
    float sh = get_sh() * step_;               // output pixels per scanline
    float voff = global.VOFF > -0.5 ? global.VOFF : (abs(sh - 3.0) < 0.001 ? 0.25 : 0.5);
    float center_dst = sh * 0.5 + voff;
    float shift = (floor(center_dst + 0.5) - center_dst) / sh;
    float p = step_ > 1.0 ? (pos - field + 0.5) / step_ : pos;
    p += shift;
    return vec3(beam(p + global.VCS, 0, step_, field),
                beam(p, 1, step_, field),
                beam(p - global.VCS, 2, step_, field));
}

// Integral of a stripe [start, start + w) repeated with period 1, from 0 to x
float stripe_int(float x, float start, float w)
{
    return floor(x) * w + clamp(fract(x) - start, 0.0, w);
}

// Integral of the black bars (25% of each period) from 0 to y, in periods
float bar_int(float y)
{
    return floor(y) * 0.25 + min(fract(y), 0.25);
}

void main()
{
    float sh = get_sh();
    vec2 face = tube_curve(vTexCoord);
    warped = flyback_warp(face);
    vec2 mask_uv = global.CURVE_MASK > 0.5 ? face : vTexCoord;
    float pos = warped.y * global.OriginalSize.y;
    float screen_pos = mask_uv.y * global.OriginalSize.y;
    float h = global.OriginalSize.y;
    bool interlaced = global.INTERLACE < -0.5 ? (h > 400.0 && h <= 600.0) : global.INTERLACE > 0.5;

    vec3 col;
    if (interlaced)
    {
        float field = mod(float(global.FrameCount % 2u) + global.FIELDORDER, 2.0);
        col = field_color(pos, 2.0, field);
        if (global.DEFLICKER > 0.0)
        {
            vec3 other = field_color(pos, 2.0, 1.0 - field);
            col = mix(col, 0.5 * (col + other), global.DEFLICKER);
        }
    }
    else
        col = field_color(pos, 1.0, 0.0);

    // Aperture grille, Cromaclear bars and final horizontal blur
    bool phosphor = get_phosphor();
    float ppp = get_ppp();
    float maskpp = get_maskpp();
    float stripe = 1.0 / 3.0 - (phosphor && get_pgrid() ? 1.0 / 12.0 : 0.0);
    float sigma = 0.321 * get_blurh();               // output pixels
    float dx = ppp / get_sw();                       // one output pixel, in triads
    float x = mask_uv.x * global.OriginalSize.x * ppp;
    int n = sigma > 0.0 ? 8 : 0;
    int mp = get_mask_px();
    if (mp > 0)
    {
        // stripes locked to the screen pixels, not blurred
        n = 0;
        dx = 1.0 / float(mp);
        x = gl_FragCoord.x * dx;
        stripe = 1.0 / 3.0;
    }
    vec3 mask = vec3(0.0);
    float sum = 0.0;

    for (int i = -n; i <= n; i++)
    {
        float t = n > 0 ? float(i) * 3.0 / float(n) : 0.0;
        float w = exp(-0.5 * t * t);
        float xs = x + t * sigma * dx;
        vec3 m = vec3(1.0);
        if (mp == 2)
            m = mod(floor(gl_FragCoord.x), 2.0) < 0.5 ? vec3(1.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
        else if (phosphor)
        {
            float a = xs - 0.5 * dx;
            float b = xs + 0.5 * dx;
            for (int c = 0; c < 3; c++)
                m[c] = (stripe_int(b, float(c) / 3.0, stripe) - stripe_int(a, float(c) / 3.0, stripe)) / dx;
        }
        if (mp > 0)     // softer stripes, same average
            m = mix(vec3(mp == 2 ? 0.5 : 1.0 / 3.0), m, global.MASK_DEPTH);
        if (global.CROMACLEAR > 0.0)
        {
            float odd = mod(floor(xs), 2.0);
            float y = screen_pos * maskpp - 0.25 - 0.5 * odd;
            float h = maskpp / sh;
            float cover = (bar_int(y + 0.5 * h) - bar_int(y - 0.5 * h)) / h;
            m *= 1.0 - global.CROMACLEAR * cover;
        }
        mask += m * w;
        sum += w;
    }

    col *= mask / sum * get_contrast() * inside(warped) * tube_edge(face);
    col.b *= global.GAINB;
    FragColor = vec4(col, 1.0);       // may exceed 1.0, handled by the next pass
}
