import sys; sys.path.insert(0,'.')
from cut import *
import numpy as np
from PIL import Image, ImageFilter
try: from scipy import ndimage as nd
except ImportError: nd=None
import os
D='/home/user/ashinagame/assets/map/dunya/'; os.makedirs(D,exist_ok=True)
ss=lambda x,a,b:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def flood(m):  # region of m touching the border
    lab,n=nd.label(m); e=np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]); return np.isin(lab,e[e>0])
def island(n,w,lo=74,hi=135,R=26):
    im=Image.open(f'w/{n}.png').convert('RGB'); a=np.asarray(im).astype(float); H,W=a.shape[:2]
    y,x=np.mgrid[0:H,0:W]; r=np.hypot((x-W/2)/(W*.44),(y-H/2)/(H*.46))
    g=nd.gaussian_filter(a[...,1],2); base=ss(g,lo,hi)
    m=np.pad((base>.55)&(r<.93),90)
    lab,k=nd.label(m); m=lab==1+np.argmax(nd.sum(m,lab,range(1,k+1)))
    disk=np.hypot(*np.mgrid[-R:R+1,-R:R+1])<=R
    if R>=70:
        from scipy.spatial import ConvexHull; from PIL import ImageDraw
        q=np.argwhere(m)[:,::-1]; q=q[ConvexHull(q).vertices]; h=Image.new('L',m.shape[::-1]); ImageDraw.Draw(h).polygon([tuple(map(int,t)) for t in q],fill=1); m=np.asarray(h)>0; disk=disk[:3,:3]|True
    inside=nd.binary_fill_holes(nd.binary_closing(m,disk))[90:-90,90:-90]; base=base*nd.gaussian_filter(nd.binary_dilation(inside,iterations=14).astype(float),5)
    al=np.maximum(base,nd.gaussian_filter(inside.astype(float),1.2))*(1-ss(r,.85,1.0))
    ys,xs=np.where(al>.03); o=np.dstack([a,al*255]).round().astype('uint8')
    o=Image.fromarray(o,'RGBA').crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1)); o=o.resize((w,round(o.height*w/o.width)),Image.LANCZOS)
    o.save(D+n+'.webp',quality=90); print(n,o.size)
def ship(f):
    im=cut(f); a=np.asarray(im).astype(float); R,G,B=a[...,0],a[...,1],a[...,2]
    pink=ss((np.minimum(R,B)-G)/np.maximum(R,1),.22,.42)*(B>70); a[...,3]*=1-pink; a[...,2]=np.minimum(B,np.maximum(G*1.05,B*(1-pink)))
    return Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
if __name__=='__main__':
    for n in sys.argv[1:] or ['mermer_a','mermer_b','kahve_a','kahve_b','cini_a','cini_b','guherchile_a','guherchile_b']: island(n,560)
    if len(sys.argv)<2:
        island('kayalik',320,R=50); island('guherchile_b',560,62,112,55); island('kahve_b',560,62,112,70)
        for n in ['gemi','gemi_savas']:
            im=ship(f'w/{n}.png'); im.thumbnail((260,260),Image.LANCZOS); im.save(D+n+'.webp',quality=92); print(n,im.size)
        a=np.asarray(Image.open('w/bulut.png').convert('RGB')).astype(float); l=a.max(2); al=ss(l,8,190); al=nd.gaussian_filter(al,14)*ss(nd.gaussian_filter(al,30),.12,.95)*.95
        q=nd.gaussian_filter(l,2); q=np.clip((q-150)/90,0,1)[...,None]; col=np.array([168,196,214.])*(1-q)+np.array([255,253,246.])*q
        o=np.dstack([col,al*255]).astype('uint8'); im=Image.fromarray(o,'RGBA'); im=im.crop(im.getchannel('A').getbbox()); im.thumbnail((512,512)); im.save(D+'bulut.webp',quality=88)
        a=np.asarray(Image.open('w/yunus.png').convert('RGB')).astype(float); mx=a.max(2);mn=a.min(2); sat=(mx-mn)/(mx+1)
        al=nd.gaussian_filter((1-ss(sat,.35,.6))*ss(mx,45,75),1); lab,n=nd.label(al>.3); sz=nd.sum(np.ones_like(al),lab,range(n+1)); al*=nd.gaussian_filter((np.isin(lab,np.where(sz>120)[0])&(lab>0)).astype(float),1.5)
        H,W=al.shape; y,x=np.mgrid[0:H,0:W]; al*=1-ss(np.hypot((x-W/2)/(W*.42),(y-H*.52)/(H*.42)),.85,1)
        im=Image.fromarray(np.dstack([a,np.clip(al,0,1)*255]).astype('uint8'),'RGBA'); im=im.crop(im.getchannel('A').getbbox()); im.thumbnail((260,260),Image.LANCZOS); im.save(D+'yunus.webp',quality=90)
        a=np.asarray(Image.open('w/deniz.png').convert('RGB')).astype(float); a=a-nd.gaussian_filter(a,(90,90,0),mode='wrap')+a.mean((0,1))
        N=640;B=128
        def wrap(a):
            o=a[:N].copy(); t=ss(np.arange(B)/B,0,1)[:,None,None]; o[:B]=a[:B]*t+a[N:N+B]*(1-t); return o
        a=wrap(a); a=wrap(a.transpose(1,0,2)).transpose(1,0,2); Image.fromarray(np.clip(a,0,255).astype('uint8')).resize((512,512),Image.LANCZOS).save(D+'deniz.webp',quality=88)
    import glob
    o=Image.new('RGB',(1600,1000),(16,62,78))
    for i,f in enumerate(sorted(glob.glob(D+'*.webp'))):
        im=Image.open(f).convert('RGBA'); im.thumbnail((310,310)); o.paste(im,(i%5*320,i//5*330),im)
    o.save('cmp.png')
