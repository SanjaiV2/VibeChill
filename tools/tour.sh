#!/bin/zsh
# tools/tour.sh groupe... : a objets, b eau/bus/lucioles, c habitants, d secrets, e pluie/photo/menu/musique
cd "${0:h}/.."; for g in $@; do (perl -e 'alarm 100; exec @ARGV' godot --path . -- --tour=$PWD/shots --group=$g --seed=${SEED:-kumo-hana-123} 2>&1 | grep -E "^OK|^RATE|^BILAN|^vus|secret|SCRIPT ERROR|at: .*res://|SHADER" | sed "s/^/$g /") & done; wait
