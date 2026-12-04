# Window sizing (UI-PRD S1)

Lumina opens at the video's own shape. The window is not a fixed box with
letterbox bars; a 9:16 phone clip gives a tall window, a 2.40:1 scope film gives
a wide one, and resizing preserves that ratio.

## Open behaviour

1. mpv reports the video's display size (`video-out-params.dw/dh`, which
   already accounts for rotation and pixel aspect).
2. `ScreenHints.windowSizeFor()` scales that size to fit **80% of the screen
   work area** (the desktop minus the taskbar), never below 320 x 180.
3. The window is centred on that screen.
4. When "Animate window resize" is on, width, height and position animate
   together over 180 ms so the video never stretches mid-flight.

`Settings > General > On launch` offers `Welcome` or `Player`; if the window is
already open, `UiSettings.resizeOnOpen` picks between:

| Value    | Behaviour |
| -------- | --------- |
| `fit`    | size to the video (default) |
| `keep`   | leave the current size alone |
| `screen` | fill the work-area budget regardless of the video |

## Aspect lock while resizing

`WindowChrome` installs a native `WM_SIZING` filter. It derives the missing
dimension from the video aspect and re-anchors the edge opposite the one being
dragged, so the window does not jump. Corner drags follow whichever axis the
pointer moved further.

A docked title bar is subtracted before the ratio is applied, so a 32 px bar
never becomes part of the video area. The maths lives in
`src/app/ResizeGeometry.h` with no Qt or Win32 dependency, so it can be unit
tested headless.

Lock is on by default and can be toggled from **Video > Lock aspect ratio** or
the Layout pane.

## Size presets

**Video > Window Size** offers 50 / 100 / 150 / 200 % of the video's native
size, plus **Fit screen** and **Fit video**. `100 %` maps to the video's exact
pixel size, so a 1920x1080 clip opens at 1920x1080 even on a 4K display.

## Verification

```powershell
powershell -File tests\geometry.ps1
```

Opens landscape, portrait, scope and square clips and asserts the window ratio
is within 1% of the video, fits inside the 80 % budget, and is centred:

```
landscape-16x9.mp4   video  1280x720   window  1280x720   ratio 1.778  drift 0.00%
portrait-9x16.mp4    video   720x1280  window   611x1086  ratio 0.563  drift 0.02%
scope-24x10.mp4      video  1920x800   window  1920x800   ratio 2.400  drift 0.00%
square.mp4           video   720x720   window   720x720   ratio 1.000  drift 0.00%
```

The unit test `resize-geometry` additionally replays ten randomised drags and
asserts the ratio never drifts (AC-S1-3).

## Limitations

- The window follows the video on open. It does not resize itself again if the
  aspect changes mid-playback (an aspect override or rotation) until the next
  open; that is deliberate so the window does not jump while watching.
- Multi-monitor: sizing uses the screen the window is currently on, falling
  back to the primary screen.