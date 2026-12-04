# PRD: Lumina UI/UX Clone Specification (full IINA-style experience on Windows)

*Companion to the "Lumina Player" engine PRD. This document specifies every visible surface, interaction, state and animation. Written as an execution brief for a coding agent. Version 1.0.*

## 0. Scope, sources and how the agent must work

**Goal:** reproduce IINA's whole UI/UX (layout, hierarchy, behavior, motion, density, feel) on Windows 10/11, using the Lumina stack (C++20, Qt 6.7 Quick/QML, libmpv OpenGL render API). The engine, mpv integration, persistence, and packaging are defined in the engine PRD and are not repeated here, except where UI depends on them.

**Honest source note:** the only direct visual reference available when this PRD was written is one screenshot of the main window with the floating controller. All other surfaces are specified from IINA's publicly documented behavior (IINA 1.4/1.5 release notes and feature pages: Quick Settings sidebar, Layout pane, docked sidebars/OSC/title bar, resizable sidebars, Music Mode, mini player, Welcome window, History window, Inspector, Log viewer, interactive crop, video filter presets, plugin pane). Pixel values are therefore **targets, not measurements**.

**Agent rules**

1. Before building any surface, check `reference/` for screenshots. Filenames follow `reference/<surface>-<state>.png` (e.g. `welcome-default.png`, `quick-settings-video.png`). If a surface has no screenshot, build from this spec, mark it `UNVERIFIED` in `docs/ui-status.md`, and ask the product owner for a capture.
2. All visual values live in `Theme.qml` / `Metrics.qml`. No magic numbers in components.
3. Every surface gets a QML preview harness (`tools/preview/<Surface>.qml`) that renders it with fake data, so it can be screenshotted without playing media.
4. Build a pixel-diff script (`tools/diff.py`): overlay your render on the reference at the same size, output a heatmap and a percentage of differing pixels. Target: under 3% differing pixels after normalizing for OS font rendering.
5. Do not copy IINA source, icons, artwork, app name, or translated strings. Layout, structure and behavior are reproduced; assets and text are original.
6. Where macOS concepts have no Windows equivalent, use the mapping table in section 1.3 and do not invent alternatives.

## 1. UX principles and platform mapping

### 1.1 Principles (apply to every decision)

- **Content first:** video fills the window edge to edge. Chrome appears only on demand and disappears on its own.
- **Quiet by default:** no persistent UI during playback, no badges, no nag dialogs.
- **Progressive disclosure:** simple controls on the floating controller, rich controls in the sidebar, expert controls in Settings and mpv config.
- **Direct manipulation:** drag, scroll and click on the video itself do useful things.
- **Consistency:** the same control looks and behaves the same in every surface.
- **Responsiveness:** any control reacts within 100 ms; animations never block input.

### 1.2 Visual character

Dark, translucent, rounded, low-contrast chrome with white glyphs. Large corner radii, hairline borders, soft shadows, system-style typography, generous padding. No gradients on controls, no skeuomorphism, no colored backgrounds except the accent for selection and progress highlights.

### 1.3 macOS to Windows mapping

| IINA / macOS concept | Lumina / Windows equivalent |
| --- | --- |
| Traffic-light window buttons | Native Windows caption buttons (minimize, maximize, close), dark styled, right side |
| Global menu bar | Menu bar inside the title bar area (hidden behind a hamburger when narrow) plus right-click context menu |
| Cmd shortcuts | Ctrl shortcuts (Cmd+, becomes Ctrl+P for Settings) |
| Vibrancy / blur-behind | Acrylic-style blur: `MultiEffect` blur on the video snapshot for in-window panels; Mica/Acrylic via DWM for the title bar and non-video windows |
| SF Symbols | Original SVG icon set drawn to match weight and metaphor (rounded caps, 1.5 px stroke at 16 px) |
| SF Pro | Segoe UI Variable (fallback Segoe UI) |
| Force Touch | Not supported (omit) |
| Touch Bar | Taskbar thumbnail toolbar (prev / play-pause / next) |
| Dock / Now Playing | Windows System Media Transport Controls and taskbar progress |
| Reveal in Finder | Show in File Explorer |
| Native picture-in-picture | Custom always-on-top mini video window |
| Reduce motion accessibility | Honor Windows "Animation effects" off setting |

## 2. Design system

### 2.1 Color tokens

