# Make Lumina your default player on Windows

1. Install Lumina and select Video, Audio or Playlists. These categories
   determine which file types Windows lists for Lumina.
2. Choose **Open Default Apps** on the welcome screen, or go to
   **Settings → General → Manage File Types** and open Windows Settings.
   If registration is missing, **Register & Open Settings** registers this
   copy for the current user. Keep the executable in a permanent location.
3. If Windows opens the general page, search for **Lumina** or an extension
   such as `.mp4`. Select the current handler, choose Lumina and confirm.
   Repeat for each extension you want to change. Windows versions differ
   in whether they offer a bulk action.
4. Switch back to Lumina. Under **Settings → Utilities**, expand **File types**
   to check the effective Windows defaults. Unassigned or unreadable entries
   are counted as unconfirmed. Double-click a matching file in Explorer to test.

If Lumina is missing, **Repair** registers all supported categories and updates
the executable path. This also expands a previously limited selection. As an
alternative, right-click a file in Explorer and choose **Open with → Choose
another app → Lumina → Always**.

## Command line

Run these from the directory containing the copy you intend to use:

```powershell
.\Lumina.exe --list-types
.\Lumina.exe --register-defaults --categories=video,playlist
.\Lumina.exe --set-defaults --categories=video,playlist
```

Omitting `--categories` registers all types. `--set-defaults` also opens
Windows Settings. Registration advertises Lumina in Open With and Default
apps. It does not write or delete Windows `UserChoice` entries. Uninstalling
or running `--unregister-defaults` removes Lumina registration and its Explorer
menu. Windows may ask you to choose a new app afterward.
