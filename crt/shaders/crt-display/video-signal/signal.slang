#version 450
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
// done by Jobima using claude assessment (written for this preset)

// Video connection between the machine and the screen, all in one pass.
// For Composite and RF every output pixel builds the composite signal around
// itself and demodulates it (NTSC or PAL), so dot crawl, color bleeding and
// false colors come from the signal itself.

#pragma parameter HDR_SIGNAL "=== VIDEO CONNECTION ===" 0.0 0.0 0.0 1.0
#pragma parameter SIG_TYPE "0 RAW,1 VGA,2 SCART,3 Component,4 S-Video,5 Composite,6 RF" 5.0 0.0 6.0 1.0
#pragma parameter TV_STANDARD "Color system (0 auto NTSC/PAL, 1 NTSC, 2 PAL, 3 SECAM)" 0.0 0.0 3.0 1.0
#pragma parameter TV_SYSTEM "NTSC machine (0 = generic, 1 = Genesis, 2 = CGA/Apple II)" 0.0 0.0 2.0 1.0
#pragma parameter TV_PHASE "NTSC color phase (0 = auto by width, 2 or 3 lines)" 0.0 0.0 3.0 1.0
#pragma parameter HDR_COMPOSITE "=== COMPOSITE / RF / S-VIDEO ===" 0.0 0.0 0.0 1.0
#pragma parameter TV_ARTIFACTS "Dot patterns in brightness (0 = none)" 0.4 0.0 1.0 0.05
#pragma parameter TV_COLOR "Coloring strength (waterfalls, fine detail)" 0.25 0.0 1.0 0.05
#pragma parameter TV_CHROMAW "Color bleeding (filter width, cycles)" 3.0 2.0 8.0 1.0
#pragma parameter TV_LUMAW "Luma filter width (cycles, lower = sharper)" 2.0 1.0 4.0 1.0
#pragma parameter TV_HFSOFT "Extra smoothing of fine detail (dithering)" 0.6 0.0 1.0 0.05
#pragma parameter TV_SHARP "Luma sharpness" 0.2 0.0 2.0 0.05
#pragma parameter TV_SAT "Color saturation" 1.0 0.0 2.0 0.05
#pragma parameter TV_HUE "Hue / phase error (degrees)" 0.0 -45.0 45.0 1.0
#pragma parameter TV_CARRIER "Color carrier frequency multiplier" 1.0 0.5 2.0 0.01
#pragma parameter TV_CRAWL "Dot crawl movement (0 = still)" 1.0 0.0 1.0 1.0
#pragma parameter TV_COMB "NTSC comb filter (less dot crawl and rainbows)" 1.0 0.0 1.0 0.05
#pragma parameter TV_DELAYLINE "PAL delay line (averages two lines)" 1.0 0.0 1.0 1.0
#pragma parameter OSD "Show the mode on screen after a change" 1.0 0.0 1.0 1.0
#pragma parameter OSD_TIME "On-screen text time (seconds)" 3.0 1.0 4.0 0.5
#pragma parameter SECAM_FIRE "SECAM fire (red/blue flares after sharp edges)" 0.2 0.0 1.0 0.05
#pragma parameter SECAM_FIRELEN "SECAM fire length (source pixels)" 10.0 2.0 24.0 1.0
#pragma parameter HDR_OTHER "=== RF, VGA AND SCART ===" 0.0 0.0 0.0 1.0
#pragma parameter RF_NOISE "RF noise (snow)" 0.025 0.0 0.2 0.005
#pragma parameter RF_SOFT "RF extra softness" 0.2 0.0 1.0 0.05
#pragma parameter SCART_SOFT "SCART cable softness" 0.4 0.0 1.0 0.05
#pragma parameter VGA_SOFT "VGA cable softness" 0.25 0.0 1.0 0.05
#pragma parameter COMPONENT_SOFT "Component cable softness" 0.5 0.0 1.0 0.05
#pragma parameter SVIDEO_SOFT "S-Video cable softness" 0.65 0.0 1.0 0.05

