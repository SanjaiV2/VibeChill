#!/bin/zsh
# Analyse chaque script séparément : vraie ligne, vraie erreur
cd "${0:h}/.."
for f in src/*.gd; do (perl -e 'alarm 25; exec @ARGV' godot --headless --path . --check-only -s $f 2>&1 | grep -E "Parse Error|Compile Error" -A1 | grep -A1 -E "Error" | grep -B1 "$f" | sed "s|^|${f:t} |") & done; wait
