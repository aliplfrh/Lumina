# Lumina status

Updated: 2026-12-05

## M0 — PASS (development workstation)

- C++20 / Qt 6.8.3 / CMake / MSVC / libmpv spike builds successfully.
- Live video and rounded translucent blur render together at approximately
  60 fps; no dropped frames or render errors in the recorded probe.
- Observed properties, async command errors, pause/seek/resume and teardown
  verified. Six Qt Test behavior cases pass.
- Local runnable: `build/lumina-spike.exe`.
- Results, instructions, limitations: [spikes.md](spikes.md).
- Milestone tag: `m0`.

## Requirement traceability

- **FR-PLAY-1:** CLI and file-dialog opening exercised by the spike; other
  opening paths are M1 work.
- **FR-PLAY-2:** pause/resume/exact seek exercised; full playback controls
  remain M1 work.
- **FR-PLAY-3:** `auto-safe` selected hardware NVDEC locally; D3D11-specific
  behavior and settings are not yet verified.
- **FR-OSC-1:** video/blur compositing proven; final OSC layout is M2 work.
- **NFR-1:** local 720p60 probe passed; full 4K60 target remains unverified.
- **NFR-2:** quarter-resolution blur implemented; GPU-only 2 ms target
  remains unmeasured.
- **NFR-9:** final MSVC `/W4` compile had no first-party warnings;
  clang-tidy baseline remains unverified.

No complete P0 functional requirement is claimed from the M0 spike alone.

## UI track preview

- U0 design system, gallery, and reusable components are built and previewed.
- U1 main player window, OSC, OSD, toast, spinner, and error dialog are built.
- U2 sidebars for playlist/chapters, quick settings, layout, and plugin stub are
  built.
- U3 welcome, Open URL, and Jump-to previews are built; menus are partial.
- U4 settings window has General/Interface/Playback/Subtitles tabs wired.
- U5 music-mode window and PiP behaviour are built; auto-switch is pending.
- U6 history, inspector, and dialog previews are built; log viewer and filter
  presets are stubs.
- No reference captures were supplied, so all surfaces are UNVERIFIED and no
  pixel-diff numbers are reported. See [ui-status.md](ui-status.md).

## Remaining milestones

M1 core playback, M2 OSC, M3 input/playlist/tracks, M4 persistence/settings,
M5 Windows integration, M6 advanced features, M7 packaging: **not started**.