layout(std140, set = 0, binding = 0) uniform UBO
{
    float OriginalFPS;
    mat4 MVP;
    vec4 OriginalSize;
    uint FrameCount;
    float SIG_TYPE, TV_STANDARD, TV_SYSTEM, TV_PHASE, OSD, OSD_TIME, TV_ARTIFACTS, TV_COLOR, TV_CHROMAW;
    float TV_LUMAW, TV_SHARP, TV_SAT, TV_HUE, TV_CARRIER, TV_CRAWL, TV_COMB;
    float TV_DELAYLINE, RF_NOISE, VGA_SOFT, RF_SOFT, SCART_SOFT, TV_HFSOFT, SECAM_FIRE, SECAM_FIRELEN;
    float COMPONENT_SOFT, SVIDEO_SOFT;
} global;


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
layout(set = 0, binding = 3) uniform sampler2D SIGNALFeedback;
layout(set = 0, binding = 4) uniform sampler2D SENSEFeedback;
layout(set = 0, binding = 5) uniform sampler2D OSDLUT;
bool rate_changed(sampler2D previous)
{
    float old = texelFetch(previous, ivec2(0, 1), 0).g;
    return old > 1.0 && abs(global.OriginalFPS - old) > 5.0;
}

const float TAU = 6.28318530718;
const int SPC = 8;                       // signal samples per carrier cycle

// 0 = NTSC, 1 = PAL. Automatic: 288 or 576 lines (and other heights in those
// ranges) are PAL, 240 / 480 style heights are NTSC.
bool is_pal()
{
    int s = int(global.TV_STANDARD + 0.5);
    if (s != 0) return s == 2;
    // automatic: a 50 Hz core, or a picture height only PAL machines use
    float h = global.OriginalSize.y;
    bool fifty = global.OriginalFPS > 45.0 && global.OriginalFPS < 55.0;
    return fifty || (h > 250.0 && h <= 300.0) || (h > 500.0 && h <= 600.0);
}

// SECAM is never chosen automatically
bool is_secam() { return int(global.TV_STANDARD + 0.5) == 3; }

float carrier_cycles() { return is_secam() ? 225.0 : is_pal() ? 230.5 : 188.0; }

// noise that stays fixed inside a frame
// hash13 from "Hash without Sine", Copyright (c) 2014 David Hoskins, MIT license
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions: The above copyright
// notice and this permission notice shall be included in all copies or
// substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS",
// WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO
// THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
// NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
// FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
// TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR
// THE USE OR OTHER DEALINGS IN THE SOFTWARE.
float hash(vec3 p)
{
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.x + p.y) * p.z);
}

vec3 to_yuv(vec3 c)
{
    float y = dot(c, vec3(0.299, 0.587, 0.114));
    return vec3(y, 0.492 * (c.b - y), 0.877 * (c.r - y));
}

vec3 to_rgb(vec3 v)
{
    float r = v.x + v.z / 0.877;
    float b = v.x + v.y / 0.492;
    float g = (v.x - 0.299 * r - 0.114 * b) / 0.587;
    return vec3(r, g, b);
}

// x in source pixels, line = source row
vec3 source_yuv(float x, float line)
{
    float px = clamp(floor(x), 0.0, global.OriginalSize.x - 1.0);
    vec2 uv = (vec2(px, line) + 0.5) * global.OriginalSize.zw;
    return to_yuv(texture(Source, uv).rgb);
}

// Pictures this tall are interlaced on a real set: the lines that follow each
// other on the screen belong to different fields, so the carrier phase, the
// comb filter and the delay lines work on every second line.
float field_step()
{
    float h = global.OriginalSize.y;
    return h > 400.0 && h <= 600.0 ? 2.0 : 1.0;
}

