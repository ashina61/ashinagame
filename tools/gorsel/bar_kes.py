from cutu import *
import colorsys
A='../../assets/ui/'; P=A+'premium/'
def sv(im,p,q=92): im.save(p+'.webp',quality=q,method=6)
alt=Image.open('s/u_alt.png').convert('RGB'); k=keyp(alt)
# rows of the bar: gold rail and cloth, measured on a column away from the medallion
ys=np.where(np.asarray(k)[:,200,3]>200)[0]; y0,y1=ys[0],ys[-1]; print('bar',y0,y1)
# medallion
cx,cy,r=544,683-520,84
yy,xx=np.mgrid[0:k.height,0:k.width]; d=np.hypot(xx-cx,yy-cy); q=np.asarray(k).copy(); q[...,3]=np.clip(r-d,0,1)*255
med=Image.fromarray(q).crop((cx-r-2,cy-r-2,cx+r+2,cy+r+2)).resize((256,256),Image.LANCZOS)
def tint(im,rgb):
    a=np.asarray(im).astype(float); h=im.width; yy,xx=np.mgrid[0:h,0:h]; d=np.hypot(xx-h/2+.5,yy-h/2+.5)/(h/2)
    L=a[...,:3].max(-1,keepdims=True)/255; m=np.clip((.735-d)/.03,0,1)[...,None]
    a[...,:3]=a[...,:3]*(1-m)+m*np.clip(np.array(rgb)*(L*1.9+.15)+ (np.clip(L-.42,0,1))*230,0,255); return Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
for n,c in {'medallion':(26,74,140),'medallion_active':(168,38,30),'medallion_dark':(24,48,92),'medallion_teal':(16,112,122)}.items(): sv(tint(med,c),A+'frames/'+n)
# cloth, without rails: left of the medallion mirrored into a seamless 2x width
a=np.asarray(alt); rail=a[y0:y0+27]; cloth=a[y0+30:y1-20]
left=cloth[:,82:452]; 
im=Image.fromarray(np.hstack([left,left[:,::-1]])); sv(im,P+'kumas',94); print('cloth',im.size)
R=Image.fromarray(np.hstack([rail[:,82:420],rail[:,82:420][:,::-1]])); sv(R,P+'pervaz',95); print('rail',R.size)
u=Image.open('s/u_ust.png'); ku=keyp(u); bb=ku.getbbox(); t=ku.crop((bb[0],bb[3]-52,bb[2],bb[3]));
q=np.asarray(t).copy(); b=(q[...,2].astype(int)>q[...,0].astype(int)+4); q[...,3]=np.where(b&(np.arange(q.shape[0])[:,None]<26),0,q[...,3]); L,n=nd.label(q[...,3]>90); z=np.bincount(L.ravel()); z[0]=0; big=nd.binary_dilation(nd.binary_opening(L==z.argmax(),np.ones((4,4))),iterations=2); q[...,3]=q[...,3]*big; t=Image.fromarray(q); sv(t,P+'pervaz_alt',95); print('trim',t.size)
c=keyp(Image.open('s/u_cerceve.png'))
fr=c.crop((26,86,366,426)); q=np.asarray(fr).copy(); sv(fr,P+'cerceve',94)
g=c.crop((392,100,724,212)); g=g.crop(g.getbbox()); sv(g,P+'dugme_yesil',95); print(g.size)
m=c.crop((392,304,724,418)); m=m.crop(m.getbbox()); q=np.asarray(m).astype(float); bl=q[...,2]>q[...,0]*1.3; q[...,1]=np.where(bl,q[...,1]*.75+q[...,2]*.4,q[...,1]); q[...,0]=np.where(bl,q[...,0]*.8,q[...,0]); sv(Image.fromarray(q.clip(0,255).astype('uint8')),P+'dugme_mavi',95)
o=Image.new('RGB',(1100,900),(90,130,60)); y=0
o.paste(im,(0,0)); o.paste(R,(0,190)); o.paste(t,(0,230),t); o.paste(fr,(0,300),fr); o.paste(g,(360,300),g); m=Image.open(P+'dugme_mavi.webp'); o.paste(m,(360,430),m)
for i,n in enumerate(['','_active','_dark','_teal']): z=Image.open(A+'frames/medallion%s.webp'%n); o.paste(z,(i*260,640),z)
o.save('cmp.png')
