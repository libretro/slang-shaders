// Dot – Parameters

#pragma parameter PT_GRID				"== GRID - Dot == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter gamma					"      ↳ Dot gamma" 2.4 0.0 5.0 0.05
#pragma parameter shine					"      ↳ Dot shine" 0.05 0.0 0.5 0.01
#pragma parameter blend					"      ↳ Dot blend" 0.65 0.0 1.0 0.01
#pragma parameter soft					"      ↳ Dot soft (Soft only)" 0.0 0.0 1.0 0.1

#define PT_LCD_UNIFORMS \
    float PT_GRID; \
    float gamma; \
    float shine; \
    float blend; \
    float soft;
#include "../../core/pt-grid-parameters.inc"
