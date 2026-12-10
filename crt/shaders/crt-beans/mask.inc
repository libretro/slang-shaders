// SPDX-License-Identifier: MIT

#ifndef PI
#define PI 3.141592653589793
#endif

// This function generates a static, subpixel-aware mask.
//
// Note this approach limits phosphor triad counts to integer divisors of the
// screen width in pixels.
//
// Parameters:
//     coord: The current uv coordinates on the screen
//     output_size: <x_size, y_size, 1 / x_size, 1 / y_size>
//         (equivalent to the Retroarch-provided OutputSize uniform)
//     subpixel_pattern: The subpixel arrangement of the monitor.
//         0.0: RGB
//         1.0: BGR
//     pixels_per_triad: The number of monitor pixels used to simulate one
//         phosphor triad. 1.0 selects an automatic width targeting mask_triads
//         (clamped to 2..5). 2.0, 3.0, 4.0, and 5.0 are supported explicitly;
//         values above 5.0 clamp to 5.0, and values below 0.5 disable the mask.
//     mask_triads: Target number of phosphor triads across the screen width
//         when pixels_per_triad is in auto mode (1.0).
//
// Returns:
//     A vec4 with the rgb components containing the rgb values to apply the
//     mask on the current pixel, and the a component containing the mask
//     coverage (the inverse of the proportion of active subpixels).
vec4 subpixel_aperture_grille(
    vec2 coord,
    vec4 output_size,
    float subpixel_pattern,
    float pixels_per_triad,
    float mask_triads
) {
    if (pixels_per_triad < 0.5) {
        return vec4(1.0);
    }
    // We need the coordinate in viewport pixels.
    float x = coord.x * output_size.x;
    vec3 mask = vec3(1.0);
    float mask_coverage = 1.0;
    int triad_pixels = (pixels_per_triad < 1.5)
        ? clamp(int(floor(output_size.x / mask_triads + 0.5)), 2, 5)
        : clamp(int(round(pixels_per_triad)), 2, 5);
    if (subpixel_pattern < 0.5) { // RGB subpixels
        if (triad_pixels == 2) { // <=1080p
            vec3[2] mask_tile = {
                    vec3(1.0, 0.0, 1.0),
                    vec3(0.0, 1.0, 0.0)
                };
            mask = mask_tile[int(mod(x, 2.0))];
            mask_coverage = 2.0;
        } else if (triad_pixels == 3) { // 1080p/1440p
            vec3[3] mask_tile = {
                    vec3(0.0, 0.0, 1.0),
                    vec3(0.0, 1.0, 0.0),
                    vec3(1.0, 0.0, 0.0)
                };
            mask = mask_tile[int(mod(x, 3.0))];
            mask_coverage = 3.0;
        } else if (triad_pixels == 4) { // 1440p/4k
            vec3[4] mask_tile = {
                    vec3(1.0, 0.0, 0.0),
                    vec3(1.0, 1.0, 0.0),
                    vec3(0.0, 1.0, 1.0),
                    vec3(0.0, 0.0, 1.0)
                };
            mask = mask_tile[int(mod(x, 4.0))];
            mask_coverage = 2.0;
        } else if (triad_pixels == 5) { // 4k, lower TVL
            vec3[5] mask_tile = {
                    vec3(1.0, 0.0, 0.0),
                    vec3(1.0, 0.0, 1.0),
                    vec3(0.0, 0.0, 1.0),
                    vec3(0.0, 1.0, 0.0),
                    vec3(0.0, 1.0, 0.0)
                };
            mask = mask_tile[int(mod(x, 5.0))];
            mask_coverage = 15.0 / 6.0;
        }
    } else { // BGR subpixels, same as above but red and blue values transposed
        if (triad_pixels == 2) { // <=1080p
            vec3[2] mask_tile = {
                    vec3(1.0, 0.0, 1.0),
                    vec3(0.0, 1.0, 0.0)
                };
            mask = mask_tile[int(mod(x, 2.0))];
            mask_coverage = 2.0;
        } else if (triad_pixels == 3) { // 1080p/1440p
            vec3[3] mask_tile = {
                    vec3(1.0, 0.0, 0.0),
                    vec3(0.0, 1.0, 0.0),
                    vec3(0.0, 0.0, 1.0)
                };
            mask = mask_tile[int(mod(x, 3.0))];
            mask_coverage = 3.0;
        } else if (triad_pixels == 4) { // 1440p/4k
            vec3[4] mask_tile = {
                    vec3(0.0, 0.0, 1.0),
                    vec3(0.0, 1.0, 1.0),
                    vec3(1.0, 1.0, 0.0),
                    vec3(1.0, 0.0, 0.0)
                };
            mask = mask_tile[int(mod(x, 4.0))];
            mask_coverage = 2.0;
        } else if (triad_pixels == 5) { // 4k, lower TVL
            vec3[5] mask_tile = {
                    vec3(0.0, 0.0, 1.0),
                    vec3(1.0, 0.0, 1.0),
                    vec3(1.0, 0.0, 0.0),
                    vec3(0.0, 1.0, 0.0),
                    vec3(0.0, 1.0, 0.0)
                };
            mask = mask_tile[int(mod(x, 5.0))];
            mask_coverage = 15.0 / 6.0;
        }
    }

    return vec4(mask, mask_coverage);
}

