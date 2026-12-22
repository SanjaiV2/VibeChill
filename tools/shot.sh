#!/bin/zsh
# tools/shot.sh nom [options du jeu] : lance le jeu, mesure, capture dans shots/nom.png
cd "${0:h}/.."; n=$1; shift
perl -e 'alarm 28; exec @ARGV' godot --path . -- --shot=$PWD/shots/$n.png "$@" 2>&1 | grep -vE '^$|^Godot Engine|^Metal|^Vulkan|leaked|_free_rids|finalize \(|cleanup \(' | head -${LINES_MAX:-30}
