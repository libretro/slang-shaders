#version 450
// The per-DS-pixel half of libretro's nds-lcd-grid-v2.slangp, in its pass order:
// response-time.slang, multiLUT.slang, Pokefan531/hunterk/crashGG's
// nds-color.slang, then the input half of cgwg's lcd-grid-v2.slang (gain, black
// level, gamma, ambient). Values exceed 1.0 with the default gain, so the preset
// must keep float_framebuffer on for this pass.
// The screen is drawn one pixel in from the top left. Around it is the color the
// original gets outside the screen, so the compose pass needs no bounds checks.

layout(push_constant) uniform Push
{
    float response_time;
    float LUT_selector_param;
    float profile;
    float gain;
    float gamma;
    float blacklevel;
    float ambient;
    vec4 OriginalSize;
    vec4 OutputSize;
} params;

#pragma parameter response_time "LCD Response Time" 0.333 0.0 0.777 0.111
#pragma parameter LUT_selector_param "LUT Selector" 1.0 1.0 2.0 1.0
#pragma parameter profile "Color Profile (1=sRGB, 2=DCI, 3=Rec2020)" 1.0 1.0 3.0 1.0
#pragma parameter gain       "Gain"                    1.0 0.5 2.0 0.05
#pragma parameter gamma      "LCD Gamma"               3.0 0.5 5.0 0.1
#pragma parameter blacklevel "Black level"            0.05 0.0 0.5 0.01
#pragma parameter ambient    "Ambient"                 0.0 0.0 0.5 0.01

layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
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
layout(set = 0, binding = 3) uniform sampler2D OriginalHistory1;
layout(set = 0, binding = 4) uniform sampler2D OriginalHistory2;
layout(set = 0, binding = 5) uniform sampler2D OriginalHistory3;
layout(set = 0, binding = 6) uniform sampler2D OriginalHistory4;
layout(set = 0, binding = 7) uniform sampler2D OriginalHistory5;
layout(set = 0, binding = 8) uniform sampler2D OriginalHistory6;
layout(set = 0, binding = 9) uniform sampler2D OriginalHistory7;
layout(set = 0, binding = 10) uniform sampler2D SamplerLUT1;
layout(set = 0, binding = 11) uniform sampler2D SamplerLUT2;

const mat3 ndsSrgb = mat3( 0.835, 0.10,   0.105,
                           0.27,  0.6375, 0.175,
                          -0.105, 0.2625, 0.72);
const mat3 ndsDci = mat3( 0.70,  0.125, 0.12,
                          0.34,  0.625, 0.20,
                         -0.04,  0.25,  0.68);
const mat3 ndsRec2020 = mat3(0.555, 0.1475, 0.1175,
                             0.39,  0.6075, 0.2075,
                             0.055, 0.245,  0.675);

// The original stores each step in an 8-bit image, and the LUT lookup is
// sensitive to that rounding.
vec3 storeAs8Bit(vec3 color)
{
    return round(clamp(color, 0.0, 1.0) * 255.0) / 255.0;
}

vec3 lookUp(vec3 color)
{
    bool first = int(params.LUT_selector_param) == 1;
    float size = first ? textureSize(SamplerLUT1, 0).y : textureSize(SamplerLUT2, 0).y;

    float red = (color.r * (size - 1.0) + 0.4999) / (size * size);
    float green = (color.g * (size - 1.0) + 0.4999) / size;
    float blue1 = floor(color.b * (size - 1.0)) / size + red;
    float blue2 = ceil(color.b * (size - 1.0)) / size + red;

    vec3 color1 = first ? texture(SamplerLUT1, vec2(blue1, green)).rgb
                        : texture(SamplerLUT2, vec2(blue1, green)).rgb;
    // Equal slices would divide by zero below.
    if (blue2 == blue1 || color1.b >= 1.0)
        return color1;
    vec3 color2 = first ? texture(SamplerLUT1, vec2(blue2, green)).rgb
                        : texture(SamplerLUT2, vec2(blue2, green)).rgb;
    return mix(color1, color2, clamp((color.b - blue1) / (blue2 - blue1), 0.0, 32.0));
}

vec3 applyNdsColor(vec3 color)
{
    vec3 light = pow(color, vec3(2.2));
    int profile = int(round(params.profile));
    if (profile == 1)
        light = ndsSrgb * light * 0.905;
    else if (profile == 2)
        light = ndsDci * light * 0.96;
    else if (profile == 3)
        light = ndsRec2020 * light;
    return pow(clamp(light, 0.0, 1.0), vec3(1.0 / 2.2));
}

void main()
{
    vec2 coord = (vTexCoord * params.OutputSize.xy - 1.0) * params.OriginalSize.zw;
    bool inside = all(greaterThan(coord, vec2(0.0))) && all(lessThan(coord, vec2(1.0)));

    float rt = params.response_time;
    float weight = rt;
    vec3 color = texture(Source, coord).rgb;
    color += (texture(OriginalHistory1, coord).rgb - color) * weight; weight *= rt;
    color += (texture(OriginalHistory2, coord).rgb - color) * weight; weight *= rt;
    color += (texture(OriginalHistory3, coord).rgb - color) * weight; weight *= rt;
    color += (texture(OriginalHistory4, coord).rgb - color) * weight; weight *= rt;
    color += (texture(OriginalHistory5, coord).rgb - color) * weight; weight *= rt;
    color += (texture(OriginalHistory6, coord).rgb - color) * weight; weight *= rt;
    color += (texture(OriginalHistory7, coord).rgb - color) * weight;

    color = storeAs8Bit(lookUp(storeAs8Bit(color)));
    color = storeAs8Bit(applyNdsColor(color));
    // The original's off-screen black skips the LUT and the color correction.
    if (!inside)
        color = vec3(0.0);

    vec3 light = pow(params.gain * color + vec3(params.blacklevel), vec3(params.gamma));
    FragColor = vec4(light + vec3(params.ambient), 1.0);
}