// Decodes one line at position x. Returns Y, U, V.
vec3 decode(float x, float line)
{
    bool pal = is_pal();
    bool rf = global.SIG_TYPE > 5.5;
    bool secam = is_secam();
    float cpp = carrier_cycles() * global.OriginalSize.z;        // carrier cycles per pixel
    float line_step = pal ? 0.75 : 0.5, frame_step = pal ? 0.25 : 0.5;

    // These machines start every line at the same carrier phase, which is why
    // their patterns turn into steady colors.
    int machine = pal || secam ? 0 : int(global.TV_SYSTEM + 0.5);
    float width = global.OriginalSize.x;
    // NTSC: machines with 256 pixel wide pictures (NES, SNES) repeat the carrier
    // phase every 3 lines, those with 320 pixels every 2 lines.
    if (!pal && !secam && (global.TV_PHASE > 2.5 || (global.TV_PHASE < 0.5 && width < 288.0)))
        line_step = 1.0 / 3.0;
    if (machine == 1)
        cpp = width > 288.0 ? 8.0 / 15.0 : 2.0 / 3.0;           // 6.7 / 5.4 MHz pixels
    else if (machine == 2)
        cpp = width >= 560.0 ? 0.25 : 0.5;                      // 14.3 / 7.2 MHz pixels
    if (machine != 0)
        line_step = frame_step = 0.0;

    cpp *= global.TV_CARRIER;
    float frame = global.TV_CRAWL > 0.5 ? float(global.FrameCount % 4u) : 0.0;
    float step_ = field_step();
    float fline = floor(line / step_);                      // line within its field
    float field = mod(line, step_);
    float start = fract(fline * line_step + field * 0.5 * line_step + frame * frame_step);
    float sw = pal && mod(fline, 2.0) > 0.5 ? -1.0 : 1.0;         // PAL: V flips on every line
    if (secam)      // phase is reversed on every third line and every other frame
        start = fract((mod(fline, 3.0) < 0.5 ? 0.5 : 0.0) + 0.5 * mod(frame, 2.0));
    float err = secam ? 0.0 : radians(global.TV_HUE);            // FM ignores phase errors

    float lw = floor(global.TV_LUMAW + 0.5);
    float cw = floor(global.TV_CHROMAW + 0.5);
    float wide = lw + 2.0;
    int n = int(max(cw, wide)) * SPC / 2;

    // The NTSC carrier is slower than the PAL one, so the same filter width in
    // cycles covers more pixels and fills in small shapes on high resolution
    // pictures. There the NTSC brightness filter is made half as wide, and the
    // color carrier it then lets through is taken out separately.
    float narrow = pal || secam || machine == 2 ? 0.0 : smoothstep(384.0, 512.0, global.OriginalSize.x);
    lw *= mix(1.0, 0.5, narrow);
    wide *= mix(1.0, 0.5, narrow);        // the sharpness reference too
    float leak = 0.0;

    float y = 0.0, ysum = 0.0, ysoft = 0.0, ssum = 0.0, clean_y = 0.0;
    vec2 uv = vec2(0.0), clean_uv = vec2(0.0);
    float csum = 0.0;

    for (int i = -n; i <= n; i++)
    {
        float d = float(i) / float(SPC);                   // in carrier cycles
        float px = x + d / cpp;
        vec3 s = source_yuv(px, line);
        float phase = TAU * (px * cpp + start);
        vec2 carrier = vec2(sin(phase), sw * cos(phase));
        // SECAM sends color as frequency changes of a small carrier
        float signal = s.x + (secam ? 0.1 * carrier.x : dot(s.yz, carrier));
        // Brightness loses more the finer the detail is: a single-pixel
        // pattern goes first, wider shapes are hardly touched. The color
        // signal is left alone, so false colors keep their strength.
        float soft = global.TV_HFSOFT *
            (0.5 * (source_yuv(px - 0.5, line).x + source_yuv(px + 0.5, line).x) - s.x);
        float luma_in = signal + soft;
        float combed = 0.0;                     // share of color the comb removed
        // for SECAM only the brightness detail that disturbs the color is demodulated
        float chroma_in = secam ? s.x : signal;
        // Comb filter: the carrier is inverted on the line above, so the sum
        // of two lines gives luma and the difference gives color. It is only
        // used where both lines look alike.
        if (!pal && !secam && global.TV_COMB > 0.0 && line >= step_ && line_step == 0.5)
        {
            vec3 a = source_yuv(px, line - step_);
            float above = a.x - dot(a.yz, carrier);
            float k = global.TV_COMB * (1.0 - smoothstep(0.02, 0.2, length(s - a)));
            luma_in = mix(signal, 0.5 * (signal + above), k) + soft;
            combed = k;
            chroma_in = mix(signal, 0.5 * (signal - above), k);
        }
        if (rf && global.RF_NOISE > 0.0)
        {
            float t = float(global.FrameCount % 1024u);
            float grain = hash(vec3(floor(px * cpp * 4.0), line, t)) - 0.5;
            luma_in += 2.0 * global.RF_NOISE * grain;
            chroma_in += 2.0 * global.RF_NOISE * grain;
        }

        // Hann windows a whole number of cycles wide cancel the carrier
        if (abs(d) < 0.5 * lw)
        {
            float w = 0.5 + 0.5 * cos(TAU * d / lw);
            y += luma_in * w;
            clean_y += (s.x + soft) * w;
            ysum += w;
            leak += (1.0 - combed) * dot(s.yz, carrier) * w;
        }
        if (abs(d) < 0.5 * wide)
        {
            float w = 0.5 + 0.5 * cos(TAU * d / wide);
            ysoft += luma_in * w;
            ssum += w;
        }
        if (abs(d) < 0.5 * cw)
        {
            float w = 0.5 + 0.5 * cos(TAU * d / cw);
            vec2 ref = vec2(sin(phase + err), sw * cos(phase + err));
            uv += 2.0 * chroma_in * ref * w;
            clean_uv += s.yz * w;
            csum += w;
        }
    }

    y -= narrow * leak;
    y /= ysum;
    y += global.TV_SHARP * (y - ysoft / ssum);
    float soft_y = ysoft / ssum;
    uv /= csum;
    clean_y /= ysum;
    clean_uv /= csum;

    float color = machine == 2 ? min(2.0 * global.TV_COLOR, 1.0) : global.TV_COLOR;
    float luma = mix(clean_y, y, global.TV_ARTIFACTS);
    if (rf)
        luma = mix(luma, soft_y, global.RF_SOFT);       // a little less bandwidth
    return vec3(luma, secam ? clean_uv + color * uv : mix(clean_uv, uv, color));
}