| Token | Value |
| --- | --- |
| `bgWindow` | `#000000` (video), `#1E1E1E` (non-video windows) |
| `bgPanel` | `rgba(30,30,32,0.72)` over blur (sidebars) |
| `bgOSC` | `rgba(28,28,30,0.55)` over blur |
| `bgTitleBar` | `rgba(40,40,42,0.80)` over blur |
| `bgControl` | `rgba(255,255,255,0.08)`; hover `0.14`; pressed `0.20` |
| `stroke` | `rgba(255,255,255,0.08)` hairline, 1 px |
| `textPrimary` | `#F2F2F2` |
| `textSecondary` | `#B8B8BC` |
| `textTertiary` | `#8A8A90` |
| `accent` | `#0A84FF` (selection, active toggles, focus ring). User-selectable accent in Settings, default follows Windows accent |
| `danger` | `#FF453A` |
| `shadowWindow` | `0 12 40 rgba(0,0,0,0.5)` (floating windows only) |

A light appearance is a v2 item; build tokens so a second set can be swapped in (`Theme.dark`, `Theme.light`). The Interface setting offers Dark (default) and Follow system (maps to dark until light is implemented).

### 2.2 Typography

Font: Segoe UI Variable Text. Sizes: title 13 semibold, section header 11 semibold uppercase with 0.5 letter spacing in `textTertiary`, body 12, small 11, caption 10, OSD 24 semibold, time labels 11 with tabular numerals (`font.features: tnum`). Line height 1.3. No custom fonts bundled except an optional monospace (Cascadia Mono) for Inspector/log.

### 2.3 Spacing, radius, elevation

Base unit 4 px. Spacing scale: 4, 8, 12, 16, 24, 32. Radii: control 6, panel 12, window content 8, OSC 12, tooltip 6, chip 999. Hairline borders on all floating surfaces. Shadows only on detached windows and menus.

### 2.4 Iconography

Original SVG set, 16 px grid, 1.5 px stroke, rounded caps and joins, filled variants for play/pause/skip. Required glyphs: play, pause, rewind, forward, previous, next, volume (0, 1, 2, 3 levels), mute, fullscreen, exit-fullscreen, pip, audio-tracks, playlist, subtitles, settings (gear), sidebar-left, sidebar-right, layout, video, audio, subtitle, chapter, shuffle, loop-file, loop-playlist, ab-loop, screenshot, folder, link, search, close, add, remove, reorder-handle, check, chevron-down/right, info, history, plugin, music-note, album-placeholder, lock, unlock, pin, crop, rotate, flip, mirror. Provide each at 16, 20, 24 px export sizes and keep the source SVGs in `resources/icons/`.

### 2.5 Components library (QML)

Build once, reuse everywhere: `IconButton` (28/32/44 px hit targets, states: normal, hover, pressed, disabled, active/toggled), `ToggleButton`, `Slider` (track 3 px, round knob 12 px, optional tick marks, double-click resets to default), `SeekSlider` (tick knob), `Switch` (macOS-like pill, 36x20), `SegmentedControl`, `PopUpButton` (dropdown), `Stepper`, `TabBar` (icon-top tabs for sidebars), `SidebarList` (rows 28 px, selection highlight, drag reorder), `SectionHeader`, `FormRow` (label left, control right), `Tooltip` (500 ms delay), `Menu` (rounded, blurred), `Toast`, `Dialog` (sheet-like, modal to its window), `ColorWell`, `FontPicker`, `KeyRecorder`, `SearchField`, `EmptyState`.

All components expose `enabled`, accessible name, keyboard focus ring (2 px accent, offset 2).

### 2.6 Motion

| Motion | Duration / curve |
| --- | --- |
| OSC / title bar fade in | 150 ms ease-out |
| OSC / title bar fade out | 300 ms ease-in |
| Sidebar slide in/out | 220 ms cubic-bezier(0.2, 0.8, 0.2, 1) |
| Panel content cross-fade | 120 ms |
| Hover highlight | 80 ms |
| Button press scale | 0.94 for 80 ms |
| OSD toast in/out | 100 ms in, hold 1200 ms, 250 ms out |
| Window resize on open | animated 180 ms unless "Animate window resize" is off (default on; always off when Windows animations are off) |

No animation may block input or drop video frames. When "Reduce effects" is on, replace blur with flat translucent fills and set durations to 0.

## 3. Surface inventory

| # | Surface | Priority |
| --- | --- | --- |
| S1 | Main player window (video, title bar, floating OSC) | P0 |
| S2 | OSC variants: floating bottom, floating top, docked bar | P0 / P1 |
| S3 | Welcome window (idle state) | P0 |
| S4 | Sidebars: Playlist + Chapters, Quick Settings (Video / Audio / Subtitles), Layout, Plugins (stub) | P0 / P1 |
| S5 | Music Mode and mini player | P1 |
| S6 | Picture-in-Picture window | P0 |
| S7 | Settings window | P0 |
| S8 | Playback History window | P1 |
| S9 | Inspector window | P1 |
| S10 | Log viewer | P2 |
| S11 | Open URL dialog, Jump-to dialog | P0 / P1 |
| S12 | Online subtitle chooser | P1 |
| S13 | Video filter presets, Interactive crop, delogo | P1 / P2 |
| S14 | Menus (app menu, context menu) | P0 |
| S15 | OSD, toasts, error dialogs | P0 |

