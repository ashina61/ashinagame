# Sews the painted tiles of a stage into its ground and takes the houses out again for the empty land.
# s/k<n>_<i>.png + c/d<n>.png (composed) -> assets/map/city_ground_<n>.webp, city_bare_<n>.webp, city_reveal_<n>.png
import os,sys,json,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v33']
from PIL import Image
from scipy import ndimage as nd
import dolu as D
from dolu import W,H,S,n,TILES
A='/home/user/ashinagame/assets/map/'; f32=np.float32
def read(f): return np.asarray(Image.open(f).convert('RGB')).astype(f32)
def low(a,s):
    """Wide blur, worked out on a small copy."""
    k=max(1,int(s//4)); one=a.ndim==2; a=a[...,None] if one else a; h,w,c=a.shape
    if k==1: o=nd.gaussian_filter(a,(s,s,0),truncate=3)
    else: o=np.dstack([np.asarray(Image.fromarray(nd.gaussian_filter(np.asarray(Image.fromarray(a[...,i]).resize((max(1,w//k),max(1,h//k)),Image.BOX)),s/k,truncate=3)).resize((w,h),Image.BILINEAR)) for i in range(c)])
    return o[...,0] if one else o
base=read(f'c/d{n}.png'); land=read(f's/z{n}.png'); out=np.zeros_like(base); t=np.zeros((H,W,1),f32); N=D.T_SIZE
g=np.minimum(np.arange(N),N-1-np.arange(N)).astype(f32); f1=np.clip((g-6)/76,0,1); f1=f1*f1*(3-2*f1); feather=np.outer(f1,f1)[...,None]+1e-5
have=0
for i,(x,y) in TILES.items():
    p=f's/k{n if i<16 else 1}_{i}.png'; p=p.replace('k1_','m1_') if os.path.exists('s/m1_15.png') else p
    if not os.path.exists(p): continue
    q=read(p); have+=1; b=base[y:y+N,x:x+N]
    q=q+(low(b,60)-low(q,60))*.75                 # the tiles agree on the colour of the whole
    out[y:y+N,x:x+N]+=q*feather; t[y:y+N,x:x+N]+=feather
def heal(a,at,axis):
    """A step of tone along one straight line: half of it to either side, fading out."""
    b=a if axis else a.transpose(1,0,2); w=b.shape[1]
    if not 20<at<w-20: return a
    d=np.median(b[:,at-9:at-2],1)-np.median(b[:,at+2:at+9],1); d=np.clip(nd.gaussian_filter1d(nd.median_filter(d,(41,1)),14,axis=0),-60,60); x=np.arange(w)-at
    f=np.where(x<0,-.5,.5)*np.exp(-np.abs(x)/70); near=np.abs(x)<300; b[:,near]+=d[:,None]*f[near][None,:,None]
    l,r=b[:,at-5].copy(),b[:,at+4].copy()
    for i in range(-4,4): m=(i+5)/9; b[:,at+i]=b[:,at+i]*.25+.75*(l*(1-m)+r*m)
    return a
if n==1 and not os.path.exists('s/m1_15.png'):
    out=out/np.maximum(t,1e-6)
    for v in sorted({x+N for x,_ in TILES.values()}): heal(out,v,1)
    for v in sorted({y+N for _,y in TILES.values()}): heal(out,v,0)
    out=out*t
k=np.clip(t/.25,0,1); full=np.where(t>0,out/np.maximum(t,1e-6),base)*k+base*(1-k)
Image.fromarray(full.clip(0,255).astype('uint8')).save(f's/tam{n}.png')
# reveal: every painted thing owns the texels around it; the bare land borrows grass from beside it
its=[(D.pic(q),q) for q in D.G if q[3]<=D.LAST]; own=np.zeros((H//8,W//8),'uint8'); hole=np.zeros((H,W),bool)
for (s,x,y,f,w),q in sorted(its,key=lambda p:p[1][2]):
    m=Image.new('L',(W//8,H//8)); a=s.getchannel('A').resize((max(1,s.width//8),max(1,s.height//8))); m.paste(a,(round((x-s.width/2)/8),round((y-s.height+f)/8)))
    sh=np.zeros((H//8,W//8),bool); yy,xx=np.ogrid[:H//8,:W//8]; r=w*S*.5/8; sh=((xx-x/8-r*.25)/(r*1.15))**2+((yy-y/8)/(r*.5))**2<1
    k=nd.binary_dilation((np.asarray(m)>60),iterations=2)|sh; own[k]=q[3]
hole=np.asarray(Image.fromarray(((own>0)*255).astype('uint8')).resize((W,H),Image.BILINEAR))>20
hole=nd.binary_dilation(hole,iterations=4)
# low tones from the painted ground around, brush strokes from the composed land
def fill(a,hole,s):
    w=(~hole).astype(f32)[...,None]; o=None
    for k in s:
        q=low(a*w,k)/np.maximum(low(w,k),1e-4); v=np.clip(low(w,k)*6,0,1); o=q if o is None else o*(1-v)+q*v
    return o
soft=nd.gaussian_filter(hole.astype(f32),3)[...,None]
# how the painter's colours differ from the draft around the house, carried over into the gap
bare=full*(1-soft)+(land+fill(full-land,hole,(90,40,18)))*soft
Image.fromarray(bare.clip(0,255).astype('uint8')).save(f's/bos{n}.png'); 
if '--yaz' in sys.argv:
    Image.open(f's/tam{n}.png').save(A+f'city_ground_{n}.webp',quality=90,method=4); Image.open(f's/bos{n}.png').save(A+f'city_bare_{n}.webp',quality=86,method=4); Image.fromarray(own).save(A+f'city_reveal_{n}.png')
print(n,'tiles',have,'things',len(its))
