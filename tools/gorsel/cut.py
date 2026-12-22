# cut.py in.png out W H fill  — removes the magenta and seats the picture at the bottom centre
import sys,numpy as np
from PIL import Image,ImageFilter
from collections import deque
def cut(f):
    a=np.asarray(Image.open(f).convert("RGB")).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]
    k=(np.minimum(r,b)-g)/np.maximum(np.maximum(r,b),1)
    h,w=k.shape; bg=np.zeros((h,w),bool); ok=k>.5; q=deque()
    for x in range(w):
        for y in (0,h-1): q.append((y,x))
    for y in range(h):
        for x in (0,w-1): q.append((y,x))
    while q:
        y,x=q.popleft()
        if 0<=y<h and 0<=x<w and not bg[y,x] and ok[y,x]:
            bg[y,x]=True; q.extend(((y+1,x),(y-1,x),(y,x+1),(y,x-1)))
    # small trapped pockets of background
    bg|=k>.72
    m=Image.fromarray((~bg*255).astype("uint8")).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.8))
    al=np.asarray(m).astype(float); near=np.asarray(Image.fromarray((bg*255).astype("uint8")).filter(ImageFilter.MaxFilter(9)))>0
    spill=np.clip(np.minimum(r,b)-g,0,None)*near; out=np.dstack([r-spill,g,b-spill,al]).clip(0,255).astype("uint8")
    im=Image.fromarray(out,"RGBA"); return im.crop(Image.fromarray((al>40).astype("uint8")*255).getbbox())
def seat(f,o,W,H,fill,foot=.98):
    im=cut(f); s=min(W*fill/im.width,H*fill/im.height); im=im.resize((round(im.width*s),round(im.height*s)),Image.LANCZOS)
    c=Image.new("RGBA",(W,H)); c.alpha_composite(im,((W-im.width)//2,max(0,round(H*foot)-im.height))); c.save(o,quality=90,method=6) if str(o).endswith("webp") else c.save(o)
