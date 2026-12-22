# Seats the humble (_1) and grand (_13) pictures on 512x512 canvases like the present art.
# python stage.py <id>_<level> ...  ->  c/st/<id>_lvl<level>.png
import sys,os,numpy as np
from PIL import Image
from cutb import *
os.makedirs('c/st',exist_ok=True)
def unshade(f):
    # the shadow on the backdrop is dark magenta: paint it flat, if it touches the backdrop
    a=np.asarray(Image.open(f).convert('RGB')).copy(); q=a.astype(float); R,G,B=q[...,0],q[...,1],q[...,2]
    m=(np.minimum(R,B)>G*1.7+6)&(B>R*.42); L,n=nd.label(m); e=np.unique(np.r_[L[0],L[-1],L[:,0],L[:,-1]]); m=np.isin(L,e[e>0])
    a[m]=(255,0,255); a[0]=a[-1]=(255,0,255); t='c/st/_t%d.png'%os.getpid(); Image.fromarray(a).save(t); im=key(t); os.remove(t); return im
def harbour(im,w=372,foot=150):
    # quay buildings: the slipway or jetty may run down past the plot into the sea
    k=min(w/im.width,(372+foot)/im.height,1.2); t=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS)
    c=Image.new('RGBA',(512,512)); y=min(512,372+foot-10)-t.height; c.alpha_composite(t,(256-t.width//2,max(0,y))); return c
for a in sys.argv[1:]:
    n,l=a.rsplit('_',1); f=f's/{a}.png'
    if not os.path.exists(f) and l=='1': f=f's/{n}_1b.png'
    im=unshade(f)
    if n in('tersane','iskele'): c=harbour(im); w=foot=0
    else:
        c,w,foot=seat(im if l=='1' or n=='surlar' else trim(im,FULL.get(n,.85)),SMALL.get(n,358))
        if c is None: print('SIGMADI',a); continue
        if n!='surlar': c=melt(c)
    c.save(f'c/st/{n}_lvl{l}.png'); print(a,w,foot)
