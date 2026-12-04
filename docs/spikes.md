# M0 — Qt Quick + libmpv + live blur

## Acceptance and outcome

**PASS on the development workstation, 2026-12-05.**

- Video is rendered through libmpv's OpenGL render API into a
  `QQuickFramebufferObject`; no `wid` child window.
- A rounded, translucent QML panel samples and blurs the live video with
  `ShaderEffectSource` and `MultiEffect`.
- mpv wakeups deliver observed properties on Qt's GUI thread. The render context
  is created, updated, drawn, and freed on Qt's separate render thread.
- The generated 1280×720, 60 fps H.264 clip played at **59.53 new video
  frames/s**, with **65.27 UI swaps/s**, **17.03 ms p95 swap interval**, and
  **0 dropped frames / 0 render errors** over an 8.01-second measurement.
- Pause, exact seek while paused, resume, and process shutdown passed.
- Qt Test: **6 behavior tests passed**, plus init/cleanup (8 reported cases);
  no failures or skipped cases.

Evidence: [probe results](evidence/m0-report.json),
[composited screenshot](evidence/m0-blur.png),
[Qt Test results](evidence/controller-results.xml).

The repeatable smoke probe allows 5% frame-rate tolerance (>=57 fps) and requires
p95 GUI-observed swap intervals <30 ms after a two-second warmup. It measures
actual new-video-frame flags separately from Qt swaps. This is a local M0 check,
not validation of every GPU, 4K playback, or a GPU-only blur-cost measurement.

## Environment

- Windows 11 Home Single Language, build 26300, x64.
- NVIDIA GeForce RTX 3060 Laptop GPU + AMD Radeon integrated graphics; 165 Hz
  display reported by Windows.
- MSVC 2022 19.44, CMake/Ninja from the existing Visual Studio Build Tools.
- Qt **6.8.3**, MSVC 2022 x64, under `%LOCALAPPDATA%\LuminaDev\Qt`.
- libmpv **v0.42.0-248-g97f1d5071**, API 2.7; pinned hashes in
  `third_party/mpv/VERSION.txt`.
- `hwdec=auto-safe` selected **nvdec** on this machine. D3D11 decoding and
  copy-back paths still require the M1 hardware-decoding checks.

## Findings

1. Qt 6.8 exposes `QSGRendererInterface::OpenGL`; the PRD's `OpenGLRhi` spelling
   is not used. Call `QQuickWindow::setGraphicsApi` before creating the app.
2. Initialize the render context before submitting `loadfile`. QML starts
   invisible, the C++ handle is attached, and playback starts only after a
   queued `rendererReady` notification.
3. `get_proc_address` delegates to the current `QOpenGLContext`. Reset Qt's GL
   state before/after libmpv drawing. FBO dimensions already include device DPI.
4. `MPV_RENDER_PARAM_FLIP_Y=1` with `mirrorVertically=true` produces the
   correctly oriented test image. UI and blur composite over the same texture.
5. The render update callback emits a queued notification through a
   renderer-owned QObject. The receiver calls both item `update()` and window
   `update()`; updating only the window does not dirty the FBO item.
6. mpv wakeups coalesce through an atomic flag and drain `mpv_wait_event(h, 0)`
   until `MPV_EVENT_NONE`. Copy event payloads before retrieving the next event.
   No timer polls mpv properties.
7. `video-timing-offset=0` and `BLOCK_FOR_TARGET_TIME=0` avoid making Qt's render
   thread sleep for the video clock. Swap reporting uses a direct connection to
   `frameSwapped`. Advanced-control mode is deliberately disabled in this spike;
   hidden/minimized windows must be considered before enabling it.
8. The blur samples only the panel rectangle, at one-quarter resolution per
   dimension, and uses a rounded alpha mask. The full video remains visible.
9. Handle ownership keeps the mpv core alive until the GL renderer is gone.
   Shutdown requests stop, unregisters callbacks, frees the render context,
   and only then terminates the core.
10. The supplied import library is for MinGW. Generate a compatible MSVC
    `.lib` from the exact DLL's exported `mpv_*` symbols.

## Reproduce

Install the **Desktop development with C++** tools for VS 2022 and FFmpeg
with libx264. In PowerShell, install the Qt SDK in a dedicated local environment:

```powershell
python -m venv "$env:LOCALAPPDATA\LuminaDev\aqt-env"
& "$env:LOCALAPPDATA\LuminaDev\aqt-env\Scripts\python.exe" -m pip install aqtinstall==3.3.0
& "$env:LOCALAPPDATA\LuminaDev\aqt-env\Scripts\python.exe" -m aqt install-qt windows desktop 6.8.3 win64_msvc2022_64 --archives qtbase qtdeclarative qttools qtsvg --outputdir "$env:LOCALAPPDATA\LuminaDev\Qt"
```

Download the archive named in `third_party/mpv/VERSION.txt`, verify its SHA-256,
and extract it into `third_party/mpv/`. Then, from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build.ps1 -Test
.\build\lumina-spike.exe .\tests\media\test-60fps.mp4
```

`build.ps1 -QtRoot <SDK path>` supports an existing Qt installation. The build
script changes only its process environment. `generate-media.ps1` creates an
original five-second silent FFmpeg test pattern; generated media and SDK
binaries are excluded from Git. No downloaded copyrighted film is used.

The visible smoke probe needs an interactive desktop and an unobscured,
non-minimized window on a >=60 Hz display. It generates `build/m0-report.json`,
`build/m0-blur.png`, and logs. Qt Test also writes `build/controller-results.xml`.

## Boundaries and remaining validation

- This is an M0 spike, not the finished OSC or a v1 player. The small Open/Pause
  controls exercise the pipeline. Config loading, complete playback controls,
  history, settings, and Windows integration belong to later milestones.
- The render lifecycle currently targets one persistent window; minimize,
  context recreation, multi-monitor moves, and PiP need the later lifecycle work.
- No first-party `/W4` compiler warnings in the final build. clang-tidy and
  line/branch coverage have not been measured.
- CMake reports missing optional Vulkan headers; the spike uses OpenGL.
  windeployqt reports missing translation catalogs in the minimal SDK; the
  current prototype is English. Localization ships in later milestones.
- GPU-only blur cost (<2 ms), end-to-end A/V synchronization, Windows 10,
  AMD/Intel rendering, and 4K60 are **not yet verified**.
- The source reference screenshot was not attached; pixel comparison belongs
  to M2 once the actual image is available.

## API references checked before implementation

- Bundled `third_party/mpv/include/mpv/client.h`, `render.h`, `render_gl.h`.
- https://doc.qt.io/qt-6/qquickframebufferobject.html
- https://doc.qt.io/qt-6/qquickframebufferobject-renderer.html
- https://doc.qt.io/qt-6.8/qquickwindow.html
- https://doc.qt.io/qt-6.8/qml-qtquick-shadereffectsource.html
- https://doc.qt.io/qt-6/qml-qtquick-effects-multieffect.html
