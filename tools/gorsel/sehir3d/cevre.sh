#!/bin/bash
# The country round a town for raids: assets/map/akin/cevre_sol, _sag, _ust.webp.  bash v40/cevre.sh <game folder> [scale=1.31] [spp=6]
cd "$(dirname "$0")/.."; export DOKU=s/doku1; mkdir -p r/cevre
[ -f r/zemin3_cevre.png ] || CEVRE=1 v/bin/python v40/zemin.py 3
# left, right (from top to bottom) and the top between them; 40 units lie under the town's own picture
r() { ../b3/bin/python v40/sehir.py 3 r/cevre/$1.png scale=${3:-1.31} spp=${4:-6} thr=2 win=$2 cevre > r/cevre/$1.log 2>&1; tail -1 r/cevre/$1.log; }
r sol -2184,-2160,-1340,1560 $2 $3 & r sag 1340,-2160,2184,1560 $2 $3 & wait; r ust -1380,-2160,1380,-1520 $2 $3
v/bin/python - "$1" <<'P'
import sys
from PIL import Image
for k in ('sol','sag','ust'): im=Image.open(f'r/cevre/{k}.png').convert('RGB'); im=im.resize((3616,838) if k=="ust" else (930,4096),Image.LANCZOS); im.save(f'{sys.argv[1]}/assets/map/akin/cevre_{k}.webp',quality=84,method=5); print(k,im.size)
P
