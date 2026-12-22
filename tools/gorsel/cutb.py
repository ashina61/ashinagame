# Cuts the redrawn buildings (c/<id>.png) and seats them on 512x512 canvases:
# feet inside the ground oval of the game (centre 256,372 — 360 wide, half as high).
import numpy as np,glob,os,sys
from PIL import Image
from scipy import ndimage as nd
D='/home/user/ashinagame/assets/buildings/'
def key(f):
    a=np.asarray(Image.open(f).convert('RGB')).astype(float); R,G,B=a[...,0],a[...,1],a[...,2]
    k=(np.minimum(R,B)-G)/np.maximum(np.maximum(R,B),1); p=np.clip((k-.2)/.3,0,1)*(np.minimum(R,B)>50)
    c0=np.median(np.r_[a[0],a[-1]],0)
    if c0[2]<200: h=a/np.maximum(a.sum(2,keepdims=True),1); p=1-np.clip((np.abs(h-c0/c0.sum()).max(2)-.05)/.06,0,1)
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
SMALL={'fisekhane':326,'kahve_degirmeni':330,'kilerhane':326,'palace':316,'tophane':326}   # tall ones would hide the plot behind
def seat(im,top=354):
    # biggest size whose pixels below the centre line stay in the oval
    for w in range(top,238,-4):
        t=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
        if t.height>400: continue
        al=np.asarray(t)[...,3]>26; y,x=np.nonzero(al)
        for foot in range(94,20,-3):
            Y=372+foot-t.height+y; X=256-w/2+x
            if not (((X-256)**2+(2*np.maximum(0,Y-372))**2)>178**2).any():
                c=Image.new('RGBA',(512,512)); c.alpha_composite(t,(256-w//2,372+foot-t.height)); return c,w,foot
    return None,0,0
FULL={'medrese':1,'palace':1,'divan':.95,'surlar':1,'bedesten':.9,'cami':.86,'hamam':.86,'karaborsa':.9,'kahvehane':.86}
def trim(im,keep):
    # the empty front of the courtyard goes, so the building stands in the middle of its plot
    if keep>=1: return im
    a=np.asarray(im).astype(float); H,W=a.shape[:2]; ry=W*.26; cy=H-ry; y,x=np.mgrid[0:H,0:W]
    front=np.hypot((x-W/2)/(W/2),(y-cy)/(ry*(2*keep-1))); a[...,3]*=np.where(y>cy,front<1,1)
    out=Image.fromarray(a.astype('uint8'),'RGBA'); return out.crop(Image.fromarray(((a[...,3]>40)*255).astype('uint8')).getbbox())
def melt(c):
    # the courtyard's grassy rim fades into the lawn around the plot
    a=np.asarray(c).astype(float); al=np.pad(a[...,3],2); d=nd.distance_transform_edt(al>110)[2:-2,2:-2]
    y=np.arange(512)[:,None]; low=np.clip((y-330)/40,0,1); a[...,3]*=1-low*(1-np.clip((d-1)/11,0,1)); return Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
if __name__=='__main__':
    os.makedirs('c/out',exist_ok=True)
    for n in sys.argv[1:] or [os.path.basename(f)[2:-4] for f in sorted(glob.glob('c/p_*.png')) if '_ilk' not in f]:
        c,w,f=seat(trim(key(f'c/p_{n}.png'),FULL.get(n,.8)),SMALL.get(n,358))
        if c is None: print('SIGMADI',n); continue
        if n!='surlar': c=melt(c)
        if n in ('tophane','baruthane','fisekhane','cinihane'):   # smoke picks up the pink background
            q=np.asarray(c).astype(float); R,G,B=q[...,0],q[...,1],q[...,2]; m=(np.minimum(R,B)>G+4)&(R>120)&(np.arange(512)[:,None]<215)
            for i in range(3): q[...,i]=np.where(m,G*.5+R*.3+20,q[...,i])
            c=Image.fromarray(q.clip(0,255).astype('uint8'),'RGBA')
        c.save(f'c/out/{n}.png',optimize=True); print(n,w,f)
