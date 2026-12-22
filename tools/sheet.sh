#!/bin/zsh
# tools/sheet.sh planche a b c d : assemble 4 captures en une image
cd "${0:h}/../shots"; o=$1; shift
ffmpeg -v error -y $(for f in $@; do echo -n "-i $f.png "; done | xargs -n1 echo) -filter_complex "[0]scale=960:-1[a];[1]scale=960:-1[b];[2]scale=960:-1[c];[3]scale=960:-1[d];[a][b]hstack[x];[c][d]hstack[y];[x][y]vstack" $o.png
