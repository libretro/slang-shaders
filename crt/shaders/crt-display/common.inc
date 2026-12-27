// SPDX-License-Identifier: GPL-2.0-or-later
//
// crt-display: CRT screen and video signal shader for RetroArch
// License: GNU GPL, version 2 or (at your option) any later version.
// Distributed without any warranty.
//
// Authors and sources:
//   Laurent de Soras (Firesledge / cretindesalpes) - original crt_display script
//   realfinder (AVS-Stuff) - source of the AVS+ high bit depth version
//   cgwg, Themaister, DOLLS (2010-2016) - phosphor persistence (GPL v2+)
//   David Hoskins (2014) - hash function (MIT)
//   guest(r), kokoko3k - ideas for raster bloom and black crush (no code)
//   claude assessment - this slang port and added features done by Jobima using claude
//
// Port of crt_display v1.0 by Laurent de Soras (Firesledge / cretindesalpes),
// AVS+ high bit depth version from realfinder/AVS-Stuff.
// RetroArch slang port and added features: done by Jobima using claude assessment
// Shared parameters and helpers for the crt_display port.
// Original AviSynth+ script: crt_display v1.0 by Firesledge
// (AVS+ high bit depth update in realfinder/AVS-Stuff).

#pragma parameter HDR_GEOMETRY "=== SCANLINES AND BEAM ===" 0.0 0.0 0.0 1.0
#pragma parameter SCANDIST "Distance between scanlines" 1.0 1.0 1.8 0.05
#pragma parameter SHARPV "Vertical sharpness" 1.0 0.5 2.0 0.05
#pragma parameter BEAMSHAPE "Beam shape" 1.0 1.0 3.0 0.1
#pragma parameter VOFF "Scanline vertical centering (-1 = auto)" -1.0 -1.0 1.0 0.05
#pragma parameter SHARPH "Horizontal beam focus" 1.0 0.5 2.0 0.05
#pragma parameter CUTOFF "Electronic low-pass cutoff (1 = off)" 1.0 0.5 1.0 0.01
#pragma parameter BLURH "Final horizontal blur (-1 = auto)" -1.0 -1.0 3.0 0.1
#pragma parameter VCS "Vertical color shift" 0.0 -0.25 0.25 0.01
#pragma parameter HDR_GUN "=== OVERDRIVEN ELECTRON GUNS ===" 0.0 0.0 0.0 1.0
#pragma parameter GUN_SMEAR "Smear to the right (0 = off)" 0.003 0.0 0.5 0.001
#pragma parameter GUN_LENGTH "Smear length (source pixels)" 4.0 0.5 24.0 0.5
#pragma parameter GUN_THRESH "Gun overload starts at brightness" 0.5 0.0 0.95 0.05
#pragma parameter HDR_SHAPE "=== SCREEN SHAPE ===" 0.0 0.0 0.0 1.0
#pragma parameter CURVE_TYPE "Shape (0 = flat, 1 = spherical, 2 = cylindrical/Trinitron)" 0.0 0.0 2.0 1.0
#pragma parameter CURVE_AMOUNT "Curvature amount" 0.08 0.0 0.3 0.01
#pragma parameter CURVE_CORNER "Rounded corners" 0.03 0.0 0.15 0.005
#pragma parameter CURVE_MASK "Curve the phosphor mask too (may add moire)" 0.0 0.0 1.0 1.0
#pragma parameter HDR_INTERLACE "=== INTERLACING ===" 0.0 0.0 0.0 1.0
#pragma parameter INTERLACE "Interlacing (-1 = auto for 480/576, 0 = off, 1 = on)" -1.0 -1.0 1.0 1.0
#pragma parameter FIELDORDER "Field order (swap if image jitters oddly)" 0.0 0.0 1.0 1.0
#pragma parameter DEFLICKER "Interlace flicker reduction" 0.0 0.0 1.0 0.05
#pragma parameter HDR_MASK "=== PHOSPHOR MASK ===" 0.0 0.0 0.0 1.0
#pragma parameter PHOSPHOR "Phosphors (-1 = auto, 0 = off, 1 = on)" -1.0 -1.0 1.0 1.0
#pragma parameter PPP "Phosphor triads per source pixel (0 = auto)" 0.0 0.0 4.0 0.05
#pragma parameter PGRID "Phosphor grid (-1 = auto, 0 = off, 1 = on)" -1.0 -1.0 1.0 1.0
#pragma parameter MASK_PIXELS "Mask width px (0=auto, 1=original, 2=green/magenta, 3+=RGB)" 0.0 0.0 6.0 1.0
#pragma parameter MASK_DEPTH "Mask strength (whole pixel widths)" 0.6 0.0 1.0 0.05
#pragma parameter CROMACLEAR "Cromaclear mask amount" 0.0 0.0 1.0 0.05
#pragma parameter MASKPP "Cromaclear units per scanline (0 = auto)" 0.0 0.0 4.0 0.05
#pragma parameter ANTIMOIRE "Moire reduction (0 = off)" 1.0 0.0 1.0 0.05
#pragma parameter HDR_COLOR "=== BRIGHTNESS AND COLOR ===" 0.0 0.0 0.0 1.0
#pragma parameter CONTRAST "Contrast (0 = auto)" 0.0 0.0 12.0 0.1
#pragma parameter CRTGAMMA "Emulated CRT gamma" 2.4 1.8 3.0 0.05
#pragma parameter SOFTCLIP "Soft clipping" 0.0 0.0 1.0 0.05
#pragma parameter GAINB "Blue gain" 1.0 0.8 1.5 0.01
#pragma parameter MIXAMT "CRT effect mix" 1.0 0.0 1.0 0.05
#pragma parameter HDR_FLYBACK "=== FLYBACK (WEAK HIGH VOLTAGE) ===" 0.0 0.0 0.0 1.0
#pragma parameter FB_BLOOM "Raster bloom: size change %" 1.0 0.0 10.0 0.25
#pragma parameter FB_PIVOT "Bloom: 0 = only grows, 1 = only shrinks" 0.5 0.0 1.0 0.05
#pragma parameter FB_LINE "Bright lines get wider %" 0.5 0.0 8.0 0.25
#pragma parameter FB_BEND "Bright lines shift sideways %" 0.0 -3.0 3.0 0.1
#pragma parameter FB_RECOVERY "Voltage recovery time (% of frame)" 4.0 0.5 25.0 0.5
#pragma parameter FB_CRUSH "Crushed blacks on bright pictures" 0.05 0.0 0.3 0.01
#pragma parameter FB_SMOOTH "Response smoothing over frames" 0.8 0.0 0.98 0.02
#pragma parameter HDR_PERSIST "=== PHOSPHOR PERSISTENCE ===" 0.0 0.0 0.0 1.0
#pragma parameter PAMP "Phosphor persistence amplitude (0 = off)" 0.04 0.0 0.2 0.01
#pragma parameter PPOWER "Phosphor decay power (higher = shorter)" 1.8 0.5 3.0 0.05
#pragma parameter HDR_GLOW "=== GLOW ===" 0.0 0.0 0.0 1.0
#pragma parameter GLOWGAIN "Glow amount" 0.0 0.0 2.0 0.05
#pragma parameter GLOWH "Glow width (triads)" 4.0 0.0 12.0 0.5
#pragma parameter GLOWV "Glow height (scanlines)" 1.0 0.0 3.0 0.25
#pragma parameter GLOWSENS "Glow sensitivity" 2.0 1.0 6.0 0.25
#pragma parameter HDR_HAL "=== HALATION ===" 0.0 0.0 0.0 1.0
#pragma parameter HALGAIN "Halation amount" 0.0 0.0 0.2 0.005
#pragma parameter HALRANGE "Halation radius (triads)" 6.0 1.0 20.0 0.5
#pragma parameter RG_THRESH "Glitch when the resolution changes by at least" 0.1 0.01 1.0 0.01

layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
    vec4 OriginalSize;
    vec4 SourceSize;
    vec4 OutputSize;
    vec4 FinalViewportSize;
    float VOFF, PPP, CUTOFF, SCANDIST, SHARPV, SHARPH, BLURH;
    float GLOWGAIN, GLOWH, GLOWV, GLOWSENS;
    float CONTRAST, CRTGAMMA, SOFTCLIP, MIXAMT, BEAMSHAPE;
    float INTERLACE, FIELDORDER, DEFLICKER;
    float PAMP, PPOWER;
    float FB_BLOOM, FB_PIVOT, FB_LINE, FB_BEND, FB_RECOVERY, FB_CRUSH, FB_SMOOTH;
    uint FrameCount;
    float PHOSPHOR, PGRID, VCS, CROMACLEAR, MASKPP, GAINB, HALGAIN, HALRANGE;
    float GUN_SMEAR, GUN_LENGTH, GUN_THRESH;
    float CURVE_TYPE, CURVE_AMOUNT, CURVE_CORNER, CURVE_MASK;
    float ANTIMOIRE, MASK_PIXELS, MASK_DEPTH;
    float RG_THRESH, OriginalFPS;
} global;

float get_sw()  { return global.FinalViewportSize.x * global.OriginalSize.z; }
float get_sh()  { return global.FinalViewportSize.y * global.OriginalSize.w; }
float get_ppp() { return global.PPP > 0.0 ? global.PPP : clamp(get_sw() * 0.5, 1.0, 2.5); }
float get_maskpp() { return global.MASKPP > 0.0 ? global.MASKPP : get_ppp(); }

