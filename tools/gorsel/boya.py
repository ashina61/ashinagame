# Joins the hand-painted ground (s/zb<n>.png, small) with the composed one (s/z<n>.png, large):
# forms and light of the painting, fine grain and even colours of the plan. python boya.py <stage> [painted stage]
import numpy as np,sys,os
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..')
from PIL import Image
from scipy import ndimage as nd
W,H=1792,3968; n=sys.argv[1]; m=sys.argv[2] if len(sys.argv)>2 else n
F=lambda im:np.asarray(im.convert('RGB').resize((W,H),Image.LANCZOS)).astype(np.float32)
g=lambda a,s:np.stack([nd.gaussian_filter(a[...,i],s) for i in range(3)],-1)
def wide(a,s):   # very soft blur, done small
    q=Image.fromarray(a.clip(0,255).astype('uint8')).resize((W//16,H//16),Image.BOX); q=g(np.asarray(q).astype(np.float32),s/16)
    return np.asarray(Image.fromarray(q.clip(0,255).astype('uint8')).resize((W,H),Image.BICUBIC)).astype(np.float32)
p=F(Image.open(f's/zb{m}.png')); z=F(Image.open(f's/z{n}.png'))
# even light: the painter's sun flare and colour cast go, half way to the plan
lp,lz=wide(p,210),wide(z,210); p=p*(1+.75*(lz/np.maximum(lp,20)-1))
if n=='1': m0=p.mean((0,1)); p=(p-m0)*1.18+m0; gr=p.mean(2,keepdims=True); p=gr+(p-gr)*1.15   # the first painting is hazy
if n=='4': p=255*(p/255).clip(0,1)**1.12            # and the last one glaring
p=p+(p-g(p,2.2))*.9                                   # crisp edges after enlarging
z1=g(z,1.0); fine=(z-g(z,3.5)); p=p+fine*{'1':.5,'2':.4,'3':.15,'4':.4}[n]          # grain
# old stone: warm, joints not darker than those of the buildings' own yards
q=g(p,4); mx,mn=q.max(2),q.min(2); st=nd.gaussian_filter((((mx-mn)/np.maximum(mx,1)<.27)&(mx>120)).astype(np.float32),5)[...,None]
st=np.clip(st*1.4-.2,0,1)*(np.arange(H)[:,None,None]<.72*H); soft=g(p,9); p=p*(1-st)+((soft+(p-soft)*.5)*np.array([1.02,1.0,.94],np.float32))*st
y=np.arange(H)[:,None,None]/H
sea=np.clip((z[...,2:]-z[...,:1]-25)/40,0,1); sea=nd.gaussian_filter(sea[...,0],5)[...,None]*np.clip((y-.74)/.02,0,1)
isle=1-np.clip(nd.gaussian_filter((np.abs(y[...,0]-.835)<.045)*1.*(np.abs(np.arange(W)[None]/W-.8)<.16),30),0,1)[...,None]
p=p*(1-sea*isle*.55)+z*sea*isle*.55
Image.fromarray(p.clip(0,255).astype('uint8')).save(f's/zs{n}.png'); print('ok',n)
