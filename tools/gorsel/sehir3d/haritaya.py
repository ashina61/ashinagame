# Island, world and model pictures into the game.  v/bin/python v40/haritaya.py <game folder> [ada] [dunya] [maket]
import sys,os,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..')
from PIL import Image; from scipy import ndimage as nd
G=sys.argv[1]+'/assets/map'; what=sys.argv[2:] or ['ada','dunya','maket']; GOODS=('mermer','kahve','cini','guherchile')
def cut(path,ships=0):
    """The open sea turns clear, so that the game's moving water runs up to the shallows."""
    a=np.asarray(Image.open(path).convert('RGB')).astype(np.float32); h,w=a.shape[:2]; e=max(4,w//60)
    deep=np.median(np.concatenate([a[:e].reshape(-1,3),a[-e:].reshape(-1,3)]),0); d=nd.gaussian_filter(np.abs(a-deep).max(-1),w/260); land=nd.binary_fill_holes(nd.gaussian_filter(np.abs(a-deep).max(-1),w/500)>62); n,k=nd.label(land); size=nd.sum(land,n,range(1,k+1)); land=np.isin(n,1+np.flatnonzero(size>h*w*.0007)) if ships else n==1+np.argmax(size)
    out=nd.distance_transform_edt(~land)/w; al=np.clip(1-out/(.105 if h<w else .125),0,1); al=al*al*(3-2*al)*(.62 if h<w else 1)          # the shallows follow the coast and melt into the moving sea
    al=np.maximum(al,nd.gaussian_filter(land.astype(np.float32),w/300)); y,x=np.mgrid[0:h,0:w]; edge=np.minimum(np.minimum(x,w-1-x),np.minimum(y,h-1-y))/(w*.05); al*=np.clip(edge,0,1)
    return np.dstack([a,al*255]).clip(0,255).astype('uint8'),deep
if 'ada' in what:
    os.makedirs(G+'/ada',exist_ok=True)
    for g in GOODS: a,deep=cut(f'r/adason/{g}.png'); Image.fromarray(a).save(f'{G}/ada/{g}.webp',quality=88,method=6); print(g,a.shape,deep)
if 'dunya' in what:
    for g in GOODS:
        for s in 'ab': a,deep=cut(f'r/adason/{g}_{s}.png'); im=Image.fromarray(a); im.resize((640,round(640*im.height/im.width)),Image.LANCZOS).save(f'{G}/dunya/{g}_{s}.webp',quality=90,method=6)
    a=np.asarray(Image.open('r/ada/deniz.png').convert('RGB')).astype(np.float32); n=min(a.shape[:2]); m=n//5; k=n-m; a=a[:n,:n]; a=a-np.dstack([nd.gaussian_filter(a[...,c],n/5) for c in range(3)])+a.mean((0,1)); t=(np.arange(m)/m)[:,None,None]
    b=a[:k].copy(); b[:m]=a[k:]*(1-t)+b[:m]*t; t=t.transpose(1,0,2); c=b[:,:k].copy(); c[:,:m]=b[:,k:]*(1-t)+c[:,:m]*t; Image.fromarray(c.clip(0,255).astype('uint8')).resize((512,512),Image.LANCZOS).save(G+'/dunya/deniz.webp',quality=90,method=6); print('sea',c.mean((0,1)))
if 'ozel' in what:
    for n,f,w in(('taht','mermer_t',960),('hisar_a','guherchile_h',640),('hisar_b','mermer_h',640),('karakol_a','mermer_k',420),('karakol_b','kahve_k',420)):
        a,deep=cut(f'r/adason/{f}.png',1); im=Image.fromarray(a); im.resize((w,round(w*im.height/im.width)),Image.LANCZOS).save(f'{G}/dunya/{n}.webp',quality=90,method=6)
    import json; D={n:json.load(open(f'r/adason/{f}_can.json')) for n,f in(('taht','mermer_t'),('hisar_a','guherchile_h'),('hisar_b','mermer_h'),('karakol_a','mermer_k'),('karakol_b','kahve_k'))}          # poles, batteries, drill grounds: scripts/world_fort.gd
    open(sys.argv[1]+'/data/adalar_can.json','w').write('{\n'+',\n'.join(f'  "{n}": '+json.dumps(v) for n,v in D.items())+'\n}\n')
if 'maket' in what:
    for f in sorted(os.listdir('r/maketson')):
        if not f.endswith('.png'): continue
        a=np.asarray(Image.open('r/maketson/'+f).convert('RGBA')).astype(np.float32); h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; e=np.minimum(np.minimum(x,w-1-x),np.minimum(y,h-1-y))/(w*.08); a[...,3]=np.where(a[...,3]<215,a[...,3]*np.clip(e,0,1),a[...,3]); a[a[...,3]<6]=0; n=f[:-4]
        if n in('gemi','gemi_savas'): a[...,3]=np.where(a[...,3]<200,0,a[...,3])
        im=Image.fromarray(a.clip(0,255).astype('uint8'))
        if n in('gemi','gemi_savas','kayalik'): im=im.crop(im.getbbox())
        im.save(f"{G}/{'dunya/' if n in('gemi','gemi_savas','kayalik') else ''}{n}.webp",quality=91,method=6)
