#!/bin/bash
# Some spots of the town painted again without painting all of it: where a small mosque stood there is a square now (kent.py mosque=2).
# bash v40/yama.sh  -> r/yama ; then yama.py lays them into r/yer and r/yikik. The quick lists (sev, ev, boy) are simply made anew.
cd "$(dirname "$0")/.."; export DOKU=s/doku1 O=r/yama; mkdir -p $O/hizli
export T1=-1240,-1170,1240,-420 T2=-1240,-440,1240,330 T3=-1240,310,1240,1070 Y1=-1380,-1270,1380,-420 Y2=-1380,-440,1380,330 Y3=-1380,310,1380,1070
A="-190,-660,215,-330"; B="-710,-360,-305,-30"; C="335,-160,740,170"; D="-370,45,40,380"
export K1="$A" K2="$A;$B;$C;$D" K3="$D"
one() { [ -f "$O/$1.tamam" ] || { w=$4; k=$7; ../b3/bin/python v40/sehir.py $2 $O/$1.png scale=$5 spp=$3 thr=${TH:-2} win=${!w} ${k:+kes="${!k}"} $6 > $O/$1.log 2>&1; grep -q rendered $O/$1.log && touch $O/$1.tamam; echo "$1 $(tail -1 $O/$1.log)"; }; }
export -f one
{ for n in 2 3 4 5 6; do for k in 2 1 3; do echo dolu$n$k $n 6 T$k 1.34 - K$k; echo hizli/sev$n$k $n 1 T$k 1.34 pass; echo hizli/b$n$k $n 1 T$k .67 boy; done; done
  for k in 1 2 3; do echo yikik$k 3 8 Y$k 1 yikik K$k; for n in 2 3; do echo hizli/ev$n$k $n 1 Y$k .5 kimlik; done; done; } | xargs -P ${P:-2} -L1 bash -c 'one "$@"' x; echo bitti
