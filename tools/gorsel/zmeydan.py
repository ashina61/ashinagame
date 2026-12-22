# Lays the plaza with the Divan (c/meydan11.png) back into the empty city ground.
import numpy as np
from PIL import Image
from scipy import ndimage as nd
z=np.asarray(Image.open('c/zemin_bos.png').convert('RGB')).astype(float)
X,Y,W,H=827,130,800,700
m=np.asarray(Image.open('c/meydan11.png').convert('RGB').resize((W,H),Image.LANCZOS)).astype(float); b=z[Y:Y+H,X:X+W]
y,x=np.mgrid[0:H,0:W]; r=np.hypot((x-400)/375,(y-395)/232)      # the ring road
w=1-np.clip((r-.93)/.12,0,1); tower=(x>470)&(x<620)&(y<300)&(y>60)
w=np.maximum(w,nd.gaussian_filter(tower.astype(float),4)*0)
g=lambda a:nd.gaussian_filter(a,(45,45,0)); ring=((r>.95)&(r<1.25)).astype(float)
d=(((b-m)*ring[...,None]).sum((0,1))/ring.sum()); print('tone',d); l=m.mean(2,keepdims=True); m=l+(m-l)*1.14; m=(m-118)*1.1+124+d*.35
# the tower rises above the ring road: keep whatever differs there from the lawn
t=np.abs(m-b).max(2); box=(x>455)&(x<600)&(y>60)&(y<330); M=nd.binary_closing(box&(t>38),iterations=3); L,n=nd.label(M)
if n: M=L==1+np.argmax(nd.sum(M,L,range(1,n+1)))
M=nd.binary_fill_holes(M); w=np.maximum(w,nd.gaussian_filter(M.astype(float),1.2))[...,None]
z[Y:Y+H,X:X+W]=b*(1-w)+m*w
im=Image.fromarray(z.clip(0,255).astype('uint8')); im.save('/home/user/ashinagame/assets/map/city_ground_ottoman.webp',quality=88,method=6); im.crop((600,60,1860,930)).save('cmp.png')
