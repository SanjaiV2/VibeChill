#!/bin/bash
# tools/grid.sh planche a b c... : grille de 3 colonnes à partir de shots/tour-*.png
cd "$(dirname "$0")/../shots"; o=$1; shift; n=$#; a=(); f=""; h=""; l=""; i=0
for x in "$@"; do a+=(-i "tour-$x.png"); f+="[$i]scale=640:400[v$i];"; h+="[v$i]"; l+="$((i%3*640))_$((i/3*400))|"; i=$((i+1)); done
ffmpeg -v error -y "${a[@]}" -filter_complex "${f}${h}xstack=inputs=${n}:layout=${l%|}:fill=black" "$o.png"
