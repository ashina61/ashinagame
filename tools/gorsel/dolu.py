# Puts the houses, trees and street things of one stage on its composed ground: s/z<n>.png -> c/d<n>.png
# and writes the painting jobs, tile by tile (c/k<n>_<i>.png -> s/k<n>_<i>.png).  python dolu.py <stage>
import json,sys,os,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v33','.','v32']
from PIL import Image,ImageDraw,ImageFilter
import plan as P
n=int(sys.argv[1]); T_SIZE=704; S,W,H=P.PX,P.PW,P.PH; R='/home/user/ashinagame/tools/gorsel/halk/'
G=json.load(open('c/t/layout.json'))['growth']; E,T=Image.open(R+'evler.webp').convert('RGBA'),Image.open(R+'susler.webp').convert('RGBA')
LAST={1:4,2:9,3:15,4:99}[n]                      # everything the town has by the end of this stage
YARD=[[1,8,6,4],[1,4,6,3,5],[1,4,7,3,5,6]]; TREES=[[8,62],[6,48],[8,68],[10,44],[7,54],[9,54]]
# the neighbourhood drawn by mahalle.py: 8 modest houses, 8 mansions, 8 monuments and street things + the old well
def _cells(names):
    import otur; o=[]; t=f'/tmp/_hucre{os.getpid()}.png'
    for f in names:
        a=Image.open(f's/h/{f}.png').convert('RGB'); a=a.resize((1024,1024),Image.LANCZOS)
        for r in(0,1):
            for c in(0,1): a.crop((c*512,r*512,c*512+512,r*512+512)).save(t); s=otur.cut(t); o.append(s.crop(s.getchannel('A').point(lambda v:255*(v>60)).getbbox()))
    os.remove(t); return o
EV,KON,ANIT=_cells(('ev1','ev2')),_cells(('kon1','kon2')),_cells(('anit1','anit2')); _w=T.crop((0,0,144,150)); ANIT.append(_w.crop(_w.getbbox()))
# lime paint in the sun, not plastic
def _soft(s,k=.74):
    a=np.asarray(s).astype(float); g=a[...,:3].mean(-1,keepdims=True); m=a[...,2:3]>a[...,0:1]*1.15; q=np.where(m,k-.14,k); a[...,:3]=(g+(a[...,:3]-g)*q)*np.array([1.0,.985,.94]); return Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
EV,KON=[[_soft(s) for s in L] for L in(EV,KON)]
# neighbours never look alike: every house takes the least used face among those near it
FACE={}; _h=[g for g in G if g[0]=='ev']
for g in _h:
    near=[FACE[tuple(q)] for q in sorted(_h,key=lambda q:(q[1]-g[1])**2+((q[2]-g[2])*1.4)**2)[1:8] if tuple(q) in FACE]; use=list(FACE.values()); FACE[tuple(g)]=min(range(8),key=lambda f:(near.count(f)*50+use.count(f),(f*5+g[4])%8))
