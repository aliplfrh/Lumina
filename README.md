# Lumina

Lumina is a Windows media player built with C++20, Qt Quick/QML and libmpv.
It pairs a minimal dark player with a floating on-screen controller, video-aware
window sizing, and a separate Settings window. Lumina is an independent project,
not an IINA port or an official IINA product.

![Lumina player preview](docs/shots/main-preview.png)

## Download

Download the **Windows installer** (`Lumina-0.1.3-Setup.exe`) or **portable ZIP**
(`Lumina-portable.zip`) from [Releases](https://github.com/aliplfrh/Lumina/releases).
Windows 10/11 x64 is supported. This is a **pre-release**: see
[Known limitations](#known-limitations) before using it as your primary player.
The binaries are not code-signed, so Windows SmartScreen may show a warning.

The installer offers to register Lumina for its 61 supported file types.
For types already assigned to another application, Windows requires you to
confirm the change in **Settings > Apps > Default apps > Lumina**; the installer
cannot override those choices. The portable build does not install shortcuts or
file associations automatically. See [default-app.md](docs/default-app.md).

## Features

- Video and audio playback through libmpv, including local files and streams.
- Floating playback controls, playlist and quick playback adjustments.
- Ten-page Settings window; press **Ctrl+P** or click the player gear icon.
- Refreshed welcome screen with recent files and a unified playback OSD.
- New files start at 00:00 by default; playback returns to the start at the end.
- Adjustable on-screen controller auto-hide delay (0.5–10 seconds).
- Remembers the last volume across restarts (configurable under Audio).
- Resizes the player window for landscape and portrait video.
- Single-instance mode with configurable replace/enqueue behavior for File Explorer opens.
- Built-in GitHub Releases update checker in **Settings → General**.
- Bundled macOS-style **Inter** UI typography (uses SF Pro automatically when installed locally).
- Per-format Explorer document icons, category-based installer associations (Video / Audio / Playlists), Windows 11 one-click Default apps deep-link, and optional Explorer context menu.
- Per-user installer and a portable build.

## Build from source

Requirements: Windows 10/11 x64, Visual Studio 2022 C++ tools, CMake, Ninja,
PowerShell, Qt **6.8.3 MSVC 2022 x64** (Qt 6.7+ in CMake), and a compatible
libmpv Windows SDK. The exact SDK archive and SHA-256 checksums are in
[`third_party/mpv/VERSION.txt`](third_party/mpv/VERSION.txt). Download that
archive from the linked upstream release and place its `libmpv-2.dll` alongside
the tracked `include/mpv/` headers in `third_party/mpv/`. The DLL is not stored
in Git. The build script generates the MSVC import library as needed.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build.ps1
.\build\Lumina.exe
```

By default `build.ps1` looks for Qt at
`%LOCALAPPDATA%\LuminaDev\Qt\6.8.3\msvc2022_64`; override with
`-QtRoot <path>` if needed. For tests, use `scripts\build.ps1 -Test` (unit tests,
playback acceptance and geometry checks). To create release packages, install
Inno Setup 6 and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build-installer.ps1
```

Generated files appear in `dist/`. See [`PRD.md`](PRD.md),
[`UI-PRD.md`](UI-PRD.md) and [`docs/ui-status.md`](docs/ui-status.md) for the
scope and UI progress.

## Known limitations

- Some UI surfaces are unfinished or have not been visually verified against
  reference screenshots; this is not a feature-complete 1.0 release.
- The three CTest suites, playback acceptance smoke test and window geometry
  test passed for 0.1.2. Playback throughput can vary with hardware and load;
  an earlier 0.1.1 run missed the 57 fps smoke-test threshold.
- Existing Windows file defaults require user confirmation; silent installs
  cannot override a protected `UserChoice`.

## License and credits

Lumina is licensed under [GPL-3.0](LICENSE). It uses libmpv, Qt, and the
[Inter](LICENSES/Inter-OFL.txt) font family (SIL OFL 1.1). Some
document-type icons and placeholder album artwork are from IINA; provenance
and license information are in [`LICENSES/IINA-assets.md`](LICENSES/IINA-assets.md).
The app name, logo and source code are Lumina's own.
