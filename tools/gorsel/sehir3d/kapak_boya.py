# The rendered town (r/<in>.png, clear sky) and its distances -> the finished cover with evening sky, haze and light.
# v/bin/python v40/kapak_boya.py <town.png> <derin.png> <out.webp> [width] [height]
import sys,math,numpy as np
from PIL import Image; from scipy import ndimage as nd
a=np.asarray(Image.open(sys.argv[1]).convert('RGBA')).astype(np.float32)/255; h,w=a.shape[:2]; d=np.asarray(Image.open(sys.argv[2])).astype(np.float32); d=d[...,0] if d.ndim==3 else d
d=d/(65535. if d.max()>300 else 255.); d=np.asarray(Image.fromarray(d).resize((w,h),Image.BILINEAR)); al=a[...,3:]; rgb=a[...,:3]
y,x=np.mgrid[0:h,0:w].astype(np.float32); hz=float((al[...,0]>.5).argmax(0).mean())/h; Y=y/h; X=x/w
mix=lambda p,q,t:p*(1-t)+q*t; T=lambda *k:np.stack([np.interp(Y/hz,[q[0] for q in k],[q[1][c]/255 for q in k]) for c in range(3)],-1)
sky=T((0,(58,96,140)),(.35,(112,148,176)),(.62,(206,186,166)),(.85,(247,205,146)),(1.05,(255,214,150)))
r=np.random.default_rng(4); f=np.zeros((h,w),np.float32)
for s,k in((h/9,1.),(h/18,.55),(h/38,.3),(h/80,.16)): n=nd.gaussian_filter(r.standard_normal((h//4+1,w//4+1)).astype(np.float32),(s/11,s/2.6)); n/=n.std(); f+=np.asarray(Image.fromarray(n).resize((w,h),Image.BICUBIC))*k
f/=f.std(); c=np.clip((f-.15+.5*np.sin(Y/hz*5))*.55,0,1)*np.clip(1.25-Y/hz*.55,0,1); lit=np.clip(nd.shift(c,(-h/110,-w/60),order=1,mode='nearest')*-1+c+.45,0,1)
cloud=mix(np.array([.66,.60,.64]),np.array([1.,.90,.74]),lit[...,None]); sky=mix(sky,cloud,(c*.72)[...,None])
sun=np.exp(-(((X-.10)*w/h)**2+(Y-hz*.86)**2)/(.16**2)); sky=1-(1-sky)*(1-sun[...,None]*np.array([.95,.62,.34])*.50)
haze=mix(np.array([.60,.66,.76]),np.array([.99,.80,.58]),np.clip(1.15-X*1.1,0,1)[...,None]); dist=np.clip((d*900/10-0)/90,0,9); near,far=2.9*1.0,6.2
D=d*9000/1000; k=np.clip((D-near)/(far-near),0,1)**1.35*.66; k=k*(al[...,0]>0); town=mix(rgb,haze,k[...,None])
o=mix(sky,town,al); g=nd.gaussian_filter(np.clip(o-.72,0,1),(h/90,h/90,0)); o=o+g*.55                                   # light blooms a little
o=(o-.5)*1.07+.5; o=o*np.array([1.03,1.,.965]); vig=1-.20*np.clip((((X-.5)/.72)**2+((Y-.5)/.80)**2)-.35,0,1); o*=vig[...,None]
im=Image.fromarray((o.clip(0,1)*255).astype('uint8')); W=int(sys.argv[4]) if len(sys.argv)>4 else w; H=int(sys.argv[5]) if len(sys.argv)>5 else round(h*W/w); im.resize((W,H),Image.LANCZOS).save(sys.argv[3],quality=90)
print('horizon',hz,'distance',float(D[al[...,0]>.5].min()),float(D.max()))
