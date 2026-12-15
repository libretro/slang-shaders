#version 450

// AGS-001 – Sunlight Shimmer Final Pass

#define PT_GRID_AGS001
#define PT_GRID_READS_SOURCE
#include "parameters.inc"
#define PT_LIGHT_FIELD
#include "../../core/pt-compositor.inc"
#include "grid.inc"
#include "../../core/pt-compositor-main.inc"
#include "../../core/pt-params-sunlight.inc"