// S-Video and Component keep brightness apart from color, so only the color
// loses detail.
vec3 separate(float x, float line, float cycles, float soft)
{
    float cpp = carrier_cycles() * global.OriginalSize.z;
    float span = cycles / cpp;                       // color filter width, pixels
    vec2 uv = vec2(0.0);
    float sum = 0.0;
    for (int i = -12; i <= 12; i++)
    {
        float d = float(i) / 26.0;
        float w = 0.5 + 0.5 * cos(TAU * d);
        uv += source_yuv(x + d * span, line).yz * w;
        sum += w;
    }
    // the cable also takes some of the finest brightness detail
    float side = 0.5 * (source_yuv(x - 0.5, line).x + source_yuv(x + 0.5, line).x);
    return vec3(mix(source_yuv(x, line).x, side, soft), uv / sum);
}

// SECAM sends blue difference and red difference on alternate lines; the set
// takes the missing one from the line above.
vec3 secam_lines(vec3 here, vec3 above, float line)
{
    bool blue = mod(floor(line / field_step()), 2.0) < 0.5;
    return vec3(here.x, blue ? here.y : above.y, blue ? above.z : here.z);
}

// "SECAM fire": the FM receiver loses the signal for a moment at a sharp
// transition and leaves a flare that starts abruptly and fades to the right.
// Flares come and go at random, with different lengths and strengths, mostly
// red (on red difference lines) or blue (on blue difference lines).
float secam_flare(float x, float line, bool rf)
{
    float amount = global.SECAM_FIRE;
    // a good set on a composite input shows very little of it, RF shows more
    float often = rf ? 0.7 : 0.3;
    float bright = rf ? 0.65 : 0.35;
    if (amount <= 0.0) return 0.0;
    float t = float((global.FrameCount / 2u) % 512u);
    float total = 0.0;
    float first = floor(x);

    for (int k = 0; k <= 36; k++)
    {
        float p = first - float(k);             // where a flare may have started
        if (p < 1.0) break;
        vec3 step_ = source_yuv(p, line) - source_yuv(p - 1.0, line);
        float edge = smoothstep(0.25, 0.7, length(step_));
        if (edge <= 0.0) continue;
        if (hash(vec3(p, line, t)) > edge * min(1.5 * amount * often, 0.8)) continue;

        float len = global.SECAM_FIRELEN * (0.3 + 1.2 * hash(vec3(p + 17.0, line, t)));
        float d = x - p;
        if (d > len) continue;
        float strength = 0.25 + 0.5 * hash(vec3(p, line + 31.0, t));
        float polarity = hash(vec3(p + 5.0, line + 7.0, t)) < 0.85 ? 1.0 : -0.6;
        float flare = polarity * strength * exp(-2.5 * d / len) * smoothstep(0.0, 0.5, d);
        if (abs(flare) > abs(total)) total = flare;
    }
    return total * min(2.0 * amount + 0.4, 1.0) * bright;
}

