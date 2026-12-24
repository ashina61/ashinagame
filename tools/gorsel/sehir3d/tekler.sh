#!/bin/bash
# The five looks of every building, and the same turned straight for the harbour; leaves alone what is there.
# bash v40/tekler.sh [samples] [at a time]     -> r/tek5/<look>, r/lim5/<look>
cd "$(dirname "$0")/.."; export DOKU=s/doku1; ids=$(../b3/bin/python -c "
import re; t=open('v40/binalar.py').read(); print(*sorted({i for i in re.findall(r'^def (\w+)\(K,tree',t,re.M) if i!='divan0'}))")
{ for l in 1 2 3 4 5; do for i in $ids; do echo "$l r/tek5/$l liman0=1 $i"; done; done
  for l in 1 2 3 4 5; do for i in $ids; do case $i in divan|surlar|korsan_kalesi|tersane|iskele) ;; *) echo "$l r/lim5/$l liman=1 $i";; esac; done; done; } | xargs -P${2:-4} -L1 sh -c '../b3/bin/python v40/tek.py $0 $1 spp='${1:-12}' thr=1 px=512 $2 $3 2>&1 | grep -A8 "HATA"'
echo bitti
