#!/bin/bash
# Paints everything the game needs from the 3D town; leaves alone what is already there.  bash v40/uret.sh
cd "$(dirname "$0")/.."; export DOKU=s/doku1; mkdir -p r/son r/gorev
r() { [ -f "r/son/$1.png" ] || { until [ -f r/gorev/z$2 ]; do sleep 3; done; ../b3/bin/python v40/sehir.py $2 r/son/_$1.png scale=1 spp=$3 thr=${TH:-4} win=$4 $5 > r/gorev/$1.log 2>&1 && mv r/son/_$1.png r/son/$1.png; echo "$1 $(tail -1 r/gorev/$1.log)"; }; }
T1=-1380,-1190,1380,-420; T2=-1380,-440,1380,330; T3=-1380,310,1380,1070
r deniz 6 8 -1380,1050,1380,1560
r ust 6 8 -1380,-1560,1380,-1170
for n in 6 0 3 1 2 4 5; do for k in 1 2 3; do w=T$k; r dolu$n$k $n 8 ${!w}; [ $n = 0 ] || r sev$n$k $n 1 ${!w} pass; done; done
echo bitti
