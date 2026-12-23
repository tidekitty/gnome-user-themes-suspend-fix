# gnome-user-themes-suspend-fix

A patched `extension.js` and automated installer for the official GNOME **User Themes** extension (`user-theme@gnome-shell-extensions.gcampax.github.com`) that prevents the custom Shell theme from crashing or resetting to default when locking the screen, turning off the display, or suspending the system.

## The Bug

When locking the screen (`Super + L`), turning off the display, or waking from suspend on newer GNOME releases, the stock User Themes extension frequently fails and logs the following error in `journalctl`:

```text
User-Theme error Argument file may not be null
```

### Why it happens
Whenever you lock your screen or suspend your system, GNOME Shell transitions into the `unlock-dialog` session mode and disables user extensions. During these transitions, the stock extension calls `Main.setThemeStylesheet()` and `Main.loadTheme()`. Because GNOME Shell resets internal theme states during lock/suspend events, calling `Main.loadTheme()` throws an uncaught `Argument file may not be null` exception and breaks the extension.

## How This Fix Works

Instead of relying on `Main.loadTheme()`, this patched `extension.js` manages your custom stylesheet directly on GNOME's `St.ThemeContext`:
* Loads and unloads the custom `.css` file directly via `St.ThemeContext.get_for_stage(global.stage).get_theme()`.
* Verifies that the stylesheet `Gio.File` exists and is non-null before applying it.
* Safely unloads the stylesheet inside a `try/catch` block when GNOME disables the extension on lock, then cleanly reloads it upon unlock without throwing errors.

## Installation

### Automatic Install (Multi-Distro)
The included `install.sh` script checks both `/usr/share/gnome-shell/extensions/` and `~/.local/share/gnome-shell/extensions/`. If User Themes isn't installed yet, it automatically detects your system's package manager (`dnf`, `apt`, `pacman`, `zypper`, or `apk`) to install it, copies it to your local user folder (so future package updates won't overwrite the fix), backs up the original `extension.js`, and writes the patched version.

```bash
git clone https://github.com/tidekitty/gnome-user-themes-suspend-fix.git
cd gnome-user-themes-suspend-fix
chmod +x install.sh
./install.sh
```

### Reload GNOME Shell
After running the script, reload GNOME Shell so it loads the new `extension.js` into memory:
* **Wayland:** Log out and log back in.
* **X11:** Press `Alt + F2`, type `r`, and press `Enter`.

## Reverting to Default

To remove the patched local override and fall back to the stock system-wide extension:

```bash
rm -rf ~/.local/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com
```
*(If you originally installed User Themes from [GNOME Extensions](https://gnome.org) rather than your package manager, reinstall it from the Extensions app or website after removing the folder.)*