// The delay line repeats each line's color on the next one, flares included.
vec2 secam_fire(float x, float line, float above, bool rf)
{
    float here = secam_flare(x, line, rf);
    float prev = secam_flare(x, above, rf);
    return mod(floor(line / field_step()), 2.0) < 0.5 ? vec2(here, prev) : vec2(prev, here);
}

vec3 picture()
{
    float x = vTexCoord.x * global.OriginalSize.x;
    float line = floor(vTexCoord.y * global.OriginalSize.y);
    int type = int(global.SIG_TYPE + 0.5);
    float step_ = field_step();
    float prev = line >= step_ ? line - step_ : line + step_;     // line above in the same field
    vec2 row = vec2(0.0, (line + 0.5) * global.OriginalSize.w);

    if (type == 0)          // RGB: untouched
    {
        return texture(Source, vec2(vTexCoord.x, row.y)).rgb;
    }
    if (type == 1 || type == 2)   // VGA and SCART: RGB through a cable
    {
        float o = 0.5 * global.OriginalSize.z;
        vec3 mid = texture(Source, vec2(vTexCoord.x, row.y)).rgb;
        vec3 side = 0.5 * (texture(Source, vec2(vTexCoord.x - o, row.y)).rgb +
                           texture(Source, vec2(vTexCoord.x + o, row.y)).rgb);
        return mix(mid, side, type == 1 ? global.VGA_SOFT : global.SCART_SOFT);
    }

    bool secam = is_secam();
    // SECAM needs the line above; so does the PAL delay line on Composite/RF
    bool second = secam ? type >= 4 : (type >= 5 && is_pal() && global.TV_DELAYLINE > 0.5);
    float cycles = type == 3 ? 1.0 : floor(global.TV_CHROMAW + 0.5);
    float soft = type == 3 ? global.COMPONENT_SOFT : global.SVIDEO_SOFT;
    vec3 v = vec3(0.0), v2 = vec3(0.0);
    for (int k = 0; k < (second ? 2 : 1); k++)
    {
        float l = k == 0 ? line : prev;
        vec3 r = type <= 4 ? separate(x, l, cycles, soft) : decode(x, l);
        if (k == 0) v = r; else v2 = r;
    }
    if (secam && type >= 4)
    {
        v = secam_lines(v, v2, line);
        if (type >= 5)
            v.yz += secam_fire(x, line, prev, type == 6);
    }
    else if (type == 4)
    {
        float a = radians(global.TV_HUE);
        v.yz = mat2(cos(a), sin(a), -sin(a), cos(a)) * v.yz;
    }
    else if (second)
        v.yz = 0.5 * (v.yz + v2.yz);
    v.yz *= global.TV_SAT;
    return clamp(to_rgb(v), 0.0, 1.0);
}

// On-screen display: names the connection and the color standard in green
// for a few seconds after loading and after a change, like an old set.
// The 5x7 font, its outline and the words are a lookup table
// (crt-display-osd.png), built from the original tables.
int digit_count(int value) { return value >= 1000 ? 4 : value >= 100 ? 3 : value >= 10 ? 2 : 1; }

