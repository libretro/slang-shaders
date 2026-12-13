// See the main shader file for copyright and other information.

// Center the CRT-1tap sigmoid in texel space. At the transition midpoint,
// the slope is max(1, sharpness) divided by the transition width.
vec2 slopestep(vec2 width_term, vec2 phase, float curve) {
    const vec2 centered = phase - 0.5;
    return clamp(0.5 + centered * inversesqrt(width_term + curve * centered * centered), 0.0, 1.0);
}

// Function to get a pixel value, taking into consideration possible subpixel
// interpolation.
vec3 pixel_aa(sampler2D tex, vec2 tx_coord, vec2 tx_to_uv, vec2 width_term,
              float trans_curve) {
    // The offset for interpolation is a periodic function with
    // a period length of 1 texel.
    // The input coordinate is shifted so that the center of the texel
    // aligns with the start of the period.
    // First, get the period and phase.
    const vec2 period = floor(tx_coord - 0.5);
    const vec2 phase = tx_coord - 0.5 - period;
    // The function starts at 0, then starts transitioning at
    // 0.5 - 0.5 / pixels_per_texel, then reaches 0.5 at 0.5,
    // Then reaches 1 at 0.5 + 0.5 / pixels_per_texel.
    // For sharpness values < 1.0, blend to bilinear filtering.
    const vec2 offset = slopestep(width_term, phase, trans_curve);

    // When the input is in linear color space, we can make use of a single tap
    // using bilinear interpolation. The offsets are shifted back to the texel
    // center before sampling.
    return texture(tex, (period + 0.5 + offset) * tx_to_uv).rgb;
}

// The stripe axis has three distinct weights. On the perpendicular axis
// the red and blue samples use the center (green) weight.
void subpixel_weights(bool horizontal, vec2 red_phase, vec2 green_phase,
                      vec2 blue_phase, vec2 width_term,
                      float trans_curve, out vec2 red_weight,
                      out vec2 green_weight, out vec2 blue_weight) {
    green_weight = slopestep(width_term, green_phase, trans_curve);
    vec2 side_phase = horizontal ? vec2(red_phase.x, blue_phase.x)
                                 : vec2(red_phase.y, blue_phase.y);
    vec2 side_weight =
        slopestep(horizontal ? width_term.xx : width_term.yy, side_phase, trans_curve);
    red_weight = horizontal ? vec2(side_weight.x, green_weight.y)
                            : vec2(green_weight.x, side_weight.x);
    blue_weight = horizontal ? vec2(side_weight.y, green_weight.y)
                             : vec2(green_weight.x, side_weight.y);
}

vec3 pixel_aa_subpx(sampler2D tex, vec2 tx_coord, vec2 sub_tx_offset, vec2 tx_to_uv,
                    vec2 width_term, float trans_curve) {
    vec3 res;
    vec2 red_pos = tx_coord - sub_tx_offset - 0.5;
    vec2 green_pos = tx_coord - 0.5;
    vec2 blue_pos = tx_coord + sub_tx_offset - 0.5;
    vec2 red_period = floor(red_pos);
    vec2 green_period = floor(green_pos);
    vec2 blue_period = floor(blue_pos);
    vec2 red_weight, green_weight, blue_weight;
    subpixel_weights(sub_tx_offset.y == 0.0, red_pos - red_period, green_pos - green_period,
                     blue_pos - blue_period, width_term, trans_curve,
                     red_weight, green_weight, blue_weight);

    // Red
    res.r = texture(tex, (red_period + 0.5 + red_weight) * tx_to_uv).r;
    // Green
    res.g = texture(tex, (green_period + 0.5 + green_weight) * tx_to_uv).g;
    // Blue
    res.b = texture(tex, (blue_period + 0.5 + blue_weight) * tx_to_uv).b;

    return res;
}

vec3 to_lin(vec3 x) { return pow(x, vec3(2.2)); }
vec4 to_lin(vec4 x) { return pow(x, vec4(2.2)); }

vec3 to_srgb(vec3 x) { return pow(x, vec3(1.0 / 2.2)); }

