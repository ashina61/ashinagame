# Final pictures of the külliye -> assets/map/kulliye/*.webp (all in one frame), and the paved roads of a whole yurt.
cd "$(dirname "$0")/.."; export DOKU=s/doku1; B=${BL:-../b3/bin/python}; mkdir -p r/kul2
$B v40/kulliye.py r/kul2 px=1.6 spp=24 2>&1 | grep "oldu\|HATA"
v/bin/python - <<'P'
import os; from PIL import Image
out='/home/user/ashinagame/assets/map/kulliye/'; os.makedirs(out,exist_ok=True)
for s in(1,2,3):
    for n in('avlu','medrese','kosk','kisla','kervansaray'): Image.open(f'r/kul2/{n}_{s}.png').convert('RGBA').save(f'{out}{n}_{s}.webp',quality=90,method=6)
P
v/bin/python v40/tas_yol.py; echo tamam
