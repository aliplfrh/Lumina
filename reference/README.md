# Reference captures

The UI PRD requires a screenshot for every surface before it can be verified.
No reference images were supplied with the specification, so every surface is
currently `UNVERIFIED` in `docs/ui-status.md`.

Expected filenames (100% and 200% scale where requested, dark mode):

```
main-osc-visible.png
main-osc-hidden.png
main-osc-bright-video.png
main-osc-dark-video.png
osc-hover-thumbnail.png
title-bar-visible.png
sidebar-playlist.png
sidebar-chapters.png
sidebar-quick-video.png
sidebar-quick-audio.png
sidebar-quick-subtitles.png
sidebar-layout.png
sidebar-plugins.png
welcome-default.png
welcome-recent.png
music-mode.png
music-mini.png
pip.png
settings-general.png
settings-interface.png
settings-playback.png
settings-subtitles.png
settings-controls.png
settings-keys.png
settings-network.png
settings-advanced.png
settings-utilities.png
history-default.png
inspector-general.png
log-viewer.png
open-url.png
jump-to.png
subtitle-chooser.png
filter-presets.png
interactive-crop.png
context-menu.png
app-menu.png
osd-examples.png
```

Place real captures here using exactly these names. `tools/diff.py` compares a
matching file in `render/` with the file in `reference/` and writes a heatmap to
`diff/` plus a differing-pixel percentage.
