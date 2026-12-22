# People, protesters, houses and street things: cut from the painted sheets into small atlases.
import numpy as np,os,sys
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..')
from PIL import Image
from scipy import ndimage as nd
OUT='/home/user/ashinagame/assets/map/halk/'; os.makedirs(OUT,exist_ok=True)
def parts(f,cols,rows,gap=9):
    """RGBA pictures of a sheet, in reading order; the pink shadow goes with the backdrop."""
    a=np.asarray(Image.open(f).convert('RGB')).astype(float); R,G,B=a[...,0],a[...,1],a[...,2]
    bg=np.median(np.r_[a[0],a[-1],a[:,0],a[:,-1]],0); h=a/np.maximum(a.sum(2,keepdims=True),1); d=np.abs(h-bg/bg.sum()).max(2)
    p=1-np.clip((d-.05)/.07,0,1); p*=(np.minimum(R,B)>G*1.5)&(R>70); L,n=nd.label(p>.5); e=np.unique(np.r_[L[0],L[-1],L[:,0],L[:,-1]]); sz=np.bincount(L.ravel())
    back=np.isin(L,[i for i in range(1,n+1) if i in e or sz[i]>14]); near=nd.binary_dilation(back,iterations=2)
    al=nd.gaussian_filter(np.where(near,1-p,1.),.6); al[back&(p>.9)]=0
    rim=nd.binary_dilation(back,iterations=4)&(np.minimum(R,B)>G*1.25)&(R>B*.9)&(B>R*.35)
    m=(R+G+B)/3
    for i,k in((0,.62),(1,.55),(2,.5)): a[...,i]=np.where(rim,m*k,a[...,i])
    q=np.dstack([a,al*255]).clip(0,255).astype('uint8'); M=al>.4; L,n=nd.label(nd.binary_dilation(M,iterations=gap//2) if gap>1 else nd.binary_erosion(M,iterations=2)); L=L if gap>1 else nd.grey_dilation(L,size=(7,7))*(al>0); H,W=al.shape; cells={}
    for i,s in enumerate(nd.find_objects(L),1):
        if (L[s]==i).sum()<500: continue
        cy,cx=(s[0].start+s[0].stop)/2,(s[1].start+s[1].stop)/2; cells.setdefault((int(cy*rows/H),int(cx*cols/W)),[]).append((i,s))
    o=[]
    for k in sorted(cells):
        ids=[i for i,_ in cells[k]]; z=q.copy(); z[...,3]=np.where(np.isin(L,ids),z[...,3],0); im=Image.fromarray(z,'RGBA'); o.append(im.crop(Image.fromarray(((z[...,3]>60)*255).astype('uint8')).getbbox()))
    # two that touch: cut the tall one at its waist
    t=sorted(i.height for i in o)[len(o)//2]; r=[]
    for im in o:
        if im.height<1.6*t: r.append(im); continue
        n=(np.asarray(im)[...,3]>60).sum(1); m=im.height; c=int(m*.35)+int(np.argmin(n[int(m*.35):int(m*.65)]))
        for b in((0,0,im.width,c),(0,c,im.width,m)): u=im.crop(b); r.append(u.crop(u.getbbox()))
    return r
def sheet(name,ims,cw,ch,cols,scale):
    rows=(len(ims)+cols-1)//cols; o=Image.new('RGBA',(cw*cols,ch*rows))
    for i,im in enumerate(ims):
        k=min(scale*1.0,(cw-6)/im.width,(ch-4)/im.height); t=im.resize((max(1,round(im.width*k)),max(1,round(im.height*k))),Image.LANCZOS)
        o.alpha_composite(t,(i%cols*cw+(cw-t.width)//2,i//cols*ch+ch-3-t.height))
    o.save(OUT+name+'.webp',quality=92,method=6); print(name,len(ims),o.size); return o
if __name__=='__main__':
    h=parts('s/halk1.png',4,2)+[p for i,p in enumerate(parts('s/halk2.png',4,2)) if i!=0]
    sheet('halk',h,112,128,8,.66); sheet('eylem',parts('s/eylem.png',4,2),128,150,8,.66)
    ev=parts('s/evler2.png',3,2,3)+parts('s/evler.png',3,2,3)+parts('s/evler3.png',3,2,1); print(len(ev)); sheet('evler',ev,176,168,6,.85)
    if os.path.exists('s/susler.png'):
        ag=parts('s/agaclar.png',4,2); sheet('susler',parts('s/susler.png',4,2)+ag[:5]+[ag[5]],144,150,7,.8)
