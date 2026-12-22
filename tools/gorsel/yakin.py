# The humble stage without its stone ring: the house larger and lower on its plot,
# standing on a worn patch of ground that fades into the grass.
import numpy as np
from PIL import Image
from scipy import ndimage as nd
def disk(r): y,x=np.mgrid[-r:r+1,-r:r+1]; return x*x+y*y<=r*r
def yakin(c,k=1.27,y0=334,a=174,b=86,extra=(),flat=False):
    top=c.getbbox()[1]; k=min(k,(y0-6)/(304-top)); W=round(512*k); t=c.resize((W,W),Image.LANCZOS)
    n=Image.new('RGBA',(512,512)); n.paste(t,(round(256-256*k),round(y0-304*k))); q=np.asarray(n).astype(float); al=q[...,3]>70
    yy,xx=np.mgrid[0:512,0:512]; R,G,B=q[...,0],q[...,1],q[...,2]
    e=np.hypot((xx-256)/a,(yy-372)/b); g=np.arctan2((yy-372)/b,(xx-256)/a); e=e+.022*np.sin(g*9+1)+.016*np.sin(g*17)
    yard=np.clip((1-e)/.12,0,1)
    roof=al&(R>120)&(R>G*1.28)&(G>B*.95)&(yy<360); roof=nd.binary_closing(nd.binary_opening(roof,disk(2)),disk(7)); L,m=nd.label(roof); s=nd.sum(roof,L,range(1,m+1)); roof=L==(1+int(np.argmax(s)))
    cols=roof.any(0); ry=np.where(cols,roof.argmax(0),999); low=np.where(cols,511-roof[::-1].argmax(0),0)
    house=al&((yy>=ry[None]-5)|(not flat))&(yy<=np.maximum(low[None]+170,0))&nd.binary_dilation(cols,iterations=3)[None]&((yy<372)|(e<.97))
    ring=y0-122*k; spires=al&(yy<ring-6)   # sails, smoke and flags stand higher than the ring can
    for x0,x1,yl in extra: spires|=al&(xx>=x0)&(xx<=x1)&(yy<yl)
    keep=nd.gaussian_filter((house|spires).astype(float),.6)
    # smoke that caught the pink backdrop turns grey
    pink=(np.minimum(R,B)>G+4)&(R>110)&(yy<ring+20)
    for i in range(3): q[...,i]=np.where(pink,G*.5+R*.35+25,q[...,i])
    q[...,3]*=np.clip(np.maximum(yard,keep),0,1); return Image.fromarray(q.clip(0,255).astype('uint8'),'RGBA')
EXTRA={'cami':[(302,331,345)],'kahve_degirmeni':[(300,400,215)]}
if __name__=='__main__':
    import glob
    f=[x for x in sorted(glob.glob('c/st/*_lvl1.png')) if not any(k in x for k in('iskele','tersane','surlar'))]
    o=Image.new('RGB',(1560,1040),(120,165,75))
    for i,n in enumerate(f): a=yakin(Image.open(n),extra=EXTRA.get(n[5:-9],()),flat='cami' in n).resize((300,300),Image.LANCZOS); o.paste(a,(i%6*258-20,i//6*250-10),a)
    o.save('cmp.png')
