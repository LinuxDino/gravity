#!/usr/bin/env bash
# Source this: keeps Godot's user/config dirs inside the project (sandbox-safe)
# and links in the globally installed export templates.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export XDG_DATA_HOME="$ROOT/.godot_home/data"
export XDG_CONFIG_HOME="$ROOT/.godot_home/config"
export XDG_CACHE_HOME="$ROOT/.godot_home/cache"
mkdir -p "$XDG_DATA_HOME/godot" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
for src in "$HOME/.local/share/godot/export_templates" "$HOME/Library/Application Support/Godot/export_templates"; do
	if [ -d "$src" ] && [ ! -e "$XDG_DATA_HOME/godot/export_templates" ]; then
		ln -s "$src" "$XDG_DATA_HOME/godot/export_templates"
	fi
done
GODOT="${GODOT:-godot}"
