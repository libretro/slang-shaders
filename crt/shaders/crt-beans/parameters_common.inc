// SPDX-License-Identifier: MIT

#pragma parameter InterlacingType "Interlacing type (0: bob, 1: weave, 2: VGA, 3: off)" 1.0 0.0 3.0 1.0
#pragma parameter OddFieldFirst "Interlacing phase (0: odd field first, 1: even field first)" 0.0 0.0 1.0 1.0
#pragma parameter OverscanHorizontal "Horizontal overscan (proportion to crop)" 0.0 0.0 0.1 0.01
#pragma parameter OverscanVertical "Vertical overscan (proportion to crop)" 0.0 0.0 0.1 0.01
#pragma parameter MaxSpotSize "Maximum scanline size (proportion of line)" 0.90 0.6 1.0 0.05
#pragma parameter MinSpotSize "Minimum scanline size (proportion of maximum)" 0.4 0.3 1.0 0.1
#pragma parameter MaskType "Mask type (0:off 1:subpixel 2:rgb 3:dynamic 4:monochrome)" 2.0 0.0 4.0 1.0
#pragma parameter MaskSmoothness "Mask smoothness" 0.0 0.0 1.0 0.05
#pragma parameter SubpixelPattern "Monitor subpixel pattern (0: RGB, 1: BGR)" 0.0 0.0 1.0 1.0
#pragma parameter SubpixelMaskPattern "Static mask width (1: auto, 2-6: pixels per repeat)" 1.0 1.0 6.0 1.0
#pragma parameter DynamicMaskTriads "Target phosphor triads (dynamic / auto width)" 500.0 400.0 800.0 10.0
#pragma parameter MaskMitigation "Mask brightness boost" 1.0 0.0 1.0 0.05
#pragma parameter GlowSigma "Glow width (proportion of screen height)" 0.05 0.01 0.10 0.01
#pragma parameter GlowAmount "Glow amount (mix ratio)" 0.04 0.0 0.10 0.005
#pragma parameter OutputGamma "Output gamma (0: sRGB, 1: 2.2, 2: 2.4)" 1.0 0.0 2.0 1.0
