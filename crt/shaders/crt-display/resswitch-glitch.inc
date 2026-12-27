// SPDX-License-Identifier: GPL-2.0-or-later
// done by Jobima using claude assessment
// State shared by the resolution switch glitch and the pass that stores it
// (flyback-sense). Include after the UBO.

// State kept in the g, b, a channels of the SENSE buffer, which has a fixed
// size and so survives a resolution change: picture width, height, and the
// number of frames since the last change. The g channel of the second row
// holds the frame rate of the core (50 = PAL, 60 = NTSC).
bool rate_changed(sampler2D previous)
{
    float old = texelFetch(previous, ivec2(0, 1), 0).g;
    return old > 1.0 && abs(global.OriginalFPS - old) > 5.0;
}

vec3 res_state(sampler2D previous, vec2 size)
{
    vec3 old = texelFetch(previous, ivec2(0, 0), 0).gba;
    float age = 1000.0;                                  // nothing to compare with
    if (old.x > 0.5 && old.y > 0.5 && old.z > -0.5)
    {
        vec2 change = abs(size - old.xy) / size;
        bool changed = max(change.x, change.y) > global.RG_THRESH || rate_changed(previous);
        age = changed ? 0.0 : min(old.z + 1.0, 1000.0);
    }
    return vec3(size, age);
}
