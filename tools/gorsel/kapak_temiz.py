# The painted poster -> without the made-up letters, the second knife and the odd flag; enlarged, cut into tiles that the painter goes over.
# v/bin/python v40/kapak_temiz.py <poster.png> <sky.png> <out dir> <queue.json>
import os,sys,json,cv2,numpy as np
from PIL import Image
BW,BH,TW,TH=1088,2400,608,576; xs=[0,BW-TW]; ys=[0,464,912,1376,BH-TH]
if sys.argv[1]=='birlestir':                        # kapak_temiz.py birlestir <dir> <acilis.webp>
    d,dst=sys.argv[2:]; big=np.zeros((BH,BW,3),np.float32); w=np.zeros((BH,BW,1),np.float32)
    for r,yy in enumerate(ys):
        for c,xx in enumerate(xs):
            t=np.asarray(Image.open(f'{d}/t{r}{c}.png').convert('RGB')).astype(np.float32)
            a=lambda n,lo,hi:np.minimum(np.clip((np.arange(n)+1)/60,0,1) if lo else 1.,np.clip((n-np.arange(n))/60,0,1) if hi else 1.)*np.ones(n)
            k=(a(TH,r>0,r<len(ys)-1)[:,None]*a(TW,c>0,c<len(xs)-1)[None])[...,None].astype(np.float32)
            big[yy:yy+TH,xx:xx+TW]+=t*k; w[yy:yy+TH,xx:xx+TW]+=k
    big=big/w
    if os.path.exists(f'{d}/gok.png'):              # a sky painted in one piece; roofs and spires stay as they are
        g=np.asarray(Image.open(f'{d}/gok.png').convert('RGB').resize((BW,640),Image.LANCZOS)).astype(np.float32); al=np.zeros((640,BW),np.float32)
        cv2.fillPoly(al,[np.array([[0,0],[BW,0],[BW,470],[880,500],[820,395],[738,395],[728,470],[420,480],[0,480]])],1); al=cv2.GaussianBlur(al,(0,0),26)
        tips=np.zeros_like(al); tips[425:556,655:835]=1; al=np.maximum(al,cv2.GaussianBlur(tips,(0,0),7))[...,None]   # the spires came out clean there
        al[:300]=np.maximum(al[:300],np.linspace(1,0,300)[:,None,None]**.3)
        big[:640]=big[:640]*(1-al)+g*al
    big=big+(big-cv2.GaussianBlur(big,(0,0),1.6))*.35
    im=Image.fromarray(big.clip(0,255).astype(np.uint8)); im.save(f'{d}/son.png'); im.resize((1080,2382),Image.LANCZOS).crop((0,3,1080,2379)).save(dst,quality=88,method=6); sys.exit()
