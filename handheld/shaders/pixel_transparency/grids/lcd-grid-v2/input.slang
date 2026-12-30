#version 450

// LCD Grid v2 – Grid Input Pass

#define PT_GRID_LCD_GRID_V2
#define PT_GRID_CUSTOM_INPUT
#include "parameters.inc"
#include "../../core/pt-grid-input.inc"
#include "grid.inc"
#include "../../core/pt-grid-input-main.inc"
void main() {
    vec4 left, right, vertical;
    gridWeights(vTexCoord, left, right, vertical);
    vec2 origin = vec2(left.a, vertical.z);
    vec3 tl = gridLinear(texture(Original, (origin + vec2(0.5, 0.5)) * global.OriginalSize.zw).rgb);
    vec3 br = gridLinear(texture(Original, (origin + vec2(1.5, 1.5)) * global.OriginalSize.zw).rgb);
    vec3 bl = gridLinear(texture(Original, (origin + vec2(0.5, 1.5)) * global.OriginalSize.zw).rgb);
    vec3 tr = gridLinear(texture(Original, (origin + vec2(1.5, 0.5)) * global.OriginalSize.zw).rgb);
    vec3 color = tl * left.rgb * vertical.x + br * right.rgb * vertical.y
               + bl * left.rgb * vertical.y + tr * right.rgb * vertical.x;
    if (global.PT_GRID > 0.5) {
        // Accurate keeps the neighbouring-pixel colour mix; the final pass applies coverage.
        vec3 coverage = (left.rgb + right.rgb) * (vertical.x + vertical.y);
        vec3 mixed = mix(tl, color / max(coverage, vec3(1e-4)), step(vec3(1e-4), coverage));
        FragColor = vec4(gridDisplay(mixed), 1.0);
        return;
    }
    FragColor = vec4(gridEncodeLines(color, left, right, vertical), 0.0);
}
