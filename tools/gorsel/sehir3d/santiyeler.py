# The pictures of a building site and its workers into the game.  v/bin/python v40/santiyeler.py <game folder>
import sys,os,numpy as np
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); G=sys.argv[1]; os.makedirs(G+'/assets/map/santiye',exist_ok=True)
for n in('temel','duvar','iskele','temel_l','duvar_l','iskele_l'):
    a=np.asarray(Image.open(f'r/santiye/{n}.png').convert('RGBA')).astype(np.float32); h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]
    e=np.minimum(np.minimum(x,w-1-x),np.minimum(y,h-1-y))/(w*.07); a[...,3]=np.where(a[...,3]<200,a[...,3]*np.clip(e,0,1),a[...,3]); a[a[...,3]<6]=0
    Image.fromarray(a.clip(0,255).astype('uint8')).save(f'{G}/assets/map/santiye/{n}.webp',quality=92,method=6)
Image.open('r/isci/isci.png').convert('RGBA').save(G+'/assets/map/halk/isci.webp',quality=94,method=6)