src,sky,out,queue=sys.argv[1:]
a=np.asarray(Image.open(src).convert('RGB')).astype(np.float32); s=np.asarray(Image.open(sky).convert('RGB')).astype(np.float32); H,W=a.shape[:2]
y,x=np.mgrid[0:H,0:W].astype(np.float32)
def soft(m,k): return cv2.GaussianBlur(m.astype(np.float32),(0,0),k)[...,None]
# letters at the top: thin bright/dark strokes are filled from the sky around them, then real clouds of the other painting are laid in
m=np.zeros((H,W),np.uint8); m[38:122,55:590]=1; m[122:212,118:512]=1
keep=np.zeros_like(m); keep[182:,438:480]=1; keep[190:,398:425]=1                                # minaret tips
m=m*(1-keep); low=cv2.inpaint(cv2.resize(a.clip(0,255).astype(np.uint8),(W//4,H//4),interpolation=cv2.INTER_AREA),cv2.resize(cv2.dilate(m,np.ones((9,9))),(W//4,H//4),interpolation=cv2.INTER_NEAREST),12,cv2.INPAINT_TELEA)
low=cv2.resize(low,(W,H),interpolation=cv2.INTER_CUBIC).astype(np.float32); low=cv2.GaussianBlur(low,(0,0),9)
cloud=s-cv2.GaussianBlur(s,(0,0),46); cloud[300:]=0
al=soft(m,5)*(1-soft(keep,1.2)); o=a*(1-al)+(low+cloud*.8)*al
# small things: filled from their surroundings
m=np.zeros((H,W),np.uint8)
cv2.fillPoly(m,[np.array([[384,1132],[396,1108],[440,1062],[448,1012],[462,1010],[474,1026],[472,1052],[440,1092],[404,1126]])],1); hand=np.zeros_like(m); hand[985:1008,430:480]=1; m*=(1-hand); m[1008:1052,442:478]=1
m[205:246,306:340]=1; m[176:194,388:404]=1; m[176:194,416:449]=1; m[176:196,468:486]=1; m[1340:1385,100:545]=1
o8=cv2.inpaint(o.clip(0,255).astype(np.uint8),cv2.dilate(m,np.ones((3,3))),6,cv2.INPAINT_TELEA)
for cx,top,base,w in ((458,128,181,9),):                     # the spire the letters had hidden
    k=np.zeros((H*4,W*4),np.uint8); cv2.fillPoly(k,[np.array([[cx*4,top*4],[(cx-w)*4,base*4],[(cx+w)*4,base*4]])],255); k=cv2.resize(k,(W,H),interpolation=cv2.INTER_AREA)[...,None]/255.
    t=np.clip((x-cx)/w*.5+.5,0,1)[...,None]; o8=(o8*(1-k)+(np.array([196,176,150])*(1-t)+np.array([92,96,112])*t)*k).astype(np.uint8)
Image.fromarray(o8).save(f'{out}/temiz.png')
# the game's name needs open sky: the picture moves down by E rows, new sky comes on top (the painter works it out)
E=132; f=o8.astype(np.float32); base=cv2.GaussianBlur(f,(0,0),30)[:1]; t=np.linspace(0,1,E)[:,None,None]
new=base*(.80+.20*t)+np.array([-6,2,16])*(1-t)+(s[:E][::-1]-cv2.GaussianBlur(s,(0,0),46)[:E][::-1])*1.0
j=f.copy(); j[:40]=f[:40]*np.linspace(0,1,40)[:,None,None]+(base+(f[:40]-cv2.GaussianBlur(f,(0,0),30)[:40]))*np.linspace(1,0,40)[:,None,None]
o=np.concatenate([new,j[:H-E]]); smooth=cv2.GaussianBlur(o,(0,0),sigmaX=6,sigmaY=26); w=np.exp(-((y-E)/38)**2)[...,None]; o=o*(1-w)+smooth*w
o8=o.clip(0,255).astype(np.uint8); Image.fromarray(o8).save(f'{out}/kaymis.png')
big=Image.fromarray(o8).resize((BW,BH),Image.LANCZOS); big.save(f'{out}/buyuk.png')
STYLE="Highly detailed realistic digital painting, key art of a historical Ottoman strategy game, golden sunset light from the left, crisp fine detail, painterly. "
WHAT={0:"Wide open evening sky with soft golden and blue clouds, nothing else in the sky; at the bottom right the tips of slender minarets and a grey lead dome. No letters, no text.",
 1:"Old Ottoman harbour city with massive stone walls, grey domes and minarets, wooden galleys with striped lateen sails on glittering sea, plain red banners with a golden crescent. No text.",
 2:"Proud Ottoman heroes with sharp detailed faces: a sea captain in a white and red turban and dark blue coat, a field commander in a golden helmet with a red plume and scale armour, an old vizier with a white beard, a big white turban and a green robe; an army of Janissaries in red coats and white caps behind them.",
 3:"Embroidered Ottoman robes in dark blue, crimson and green with golden tulip patterns, scale armour, a curved sabre in a golden scabbard, gloved fists, wide sashes, tasselled belts. No second knife.",
 4:"Ottoman men in white trousers and dark leather boots standing on rocky ground, hems of embroidered robes and a dark red cape, dust and warm light. No letters, no text."}
jobs=[]
for r,yy in enumerate(ys):
    for c,xx in enumerate(xs):
        n=f'{out}/t{r}{c}.png'; big.crop((xx,yy,xx+TW,yy+TH)).save(f'{out}/i{r}{c}.png')
        lock=([[f'{out}/t{r}{c-1}.png',xs[c-1]-xx,0]] if c else [])+([[f'{out}/t{r-1}{c}.png',0,ys[r-1]-yy]] if r else [])
        jobs.append(dict(out=n,w=TW,h=TH,seed=3+r,init=f'{out}/i{r}{c}.png',steps=[.7,.5,.27] if r==0 else [.36,.2],lock=lock,prompt=STYLE+WHAT[r]))
json.dump(jobs,open(queue,'w')); print(len(jobs))