## 4. Surface specifications

### S1 Main player window

**Structure (z-order, bottom to top):** video surface (black, fills window), edge-to-edge under sidebars by default, subtitles and OSD layer, floating OSC, title bar, sidebars, modal dialogs.

**Title bar:** height 32 px at 100% scale. Translucent dark (`bgTitleBar`). Contents left to right: app/file icon (16 px), file name (13 semibold, centered or left per Windows convention, truncated in the middle), right-aligned native caption buttons. Behavior: visible while the pointer is within the window and for 2.5 s afterwards; hidden during fullscreen except when the pointer touches the top edge; when "Dock title bar" is on it stays visible and the video sits below it.

**Window sizing:** opens at the video's native size scaled to fit 80% of the screen work area, centered (or at the last position if "Remember position" is on). Aspect ratio follows the video while resizing, with a Lock/Unlock toggle (menu and Layout pane). Minimum size 320 x 180. Size presets 50/100/150/200/Fit screen. Resizing must not wobble or flicker the video.

**Edge-to-edge:** setting on by default. Off = video stays inside its own area and does not extend under sidebars.

**Click behavior on video:** single click toggles pause after a 200 ms double-click window (cancelled if a double-click occurs), double-click toggles fullscreen, right-click opens the context menu, click-drag with the left button moves the window (when not in fullscreen and not on a control), mouse wheel changes volume, horizontal wheel/touchpad scroll seeks.

**Cursor:** hides after the same idle time as the OSC (when OSC is auto-hiding and playback is not paused). Never hides while over a control.

**Acceptance:** AC-S1-1 window opens, sizes and centers as above; AC-S1-2 title bar and OSC fade per motion table; AC-S1-3 aspect lock holds at 10 random resize drags without drift; AC-S1-4 single/double-click do not both fire.

### S2 On-screen controller (OSC)

**Floating bottom (default).** Matches the reference screenshot: translucent, blurred rounded panel, two rows.

- Size: width `clamp(380, 76% of window width, 560)` px; height 76 px; bottom margin 24 px (min 12 px); horizontally centered; radius 12; hairline border; no shadow on video.
- **Row 1 (controls, height 32):** left group: volume icon (click = mute; icon changes per level) and a 64 px volume slider with a 12 px round knob. Center group (true center of the panel): rewind (28 px glyph in 44 px target), play/pause (largest, 28 px glyph), forward. Right group (gap 12): fullscreen, picture-in-picture, audio tracks, playlist/subtitle sidebar toggle, settings (gear that opens the Quick Settings sidebar). The right group is the **customizable toolbar**: Settings > Interface > OSC lets the user add, remove and reorder buttons from the available set (see `OSCButton` list in section 7.1). Toggle buttons show active state with an `accent` glyph.
- **Row 2 (seek, height 20):** elapsed time (left, 11 px tabular, min width 44), seek slider (flex), remaining or total time (right; click toggles remaining/total, remembered). Track 3 px, played portion white, cache portion `rgba(255,255,255,0.45)`, knob is a 2 x 12 px white tick that grows to 3 x 16 on hover/drag. Chapter boundaries render as 2 px gaps. Hover shows a vertical guide, time tooltip, and (if enabled) a thumbnail preview 160 px wide above the bar with the time and chapter title under it; the preview clamps within the window.
- Seek drag uses fast keyframe seeking while moving and an exact seek on release (setting).
- Rewind/forward: click = relative seek (default 10 s), right-click or long-press (500 ms) = previous/next file. Hold-to-scrub is a P2.

**Floating top:** identical panel anchored 24 px from the top below the title bar.

**Docked bar (P1):** full-width bar (height 56 px) attached to the bottom, single row: controls on the left and center, seek slider spanning the rest, time labels at the ends, toolbar on the right. Always visible; the video area shrinks above it (edge-to-edge off for the bottom region).

**Visibility rules:** shown on pointer move over the window; hidden 2.5 s after the last move (configurable 1 to 10 s, or Never) while playing; stays visible when paused, when the pointer is over it, when a popup/menu from it is open, when keyboard focus is on a control, or when docked. Pressing a media key or Space shows a brief OSD, not the OSC.

