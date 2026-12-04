# Installer

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build-installer.ps1
```

Produces, in `dist/`:

| File | What it is |
| --- | --- |
| `Lumina-0.1.0-Setup.exe` | Inno Setup installer, per-user, no admin prompt |
| `Lumina-portable.zip` | the same files zipped, runs from any folder |

Requires Inno Setup 6 (`winget install -e --id JRSoftware.InnoSetup`) and a
completed `scripts\build.ps1` run. Close Lumina before packaging: the exe and
its DLLs are locked while it runs.

## What the installer does

- Installs to `%LOCALAPPDATA%\Programs\Lumina` (per-user, so no UAC prompt and
  the app can update itself later).
- Ships the executable, the Qt runtime (`windeployqt` output), the QML tree,
  `libmpv-2.dll`, the licence files and these docs.
- Adds a Start menu shortcut, and a desktop shortcut as an opt-in task.
- Registers the 61 supported formats by calling
  `Lumina.exe --register-defaults`, so the install, the app and
  `scripts\register-defaults.ps1` cannot drift apart.
- On uninstall, calls `Lumina.exe --unregister-defaults` and removes the keys it
  created. A `UserChoice` the user set is left alone; Windows clears it when the
  app disappears.

Silent install:

```powershell
dist\Lumina-0.1.0-Setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /TASKS=associations
```

## Icon and identity

- `src/resources/lumina.ico` (10 sizes, 16-256 px) is compiled into the exe by
  `src/resources/lumina.rc`, so Explorer, the taskbar and the installer all show
  the same mark.
- The same rc file carries the version resource (`Lumina media player`, 0.1.0.0).
- Regenerate the icon from the brand master with `python scripts\make-icon.py`
  (Pillow required). The master is `src/resources/icons/lumina-logo.png`.
- Process AppUserModelID is `Lumina.Media` (see `src/app/AppInfo.cpp`), matching
  the ProgID, so Windows groups all player windows under one taskbar button.

## Default player

Setup registers everything it is allowed to. Windows still requires one
confirmation for a file type the user has already opened with another app — see
[default-app.md](default-app.md) for the exact mechanism and the three ways to
finish it (in-app Settings > Default apps, Windows Default apps page, or
right-click > Open with > Always).