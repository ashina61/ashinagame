# Composes the walled town's ground from painted textures. python ground.py <stage 1-4> -> ../s/z<stage>.png
import numpy as np,random,sys,os
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v33','.']
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
import plan as P
from cutb import key
TMP='s/_t%d.png'%os.getpid(); S,W,H=P.PX,P.PW,P.PH; X=lambda x:x*S+W/2; Y=lambda y:y*S+H/2
Z=Image.open('c/zemin_bos.png').convert('RGB')
def G(a,s): return nd.gaussian_filter(a,(s,s,0) if a.ndim==3 else s)
def quilt(box,seed,flat=30,size=None):
    p=np.asarray(Z.crop(box).resize(size,Image.LANCZOS) if size else Z.crop(box)).astype(float)
    m=p.mean((0,1)); p=p-G(p,flat)+m; h,w=p.shape[:2]; r=np.random.default_rng(seed); o=np.zeros((H,W,3)); t=np.zeros((H,W,1))
    yy,xx=np.mgrid[0:h,0:w]; f=(np.minimum(np.minimum(xx,w-1-xx)/(w*.35),1)*np.minimum(np.minimum(yy,h-1-yy)/(h*.35),1))[...,None]+1e-4
    for y in range(-h//2,H,int(h*.6)):
        for x in range(-w//2,W,int(w*.6)):
            q=p[:,::-1] if r.random()<.5 else p; k=1+r.normal()*.02
            y0,x0=max(0,y),max(0,x); y1,x1=min(H,y+h),min(W,x+w)
            if y1>y0 and x1>x0: s=(slice(y0-y,y1-y),slice(x0-x,x1-x)); o[y0:y1,x0:x1]+=q[s]*k*f[s]; t[y0:y1,x0:x1]+=f[s]
    return o/t
def noise(s,seed):
    n=nd.gaussian_filter(np.random.default_rng(seed).normal(size=(H//8,W//8)),s/8); n/=n.std()
    return np.asarray(Image.fromarray(n.astype('float32')).resize((W,H),Image.BICUBIC))
def mask(fn,soft=5,rough=.1,blur=1.2,seed=1):
    im=Image.new('L',(W,H)); fn(ImageDraw.Draw(im)); a=np.asarray(im).astype(float)/255
    if rough: a=np.clip((nd.gaussian_filter(a,soft)-.5+(noise(16,seed)+.6*noise(60,seed+9))*rough*np.clip(nd.gaussian_filter(a,soft*2)*5,0,1))*3+.5,0,1)
    return nd.gaussian_filter(a,blur)[...,None]
def stroke(d,pts,w):
    q=[(X(x),Y(y)) for x,y in pts]
    for (a,b),(c,e) in zip(q,q[1:]):
        n=max(2,int(np.hypot(c-a,e-b)/4))
        for k in range(n+1): x=a+(c-a)*k/n; y=b+(e-b)*k/n; r=w*S/2; d.ellipse((x-r,y-r*.66,x+r,y+r*.66),fill=255)
def el(d,c,rx,ry): d.ellipse((X(c[0]-rx),Y(c[1]-ry),X(c[0]+rx),Y(c[1]+ry)),fill=255)
def cells(f,cols,rows):
    im=Image.open(f).convert('RGB'); w,h=im.width//cols,im.height//rows; o=[]
    for r in range(rows):
        for c in range(cols): im.crop((c*w,r*h,c*w+w,r*h+h)).save(TMP); o.append(key(TMP))
    os.remove(TMP); return o
def wall(im,pts,stage,sh):
    """A walkway on top of a lit face; side walls show mostly their walkway."""
    h={1:26,2:30,3:40,4:46}[stage]*S; w={1:9,2:18,3:22,4:24}[stage]*S; R=random.Random(5)
    face,top,line={1:((122,84,52),(150,108,68),(84,56,34)),2:((150,138,116),(186,172,144),(120,108,88)),3:((190,174,144),(226,214,186),(150,134,106)),4:((214,200,170),(243,234,210),(166,148,118))}[stage]
    q=[]; 
    for (a,b),(c,e) in zip(pts,pts[1:]):
        n=max(1,int(np.hypot((c-a)*S,(e-b)*S)/3))
        q+=[(X(a+(c-a)*k/n),Y(b+(e-b)*k/n)) for k in range(n)]
    q.append((X(pts[-1][0]),Y(pts[-1][1]))); d=ImageDraw.Draw(im); ds=ImageDraw.Draw(sh)
    for x,y in q: ds.ellipse((x-w*.5+8,y-6,x+w*.5+20,y+14),fill=120)
    order=sorted(range(len(q)),key=lambda i:q[i][1])
    if stage==1:
        for i in order[::4]:
            x,y=q[i]; v=R.randint(-14,14); t=R.randint(-4,4); c=tuple(k+v for k in face)
            d.polygon([(x-5,y),(x+5,y),(x+5,y-h-t),(x,y-h-10-t),(x-5,y-h-t)],fill=c,outline=line); d.line([(x-2,y-2),(x-2,y-h-t)],fill=tuple(k+v for k in top),width=2)
        return
    for i in order:
        x,y=q[i]; v=R.randint(-5,5); d.rectangle((x-w/2,y-h,x+w/2,y),fill=tuple(k+v for k in face))
    for i in order[::3]:
        x,y=q[i]
        for r in range(1,int(h/11)): d.line([(x-w/2,y-r*11),(x+w/2,y-r*11)],fill=line,width=1)
        if i%4==0: d.line([(x,y-(i//4%4)*11),(x,y-(i//4%4)*11-11)],fill=line,width=1)
    for i in order: x,y=q[i]; d.ellipse((x-w/2,y-h-w*.3,x+w/2,y-h+w*.3),fill=top)
    if stage>=2:
        for n,i in enumerate(order):     # merlons on both edges
            if i%7 or i in(0,len(q)-1): continue
            x,y=q[i]; a=q[max(0,i-3)]; b=q[min(len(q)-1,i+3)]; dx,dy=b[0]-a[0],b[1]-a[1]; L=np.hypot(dx,dy)+1e-6; nx,ny=-dy/L*w*.46,dx/L*w*.3
            for s in(-1,1):
                px,py=x+nx*s,y+ny*s-h; m=4.2; d.rectangle((px-m,py-10,px+m,py),fill=face); d.rectangle((px-m,py-13,px+m,py-8),fill=tuple(min(255,k+12) for k in top))
def grow(im,lawn,a,sea,st):
    """Blades of grass hang over every edge of the lawn, tufts and flowers inside, pebbles on bare ground."""
    R=random.Random(23); d=ImageDraw.Draw(im); l=nd.gaussian_filter(lawn,2); g=np.hypot(*np.gradient(l)); ok=sea<.02
    def blades(x,y,n,h,w=6):
        c=a[min(H-1,max(0,int(y)-7)),min(W-1,max(0,int(x)))] if lawn[min(H-1,max(0,int(y)-7)),min(W-1,max(0,int(x)))]>.6 else np.array([112,146,52])
        for _ in range(n):
            q=R.uniform(-w,w); k=R.uniform(.74,1.2); t=R.uniform(.6,1.2)*h; b=q*.4+R.uniform(-2.5,2.5)
            d.polygon([(x+q-1.3,y+1),(x+q+1.3,y+1),(x+q+b,y-t)],fill=tuple(int(max(0,min(255,v*k*m))) for v,m in zip(c,(.97,1.03,.78))))
    ys,xs=np.nonzero((g>.035)&(l>.3)&(l<.75)&ok); n=len(ys); idx=[R.randrange(n) for _ in range(min(n,15000))]; gate=noise(14,77)+.5*noise(50,78); idx=[i for i in idx if gate[ys[i],xs[i]]>R.uniform(-1.0,1.3)]; idx.sort(key=lambda i:ys[i])
    for i in idx: blades(xs[i],ys[i]+R.uniform(0,3),R.randint(3,6),R.uniform(4,7.5)+2.2*max(0,min(1.5,gate[ys[i],xs[i]])))
    ys,xs=np.nonzero((l>.9)&ok); n=len(ys)
    for _ in range(2600):
        i=R.randrange(n); blades(xs[i],ys[i],R.randint(4,8),R.uniform(6,12),8)
    for _ in range(700):
        i=R.randrange(n); x,y=int(xs[i]),int(ys[i]); c=R.choice([(250,247,236),(250,247,236),(244,206,72),(232,132,160),(214,70,60),(150,130,210)])
        for _ in range(R.randint(2,6)): u,v=x+R.uniform(-10,10),y+R.uniform(-6,6); d.ellipse((u-1.6,v-1.4,u+1.6,v+1.4),fill=c)
    ys,xs=np.nonzero((l<.12)&ok); n=len(ys)
    for _ in range({1:2600,2:1800,3:500,4:200}[st]):
        i=R.randrange(n); x,y=int(xs[i]),int(ys[i]); r=R.uniform(1.2,3.6); c=a[y,x]; d.ellipse((x-r,y-r*.5+1.4,x+r,y+r*.7+1.4),fill=tuple(int(v*.72) for v in c)); d.ellipse((x-r,y-r*.7,x+r,y+r*.6),fill=tuple(int(min(255,v*R.uniform(.92,1.14))) for v in c))
def beds(im):
    """Vegetables in slanting rows on the dark soil of the gardens."""
    R=random.Random(31); d=ImageDraw.Draw(im)
    for gi,(cx,cy,rx,ry) in enumerate(P.GARDENS):
        P0=[]
        for r in range(-14,15):
            for k in range(-16,17):
                u,v=k*15+r*2,r*17; x=(u-v)*.9; yy=(u+v)*.45
                if (x/(rx*S*.9))**2+(yy/(ry*S*.86))**2<1: P0.append((Y(cy)+yy+R.uniform(-1,1),X(cx)+x+R.uniform(-1.5,1.5),r))
        for y,x,r in sorted(P0):
            c=[(96,150,58),(70,124,60),(150,170,72)][(r+gi)%3]; q=R.uniform(.85,1.15); w=R.uniform(4.6,6.2); d.ellipse((x-w,y-w*.2,x+w,y+w*.75),fill=(70,54,36)); d.ellipse((x-w,y-w*.95,x+w,y+w*.45),fill=tuple(int(v*q*.8) for v in c)); d.ellipse((x-w*.75,y-w,x+w*.5,y),fill=tuple(int(min(255,v*q*1.12)) for v in c))
            if (r+gi)%4==0: d.ellipse((x-2.2,y-w*.9,x+2.2,y-w*.2),fill=(226,120,48))
def build(st):
    R=random.Random(11); y=(np.mgrid[0:H,0:W][0]-H/2)/S
    plain=quilt((1830,222,2045,284),1,18); mead=quilt((1503,825,1640,898),2,18); w=np.clip(noise(70,12)*1.5-.3,0,1)[...,None]
    grass=np.array([134,160,66.])+(plain-plain.mean((0,1)))*1.2*(1-w)+(mead-mead.mean((0,1)))*1.2*w
    sand=quilt((330,1070,590,1170),3); water=quilt((1200,1290,1880,1410),4,60); pave=quilt((1070,430,1390,660),5,40,(210,150)); big=quilt((1070,430,1390,660),6,40)
    earth=(sand*.35+sand.mean((0,1))*.65)*np.array([.84,.76,.66])
    n1,n2,n3=noise(150,2),noise(40,3),noise(90,14)
    a=grass*(1+.07*n1+.04*n2)[...,None]+np.array([13,4,-7])*n3[...,None]
    # worn ground: most of the young town, only the edges of the old one
    inside=mask(lambda d:d.polygon([(X(p[0]),Y(p[1])) for p in P.WALL_N[1]+P.WALL_E[1]+P.WALL_S[1]+P.WALL_S[0][::-1]+P.WALL_E[0][::-1]+P.WALL_N[0][::-1]],fill=255),6,0)
    bare=np.clip((noise(46,9)*.8+noise(120,21)*.6-{1:.85,2:.85,3:1.1,4:1.4}[st])*1.3,0,1)[...,None]*{1:.5,2:.45,3:.4,4:.35}[st]*inside
    a=a*(1-bare)+earth*bare
    road={1:earth*1.1,2:earth*.55+pave*.45,3:pave*np.array([.95,.92,.86]),4:pave*np.array([1.0,.98,.94])}[st]
    yard={1:earth*1.0,2:earth*.8+pave*.2,3:earth*.35+pave*.65*np.array([.98,.95,.9]),4:big*np.array([1,.98,.93])}[st]
    lawn=[1-bare[...,0]/{1:.5,2:.45,3:.4,4:.35}[st]]
    def lay(a,m,tex,edge):
        lawn[0]=lawn[0]*(1-m[...,0])
        rim=np.clip(nd.gaussian_filter(m[...,0],7)-m[...,0],0,1)[...,None]; a=a*(1-rim*edge); return a*(1-m)+tex*m
    ro={1:.16,2:.11,3:.06,4:.035}[st]
    # every building stands on the same worn yard, tied to its lane: no rings, no plates
    def yards(d):
        for c in P.LAND.values(): el(d,(c[0],c[1]+4),116,60); stroke(d,[c,(c[0],c[1]+76)],70)
    # orchards and vegetable beds: dark soil in green rows
    gm=mask(lambda d:[el(d,g[:2],g[2],g[3]) for g in P.GARDENS],6,.1,2,8); rows=(np.sin((y+(np.mgrid[0:H,0:W][1]-W/2)/S*.5)*.62)*.5+.5)[...,None]
    a=a*(1-gm)+earth*np.array([.72,.66,.6])*gm; lawn_g=gm[...,0]
    a=lay(a,mask(yards,9,ro*1.25,2.5,5),yard,.35)
    k={1:.98,2:.98,3:1,4:1.06}[st]
    def roads(d):
        for r in P.LANES: stroke(d,r,27*k)
        for r in P.MAIN: stroke(d,r,40*k)
        stroke(d,P.RING,38*k); stroke(d,[(0,-405),(0,-270)],44*k); stroke(d,[(0,-30),(0,110)],44*k)
    a=lay(a,mask(roads,4,ro,{1:5,2:3,3:1.2,4:1.2}[st]),road,{1:.08,2:.2,3:.4,4:.4}[st])
    a=lay(a,mask(lambda d:el(d,P.DIVAN,228,124),8,ro,1.6),yard if st<3 else big*np.array([1,.98,.93]),.35)
    # shore, quay street, sea
    sh=mask(lambda d:d.rectangle((0,Y(606),W,Y(900)),fill=255),14,.14,1.2,5); a=a*(1-sh)+sand*sh; lawn[0]=lawn[0]*(1-sh[...,0])
    a=lay(a,mask(lambda d:stroke(d,P.QUAY,54*k),4,ro),road,.35)
    # harbour plots are trodden sand down to the water; the pier of the building does the rest
    a=lay(a,mask(lambda d:[el(d,(c[0],c[1]-8),112,44) for c in P.COAST.values()],10,.12,4,6),sand*np.array([.86,.8,.72]),.15)
    xs=np.mgrid[0:H,0:W][1]/W; edge=np.array([P.coast(v) for v in (np.arange(W)-W/2)/S])[None,:]+4*noise(60,8)
    sea=nd.gaussian_filter(np.clip((y-edge)/5,0,1),2)[...,None]; dep=np.clip((y-edge)/420,0,1)[...,None]; wv=water-water.mean((0,1))
    sc=np.array([104,200,200])*(1-dep**.55)+np.array([20,112,160])*dep**.55+wv*(.6+.6*dep)
    wet=np.clip(1-np.abs(y-edge+14)/16,0,1)[...,None]*.22; a=a*(1-wet); a=a*(1-sea)+sc*sea
    for o,s,f in((5,5,.65),(26,4,.28),(52,4,.14)): m=np.exp(-((y-edge-o-7*noise(40,30+o))/s)**2)[...,None]*f; a=a*(1-m)+np.array([238,249,247])*m
    im=Image.fromarray(a.clip(0,255).astype('uint8')).convert('RGBA'); grow(im,lawn[0]*(1-lawn_g),a,sea[...,0],st); beds(im)
    isl=Z.crop((1925,1055,2470,1385)); q=np.asarray(isl).astype(float); g=(q[...,2]>q[...,0]*1.25)&(q[...,2]>q[...,1]*.92); L,n=nd.label(~nd.binary_opening(g,iterations=2)); m=L==1+np.argmax(np.bincount(L.ravel())[1:]); m=nd.gaussian_filter(nd.binary_fill_holes(m).astype(float),1.5)
    isl=Image.fromarray(np.dstack([q,m*255]).astype('uint8'),'RGBA'); w=round(350*S); isl=isl.resize((w,round(w*isl.height/isl.width)),Image.LANCZOS); im.alpha_composite(isl,(round(X(P.PIRATE[0])-w/2),round(Y(P.PIRATE[1])-isl.height/2-4)))
    sh=Image.new('L',(W,H)); lay2=Image.new('RGBA',(W,H)); T=[]
    trees=json_trees(); su=cells('s/sur.png',2,2)
    def put(s,x,yy,w): T.append((yy,s,x,w))
    for i in range(330):
        x0,y0=R.uniform(-985,985),R.uniform(-1545,-985)
        if min(abs(x0-p[0])+abs(y0-p[1])*.5 for p in P.MAIN[0])>62 and y0<-985-0*abs(x0): k=R.choice([0,0,1,2,2,2,3]); put(trees[k],x0,y0,{0:R.uniform(20,28),1:R.uniform(40,50)}.get(k,R.uniform(50,80)))
    for sg in(-1,1):
        for i in range(14): put(trees[R.choice([0,2,3])],sg*R.uniform(800,980),R.uniform(-990,-850),R.uniform(30,60))
        for i in range(60): put(trees[R.choice([0,1,2,2,3])],sg*R.uniform(886,985),R.uniform(-980,590),R.uniform(34,64))
    T.sort(key=lambda t:t[0])
    def flush():
        for yy,s,x0,ww in sorted(T,key=lambda t:t[0]):
            w=round(ww*S); h=round(s.height*w/s.width); s=s.resize((w,h),Image.LANCZOS); x,yb=round(X(x0)-w/2),round(Y(yy)-h)
            e=Image.new('L',(w,max(4,h//3))); ImageDraw.Draw(e).ellipse((0,0,w-1,h//3-1),fill=255); sh.paste(105,(x+round(w*.16),yb+h-h//4),e)
            t=Image.new('RGBA',(W,h)); t.paste(s,(x,0),s); lay2.alpha_composite(t,(0,max(0,yb)),(0,max(0,-yb)))
        T.clear()
    flush()
    for p in P.WALL_N: wall(lay2,p,st,sh)
    for p in P.WALL_E: wall(lay2,p,st,sh)
    for p in P.WALL_S: wall(lay2,p,st,sh)
    if st>=2:
        t=su[1] if st==2 else su[0]; tw={2:44,3:58,4:66}[st]
        spots=[p for q in P.WALL_N+P.WALL_E+P.WALL_S for p in q[10::10]]+[q[0] for q in P.WALL_N]
        if st==2: spots=[p for q in P.WALL_E for p in(q[0],q[-1])]+[q[-1] for q in P.WALL_S]
        for x0,y0 in spots: put(t,x0,y0+9,tw)
        flush()
    im.paste((34,40,34),(0,0),sh.filter(ImageFilter.GaussianBlur(5))); im.alpha_composite(lay2); return im.convert('RGB')
def json_trees():
    B=[(55,8,132,178),(148,20,272,178),(296,8,480,182),(296,8,480,182)]; im=Image.open('s/agaclar.png').convert('RGB'); k=im.width/512; o=[]
    for i,b in enumerate(B):
        im.crop([round(v*k) for v in b]).save(TMP); t=key(TMP); o.append(t.transpose(Image.FLIP_LEFT_RIGHT) if i==3 else t)
    os.remove(TMP); return o
if __name__=='__main__':
    for n in sys.argv[1:]: build(int(n)).save(f's/z{n}.png')
