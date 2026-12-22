# Cuts the redrawn buildings (c/<id>.png) and seats them on 512x512 canvases:
# feet inside the ground oval of the game (centre 256,372 — 360 wide, half as high).
import numpy as np,glob,os,sys
from PIL import Image
from scipy import ndimage as nd
D='/home/user/ashinagame/assets/buildings/'
def key(f):
    a=np.asarray(Image.open(f).convert('RGB')).astype(float); R,G,B=a[...,0],a[...,1],a[...,2]
    k=(np.minimum(R,B)-G)/np.maximum(np.maximum(R,B),1); p=np.clip((k-.2)/.3,0,1)*(np.minimum(R,B)>50)
    lab,n=nd.label(p>.35); e=np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]); sz=np.bincount(lab.ravel())
    bg=np.isin(lab,[i for i in range(1,n+1) if i in e or sz[i]>60])
    near=nd.binary_dilation(bg,iterations=2); al=nd.gaussian_filter(np.where(near,1-p,1.),.6); al[bg&(p>.9)]=0
    L,c=nd.label(al>.4); al*=nd.binary_dilation(L==1+np.argmax(nd.sum(al,L,range(1,c+1))),iterations=2)
    rim=nd.binary_dilation(bg,iterations=6)&(np.minimum(R,B)>G)
    a[...,2]=np.where(rim,np.minimum(B,G*1.05),B); a[...,0]=np.where(rim&(B>G*1.15),np.minimum(R,np.maximum(G*1.2,a[...,2])),R)
    # magenta that leaked into dark leaves and gaps
    R,G,B=a[...,0],a[...,1],a[...,2]; leak=(np.minimum(R,B)>G*1.18)&(np.maximum(R,B)<150)
    a[...,0]=np.where(leak,G*.95,R); a[...,2]=np.where(leak,G*.7,B)
    im=Image.fromarray(np.dstack([a,al*255]).clip(0,255).astype('uint8'),'RGBA'); return im.crop(Image.fromarray(((al>.3)*255).astype('uint8')).getbbox())
SMALL={'fisekhane':322,'hafiyehane':300,'karaborsa':270}   # tall ones would hide the plot behind
def seat(im,top=354):
    # biggest size whose pixels below the centre line stay in the oval
    for w in range(top,238,-4):
        t=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
        if t.height>400: continue
        al=np.asarray(t)[...,3]>26; y,x=np.nonzero(al)
        for foot in range(80,20,-3):
            Y=372+foot-t.height+y; X=256-w/2+x
            if not (((X-256)**2+(2*np.maximum(0,Y-372))**2)>178**2).any():
                c=Image.new('RGBA',(512,512)); c.alpha_composite(t,(256-w//2,372+foot-t.height)); return c,w,foot
    return None,0,0
if __name__=='__main__':
    for n in sys.argv[1:] or [os.path.basename(f)[:-4] for f in sorted(glob.glob('c/ref/*.png')) if '/z_' not in f]:
        if not os.path.exists(f'c/{n}.png'): continue
        c,w,f=seat(key(f'c/{n}.png'),SMALL.get(n,354)); print(n,w,f)
        if n in ('tophane','baruthane','fisekhane'):   # smoke picks up the pink background
            q=np.asarray(c).astype(float); R,G,B=q[...,0],q[...,1],q[...,2]; m=(np.minimum(R,B)>G+4)&(R>120)&(np.arange(512)[:,None]<200)
            for i in range(3): q[...,i]=np.where(m,G*.5+R*.3+20,q[...,i])
            c=Image.fromarray(q.clip(0,255).astype('uint8'),'RGBA')
        if c: os.makedirs('c/out',exist_ok=True); c.save(f'c/out/{n}.png',optimize=True)
