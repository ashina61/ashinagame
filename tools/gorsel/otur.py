# Seats a building that has no ground of its own on the game's canvas: soft contact shadow, a few
# tufts of grass and worn earth at its feet; the yard itself is the painted ground of the town.
# python otur.py <in dir> <level> <id>...  ->  c/st/<id>_lvl<level>.png
import sys,os,random,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['.','v32']
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
WIDE=dict(palace=292,hafiyehane=214,kahve_degirmeni=262,haritahane=236,cami=316,tophane=300,cinihane=316,korsan_kalesi=300,hamam=300,kilerhane=316,baruthane=322,sancakbeyi_konagi=300,nakkashane=310,medrese=310,ambar=300,mimar_odasi=322,kahvehane=326,neccarhane=322)
WISP={}   # boxes of painted smoke to wipe, per building
def cut(f,wisp=()):
    """The backdrop is one flat pink; it goes, with the shadow lying on it, by its hue."""
    a=np.asarray(Image.open(f).convert('RGB')).astype(float); c0=np.median(np.r_[a[:4].reshape(-1,3),a[-4:].reshape(-1,3),a[:,:4].reshape(-1,3),a[:,-4:].reshape(-1,3)],0)
    
    for x0,y0,x1,y1 in wisp: a[y0:y1,x0:x1]=c0
    m=a.max(2); hue=a/np.maximum(a.sum(2,keepdims=True),1); h0=c0/c0.sum(); d=np.sqrt(((hue-h0)**2).sum(2))
    # unmix: a = k*c0 + (1-k)*thing, thing without any pink of its own: G tells how much is backdrop
    p=np.clip(1-(d-.05)/.16,0,1)*np.clip((m-24)/24,0,1)
    L,n=nd.label(p>.5); sz=np.bincount(L.ravel()); e=np.unique(np.r_[L[0],L[-1],L[:,0],L[:,-1]]); mean=nd.mean(p,L,range(n+1)) if n else []
    bg=np.isin(L,[i for i in range(1,n+1) if i in e or (sz[i]>14 and mean[i]>.75)])
    # light falling on the backdrop: everything smooth and rosy that is joined to the frame
    b=nd.gaussian_filter(a,(1,1,0)); gr=np.sqrt(sum(nd.sobel(b[...,i],0)**2+nd.sobel(b[...,i],1)**2 for i in range(3)))/8
    fl=((gr<4.5)&(a[...,0]>a[...,1]+30)&(a[...,2]>a[...,1]*.62))|bg; F,k=nd.label(fl); e=np.unique(np.r_[F[0],F[-1],F[:,0],F[:,-1]]); bg2=np.isin(F,e[e>0]); p=np.where(nd.binary_dilation(bg2,iterations=2)&~bg,np.maximum(p,np.where(bg2,1,p)),p); bg=bg|bg2
    near=nd.binary_dilation(bg,iterations=2); al=np.where(near,1-p,1.); al[bg&(p>.8)]=0; al=nd.gaussian_filter(al,.55); al=np.clip((al-.3)/.55,0,1)
    rim=nd.binary_dilation(bg,iterations=5); q=np.clip(1-(d-.05)/.45,0,1)*rim; g=a.mean(2)*.8
    for i in range(3): a[...,i]=np.where(rim,a[...,i]*(1-q)+np.array([1.05,.95,.8])[i]*g*q,a[...,i])
    # smoke and firelight painted over the backdrop: grey again, thinner where it was pink
    R,G,B=a[...,0],a[...,1],a[...,2]; t=np.clip((np.minimum(R,B)-G*1.12)/np.maximum(m,1)*2.2,0,1)*(R>=B)*(B>R*.45)*(m>120); v=G+(m-G)*.35
    for i in range(3): a[...,i]=a[...,i]*(1-t)+np.array([1.04,.94,.8])[i]*v*t
    top=np.arange(a.shape[0])[:,None]<np.nonzero(al.max(1)>.5)[0][0]+a.shape[0]*.2; al=np.where(top,al*(1-np.clip(t*1.25,0,1)),al)
    M,c=nd.label(al>.4); s=nd.sum(al,M,range(1,c+1)); al*=nd.binary_dilation(np.isin(M,[i+1 for i in range(c) if s[i]>max(60,s.max()*.004)]),iterations=2)
    im=Image.fromarray(np.dstack([a,al*255]).clip(0,255).astype('uint8'),'RGBA'); return im.crop(Image.fromarray(((al>.3)*255).astype('uint8')).getbbox())
def fit(im,top):
    """Largest size whose feet stay in the footprint: ellipse 356 x 178 round (256,372)."""
    for w in range(top,170,-4):
        t=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
        if t.height>392: continue
        y,x=np.nonzero(np.asarray(t)[...,3]>26); X=256-w/2+x
        for foot in range(80,24,-3):
            Y=372+foot-t.height+y
            if not (((X-256)**2+(2*np.maximum(0,Y-372))**2)>172**2).any(): return t,256-w//2,372+foot-t.height
