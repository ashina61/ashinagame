# Where the roads of each island lie in its picture: a small grey map; the game paves them when the whole island is one alliance's.
# v/bin/python v40/tas_yol.py -> assets/map/kulliye/yol_<good>.png
import os,sys,re,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); from PIL import Image,ImageDraw,ImageFilter
src=open('v40/arazi.py').read(); src=src[:src.index("rd=Image.new('L'")]
for good in('mermer','kahve','cini','guherchile'):
    sys.argv=['v40/arazi.py',good]; G={'__file__':os.path.abspath('v40/arazi.py'),'__name__':'x'}; exec(src,G)
    d=np.load(f'r/ada/{good}.npz'); X,Q,Z=d['X'],d['Q'],d['Z']; st=float(X[0,1]-X[0,0]); hx,hq=-float(X[0,0]),-float(Q[0,0])
    zz=lambda x,q: float(Z[min(max(int((q+hq)/st),0),Z.shape[0]-1),min(max(int((x+hx)/st),0),Z.shape[1]-1)])
    im=Image.open(f'/home/user/ashinagame/assets/map/ada/{good}.webp').convert('RGB'); w,h=im.width//2,im.height//2; f=w/1600.
    m=Image.new('L',(w*2,h*2)); dr=ImageDraw.Draw(m)
    for p,wd in G['roads']:
        fine=[((a[0]*(1-t)+b[0]*t),(a[1]*(1-t)+b[1]*t)) for a,b in zip(p,p[1:]) for t in(0,.25,.5,.75)]+[p[-1]]
        dr.line([((x+800)*f*2,(q*G['K']-zz(x,q)*G['CE'])*f*2+h) for x,q in fine],fill=255,width=round(24*f*2),joint='curve')
    m=np.asarray(m.resize((w,h),Image.LANCZOS)).astype(float)/255
    a=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]
    tan=np.clip((r-g-14)/14,0,1)*np.clip((r-84)/30,0,1)          # trees and roofs that stand over the road stay
    roof=np.clip((r-b-100)/20,0,1); m*=np.clip(tan-roof,0,1)
    o=Image.fromarray((m*255).astype('uint8')).filter(ImageFilter.GaussianBlur(.8)); os.makedirs('/home/user/ashinagame/assets/map/kulliye',exist_ok=True); o.save(f'/home/user/ashinagame/assets/map/kulliye/yol_{good}.png',optimize=True); print(good,o.size,m.mean())