# one small mosque per quarter, one tomb in the whole town
MESCIT={(3,4),(8,43),(11,5),(17,15),(20,2),(18,64)}; TURBE={(5,96)}
AW=[92,62,60,50,50,56,58,50,40]                  # how wide each monument stands, in town units
age=lambda l,o:0 if n==1 else 1 if n==2 else 2
def rich(o): return {1:0,2:o%3==0,3:o%3>0,4:o%7>0}[n]
def pic(g):
    k,x,y,l,o=g
    if k=='agac':
        p,w=TREES[o%6]; q=7; s=T.crop((p%q*144,p//q*150,p%q*144+144,p//q*150+150)); f=w*S/144
        return s.resize((round(144*f),round(150*f)),Image.LANCZOS),round(x*S+W/2),round(y*S+H/2),8*f,w
    if k=='ev': s=(KON if rich(o) else EV)[FACE[tuple(g)]]; w=82 if rich(o) else 76
    else: i=0 if (l,o) in MESCIT else 2 if (l,o) in TURBE else YARD[age(l,o)][o%len(YARD[age(l,o)])]; s=ANIT[i]; w=AW[i]
    f=w*S/s.width; return s.resize((round(w*S),round(s.height*f)),Image.LANCZOS),round(x*S+W/2),round(y*S+H/2)+round(w*S*.12),0,w
_xs=[0,592,1184,1776]; _ys=[700,1240,1780,2320]
TILES={16+i:(x,60) for i,x in enumerate(_xs)}|{j*4+i:(x,y) for j,y in enumerate(_ys) for i,x in enumerate(_xs)}
if __name__=='__main__':
    im=Image.open(f's/z{n}.png').convert('RGBA'); sh=Image.new('L',(W,H)); d=ImageDraw.Draw(sh); it=[pic(g) for g in G if g[3]<=LAST]
    for s,x,y,f,w in it: r=w*S*.42; d.ellipse((x-r*.8,y-r*.42,x+r*1.25,y+r*.3),fill=120)
    im.paste((30,42,24),(0,0),sh.filter(ImageFilter.GaussianBlur(5)))
    # grass grows up against every wall and trunk, and whoever stands in front covers it
    import random; Q=random.Random(9); a=np.asarray(im.convert('RGB')); it.sort(key=lambda t:t[2])
    for s,x,y,f,w in it:
        im.alpha_composite(s,(max(0,min(W-s.width,x-s.width//2)),max(0,round(y-s.height+f)))); d=ImageDraw.Draw(im)
        al=np.asarray(s)[...,3]>120; h=al.shape[0]; cols=[c for c in np.nonzero(al.any(0))[0] if h-1-np.argmax(al[::-1,c])>h*.62]
        for _ in range(int(w*.16)+2):
            if not cols: break
            c=Q.choice(cols); px=x-s.width//2+c; py=round(y-s.height+f)+h-1-int(np.argmax(al[::-1,c]))
            if not(0<=px<W and 0<=py+9<H): continue
            g=a[py+9,px].astype(float); g=g if g[1]>g[0]*1.04 and g[1]>70 else np.array([112,146,56.])
            for _ in range(Q.randint(4,7)):
                q=Q.uniform(-7,7); k=Q.uniform(.75,1.2); t=Q.uniform(4,10); d.polygon([(px+q-1.3,py+3),(px+q+1.3,py+3),(px+q*1.4+Q.uniform(-2,2),py+3-t)],fill=tuple(int(max(0,min(255,v*k*m))) for v,m in zip(g,(.98,1.04,.78))))
    im=im.convert('RGB'); im.save(f'c/d{n}.png')
    TOWN={1:"a young Ottoman neighbourhood: lanes of worn beige cobbles with grass at the edges, trodden earthen yards, small white and ochre plastered Ottoman houses with jutting upper storeys and low hipped terracotta roofs",
     2:"a growing market town: streets of worn beige cobbles, bare earthen yards, white, ochre and rose plastered Ottoman houses with jutting upper storeys and low hipped terracotta roofs, a tiny mosque with a lead dome and a slender minaret, a marble street fountain",
     3:"a prosperous Ottoman town: warm honey-beige cobbled streets, yards of old beige flagstones with grass between the stones, tall painted Ottoman mansions with bay windows and wide terracotta eaves, a small domed mosque with a slender minaret, marble fountains",
     4:"a magnificent Ottoman capital: pale cream limestone streets and yards of pale cream flagstones, colourful painted Ottoman mansions with bay windows and wide terracotta eaves, small domed mosques with slender minarets, tulip and rose beds"}[n]
    WALL={1:"a low wall of cream fieldstone",2:"a low fieldstone wall",3:"a cream stone city wall with round towers",4:"a mighty cream stone city wall with round towers"}[n]
    def text(i):
        r,c=i//4,i%4; more=[]
        if i>15: more.append("a hillside forest of cypresses and olive trees with a dirt road")
        else:
            more.append(TOWN)
            if r in(0,3) or c in(0,3): more.append("at its edge "+WALL)
            if r==0: more.append("cypresses and olive trees outside the wall")
            if r==3: more.append("a sandy beach with a quay street and a turquoise sea with small waves; every darker patch of sand on the beach is trodden empty ground")
        return ("Finished hand-painted background of an isometric mobile city building game, seen from above: "+", ".join(more)+". "
         "Soft cohesive painterly brushwork by one hand, everything sits naturally in the ground with soft contact shadows, tufts of grass and small flowers grow against walls and trunks and along the irregular edges of streets and yards. "
         "Vivid natural colours, fresh green grass, flat even daylight, crisp painterly detail. Everything is Ottoman Turkish: no half-timbered walls, no steeples, no churches. No people, no ships, no text.")
    J=[]; t=T_SIZE; done=[]
    for k in [*range(16,20),*range(16)]:
        x,y=TILES[k]; own=n if k<16 else 1
        if k<16 or n==1:
            im.crop((x,y,x+t,y+t)).save(f'c/k{n}_{k}.png')
            lock=[[f,u-x,v-y] for f,u,v in done if abs(u-x)<t and abs(v-y)<t]
            J.append(dict(out=f's/k{n}_{k}.png',w=t,h=t,seed=4+n,init=f'c/k{n}_{k}.png',steps=[.82,.64,.37],lock=lock,prompt=text(k)))
        done.append((f's/k{own}_{k}.png',x,y))
    json.dump(J,open(f'kare{n}.json','w')); print(n,len(it),len(J))