def feet(al):
    """Where the picture touches the ground: the lowest texel of each column, if low enough."""
    h=al.shape[0]; o=np.zeros_like(al); on=al>110
    for x in np.nonzero(on.any(0))[0]:
        y=h-1-np.argmax(on[::-1,x]); o[y,x]=1
    return o
def ground(c,seed,tufts=True):
    a=np.asarray(c).astype(float); al=a[...,3]; H,W=al.shape; y=np.arange(H)[:,None]
    f=feet(al); low=f*(y>300)
    sil=nd.gaussian_filter(np.roll(nd.zoom(al/255,1,order=0),0),1)
    # contact: dark close to the feet; cast: falls to the lower right, light comes from the upper left
    touch=np.clip(nd.gaussian_filter(low,(4,7))*34,0,1)*.5
    body=nd.binary_fill_holes(al>110)*(y>318); cast=np.roll(nd.gaussian_filter(body.astype(float),(6,10)),(8,16),(0,1))*.42
    worn=np.clip(nd.gaussian_filter(low,(9,16))*70,0,1)*.0
    s=np.clip(np.maximum(touch,cast),0,.55)
    r=np.hypot((np.arange(W)[None]-256)/178,(y-372)/89); s*=np.clip((1.0-r)/.12,0,1)
    out=Image.fromarray(np.dstack([np.full((H,W),34.),np.full((H,W),28.),np.full((H,W),24.),s*255]).astype('uint8'),'RGBA'); out.alpha_composite(c)
    if tufts:
        R=random.Random(seed); d=ImageDraw.Draw(out,'RGBA'); ys,xs=np.nonzero(low); pts=list(zip(xs,ys)); R.shuffle(pts); used=[]
        for x,yy in pts:
            if len(used)>=17: break
            if any(abs(x-u)<11 for u,_ in used) or np.hypot((x-256)/168,(yy-372)/84)>1: continue
            used.append((x,yy))
            for k in range(R.randint(5,9)):
                dx=R.uniform(-8,8); hh=R.uniform(5,12); lean=dx*.45+R.uniform(-2,2); g=R.uniform(-16,16)
                d.polygon([(x+dx-1.4,yy+3),(x+dx+1.4,yy+3),(x+dx+lean,yy+3-hh)],fill=(int(94+g),int(126+g),int(50+g*.5),235))
    return out
def tone(im):
    """The light and the paint of the town's ground: warm, no neon, no ink black, no paper white."""
    a=np.asarray(im).astype(float); c,al=a[...,:3],a[...,3:]; on=al[...,0]>128
    mx,mn=c.max(2),c.min(2); sat=((mx-mn)/np.maximum(mx,1))[on].mean(); k=np.clip(.40/max(sat,.01),.66,.93)
    g=(c*[.3,.55,.15]).sum(2,keepdims=True); c=g+(c-g)*k
    c=26+c*(236-26)/255                                   # lifted blacks, softened whites
    lum=g/255; c=c*(np.array([1.045,1.0,.90])*lum+np.array([.99,.98,.97])*(1-lum))   # sun on the light side, air in the shade
    return Image.fromarray(np.dstack([c,al]).clip(0,255).astype('uint8'),'RGBA')
def root(c,seed):
    """Feet sink into the yard: the lowest texels thin out unevenly, so no slab keeps a ruler-straight edge."""
    a=np.asarray(c).astype(float); al=a[...,3]; H,W=al.shape; f=feet(al)*(np.arange(H)[:,None]>300)
    d=nd.distance_transform_edt(f==0) if f.any() else np.full((H,W),99.); r=np.random.default_rng(seed)
    n=nd.gaussian_filter(r.standard_normal((H,W)),5); n/=n.std(); m=nd.gaussian_filter(r.standard_normal((H,W)),1.6); m/=m.std()
    reach=np.clip(8+4*n+1.5*m,2,17); a[...,3]=al*np.clip(.12+.88*d/reach,0,1); return Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
if __name__=='__main__':
    src,l=sys.argv[1:3]; os.makedirs('c/st',exist_ok=True)
    for n in sys.argv[3:]:
        im=cut(f'{src}/{n}.png',WISP.get(n,()) if l=='1' else ()); im=tone(im)
        if n in('tersane','iskele'):
            w=344; t=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS); c=Image.new('RGBA',(512,664)); c.alpha_composite(t,(256-w//2,max(0,560-t.height)))
        else:
            q=fit(im,WIDE.get(n,336)); 
            if q is None: print('SIGMADI',n); continue
            t,x,yy=q; c=Image.new('RGBA',(512,512)); c.alpha_composite(t,(x,yy)); c=ground(root(c,len(n)*7+int(l)),len(n)*7+int(l),n!='surlar')
        c.save(f'c/st/{n}_lvl{l}.png'); print(n,l,t.size)
