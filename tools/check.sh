#!/bin/zsh
# Vérifie tous les scripts en parallèle
cd "${0:h}/.."
godot --path . --headless --import 2>&1 | grep -E "Parse Error|Compile Error|SHADER ERROR|ERROR" -A1 | sort -u | head -${1:-24}
