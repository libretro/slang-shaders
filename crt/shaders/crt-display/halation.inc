// SPDX-License-Identifier: GPL-2.0-or-later
// Port of crt_display v1.0 by Laurent de Soras (Firesledge / cretindesalpes),
// AVS+ high bit depth version from realfinder/AVS-Stuff.
// RetroArch slang port and added features: done by Jobima using claude assessment
// Three box blurs of radius r are close to a gaussian with sigma = sqrt(r(r+1)).
float hal_sigma()
{
    float rad = floor(global.HALRANGE * sqrt(get_sw() * get_sh() / (get_ppp() * get_maskpp())) + 0.5);
    float r = max(rad - 1.0, 0.0);
    return sqrt(r * (r + 1.0));
}

vec3 hal_blur(sampler2D tex, vec2 uv, vec2 axis)
{
    float stp = 3.0 * hal_sigma() / 24.0;
    vec3 acc = vec3(0.0);
    float sum = 0.0;
    for (int i = -24; i <= 24; i++)
    {
        float w = exp(-0.5 * pow(float(i) / 8.0, 2.0));
        acc += texture(tex, uv + axis * float(i) * stp).rgb * w;
        sum += w;
    }
    return acc / sum;
}
