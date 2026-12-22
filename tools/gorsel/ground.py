# Lays the town out from painted pieces: exact streets, equal plots, walls, houses.
# python ground.py <stage 1-4>  ->  s/g<stage>.png (1792x3968). A model then paints over tiles of it.
import numpy as np,random,sys
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
from plan import *
from cutb import key
import os; TMP='s/_t%d.png'%os.getpid()
S=1792/1200; W,H=1792,3968; X=lambda x:(x+600)*S; Y=lambda y:(y+1330)*S
Z=Image.open('c/zemin_bos.png').convert('RGB'); G=lambda a,s:nd.gaussian_filter(a,(s,s,0) if a.ndim==3 else s)
def quilt(box,seed,flat=30,size=None):
    p=np.asarray(Z.crop(box)).astype(float)
    if size: p=np.asarray(Z.crop(box).resize(size,Image.LANCZOS)).astype(float)
    m=p.mean((0,1)); p=p-G(p,flat)+m; h,w=p.shape[:2]; r=np.random.default_rng(seed); o=np.zeros((H,W,3)); t=np.zeros((H,W,1))
    yy,xx=np.mgrid[0:h,0:w]; f=(np.minimum(np.minimum(xx,w-1-xx)/(w*.35),1)*np.minimum(np.minimum(yy,h-1-yy)/(h*.35),1))[...,None]+1e-4
    for y in range(-h//2,H,int(h*.6)):
        for x in range(-w//2,W,int(w*.6)):
            q=p[:,::-1] if r.random()<.5 else p; k=(1+r.normal()*.02)
            y0,x0=max(0,y),max(0,x); y1,x1=min(H,y+h),min(W,x+w)
            if y1<=y0 or x1<=x0: continue
            s=(slice(y0-y,y1-y),slice(x0-x,x1-x)); o[y0:y1,x0:x1]+=q[s]*k*f[s]; t[y0:y1,x0:x1]+=f[s]
    return o/t
def noise(s,seed): n=nd.gaussian_filter(np.random.default_rng(seed).normal(size=(H//8,W//8)),s/8); n/=n.std(); return np.asarray(Image.fromarray(n.astype('float32')).resize((W,H),Image.BICUBIC))
def mask(fn,blur=1.2,rough=0,seed=1):
    im=Image.new('L',(W,H)); fn(ImageDraw.Draw(im)); a=np.asarray(im).astype(float)/255
    if rough: a=np.clip((nd.gaussian_filter(a,5)-.5+noise(16,seed)*rough)*3+.5,0,1)
    return nd.gaussian_filter(a,blur)[...,None]
def stroke(d,pts,w):
    q=[(X(x),Y(y)) for x,y in pts]
    for i in range(len(q)-1):
        n=max(2,int(np.hypot(q[i+1][0]-q[i][0],q[i+1][1]-q[i][1])/4))
        for k in range(n+1):
            x=q[i][0]+(q[i+1][0]-q[i][0])*k/n; y=q[i][1]+(q[i+1][1]-q[i][1])*k/n; r=w*S/2; d.ellipse((x-r,y-r*.62,x+r,y+r*.62),fill=255)
def el(c,rx,ry): return lambda d:d.ellipse((X(c[0]-rx),Y(c[1]-ry),X(c[0]+rx),Y(c[1]+ry)),fill=255)
def sprites(f,cols,rows):
    im=Image.open(f).convert('RGB'); w,h=im.width//cols,im.height//rows; o=[]
    for r in range(rows):
        for c in range(cols):
            im.crop((c*w,r*h,c*w+w,r*h+h)).save(TMP); o.append(key(TMP))
    return o
TREE=[(55,8,132,178),(148,20,272,178),(296,8,480,182),(296,8,480,182),(30,200,160,352),(164,214,276,352),(280,186,368,356),(384,234,440,356)]
def trees():
    im=Image.open('s/agaclar.png').convert('RGB'); k=im.width/512; o=[]
    for i,b in enumerate(TREE):
        im.crop([round(v*k) for v in b]).save(TMP); t=key(TMP); m=np.asarray(t); L,n=nd.label(m[...,3]>90)
        if i in(5,7): q=np.array(m); q[...,3]=q[...,3]*(nd.binary_dilation(L==1+np.argmax(np.bincount(L.ravel())[1:]),iterations=2)); t=Image.fromarray(q); t=t.crop(t.getbbox())
        o.append(t.transpose(Image.FLIP_LEFT_RIGHT) if i==3 else t)
    return o
def build(stage):
    R=random.Random(11)
    plain=quilt((1830,222,2045,284),1,18); mead=quilt((1503,825,1640,898),2,18); w=np.clip(noise(70,12)*1.5-.3,0,1)[...,None]
    M=np.array([134,166,62.]); grass=M+(plain-plain.mean((0,1)))*1.1*(1-w)+(mead-mead.mean((0,1)))*w; sand=quilt((330,1070,590,1170),3); water=quilt((1200,1290,1880,1410),4,60)
    pave=quilt((1070,430,1390,660),5,40,(210,150)); big=quilt((1070,430,1390,660),6,40)
    earth=sand*np.array([.86,.80,.72])
    n1,n2=noise(150,2),noise(40,3)
    a=grass*(1+.06*n1+.03*n2)[...,None]+np.array([9,3,-6])*noise(90,14)[...,None]
    y=np.mgrid[0:H,0:W][0]/S-1330
    out=mask(lambda d:d.polygon([(X(p[0]*s),Y(p[1])) for s in(1,) for p in WALL]+[(X(620),Y(-1400)),(X(-620),Y(-1400))]+[(X(-p[0]),Y(p[1])) for p in WALL[::-1]],fill=255),6)
    a=a*(1-out*.16)+out*.16*np.array([120,132,70])
    if stage<=1: m=np.clip((noise(60,9)-.7)*2,0,1)[...,None]*.5; a=a*(1-m)+earth*m
    road_t=earth*1.04 if stage==1 else (pave*np.array([.96,.94,.9]) if stage<4 else pave*np.array([.99,.98,.95]))
    def lay(a,m,tex,edge=.30):
        rim=np.clip(nd.grey_dilation(m[...,0],size=(5,7))-m[...,0],0,1)[...,None]; a=a*(1-rim*edge)
        return a*(1-m)+tex*m
    k=1.0 if stage>1 else .8; rough=.10 if stage==1 else .03
    def roads(d):
        for r in LANES: stroke(d,r,30*k)
        for r in MAIN: stroke(d,r,42*k)
        stroke(d,RING,42*k); stroke(d,[(0,-405),(0,-270)],40*k); stroke(d,[(0,-30),(0,110)],40*k)
    a=lay(a,mask(roads,1.2,rough),road_t)
    a=lay(a,mask(el(DIVAN,226,122),1.2,rough),big*np.array([1,.985,.95]) if stage>1 else earth*1.1)
    if stage>1:
        for f in (1,.93):
            m=mask(el(DIVAN,226*f,122*f))-mask(el(DIVAN,226*f-5,122*f-3)); a=a*(1-m*.35)
    # equal plots: the same lawn with the same kerb everywhere
    lawn=(grass*np.array([1.13,1.09,1.0]))
    for c in LAND.values():
        o,i=mask(el(c,113,59)),mask(el(c,107,55)); kerb=pave*(.93 if stage>1 else .7)+(0 if stage>1 else earth*.3)
        a=a*(1-nd.gaussian_filter(np.roll(o[...,0],7,0),5)[...,None]*.28); a=a*(1-o)+kerb*o; a=a*(1-i)+lawn*i
        shade=i-np.roll(i,6,0)*i; a=a*(1-shade*.22)
    # shore: beach, stone quay with a face, sea
    sh=mask(lambda d:d.rectangle((0,Y(575),W,Y(800)),fill=255),14,.12,5); a=a*(1-sh)+sand*sh
    a=lay(a,mask(lambda d:stroke(d,QUAY,42*k),1.2,rough),road_t)
    yy=y+6*noise(60,8)+3*n2; edge=802+10*np.sin(np.mgrid[0:H,0:W][1]/W*9)
    sea=np.clip((yy-edge)/5,0,1); sea=nd.gaussian_filter(sea,2)[...,None]; dep=np.clip((yy-edge)/330,0,1)[...,None]
    wv=water-water.mean((0,1)); sc=np.array([96,196,200])*(1-dep**.6)+np.array([22,122,168])*dep**.6+wv*(.55+.5*dep)
    a=a*(1-sea)+sc*sea; foam=np.exp(-((yy-edge-6)/5)**2)[...,None]*.6+np.exp(-((yy-edge-24-6*n2)/4)**2)[...,None]*.25; a=a*(1-foam)+np.array([236,248,246])*foam
    for c in COAST.values():
        r=lambda x0,y0,x1,y1:mask(lambda d:d.rounded_rectangle((X(c[0]+x0),Y(c[1]+y0),X(c[0]+x1),Y(c[1]+y1)),12,fill=255),1)
        a=a*(1-r(-126,60,132,112)*.35)            # the quay's shadow on the water
        face=r(-126,-58,126,92); a=a*(1-face)+pave*np.array([.62,.60,.57])*face; top=r(-126,-62,126,68); a=a*(1-top)+(big if stage>1 else pave*np.array([.92,.86,.76]))*top
        m=top-r(-120,-58,120,63); a=a*(1-m*.3)
    st=mask(lambda d:d.rectangle((X(-22),Y(640),X(22),Y(690)),fill=255)); a=a*(1-st)+road_t*st
    im=Image.fromarray(a.clip(0,255).astype('uint8')).convert('RGBA')
    isl=Z.crop((1925,1055,2470,1385)); q=np.asarray(isl).astype(float); g=(q[...,2]>q[...,0]*1.25)&(q[...,2]>q[...,1]*.92); L,n=nd.label(~nd.binary_opening(g,iterations=2)); m=L==1+np.argmax(np.bincount(L.ravel())[1:]); m=nd.gaussian_filter(nd.binary_fill_holes(m).astype(float),1.5)
    isl=Image.fromarray(np.dstack([q,m*255]).astype('uint8'),'RGBA'); w=round(350*S); isl=isl.resize((w,round(w*isl.height/isl.width)),Image.LANCZOS); im.alpha_composite(isl,(round(X(PIRATE[0])-w/2),round(Y(PIRATE[1])-isl.height/2-4)))
    # things that stand up, back to front
    ev,ag,su=sprites('s/evler.png',3,2),trees(),sprites('s/sur.png',2,2); T=[]
    def put(s,x,y,w):
        h=w*s.height/s.width
        for c in LAND.values():      # nothing may stand on a plot or in front of it
            if abs(x-c[0])<113+w*.3 and c[1]-56<y<c[1]+62+h*.8 and abs(x-c[0])/(113+w*.3)<(1 if y<c[1]+60 else .9): return
        T.append((y,s,x,w))
    def wall(pts,top):
        for sgn in(1,-1):
            q=[(x*sgn,yy) for x,yy in pts]; T.append((min(p[1] for p in q)+ (20 if top else 10),'wall',q,0))
            for p in q[5::9 if stage>2 else 14]: put(su[0] if stage>2 else su[1],p[0],p[1]+10,54)
    if stage>=2: wall(WALL,1)
    if stage>=3: wall(LOW,0); put(su[2],0,575,150)
    N={1:.42,2:.7,3:.9,4:1}[stage]
    spots=[(565,-575),(570,-400),(575,-190),(572,0),(575,205),(470,215),(560,255),(500,265),(420,240),(520,400),(570,430),(470,425),(560,385),(460,-745),(520,-725),(570,-700),(430,-800),(500,-790),(560,-765),(395,-690),(330,500),(385,510),(440,505),(500,480),(200,-880),(255,-868),(330,-860),(390,-850)]
    for x0,y0 in spots:
        for sgn in(1,-1):
            if R.random()<N: put(R.choice(ev),x0*sgn+R.uniform(-6,6),y0+R.uniform(-5,5),R.uniform(62,76))
    for x0,y0 in [(-260,-1010),(-320,-1040),(-390,-1000),(260,-1020),(330,-1050),(400,-1010),(-470,-1060),(480,-1050),(-200,-1050),(190,-1070)]:
        if R.random()<N: put(R.choice(ev),x0,y0,60)
    for x0,y0 in [(205,-300),(230,-60),(120,55),(60,60),(150,-345),(-60,60)]:
        for sgn in(1,-1): put(ag[K:=R.choice([5,5,0,4])],x0*sgn,y0,24 if K==0 else R.uniform(32,48))
    for x0,y0,i,w in [(85,-330,1,38),(238,-250,1,38),(255,-120,0,24),(170,20,3,50),(212,-820,0,26),(80,-690,5,34),(330,-430,3,52),(375,-440,0,22),(540,-300,3,50),(345,-205,5,36),(345,10,0,24),(345,-5,3,46),(170,140,0,24),(200,145,3,52),(395,165,3,52),(70,400,0,24),(270,395,3,52),(290,480,5,36),(50,480,5,30),(500,580,3,54),(560,655,3,50),(250,650,5,30),(200,-430,4,58)]:
        for sgn in(1,-1): put(ag[i],x0*sgn,y0,w)
    if stage>=2: put(ag[7],-70,-430,56); put(ag[7],62,150,50)
    if stage>=3: put(ag[7],340,-690,50); put(ag[7],-345,150,50); 
    if stage>=4:
        for x0,y0 in [(150,-40),(-150,-40),(150,-262),(-150,-262)]: put(ag[4],x0,y0,54)
        for x0 in(200,-200): put(ag[7],x0,-150,58)
    for i in range(110): 
        x0=R.uniform(-600,600); y0=R.uniform(-1330,-965)
        if abs(x0-20)>75: k=R.choice([0,0,1,2,2,2,3]); put(ag[k],x0,y0,{0:R.uniform(20,28),1:R.uniform(40,50)}.get(k,R.uniform(50,78)))
    if stage>=2: put(su[3],-195,868,84); put(su[3],195,868,84)
    else: put(su[3],195,868,76)
    sh=Image.new('L',(W,H)); T.sort(key=lambda t:t[0]); lay=Image.new('RGBA',(W,H))
    for t in T:
        if t[1] is not None and isinstance(t[1],str):
            q=[(X(x),Y(yy)) for x,yy in t[2]]; h=30*S; d=ImageDraw.Draw(lay); ds=ImageDraw.Draw(sh)
            ds.line([(x+14,yy+8) for x,yy in q],fill=110,width=16)
            n=0
            for (x0,y0),(x1,y1) in zip(q,q[1:]):
                m=max(1,int(abs(x1-x0)/13))
                for k in range(m):
                    xa,xb=x0+(x1-x0)*k/m,x0+(x1-x0)*(k+1)/m; ya,yb=y0+(y1-y0)*k/m,y0+(y1-y0)*(k+1)/m; n+=1; v=R.randint(-8,8)
                    d.polygon([(xa,ya),(xb,yb),(xb,yb-h),(xa,ya-h)],fill=(186+v,170+v,140+v)); 
                    for r in (.33,.66): d.line([(xa,ya-h*r),(xb,yb-h*r)],fill=(166,150,124),width=1)
                    d.polygon([(xa,ya-h),(xb,yb-h),(xb,yb-h-11),(xa,ya-h-11)],fill=(222,210,182))
                    if n%2: d.polygon([(xa,ya-h+4),(xb,yb-h+4),(xb,yb-h-8),(xa,ya-h-8)],fill=(206,192,163))
        elif t[3]>1:
            s=t[1]; w=round(t[3]*S); h=round(s.height*w/s.width); s=s.resize((w,h),Image.LANCZOS); x,yy=round(X(t[2])-w/2),round(Y(t[0])-h)
            if t[0]<800:
                e=Image.new('L',(w,max(4,h//3))); ImageDraw.Draw(e).ellipse((0,0,w-1,h//3-1),fill=105); sh.paste(105,(x+round(w*.16),yy+h-h//4),e.point(lambda v:v*2.4))
            tmp=Image.new('RGBA',(W,h)); tmp.paste(s,(x,0),s); lay.alpha_composite(tmp,(0,max(0,yy)),(0,max(0,-yy)))
    im.paste((30,42,40),(0,0),sh.filter(ImageFilter.GaussianBlur(5))); im.alpha_composite(lay); return im.convert('RGB')
if __name__=='__main__':
    for n in sys.argv[1:]: build(int(n)).save(f's/g{n}.png')
