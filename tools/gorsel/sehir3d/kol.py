# The garrison's column in the streets out of the men of the battle film: v/bin/python v40/kol.py <game folder>
# -> assets/map/halk/kol.webp : rows janissary, horseman; six steps seen from the front, six from behind
import sys
from PIL import Image
G=sys.argv[1]+'/assets/map/'; w,h=176,168; a=Image.open(G+'savas/er_al.webp').convert('RGBA'); b=Image.open(G+'savas/er_al_arka.webp').convert('RGBA'); o=Image.new('RGBA',(w*12,h*2))
for i,r in enumerate((1,8)):
    for k,s in enumerate((a,b)): o.paste(s.crop((0,r*h,w*6,r*h+h)),(k*w*6,i*h))
o.save(G+'halk/kol.webp',quality=90,method=6); print(o.size)