**Acceptance:** AC-S2-1 render at 1280x720 matches the reference within the diff budget; AC-S2-2 every control reachable and operable by keyboard (Tab order: volume, rewind, play, forward, toolbar left to right, seek); AC-S2-3 OSC never overlaps subtitles (subtitle position lifts by the OSC height while the OSC is visible, with a 150 ms ease); AC-S2-4 toolbar customization persists.

### S3 Welcome window

Shown when launching with no media or when the last window closes (setting: show welcome / quit when last window closes).

- Size 640 x 400 (not resizable), centered, dark with Mica, close button only (plus minimize).
- Layout: left column (width 280): app logo (original, 96 px), app name, version, and below it three action rows (icon + label): Open File, Open URL, Open Recent Folder. Right column: **Recent files list**: rows 44 px with thumbnail placeholder or last-frame thumbnail (if cached), title, parent folder (secondary), resume position as a thin progress line under the title. Empty state: "No recent files" with drag-drop hint.
- Interactions: click row = play; Up/Down/Enter navigates (focus ring); right-click row = Show in Explorer, Remove from list; drag a file or m3u onto the window to play; dropping several files opens one window with a playlist; clear history button at the bottom of the list.
- Entering/exiting transitions with the main window: cross-fade 150 ms.

**Acceptance:** AC-S3-1 keyboard-only operation; AC-S3-2 dropping an m3u loads it as a playlist; AC-S3-3 history disabled shows an informative empty state.

### S4 Sidebars

Behavior shared by all sidebars:

- Two sidebar slots (left, right), either of which can host any panel; both may be open at once. Panels: Playlist/Chapters, Quick Settings, Layout, Plugins.
- Width default 320, min 240, max 50% of window, **resizable by dragging the inner edge** (resize cursor, 6 px hit area). Width remembered per panel.
- Material: blurred translucent (`bgPanel`) with hairline inner border. They overlay the video (edge-to-edge) unless "Dock sidebars" is on, in which case the video area shrinks. Sidebars never block the top or bottom OSC.
- Header: segmented icon tab bar (36 px high). Standard window caption buttons remain visible when the left sidebar is open.
- Open/close: toolbar buttons, menu, shortcuts (`Ctrl+L` playlist, `Ctrl+;` quick settings), Esc closes the focused sidebar. Slide animation per motion table.

**S4a Playlist / Chapters panel.** Two tabs: Playlist, Chapters.

- Playlist rows (36 px): current-item indicator (accent speaker glyph), title (primary), subtitle line with duration or artist/album for audio (secondary), hover shows remove (x) and reveal buttons, tooltip with full path. Selection supports multi-select (Ctrl/Shift), drag reorder with an insertion line, drag files in from Explorer (append; Shift = insert after current), Delete removes, Enter plays, double-click plays. Footer bar (40 px): add file, loop mode cycle (off / file / playlist), shuffle toggle, total duration, and a "more" menu (save playlist, clear). Context menu: Play next, Remove, Show in Explorer, Copy path, Delete from disk (confirm dialog), Properties.
- Chapters rows: index, title, start time; the current chapter is highlighted and auto-scrolled into view; click seeks.
- Empty states for both tabs.

**S4b Quick Settings panel.** Three tabs: **Video**, **Audio**, **Subtitles**, each a vertical scroll of sections with `SectionHeader` and `FormRow`s. Controls apply live and persist for the session.

- *Video:* Speed (slider 0.25x to 4x with detents and a reset on double-click), Aspect ratio (segmented list: Default, 4:3, 16:9, 16:10, 21:9, custom entry), Crop (presets, custom, "Interactive crop"), Rotate (0 / 90 / 180 / 270 segmented), Flip and Mirror toggles, Deinterlace toggle, Video filters (button opening presets, S13), Color sliders: Brightness, Contrast, Saturation, Gamma, Hue (each with numeric field and reset), Tone mapping (if HDR), Hardware decoding indicator. A "Reset all" link at the section bottom.
- *Audio:* Audio track list (radio rows with language/codec/channels), Volume slider with a boost region marked beyond 100, Audio delay stepper (ms) with reset, Equalizer (10 vertical sliders + preset pop-up + save preset), Audio filters list (add/remove), Output device pop-up.
- *Subtitles:* Primary and Secondary subtitle lists (radio rows, "None" first), buttons: Load external, Find online (opens S12), Subtitle delay stepper, Position slider, Text size slider (and image-subtitle scale), Text color / border color / background (ColorWells), Font picker, Bold toggle, Reset.

