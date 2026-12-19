# UI status

Updated: 2026-12-19

Reference captures: **none supplied**. Every surface below is built from the
written specification and marked `UNVERIFIED`. Place captures in `reference/`
using the filenames in `reference/README.md`, render the matching harness into
`render/`, then run `tools/diff.py`.

Legend: `OK` = compared within the 3% pixel budget, `NEEDS WORK` = compared
outside budget, `UNVERIFIED` = no reference capture, `STUB` = placeholder only.

| # | Surface | Milestone | Status | Notes |
| --- | --- | --- | --- | --- |
| S1 | Main player window | U1 | UNVERIFIED | Built; opens at the video aspect, 80% budget, centred (tests/geometry.ps1). Needs reference. |
| S2 | OSC variants | U1 | UNVERIFIED | Floating bottom/top and a persistent 56 px bottom dock. |
| S3 | Welcome window | U3 | UNVERIFIED | Built and previewed. |
| S4a | Playlist / Chapters sidebar | U2 | UNVERIFIED | Built; keyboard and resize QA pending. |
| S4b | Playback quick-settings sidebar | U2 | UNVERIFIED | Live video/audio/subtitle adjustments built; player gear opens the full Settings window. |
| S4c | Layout pane | U2 | UNVERIFIED | Built; native title-bar mode pending. |
| S4d | Plugins pane | U2 | STUB | P2 placeholder. |
| S5 | Music Mode / mini player | U5 | UNVERIFIED | Automatic audio switching, manual toggle, artwork, playlist and compact controls. |
| S6 | Picture-in-Picture | U5 | UNVERIFIED | Toggle with P; hides the dock. |
| S7 | Settings window | U4 | UNVERIFIED | Ten pages built with live preferences and search; visual comparison to references pending. |
| S8 | Playback History | U6 | UNVERIFIED | Built and previewed. |
| S9 | Inspector | U6 | UNVERIFIED | Built and previewed. |
| S10 | Log viewer | U6 | STUB | P2 placeholder. |
| S11 | Open URL / Jump-to | U3 | UNVERIFIED | Pending. |
| S12 | Online subtitle chooser | U6 | UNVERIFIED | Pending. |
| S13 | Filters / crop / delogo | U6 | UNVERIFIED | Pending. |
| S14 | Menus | U3 | UNVERIFIED | Context menu and partial app menu built. |
| S15 | OSD, toasts, error dialogs | U1 | UNVERIFIED | OSD, toast, spinner and error dialog built. |

U0-U6 previews are built. `docs/shots/` contains the generated evidence;
no reference captures exist yet, so no pixel-diff numbers are reported.

Fixed while validating the Default apps surface: `FormRow` collapsed to zero
height for bare controls, and `SidebarList` reported `implicitWidth == 0`, which
squeezed every Settings pane off-screen. Both are corrected and visible in
`docs/shots/Settings.png` and `docs/shots/SettingsDefaultApps.png`.

Open questions from the PRD that need a product-owner decision:

1. Reference screenshots for all surfaces listed in section 9.
2. Native Windows title bar vs. the transparent full-window title bar as default.
   Current build uses custom chrome with traffic lights; a native title bar is pending.
3. Light appearance in v1 or v2. Tokens are swappable but only dark is built.
4. Original app name and logo direction.
5. Languages beyond English and Indonesian.
