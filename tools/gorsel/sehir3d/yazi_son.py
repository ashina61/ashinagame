# Outline, body and shadow for the cast letters. v/bin/python v40/yazi_son.py <letters.png> <out.webp> [width]
import sys,numpy as np
from PIL import Image; from scipy import ndimage as nd
a=np.asarray(Image.open(sys.argv[1]).convert('RGBA')).astype(np.float32)/255; h,w=a.shape[:2]; pad=round(w*.03); a=np.pad(a,((pad,pad*2),(pad,pad),(0,0))); h,w=a.shape[:2]; al=a[...,3]; u=w/1600
D=nd.distance_transform_edt(al<.5); soft=lambda r:np.clip(r-D+.5,0,1); y=np.mgrid[0:h,0:w][0]/h
def over(b,c,m): m=m[...,None]; A=b[...,3:]*(1-m)+m; return np.dstack([(b[...,:3]*b[...,3:]*(1-m)+np.array(c)*m)/np.maximum(A,1e-4),A])
L=a[...,:3]@np.array([.3,.55,.15]); q=np.percentile(L[al>.9],[3,97]); L=np.clip((L-q[0])/(q[1]-q[0]),0,1.15); L=L*.72+np.interp(y,[.38,.92],[.40,.06])*1.0      # a richer gold: bright above, deep below
R_=((0,(70,24,6)),(.22,(150,72,16)),(.45,(226,142,38)),(.66,(250,200,92)),(.85,(255,236,170)),(1.1,(255,252,232))); a[...,:3]=np.dstack([np.interp(L,[k for k,_ in R_],[v[c]/255 for _,v in R_]) for c in range(3)])
o=np.zeros_like(a); full=soft(19*u); body=full.copy()
for k in range(1,round(17*u)): body=np.maximum(body,nd.shift(full,(k,0),order=0))
o=over(o,(.02,.01,.03),np.clip(nd.gaussian_filter(nd.shift(body,(14*u,0),order=1),16*u)*.75,0,1)); o=over(o,(.16,.02,.03),body); o=over(o,(.93,.66,.27),full); red=soft(14*u); g=np.dstack([np.interp(y,[.2,.8],c) for c in((.62,.36),(.07,.03),(.08,.05))])
m=red[...,None]; A=o[...,3:]*(1-m)+m; o=np.dstack([(o[...,:3]*o[...,3:]*(1-m)+g*m)/np.maximum(A,1e-4),A]); o=over(o,(.10,.012,.02),soft(4*u)*.9)
m=al[...,None]; A=o[...,3:]*(1-m)+m; o=np.dstack([(o[...,:3]*o[...,3:]*(1-m)+a[...,:3]*m)/np.maximum(A,1e-4),A]); im=Image.fromarray((o.clip(0,1)*255).astype('uint8')); im=im.crop(im.getbbox()); W=int(sys.argv[3]) if len(sys.argv)>3 else im.width; im=im.resize((W,round(W*im.height/im.width)),Image.LANCZOS); im.save(sys.argv[2],quality=93); print(im.size)
