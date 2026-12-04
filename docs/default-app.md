# Default app registration

## Per-user (no admin)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\register-defaults.ps1 -ExePath <path-to>\build\Lumina.exe
```

Registers `Lumina.Media` for 71 extensions (video, audio, playlists) under
`HKCU\Software\Classes`, `HKCU\Software\RegisteredApplications` and
`HKCU\Software\Lumina\Capabilities`, and writes `Lumina.capabilities` next to
the executable.

Windows still requires the user to confirm defaults once:

- Settings > Apps > Default apps > Lumina > Set defaults
- Or click any media file > Open with > Choose another app > Lumina > Always

Unregister with the same script and `-Unregister`.

## Installer

Inno Setup uses the same extension list (`installer/file-associations.txt`) and
registers per-user ProgIDs, then calls the Windows default-apps UI.