vec3 pixel_aa_gamma(sampler2D tex, vec2 tx_coord, vec2 tx_to_uv, vec2 width_term,
                    float trans_curve) {
    const vec2 period = floor(tx_coord - 0.5);
    const vec2 phase = tx_coord - 0.5 - period;

    const vec2 offset = slopestep(width_term, phase, trans_curve);

    // Gather each channel in row order, then regroup the results by texel for RGB blending.
    const vec2 uv = (period + 1.0) * tx_to_uv;
    const mat4x3 samples = transpose(mat3x4(
        to_lin(textureGather(tex, uv, 0).wzxy),
        to_lin(textureGather(tex, uv, 1).wzxy),
        to_lin(textureGather(tex, uv, 2).wzxy)));
    return to_srgb(mix(mix(samples[0], samples[1], offset.x),
                       mix(samples[2], samples[3], offset.x), offset.y));
}

vec3 pixel_aa_subpx_gamma(sampler2D tex, vec2 tx_coord, vec2 sub_tx_offset, vec2 tx_to_uv,
                          vec2 width_term, float trans_curve) {
    vec4 samples;
    vec3 res;
    vec2 red_pos = tx_coord - sub_tx_offset - 0.5;
    vec2 green_pos = tx_coord - 0.5;
    vec2 blue_pos = tx_coord + sub_tx_offset - 0.5;
    vec2 red_period = floor(red_pos);
    vec2 green_period = floor(green_pos);
    vec2 blue_period = floor(blue_pos);
    vec2 red_weight, green_weight, blue_weight;
    subpixel_weights(sub_tx_offset.y == 0.0, red_pos - red_period, green_pos - green_period,
                     blue_pos - blue_period, width_term, trans_curve,
                     red_weight, green_weight, blue_weight);

    // Gather at the center of the 2x2 footprint. WZXY puts the samples in row order.
    // Red
    samples = textureGather(tex, (red_period + 1.0) * tx_to_uv, 0).wzxy;
    samples = to_lin(samples);
    res.r = mix(mix(samples.x, samples.y, red_weight.x),
                mix(samples.z, samples.w, red_weight.x), red_weight.y);

    // Green
    samples = textureGather(tex, (green_period + 1.0) * tx_to_uv, 1).wzxy;
    samples = to_lin(samples);
    res.g = mix(mix(samples.x, samples.y, green_weight.x),
                mix(samples.z, samples.w, green_weight.x), green_weight.y);

    // Blue
    samples = textureGather(tex, (blue_period + 1.0) * tx_to_uv, 2).wzxy;
    samples = to_lin(samples);
    res.b = mix(mix(samples.x, samples.y, blue_weight.x),
                mix(samples.z, samples.w, blue_weight.x), blue_weight.y);

    return to_srgb(res);
}

// This is shared vertex shader code.
void calculate_pixel_aa_params(vec2 tx_per_px, float sharpness, uint subpx_orientation,
                               uint rotation, inout vec2 width_term,
                               inout float trans_curve, inout vec2 sub_tx_offset) {
    const float sharpness_upper = min(1.0, sharpness);
    const vec2 width = (1.0 - sharpness_upper) + sharpness_upper * tx_per_px;
    const float slope = max(1.0, sharpness);
    // Precompute the constant term under the square root per vertex.
    const vec2 scaled_width = width / slope;
    width_term = scaled_width * scaled_width;
    trans_curve = 4.0 * (1.0 - 1.0 / (slope * slope));

    // Subpixel sampling: Shift the sampling by 1/3rd of an output pixel for
    // each subpixel, assuming that the output size is at monitor
    // resolution.
    // Compensate for possible rotation of the screen in certain cores.
    const vec4 rot_corr = vec4(1.0, 0.0, -1.0, 0.0);
    sub_tx_offset = tx_per_px / 3.0 *
                    vec2(rot_corr[(rotation + subpx_orientation) % 4],
                         rot_corr[(rotation + subpx_orientation + 3) % 4]);
}
