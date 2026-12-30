// AGS-001 – Parameters

#pragma parameter PT_GRID				"== GRID - AGS-001 == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter reflectionBrightness	"      ↳ Reflection brightness" 0.07 0.0 1.0 0.01
#pragma parameter reflectionDistanceX	"      ↳ Reflection distance X" 0.0 -1.0 1.0 0.005
#pragma parameter reflectionDistanceY	"      ↳ Reflection distance Y" 0.025 -1.0 1.0 0.005
#pragma parameter lightBrightness		"      ↳ Light brightness" 1.0 0.0 1.0 0.01

#define PT_LCD_UNIFORMS \
    float PT_GRID; \
    float reflectionBrightness; \
    float reflectionDistanceX; \
    float reflectionDistanceY; \
    float lightBrightness;
#include "../../core/pt-grid-parameters.inc"
