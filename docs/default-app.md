# Why Windows still asks, and what Lumina does about it

## Short version

Run **one** command after building:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\set-defaults.ps1
```

That registers Lumina for every format it can play and then opens the one
Windows page where the remaining types can be confirmed. On a clean PC with no
prior video player, double-clicking a video opens Lumina straight away.

## Why it cannot be fully automatic

Since Windows 8, a file association is decided by
`HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\<ext>\UserChoice`,
and that key is protected by a per-user hash (`Hash` value) that only the shell
can produce. Writing it from another process fails with *Access is denied*, and
even if it were writable Windows would detect the tampered hash and reset the
choice. This is a deliberate anti-hijack measure, not a permission that can be
elevated away: there is no administrator-level bypass in Windows 10/11.

Third-party tools that claim to do it (SetUserFTA, SetDefaultBrowser) rely on an
undocumented hash algorithm that Microsoft has changed repeatedly; shipping that
would break unpredictably and is out of scope here.

## What Lumina registers (per user, no admin)

| Where | What it enables |
| --- | --- |
| `HKCU\Software\Classes\Lumina.Media` | ProgID: command line, icon, friendly name |
| `HKCU\Software\Classes\.ext\OpenWithProgids` | Lumina in **Open with** for every type |
| `HKCU\Software\Classes\Applications\Lumina.exe\SupportedTypes` | the Default apps list picks it up |
| `HKCU\Software\RegisteredApplications` + `HKCU\Software\Lumina\Capabilities` | entry under **Settings > Apps > Default apps** |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths\Lumina.exe` | `start lumina`, Run dialog |
| Process AppUserModelID `Lumina.Media` | taskbar grouping, jump list identity |

`HKCU\Software\Classes\.ext` is also set to `Lumina.Media`, which is what Windows
uses when no `UserChoice` exists — i.e. on every format the user has never
opened before.

## Three ways to use it

In-app: **Settings > Default apps** shows the live count and a *Re-register*
button, plus the Windows link.

Command line:

```powershell
build\Lumina.exe --register-defaults     # register only
build\Lumina.exe --set-defaults          # register + open Windows Default apps
build\Lumina.exe --unregister-defaults   # undo everything
build\Lumina.exe --list-types            # the 59 extensions, one per line
```

Installer: select **Make Lumina my default media player for supported formats
(confirm in Windows)**. Setup registers all supported types, then the final
page offers **Finish choosing Lumina as default in Windows Settings**. Keep
that checked and click **Set defaults** on the Windows page for Lumina.
Unattended/silent installs only register the app; Windows requires the user
to confirm protected existing defaults.

## Finishing the remaining types

For each type Lumina does not yet own, do **one** of:

1. **Settings > Apps > Default apps > Lumina > Set defaults** — applies Lumina
   to every type it declares, in one click.
2. Right-click a file → **Open with** → **Choose another app** → **Lumina** →
   tick **Always use this app**.
3. Windows 11: **Settings > Apps > Default apps** → search the extension →
   choose Lumina.

Windows records the choice in `UserChoice` with a valid hash, and Lumina then
starts for that type from then on.

## Verifying

```powershell
# What Lumina claims:
build\Lumina.exe --list-types

# What Windows will actually run for .mp4:
(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.mp4\UserChoice').ProgId
# Lumina.Media  ->  done
# VLC.mp4       ->  still needs the one-click confirmation above
```

The in-app pane reads the same values, so the number it shows is the number
Windows will honour.

## Uninstalling

The Inno Setup uninstaller removes the registry keys it created. For a manual
build, `build\Lumina.exe --unregister-defaults` removes the ProgID, the
OpenWith entries, the capabilities key, the RegisteredApplications value and the
App Paths entry. Any `UserChoice` the user set is left alone (Windows resets it
automatically once the target app disappears).
