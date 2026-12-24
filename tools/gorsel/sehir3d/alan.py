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
WY=-46                                                             # where the outer foot of the wall crosses the middle of the picture
def kusatma(broken=0):
    S,K,W=scene(); R=random.Random(8); land(S,'kusatma',7,.05,lambda X,Q:.22*np.exp(-((Q*C.K-WY-C.K*X-60)/60)**2)+.36*np.exp(-((X+Q*.5+10)/24)**2)*(Q*C.K>WY+C.K*X)-.04)
    o=at(0,WY); K.put(*o,0,1.); ST=(.74,.67,.55); H=92; dep=20; gx=-6                # local x runs along the wall (down-right on screen), local y outward
    def run(x0,x1,h=H): K.box('tas',x0,-dep,x1,0,0,h,ST,60); K.box('moloz',x0,0,x1,3.4,0,13,(.74,.67,.57),46); K.box('tas',x0,-dep-1,x1,2.2,h-13,h-10.4,(.82,.74,.61),60); n=max(1,int((x1-x0)//13)); [K.box('tas',x0+(i+.2)*(x1-x0)/n,-2.,x0+(i+.8)*(x1-x0)/n,2.2,h,h+12,ST,40) for i in range(n)]
    def tower(x,r=21,h=126): K.lathe('tas',x,0,[(r+3,0),(r,12),(r*.97,h-12),(r+4,h-7),(r+4,h)],22,ST,rep=2.4); K.lathe('tas',x,0,[(r+4,h),(0,h)],22,(.6,.55,.47)); [K.box('tas',x+(r+2)*math.cos(a)-2.6,(r+2)*math.sin(a)-2.6,x+(r+2)*math.cos(a)+2.6,(r+2)*math.sin(a)+2.6,h,h+11,ST,40) for a in [i*2*math.pi/11 for i in range(11)]]; [K.box('cam',x+(r-.2)*math.cos(a)-1.2,(r-.2)*math.sin(a)-1.2,x+(r+.7)*math.cos(a)+1.2,(r+.7)*math.sin(a)+1.2,h*.5,h*.5+13,(1,1,1)) for a in(.5,1.4,2.3)]
    hole=(66,150)
    run(-330,gx-24)
    if not broken: run(gx+24,330)
    else:
        run(gx+24,hole[0]); run(hole[1],330); q=random.Random(2); x=hole[0]
        while x<hole[1]: t=(x-hole[0])/(hole[1]-hole[0]); w=q.uniform(6,10); h=H*(abs(2*t-1)**1.3*.86+.05)+q.uniform(-6,6); K.box('moloz',x,-dep,min(hole[1],x+w),q.uniform(-4,1),0,max(5,h),(.72,.66,.56),40); x+=w
        for _ in range(150): t=q.gauss(.5,.24); y=abs(q.gauss(0,1))*24-10; s=q.uniform(3,9.5); MK.rock(K,hole[0]+t*(hole[1]-hole[0]),y,s,s*q.uniform(.7,1.1)+max(0,14-abs(y)*.5)*q.random(),q,(.50,.45,.37),-2)
    for x in(-268,-150,46,166,270): tower(x)
    g=30; K.box('tas',gx-g,-dep-8,gx+g,9,0,118,ST,60); K.box('tas',gx-g-1.5,-dep-9,gx+g+1.5,10.5,104,107,(.84,.76,.63),60); [K.box('tas',gx-g+i*2*g/6+1.4,5,gx-g+(i+.62)*2*g/6+1.4,9.4,118,130,ST,40) for i in range(6)]
    n=12; arch=[(gx-14,9.6,0),(gx+14,9.6,0)]+[(gx+14*math.cos(a),9.6,40+15*math.sin(a)) for a in [i*math.pi/n for i in range(n+1)]]; fr=[(gx-18,9.4,0),(gx+18,9.4,0)]+[(gx+18*math.cos(a),9.4,40+20*math.sin(a)) for a in [i*math.pi/n for i in range(n+1)]]; K.f('tas',fr,[(p[0]/40,p[2]/40) for p in fr],(.95,.86,.7)); K.f('ahsap',arch,[(p[0]/30,p[2]/30) for p in arch],(.8,.52,.34)); [K.box('demir',gx-14,9.6,gx+14,10.4,z,z+2.2,(3,3,3)) for z in(8,22,36)]; K.box('cini' if 'cini' in K.tex else 'boya',gx-12,9.4,gx+12,9.9,70,82,(.25,.7,1.))
    for x in(-268,-150,46,166,270): K.put(*o,0,1.); pipe(K,'ahsap',(x,0,126),(x,0,176),1.1,(1.2,.8,.5),.7)      # the game hangs the colours on these
    hs=[]                                                              # the town behind it
    for _ in range(900):
        x,y=R.uniform(X0-30,-X0+30),R.uniform(Y0-10,-Y0); d=line(x,y)-WY
        if d>-86 or any(math.hypot(x-a,(y-b)/C.K)<41 for a,b in hs): continue
        hs.append((x,y)); (R.random()<.22 and W.add(R.choice(('servi','cinar')),*at(x+18,y),0,1.1)); farm(K,*at(x,y),0,R,.92,R.random()<.5)
    for _ in range(40):
        x=R.uniform(X0,-X0); y=R.uniform(Y0,-Y0); d=line(x,y)-WY
        if d>225+abs(R.gauss(0,40)) and (x>40 or x<-150): W.add(R.choice(('cinar','zeytin','cali')),*at(x,y),0,R.uniform(.9,1.5))
    tents(K,[(-160,262),(-104,302),(-190,196)],(.95,.72,.5)); stones(K,R,40,lambda x,y:line(x,y)-WY>45 and abs(x+60)>70); K.build(); shoot(S,'kusatma_yikik' if broken else 'kusatma')
def deniz():
    S,K,W=scene(); R=random.Random(4); w,h=520,1260; X,Q=np.meshgrid(np.linspace(-w/2,w/2,261),np.linspace(-h/2,h/2,631)); G=np.random.default_rng(3); Y=Q*C.K; n=gf(G.normal(size=X.shape),16); n/=n.std(); n2=gf(G.normal(size=X.shape),5); n2/=n2.std()
    d=((X-250)/150)**2+((Y+360)/190)**2; Z=np.clip((1.05-np.sqrt(d))*70+n*7+n2*1.5,-60,26); p=ground('deniz',5,.12,lambda X,Q:0*X); sheet(S,'dip',X,Q,Z,ground_mat(p),np.stack([X/w+.5,.5-Q/h],-1)); sheet(S,'su',X,Q,0*Z,water_mat(1.4),None,water_col(Z,X,Q,46.)); zz=lambda x,y:float(Z[int(np.clip((y/C.K+h/2)/h*630,0,630)),int(np.clip((x+w/2)/w*260,0,260))])
    for _ in range(300):
        x,y=R.uniform(20,210),R.uniform(Y0-10,-120); z=zz(x,y)
        if z>5 and R.random()<.5: W.add(R.choice(('cam_','zeytin','cinar','cali')),*at(x,y),z-.6,R.uniform(.8,1.3))
        elif -6<z<4: K.put(); s=R.uniform(5,13); MK.rock(K,*at(x,y),s,s*R.uniform(.8,1.5)+max(z,0),R,(.42,.37,.3),-14)
    m=MK.M(K,W,*at(132,-262),zz(132,-262)-1); MK.kandil_kulesi(m); K.build(); shoot(S,'deniz')
A=dict(meydan=meydan,kusatma=kusatma,kusatma_yikik=lambda:kusatma(1),deniz=deniz)
for n in sys.argv[4:] or A:
    try: A[n]()
    except Exception: import traceback; print('HATA',n,traceback.format_exc()[-900:],flush=True)
