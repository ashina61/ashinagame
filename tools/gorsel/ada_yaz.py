# Enlarges the four painted islands (s/ada2_<good>.png) with crisp edges; the open sea at the
# borders fades into the colour island_map.gd paints around it -> assets/map/ada/<good>.webp
import sys; import numpy as np; from PIL import Image,ImageFilter
SEA=np.array([0x0b,0x2f,0x6b],float); y,x=np.mgrid[0:2304,0:1280]
m=np.clip(np.minimum(np.minimum(y,2303-y)/110,np.minimum(x,1279-x)/34),0,1)[...,None]; m=m*m*(3-2*m)
for k in ('mermer','kahve','cini','guherchile'):
    im=Image.open(f's/ada2_{k}.png').convert('RGB').resize((1280,2304),Image.LANCZOS).filter(ImageFilter.UnsharpMask(2.4,75,1)); im=Image.fromarray((np.asarray(im)*m+SEA*(1-m)).astype('uint8')); im.save(f'{sys.argv[1]}/{k}.webp',quality=88,method=6)
