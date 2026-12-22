# Upright islands: the sketch with every town clearing, site and path, and the jobs that paint it.
import json,sys,os,math
import numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path.insert(0,'v32')
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
from plan import curve
W,H=1200,2160
SPOTS=[(165,-822),(368,-655),(402,-410),(392,-160),(408,100),(392,358),(362,612),(172,812),(-160,826),(-366,628),(-398,372),(-388,112),(-406,-146),(-394,-398),(-360,-640),(-172,-832)]
SITES={'kereste':(-20,130),'special':(12,-250)}; MONUMENT=(0,-560); CAMP=(10,520)
if __name__=='__main__':
    K=2; w,h=640*K,1152*K; S=w/W; X=lambda x:(x+W/2)*S; Y=lambda y:(y+H/2)*S
    yy,xx=np.mgrid[0:h,0:w]; x=(xx/S-W/2); y=(yy/S-H/2); a=np.arctan2(y/1.75,x)
    wob=1+.022*np.sin(a*5+1)+.018*np.sin(a*9+2)+.012*np.sin(a*17)
    r=(np.abs(x/(548*wob))**2.7+np.abs(y/(985*wob))**2.7)**(1/2.7)
    im=np.zeros((h,w,3)); d=np.clip((r-1)/.25,0,1)[...,None]; im[:]=np.array([70,196,196])*(1-d)+np.array([16,92,140])*d
    im[r<1]=(232,206,150); im[r<.955]=(126,170,66)
    I=Image.fromarray(im.astype('uint8')); D=ImageDraw.Draw(I); P=(214,182,122)
    def path(p,t=26):
        q=[(X(u),Y(v)) for u,v in p]; D.line(q,fill=P,width=round(t*S),joint='curve')
        for u,v in q[::2]: D.ellipse((u-t*S/2,v-t*S/2.4,u+t*S/2,v+t*S/2.4),fill=P)
    ring=[(0,-705),(190,-640),(248,-430),(238,-180),(252,80),(240,340),(200,590),(10,690),(-190,600),(-244,350),(-236,90),(-250,-160),(-242,-420),(-190,-650),(0,-705)]
    path(curve(*ring))
    for u,v in SPOTS:
        n=min(curve(*ring),key=lambda p:math.hypot(p[0]-u,p[1]-v)); path([n,(u,v)]); D.ellipse((X(u-92),Y(v-44),X(u+92),Y(v+52)),fill=(206,172,114))
    for c in list(SITES.values())+[MONUMENT,CAMP]:
        s=1 if c[0]>=0 else -1; path([c,(s*242,c[1]+40)]); D.ellipse((X(c[0]-110),Y(c[1]-52),X(c[0]+110),Y(c[1]+60)),fill=(196,176,120))
    I=I.filter(ImageFilter.GaussianBlur(2)).resize((640,1152),Image.LANCZOS); I.save('c/ada_taslak.png')
    T="Repaint this map sketch as a beautiful finished hand-painted island for a mobile strategy game. Keep the exact layout: the coastline, every dirt path and every bare round clearing stay in exactly the same place and size. High bird's-eye view. "
    E=" The clearings are empty trodden earth with soft grassy edges. Winding sandy shore with small rocks, white foam and clear turquoise shallows, deep blue sea at the picture edges. Crisp clean painterly detail, soft shadows, warm daylight from the upper left. NO houses, no buildings, no people, no ships, no text."
    t={'mermer':"A green island with white marble rocks and boulders scattered on the meadows, olive trees and dark cypresses between the clearings.",
     'kahve':"A lush warm island with rows of round coffee bushes, terraced hills, palm trees and dense dark green woods between the clearings.",
     'cini':"An island with reddish clay earth and terracotta coloured hillocks, wild red tulips, fruit trees and light green meadows between the clearings.",
     'guherchile':"A dry island with pale yellow grass, white salt crusts, grey volcanic rocks and a few pine trees between the clearings."}
    json.dump([dict(out=f's/ada2_{k}.png',w=640,h=1152,seed=5,refs=['c/ada_taslak.png'],prompt=T+v+E) for k,v in t.items()],open('g6.json','w'))
