// AGS-001 – Grid
// Adapted from handheld/shaders/mgba/ags001.slang and
// handheld/shaders/mgba/ags001-light.slang by endrift.
// License: MPL-2.0.
//
// The files in this folder are under the same license.

#pragma stage vertex
void prepareLCD() {
}
#pragma stage fragment

// This grid reads native neighbors. Each pass defines this after binding Original.
vec3 gridSource(vec2 uv);

// mGBA's grid pass runs at 4x source scale; the next pass upscales it bilinearly.
vec3 mgbaColor(vec3 color) {
    return pow(color, vec3(1.6));
}
// One 4x texel's mask. Texels outside the frame are the black border.
vec3 mgbaMask(ivec2 texel, ivec2 size) {
    if (any(lessThan(texel, ivec2(0))) || any(greaterThanEqual(texel, size))) return vec3(0.0);
    int x = texel.x & 3;
    vec3 column = x == 0 ? vec3(1.0, 0.2, 0.2) : x == 1 ? vec3(0.2, 1.0, 0.2)
                : x == 2 ? vec3(0.2, 0.2, 1.0) : vec3(0.4);
    return (texel.y & 3) == 3 ? column * 0.9 : column;
}
vec3 mgbaTexel(ivec2 texel, ivec2 size, vec3 color, bool fromSource) {
    vec3 mask = mgbaMask(texel, size);
    if (!fromSource) return mask;
    vec2 cell = (vec2(texel / 4) + vec2(0.5)) * global.OriginalSize.zw;
    return mgbaColor(gridSource(cell)) * mask;
}
// The bilinear upscale of the 4x buffer. From source it rebuilds the original
// shader, including colour mixing at pixel edges; otherwise it filters only the mask.
vec3 mgbaGrid(vec2 uv, vec3 color, bool fromSource) {
    ivec2 size = ivec2(global.OriginalSize.xy) * 4;
    vec2 position = uv * vec2(size) - vec2(0.5);
    ivec2 texel = ivec2(floor(position));
    vec2 f = position - floor(position);
    vec3 top = mix(mgbaTexel(texel, size, color, fromSource),
                   mgbaTexel(texel + ivec2(1, 0), size, color, fromSource), f.x);
    vec3 bottom = mix(mgbaTexel(texel + ivec2(0, 1), size, color, fromSource),
                      mgbaTexel(texel + ivec2(1, 1), size, color, fromSource), f.x);
    vec3 filtered = mix(top, bottom, f.y);
    return fromSource ? filtered : mgbaColor(color) * filtered;
}
// AGS-001 front light: edge bleed plus a faint offset reflection of the screen.
vec3 agsLight(vec3 color, vec2 uv) {
    const float speed = 2.0;
    const float decay = 2.0;
    const float coeff = 2.5;
    float sp = pow(speed, global.lightBrightness);
    float dc = pow(decay, -global.lightBrightness);
    float s = (sp - dc) / (sp + dc);
    vec2 radius = (uv - vec2(0.5, 0.5)) * vec2(coeff * s);
    radius = pow(abs(radius), vec2(4.0));
    vec3 bleed = vec3(0.12, 0.14, 0.19);
    bleed += (dot(radius, radius) + vec3(0.02, 0.03, 0.05)) * vec3(0.14, 0.18, 0.2);
    color += pow(bleed, pow(vec3(global.lightBrightness), vec3(-0.5)));
    if (global.reflectionBrightness > 0.0) {
        vec2 reflection = vec2(global.reflectionDistanceX, global.reflectionDistanceY);
        color += mgbaGrid(uv - reflection, vec3(0.0), true) * global.reflectionBrightness;
    }
    return color;
}

// Soft placement: rebuild the original shader from native pixels.
vec3 gridImage(vec2 uv) {
    return agsLight(mgbaGrid(uv, vec3(0.0), true), uv);
}

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    color = mgbaGrid(uv, color, false);
    color = agsLight(color, uv);
    return color;
}
