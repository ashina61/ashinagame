# Joins the six sharpened tiles over the calm base and paints the Divan into the square.
import numpy as np,sys; sys.path.insert(0,'.')
from PIL import Image,ImageFilter
from scipy import ndimage as nd
from cutb import key
W,H=2720,1536; acc=np.zeros((H,W,3)); wt=np.zeros((H,W,1))
base=np.asarray(Image.open('c/zbase2.png').convert('RGB')).astype(float)
g=lambda a,s:nd.gaussian_filter(a,(s,s,0))
for y in (0,640):
    for x in (0,848,1696):
        t=np.asarray(Image.open(f'c/z_{x}_{y}.png').convert('RGB')).astype(float); b=base[y:y+896,x:x+1024]
        t=t+(g(b,60)-g(t,60))*.8            # tiles share the base's broad light, so seams vanish
        yy,xx=np.mgrid[0:896,0:1024]; w=np.ones((896,1024))
        if x>0: w*=np.clip((xx-20)/130,0,1)
        if x<1696: w*=np.clip((1004-xx)/130,0,1)
        if y>0: w*=np.clip((yy-30)/190,0,1)
        if y<640: w*=np.clip((866-yy)/190,0,1)
        w=(w*w*(3-2*w))[...,None]+1e-6; acc[y:y+896,x:x+1024]+=t*w; wt[y:y+896,x:x+1024]+=w
o=(acc/wt).clip(0,255)
# the base had a sunbeam in the top left corner: pull it back to the average green
yy,xx=np.mgrid[0:H,0:W]; m=np.clip(1-np.hypot(xx/760,yy/480),0,1)[...,None]
l=o.mean(2,keepdims=True); o=o*(1-m*.42)+l*np.array([.62,.95,.42])*.0*m
im=Image.fromarray(o.clip(0,255).astype('uint8')).resize((2505,1413),Image.LANCZOS).convert('RGBA')
d=key('c/divan_buyuk.png'); k=2505/1670; w=round(345*k); d=d.resize((w,round(d.height*w/d.width)),Image.LANCZOS)
cx=818*k; foot=418*k; pos=(round(cx-w/2),round(foot-d.height))
sh=Image.new('L',im.size); sh.paste(d.getchannel('A').point(lambda v:v*.45),(pos[0]+14,pos[1]+12)); sh=sh.filter(ImageFilter.GaussianBlur(9))
im.paste((20,40,30),(0,0),sh); im.alpha_composite(d,pos); im=im.convert('RGB')
im.save('/home/user/ashinagame/assets/map/city_ground_ottoman.webp',quality=88,method=6); im.resize((1670,942)).save('cmp.png')
