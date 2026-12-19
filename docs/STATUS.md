# Lumina status

Updated: 2026-12-19

The latest published build is [v0.1.4 (pre-release)](https://github.com/aliplfrh/Lumina/releases/tag/v0.1.4).
The controller and Music Mode changes below are in the development build.

## Player controls and Music Mode

- **OSC (S2):** Settings → Interface → On-screen controller → Position
  offers Bottom (default), Top and Docked. The 56 px dock stays visible
  below the video and hides in PiP. Auto-hide applies to floating controls.
- **Music Mode (S5):** audio opens in a separate player by default. Disable
  **Switch to Music Mode** under Settings → Interface to keep the main
  window. Video restores the main window. `Ctrl+Shift+M` switches manually.
- **Mini player:** collapse the artwork and close the playlist drawer to
  keep the title and playback controls. This shares playback with the full
  window. `P` activates the separate video Picture-in-Picture mode.

## Current application

- C++20, Qt Quick 6.8.3, MSVC 2022 x64 and libmpv. The application and
  preview executables are `build\Lumina.exe` and `build\LuminaPreview.exe`.
  The original rendering probe is documented in [spikes.md](spikes.md).
- Welcome and Recent Files, file/URL opening, drag and drop, playlist,
  audio and subtitle selection, keyboard controls, fullscreen and OSD
  are available. The player remembers volume, starts at zero by default,
  and rewinds and pauses at the end. Resume is optional.
- Settings has ten searchable pages. General includes single-instance
  replace/enqueue behavior, a manual update check and **Manage File Types**.
  The per-user installer offers format categories and optional Explorer
  integration. Windows asks the user to confirm default handlers; see
  [default-app.md](default-app.md).
- Video opens centered within an 80% work-area budget. Native aspect
  locking applies to the video window only. See [window-sizing.md](window-sizing.md).

## Verification and gaps

Run `powershell -ExecutionPolicy Bypass -File scripts/build.ps1 -Test`
on a Windows desktop with Qt, MSVC, the libmpv SDK and FFmpeg available.
This builds the app, runs CTest, probes playback and rendering, checks
window geometry, and exercises audio and video in `tests/player-modes.ps1`.
The probes use temporary preferences.

Local results on 2026-12-19:

- All four CTest suites passed. The 720p60 playback probe measured
  59.68 video frames/s with NVDEC, zero dropped frames and zero render errors.
- Five geometry cases passed, including portrait video above a 56 px dock.
- Five media cases passed: FLAC without artwork, embedded FLAC cover,
  sibling `cover.jpg`, video with audio, and an audio-to-video playlist change.
- Visual checks covered the 340 × 120 mini player and the dock at 320 and
  850 px wide. Keyboard and pointer interactions still need a full manual pass.

No reference images have been supplied for pixel comparisons. See
[ui-status.md](ui-status.md) for individual surfaces and remaining work,
including plugins, log viewer and advanced filters. The original 720p60
probe does not establish performance at 4K60.