bool get_phosphor()
{
    return global.PHOSPHOR < -0.5 ? get_sw() >= 1.5 : global.PHOSPHOR > 0.5;
}

bool get_pgrid()
{
    return global.PGRID < -0.5 ? get_sw() > get_ppp() * 6.0 : global.PGRID > 0.5;
}

float get_blurh()
{
    if (global.BLURH >= 0.0) return global.BLURH;
    float r = get_sw() / get_ppp();
    return abs(r - floor(r + 0.5)) < 0.0001 ? 0.0 : 1.5;
}

// Mask period in whole screen pixels, 0 = the free width of the original.
// A triad that is not a whole number of pixels wide (2.25 for a 256 wide
// picture on 1440) beats against them and makes colored vertical bands, and
// three colors do not fit in two pixels: green and magenta do.
int get_mask_px()
{
    if (!get_phosphor()) return 0;
    if (global.CURVE_MASK > 0.5 && global.CURVE_TYPE > 0.5) return 0;     // bent stripes
    int m = int(global.MASK_PIXELS + 0.5);
    if (m == 1) return 0;
    if (m > 1) return m;
    float t = get_sw() / get_ppp();
    if (t < 2.5) return 2;
    return abs(t - floor(t + 0.5)) < 0.01 ? 0 : int(t + 0.5);
}

float get_contrast()
{
    if (global.CONTRAST > 0.0) return global.CONTRAST;

    bool grid = get_pgrid() && get_phosphor();
    float inv_area = grid ? 4.0 : 3.0;
    float h_lim = max(inv_area * get_ppp() / get_sw() * 2.5, 1.0);
    float room = max(get_blurh() / 1.25, 1.0);
    float hgrid = get_phosphor() ? min(inv_area, h_lim * room) : 1.0;

    int mp = get_mask_px();
    if (mp == 2) hgrid = 2.0;
    else if (mp > 2) hgrid = 3.0;

    float vgrid = 1.0;
    if (global.CROMACLEAR > 0.0)
    {
        float tot = max(get_sh() / get_maskpp(), 1.0);
        float black = 0.25 * tot;
        float one = max(1.0 / (1.0 + floor(black) - black), 1.0);
        float v_lim = tot / (1.0 / one + tot - 1.0);
        vgrid = min(1.0 / (1.0 - 0.25 * global.CROMACLEAR), v_lim);
    }
    return hgrid * vgrid;
}

vec3 to_linear(vec3 c)
{
    c = clamp(c, 0.0, 1.0);
    vec3 lin = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
    return pow(lin, vec3(global.CRTGAMMA / 2.2));
}

vec3 to_srgb(vec3 c)
{
    c = clamp(c, 0.0, 1.0);
    return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
