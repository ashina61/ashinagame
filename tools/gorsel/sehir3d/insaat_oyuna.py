# The half built houses into the game.  v/bin/python v40/insaat_oyuna.py <game folder>
import sys,os,numpy as np
from PIL import Image
from multiprocessing import Pool
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); G=sys.argv[1]+'/assets/map/insaat'; os.makedirs(G+'/liman',exist_ok=True)
IMPORT='[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.7\nmipmaps/generate=true\nprocess/fix_alpha_border=true\n'
def one(j):
    a=np.asarray(Image.open(j[0]).convert('RGBA')).astype(np.float32); h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]
    e=np.minimum(np.minimum(x,w-1-x),np.minimum(y,h-1-y))/(w*.05); a[...,3]=np.where(a[...,3]<200,a[...,3]*np.clip(e,0,1),a[...,3]); a[a[...,3]<6]=0
    A=a[...,3]; a[...,3]=np.where(A>240,255,np.round(A/8)*8); a[a[...,3]<8]=0      # the grain of soft shadows is what fills the file: 24 MB became 9
    Image.fromarray(a.clip(0,255).astype('uint8')).save(j[1],quality=88,method=4)
    if not os.path.exists(j[1]+'.import'): open(j[1]+'.import','w').write(IMPORT)
if __name__=='__main__':
    J=[(f'r/insaat/{d}{f}',f'{G}/{d}{f[:-4]}.webp') for d in('','liman/') for f in sorted(os.listdir('r/insaat/'+d)) if f.endswith('.png')]
    with Pool(4) as p: p.map(one,J)
    print(len(J),'pictures')
