#!/bin/bash
# All buildings half built: look 1 twice (a, b), the nine others once: bash v40/insaat.sh [at a time] -> r/insaat, r/insaat/liman
cd "$(dirname "$0")/.."; export DOKU=s/doku1; P=${1:-2}
for k in tek lim; do
  ids=$(../b3/bin/python -c "
import sys; sys.path[:0]=['v40']; import binalar as B; print(*[i for i in B.ALL if '$k'=='tek' or i not in('divan','surlar','korsan_kalesi','tersane','iskele')])")
  for i in $ids; do echo "$k $i:1:a $i:1:b $i:2:b $i:3:b $i:4:b $i:5:b"; echo "$k $i:6:b $i:7:b $i:8:b $i:9:b $i:10:b"; done
done | xargs -P$P -L1 bash -c 'o=r/insaat; [ $0 = lim ] && o=r/insaat/liman; ../b3/bin/python v40/insaat.py $o 12 px=480 thr=1 $([ $0 = lim ] && echo liman=1) "$@" 2>&1 | grep -A8 "HATA"'
echo bitti
