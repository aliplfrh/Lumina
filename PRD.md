# PRD: Lumina Player (IINA-style media player for Windows)

*Working name "Lumina". Written as an execution brief for a coding agent. Version 1.0.*

## 0. How the agent must use this document

1. Read the whole PRD before writing code. Build in the milestone order in section 12. Do not skip ahead.
2. After each milestone: build, run the milestone's acceptance tests, commit, and write a short status note (what works, what is stubbed, what is known broken).
3. Never invent library APIs. Check the real libmpv header (`client.h`, `render.h`, `render_gl.h`) and the Qt 6 docs before using a function. If something is unclear, write a minimal spike program to verify it.
4. Prefer the simplest implementation that meets the acceptance criteria. Do not add features not listed here without asking.
5. Every requirement has an ID (e.g. FR-OSC-3). Reference IDs in commit messages.
6. Exact pixel values below are targets taken from the reference screenshot. Treat them as design tokens in one file (`Theme.qml`) so they can be tuned without touching logic.
7. Do not copy IINA source code, icons, name or branding. IINA is GPL-3 and a separate project. This is a clean-room implementation of the *behavior and look*, using mpv as the engine.

## 1. Product summary

Lumina is a Windows 10/11 desktop video and music player built on **libmpv**. It reproduces the look and feel of IINA on macOS: a clean dark window, video that fills the whole frame, and a **floating, translucent, blurred on-screen controller (OSC)** that appears over the video and auto-hides. It keeps mpv's power (every codec, `mpv.conf`, scripts, `input.conf`) behind a friendly UI.

### 1.1 Goals

- G1: Visual fidelity to the reference design (floating blurred controller, dark chrome, minimal UI).
- G2: Plays practically any local video/audio/stream with hardware decoding on Windows.
- G3: Smooth, low-latency, frame-accurate seeking and no UI stutter during playback.
- G4: Power-user compatibility with mpv configuration.
- G5: Installable, signed-ready packaging (installer and portable zip).

### 1.2 Non-goals (v1)

- No macOS/Linux builds (keep code portable, but do not test them).
- No plugin/JS extension system (v2 only).
- No media library/cloud sync/account system.
- No Touch Bar, Force Touch or Apple-specific features.

### 1.3 Target users

People who want mpv's playback quality without configuring mpv: students, video watchers, music listeners, and power users who still want to edit `mpv.conf`.

## 2. Technology decisions (fixed unless a spike proves them impossible)

