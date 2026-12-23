#!/usr/bin/env bash
# Created by TideKitty :D
set -e

EXT_UUID="user-theme@gnome-shell-extensions.gcampax.github.com"
SYS_DIR="/usr/share/gnome-shell/extensions/$EXT_UUID"
USER_DIR="$HOME/.local/share/gnome-shell/extensions/$EXT_UUID"

echo "Checking for User Themes extension..."

# 1. Check if installed system-wide or user-wide
if [ -d "$SYS_DIR" ]; then
    echo "Found system-wide installation at $SYS_DIR"
elif [ -d "$USER_DIR" ]; then
    echo "Found user-wide installation at $USER_DIR"
else
    echo "Extension not found on system or user directories."
    echo "Detecting package manager to install system-wide..."

    if command -v dnf >/dev/null 2>&1; then
        echo "Detected dnf (Fedora/RHEL). Installing gnome-shell-extension-user-theme..."
        sudo dnf install -y gnome-shell-extension-user-theme
    elif command -v apt-get >/dev/null 2>&1; then
        echo "Detected apt (Ubuntu/Debian). Installing gnome-shell-extensions..."
        sudo apt-get update && sudo apt-get install -y gnome-shell-extensions
    elif command -v pacman >/dev/null 2>&1; then
        echo "Detected pacman (Arch). Installing gnome-shell-extensions..."
        sudo pacman -S --noconfirm --needed gnome-shell-extensions
    elif command -v zypper >/dev/null 2>&1; then
        echo "Detected zypper (openSUSE). Installing gnome-shell-extensions-common..."
        sudo zypper install -y gnome-shell-extensions-common
    elif command -v apk >/dev/null 2>&1; then
        echo "Detected apk (Alpine). Installing gnome-shell-extensions..."
        sudo apk add gnome-shell-extensions
    else
        echo "Error: Could not detect a supported package manager (dnf, apt, pacman, zypper, apk)."
        echo "Please install the GNOME User Themes extension manually and run this script again."
        exit 1
    fi
fi

# 2. Ensure a local user copy exists so package updates don't overwrite the patch
if [ ! -d "$USER_DIR" ]; then
    if [ -d "$SYS_DIR" ]; then
        echo "Copying extension to local user directory ($USER_DIR)..."
        mkdir -p "$HOME/.local/share/gnome-shell/extensions"
        cp -r "$SYS_DIR" "$USER_DIR"
    else
        echo "Error: System extension directory ($SYS_DIR) was not found after installation."
        exit 1
    fi
fi

# 3. Backup the original extension.js before overwriting
if [ -f "$USER_DIR/extension.js" ]; then
    cp "$USER_DIR/extension.js" "$USER_DIR/extension.js.bak"
    echo "Backed up original extension.js to extension.js.bak"
fi

# 4. Write the patched extension.js
echo "Applying patch to $USER_DIR/extension.js..."
cat << 'EOF' > "$USER_DIR/extension.js"
// SPDX-FileCopyrightText: 2011 John Stowers <john.stowers@gmail.com>
// SPDX-FileCopyrightText: 2011 Giovanni Campagna <gcampagna@src.gnome.org>
// SPDX-FileCopyrightText: 2011 Elad Alfassa <el.il@doom.co.il>
// SPDX-FileCopyrightText: 2014 Florian Müllner <fmuellner@gnome.org>
//
// SPDX-License-Identifier: GPL-2.0-or-later

import Gio from 'gi://Gio';
import St from 'gi://St';

import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import {getThemeDirs, getModeThemeDirs} from './util.js';

const SETTINGS_KEY = 'name';

export default class ThemeManager extends Extension {
    enable() {
        this._customStylesheet = null;
        this._settings = this.getSettings();
        this._settings.connectObject(`changed::${SETTINGS_KEY}`,
            this._changeTheme.bind(this), this);
        this._changeTheme();
    }

    disable() {
        this._settings?.disconnectObject();
        this._settings = null;
        this._unloadStylesheet();
    }

    _unloadStylesheet() {
        if (!this._customStylesheet)
            return;

        try {
            const theme = St.ThemeContext.get_for_stage(global.stage).get_theme();
            if (theme)
                theme.unload_stylesheet(this._customStylesheet);
        } catch (e) {
            log(`user-theme: skipped unloadStylesheet: ${e.message}`);
        } finally {
            this._customStylesheet = null;
        }
    }

    _changeTheme() {
        this._unloadStylesheet();

        const themeName = this._settings.get_string(SETTINGS_KEY);
        if (!themeName)
            return;

        const stylesheetPaths = getThemeDirs()
            .map(dir => `${dir}/${themeName}/gnome-shell/gnome-shell.css`);

        stylesheetPaths.push(...getModeThemeDirs()
            .map(dir => `${dir}/${themeName}.css`));

        const stylesheetPath = stylesheetPaths.find(path => {
            const file = Gio.file_new_for_path(path);
            return file.query_exists(null);
        }) ?? null;

        if (!stylesheetPath) {
            log(`user-theme: stylesheet not found for "${themeName}"`);
            return;
        }

        const file = Gio.File.new_for_path(stylesheetPath);
        if (!file || !file.query_exists(null))
            return;

        try {
            const theme = St.ThemeContext.get_for_stage(global.stage).get_theme();
            if (theme) {
                log(`loading user theme: ${stylesheetPath}`);
                theme.load_stylesheet(file);
                this._customStylesheet = file;
            }
        } catch (e) {
            log(`user-theme: failed to load stylesheet: ${e.message}`);
        }
    }
}
EOF

echo "Patch applied successfully!"
echo "Please log out and log back in (or restart GNOME Shell) to load the changes."
