<p align="center">
  <img src="src/resources/icons/lumina.png" width="84" alt="">
</p>

<h1 align="center">Lumina</h1>

<p align="center">
  A quiet video and music player for Windows.
</p>

<p align="center">
  <a href="https://github.com/aliplfrh/Lumina/releases/download/v0.1.4/Lumina-0.1.4-Setup.exe"><strong>Download for Windows</strong></a>
  &nbsp; · &nbsp;
  <a href="https://github.com/aliplfrh/Lumina/releases/download/v0.1.4/Lumina-portable.zip">Portable ZIP</a>
  &nbsp; · &nbsp;
  <a href="https://github.com/aliplfrh/Lumina/releases/tag/v0.1.4">Release notes</a>
  <br>
  <sub>Windows 10 &amp; 11 · x64 · v0.1.4 pre-release</sub>
</p>

![Lumina playing Stillwater, a mountain lake at dusk, with floating playback controls](docs/shots/player-014.png)

## Room for the picture

Drop a film into Lumina and the window fits the frame, from a wide landscape to a portrait clip. Move the pointer to bring up the controls. Leave it still and they fade away.

Press <kbd>F</kbd> for full screen, or <kbd>P</kbd> to keep a small picture-in-picture window beside your work.

<p align="center">
  <a href="docs/shots/welcome-014.png"><img src="docs/shots/welcome-014.png" width="49%" alt="Welcome screen with Open File, Open URL and recently played media"></a>
  <a href="docs/shots/general-014.png"><img src="docs/shots/general-014.png" width="49%" alt="General settings for file types, playback and opening files in one window"></a>
</p>

**Pick up a favorite.** Open a recent file, paste a stream URL, or add a few songs to the playlist. When you open another file from Explorer, you can play it immediately or queue it in the same window.

**Choose what Lumina remembers.** By default, your volume carries over and each video starts at `00:00`. When playback ends, Lumina rewinds and pauses. Prefer to resume a longer film? Choose **Settings → General → Resume playback → Always resume**.

## Make it yours

The **installer** lets you choose video, audio and playlist formats separately. To use Lumina for movies and keep your current music player, select **Video** only. Open **Settings → General → Manage File Types** to review your choices, then [confirm them in Windows Settings](docs/default-app.md).

The **portable ZIP** runs from an extracted folder. Open `Lumina.exe` to get started. It leaves shortcuts and file associations alone unless you change them.

> **Pre-release:** Some screens are still in development. The downloads are unsigned, so Windows SmartScreen may display a warning. Check for updates in **Settings → General**.

<details>
<summary><strong>Keyboard shortcuts</strong></summary>

| Action | Shortcut |
| --- | --- |
| Open a file / URL | <kbd>Ctrl</kbd> + <kbd>O</kbd> / <kbd>Ctrl</kbd> + <kbd>U</kbd> |
| Play or pause | <kbd>Space</kbd> |
| Seek backward or forward | <kbd>←</kbd> / <kbd>→</kbd> |
| Change volume / mute | <kbd>↑</kbd> / <kbd>↓</kbd> / <kbd>M</kbd> |
| Show playlist | <kbd>Ctrl</kbd> + <kbd>L</kbd> |
| Save a screenshot | <kbd>S</kbd> |
| Open settings | <kbd>Ctrl</kbd> + <kbd>P</kbd> |

</details>

<details>
<summary><strong>Build from source</strong></summary>

Lumina uses C++20, Qt Quick/QML and libmpv. On Windows x64, install Visual Studio 2022 with the C++ tools, CMake, Ninja, PowerShell and Qt **6.8.3 MSVC 2022 x64** (minimum Qt 6.7).

1. Download the SDK pinned in [`third_party/mpv/VERSION.txt`](third_party/mpv/VERSION.txt) and verify its SHA-256 checksums.
2. Place `libmpv-2.dll` in `third_party/mpv/` alongside `include/`. The build script generates the MSVC import library.
3. Run these commands from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build.ps1
.\build\Lumina.exe
```

The default Qt path is `%LOCALAPPDATA%\LuminaDev\Qt\6.8.3\msvc2022_64`. Pass `-QtRoot <path>` to use another location.

For unit, playback and geometry tests, install FFmpeg with libx264 and add `-Test` to the build command. To create the installer and portable ZIP in `dist/`, install Inno Setup 6 and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build-installer.ps1
```

[Product brief](PRD.md) · [Interface specification](UI-PRD.md) · [UI progress](docs/ui-status.md)

</details>

## License and credits

Lumina is an independent [GPL-3.0](LICENSE) project built with [Qt](https://www.qt.io/) and [libmpv](https://mpv.io/). It includes [Inter](LICENSES/Inter-OFL.txt) under the SIL Open Font License. Some document icons and placeholder album artwork come from IINA; see the [asset credits](LICENSES/IINA-assets.md).
