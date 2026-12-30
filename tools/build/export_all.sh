#!/bin/bash
# D6.1: the three Windows builds. usage: GODOT=<godot 4.7.2> tools/build/export_all.sh OUT
# The demo comes from a cut copy of the project (make_demo.py) and is opened again afterwards:
# audit_demo.py stops here when anything of the later parts is inside.
set -e
out=$(realpath -m "$1"); here=$(cd "$(dirname "$0")" && pwd); game="$here/../../the-last-hearth"
: "${GODOT:?set GODOT}"; mkdir -p "$out"
stage=$(mktemp -d)/stage
python3 -B "$here/make_demo.py" "$stage"
"$GODOT" --headless --path "$stage" --import; "$GODOT" --headless --path "$stage" --import
"$GODOT" --headless --path "$stage" --export-release windows_demo "$out/NamesInTheAsh_demo.exe"
python3 -B "$here/audit_demo.py" "$out/NamesInTheAsh_demo.exe" "$GODOT"
"$GODOT" --headless --path "$game" --import
"$GODOT" --headless --path "$game" --export-release windows_full "$out/NamesInTheAsh_full.exe"
"$GODOT" --headless --path "$game" --export-debug windows_full_debug "$out/NamesInTheAsh_full_debug.exe"
(cd "$out" && sha256sum *.exe > SHA256.txt && cat SHA256.txt)
