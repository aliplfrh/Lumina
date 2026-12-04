# UI status

Updated: 2026-12-05

Reference captures: **none supplied**. Every surface below is built from the
written specification and marked `UNVERIFIED`. Place captures in `reference/`
using the filenames in `reference/README.md`, render the matching harness into
`render/`, then run `tools/diff.py`.

Legend: `OK` = compared within the 3% pixel budget, `NEEDS WORK` = compared
outside budget, `UNVERIFIED` = no reference capture, `STUB` = placeholder only.

| # | Surface | Milestone | Status | Notes |
| --- | --- | --- | --- | --- |
| S1 | Main player window | U1 | UNVERIFIED | Built; needs reference and resize/aspect QA. |
| S2 | OSC variants | U1 | UNVERIFIED | Floating bottom built; top/docked pending. |
| S3 | Welcome window | U3 | UNVERIFIED | Pending. |
| S4a | Playlist / Chapters sidebar | U2 | UNVERIFIED | Built; keyboard and resize QA pending. |
| S4b | Quick Settings sidebar | U2 | UNVERIFIED | Built; live video effects pending. |
| S4c | Layout pane | U2 | UNVERIFIED | Built; native title-bar mode pending. |
| S4d | Plugins pane | U2 | STUB | P2 placeholder. |
| S5 | Music Mode / mini player | U5 | UNVERIFIED | Pending. |
| S6 | Picture-in-Picture | U5 | UNVERIFIED | Pending. |
| S7 | Settings window | U4 | UNVERIFIED | Pending. |
| S8 | Playback History | U6 | UNVERIFIED | Pending. |
| S9 | Inspector | U6 | UNVERIFIED | Pending. |
| S10 | Log viewer | U6 | STUB | P2 placeholder. |
| S11 | Open URL / Jump-to | U3 | UNVERIFIED | Pending. |
| S12 | Online subtitle chooser | U6 | UNVERIFIED | Pending. |
| S13 | Filters / crop / delogo | U6 | UNVERIFIED | Pending. |
| S14 | Menus | U3 | UNVERIFIED | Context menu and partial app menu built. |
| S15 | OSD, toasts, error dialogs | U1 | UNVERIFIED | OSD, toast, spinner and error dialog built. |

U0 component gallery is built and previewed. `render/gallery.png` and
`render/main-preview.png` are local evidence; no reference captures exist yet.

Open questions from the PRD that need a product-owner decision:

1. Reference screenshots for all surfaces listed in section 9.
2. Native Windows title bar vs. the transparent full-window title bar as default.
   Current build uses custom chrome with Windows-style caption buttons on the
   right; a native-title-bar mode is still to be added.
3. Light appearance in v1 or v2. Tokens are swappable but only dark is built.
4. Original app name and logo direction.
5. Languages beyond English and Indonesian.