| Area | Decision | Reason |
| --- | --- | --- |
| Language | C++20 (core) + QML (UI) | Native speed, direct libmpv C API |
| UI framework | **Qt 6.7+ (Qt Quick, Qt Quick Controls 2)** | Lets QML controls composite over the video, supports blur via `MultiEffect`/`ShaderEffectSource`, HiDPI, accessibility |
| Video engine | **libmpv** via the **render API with OpenGL** (`mpv_render_context`, `MPV_RENDER_API_TYPE_OPENGL`) | The render API draws into Qt's framebuffer, so QML can overlay and blur on top. Embedding with `wid` creates a native child window that QML cannot draw over |
| Qt scene graph backend | OpenGL (force `QSGRendererInterface::OpenGLRhi`) | Required to share a GL context with libmpv |
| Build | CMake + vcpkg (or Qt's installer), MSVC 2022, Ninja | Standard Windows toolchain |
| Storage | JSON for settings, SQLite (via Qt SQL) for history | Simple and robust |
| Streaming | Bundled `yt-dlp.exe` (optional, user-updatable) | mpv's `ytdl_hook` uses it |
| Installer | Inno Setup (exe) + portable zip | Easy and widely accepted |
| Tests | Qt Test (unit), Squish-free manual checklist (UI), a scripted smoke test | Keep it simple |

**libmpv source:** use prebuilt `libmpv-2.dll` (the `mpv-dev` Windows builds by shinchiro or zhongfly) placed in `third_party/mpv/`. Record the exact version and checksum in `third_party/mpv/VERSION.txt`.

**License:** ship Lumina as **GPL-3.0** (libmpv GPL builds are GPL). Include a LICENSES/ folder with third-party notices (mpv, FFmpeg, Qt LGPL, yt-dlp).

## 3. Architecture

### 3.1 Repository layout

```
lumina/
  CMakeLists.txt
  third_party/mpv/        (headers, libmpv-2.dll, VERSION.txt)
  src/
    app/                  main.cpp, Application, SingleInstance, CommandLine
    core/
      MpvController.*     wraps mpv_handle: commands, properties, events
      MpvRenderItem.*     QQuickFramebufferObject that renders via mpv_render_context
      PlayerState.*       QObject exposing observed properties to QML
      Playlist.*          model for playlist (QAbstractListModel)
      TrackModel.*        audio/sub/video track lists
      ChapterModel.*
      Settings.*          JSON settings + defaults + migration
      History.*           SQLite playback history + resume positions
      Thumbnailer.*       seek-bar preview thumbnails
      KeyBindings.*       input map (default + user input.conf)
      WinIntegration.*    taskbar progress, SMTC media keys, file assoc, power requests
    ui/qml/
      Main.qml, Theme.qml, VideoSurface.qml
      osc/ FloatingOSC.qml, SeekBar.qml, VolumeSlider.qml, IconButton.qml, TimeLabel.qml
      windows/ SettingsWindow.qml, AboutDialog.qml, OpenUrlDialog.qml
      panels/ PlaylistPanel.qml, SubtitlePanel.qml, AudioPanel.qml, VideoFilterPanel.qml, InspectorPanel.qml
      music/ MusicMode.qml
    resources/ icons (SVG), fonts, qml.qrc
  tests/
  installer/ lumina.iss
  docs/
```

### 3.2 Threading and data flow

- mpv runs its own threads. Create one `mpv_handle` and a **wakeup callback** that posts to the Qt main thread (`QMetaObject::invokeMethod(..., Qt::QueuedConnection)`), which then drains `mpv_wait_event(h, 0)` until `MPV_EVENT_NONE`. Never call blocking mpv functions on the render thread.
- Rendering: `MpvRenderItem` (a `QQuickFramebufferObject`) owns the `mpv_render_context`. Create it in the render thread with a `get_proc_address` callback (`QOpenGLContext::getProcAddress`). Set the update callback to call `QQuickWindow::update()` via a queued call. Call `mpv_render_context_render` with the FBO and its size each frame, and `mpv_render_context_report_swap` after swap.
- State: `PlayerState` observes properties with `mpv_observe_property` and re-emits them as Qt properties (see section 8). QML binds to `PlayerState` only. QML never talks to libmpv directly.
- Commands: QML calls `Player.command([...])` or typed helpers (`Player.togglePause()`, `Player.seek(sec, mode)`), which map to `mpv_command_async`.

### 3.3 Required mpv defaults set at startup

```
vo=libmpv          (render API)
hwdec=auto-safe    (user can switch to d3d11va / d3d11va-copy / no)
keep-open=yes
idle=yes
force-window=no
osc=no             (built-in OSC disabled; Lumina draws its own)
osd-bar=no
input-default-bindings=no   (Lumina supplies bindings)
input-vo-keyboard=no        (Qt handles input)
cursor-autohide=no          (Lumina handles cursor)
save-position-on-quit=no    (Lumina's History handles resume)
screenshot-directory=<Pictures>\Lumina
```

User config: load `%APPDATA%\Lumina\mpv.conf` and `%APPDATA%\Lumina\input.conf` and `scripts\` (mpv Lua scripts allowed). User `mpv.conf` may override defaults except `vo`, `osc`, `input-vo-keyboard` (log a warning when ignored).

## 4. Visual design specification (from the reference screenshot)

The reference shows: a dark rounded window titled with the file name, a black video area, and a **floating controller** in the lower part of the window containing two rows.

### 4.1 Design tokens (`Theme.qml`)

| Token | Value |
| --- | --- |
| `windowBg` | `#000000` (video letterbox) |
| `titleBarBg` | `#2B2B2B` at 95% opacity |
| `titleText` | `#E6E6E6`, Segoe UI Variable Text, 12px, semibold |
| `oscBg` | `rgba(28,28,30,0.55)` over blurred video |
| `oscBlurRadius` | 40px (target; downsample for performance) |
| `oscBorder` | 1px `rgba(255,255,255,0.08)` |
| `oscRadius` | 12px |
| `oscWidth` | `clamp(380px, 76% of window width, 560px)` |
| `oscHeight` | 76px (two rows) |
| `oscBottomMargin` | 24px (20% of window height max) |
| `oscPadding` | 14px horizontal, 10px vertical |
| `rowGap` | 8px |
| `iconColor` | `#EDEDED`; hover `#FFFFFF`; disabled `#6B6B6B` |
| `iconSize` | 16px (right group), 18px (volume), 20px (skip buttons) |
| `playButtonSize` | 28px glyph, 44px hit target |
| `seekTrackHeight` | 3px, color `rgba(255,255,255,0.28)`; elapsed `#FFFFFF` |
| `seekKnob` | 2px wide x 12px tall white rounded tick (not a circle) |
| `bufferedColor` | `rgba(255,255,255,0.45)` |
| `volumeTrack` | 64px wide, 3px high; knob is a 12px white circle |
| `timeFont` | Segoe UI Variable, 11px, tabular numerals, `#D0D0D0` |
| `osdText` | 24px, white, shadow 0 2px 8px rgba(0,0,0,0.6) |
| `fadeMs` | 250 (OSC fade in/out) |
| `autoHideMs` | 2500 after last mouse move (while playing) |

### 4.2 Floating OSC layout

**Row 1 (controls):** left: volume icon (click = mute) + volume slider. Center (true horizontal center of the OSC, independent of the side groups): Rewind (seek -10s on click; hold = scrub back), large Play/Pause, Forward (+10s). Right group, in this order: Fullscreen, Picture-in-Picture (mini always-on-top window), Audio tracks, Playlist/Subtitles menu, Settings (gear).

**Row 2 (seek):** elapsed time (left, `mm:ss` or `h:mm:ss`), seek bar (flexible width), remaining or total time (right; click toggles remaining/total).

**Behavior:**

- OSC is hidden by default on first frame, appears on mouse movement over the window, hides after `autoHideMs`. It stays visible while the mouse is over it, while paused, or while a menu from it is open.
- Cursor also hides with the OSC during playback in fullscreen.
- The OSC is draggable? **No** (fixed position). A settings option allows position: bottom (default), top, or floating-left/right.
- Hover over the seek bar shows a time tooltip and a thumbnail above the cursor.
- Clicking/dragging the seek bar seeks. Dragging uses `seek ... absolute+keyframes` while dragging, then an exact seek on release.
- Chapter markers show as small gaps in the seek track; hovering shows the chapter title.

### 4.3 Window chrome

- Frameless-style custom title bar is **optional**. Default: use the native Windows 11 title bar with dark mode (`DWMWA_USE_IMMERSIVE_DARK_MODE`) and Mica/rounded corners. Title shows the file name (or `Lumina` when idle).
- Setting `Full-window content`: video extends under a transparent title bar (like the reference); title bar appears on mouse movement. Implement with a custom `FramelessWindowHint` window and manual resize handles (`WM_NCHITTEST`) only if the native approach cannot match; mark this as a stretch item (FR-WIN-6).
- Window opens at video's native size, clamped to 80% of the screen work area, centered, aspect ratio locked while resizing (`WM_SIZING` handling), with an option to unlock.
- Dark theme only in v1 (light OSC variant is v2).

## 5. Functional requirements

Priority: **P0** must ship in v1.0, **P1** should ship, **P2** nice to have.

### 5.1 Playback core (FR-PLAY)

- FR-PLAY-1 (P0): Open files via File > Open, drag-and-drop, command line argument, Explorer "Open with", and paste (Ctrl+V of path or URL).
- FR-PLAY-2 (P0): Play/pause, stop, seek (relative and absolute), frame-step forward/back (`.` and `,`), speed 0.25x-4x in steps (`[`, `]`, reset with Backspace).
- FR-PLAY-3 (P0): Hardware decoding via D3D11 (`hwdec=auto-safe`), with a Settings toggle. Show active decoder in the Inspector.
- FR-PLAY-4 (P0): Resume playback position per file (see History). On open, if a saved position exists and is >5% and <95% of duration, resume automatically (setting: Always / Ask / Never).
- FR-PLAY-5 (P0): After-playback actions: continue playlist / stop / loop file / loop playlist / quit.
- FR-PLAY-6 (P1): A-B loop (`L` sets A, then B, then clears).
- FR-PLAY-7 (P1): Open network URLs (HTTP/HTTPS/RTSP/HLS/DASH) and, via yt-dlp, supported sites. Show a spinner while buffering.
- FR-PLAY-8 (P1): Open folder / disc-image DVD/BD folders if mpv supports them.
- FR-PLAY-9 (P0): Prevent sleep and screensaver while playing (`SetThreadExecutionState`).

### 5.2 Floating OSC and OSD (FR-OSC)

- FR-OSC-1 (P0): Implement the OSC exactly per section 4. All icons are SVG, tinted via Theme.
- FR-OSC-2 (P0): Seek bar supports keyboard focus and screen readers (`Accessible.role: Slider`).
- FR-OSC-3 (P0): Volume slider 0-100 (setting: allow up to 130). Scroll wheel over video changes volume by 5 (setting to disable or change to seek).
- FR-OSC-4 (P1): Seek-bar thumbnails (see 5.9).
- FR-OSC-5 (P0): OSD toasts for volume, seek time, speed, subtitle delay, track changes, screenshot saved. Shown top-left, fades after 1.2s.
- FR-OSC-6 (P1): Rewind/forward buttons: click = skip (default 10s, setting), right-click or long-press = previous/next file.
- FR-OSC-7 (P1): OSC layout options: bottom floating (default), top, or classic bar docked at the bottom.

### 5.3 Window and display (FR-WIN)

- FR-WIN-1 (P0): Fullscreen toggle (`F`, double-click video, `Alt+Enter`, OSC button). Use borderless fullscreen on the current monitor.
- FR-WIN-2 (P0): Always-on-top toggle (`T`).
- FR-WIN-3 (P0): Picture-in-Picture: a small (default 320x180), always-on-top, borderless-ish window with aspect lock, showing only video and a minimal hover control (play/pause, close, return). Position remembered.
- FR-WIN-4 (P0): Resize presets: 50%, 100%, 150%, 200%, fit to screen (Window menu and keys `1`..`4`).
- FR-WIN-5 (P0): Remember window size/position per session. Reopen at the last position on the same monitor setup.
- FR-WIN-6 (P2): Full-window content with transparent title bar (see 4.3).
- FR-WIN-7 (P0): HiDPI and multi-monitor correct. Per-monitor DPI v2 aware manifest.
- FR-WIN-8 (P1): Taskbar progress and thumbnail toolbar buttons (prev/play-pause/next) via `ITaskbarList3`.

### 5.4 Input (FR-INP)

- FR-INP-1 (P0): Keyboard bindings per section 7. Rebindable in Settings > Keys, stored in `input.conf` syntax (mpv-compatible).
- FR-INP-2 (P0): Mouse: single click = play/pause (setting), double-click = fullscreen, wheel = volume, right-click = context menu, middle-click = configurable, horizontal drag on video = seek (setting, off by default).
- FR-INP-3 (P1): Media keys and Windows System Media Transport Controls (play/pause/next/previous, title/artwork in the overlay).
- FR-INP-4 (P1): Touchpad: two-finger horizontal scroll = seek, pinch = zoom video (setting).

### 5.5 Playlist and queue (FR-LIST)

- FR-LIST-1 (P0): Playlist panel (side drawer): show titles, durations, current item, drag-reorder, remove, clear, shuffle, loop modes.
- FR-LIST-2 (P0): When one file is opened from a folder, optionally auto-add sibling files in natural sort order (setting: on by default).
- FR-LIST-3 (P1): Save/load `.m3u`/`.m3u8`. Drag files onto the panel to append, `Shift+drag` to insert next.
- FR-LIST-4 (P1): Chapters tab inside the panel with click-to-seek.

### 5.6 Subtitles (FR-SUB)

- FR-SUB-1 (P0): Select/disable embedded and external subtitle tracks (menu + `J` cycle). Auto-load external subs from the same folder with matching name (`.srt .ass .ssa .vtt .sub`).
- FR-SUB-2 (P0): Subtitle delay (`Z`/`X`: -/+ 0.1s), font family, size, color, border, position, scale (Settings > Subtitles; map to `sub-font`, `sub-font-size`, `sub-color`, `sub-border-size`, `sub-pos`). ASS/SSA rendered natively by libass through mpv.
- FR-SUB-3 (P1): Drag-and-drop a subtitle file onto the window to load it for the current video.
- FR-SUB-4 (P1): Online subtitle search (OpenSubtitles REST API v1) with the user's own API key and login in Settings. Download, save beside the video, and load. Handle errors gracefully; feature is hidden if no key is set.
- FR-SUB-5 (P1): Second subtitle track (`secondary-sid`) toggle.

### 5.7 Audio (FR-AUD)

- FR-AUD-1 (P0): Audio track selection, audio delay (`Ctrl+,` / `Ctrl+.`), volume, mute, audio device selection (list from `audio-device-list`), channel layout/downmix setting.
- FR-AUD-2 (P1): 10-band equalizer UI mapped to an `lavfi` `equalizer` chain on `af`. Presets: flat, bass boost, vocal, treble, custom.
- FR-AUD-3 (P1): Loudness normalization toggle (`loudnorm` or `dynaudnorm`), exclusive-mode WASAPI toggle (`audio-exclusive`).

### 5.8 Video adjustments (FR-VID)

- FR-VID-1 (P0): Aspect ratio override (Default, 4:3, 16:9, 16:10, 2.35:1, custom), rotation (0/90/180/270), flip, crop presets, zoom/pan reset.
- FR-VID-2 (P0): Color: brightness, contrast, saturation, gamma, hue sliders (`brightness`, `contrast`, `saturation`, `gamma`, `hue`) with reset.
- FR-VID-3 (P1): Deinterlace toggle, HDR tone-mapping selection (`tone-mapping`), `video-sync` choice, Anime4K-style shader loading from user `shaders\` folder (`glsl-shaders`).
- FR-VID-4 (P0): Screenshot (`S` = video only, `Shift+S` = with subtitles/OSD) saved to the configured folder with a toast and an "Open folder" action.

### 5.9 Thumbnails (FR-THUMB)

- FR-THUMB-1 (P1): Generate seek-bar preview thumbnails lazily on a worker thread by running a second headless mpv instance (`vo=null`, `--no-audio`, hr-seek off) that seeks and calls `screenshot-raw`. Cache in memory (LRU, max 200 frames, 160px wide). Disable for network streams and files > 4 hours or when the setting is off. Must never block playback or the UI thread.

### 5.10 Music mode (FR-MUSIC)

- FR-MUSIC-1 (P1): For audio-only files, show a compact window: cover art (embedded or `cover.jpg` in folder, fallback placeholder), title/artist/album, the same controller, and a playlist toggle. Switch automatically when audio-only media opens, with a manual toggle in the menu. Window size \~ 340x(approx 470) and not aspect-locked.

### 5.11 Settings (FR-SET)

Settings window (separate, tabbed, left sidebar). Tabs: **General** (after-playback, resume behavior, single-instance, file associations, language), **Interface** (OSC position/size, auto-hide time, theme tokens that are safe to change, title bar mode), **Playback** (hwdec, seek amounts, speed step, loop), **Video**, **Audio** (device, exclusive mode, normalization), **Subtitles** (appearance, auto-load rules, OpenSubtitles account), **Keys** (searchable table, rebinding with conflict detection, import/export), **Advanced** (raw mpv options editor, path to `mpv.conf`, log level, yt-dlp path and update button), **About**.

- FR-SET-1 (P0): Changes apply live where possible. Settings persisted to `%APPDATA%\Lumina\settings.json` (atomic write: temp file then rename).
- FR-SET-2 (P0): "Reset to defaults" per tab and global.
- FR-SET-3 (P1): Advanced tab raw option list: `name=value` per line, validated against `mpv_set_option_string`; show errors inline.

### 5.12 History and resume (FR-HIST)

- FR-HIST-1 (P0): SQLite DB `%APPDATA%\Lumina\history.db` with table `history(path TEXT PRIMARY KEY, title TEXT, duration REAL, position REAL, last_played INTEGER, audio_id INTEGER, sub_id INTEGER, volume INTEGER)`.
- FR-HIST-2 (P0): Write position on pause, on quit, on file change, and every 10 seconds (debounced).
- FR-HIST-3 (P1): History window (searchable list with open, reveal in Explorer, remove, clear all). Recent files submenu (10 items).
- FR-HIST-4 (P0): A "private mode" setting that disables all history writes.

### 5.13 System integration (FR-SYS)

- FR-SYS-1 (P0): Single-instance behavior: opening another file sends it to the running instance (named pipe / `QLocalServer`) and plays or appends (setting).
- FR-SYS-2 (P0): File associations and "Open with" registration for common video/audio extensions, user-initiated from Settings and installer opt-in. Use per-user registry keys (HKCU), plus a link to Windows Default Apps settings (Windows 10/11 requires the user to confirm defaults).
- FR-SYS-3 (P0): CLI: `lumina [options] <files|urls>`; options `--enqueue`, `--fullscreen`, `--pip`, `--start=<time>`, `--mpv-<option>=<value>` passthrough. Print usage with `--help`.
- FR-SYS-4 (P2): Browser integration ("Open in Lumina" via custom `lumina://` protocol handler).
- FR-SYS-5 (P0): Crash-safe logging to `%APPDATA%\Lumina\logs\lumina.log` (rotating, 5 x 1 MB), including mpv log messages at the configured level.

### 5.14 Inspector (FR-INS)

- FR-INS-1 (P1): Info panel (`I`): file path, container, duration, bitrate, video codec/resolution/fps/pixel format/HDR, audio codec/channels/sample rate, active hwdec, dropped frames, A/V sync, cache state. Read from `video-params`, `audio-params`, `hwdec-current`, `frame-drop-count`, `avsync`, `demuxer-cache-state`.

## 6. User flows (acceptance-level)

1. **Cold start with file:** `lumina.exe movie.mkv` opens, window sized to the video, first frame in under 1.5s on a mid-range laptop with a local SSD file, OSC hidden, title shows file name.
2. **Idle start:** Window shows a dark idle screen with the logo, "Drop a file to play" and a recent-files list.
3. **Seek via bar:** hover shows tooltip time within 16ms of cursor movement; click seeks and the knob jumps without flicker.
4. **Fullscreen + auto-hide:** after 2.5s of no mouse movement, OSC fades out and cursor hides; moving the mouse brings both back.
5. **Resume:** quit at 12:30, reopen the same file, playback resumes at 12:30 (setting Always).
6. **Audio file:** opening `song.flac` switches to Music Mode automatically, showing cover art.

## 7. Default key bindings

| Key | Action |
| --- | --- |
| Space | Play/pause |
| Left / Right | Seek -5s / +5s |
| Shift+Left / Shift+Right | Seek -1s / +1s (exact) |
| Ctrl+Left / Ctrl+Right | Seek -30s / +30s |
| Up / Down | Volume +5 / -5 |
| M | Mute |
| F, Alt+Enter, double-click | Fullscreen |
| Esc | Exit fullscreen / exit PiP |
| T | Always on top |
| P | Picture-in-Picture |
| \[ / \] / Backspace | Speed down / up / reset |
| , / . | Frame back / forward |
| PageUp / PageDown or < / > | Previous / next file |
| J / Shift+J | Next / previous subtitle track |
| Z / X | Subtitle delay -0.1 / +0.1s |
| Ctrl+, / Ctrl+. | Audio delay -0.1 / +0.1s |
| # | Cycle audio track |
| S / Shift+S | Screenshot (video / with subs) |
| L | A-B loop |
| I | Inspector |
| Ctrl+O / Ctrl+U | Open file / open URL |
| Ctrl+L | Playlist panel |
| Ctrl+, (no mod conflict: use Ctrl+P) | Settings |
| 1 / 2 / 3 / 4 | Window size 50% / 100% / 150% / 200% |
| Ctrl+Q | Quit |

*Agent note: resolve the Ctrl+comma conflict by using `Ctrl+P` for Settings and keeping `Ctrl+,` for audio delay.*

## 8. mpv integration reference

**Properties to observe** (format in parentheses): `pause` (flag), `time-pos` (double), `duration` (double), `percent-pos` (double), `volume` (double), `mute` (flag), `speed` (double), `core-idle` (flag), `paused-for-cache` (flag), `seeking` (flag), `eof-reached` (flag), `idle-active` (flag), `path` (string), `media-title` (string), `filename` (string), `playlist` (node), `playlist-pos` (int64), `track-list` (node), `chapter-list` (node), `chapter` (int64), `video-params` (node), `audio-params` (node), `hwdec-current` (string), `fullscreen` (flag), `sub-delay`, `audio-delay`, `demuxer-cache-time` (double), `demuxer-cache-state` (node), `metadata` (node), `loop-file`, `loop-playlist`, `ab-loop-a`, `ab-loop-b`.

**Commands used:** `loadfile`, `loadlist`, `playlist-next`, `playlist-prev`, `playlist-move`, `playlist-remove`, `playlist-shuffle`, `seek`, `frame-step`, `frame-back-step`, `cycle`, `set`, `add`, `multiply`, `screenshot`, `sub-add`, `audio-add`, `show-text`, `stop`, `quit`, `script-message`.

**Rules:**

- Always observe, never poll. Throttle `time-pos` UI updates to the display frame rate.
- Use `mpv_command_node_async` or `mpv_command_async` for user actions. Log errors from `MPV_EVENT_COMMAND_REPLY`.
- Handle `MPV_EVENT_END_FILE` with reasons (`eof`, `stop`, `error`, `redirect`) and show a friendly error dialog on `error` with the mpv message.
- Handle `MPV_EVENT_SHUTDOWN` and clean shutdown order: stop playback, free render context, then `mpv_terminate_destroy`.

## 9. Non-functional requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | 4K60 HEVC with hardware decoding plays with no dropped frames on a modern iGPU; UI stays at 60 fps while OSC is visible |
| NFR-2 | OSC blur must not cost more than 2 ms GPU per frame. If it does, downsample the source texture to 1/4 resolution and reduce blur passes; add a "Reduce effects" setting that replaces blur with a flat translucent panel |
| NFR-3 | Startup to first frame under 1.5s (warm), under 3s (cold) for a local file |
| NFR-4 | Idle memory under 150 MB; playback overhead of the UI process under 250 MB excluding mpv cache |
| NFR-5 | No crash on corrupted files, missing files, unplugging an audio device, or switching monitors |
| NFR-6 | Accessibility: all controls have accessible names, full keyboard operation, minimum 4.5:1 contrast for text |
| NFR-7 | Localization-ready: all strings via `qsTr()` and `.ts` files. Ship English and Indonesian first |
| NFR-8 | Supports Windows 10 22H2 and Windows 11, x64 (ARM64 as P2) |
| NFR-9 | Static analysis clean (clang-tidy baseline) and no warnings at `/W4` for first-party code |

## 10. Data and files

- `%APPDATA%\Lumina\settings.json`, `mpv.conf`, `input.conf`, `history.db`, `logs\`, `scripts\`, `shaders\`, `cache\` (thumbnails if persisted, P2).
- Settings schema is versioned (`"schemaVersion": 1`) with migration functions. Unknown keys are preserved.
- Portable mode: if `portable.txt` exists beside the exe, store everything in `.\data\`.

## 11. Testing and quality

- **Unit tests (Qt Test):** time formatting, settings load/save/migration, keybinding parser (`input.conf`), playlist natural sort, history DB, command-line parser.
- **Integration smoke test:** headless run with `--mpv-vo=null` that opens a bundled 5-second test clip, seeks, changes tracks, and exits with code 0. Run in CI.
- **Manual QA checklist** (stored in `docs/QA.md`): one line per FR ID with pass/fail columns, run on Windows 10 and 11, Intel/AMD/NVIDIA.
- **Test media:** include a tiny generated set (H.264 MP4, HEVC MKV with two audio and two subtitle tracks, FLAC with cover art, a VTT subtitle). Do not commit copyrighted media.
- **Visual regression:** a script that renders the OSC at fixed sizes (800x450, 1280x720, 1920x1080, HiDPI 200%) and saves PNGs for side-by-side review with the reference.

## 12. Milestones and agent task breakdown

**M0 - Spikes (verify before building).** (a) Qt Quick app rendering mpv via render API into a `QQuickFramebufferObject`, playing a file. (b) QML rectangle overlay with `MultiEffect` blur above the video. (c) Wakeup/event loop to Qt. *Done when:* video plays with a translucent blurred QML panel above it at a steady 60 fps, and the spike findings are written to `docs/spikes.md`.

**M1 - Skeleton and core playback (P0).** CMake project, `MpvController`, `PlayerState`, open file (dialog, drag-drop, CLI), play/pause, seek, volume, mute, window sizing/aspect, fullscreen, basic title. *Done when:* FR-PLAY-1/2/3/9, FR-WIN-1/4/7 pass.

**M2 - Floating OSC (P0).** Implement section 4 exactly: `Theme.qml`, `IconButton`, `SeekBar`, `VolumeSlider`, `FloatingOSC` with fade/auto-hide, OSD toasts, hover tooltip. *Done when:* the OSC matches the reference screenshot within a few pixels at 1280x720 (provide side-by-side image) and FR-OSC-1/2/3/5 pass.

**M3 - Input, playlist, tracks (P0).** Keybindings and mouse behavior, context menu, playlist panel, audio/subtitle track menus, chapters, A-B loop, speed, frame step, screenshots. *Done when:* FR-INP-1/2, FR-LIST-1/2, FR-SUB-1/2, FR-AUD-1, FR-VID-4 pass.

**M4 - Persistence and settings (P0).** Settings window, `settings.json`, `mpv.conf`/`input.conf` loading, history DB, resume, single instance, file associations, CLI. *Done when:* FR-SET-1/2, FR-HIST-1/2/4, FR-SYS-1/2/3/5, FR-PLAY-4/5 pass.

**M5 - Windows polish (P0/P1).** PiP window, always-on-top, taskbar progress and buttons, SMTC/media keys, multi-monitor/DPI hardening, error dialogs, Inspector. *Done when:* FR-WIN-2/3/5/8, FR-INP-3, FR-INS-1 pass.

**M6 - Advanced features (P1).** Thumbnails, music mode, equalizer, color/aspect/crop panels, URL/yt-dlp support, online subtitles, history window, Advanced settings tab. *Done when:* the P1 items in 5.5-5.12 pass.

**M7 - Packaging and release.** Inno Setup installer, portable zip, bundled third-party licenses, version resource and icon, README with build instructions, GitHub Actions workflow that builds and runs unit and smoke tests. *Done when:* a clean Windows VM can install, play a file, uninstall cleanly, and the portable build runs without admin rights.

Each milestone ends with: all acceptance items green, a tagged commit (`m1`, `m2`, ...), and an updated `docs/STATUS.md`.

## 13. Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| libmpv render API threading bugs (GL context sharing) | Spike in M0. Follow mpv's `libmpv_qt` example pattern: create the render context on the render thread and only touch it there |
| Blur over live video is too slow on weak GPUs | Downsample, cache, or fall back via "Reduce effects" (NFR-2) |
| Frameless window edge cases on Windows | Default to native title bar. Treat custom chrome as P2 |
| Hardware decoding differences across vendors | `hwdec=auto-safe` default, easy toggle, log the active decoder |
| yt-dlp breaks as sites change | Make the executable path configurable with an "Update" button, never bundle stale assumptions |
| GPL obligations | Ship as GPL-3, include source link and notices in About |
| Scope creep | Anything not in sections 5-7 is out of scope without approval |

## 14. Legal and branding

- Do not use the IINA name, logo, icons or source code. Create original icons (SVG, Lucide or Segoe Fluent-style) and an original app logo.
- Include notices for mpv/libmpv (GPLv2+), FFmpeg (LGPL/GPL per build), Qt (LGPLv3), yt-dlp (Unlicense), libass, and any icon set used.
- The OpenSubtitles API requires the user's own API key and acceptance of its terms; do not embed a shared key.

## 15. Kickoff prompt for the agent

> You are building **Lumina**, a Windows media player, following the attached PRD exactly. Start with Milestone M0 (spikes). Use C++20, Qt 6.7 Quick/QML, CMake and libmpv's OpenGL render API. Work milestone by milestone. Before coding each milestone, restate its acceptance criteria and list the files you will create. After coding, build, run the tests, and report results against each FR ID. Do not add features outside the PRD. If a requirement is impossible or ambiguous, stop and ask with a concrete proposal. Keep commits small and reference FR IDs.

## 16. Open questions for the product owner

1. Final product name and logo?
2. Should the default window use the native title bar or the full-window transparent title bar from the reference?
3. Is a Microsoft Store (MSIX) release planned? (affects file association and updater approach)
4. Which languages after English and Indonesian?