**S4c Layout pane (P1).** Toggles and controls: Lock window aspect ratio, Edge-to-edge video, Dock title bar, Dock sidebars, Dock OSC, OSC position (top / bottom / floating), Left sidebar content, Right sidebar content, Always on top. Each toggle applies immediately with a short explanatory caption.

**S4d Plugins pane (stub, P2):** empty state "Plugins are coming in a future version".

**Acceptance:** AC-S4-1 both sidebars open simultaneously and resize independently; AC-S4-2 Quick Settings changes are visible on the video immediately; AC-S4-3 sidebar open/close never drops frames; AC-S4-4 all lists are keyboard navigable and screen-reader labeled.

### S5 Music Mode and mini player

- Triggered automatically for audio-only media (setting) or manually via menu (menu text toggles between Enter / Exit Music Mode).
- Window default 340 x 480, resizable, minimizable, not aspect-locked, always on top optional.
- Layout top to bottom: **album artwork** (square, 1:1, radius 8, with a placeholder when absent; collapsible via a toggle), title and artist/album text (centered, marquee scroll if truncated), **compact controller** (same OSC components in a single full-width panel: seek row then controls row with previous, play/pause, next, volume, playlist toggle), and an expandable **playlist drawer** below.
- Playlist rows show music metadata (track number, title, artist, duration). The playlist and chapter shortcuts work here too.
- Buttons reflect state (loop, shuffle, play).
- Switching between video and music mode is instant: no resize animation and no black flash.
- A mini player variant (artwork hidden, controls and title only, height about 120 px) is reached by collapsing artwork and playlist.

**Acceptance:** AC-S5-1 opening a FLAC with cover art enters music mode with artwork shown; AC-S5-2 collapsing artwork and playlist yields the minimal UI; AC-S5-3 toggling modes causes no visible flicker.

### S6 Picture-in-Picture

Borderless, always-on-top window, default 320 x 180 (aspect follows the video), rounded 8 px corners, shadow. Draggable anywhere; resizable from corners with aspect lock; remembers position and size. On hover (fade 120 ms) shows a dark gradient bar with: close (x, top-left), return to main window (top-right), and bottom center play/pause plus a thin seek line. Esc or the return button restores the main window. The main window is hidden while PiP is active (setting: leave a minimized taskbar entry).

### S7 Settings window

Non-resizable-width window (840 px wide, height adapts, scrolls). **Left sidebar** (200 px) with icon + label rows, search field at the top that filters across all tabs. Right content area built from grouped `FormRow` sections with section headers. Changes apply immediately (no OK/Apply). Footer "Reset this tab".

Tabs and contents:

1. **General:** behaviour on launch (Welcome / Quit when last window closes), after playback (continue / stop / loop / quit), resume behavior (Always / Ask / Never), keep window after playback ends, single-instance mode (open in the running window / new window), screenshot folder and format (PNG, JPG, WebP, JXL if available), pause when minimized, prevent display sleep, Windows file associations button, language picker.
2. **Interface:** appearance (Dark / Follow system), accent color, OSC (position, auto-hide time, toolbar customization editor with drag-to-reorder, "Show remaining time"), title bar (native / dock / hide), Animate window resize, Reduce effects, window resize behavior (on open: fit video / keep size / fit screen), always-on-top options, Music Mode auto-switch, Welcome window options, thumbnails (enable, size, cache), OSD options (show OSD, duration, which messages), subtitle lift when OSC visible.
3. **Playback:** hardware decoding mode, seek amounts (arrow, shift+arrow, rewind/forward button), speed step, seek mode (exact / fast), pause on open, play next automatically, resume window position, audio language and subtitle language preferences (priority lists), auto-load sibling files into playlist.
4. **Subtitles:** auto-load rules (match mode, folder search paths), default font, size, colors, border, shadow, position, ASS override mode, online subtitle provider and account (OpenSubtitles), download folder.
5. **Controls:** mouse and touchpad mappings (single click, double click, right click, middle click, wheel vertical, wheel horizontal, drag, pinch, rotate), scroll sensitivity, relative seek amounts, "Use exact seek for dragging".
6. **Key Bindings:** profile pop-up (Lumina default / mpv default / custom files), searchable table (Key, Action, Comment), add/edit/duplicate/delete rows, `KeyRecorder` capture with conflict warning, import and export `input.conf`, open config folder.
7. **Network:** cache size and seconds, user agent, proxy, yt-dlp path with Check/Update, preferred max resolution, cookies from browser (optional).
8. **Advanced:** enable advanced settings toggle, raw mpv options table (name/value, add/remove, validation), mpv config directory and conf editing buttons, logging (enable, level, open log viewer), watch-later/history storage controls.
9. **Plugins (stub):** P2 empty state.
10. **Utilities:** default-app registration, clear playback history, clear thumbnail cache, clear recent files, open data folder, export/import settings, reset everything (confirm dialog).

