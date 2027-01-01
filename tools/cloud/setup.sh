#!/bin/bash
# Makes a fresh cloud session ready for work on the game: the engine at the project's version, then one import. Run once: `source tools/cloud/setup.sh`.
RC_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; RC_TOOLS="${RC_TOOLS:-$HOME/rc_tools}"; V=4.7.2-stable
mkdir -p "$RC_TOOLS/bin"
if [ ! -x "$RC_TOOLS/bin/godot" ]; then
  curl -sSfL -o "$RC_TOOLS/godot.zip" "https://github.com/godotengine/godot-builds/releases/download/$V/Godot_v${V}_linux.x86_64.zip" \
    && unzip -oq "$RC_TOOLS/godot.zip" -d "$RC_TOOLS" && ln -sf "$RC_TOOLS/Godot_v${V}_linux.x86_64" "$RC_TOOLS/bin/godot"
fi
export PATH="$RC_TOOLS/bin:$PATH" VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
godot --version
if [ ! -d "$RC_ROOT/.godot/imported" ]; then (cd "$RC_ROOT" && timeout 600 godot --headless --path . --import > "$RC_TOOLS/import.log" 2>&1; echo "import exit $?"); fi

# A helper's clone is shallow; the test selection needs the history up to main.
if [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = "true" ]; then
  git fetch -q --unshallow origin main:refs/remotes/origin/main || echo "history could not be fetched"
fi
