/*
  ____  _          _
 |  _ \(_)_  _____| |
 | |_) | \ \/ / _ \ |
 |  __/| |>  <  __/ |
 |_|___|_/_/\_\___|_|
 |_   _| __ __ _ _ __  ___ _ __   __ _ _ __ ___ _ __   ___ _   _
   | || '__/ _` | '_ \/ __| '_ \ / _` | '__/ _ \ '_ \ / __| | | |
   | || | | (_| | | | \__ \ |_) | (_| | | |  __/ | | | (__| |_| |
   |_||_|  \__,_|_| |_|___/ .__/ \__,_|_|  \___|_| |_|\___|\__, |
                          |_|             FINAL COMPOSITOR  |___/
    v3.1 by mattakins
    Copyright (C) 2025-2026 Matt Akins.
    License: MIT

    Final-pass setup shared by every grid. A grid's final pass includes this
    file, then its own grid code, then pt-compositor-main.inc.

    A grid whose final pass only blends cached coverage (Authentic GBC)
    defines PT_COMPOSITOR_UNIFORMS in its parameters.inc and supplies its own
    finishGrid(). Every other grid supplies its LCD sample from the input pass
    through sampleLCD().

*/

#ifndef PT_COMPOSITOR_UNIFORMS
#define PT_CUSTOM_LCD
#endif
#include "pixel_transparency.inc"
