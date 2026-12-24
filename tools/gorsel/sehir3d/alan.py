# The battlefields of the film, same sun and view as the town: b3/bin/python v40/alan.py <out dir> <px> <spp> [names]
# meydan (open field), kusatma + kusatma_yikik (before the walls, whole and breached), deniz (off the coast)
import bpy,sys,os,math,random,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
import numpy as np
from kit import *; from arac import *; import kent as C, binalar as B, maket as MK; from binalar import pipe; from isik import sahne
def gf(a,s,**k):
    """A soft brush: Gaussian blur over the first two axes."""
    s=s if isinstance(s,tuple) else (s,s); f=[np.exp(-2*(np.pi*np.fft.fftfreq(a.shape[i])*s[i])**2) for i in(0,1)]; g=f[0][:,None]*f[1][None]; g=g if a.ndim==2 else g[...,None]; return np.fft.ifft2(np.fft.fft2(a,axes=(0,1))*g,axes=(0,1)).real
def picture(f): i=bpy.data.images.load(f); w,h=i.size; a=np.array(i.pixels[:],dtype='f4').reshape(h,w,4)[::-1,:,:3]; k=max(1,w//300); a=a[:h//k*k,:w//k*k].reshape(h//k,k,w//k,k,3).mean((1,3)); return a*255
def keep(a,p): h,w=a.shape[:2]; i=bpy.data.images.new('y',w,h); b=np.ones((h,w,4),'f4'); b[...,:3]=a[::-1]/255.; i.pixels.foreach_set(b.ravel()); i.filepath_raw=p; i.file_format='PNG'; i.save()
out,px,spp=sys.argv[1],float(sys.argv[2]),int(sys.argv[3]); os.makedirs(out,exist_ok=True); D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'
W_,H_=400,668; X0,Y0=-W_/2,-H_/2                                   # the picture, in units of the town seen on screen
def noise(R,shape,s): a=gf(R.normal(size=shape),s,mode='wrap'); return (a-a.min())/(a.max()-a.min())
def ground(name,seed,dry,track):
    """The albedo of the field: grass, trodden earth where the armies meet, seen straight from above."""
    R=np.random.default_rng(seed); q=4; w,h=520,1260; tile=lambda a:np.tile(a,(h*q//2//a.shape[0]+1,w*q//2//a.shape[1]+1,1))[:h*q//2,:w*q//2]
    g,e=tile(picture(D+'cimen.png')),tile(picture(D+'toprak.png')); s=g.shape[:2]; yy,xx=np.mgrid[:s[0],:s[1]]; X=xx*2/q-w/2; Y=yy*2/q-h/2; n=.55*noise(R,s,60)+.3*noise(R,s,18)+.15*noise(R,s,5); m=np.clip((n-.5+dry+track(X,Y))*4.5+.5,0,1)[...,None]; m=gf(m,(1,1,0)); v=(.82+.36*noise(R,s,90))[...,None]
    gg=g*np.array([.98,.82,.62]); ee=e*np.array([1.0,.9,.74]); p=os.path.abspath(f'{out}/_{name}.png'); keep(np.clip((gg*(1-m)+ee*m)*v,0,255),p); return p
def land(S,name,seed,dry,track,bump=2.5):
    p=ground(name,seed,dry,track); w,h=520,1260; R=np.random.default_rng(seed+1); ny,nx=316,131; x=np.linspace(-w/2,w/2,nx); y=np.linspace(-h/2,h/2,ny); X,Q=np.meshgrid(x,y); Z=(gf(R.normal(size=X.shape),7)*40).clip(-1,1)*bump*.5-.6
    return sheet(S,name,X,Q,Z,ground_mat(p),np.stack([X/w+.5,.5-Q/h],-1))
at=lambda x,y:uv(x,y/C.K)
def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=kit(D); return S,K,Wood(K,S)
def tents(K,L,t,k=.95):
    for x,y in L: K.put(*at(x,y),0,k); K.lathe('bez',0,0,[(19,0),(18,9)],12,(1.35,1.22,.98)); [cone(K,20.4,8,12,20,t if i%3==2 else (1.35,1.22,.98),i) for i in range(12)]; [cone(K,12,20,1.2,35,t if i%3==2 else (1.35,1.22,.98),i) for i in range(12)]; K.lathe('altin',0,0,[(1.3,34),(1.8,36),(0,40)],8,(1,1,1)); K.f('bez',[(19.4,-4.4,0),(19.4,4.4,0),(18.6,0,11)],None,(.05,.04,.035)); K.f('bez',[(4.4,19.4,0),(-4.4,19.4,0),(0,18.6,11)],None,(.05,.04,.035))
def cone(K,r0,z0,r1,z1,t,i): a,b=-2*math.pi*i/12,-2*math.pi*(i+1)/12; K.f('bez',[(r0*math.cos(a),r0*math.sin(a),z0),(r0*math.cos(b),r0*math.sin(b),z0),(r1*math.cos(b),r1*math.sin(b),z1),(r1*math.cos(a),r1*math.sin(a),z1)],None,t)
def stones(K,R,n,free,s=(3,9)):
    for _ in range(n):
        x,y=R.uniform(X0,-X0),R.uniform(Y0,-Y0)
        if free(x,y): K.put(); q=R.uniform(*s); MK.rock(K,*at(x,y),q,q*R.uniform(.7,1.2),R,(.42,.38,.31),-2)
def shoot(S,name): sahne(S,.35); camera(S,X0,Y0,-X0,-Y0,px,f'{out}/{name}.png',spp,int(os.environ.get('THR','4'))); t=time.time(); bpy.ops.render.render(write_still=True); print('oldu',name,round(time.time()-t),flush=True)
line=lambda x,y:(y-C.K*x)                                          # how far below the line where the armies meet
def meydan():
    S,K,W=scene(); R=random.Random(5); land(S,'meydan',3,-.06,lambda X,Q:.30*np.exp(-((Q-X)/70)**2)+.34*np.exp(-((Q+X+20*np.sin(X/40))/26)**2)-.06)
    edge=lambda x,y:abs(x+y*.55)>300 or abs(line(x,y))>335 or (abs(x)>165 and abs(line(x,y))>210)
    for _ in range(420):
        x,y=R.uniform(X0-20,-X0+20),R.uniform(Y0-30,-Y0+60)
        if abs(x-(-y)*.62)>235+R.uniform(-30,40): W.add(R.choice(('cinar','cinar','zeytin','cam_','servi')),*at(x,y),0,R.uniform(1.,1.7))
    for _ in range(70):
        x,y=R.uniform(X0,-X0),R.uniform(Y0,-Y0)
        if abs(x-(-y)*.62)>170: W.add('cali',*at(x,y),0,R.uniform(.5,1.))
    tents(K,[(150,-262),(98,-292),(182,-206),(48,-318)],(.95,.72,.5)); tents(K,[(-150,262),(-96,300),(-184,204),(-40,322)],(.95,.72,.5)); stones(K,R,46,lambda x,y:abs(x-(-y)*.62)>120); K.build(); shoot(S,'meydan')
WY=-34                                                             # where the outer foot of the wall crosses the middle of the picture
H,DEP=112,64                                                       # the wall: height, and the depth of the broad walk on it
TOWERS=(-290,-150,40,182,322); GX=-60; HOLE=(72,150)
def kusatma(broken=0):
    S,K,W=scene(); R=random.Random(8); land(S,'kusatma',7,.05,lambda X,Q:.22*np.exp(-((Q*C.K-WY-C.K*X-60)/60)**2)+.36*np.exp(-((X+Q*.5+70)/26)**2)*(Q*C.K>WY+C.K*X)-.04)
    o=at(0,WY); K.put(*o,0,1.); ST=(.60,.53,.43); OLD=(.54,.47,.38); PAVE=(.74,.66,.54); q=random.Random(4)                # local x runs along the wall (down-right on screen), local y outward
    def merlon(x,w,y=0.): K.box('tas',x-w/2,y-3.4,x+w/2,y+2.6,H,H+11,ST,40); K.box('tas',x-w/2-.8,y-4.2,x+w/2+.8,y+3.4,H+11,H+12.6,PAVE,40)
    def run(x0,x1):
        K.box('tas',x0,-DEP,x1,0,0,H,ST,60); K.box('moloz',x0,0,x1,5.,0,20,OLD,46); K.box('moloz',x0,5,x1,8.,0,8,OLD,46)                 # a battered foot
        K.box('tas',x0,0,x1,3.,H-15,H-11,PAVE,60); K.box('tas',x0,0,x1,3.6,H-2.6,H+.2,PAVE,60)                                              # two string courses
        n=int((x1-x0)//9)
        for i in range(n): x=x0+(i+.5)*(x1-x0)/n; K.box('tas',x-1.5,0,x+1.5,4.2,H-11,H-3,OLD,30)                                             # corbels under the parapet
        K.box('tas',x0,-DEP+1,x1,-3,H,H+.7,PAVE,34); m=max(1,int((x1-x0)//15)); [merlon(x0+(i+.5)*(x1-x0)/m,8.6) for i in range(m)]; K.box('tas',x0,-3.2,x1,2.4,H,H+4.4,ST,40)
        K.box('tas',x0,-DEP-1,x1,-DEP+3,H,H+6,ST,40)                                                                                         # the low wall on the town side
    def tower(x,r=30,h=142):
        K.lathe('moloz',x,-10,[(r+7,0),(r+3,20)],26,OLD,rep=2.4); K.lathe('tas',x,-10,[(r+3,20),(r,30),(r*.97,h-20),(r+1,h-14),(r+5,h-8),(r+5,h)],26,ST,rep=2.8); K.lathe('tas',x,-10,[(r+5,h),(0,h)],26,PAVE)
        for a in [i*2*math.pi/16 for i in range(16)]: X,Y=x+(r+3)*math.cos(a),-10+(r+3)*math.sin(a); K.box('tas',X-3.4,Y-3.4,X+3.4,Y+3.4,h,h+11,ST,40); K.box('tas',X-4,Y-4,X+4,Y+4,h+11,h+12.4,PAVE,40)
        for a in [i*2*math.pi/26 for i in range(26)]: X,Y=x+(r+3.4)*math.cos(a),-10+(r+3.4)*math.sin(a); K.box('tas',X-1.5,Y-1.5,X+1.5,Y+1.5,h-17,h-8,OLD,30)
        for z,A in((h*.34,(1.1,2.1)),(h*.62,(.7,1.6,2.5))): [K.box('cam',x+(r-.6)*math.cos(a)-1.5,-10+(r-.6)*math.sin(a)-1.5,x+(r+1.2)*math.cos(a)+1.5,-10+(r+1.2)*math.sin(a)+1.5,z,z+14,(1,1,1)) for a in A]
    run(-340,GX-30)
    if not broken: run(GX+30,340)
    else:
        run(GX+30,HOLE[0]); run(HOLE[1],340); r=random.Random(2)
        for y0 in(-DEP,-DEP/2):
            x=HOLE[0]
            while x<HOLE[1]: t=(x-HOLE[0])/(HOLE[1]-HOLE[0]); w=r.uniform(6,10); h=H*(abs(2*t-1)**1.4*.9+.05)+r.uniform(-8,6); K.box('moloz',x,y0,min(HOLE[1],x+w),y0+DEP/2+r.uniform(-4,1),0,max(5,h),(.66,.59,.48),40); x+=w
        for _ in range(230): t=r.gauss(.5,.25); y=abs(r.gauss(0,1))*34-26; s=r.uniform(3,10); MK.rock(K,HOLE[0]+t*(HOLE[1]-HOLE[0]),y,s,s*r.uniform(.7,1.1)+max(0,20-abs(y)*.5)*r.random(),r,(.50,.45,.37),-2)
    for x in TOWERS: tower(x)
    # what stands about on the walk
    free=lambda x:all(abs(x-t)>42 for t in TOWERS) and abs(x-GX)>38 and not(broken and HOLE[0]-8<x<HOLE[1]+8)
    for x in range(-280,330,11):
        if not free(x): continue
        c=q.random()
        if c<.30: K.lathe('ahsap',x,-DEP+9,[(3.6,H+.6),(4.6,H+5.5),(3.6,H+10.4),(0,H+10.4)],12,(1.0,.62,.36))
        elif c<.55: [MK_ball(K,x+dx,-DEP+9+dy,H+z,2.7) for dx,dy,z in((-3,-2.6,3),(3,-2.6,3),(0,2.6,3),(0,-.6,7.2))]
        elif c<.68: K.box('ahsap',x-5,-DEP+5,x+5,-DEP+13,H+.6,H+7,(1.1,.75,.45),20)
    g=30; T=H+26; K.box('tas',GX-g,-DEP-2,GX+g,13,0,T,ST,60); K.box('moloz',GX-g-3,-6,GX+g+3,16,0,14,OLD,46); K.box('tas',GX-g-1.5,-DEP-3,GX+g+1.5,15,T-16,T-12.6,PAVE,60); K.box('tas',GX-g,-DEP-1,GX+g,12,T,T+.8,PAVE,34)
    for i in range(5): x=GX-g+(i+.5)*2*g/5; K.box('tas',x-4,8,x+4,14,T,T+12,ST,40); K.box('tas',x-4.7,7.3,x+4.7,14.7,T+12,T+13.4,PAVE,40)
    for i in range(6): y=-DEP+2+i*12.6; [K.box('tas',x-3,y-3.6,x+3,y+3.6,T,T+12,ST,40) for x in(GX-g+3,GX+g-3)]
    n=14; F=14.2; arc=lambda r_,z0:[(GX-r_,F,0),(GX+r_,F,0)]+[(GX+r_*math.cos(a),F,z0+r_*1.12*math.sin(a)) for a in [i*math.pi/n for i in range(n+1)]]
    fr=[(p[0],13.4,p[2]) for p in arc(20,44)]; K.f('tas',fr,[(p[0]/40,p[2]/40) for p in fr],(.98,.88,.7)); ar=[(p[0],13.9,p[2]) for p in arc(15.4,42)]; K.f('ahsap',ar,[(p[0]/30,p[2]/30) for p in ar],(.62,.38,.24)); [K.box('demir',GX-15,13.9,GX+15,14.8,z,z+2.4,(3,3,3)) for z in(8,22,36)]; K.box('demir',GX-.6,13.9,GX+.6,14.8,0,52,(3,3,3))
    K.box('cini' if 'cini' in K.tex else 'boya',GX-15,13.4,GX+15,14.,78,92,(.25,.7,1.))
    for x in TOWERS: K.put(*o,0,1.); pipe(K,'ahsap',(x,-10,142),(x,-10,196),1.1,(1.2,.8,.5),.7)      # the game hangs the colours on these
    hs=[]                                                              # the town behind it
    for _ in range(900):
        x,y=R.uniform(X0-30,-X0+30),R.uniform(Y0-10,-Y0); d=line(x,y)-WY
        if d>-122 or any(math.hypot(x-a,(y-b)/C.K)<41 for a,b in hs): continue
        hs.append((x,y)); (R.random()<.22 and W.add(R.choice(('servi','cinar')),*at(x+18,y),0,1.1)); farm(K,*at(x,y),0,R,.92,R.random()<.5)
    for _ in range(40):
        x=R.uniform(X0,-X0); y=R.uniform(Y0,-Y0); d=line(x,y)-WY
        if d>225+abs(R.gauss(0,40)) and (x>40 or x<-150): W.add(R.choice(('cinar','zeytin','cali')),*at(x,y),0,R.uniform(.9,1.5))
    tents(K,[(-160,272),(-104,310),(-190,216)],(.95,.72,.5)); stones(K,R,40,lambda x,y:line(x,y)-WY>45 and abs(x+60)>70); K.build(); shoot(S,'kusatma_yikik' if broken else 'kusatma')
def MK_ball(K,x,y,z,r): K.lathe('demir',x,y,[(0,z-r),(r*.7,z-r*.7),(r,z),(r*.7,z+r*.7),(0,z+r)],10,(.5,.5,.52))
def deniz():
    """The roads before the harbour: the quay with its sea wall runs across the upper right corner, a mole with the light reaches out."""
    S,K,W=scene(); R=random.Random(4); w,h=520,1260; X,Q=np.meshgrid(np.linspace(-w/2,w/2,261),np.linspace(-h/2,h/2,631)); G=np.random.default_rng(3); Y=Q*C.K; n=gf(G.normal(size=X.shape),16); n/=n.std(); n2=gf(G.normal(size=X.shape),5); n2/=n2.std()
    QY=-196; d=Y-C.K*X-QY; Z=np.clip(np.where(d<-10,30.,-14-d*.42)+n*5,-60,8); p=ground('deniz',5,.12,lambda X,Q:0*X); sheet(S,'dip',X,Q,Z,ground_mat(p),np.stack([X/w+.5,.5-Q/h],-1)); sheet(S,'su',X,Q,0*Z,water_mat(1.4),None,water_col(Z,X,Q,46.))
    o=at(0,QY); ST=(.60,.53,.43); PAVE=(.74,.66,.54); K.put(*o,0,1.)                                    # x along the quay (down-right), y out to sea
    K.box('tas',-400,-40,400,0,-30,9,ST,60); K.box('tas',-400,-41,400,1.4,9,11.4,PAVE,34); [K.lathe('demir',x,-5,[(1.6,11),(1.6,15),(2.6,16),(2.4,18),(0,18.4)],9,(.5,.5,.52)) for x in range(-390,390,26)]
    K.box('tas',-400,-52,400,-40,0,52,ST,60); K.box('tas',-400,-53,400,-39,42,44.4,PAVE,60); [K.box('tas',x,-44,x+7,-39,52,61,ST,40) for x in range(-400,400,12)]
    for x in(-210,-70,70,196): K.lathe('tas',x,-44,[(23,0),(21,14),(20,66),(24,72),(24,78)],22,ST,rep=2.4); K.lathe('tas',x,-44,[(24,78),(0,78)],22,PAVE); [K.box('tas',x+21*math.cos(a)-2.6,-44+21*math.sin(a)-2.6,x+21*math.cos(a)+2.6,-44+21*math.sin(a)+2.6,78,88,ST,40) for a in [i*2*math.pi/12 for i in range(12)]]; [K.box('cam',x+19.6*math.cos(a)-1.2,-44+19.6*math.sin(a)-1.2,x+20.8*math.cos(a)+1.2,-44+20.8*math.sin(a)+1.2,34,46,(1,1,1)) for a in(1.,2.1)]; pipe(K,'ahsap',(x,-44,78),(x,-44,120),1.,(1.2,.8,.5),.6)
    K.box('ahsap',-16,-40,16,-38.6,11,38,(.62,.38,.24),30); K.box('tas',-21,-41,21,-37.6,38,43,PAVE,40)
    for x in range(-380,390,9):                                                                          # goods on the quay
        c=R.random(); y=R.uniform(-32,-14)
        if c<.22: K.lathe('ahsap',x,y,[(3.4,11.4),(4.4,16),(3.4,21),(0,21)],12,(1.0,.62,.36))
        elif c<.4: s_=R.uniform(3.4,5); K.box('ahsap',x-s_,y-s_,x+s_,y+s_,11.4,11.4+s_*1.7,(1.2,.8,.5),20)
        elif c<.52: K.lathe('bez',x,y,[(4.6,11.4),(5.2,14),(3.,18),(0,18.6)],10,(1.2,1.05,.8))
    mx=-66; K.box('moloz',mx-15,0,mx+15,176,-30,7,(.52,.46,.37),46); K.box('tas',mx-15.6,0,mx+15.6,176.6,7,9.4,PAVE,34); K.box('tas',mx-15,0,mx-11,176,9.4,18,ST,40)
    r=random.Random(6)
    for _ in range(120): y=r.uniform(10,190); q=r.uniform(5,10); MK.rock(K,mx+r.choice((-1,1))*r.uniform(15,23) if y<178 else mx+r.uniform(-20,20),y,q,q*r.uniform(.8,1.3),r,(.42,.37,.3),-8)
    m=MK.M(K,W,*at(*[(lambda a,b:(a*.7071-b*.7071,QY+(a*.7071+b*.7071)*C.K))(mx,164)][0]),8,); MK.kandil_kulesi(m); hs=[]
    for _ in range(700):
        x,y=R.uniform(X0-30,-X0+30),R.uniform(Y0-10,-Y0); e=y-C.K*x-QY
        if e>-62 or any(math.hypot(x-a,(y-b)/C.K)<41 for a,b in hs): continue
        hs.append((x,y)); (R.random()<.25 and W.add(R.choice(('servi','cinar')),*at(x+18,y),0,1.1)); farm(K,*at(x,y),0,R,.92,R.random()<.5)
    K.build(); shoot(S,'deniz')
A=dict(meydan=meydan,kusatma=kusatma,kusatma_yikik=lambda:kusatma(1),deniz=deniz)
for n in sys.argv[4:] or A:
    try: A[n]()
    except Exception: import traceback; print('HATA',n,traceback.format_exc()[-900:],flush=True)
