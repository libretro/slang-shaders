// SPDX-License-Identifier: GPL-2.0-or-later
// done by Jobima using claude assessment (written for this preset)
// Picture geometry under high voltage sag. Include after declaring SENSE.
float sense_row(float y)
{
    float p = clamp(y * 256.0 - 0.5, 0.0, 255.0);
    float a = texture(SENSE, vec2(0.25, (floor(p) + 0.5) / 256.0)).r;
    float b = texture(SENSE, vec2(0.25, (min(floor(p) + 1.0, 255.0) + 0.5) / 256.0)).r;
    return mix(a, b, fract(p));
}

float sense_picture() { return texture(SENSE, vec2(0.75, 0.5)).r; }

// screen position -> position on the face of the tube
vec2 tube_curve(vec2 uv)
{
    int type = int(global.CURVE_TYPE + 0.5);
    if (type == 0) return uv;
    float k = global.CURVE_AMOUNT;
    vec2 c = uv * 2.0 - 1.0;
    if (type == 1)          // bulges both ways; edge centers stay in place
        c *= (1.0 + k * dot(c, c)) / (1.0 + k);
    else                    // cylinder: bent left to right, straight up and down
    {
        float x2 = c.x * c.x;
        c *= vec2((1.0 + k * x2) / (1.0 + k), 1.0 + k * x2);
    }
    return c * 0.5 + 0.5;
}

// 1 inside the glass, 0 outside, with a soft edge one pixel wide
float tube_edge(vec2 p)
{
    if (global.CURVE_TYPE < 0.5) return 1.0;
    vec2 size = global.FinalViewportSize.xy;
    float r = global.CURVE_CORNER * min(size.x, size.y);
    vec2 q = abs(p - 0.5) * size - (0.5 * size - r);
    float dist = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    return clamp(0.5 - dist, 0.0, 1.0);
}

// face of the tube -> position in the undistorted picture
vec2 flyback_warp(vec2 uv)
{
    float picture = sense_picture();
    float size = 1.0 + global.FB_BLOOM / 100.0 * (picture - global.FB_PIVOT);
    float y = (uv.y - 0.5) / size + 0.5;
    float excess = sense_row(y) - picture;
    float width = size * (1.0 + global.FB_LINE / 100.0 * excess);
    float x = (uv.x - 0.5) / width + 0.5 - global.FB_BEND / 100.0 * excess;
    return vec2(x, y);
}

float inside(vec2 p)
{
    return step(0.0, p.x) * step(p.x, 1.0) * step(0.0, p.y) * step(p.y, 1.0);
}
