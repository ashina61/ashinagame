#!/bin/bash
# The houses of the town in ruins, and which house drew which point at each stage: bash v40/yikik.sh -> r/yikik ; then yikik_oyuna.py
cd "$(dirname "$0")/.."; export DOKU=s/doku1; O=r/yikik; mkdir -p $O; T1=-1380,-1270,1380,-420; T2=-1380,-440,1380,330; T3=-1380,310,1380,1070
r() { ../b3/bin/python v40/sehir.py $2 $O/_$1.png thr=2 $3 > $O/$1.log 2>&1 && mv $O/_$1.png $O/$1.png; echo "$1 $(tail -1 $O/$1.log)"; }; export -f r; export O
for k in 1 2 3; do w=T$k; echo "yikik$k 3 'scale=1 spp=8 win=${!w} yikik'"; for n in 1 2 3; do echo "ev$n$k $n 'scale=.5 spp=1 win=${!w} kimlik'"; done; done | xargs -P 2 -L 1 bash -c 'r $0 $1 "$2"'; echo bitti
