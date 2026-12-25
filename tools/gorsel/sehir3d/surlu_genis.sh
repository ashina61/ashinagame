#!/bin/bash
# The looks of the wall again, wider: bash v40/surlu_genis.sh  -> r/genis/sur<look><strip>.png, two at a time
cd "$(dirname "$0")/.."; export DOKU=s/doku1; O=r/genis; mkdir -p $O; S1=-1240,-1270,1240,-790; S2=-1240,-800,-960,610; S3=960,-800,1240,610; S4=-1240,600,1240,830; S5=-240,600,240,830
one() { w=S$2; ../b3/bin/python v40/sehir.py 1 $O/_sur$1$2.png scale=1 spp=10 thr=${TH:-2} win=${!w} sur=$1 > $O/$1$2.log 2>&1 && mv $O/_sur$1$2.png $O/sur$1$2.png; echo "$1$2 $(tail -1 $O/$1$2.log)"; }
export -f one; export O S1 S2 S3 S4 S5 TH; for s in ${W-3 2 1}; do for k in 1 2 3 4 5; do echo $s $k; done; done | xargs -P 2 -L 1 bash -c 'one $0 $1'; echo bitti
