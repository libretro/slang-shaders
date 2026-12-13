#version 450

// See the main shader file for copyright and other information.

layout(std140, set = 0, binding = 0) uniform UBO { mat4 MVP; }
global;

#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord; // Required by the RetroArch Slang interface.

void main() {
    gl_Position = global.MVP * Position;
}

#pragma stage fragment
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Source;

void main() {
    // This pass runs at source size, so each fragment maps to one texel.
    const vec3 s = texelFetch(Source, ivec2(gl_FragCoord.xy), 0).rgb;
    FragColor = vec4(s * s, 1.0);
}