int digit_char(int value, int digits, int k)
{
    for (int i = k; i < digits - 1; i++)
        value /= 10;
    return 18 + value % 10;                          // 18 = "0"
}

// Character at position "at" of "640X480 60HZ", -1 = blank
int info_char(int at)
{
    if (at > 15) return -1;
    ivec2 size = ivec2(global.OriginalSize.xy);
    int dw = digit_count(size.x), dh = digit_count(size.y);
    if (at < dw) return digit_char(size.x, dw, at);
    if (at == dw) return 28;
    if (at <= dw + dh) return digit_char(size.y, dh, at - dw - 1);
    if (global.OriginalFPS <= 1.0 || global.OriginalFPS >= 999.0) return -1;
    int fps = int(global.OriginalFPS + 0.5);
    int df = digit_count(fps);
    int k = at - (dw + dh + 2);
    if (k >= 0 && k < df) return digit_char(fps, df, k);
    return k == df ? 29 : k == df + 1 ? 30 : -1;
}

int word_char(int at, int word)
{
    if (at > 8) return -1;
    return int(texelFetch(OSDLUT, ivec2(at, 16 + word), 0).r * 255.0 + 0.5) - 1;
}

// 1 = text, 0 = its black outline, -1 = picture
int osd_pixel(int type)
{
    // hi-res pictures get bigger font pixels, so the size stays about the same
    vec2 cell = max(floor(global.OriginalSize.xy / vec2(256.0, 200.0)), 1.0);
    ivec2 p = ivec2(floor(vTexCoord * global.OriginalSize.xy / cell)) - ivec2(19, 15);   // outline included
    if (p.x < 0 || p.y < 0 || p.x > 193 || p.y > 51) return -1;

    int row = p.y / 18, at = p.x / 12;
    int ly = p.y - row * 18, lx = p.x - at * 12;
    if (ly > 15) return -1;

    // the color standard only exists on S-Video, composite and RF
    bool coded = type >= 4;
    int standard = is_secam() ? 9 : is_pal() ? 8 : 7;
    int ch = -1;
    if (row == 0) ch = word_char(at, coded ? standard : type);
    else if (coded && row == 1) ch = word_char(at, type);
    else if (row == (coded ? 2 : 1)) ch = info_char(at);
    if (ch < 0) return -1;

    float v = texelFetch(OSDLUT, ivec2(ch * 12 + lx, ly), 0).r;
    return v > 0.75 ? 1 : v > 0.25 ? 0 : -1;
}

void main()
{
    int type = int(global.SIG_TYPE + 0.5);
    vec3 col = picture();

    // Two values are kept from frame to frame in the alpha channel of the two
    // top left pixels: which mode was shown, and for how many frames.
    ivec2 px = ivec2(gl_FragCoord.xy);
    float mode = float(1 + type * 4 + (is_secam() ? 2 : is_pal() ? 1 : 0));
    float old_mode = floor(texelFetch(SIGNALFeedback, ivec2(0, 0), 0).a * 255.0 + 0.5);
    float age = floor(texelFetch(SIGNALFeedback, ivec2(1, 0), 0).a * 255.0 + 0.5);
    // a new resolution or frame rate shows the text again too
    vec2 old_size = texelFetch(SENSEFeedback, ivec2(0, 0), 0).gb;
    bool source_changed = old_size.x > 0.5 && (any(greaterThan(abs(old_size - global.OriginalSize.xy), vec2(1.5)))
                                               || rate_changed(SENSEFeedback));
    age = old_mode == mode && !source_changed ? min(age + 1.0, 255.0) : 0.0;

    if (global.OSD > 0.5 && age < min(global.OSD_TIME * 60.0, 255.0))
    {
        int o = osd_pixel(type);
        if (o >= 0) col = o == 1 ? vec3(0.1, 1.0, 0.2) : vec3(0.0);
    }

    float a = 1.0;
    if (px.y == 0 && px.x == 0) a = mode / 255.0;
    if (px.y == 0 && px.x == 1) a = age / 255.0;
    FragColor = vec4(col, a);
}
