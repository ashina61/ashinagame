#!/bin/bash
# The ground without its wall and the four looks of the wall as clear layers.  bash v40/surlu.sh ; leaves alone what is there
# The wall is painted in four strips (the middle of the town stays empty), put together by surlar.py.
cd "$(dirname "$0")/.."; export DOKU=s/doku1; O=${O:-r/sursuz}; mkdir -p $O; T1=-1380,-1270,1380,-420; T2=-1380,-440,1380,330; T3=-1380,310,1380,1070
S1=-1240,-1270,1240,-790; S2=-1240,-800,-960,610; S3=960,-800,1240,610; S4=-1240,600,1240,830; S5=-240,600,240,830
r() { [ -f "$O/$1.png" ] || { until [ -f r/gorev/z$2 ]; do sleep 3; done; ../b3/bin/python v40/sehir.py $2 $O/_$1.png scale=1 spp=$3 thr=${TH:-4} win=$4 $5 > $O/$1.log 2>&1 && mv $O/_$1.png $O/$1.png; echo "$1 $(tail -1 $O/$1.log)"; }; }
for s in ${W-0 1 2 3}; do for k in 1 2 3 4 5; do [ $s$k = 05 ] && continue; w=S$k; r sur$s$k 1 10 ${!w} sur=$s; done; done
for n in 0 6 3 1 2 4 5; do for k in 1 2 3; do w=T$k; r dolu$n$k $n 6 ${!w}; [ $n = 0 ] || r sev$n$k $n 1 ${!w} pass; done; done; echo bitti
