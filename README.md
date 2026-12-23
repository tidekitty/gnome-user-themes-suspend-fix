# gnome-user-themes-suspend-fix

A patched `extension.js` for the official GNOME **User Themes** extension (`user-theme@gnome-shell-extensions.gcampax.github.com`) that prevents the custom Shell theme from crashing or resetting to default when locking the screen, turning off the display, or suspending the system.

## The Bug

When waking from suspend or unlocking the screen on newer GNOME releases (such as GNOME 51.x on Fedora), the stock User Themes extension frequently fails to reload the active stylesheet and logs the following error in `journalctl`:

```text
User-Theme error Argument file may not be null
```

### Why it happens
During lock, display power-off, or resume events, GNOME Shell re-evaluates the session mode and triggers theme reloads while the extension's stylesheet file reference resolves to `null`. Calling `Main.loadTheme()` in this state causes the extension to throw an exception and fall back to the default Adwaita shell theme.

## How This Fix Works

Instead of relying on `Main.loadTheme()`, this patched `extension.js` manages the custom stylesheet directly through `St.ThemeContext`:
* Safely checks that the stylesheet `Gio.File` exists and is non-null before applying it.
* Loads and unloads the custom `.css` file directly on `St.ThemeContext.get_for_stage(global.stage).get_theme()`.
* Gracefully skips null states during lock/suspend transitions without resetting your active shell theme.

## Installation

### 1. Ensure User Themes is installed
Make sure you have the base User Themes extension installed either via your system package manager or [GNOME Extensions](https://gnome.org).

If you installed it system-wide (e.g., via `dnf`), copy it to your local user directory first so updates don't immediately overwrite your patch:

```bash
mkdir -p ~/.local/share/gnome-shell/extensions/
cp -r /usr/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com ~/.local/share/gnome-shell/extensions/
```

### 2. Replace `extension.js`
Clone this repository and copy the patched `extension.js` into the extension directory:

```bash
git clone https://github.com<your-username>/gnome-user-themes-suspend-fix.git
cd gnome-user-themes-suspend-fix
cp extension.js ~/.local/share/gnome-shell/extensions/user-theme@https://github.com
```

### 3. Reload GNOME Shell
* **Wayland (default on Fedora):** Log out and log back in.
* **X11:** Press `Alt + F2`, type `r`, and press `Enter`.

## Reverting to Default

To remove the patch and restore the original extension:

```bash
rm -rf ~/.local/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com
```
*(If you originally installed it from extensions.gnome.org rather than `dnf`, reinstall it from the Extensions app or website after removing the folder.)*
