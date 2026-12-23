# Cuts the painted interface pieces from their magenta sheets.
import numpy as np
from PIL import Image
from scipy import ndimage as nd
def keyp(im):
    a=np.asarray(im.convert('RGB')).astype(float); R,G,B=a[...,0],a[...,1],a[...,2]
    k=np.where(R>B*1.02,(B-G)/np.maximum(R,1),0); p=np.clip((k-.10)/.22,0,1)
    L,n=nd.label(p>.3); sz=np.bincount(L.ravel()); e=np.unique(np.r_[L[0],L[-1],L[:,0],L[:,-1]])
    mp=nd.mean(p,L,range(n+1)); bg=np.isin(L,[i for i in range(1,n+1) if i in e or sz[i]>350 or (sz[i]>12 and mp[i]>.72 and a[...,0][L==i].mean()>150)]); near=nd.binary_dilation(bg,iterations=3)
    al=np.where(near,1-p,1.); al[nd.binary_erosion(bg,iterations=2)]=0
    rim=nd.binary_dilation(bg,iterations=5); a[...,2]=np.where(rim&(B>G),np.minimum(B,G*1.02+4),B); a[...,0]=np.where(rim&(R>G*2.2),np.maximum(G*1.4,R*.75),R)
    return Image.fromarray(np.dstack([a,nd.gaussian_filter(al,.6)*255]).clip(0,255).astype('uint8'),'RGBA')
def fit(im,size=192,pad=4,solid=40):
    al=np.asarray(im)[...,3]>solid; L,n=nd.label(nd.binary_dilation(al,iterations=3)); s=nd.sum(al,L,range(1,n+1)); keep=np.isin(L,[i+1 for i,v in enumerate(s) if v>s.max()*.02])
    q=np.asarray(im).copy(); q[...,3]=q[...,3]*keep; im=Image.fromarray(q); im=im.crop(Image.fromarray(((q[...,3]>solid)*255).astype('uint8')).getbbox())
    k=(size-2*pad)/max(im.size); im=im.resize((max(1,round(im.width*k)),max(1,round(im.height*k))),Image.LANCZOS)
    c=Image.new('RGBA',(size,size)); c.alpha_composite(im,((size-im.width)//2,(size-im.height)//2)); return c
def sheet(f,names,cols=3,rows=2):
    im=Image.open(f); w,h=im.width//cols,im.height//rows; o={}
    for i,n in enumerate(names):
        x,y=i%cols*w,i//cols*h; o[n]=fit(keyp(im.crop((x,y,x+w,y+h))))
    return o