// Pixel-locked harmonic RGB aperture grille parameterized directly by integer
// pixels per triad. Independent of monitor subpixel layout and orientation.
//
// pixels_per_triad:
//     < 0.5: disabled
//     1.0: auto mode targeting mask_triads across the screen width (disabled
//         when the rounded width is < 3 pixels)
//     2.0: disabled (3-way RGB separation requires at least 3 pixels)
//     >= 3.0: exact integer pixels per triad
//
// Uses exact zero-crosstalk RGB (dc0 = 1/3) at p = 3, and full 1st + 2nd
// harmonics (dc0 = 3/8) with per-channel blooming (shedding 2nd harmonic
// before 1st) for p >= 4, plus DC-preserving Gaussian smoothness.
vec3 apply_rgb_mask(
    vec3 pixel_value,
    vec2 coord,
    vec4 output_size,
    float pixels_per_triad,
    float mask_triads,
    float smoothness,
    float mitigation
) {
    if (pixels_per_triad < 0.5) {
        return pixel_value;
    }
    float p = (pixels_per_triad < 1.5)
        ? floor(output_size.x / mask_triads + 0.5)
        : round(pixels_per_triad);
    if (p < 2.5) {
        return pixel_value;
    }

    // Bit-exact float remainder k = floor(px) mod p. Because px sits at pixel
    // centers (i + 0.5), px * inv_p stays at least 0.5 / p away from integer
    // wrap boundaries.
    float inv_p = 1.0 / p;
    float px = coord.x * output_size.x;
    float k = floor(px) - p * floor(px * inv_p);

    // Center Green on an integer pixel for maximum luminance crispness and
    // exact R/B mirror symmetry, keeping phase in [-PI, PI].
    float phase = (2.0 * PI) * (k - floor(0.5 * p)) * inv_p;
    float cs = cos(phase);
    float sn = sin(phase);
    // R at -p/3, G at 0, B at +p/3 (left-to-right RGB order).
    vec3 c1 = vec3(
        -0.5 * cs - 0.86602540378 * sn,
        cs,
        -0.5 * cs + 0.86602540378 * sn
    );

    float u = 1.0 - smoothness;
    if (p < 3.5) {
        // At exact p = 3, c1 takes only {+1, -0.5, -0.5}, giving pure
        // zero-crosstalk RGB (dc0 = 1/3, a1 = 2/3) strictly within [0, 1].
        vec3 v = pixel_value * mix(1.0 / 3.0, 1.0, mitigation);
        vec3 a1 = max(min(2.0 * v, 1.0 - v), vec3(0.0));
        return v + (a1 * u) * c1;
    }

    vec3 c2 = 2.0 * c1 * c1 - 1.0;
    const float dc0 = 0.375;
    vec3 v = pixel_value * mix(dc0, 1.0, mitigation);
    vec3 v_scaled = v / dc0;
    vec3 a1 = max(min(0.5 * min(v_scaled, vec3(1.0)), 1.0 - v), vec3(0.0));
    vec3 a2 = max(min(0.125 * v_scaled, 0.5 - v), vec3(0.0));
    float u2 = u * u;
    return v + (a1 * u) * c1 + (a2 * (u2 * u2)) * c2;
}

