# gnome-user-themes-suspend-fix

A patched `extension.js` and automated installer for the official GNOME **User Themes** extension (`user-theme@gnome-shell-extensions.gcampax.github.com`) that prevents the extension from throwing errors when locking the screen, turning off the display, or suspending the system on Fedora.

## The Bug

When locking the screen, waking from suspend, or disabling the extension on newer GNOME releases, the stock User Themes extension can fail when resetting to the default stylesheet and log the following error in `journalctl`:

```text
User-Theme error Argument file may not be null
```

### Why it happens
During lock, suspend, or disable transitions, the extension calls `Main.setThemeStylesheet(null)` followed immediately by `Main.loadTheme()`. When GNOME Shell re-evaluates the session mode during these state changes, calling `Main.loadTheme()` with a `null` stylesheet throws an uncaught `Argument file may not be null` exception.

## How This Fix Works

This patched `extension.js` wraps the fallback `Main.loadTheme()` calls inside `try/catch` blocks whenever `Main.setThemeStylesheet(null)` is triggered (both in `disable()` and when falling back to the default Adwaita theme in `_changeTheme()`):
* Catches the `Argument file may not be null` exception gracefully instead of letting the extension error out.
* Logs a clean debug message (`user-theme: skipped loadTheme...`) and allows GNOME Shell to continue without interruption.

## Installation

### Automatic Install (Recommended for Fedora)
The included `install.sh` script checks both `/usr/share/gnome-shell/extensions/` and `~/.local/share/gnome-shell/extensions/`. If User Themes isn't installed yet, it installs `gnome-shell-extension-user-theme` via `dnf`, copies it to your local user folder (so future `dnf` updates won't overwrite the fix), backs up the original `extension.js`, and writes the patched version.

```bash
git clone https://github.com/<your-username>/gnome-user-themes-suspend-fix.git
cd gnome-user-themes-suspend-fix
chmod +x install.sh
./install.sh
```

### Reload GNOME Shell
After running the script, reload GNOME Shell to apply the patched code:
* **Wayland (default on Fedora):** Log out and log back in.
* **X11:** Press `Alt + F2`, type `r`, and press `Enter`.

## Reverting to Default

To remove the patched local override and fall back to the stock system-wide extension:

```bash
rm -rf ~/.local/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com
```
*(If you originally installed User Themes from [GNOME Extensions](https://gnome.org) rather than `dnf`, reinstall it from the Extensions app or website after removing the folder.)*