**Acceptance:** AC-S7-1 search finds a setting by label and jumps to it with highlight; AC-S7-2 each setting applies live; AC-S7-3 every setting has a tooltip or caption where its effect is non-obvious.

### S8 Playback History window

Resizable window (default 720 x 500). Toolbar: search field, grouping segmented control (Last played: Today / Yesterday / This week / Earlier; or by folder). Table columns: thumbnail (optional), media title (falls back to file name), progress bar with remaining time, last played (relative), path (secondary). Row actions: double-click plays and resumes, context menu (Play, Play in new window, Show in Explorer, Copy path, Remove). Bottom bar: item count, Clear all (confirm). Empty state and a "history disabled" state.

### S9 Inspector window

Monospace-numeric information window with tabs: **General** (path, title, size, duration, format), **Tracks** (video/audio/subtitle details), **Properties** (a live, searchable table of mpv properties with name/value, pause-on-edit), **Stats** (decoder, fps, dropped frames, A/V sync, bitrate, cache). Updates at 1 Hz while visible. Copy button per row.

### S10 Log viewer (P2)

Simple window: toolbar (level filter, search, pause, clear, copy, open log folder) over a monochrome scrolling list colored by level.

### S11 Open URL and Jump-to dialogs

- **Open URL:** modal sheet, 480 px wide: URL field with paste-detect (auto-fill if the clipboard holds a URL), optional username/password disclosure group, Cancel / Open (primary). Validation inline.
- **Jump to:** compact dialog: time field accepting `h:mm:ss`, `mm:ss`, seconds, or percent (`50%`), with live parse preview and a chapter pop-up. Enter jumps, Esc cancels. Improved forgiving parsing is required.

### S12 Online subtitle chooser (P1)

Sheet-style window: header with the media title and language filter; results table (language flag/code, release name, downloads, rating, hearing-impaired badge) with a Download button and progress per row; footer with account status and a Settings link. States: no account (inline prompt), searching (skeleton rows), no results, network error (retry). Selecting a result downloads, saves next to the media (setting), loads it, and shows a toast.

### S13 Video filters and interactive crop (P1 / P2)

- **Filter presets window:** two-list layout (Applied filters / Saved presets). Add dialog with filter type pop-up (crop, flip, mirror, delogo, custom `lavfi`), parameters form, name; apply and remove; save as preset.
- **Interactive mode (P2):** toggled from Crop. A resizable selection rectangle with 8 handles and dimension readout is drawn over the video, with Apply Crop / Cancel / Delogo buttons docked at the bottom center. The video pauses during selection and resumes after.

### S14 Menus

**Menu bar (in title bar region; collapses into a hamburger below 720 px width):**

- **File:** Open, Open Folder, Open URL, Open Recent >, Reveal in Explorer, Delete current file, Save/Load playlist, Close window.
- **Playback:** Play/Pause, Stop, Step forward/back (5 s), Jump to, Speed up/down/reset, Frame step forward/back, A-B loop, File loop, Playlist loop, Shuffle, Previous/Next item, Previous/Next chapter, Screenshot (with/without subs), Show OSC.
- **Video:** Aspect >, Crop >, Rotate >, Flip/Mirror, Deinterlace, Filters, Fullscreen, Always on top, Picture-in-Picture, Music Mode toggle, Window Size >, Lock aspect ratio, Quick Settings panel toggle.
- **Audio:** Track >, Volume up/down, Mute, Audio delay +/- , Equalizer, Filters.
- **Subtitles:** Track >, Secondary track >, Load external, Find online, Delay +/-, Size +/-, Position.
- **Window:** Minimize, Playlist/Chapters sidebar, Quick Settings sidebar, Layout, Inspector, History, Log viewer.
- **Help:** Documentation, Report issue, Check for updates (if enabled), About.

All items display their shortcut right-aligned and are enabled/disabled by state. Menu items for toggles show a check. **Context menu (right-click on video):** the most common subset (Play/Pause, Fullscreen, Picture-in-Picture, Audio >, Subtitles >, Aspect >, Speed >, Screenshot, Playlist, Quick Settings, Always on top, Open file...).

### S15 OSD, toasts and errors