// Harmonic aperture grille that phases in the first and second harmonics via
// smoothstep based on pixels per triad, blends per-channel by blooming bright
// phosphors (shedding the second harmonic before the first), and applies a
// DC-preserving Gaussian smoothness filter.
vec3 apply_dynamic_mask(
    vec3 pixel_value,
    vec2 coord,
    vec4 output_size,
    float mask_triads,
    float smoothness,
    float mitigation
) {
    float p = output_size.x / mask_triads;
    float t1 = smoothstep(2.0, 3.0, p);
    float t2 = smoothstep(4.0, 5.0, p);
    float dc0 = 1.0 - 0.5 * t1 - 0.125 * t2;
    float dc_base = 0.5 - 0.125 * t2;
    float dc_knee = mix(dc0, dc_base, mitigation);
    float cap_denom = mix(t1, 1.0, mitigation);
    float cap_scale = (cap_denom > 0.0) ? (t1 / cap_denom) : 0.0;

    // Align R, G, B phosphor centers at 1/6, 3/6, 5/6 of each triad so peaks
    // align with pixel centers when p is an odd multiple of 3.
    float phase = 2.0 * PI * mask_triads * coord.x - PI / 3.0;
    float cs = cos(phase);
    float sn = sin(phase);
    vec3 c1 = vec3(cs, -0.5 * cs + 0.86602540378 * sn, -0.5 * cs - 0.86602540378 * sn);
    vec3 c2 = 2.0 * c1 * c1 - 1.0;

    vec3 v = pixel_value * mix(dc0, 1.0, mitigation);

    // Scale linearly up to dc_knee (sliding from dc0 at mitigation=0 for pure
    // linear masking to dc_base at mitigation=1 for uniform post-bloom t1
    // attenuation), then bloom (shed 2nd harmonic first, then 1st) while
    // keeping peaks <= 1 and spatial mean == v.
    vec3 v_scaled = v / dc_knee;
    vec3 a1 = max(min(0.5 * t1 * min(v_scaled, vec3(1.0)), cap_scale * (1.0 - v)), vec3(0.0));
    vec3 a2 = max(min(0.125 * t2 * v_scaled, 0.5 - v), vec3(0.0));

    // Apply DC-preserving Gaussian smoothness around mean v: H(n) = (1 - s)^(n^2).
    float u = 1.0 - smoothness;
    float u2 = u * u;
    return v + (a1 * u) * c1 + (a2 * (u2 * u2)) * c2;
}

// Static monochrome repeats (independent of subpixels): WB, WWB, WWBB, WWWBB,
// WWWBBB, etc. Split each repeat evenly, assigning an odd repeat's extra pixel
// to white. pixels_per_repeat == 1.0 selects an automatic width targeting
// mask_triads repeats (clamped to >= 2). Smoothness sets the dark pixels'
// linear-light value from 0 (black) to 1 (white).
vec4 monochrome_mask(vec2 coord, vec4 output_size, float pixels_per_repeat, float mask_triads, float smoothness) {
    if (pixels_per_repeat < 0.5) {
        return vec4(1.0);
    }
    int period = (pixels_per_repeat < 1.5)
        ? max(int(floor(output_size.x / mask_triads + 0.5)), 2)
        : int(round(pixels_per_repeat));
    if (period < 2) {
        return vec4(1.0);
    }
    int white_pixels = (period + 1) / 2;
    float dark_pixels = float(period - white_pixels);
    // Sample pixel centers so floating-point mod cannot misclassify wrap edges.
    float x = floor(coord.x * output_size.x) + 0.5;
    float value = mod(x, float(period)) < float(white_pixels) ? 1.0 : smoothness;
    float coverage = float(period) / (float(white_pixels) + dark_pixels * smoothness);
    return vec4(vec3(value), coverage);
}

// Blend the mask with the current pixel value and return the result.
//
// The blending is done by keeping the mask as strong as possible and fading it
// out only as necessary to maintain the overall brightness of the image.
//
// Mathematically, the blending is represented by:
//
//     f(v) = c * a * m(x) + b
//
// where:
//
//     * m(x) is the mask function (for example, a pulse wave with a duty
//       cycle of 1/3 for an aperture grille)
//     * c is the mask coverage (the inverse of the integral of m(x) over x
//       from 0 to 1)
//     * v is the pixel value
//
// We can solve for a and b in terms of c and v given the following
// constraints:
//
//     * 0 <= m(x) <= 1
//     * 0 <= f(v) <= 1
//     * The integral of f(v) over x from 0 to 1 = v
//
// (The third constraint is responsible for maintaining brightness.)
//
// Parameters:
//     mask: The mask to be applied to this pixel
//     pixel_value: The rgb value of this pixel (before masking)
//     mask_coverage: The inverse of the integral of the mask
//     mitigation: The level of mask brightness loss mitigation to apply
//         (ranging from 0.0 to 1.0)
//
// Returns:
//     A vec3 with the rgb value of this pixel after applying the mask.
vec3 blend_mask(vec3 mask, vec3 pixel_value, float mask_coverage, float mitigation) {
    // Avoid divisions by zero and return early if we don't need to blend.
    if (mask_coverage <= 1.0 + 1.0e-5) {
        return pixel_value;
    }

    // Adjust the pixel value based on the mask strength. We want the strength
    // to range from 1 / mask_coverage (which will result in a pure mask with
    // no brightness loss mitigation) to 1.0 (which will result in full
    // brightness loss mitigation).
    vec3 v = pixel_value * mix(1.0 / mask_coverage, 1.0, mitigation);

    vec3 a = min((v - 1.0) / (1.0 - mask_coverage), v);
    vec3 b = max((1.0 - mask_coverage * v) / (1.0 - mask_coverage), vec3(0.0));
    return mask_coverage * a * mask + b;
}
