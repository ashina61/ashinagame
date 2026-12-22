# The stone yard of every building breaks up at its edge and lets the town's own ground through.
# Works on copies in c/st0 so that it can be run again. python erit.py
import numpy as np,glob,os,shutil
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..')
from PIL import Image
from scipy import ndimage as nd
B='/home/user/ashinagame/assets/buildings/'; os.makedirs('c/st0',exist_ok=True)
for f in sorted(glob.glob(B+'*_lvl*.png')):
    n=os.path.basename(f); k=f'c/st0/{n}'
    if not os.path.exists(k): shutil.copy(f,k)
    if n.startswith(('surlar','tersane','iskele')): continue
    im=Image.open(k).convert('RGBA')
    if im.width!=512: print('?',n,im.size); continue
    a=np.asarray(im).astype(float); R,G,Bb,A=[a[...,i] for i in range(4)]; H,W=A.shape
    rng=np.random.default_rng(len(n)*7+ord(n[0])); no=nd.gaussian_filter(rng.normal(size=(H,W)),7); no/=no.std(); fi=nd.gaussian_filter(rng.normal(size=(H,W)),2.2); fi/=fi.std()
    mx,mn=a[...,:3].max(2),a[...,:3].min(2); sat=(mx-mn)/np.maximum(mx,1)
    stone=nd.gaussian_filter(((sat<.36)&(mx>105)).astype(float),3)>.55     # flagstones, not roofs, walls in shade or bushes
    d=nd.distance_transform_edt(np.pad(A>90,2))[2:-2,2:-2]; y=np.arange(H)[:,None]
    deep={'1':34,'6':24,'3':22}[n[-5]]; w=np.clip((d-3+no*6+fi*3)/deep,0,1); low=np.clip((y-318)/34,0,1)
    m=np.where(stone,1-(1-w)*low,1); m=nd.gaussian_filter(m,1.1); a[...,3]=A*m
    # joints between the outer stones carry the colour of the ground
    t=low*np.clip(1-w*.8,0,1)*stone; 
    for i,c in enumerate((214,186,140) if n[-5]=='1' else (206,192,164)): a[...,i]=a[...,i]*(1-t*.45)+c*(a[...,:3].mean(2)/205)*t*.45
    Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA').save(f,optimize=True)
