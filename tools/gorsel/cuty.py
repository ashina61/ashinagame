import sys; sys.path.insert(0,'.')
from cut import *
import glob,os
from scipy import ndimage as nd
def key(f):
    a=np.asarray(Image.open(f).convert('RGB')).astype(float); R,G,B=a[...,0],a[...,1],a[...,2]
    k=np.clip(((np.minimum(R,B)-G)/np.maximum(np.maximum(R,B),1)-.12)/.25,0,1)*(np.minimum(R,B)>45)
    al=nd.gaussian_filter(1-k,.7); lab,c=nd.label(al>.4); al*=nd.binary_dilation(lab==1+np.argmax(nd.sum(al,lab,range(1,c+1))),iterations=3)
    m=np.maximum(G*1.06,0); a[...,2]=np.where(k>0,np.minimum(B,m),B); a[...,0]=np.where(k>0,np.minimum(R,m*1.15),R)
    im=Image.fromarray(np.dstack([a,al*255]).clip(0,255).astype('uint8'),'RGBA'); return im.crop(Image.fromarray(((al>.3)*255).astype('uint8')).getbbox())
def soft(im):  # melts the lower rim into the grass
    a=np.asarray(im).astype(float); al=np.pad(a[...,3],1); d=nd.distance_transform_edt(al>90)[1:-1,1:-1]; H=al.shape[0]-2
    y=np.arange(H)[:,None]/H; low=np.clip((y-.5)*6,0,1); a[...,3]*=1-low*(1-np.clip((d-2)/16,0,1)); return Image.fromarray(a.astype('uint8'),'RGBA')
# the background is sometimes a darker magenta: shift it before cutting
for f in sorted(glob.glob('w/yer_*.png'))+(['w/bos_yer.png'] if os.path.exists('w/bos_yer.png') else []):
    n=os.path.basename(f)[:-4]; im=key(f) if n in ('yer_cini','yer_mermer','yer_guherchile') else cut(f); 
    if n=='yer_cini':
        a=np.asarray(im).astype(float); t=int(a.shape[0]*.275); g=a[:t,:,:3].mean(2,keepdims=True); a[:t,:,:3]=g*.5+110; a[:t,:,3]*=.55; im=Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
    w=230 if n=='bos_yer' else 420; im=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS); im=soft(im); im.save(f'/home/user/ashinagame/assets/map/{n}.webp',quality=90,method=6); print(n,im.size)
