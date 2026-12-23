# Three more materials for the first and the last looks of the buildings: thatch, wooden shingles, painted tiles.
# v/bin/python v40/doku_yeni.py <texture folder>
import sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
D=sys.argv[1]; R=np.random.default_rng(4); N=512
def save(a,n): Image.fromarray(a.clip(0,255).astype('uint8')).save(f'{D}/{n}.png')
# thatch: straws that run down the slope, laid in thick courses
s=nd.gaussian_filter(R.normal(size=(N,N)),(16,.7),mode='wrap'); s/=s.std(); b=nd.gaussian_filter(R.normal(size=(N,N)),(40,18),mode='wrap'); b/=b.std()
y=np.arange(N)[:,None]; jag=nd.gaussian_filter(R.normal(size=N),2,mode='wrap'); jag=jag/jag.std()*7; row=((y+jag[None])%128)/128; edge=np.where(row<.10,.62+3.8*row,1.)*(1.06-.16*row)
save((np.array([150,122,76])[None,None]*(1+.17*s+.10*b)[...,None])*edge[...,None],'saz')
# shingles: grey split boards, every other course shifted
a=np.zeros((N,N,3)); h=64
for r in range(N//h):
    x=(r%2)*22
    while x<N+(r%2)*22:
        w=int(R.integers(30,50)); w=min(w,N+(r%2)*22-x) if N+(r%2)*22-x-w>14 else N+(r%2)*22-x; t=R.uniform(.72,1.16)*np.array([128,106,84])*np.array([1,R.uniform(.96,1.04),R.uniform(.92,1.08)]); g=nd.gaussian_filter(R.normal(size=(h,w)),(9,.8)); g/=g.std()+1e-6
        c=t[None,None]*(1+.10*g)[...,None]; c[:,:2]*=.42; c[-4:]*=.5; c[:7]*=np.linspace(.6,1,7)[:,None,None]; a[r*h:(r+1)*h,np.arange(x,x+w)%N]=c; x+=w
save(a[::-1],'pedavra')
# tiles: white ground, cobalt stars and turquoise leaves with a red heart
S=4; T=128*S; im=Image.new('RGB',(T,T),(232,234,228)); d=ImageDraw.Draw(im); B,Q,K_=(28,62,140),(34,142,150),(176,58,40)
def star(cx,cy,r,c,n=8,k=.62,o=0.): d.polygon([(cx+(r if i%2==0 else r*k)*np.cos(np.pi*i/n+o),cy+(r if i%2==0 else r*k)*np.sin(np.pi*i/n+o)) for i in range(2*n)],fill=c)
for cx,cy in((0,0),(T,0),(0,T),(T,T)): star(cx,cy,T*.34,B); star(cx,cy,T*.24,(232,234,228)); star(cx,cy,T*.17,Q); d.ellipse([cx-T*.06,cy-T*.06,cx+T*.06,cy+T*.06],fill=K_)
for i in range(8):
    t=np.pi*i/4; x,y_=T/2+T*.2*np.cos(t),T/2+T*.2*np.sin(t); P=[(x+T*(.13*np.cos(q)*np.cos(t)-.05*np.sin(q)*np.sin(t)),y_+T*(.13*np.cos(q)*np.sin(t)+.05*np.sin(q)*np.cos(t))) for q in np.linspace(0,6.28,20)]; d.polygon(P,fill=Q if i%2 else B)
star(T/2,T/2,T*.09,K_); d.rectangle([0,0,T-1,T-1],outline=(150,156,150),width=S*2)
im=im.resize((128,128),Image.LANCZOS); o=Image.new('RGB',(N,N)); [o.paste(im,(i*128,j*128)) for i in range(4) for j in range(4)]; a=np.asarray(o).astype(float); v=nd.gaussian_filter(R.normal(size=(N,N)),20,mode='wrap'); save(a*(1+.05*v/v.std())[...,None]*.93,'cini')
