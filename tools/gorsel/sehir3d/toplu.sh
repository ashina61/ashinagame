#!/bin/bash
# All looks, a few houses to a process: bash v40/toplu.sh tek|lim [samples] [at a time] looks..
cd "$(dirname "$0")/.."; export DOKU=s/doku1; k=$1; n=$2; P=$3; shift 3
ids=$(../b3/bin/python -c "
import sys; sys.path[:0]=['v40']; import binalar as B; print(*[i for i in B.ALL if '$k'=='tek' or i not in('divan','surlar','korsan_kalesi','tersane','iskele')])")
for l in "$@"; do echo $ids | xargs -n8 echo "$l r/${k}10/$l $([ $k = lim ] && echo liman=1 || echo a=1)"; done | xargs -P$P -L1 bash -c '../b3/bin/python v40/tek.py $0 "$@" spp='$n' thr=1 px=${PXL:-640} 2>&1 | grep -A8 "HATA"'
echo bitti
