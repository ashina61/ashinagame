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
    k=.03 if i>=16 and n>1 else 1                 # the woods behind come from the first stage, and give way to this stage's own wall
    out[y:y+N,x:x+N]+=q*feather*k; t[y:y+N,x:x+N]+=feather*k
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
k=np.clip(t/(.0075 if n>1 else .25),0,1); full=np.where(t>0,out/np.maximum(t,1e-6),base)*k+base*(1-k)
# what the brush misread comes back from the draft, in the brush's own tone: vegetable rows, small monuments
import plan as P
_y,_x=np.ogrid[:H,:W]
def back(m,s):
    global full
    m=nd.gaussian_filter(m.astype(f32),s); ys,xs=np.nonzero(m>.01)
    if len(ys)==0: return
    a,b,c,d=max(0,ys.min()-90),ys.max()+90,max(0,xs.min()-90),xs.max()+90; q=full[a:b,c:d]; e=base[a:b,c:d]; full[a:b,c:d]=q*(1-m[a:b,c:d,None])+(e+low(q-e,34)*.6)*m[a:b,c:d,None]
for cx,cy,rx,ry in P.GARDENS: back(((_x-cx*S-W/2)/(rx*S*1.06))**2+((_y-cy*S-H/2)/(ry*S*1.06))**2<1,5)
# all empty plots are whole: lawn that crept into a yard is trodden earth again
R_=np.random.default_rng(3)
for cx,cy in P.LAND.values():
    X0,Y0=cx*S+W/2,(cy+4)*S+H/2; a,b,c,d=int(Y0-80*S),int(Y0+80*S),int(X0-140*S),int(X0+140*S); a,c=max(a,0),max(c,0); d=min(d,W); q=full[a:b,c:d]
    r=np.sqrt(((_x[:,c:d]-X0)/(116*S))**2+((_y[a:b]-Y0)/(60*S))**2); gr=nd.gaussian_filter((q[...,1]>q[...,0]*1.0).astype(f32),2.2); inn=np.clip((.95-r)/.05,0,1)
    m=np.clip(nd.gaussian_filter(np.clip(gr*2.2,0,1)*(r<1),3)*1.5,0,1)*inn; w_=((r<.95)&(nd.binary_dilation(gr>.2,iterations=5)==0)).astype(f32)[...,None]
    if m.max()<.3 or w_.sum()<900: continue
    e=low(q*w_,24)/np.maximum(low(w_,24),1e-3); v=np.clip(low(w_,24)*8,0,1); e=e*v+(q*w_).sum((0,1))/w_.sum()*(1-v); g_=nd.gaussian_filter(R_.standard_normal(r.shape),1.1); e=e+(g_/g_.std()*4.5)[...,None]; full[a:b,c:d]=q*(1-m[...,None])+e*m[...,None]
for q in D.G:
    if q[3]<=D.LAST and q[0]=='sus':
        s_,x,y,f,w=D.pic(q); m=np.zeros((H,W),bool); al=np.asarray(s_.getchannel('A'))>60; y0,x0=round(y-s_.height+f),x-s_.width//2; yy=slice(max(0,y0),min(H,y0+al.shape[0])); xx=slice(max(0,x0),min(W,x0+al.shape[1])); m[yy,xx]=al[yy.start-y0:yy.stop-y0,xx.start-x0:xx.stop-x0]; back(nd.binary_dilation(m,iterations=2),1.2)
if n>1:                                          # the top of the back wall lies on the edge of the painted tiles: the draft's battlements finish it
    a,b=660,790; e=base[a:b]; q=full[a:b]; m=nd.binary_opening((e[...,0]>e[...,1]*1.0)&(e[...,2]>e[...,1]*.62),iterations=2); l,c=nd.label(m); z=nd.sum(m,l,range(1,c+1)); m=np.isin(l,[i+1 for i,v in enumerate(z) if v>3000]); m[:,:300]=m[:,2200:]=False
    y=np.arange(a,b)[:,None]; k=(y>745)&(y<775)&m; w=nd.gaussian_filter(nd.binary_dilation(m,iterations=1).astype(f32),.9)*np.clip((752-y)/22,0,1); full[a:b]=q*(1-w[...,None])+(e+np.median((q-e)[k],0))*w[...,None]
# slips of the brush, found by eye: taken again from the draft ('d'), from the empty land ('z') or from the paint beside it (a step in x)
FIX={2:[('d',1852,2169,100,88),(150,1884,2316,52,40),('d',999,2344,58,84),(24,995,2278,13,38)],
     3:[('d',2011,2166,50,66),('d',1042,1085,54,68),('d',1240,2437,46,56),('d',1240,2656,40,44)],
     4:[(30,1544,1692,12,14),('d',1125,2556,58,74),(20,1123,2494,10,16)]}.get(n,[])
for src,cx,cy,rx,ry in FIX:
    e=np.roll(full,-src,1) if isinstance(src,int) else base if src=='d' else land
    r=np.sqrt(((_x-cx)/rx)**2+((_y-cy)/ry)**2); ring=(r>1.05)&(r<1.35); m=nd.gaussian_filter((r<1).astype(f32),4)[...,None]
    full=full*(1-m)+(e+np.median((full-e)[ring],0))*m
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
