import numpy as np,glob
from PIL import Image
from scipy import ndimage as nd
import subprocess,io
T={'kahve':(.80,.97,.95,1),'cini':(1.07,.95,.95,1),'guherchile':(.95,.97,1.15,.62),'mermer':(1.04,1.03,1.12,.9)}
rng=np.random.default_rng(3)
for n,(kr,kg,kb,sat) in T.items():
    f=f'/home/user/ashinagame/assets/map/island_{n}.webp'
    raw=subprocess.run(['git','-C','/home/user/ashinagame','show',f'HEAD:assets/map/island_{n}.webp'],capture_output=True).stdout
    a=np.asarray(Image.open(io.BytesIO(raw)).convert('RGB')).astype(float)
    def patch(wx,wy,sx,sy,rx,ry):
        cx,cy=int(1275+wx*1.5),int(750+wy*1.5); x0,y0=int(1275+sx*1.5),int(750+sy*1.5)
        src=a[y0-ry:y0+ry,x0-rx:x0+rx].copy(); y,x=np.mgrid[-ry:ry,-rx:rx]; m=np.clip((1-np.hypot(x/rx,y/ry))*4,0,1)[...,None]
        d=a[cy-ry:cy+ry,cx-rx:cx+rx]; d[:]=d*(1-m)+src*m
    patch(200,28,0,215,130,105); patch(-190,-32,-110,190,100,85)
    r,g,b=a[...,0],a[...,1],a[...,2]
    # flat beige discs and roads become trodden earth
    be=(abs(r-230)<16)&(abs(g-204)<18)&(abs(b-150)<24); be=nd.binary_opening(be,iterations=3); 
    disc=nd.binary_dilation(be,iterations=9); m=np.clip(nd.gaussian_filter(disc.astype(float),4),0,1)
    jag=nd.gaussian_filter(rng.normal(size=m.shape),6); jag/=jag.std(); m=np.clip((m-.5+jag*.13)*3+.5,0,1)[...,None]
    fine=nd.gaussian_filter(rng.normal(size=m.shape[:2]),1.3); fine/=fine.std(); wide=nd.gaussian_filter(rng.normal(size=m.shape[:2]),14); wide/=wide.std()
    earth=np.array([196,164,104.])*(1+.05*fine+.05*wide)[...,None]
    a=a*(1-m*.93)+earth*m*.93
    r,g,b=a[...,0],a[...,1],a[...,2]
    land=np.clip((np.minimum(r,g)-b-25)/45,0,1)[...,None]*(1-m*.6)
    l=a.mean(2,keepdims=True); t=(l+(a-l)*sat)*np.array([kr,kg,kb]); a=a*(1-land)+t*land
    r,g,b=a[...,0],a[...,1],a[...,2]
    k=np.clip((b-np.maximum(r,g)-8)/40,0,1)[...,None]; l=(.45*b+.4*g+.15*r)[...,None]
    a=a*(1-k)+l*np.array([.12,1.18,1.32])*k
    Image.fromarray(a.clip(0,255).astype('uint8')).save(f,quality=88,method=5)
o=Image.new('RGB',(1700,1000))
for i,n in enumerate(T): o.paste(Image.open(f'/home/user/ashinagame/assets/map/island_{n}.webp').resize((850,500)),(i%2*850,i//2*500))
o.save('cmp.png')
