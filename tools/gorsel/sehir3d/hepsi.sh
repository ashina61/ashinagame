#!/bin/bash
# All buildings of one look (1-5), four at a time.  bash v40/hepsi.sh <look> <out> <spp> <px> [liman=1] [wait seconds]
cd "$(dirname "$0")/.."; export DOKU=s/doku1; ids=$(v/bin/python -c "
import re;t=open('v40/binalar.py').read();print(*sorted({i for i in re.findall(r'^def (\w+)\(K,tree',t,re.M) if i!='divan0'}))")
[ -n "$6" ] && ids="$6"
for g in 0 1 2 3; do L=$(echo $ids | tr ' ' '\n' | awk -v g=$g 'NR%4==g'); [ -n "$L" ] && ../b3/bin/python v40/tek.py $1 $2 spp=$3 thr=1 px=$4 $5 $L > $2_$g.log 2>&1 & done; wait; grep -h "HATA\|Error" -A6 $2_*.log | head -20; ls $2 | wc -l