- **OSD (top-left of the video):** text pill with icon + value for: volume, mute, seek position, speed, subtitle delay/size, audio delay, track change, loop mode, aspect change, screenshot saved, A-B loop. 24 px semibold with soft shadow and no panel; seek OSD includes a thin progress bar. Updating the same OSD resets its timer (no stacking). Each class of message can be disabled in Interface settings.
- **Toasts (bottom center above the OSC):** pill with message and optional action ("Show in folder"). One at a time with a short queue.
- **Error dialog:** native-style modal over the window: title, plain-language message, "Details" disclosure with the mpv error text, buttons Close and (when applicable) Retry / Open Log.
- **Buffering indicator:** centered spinner (24 px, 1.5 px stroke, white) appearing after 400 ms of stalled playback, with optional "Buffering 42%" label for network streams.

## 5. Interaction model

### 5.1 Pointer and touchpad

| Gesture | Default action | Configurable |
| --- | --- | --- |
| Left click | Toggle pause | Yes |
| Double click | Toggle fullscreen | Yes |
| Right click | Context menu | Yes |
| Middle click | None | Yes |
| Wheel up/down | Volume +/- 5 | Yes (volume / seek / none) |
| Horizontal scroll | Seek +/- 5 s | Yes |
| Two-finger pinch | Zoom window or video (off by default) | Yes |
| Drag on video | Move window | Yes (seek) |
| Drag file onto window | Play (Shift = append, Ctrl = enqueue next) | No |
| Drag subtitle file | Load subtitle | No |

### 5.2 Keyboard

The default key map is in the engine PRD (section 7). UI additions: `Ctrl+L` toggles the playlist sidebar, `Ctrl+;` toggles Quick Settings, `Ctrl+Shift+L` toggles Layout, `Esc` closes the focused sidebar, then exits fullscreen or PiP, `Tab` moves focus through visible controls, `F1` opens help, `Ctrl+P` opens Settings, `Ctrl+I` opens Inspector, `Ctrl+Y` opens History. Arrow keys inside text fields or lists do **not** trigger player actions.

### 5.3 Focus and mode rules

When a sidebar list or text field has focus, global player shortcuts that conflict (arrows, Space) are suppressed; Esc returns focus to the video. Opening any modal pauses nothing by itself except Jump-to and interactive crop (which pause if the setting "Pause while dialogs are open" is on).

## 6. State matrix

| State | Video area | Title bar | OSC | Notes |
| --- | --- | --- | --- | --- |
| Idle (no media) | Welcome window instead of player | n/a | n/a | S3 |
| Loading | Black, spinner after 400 ms | Visible | Hidden | Title shows file name |
| Playing | Video | Auto-hide | Auto-hide | Cursor auto-hides |
| Paused | Video frame held | Visible | Visible | Play glyph; OSC stays |
| Seeking | Video | Visible | Visible | Time tooltip live |
| Buffering | Last frame + spinner | Visible | Visible | Percent label |
| End of file | Last frame | Visible | Visible | Obeys after-playback setting |
| Error | Black | Visible | Hidden | Error dialog |
| Audio only | Music Mode | n/a | Compact | S5 |
| Fullscreen | Video | Edge reveal | Auto-hide | Cursor hides |
| PiP | Mini window | Hidden | Hover bar | S6 |

Each state must be reachable in the preview harness for screenshot tests.

## 7. Configuration surface used by the UI

### 7.1 OSC toolbar available buttons (customizable)

Settings, Playlist/Sidebar toggle, Picture-in-Picture, Fullscreen, Audio tracks menu, Subtitle tracks menu, Screenshot, Speed, A-B loop, Loop mode, Shuffle, Always on top, Info. Default order: Fullscreen, Picture-in-Picture, Audio tracks, Playlist, Settings (as in the reference). Maximum 8 buttons; the controller never changes width because of this (buttons compress to a minimum 24 px, then overflow into a "more" menu).

### 7.2 Responsive rules

| Window width | OSC behavior |
| --- | --- |
| >= 720 | Full layout, thumbnails |
| 480 - 719 | Right toolbar collapses to 3 buttons + more; time labels stay |
| 320 - 479 | Volume slider hides (icon only), toolbar behind a "more" button |
| < 320 | Not allowed (min size) |

## 8. Accessibility, localization, scaling

- Keyboard reachability for every control; visible focus ring; logical Tab order.
- Accessible names/roles/values for sliders (value text like "3 minutes 12 seconds of 41 minutes"), toggles (checked state), lists (selected item), menus.
- Contrast: text on blurred panels at least 4.5:1, verified against bright and dark video frames using the preview harness with white and black backgrounds; if blur fails the check, raise panel opacity automatically.
- High-contrast mode: Windows high-contrast replaces translucent panels with opaque system colors.
- All strings via `qsTr()`; layouts tolerate 40% longer text; RTL mirrored layout supported for Arabic/Hebrew with the seek bar direction kept left-to-right for time.
- DPI: 100 to 300% scaling, per-monitor; 1 px hairlines remain physical 1 px.

