#!/usr/bin/env bash
# Created by tidekitty :D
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
    echo "Installing system-wide via dnf..."
    sudo dnf install -y gnome-shell-extension-user-theme
fi

# 2. Ensure a local user copy exists so package updates don't overwrite the patch
if [ ! -d "$USER_DIR" ]; then
    echo "Copying extension to local user directory ($USER_DIR)..."
    mkdir -p "$HOME/.local/share/gnome-shell/extensions"
    cp -r "$SYS_DIR" "$USER_DIR"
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

import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';

import {getThemeDirs, getModeThemeDirs} from './util.js';

const SETTINGS_KEY = 'name';

export default class ThemeManager extends Extension {
    enable() {
        this._settings = this.getSettings();
        this._settings.connectObject(`changed::${SETTINGS_KEY}`,
            this._changeTheme.bind(this), this);
        this._changeTheme();
    }

    disable() {
        this._settings?.disconnectObject();
        this._settings = null;

        Main.setThemeStylesheet(null);
        try {
            Main.loadTheme();
        } catch (e) {
            log(`user-theme: skipped loadTheme on disable: ${e.message}`);
        }
    }

    _changeTheme() {
        let stylesheet = null;
        const themeName = this._settings.get_string(SETTINGS_KEY);

        if (themeName) {
            const stylesheetPaths = getThemeDirs()
                .map(dir => `${dir}/${themeName}/gnome-shell/gnome-shell.css`);

            stylesheetPaths.push(...getModeThemeDirs()
                .map(dir => `${dir}/${themeName}.css`));

            stylesheet = stylesheetPaths.find(path => {
                const file = Gio.file_new_for_path(path);
                return file.query_exists(null);
            }) ?? null;
        }

        if (stylesheet) {
            log(`loading user theme: ${stylesheet}`);
            Main.setThemeStylesheet(stylesheet);
            Main.loadTheme();
        } else {
            log('loading default theme (Adwaita)');
            Main.setThemeStylesheet(null);
            try {
                Main.loadTheme();
            } catch (e) {
                log(`user-theme: skipped loadTheme for default theme: ${e.message}`);
            }
        }
    }
}
EOF

echo "Patch applied successfully!"
echo "Please log out and log back in (or restart GNOME Shell) to load the changes."
