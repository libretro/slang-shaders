# Parameters for crt-beans

## Output gamma

This should be set to the gamma of your TV or monitor.

| Value | Output gamma |
| --- | --- |
| 0 | sRGB |
| 1 | 2.2 (default) |
| 2 | 2.4 |

Most people will not need to change this. Most monitors and many TVs are calibrated roughly to 2.2 gamma, which is the default. Many TVs (especially OLEDs and sets calibrated for dark-room viewing) use 2.4 gamma. Some monitors use sRGB gamma, which handles very dark shades differently. The difference is mostly noticeable in the glow, but can be significant. You can check whether your display uses sRGB or 2.2 gamma with [this shadertoy](https://www.shadertoy.com/view/7sjBWD).

## Horizontal and vertical overscan

Controls how much of the image is cropped from the left/right and top/bottom edges. Most CRT TVs cropped a small portion of the picture around the edges. For the best image quality, turn overscan cropping _off_ in your emulator or core options and use these parameters instead.

Values represent the total proportion of the image to crop, so `0.06` crops 3% from each opposite edge. The remaining image is scaled to fill the screen at the expected aspect ratio.

## Maximum and minimum scanline size

These parameters control the thickness of the bright scanlines and the dark gaps between them.

- **Maximum scanline size** controls how thick the brightest scanlines are. At `1.0`, full-brightness scanlines merge completely with no dark gap between them. Lower values leave larger dark gaps for more defined scanlines, which also reduces overall brightness proportionally (for example, `0.9` reduces brightness by about 10%).
- **Minimum scanline size** controls how thin darker scanlines get compared to the maximum size. At `1.0`, all scanlines have the same thickness regardless of brightness. Lower values make darker scanlines narrower than bright ones, as on a real CRT TV (for example, `0.4` means the darkest scanlines are 40% as thick as the brightest). This setting does not change overall brightness.

## Mask type

Selects the type of CRT phosphor mask to simulate. All of the color mask modes simulate an [aperture grille](https://en.wikipedia.org/wiki/Aperture_grille).

| Value | Mask |
| --- | --- |
| 0 | Disabled |
| 1 | Subpixel |
| 2 | RGB (default) |
| 3 | Dynamic |
| 4 | Monochrome |

- **RGB (default):** Simulates red, green, and blue phosphor stripes using whole screen pixels for each repeating triad. Because each triad repeats on an exact number of pixels, the pattern stays even and avoids uneven banding. It does not rely on your display's physical subpixel layout, so it works consistently on LCDs, OLEDs, and rotated (TATE) screens. Because separating red, green, and blue takes at least 3 pixels per triad, this mask automatically turns off on lower-resolution displays where automatic sizing would drop below 3 pixels (such as 720p, Steam Deck, or rotated 1080p), or if **Static mask width** is set to `2`.
- **Subpixel:** An alternative for lower-resolution displays with standard RGB or BGR subpixel layouts. It uses individual subpixels to draw finer triads, so the mask density depends on your monitor's resolution. It will not look right on displays with non-standard subpixel layouts (such as many OLEDs) or when the screen is rotated (TATE mode).
- **Dynamic:** Draws the exact number of triads set by **Target phosphor triads** across the screen regardless of monitor resolution, for a consistent look across different displays. Like **RGB**, it works on any subpixel layout and orientation. Because triads may not line up evenly with output pixels, it can look softer or slightly less uniform than **RGB**, and it fades out automatically on very low-resolution screens.
- **Monochrome:** Draws alternating light and dark vertical stripes without separating red, green, and blue. It preserves colors without color fringing, works at lower resolutions (down to 2 pixels per repeat), and does not depend on your monitor's subpixel layout.
- **Disabled:** Turns the mask off. Recommended for low-resolution displays with non-standard subpixel layouts (such as the Steam Deck OLED) or when you want the clean look of a high-resolution CRT monitor with a very fine mask.

### Mask smoothness

Softens the mask pattern (range `0.0` to `1.0`, default `0.0`). At `0.0`, the mask is at full sharpness; higher values soften the edges and reduce mask contrast until the mask fades out completely at `1.0`.

- For **RGB** and **Dynamic**, overall brightness stays the same as smoothness increases.
- For **Monochrome**, the dark stripes gradually lighten toward white, and at `1.0` the mask disappears completely.

Has no effect on the **Subpixel** mask or when the mask is disabled.

### Target phosphor triads

Sets the desired number of phosphor triads across the width of the screen (range `400`–`800`, default `500`). Higher values create a finer mask; lower values create a coarser mask.

- With **Dynamic**, this sets the triad count directly.
- With **RGB**, **Subpixel**, or **Monochrome** when **Static mask width** is set to `1` (auto), this is used as a target to pick the closest whole-pixel mask width. Because auto mode chooses a whole number of pixels, small adjustments may not be visible until the mask steps to a different pixel width. In **RGB** mode, setting this high enough that fewer than 3 pixels are available per triad disables the mask.

Has no effect when the mask is disabled or when **Static mask width** is set manually (`2`–`6`).

### Static mask width and monitor subpixel pattern

**Static mask width** controls how many screen pixels are used for each repeating pattern in the **RGB**, **Subpixel**, and **Monochrome** masks (range `1`–`6`, default `1`):

- **1 (auto, default):** Automatically chooses a whole-pixel width based on your screen resolution and **Target phosphor triads**. With the default target of `500`, standard 4:3 displays use 3 pixels per triad at 1080p, 4 at 1440p, and 6 at 4K. On narrower or lower-resolution screens where auto mode disables the **RGB** mask (such as 1080p in 8:7 aspect ratio), you can either lower **Target phosphor triads** slightly or set the width to `3` manually.
- **2–6:** Uses the chosen number of pixels per repeat directly, ignoring **Target phosphor triads**:
  - **RGB:** Supports `3`–`6` pixels per triad (`2` disables the mask).
  - **Subpixel:** Supports `2`–`5` pixels per triad (`6` behaves the same as `5`).
  - **Monochrome:** Supports `2`–`6` pixels per repeat, alternating light and dark pixels evenly (with one extra light pixel for odd widths).

**Static mask width** has no effect on the **Dynamic** mask or when the mask is disabled.

**Monitor subpixel pattern** (`0`: RGB, `1`: BGR) applies only to the **Subpixel** mask and should match your display. If it does not match, the subpixel mask may look distorted.

### Mask brightness boost

Controls how much to compensate for the brightness loss caused by the mask (range `0.0` to `1.0`, default `1.0`). At `0.0`, the mask stays at full strength everywhere and the image is dimmer. Higher values keep the mask strong in darker areas while gradually fading it out in brighter areas to preserve brightness. At `1.0`, the brightest parts of the image have no brightness loss.

## Glow amount and width

These parameters simulate the soft halo around bright parts of the image caused by light scattering inside the CRT glass (sometimes called "bloom" or "diffusion").

- **Glow amount** controls the strength of the glow by mixing the blurred halo with the original image (for example, `0.05` mixes 5% glow with 95% original image).
- **Glow width** controls how far the glow spreads across the screen, as a proportion of screen height.

Glow is available only in the full presets; the fast presets omit it for better performance.

## Interlacing

Controls how high-resolution interlaced video (such as 480i) and low-resolution VGA modes are drawn, using **Interlacing type** and **Interlacing phase**.

When the input has 300 vertical lines or fewer, no interlacing is applied (except line doubling in **VGA** mode).

### Interlacing type

- **Bob (0):** Alternates between odd and even scanline fields each frame, just like an interlaced CRT TV. This can cause noticeable flicker. Some flickering is authentic to original hardware, though certain modern monitors and TVs can flicker more severely or retain flicker briefly after interlaced content ends, [due to the way they work](https://news.ycombinator.com/item?id=42507741).
- **Weave (1, default):** Draws and blends both fields together every frame to avoid the flicker of bob mode. On 480p output, this gives a soft 480i-like look. Weave mode has a higher performance cost because it draws twice as many scanlines.
- **VGA (2):** Enables [VGA line doubling](https://github.com/dosbox-staging/dosbox-staging/issues/2283#issue-1589164907) for inputs below 350 vertical lines—for example, [DOS mode 13h](https://en.wikipedia.org/wiki/Mode_13h) (200 lines) is drawn as 400 scanlines. Inputs of 350 lines and above are drawn progressively without interlacing.
- **Off (3):** Disables interlacing simulation completely, drawing one scanline per vertical line of the input.

### Interlacing phase

Controls whether even-numbered frames show the top/odd field (`0`, default) or the bottom/even field (`1`). If interlaced motion looks jittery or out of order in **Bob** mode, toggle this setting.

## Analog signal simulation

Each preset simulates a different video connection:

- [`crt-beans`](../presets/crt-beans.slangp) and [`crt-beans-fast`](../presets/crt-beans-fast.slangp): Clean CRT look without analog signal blurring.
- [`vga`](../system-presets/vga.slangp) and [`vga-fast`](../system-presets/vga-fast.slangp): Clean CRT look with VGA line doubling, sharper monitor-like scanlines, and no mask by default.
- [`crt-beans-rgb`](../presets/crt-beans-rgb.slangp) and [`crt-beans-fast-rgb`](../presets/crt-beans-fast-rgb.slangp): RGB connection with horizontal softness across red, green, and blue.
- [`crt-beans-s-video`](../presets/crt-beans-s-video.slangp) and [`crt-beans-fast-s-video`](../presets/crt-beans-fast-s-video.slangp): S-Video connection with separate sharpness for brightness (luma) and color (chroma).
- [`crt-beans-ntsc`](../presets/crt-beans-ntsc.slangp) and [`crt-beans-fast-ntsc`](../presets/crt-beans-fast-ntsc.slangp): NTSC composite connection, including classic composite artifacts such as dot crawl, color bleeding, and rainbow effects.

### Signal bandwidth

Controls horizontal sharpness (in MHz). Higher values produce a sharper picture; lower values add more horizontal blur.

- **Video bandwidth** (RGB presets) affects red, green, and blue equally.
- **Luma bandwidth** controls brightness sharpness.
- **Chroma bandwidth** controls color sharpness and how much colors bleed across edges.

| Parameter | Preset | Default | Range |
| --- | --- | --- | --- |
| Video bandwidth | RGB | 7.0 | 0.6–12.0 |
| Luma bandwidth | S-Video | 5.6 | 0.6–12.0 |
| Chroma bandwidth | S-Video | 0.7 | 0.6–2.0 |
| Luma bandwidth | NTSC | 4.0 | 0.6–6.0 |
| Chroma bandwidth | NTSC | 1.0 | 0.6–2.0 |

In the NTSC presets, luma and chroma bandwidth control the console's outgoing signal before it is combined into composite video. The simulated TV always applies additional color filtering when decoding the signal, so raising chroma bandwidth will not completely remove color blur.

### Luma trap depth

Available in the NTSC presets.

Softens fine brightness detail that can be mistaken for color in composite video, reducing false colors and rainbow artifacts on fine text and patterns.

Ranges from `0` (off, default in the generic NTSC presets) to `32` (strongest). Strong settings can soften fine detail or add faint halos (ringing) around sharp edges, so use the lowest value that reduces unwanted false color to your liking.

### Composite Y/C filter

Available in the NTSC presets.

Controls how the simulated TV separates brightness (Y) from color (C):

- **Notch (0):** A basic filter found in early TVs. Produces the softest image and the most classic composite color artifacts.
- **Comb (1):** A 3-line comb filter found in higher-end 1980s TVs and common in the 1990s. Sharper than a notch filter, though it can create artifacts along horizontal edges on some consoles.
- **Adaptive comb (2, generic default):** A 2D adaptive comb filter found in late 1990s and 2000s TVs. Avoids most of the edge artifacts of a standard comb filter, though it can be slightly softer.

### NTSC system

Available in the NTSC presets.

Selects which console's composite video timing to simulate:

| Value | System |
| --- | --- |
| 0 | Standard NTSC (generic default) |
| 1 | NES |
| 2 | Master System |
| 3 | PC Engine / TurboGrafx-16 |
| 4 | Genesis / Mega Drive |
| 5 | SNES |
| 6 | Saturn |
| 7 | PlayStation |
| 8 | Nintendo 64 |

Each console generates its composite signal slightly differently, which affects the look and movement of dot crawl, rainbow patterns, and other composite artifacts.

Choose the system you are playing, or **Standard NTSC** for a generic composite signal. For best results, turn off any internal upscaling in your emulator or core so the shader receives the console's native resolution.

### Console preset defaults

The [console presets](../../system-presets/) (available in both normal and fast variants) come pre-configured to approximate each console's composite video output paired with a typical TV filter for its era.

| System | Luma (MHz) | Chroma (MHz) | Luma trap depth | Y/C filter |
| --- | ---: | ---: | ---: | --- |
| NES | 6.0 | 2.0 | 0 | Notch |
| Master System | 2.0 | 1.1 | 0 | Notch |
| PC Engine / TurboGrafx-16 | 5.0 | 2.0 | 0 | Notch |
| Genesis / Mega Drive | 2.0 | 1.1 | 0 | Notch |
| SNES | 5.0 | 0.8 | 0 | Notch |
| Saturn | 6.0 | 0.8 | 16 | Notch |
| PlayStation | 2.8 | 0.8 | 14 | Adaptive comb |
| Nintendo 64 | 6.0 | 0.8 | 0 | Adaptive comb |

You can adjust any of these parameters after loading a preset—for example, switching to **Adaptive comb** on an older console for a sharper image, or **Notch** on a newer console for a softer, older-TV look.