## 9. Visual QA process

1. **Reference capture list** the product owner supplies in `reference/` (at 100% and 200% scale, dark mode): main window with OSC visible and hidden (video bright and dark), OSC with hover thumbnail, title bar visible, each sidebar tab, Layout pane, Welcome window, Music Mode, mini player, PiP, each Settings tab, History, Inspector, Open URL, Jump to, subtitle chooser, filter presets, interactive crop, context menu, app menus, OSD examples.
2. For each reference, the agent produces `render/<same-name>.png` from the preview harness at the same pixel size.
3. `tools/diff.py` writes `diff/<name>.png` and a table in `docs/ui-status.md` with: differing pixel %, measured spacing deltas for key elements, status (OK / NEEDS WORK / UNVERIFIED).
4. Interaction QA: a manual script in `docs/UX-QA.md` covering every acceptance criterion with step-by-step instructions and expected results, run on Windows 10, 11, 100% and 200% DPI, and one dual-monitor setup.
5. Performance QA: with the OSC visible over 4K60 playback, measure UI frame time and GPU cost; document results.

## 10. Milestones (UI track)

- **U0 Design system:** `Theme.qml`, `Metrics.qml`, icon set, all components in section 2.5 with a gallery window (`tools/preview/Gallery.qml`). *Done when:* gallery renders every component in all states.
- **U1 Main window + OSC:** S1, S2, S15 (OSD/toast/spinner), motion. *Done when:* AC-S1-*, AC-S2-* pass and the 1280x720 diff is under 3%.
- **U2 Sidebars:** S4a, S4b, S4c with live bindings to the engine. *Done when:* AC-S4-\* pass.
- **U3 Welcome, menus, dialogs:** S3, S11, S14. *Done when:* AC-S3-\* pass and every menu item is wired or explicitly disabled.
- **U4 Settings:** S7 complete with search. *Done when:* AC-S7-\* pass.
- **U5 Music mode, PiP, mini player:** S5, S6. *Done when:* AC-S5-\*, PiP behavior verified.
- **U6 Auxiliary windows:** S8, S9, S10, S12, S13. *Done when:* each opens, loads data, handles empty and error states.
- **U7 Polish:** accessibility pass, high-contrast mode, RTL, DPI matrix, reduce-effects mode, final diff report, `docs/ui-status.md` with no `NEEDS WORK` on P0 surfaces.

Each milestone ends with a tag, screenshots of all new surfaces in `docs/shots/`, and an updated status file.

## 11. Risks

| Risk | Mitigation |
| --- | --- |
| Missing reference screenshots lead to guessed layouts | Mark `UNVERIFIED`, request captures, keep values in tokens |
| Blur over video is costly or low contrast | Downsampled blur, Reduce-effects fallback, automatic opacity boost |
| Windows lacks macOS vibrancy and SF Symbols fidelity | Accept near-match; do not use Apple assets |
| Custom title bar and sidebars conflicting with native window behaviors (snap layouts, DPI) | Default to native title bar; custom chrome only behind a flag |
| Scope too large | Follow milestone order; P2 items are cut first |

## 12. Legal and branding

The layout, structure and interaction patterns are reproduced as a functional equivalent. Do not use IINA's name, logo, icons, artwork, bundled images, translated strings or source code (IINA is GPL-licensed, and its assets and branding are the project's). Create original assets and text. This is not legal advice; confirm trademark and license choices before release.

## 13. Kickoff prompt for the agent

> You are implementing the **Lumina UI/UX specification** on top of the Lumina engine (Qt 6.7 Quick/QML, C++20, libmpv OpenGL render API). Follow this PRD exactly, milestone by milestone (U0 to U7). Start by reading `reference/` and listing which surfaces have screenshots. Build the design system and component gallery first, then each surface using the preview harness with fake data. After each surface, render it, run `tools/diff.py` against the reference (if one exists), and report the differing pixel percentage and any deviations. Do not invent features or visuals outside the spec. Never copy IINA assets or strings. When a value is `UNVERIFIED`, use the spec's target and flag it in `docs/ui-status.md`. Ask for clarification with a concrete proposal when blocked.

## 14. Open questions for the product owner

1. Can you provide reference screenshots for the surfaces in section 9 (at least the main window states, sidebars, Welcome window, Settings tabs and Music Mode)?
2. Native Windows title bar, or the transparent full-window title bar from the reference as the default?
3. Light appearance in v1 or v2?
4. Original app name and logo direction?
5. Which languages beyond English and Indonesian should the UI be prepared for?
