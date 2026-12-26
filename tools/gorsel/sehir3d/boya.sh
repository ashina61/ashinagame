#!/bin/bash
# Everything the game needs of the 3D town, from the ground up: bash v40/boya.sh sur|zemin|yer|boy|bina
# Leaves alone what is already there: move the old results away first (r/yer, r/gorev, r/tek10, r/lim10).
#  sur    the four looks of the wall and the two of the moat, clear layers in four strips -> r/yer/sur<look><strip>
#  zemin  the painted earth of the seven moments -> r/zemin<n>.png  (one at a time, 7 GB)
#  yer    the country round the town once (taban*), the town inside at every moment, sharper (dolu<n><k>, sev<n><k>)
#  boy    how high the town stands over each spot, for people who walk behind houses -> r/boy (oyuna.py siper)
#  bina   all buildings in all looks, 640 px -> r/tek10, r/lim10
cd "$(dirname "$0")/.."; export DOKU=s/doku1 O=r/yer SC=1.34; mkdir -p $O r/gorev
export S1=-1290,-1270,1290,-790 S2=-1290,-800,-960,610 S3=960,-800,1290,610 S4=-1290,600,-960,1130 S5=960,600,1290,1130
export T1=-1240,-1170,1240,-420 T2=-1240,-440,1240,330 T3=-1240,310,1240,1070
export B1=-1380,-1560,1380,-1230 B2=-1380,-1270,1380,-420 B3=-1380,-440,1380,330 B4=-1380,310,1380,1070 B5=-1380,1050,1380,1560
# name stage samples window scale [flag]
one() { [ -f "$O/$1.png" ] && exit; until [ -f r/gorev/z$2 ] || [[ $1 == sur* ]]; do sleep 3; done; w=$4
  ../b3/bin/python v40/sehir.py $2 $O/_$1.png scale=$5 spp=$3 thr=${TH:-2} win=${!w} $6 > $O/$1.log 2>&1 && mv $O/_$1.png $O/$1.png; echo "$1 $(tail -1 $O/$1.log)"; }
export -f one
case $1 in
sur) for s in 5 4 3 2 1 0; do for k in 1 2 3 4 5; do echo sur$s$k 1 8 S$k $SC sur=$s; done; done | xargs -P ${P:-1} -L1 bash -c 'one "$@"' x;;
zemin) for n in 0 1 2 3 4 5 6; do [ -f r/gorev/z$n ] || { v/bin/python v40/zemin.py $n && touch r/gorev/z$n; }; done;;
yer) { for n in 0 1 2 3 4 5 6; do for k in 1 2 3; do echo dolu$n$k $n 6 T$k $SC; [ $n = 0 ] || echo sev$n$k $n 1 T$k $SC pass; done; done
  echo taban1 6 6 B1 1; echo taban5 6 6 B5 1; for k in 2 3 4; do echo taban$k 0 6 B$k 1; done; } | xargs -P ${P:-2} -L1 bash -c 'one "$@"' x;;
bina) PXL=640 bash v40/toplu.sh tek 8 ${P:-4} 1 2 3 4 5 6 7 8 9 10; PXL=640 bash v40/toplu.sh lim 8 ${P:-4} 1 2 3 4 5 6 7 8 9 10;;
boy) mkdir -p r/boy; for n in 0 1 2 3 4 5 6; do for k in 1 2 3; do echo $n $k; done; done | xargs -P 3 -L1 bash -c 'w=T$2; ../b3/bin/python v40/sehir.py $1 r/boy/b$1$2.png scale=.67 spp=1 thr=1 win=${!w} boy > r/boy/b$1$2.log 2>&1' x;;
esac; echo bitti
