# Puts the houses, trees and street things of one stage on its composed ground: s/z<n>.png -> c/d<n>.png
# and writes the painting jobs, tile by tile (c/k<n>_<i>.png -> s/k<n>_<i>.png).  python dolu.py <stage>
import json,sys,os,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v33']
from PIL import Image,ImageDraw,ImageFilter
import plan as P
n=int(sys.argv[1]); T_SIZE=704; S,W,H=P.PX,P.PW,P.PH; R='/home/user/ashinagame/tools/gorsel/halk/'
G=json.load(open('c/t/layout.json'))['growth']; E,T=Image.open(R+'evler.webp').convert('RGBA'),Image.open(R+'susler.webp').convert('RGBA')
LAST={1:4,2:9,3:15,4:99}[n]                      # everything the town has by the end of this stage
YARD=[[[0,38],[2,46]],[[0,38],[1,50],[2,46]],[[1,50],[4,66],[5,28],[3,50]]]; TREES=[[8,62],[6,48],[8,68],[10,44],[7,54],[9,54]]
age=lambda l,o:0 if n==1 else 1 if n==2 or (n==3 and o%5<3) else 2
def pic(g):
    k,x,y,l,o=g; a=age(l,o)
    if k=='ev': A,c,p,q,w=E,(176,168),a*6+o%6,6,96
    elif k=='agac': A,c,(p,w),q=T,(144,150),TREES[o%6],7
    else: A,c,(p,w),q=T,(144,150),YARD[a][o%len(YARD[a])],7
    s=A.crop((p%q*c[0],p//q*c[1],p%q*c[0]+c[0],p//q*c[1]+c[1])); f=w*S/c[0]
    return s.resize((round(c[0]*f),round(c[1]*f)),Image.LANCZOS),round(x*S+W/2),round(y*S+H/2),8*f,w
_xs=[0,592,1184,1776]; _ys=[700,1240,1780,2320]
TILES={j*4+i:(x,y) for j,y in enumerate(_ys) for i,x in enumerate(_xs)}
if __name__=='__main__':
    im=Image.open(f's/z{n}.png').convert('RGBA'); sh=Image.new('L',(W,H)); d=ImageDraw.Draw(sh); it=[pic(g) for g in G if g[3]<=LAST]
    for s,x,y,f,w in it: r=w*S*.42; d.ellipse((x-r*.8,y-r*.42,x+r*1.25,y+r*.3),fill=120)
    im.paste((30,42,24),(0,0),sh.filter(ImageFilter.GaussianBlur(5)))
    for s,x,y,f,w in it: im.alpha_composite(s,(x-s.width//2,round(y-s.height+f)))
    im=im.convert('RGB'); im.save(f'c/d{n}.png')
    TOWN={1:"a poor young settlement: trodden dirt footpaths level with the grass, bare earthen yards, a few straw and mud huts, a palisade of sharpened logs",
     2:"a growing market town: streets of worn cobbles, bare earthen yards, whitewashed timber houses, a low fieldstone wall",
     3:"a prosperous Ottoman town: warm grey cobbled streets, yards of old flagstones with grass between the stones, timber houses and painted mansions, a cream stone city wall with towers",
     4:"a magnificent Ottoman capital: pale limestone streets, yards of pale flagstones, painted mansions, tulip and rose beds, a mighty cream stone city wall with towers"}[n]
    PR=("Repaint this scene as one finished, cohesive hand-painted background of an isometric mobile city building game: "+TOWN+". Keep the exact layout: every street, every house, tree, well, stall, wall, the shoreline stay in exactly the same place and size, and every large empty oval yard stays EMPTY and open. "
     "Everything is painted by the same hand with the same soft brush: houses, trees and wells sit naturally in the ground with soft contact shadows, tufts of grass and flowers growing against their walls, small trodden paths to the doors, irregular grassy edges between street and lawn, no hard cut-out edges. "
     "Crisp painterly detail, natural colours, even warm daylight from the upper left. No people, no ships, no text, nothing new added.")
    J=[]; t=T_SIZE
    for k,(x,y) in TILES.items(): im.crop((x,y,x+t,y+t)).save(f'c/k{n}_{k}.png'); J.append(dict(out=f's/k{n}_{k}.png',w=t,h=t,seed=4+n,refs=[f'c/k{n}_{k}.png'],prompt=PR))
    json.dump(J,open(f'kare{n}.json','w')); print(n,len(it),len(J))
