# The town in 3D. b3/bin/python v40/sehir.py <stage> <out.png> [scale=.5] [spp=24] [x0,y0,x1,y1 in game units] [flags: bos]
import bpy,sys,os,json,math,random,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; import kent as C; import binalar as B
n=int(sys.argv[1]); out=sys.argv[2]; A=dict(a.split('=') for a in sys.argv[3:] if '=' in a); scale=float(A.get('scale',.5)); spp=int(A.get('spp',24)); PASS='pass' in sys.argv; ID='kimlik' in sys.argv; WRECK='yikik' in sys.argv; BOY='boy' in sys.argv; PASS=PASS or ID or BOY      # kimlik: which house drew this point (r + 200 g, from 1); yikik: every house in ruins; boy: how high above the ground this point stands (game units on the screen), for people who walk behind the houses
SUR=int(A['sur']) if 'sur' in A else None      # the wall alone, on a clear ground: 0 the ditch, 1 the first low wall, 2 battlements, 3 full height; 4 the moat before it while dry, 5 full of water
KAP='kapak' in sys.argv                                           # the cover: the whole town seen from the sea
win=[float(v) for v in A['win'].split(',')] if 'win' in A else [-C.E.ART[0]/2,-C.E.ART[1]/2,C.E.ART[0]/2,C.E.ART[1]/2]
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'; K=Kit({k:D+k+'.png' for k in('kiremit','tas','moloz','siva','ahsap','arnavut','kayrak','toprak','kursun','bahce')}|{'cim':D+'cimen.png'})
K.warp=C.warp; J=json.load(open('r/kent.json')); LV={int(k):{int(i):l for i,l in v.items()} for k,v in J['lv'].items()}.get(n,{}); new=lambda i,*ks:LV.get(i,0) if n in ks else 0; inside=lambda u,v,m=60:win[0]-m*2<C.scr(u,v)[0]<win[2]+m*2 and win[1]-m<C.scr(u,v)[1]<win[3]+m*4
from ev import ROOF,PLASTER; import ev
house=lambda h:ev.wreck(K,h) if WRECK else ev.house(K,h,n)
if ID: new=lambda *a:0
tag=lambda i:(i%200+1,i//200,0) if ID else None
def gwall(x0,y0,x1,y1,h=9):
    if x1-x0<1 or y1-y0<1: return
    K.box('moloz',x0,y0,x1,y1,0,h,(1,.98,.93),40,'tas',(1.02,1,.94))
TREES=[]
def tree(k,u,v,s): TREES.append((k,u,v,s,K.lvl))
def mosque(y):
    u0,v0,u1,v1=y['r']; R=random.Random(y['k']); u,v=(u0+u1)/2-12,(v0+v1)/2-12; a=37
    for q in((u0,v0,u1,v0+4),(u0,v0,u0+4,v1),(u0,v1-4,u0+(u1-u0)*.36,v1),(u0+(u1-u0)*.58,v1-4,u1,v1),(u1-4,v0,u1,v1)): gwall(*q,h=12)
    K.box('tas',u-a,v-a,u+a,v+a,0,46,(1.04,1.02,.96),84); K.box('tas',u-a-1.5,v-a-1.5,u+a+1.5,v+a+1.5,46,48.5,(.95,.92,.86)); K.box('kursun',u-a,v-a,u+a,v+a,48.5,50,(1,1,1)); K.dome(u,v,50,a*.86,9)
    for i in(-1,1):
        for j in(-1,1): K.dome(u+i*a*.82,v+j*a*.82,50,6,3,0,n=12)
    for i in range(3):                                            # porch of three small domes on columns, towards the street
        x=u-a+a/3+i*a*2/3; K.box('tas',x-a/3,v+a,x+a/3,v+a+24,25,30,(1.03,1,.94)); K.dome(x,v+a+12,30,a/3*.86,1.5,0,n=16)
    for i in range(4): K.lathe('tas',u-a+2+i*(2*a-4)/3,v+a+22,[(2.6,0),(1.7,3),(1.6,20),(2.8,25)],10,(1.12,1.1,1.05))
    for i in range(3): x=u-a*.62+i*a*.62; K.window((x-3,v+a),(x+3,v+a),6 if i!=1 else 0,20,.4,'cam' if i!=1 else 'ahsap')
    for i in range(3):
        for z in((8,20),(28,40)): K.window((u+a,v+a*.62-i*a*.62+3),(u+a,v+a*.62-i*a*.62-3),*z,.4,frame=(.95,.9,.8))
        K.window((u-a*.62+i*a*.62-3,v+a),(u-a*.62+i*a*.62+3,v+a),33,42,.4,frame=(.95,.9,.8))
    K.minaret(u+a+9,v-a+6,0,150,6); K.lathe('tas',u1-24,v1-28,[(9,0),(9,6),(7,6),(7,2)],8,(1.05,1.03,1)); K.lathe('su',u1-24,v1-28,[(7,4.5),(0,4.5)],8)
    for q in range(4): K.lathe('tas',u1-24+7*math.cos(q*1.57+.7),v1-28+7*math.sin(q*1.57+.7),[(.9,6),(.9,17)],6)
    K.lathe('kursun',u1-24,v1-28,[(11,16.5),(7,20),(0,24)],8)
    tree('servi',u0+14,v1-16,1.1); tree('servi',u0+14,v0+20,1.25); tree('servi',u1-16,v0+16,1.1); tree('cinar',u0+18,(v0+v1)/2+20,.9)
def shops(x0,y0,x1,y1,k,front='v'):
    """A row of small shops under one tiled roof, shutters down to a bench and an awning over each."""
    R=random.Random(k); K.box('siva',x0,y0,x1,y1,0,22,(1.12,1.03,.88),52); K.hip('kiremit',x0,y0,x1,y1,22,13,6,(1.02,.96,.92),58,R.random())
    L_=(x1-x0) if front=='v' else (y1-y0); n_=max(2,round(L_/19)); w=L_/n_
    for i in range(n_):
        c=R.choice([(.95,.88,.74),(.85,.30,.22),(.40,.55,.42),(.82,.62,.30)]); a=i*w+2; b=(i+1)*w-2
        if front=='v':
            K.window((x0+a,y1),(x0+b,y1),0,14,.5,'cam',(.62,.46,.32)); K.f('kumas' if c[0]==.85 else 'siva',[(x0+a,y1+11,12),(x0+b,y1+11,12),(x0+b,y1+.6,18),(x0+a,y1+.6,18)],[(0,0),(.5,0),(.5,.2),(0,.2)],(1.3,1,1) if c[0]==.85 else c); K.box('ahsap',x0+a,y1,x0+b,y1+6,0,5,(1.3,1.05,.8),30)
        else:
            K.window((x1,y0+b),(x1,y0+a),0,14,.5,'cam',(.62,.46,.32)); K.f('kumas' if c[0]==.85 else 'siva',[(x1+11,y0+b,12),(x1+11,y0+a,12),(x1+.6,y0+a,18),(x1+.6,y0+b,18)],[(0,0),(.5,0),(.5,.2),(0,.2)],(1.3,1,1) if c[0]==.85 else c); K.box('ahsap',x1,y0+a,x1+6,y0+b,0,5,(1.3,1.05,.8),30)
def square(y):
    """The small square of a quarter: a plane tree with its bench, a street fountain under wide eaves, shops round two sides."""
    u0,v0,u1,v1=y['r']; k=y['k']; m=(u0+u1)/2; q=(v0+v1)/2
    shops(u0+6,v0+6,u1-30,v0+48,k); shops(u0+6,v0+58,u0+46,v1-26,k+1,'u')
    x,z=m+16,q+20                                                 # the fountain: a stone cube, a basin on each side, a broad roof of tiles
    for h,e in((2.5,30),(5,25)): K.box('tas',x-e,z-e,x+e,z+e,0,h,(1.02,1,.94),60)
    K.box('tas',x-15,z-15,x+15,z+15,5,34,(1.08,1.05,.98),70); K.box('tas',x-16.2,z-16.2,x+16.2,z+16.2,31,34.5,(.95,.92,.86)); K.box('ahsap',x-27,z-27,x+27,z+27,34.5,36,(1.3,1.0,.72),30); K.hip('kiremit',x-20,z-20,x+20,z+20,36,13,8,(1.02,.96,.92),58,.3)
    for a,b in(((x-8,z+15),(x+8,z+15)),((x+15,z+8),(x+15,z-8))): K.window(a,b,9,27,.8,'cini' if 'cini' in K.tex else 'cam',(1.1,1.06,.98))
    K.box('tas',x-10,z+15,x+10,z+22,5,10,(1.05,1.02,.96),40); K.box('su',x-8.5,z+16,x+8.5,z+20.5,10,10.3); K.box('tas',x+15,z-10,x+22,z+10,5,10,(1.05,1.02,.96),40); K.box('su',x+16,z-8.5,x+20.5,z+8.5,10,10.3)
    a,b=u1-34,v0+76; K.lathe('tas',a,b,[(15,0),(15,6),(11,6),(11,4)],14,(1.03,1,.94)); K.lathe('toprak',a,b,[(11,4.5),(0,4.5)],12); tree('cinar',a,b,1.25)
    a,b=u0+74,v1-24; K.lathe('tas',a,b,[(11,0),(11,5),(8,5),(8,3.5)],12,(1.03,1,.94)); tree('cinar',a,b,.85); tree('servi',u1-14,v1-14,.95); tree('servi',u1-14,v0+16,1.05)
def drill(y):
    """The open square where a tower may stand (kent.py OPEN): a low kerb towards the streets with a way in on each, a well, a trough, posts for the horses."""
    u0,v0,u1,v1=y['r']; R=random.Random(y['k'])
    for a,b in((0,.34),(.66,1)): gwall(u0+(u1-u0)*a,v1-3,u0+(u1-u0)*b,v1,4.5); gwall(u1-3,v0+(v1-v0)*a,u1,v0+(v1-v0)*b,4.5)
    for a,b in((u1-5,v1-5),(u0,v1-5),(u1-5,v0)): K.box('tas',a,b,a+6,b+6,0,9,(1.04,1.01,.95),60)
    if WRECK: return
    a,b=u0+17,v0+17; K.lathe('tas',a,b,[(9,0),(9,7),(6.5,7),(6.5,3)],12,(1.03,1,.94)); K.lathe('su',a,b,[(6.5,3.5),(0,3.5)],10); [K.box('ahsap',a+x-1,b-1,a+x+1,b+1,0,19,(1.4,1.1,.8)) for x in(-8,8)]; K.box('ahsap',a-10,b-1,a+10,b+1,19,21,(1.4,1.1,.8))
    a,b=(u0+u1)/2+14,v0+7; K.box('ahsap',a,b-3,a+30,b+4,2,7,(1.3,1.02,.75),30); K.box('su',a+1.5,b-1.8,a+28.5,b+2.8,7,7.2)
    for i in range(3): x=v0+66+i*17; K.box('ahsap',u0+6,x,u0+8,x+2,0,11,(1.35,1.05,.75))
    K.box('ahsap',u0+6.2,v0+64,u0+7.8,v0+104,10,11.6,(1.35,1.05,.75)); tree('servi',u1-11,v0+12,.8 if R.random()<.5 else .95)
if SUR is None:
    for i,h in enumerate(J['houses']):
        K.lvl=tag(i) or new(h['b'],h['ks'],h['ku'])
        if h['ks']<=n and inside(h['u'],h['v']) and not C.under_wall(h['u'],h['v']): house(h)
    for y in J['yards']:
        K.lvl=new(y['b'],y['ks'])
        if y['ks']>n or not inside((y['r'][0]+y['r'][2])/2,(y['r'][1]+y['r'][3])/2,140): continue
        if 'open' in y: drill(y); continue
        if 'mosque' in y: (mosque if y['mosque']==1 else square)(y); continue      # 2: a square with a fountain in the place of a mosque
        R=random.Random(y['k']); u0,v0,u1,v1=y['r']; x,yy=C.scr((u0+u1)/2,(v0+v1)/2)
        if C.depth(x,yy)<60: continue
        m=u0+(u1-u0)*R.uniform(.35,.65); gwall(m,v0,m+2.6,v1,8)
        if v1-v0>70: q=v0+(v1-v0)*R.uniform(.35,.65); gwall(u0,q,m,q+2.6,8)
        if not WRECK: ev.garden(K,R,u0,v0,u1,v1,tree)
        for _ in range(max(1,int((u1-u0)*(v1-v0)/1250))): tree(R.choice(['servi','cinar','cinar','cinar','meyve','meyve','erguvan' if R.random()<.45 else 'meyve']),R.uniform(u0+8,u1-8),R.uniform(v0+8,v1-8),R.uniform(.55,.95))
# land nobody has built on yet: scattered trees and brush, an orchard, a flock, hay
K.lvl=0
FREE=[y['r'] for y in J['yards'] if 'open' in y]
for c in J['cells'] if SUR is None else []:
    if c['kb']<=n or c['site'] or not inside((c['r'][0]+c['r'][2])/2,(c['r'][1]+c['r'][3])/2,160): continue
    R=random.Random(c['id']*31+5); u0,v0,u1,v1=c['r']; q=c['id']%5; at=lambda e=16:(R.uniform(u0+e,u1-e),R.uniform(v0+e,v1-e)); ok=lambda u,v:C.depth(*C.scr(u,v))>24 and not any(a-14<u<e+10 and b-14<v<f+10 for a,b,e,f in FREE)
    def put(k,u,v,s):
        if ok(u,v): tree(k,u,v,s)
    if q==4:                                                     # an orchard in rows
        for i in range(4):
            for j in range(4): put('meyve',u0+34+i*46+R.uniform(-4,4),v0+34+j*46+R.uniform(-4,4),R.uniform(.62,.8))
        continue
    for _ in range(R.randint(1,3) if q in(0,3) else R.randint(3,7)):  # round a field they keep to its edge
        u,v=at(); 
        if q in(0,3): u,v=(R.choice((u0+8,u1-8)),v) if R.random()<.5 else (u,R.choice((v0+8,v1-8)))
        put(R.choice(('cinar','cinar','servi','kavak','meyve')),u,v,R.uniform(.5,.95))
    for _ in range(R.randint(3,8)): u,v=at(4) if q not in(0,3) else (R.choice((u0+6,u1-6)),R.uniform(v0,v1)); put('cinar',u,v,R.uniform(.15,.28))
    if q==1 and R.random()<.6:                                   # sheep at pasture
        a,b=at(50)
        for _ in range(R.randint(6,11)):
            u,v=a+R.uniform(-30,30),b+R.uniform(-30,30); put('koyun',u,v,R.uniform(.8,1.1))
    if q==3 and c['id']%3!=0:
        for i in range(3): u,v=u0+40+i*52,v1-26; put('saman',u,v,(1.,.86,1.08)[i])
# parcels and the square: a low kerb, cypresses at the corners
K.lvl=0; R=random.Random(2)
for p in J['parcels'] if SUR is None else []:
    u,v=p['u'],p['v']; a=C.P_/2; K.lvl=0; gwall(u-a-4,v-a-4,u+a+4,v-a,7); gwall(u-a-4,v-a,u-a,v+a+4,7); gwall(u+a,v-a,u+a+4,v+a+4,3.4); gwall(u-a,v+a,u+a,v+a+4,3.4)
    K.lvl=new(p['id'],p['kp'])
    if n>=p['kp']: tree('servi',u-a-9,v-a-9,.8)
for h in J['houses'] if SUR is None else []:
    K.lvl=new(h['b'],h['ks'])
    if h['ks']<=n and h['k']%9==0 and not C.under_wall(h['u'],h['v']): tree('servi',h['u']+(h['w']/2+4)*(1 if h['side']=='E' else -1 if h['side']=='W' else .8),h['v']+(h['d']/2+4)*(1 if h['side']=='S' else -1 if h['side']=='N' else .8),.75)
K.lvl=0
# ---- the town wall
import sur
if SUR==0:
    runs=[]
    for c in J['wall']:                                          # one unbroken trench from gate to gate
        for r in runs:
            if math.dist(r['p'][-1],c['p'][0])<1: r['p']=r['p']+c['p'][1:]; break
            if math.dist(r['p'][0],c['p'][-1])<1: r['p']=c['p'][:-1]+r['p']; break
            if math.dist(r['p'][-1],c['p'][-1])<1: r['p']=r['p']+c['p'][::-1][1:]; break
        else: runs.append(dict(c))
    print('trenches',len(runs))
    for c in runs: sur.ditch(K,c,tree)
elif SUR in(4,5): sur.moat(K,SUR==5)
elif SUR or KAP:
    for c in J['wall']:                                          # where a length ends the next one goes on: no gap at the joint
        for d in J['wall']:
            if d is not c:
                for e,k in((0,'before'),(-1,'after')):
                    for f,h in((0,1),(-1,-2)):
                        if math.dist(c['p'][e],d['p'][f])<1: c[k]=d['p'][h]
    for c in J['wall']: c.update(ka=1 if (SUR or 3)>1 else 9,kb=1 if (SUR or 3)>2 else 9); sur.citywall(K,c,1,lambda *a:0,tree)
    if 0:                                                        # until 0.56 a gate stood between the town and its harbour
        w0=K.warp; u,v=C.unwarp(*C.gnd(0,786)); c0=w0(u,v) if w0 else C.warp(u,v); K.warp=lambda x,y,c=c0:(x+c[0],y+c[1]); B.ALL['surlar'](K,lambda k,x,y,s,u=u,v=v:tree(k,x+u,y+v,s),(0,1,3,4)[SUR]); K.warp=w0
K.lvl=0
for w_ in C.E.TOWN_S if SUR is None else []:                        # plane trees along the street above the harbour
    for i,p in enumerate(w_[2:-1:3]):
        if min(abs(p[0]-q['x']) for q in J['coast'])>60 or 1: tree('cinar',*C.unwarp(*C.gnd(p[0],p[1]+4)),.8+.08*(i%3))
# ---- the stores of the harbour, straight along the quay
def straight(x,y):
    w=C.warp(*C.unwarp(*C.gnd(x,y))); f=lambda p,q:(p*.70710678+q*.70710678,-p*.70710678+q*.70710678); K.warp=lambda p,q:(lambda a:(a[0]+w[0],a[1]+w[1]))(f(p,q))
for i,s in enumerate(J['harbour']) if SUR is None else []:
    if n<s['ks']: continue
    K.lvl=tag(len(J['houses'])+i) or new(s['id'],s['ks'],s['ku']); w0=K.warp; straight(s['x'],s['y']); R=random.Random(s['k']); N=2 if n>=s['ku'] else 1; x=-84 if abs(s['x'])<500 else -62
    while x<(84 if abs(s['x'])<500 else 62)-10:
        if WRECK:
            w=min(44,(84 if abs(s['x'])<500 else 62)-x); ev.wreck(K,dict(u=x+w/2,v=-26,w=w,d=52,k=s['k']+int(x)+99)); x+=w; continue
        w=R.uniform(36,52); w=min(w,(84 if abs(s['x'])<500 else 62)-x); w=w+0 if (84 if abs(s['x'])<500 else 62)-x-w>26 else (84 if abs(s['x'])<500 else 62)-x; d=R.uniform(50,58); h=18+(N-1)*15+R.uniform(-1,3); t=R.uniform(.82,.95); K.box('tas' if R.random()<.5 else 'moloz',x,-d,x+w-1,0,0,17,(t,t*.98,t*.93),70)
        if N>1: K.box('siva',x-.5,-d,x+w-.5,3,17,h,tuple(c*t for c in R.choice(PLASTER)),52); B.windows(K,(x,3),(x+w-1,3),21,30,max(2,int(w/13)),4.5)
        K.hip('kiremit',x,-d,x+w-1,3 if N>1 else 0,h,R.uniform(13,16),4,tuple(c*R.uniform(.95,1.1) for c in ROOF),58,R.random(),gable=.6); q=x+w/2; K.window((q-w*.3,0),(q+w*.3,0),0,12.5,.4,'cam',(.62,.46,.32)); c=R.choice([(.95,.9,.8),(1.0,.45,.35),(.55,.75,.6),(.6,.6,.8)]); K.f('siva',[(q-w*.38,11,11),(q+w*.38,11,11),(q+w*.38,.6,16),(q-w*.38,.6,16)],[(0,0),(.6,0),(.6,.2),(0,.2)],c); x+=w
    K.warp=w0
K.lvl=0
# ---- the quay: ashlar face, coping stones, bollards, steps and small boats
if win[3]>C.E.QUAYY-120 and SUR is None:
    H_=C.E.HARB-6; Yq=C.E.QUAYY; un=lambda x,y:C.unwarp(*C.gnd(x,y)); mt='tas'; X_=list(range(-H_,H_+1,48))
    for i,(a,b) in enumerate(zip(X_,X_[1:])):
        K.wall(mt,un(a,Yq),un(b,Yq),-46,1.5,(.86,.84,.78),70,i*48/70); q=[un(a,Yq),un(b,Yq),un(b,Yq-9),un(a,Yq-9)]; K.f(mt,[(*p,1.5) for p in q],[(a/70,0),(b/70,0),(b/70,.2),(a/70,.2)],(1.04,1.01,.95)); K.wall(mt,q[3],q[2],0,1.5)
        if i%2: p=un((a+b)/2,Yq-6); K.lathe('tas',*p,[(2.6,1),(2.1,6),(3.1,7.5),(2.4,9),(0,9.6)],10,(.9,.87,.8))
    R=random.Random(11)
    def boat(x,y,L_,a,c=(1.2,.85,.55)):
        end=B.turned(K,a); w1=K.warp; u,v=un(x,y); K.warp=lambda p,q,f=w1:(lambda r:(r[0]+C.warp(u,v)[0],r[1]+C.warp(u,v)[1]))(f0(p,q,a)); 
        for sg in(-1,1):
            P=[(-L_/2+L_*i/8,sg*L_*.15*math.sin(math.pi*min(1,.12+i/8*.95))**.6) for i in range(9)]
            for (xa,ya),(xb,yb) in zip(P,P[1:]):
                k=[(xa,ya*.5,-10),(xb,yb*.5,-10),(xb,yb,-3+abs(xb)/L_*4),(xa,ya,-3+abs(xa)/L_*4)]; K.f('ahsap',k if sg>0 else k[::-1],[(0,0),(.3,0),(.3,.1),(0,.1)],tuple(2.*o for o in c)); k=[(p,q*.86,z) for p,q,z in k]; K.f('ahsap',k[::-1] if sg>0 else k,None,(1.9,1.5,1.05)); k=[(xa,ya*1.06,k[3][2]+.5),(xb,yb*1.06,k[2][2]+.5),(xb,yb*.84,k[2][2]+.5),(xa,ya*.84,k[3][2]+.5)]; K.f('ahsap',k[::-1] if sg>0 else k,None,(1.9,1.5,1.05))
        for q in(-.2,.05,.28): K.box('ahsap',L_*q-1.2,-L_*.13,L_*q+1.2,L_*.13,-5.5,-4.6,(1.5,1.2,.85))
        K.f('ahsap',[(-L_/2,-L_*.12,-8),(L_/2,-L_*.05,-8),(L_/2,L_*.05,-8),(-L_/2,L_*.12,-8)][::-1],None,(1.2,.95,.7)); end()
    def f0(p,q,a): c,s=math.cos(a),math.sin(a); return p*c-q*s,p*s+q*c
    boat(-306,Yq+24,34,-math.pi/4+.12); boat(-250,Yq+30,28,-math.pi/4-.2,(1.0,.5,.4)); boat(285,Yq+22,34,-math.pi/4-.1,(.7,.9,.9)); boat(-1090,Yq+80,30,.3); boat(1100,Yq+40,30,1.2)
    if n>2: boat(330,Yq+34,30,-math.pi/4+.3); boat(-880,Yq+24,32,-math.pi/4); boat(850,Yq+26,30,-math.pi/4+.15,(1.0,.5,.4))
    if 1:                                                       # planes and goods along the quay
        import liman; liman.dress(K,n,new,un,tree,straight,J['harbour'])
        for x,L_ in((-352,74),(508,74),(812,66)):                 # jetties beside the berths of the player's ships
            w1=K.warp; straight(x,Yq); liman.jetty(K,0,0,L_/C.K); K.warp=w1
        for x in(-1010,1010): w1=K.warp; straight(x,Yq+52); liman.light(K,0,0,58); K.warp=w1
    for i in range(58):                                               # rocks round the corsairs' island
        a=R.uniform(0,6.283); q=C.E.ISLE*(1+.07*math.sin(3*a+1)+.05*math.sin(7*a))*R.uniform(.96,1.22); x=C.E.PIRATE[0]+q*math.cos(a); y=C.E.PIRATE[1]+q*math.sin(a)*C.K; u,v=un(x,y); r=R.uniform(4,12); K.lathe('moloz',u,v,[(r*R.uniform(.9,1.3),-22),(r,-6),(r*R.uniform(.5,.8),R.uniform(-3,5)),(0,R.uniform(-1,8))],R.randint(5,7),(.72,.68,.62),sc=30)
    for i in range(26): a=R.uniform(0,6.283); q=C.E.ISLE*R.uniform(.8,.9); tree('servi' if i%3 else 'cinar',*un(C.E.PIRATE[0]+q*math.cos(a),C.E.PIRATE[1]+q*math.sin(a)*C.K),R.uniform(.4,.7)) if i<11 else 0
    for p in J['coast']:                                          # kerb round a harbour site, open to the sea
        w0=K.warp; straight(p['x'],p['y']); a=C.P_/2; gwall(-a-4,-a-4,a+4,-a,7); gwall(-a-4,-a,-a,a,5); gwall(a,-a,a+4,a,5); K.warp=w0
if 'bina' in A:                                                   # stand buildings on the sites, for a look at the whole
    w0=K.warp
    for q in A['bina'].split(','):
        id_,site=q.split(':'); u,v=((J['square'][0]+J['square'][2])/2,)*2 if site=='D' else C.unwarp(*C.gnd(J['coast'][int(site[1:])]['x'],J['coast'][int(site[1:])]['y'])) if site[0]=='L' else C.unwarp(*C.gnd(*C.E.PIRATE)) if site=='P' else C.unwarp(*C.gnd(*C.E.GATE)) if site=='G' else (J['parcels'][int(site)]['u'],J['parcels'][int(site)]['v']); c0=w0(u,v); K.warp=lambda x,y,c=c0:(x+c[0],y+c[1])
        if site[0]=='L' and id_ not in B.SEA: B.turned(K,-math.pi/4)
        if inside(u,v,200): B.ALL[id_](K,lambda k,x,y,s,u=u,v=v:tree(k,x+u,y+v,s),int(A.get('sev',1)))
    K.warp=w0
K.build(); print('built',round(time.time()-t0,1),sum(len(m.f) for m in K.m.values()),'faces')
# ---- trees: a few real ones, stood about many times
R=random.Random(4)
for _ in range(560 if SUR is None else 0):                                              # the woods outside
    x,y=R.uniform(-1400,1400),R.uniform(-1800,C.E.GATE[1]-40)
    if min(abs(x-p[0])+abs(y-p[1])*.6 for p in C.E.MAIN[0])>70 and C.line(x,y)>150: tree(R.choice(['servi','cinar','cinar','cinar','kavak','erguvan' if R.random()<.3 else 'cinar']),*C.unwarp(*C.gnd(x,y)),R.uniform(.7,1.35))
for _ in range(170 if SUR is None else 0):
    x=R.choice((-1,1))*R.uniform(1200,1400); y=R.uniform(-1150,960); C.line(x,y)>150 and abs(y-C.E.SEA_ROAD)>45 and tree(R.choice(['servi','cinar','cinar','kavak']),*C.unwarp(*C.gnd(x,y)),R.uniform(.7,1.3))
if 'cevre' in sys.argv:                                           # farther out, where only an army comes: assets/map/akin/cevre_*.webp
    for _ in range(980):
        x,y=R.uniform(-2320,2320),R.uniform(-2300,960)
        if abs(x)<1400 and y>-1800: continue
        if abs(x)>1400 and y>-1050 and R.random()<.55: continue   # room for tents
        if y>-1000 or min(abs(x-p[0])+abs(y-p[1])*.6 for p in C.E.MAIN[0])>70: tree(R.choice(['servi','cinar','cinar']),*C.unwarp(*C.gnd(x,y)),R.uniform(.6,1.35))
proto={}
for kd in sorted({t[0] for t in TREES}):
    for i in range(3):
        k=leaves(kd,i+5); k.mats=K.mats; k.tex=K.tex; c=bpy.data.collections.new(f'{kd}{i}'); k.build(f'{kd}{i}',c); proto[kd,i]=c
for i,(kd,u,v,s,lv) in enumerate(TREES):
    if not inside(u,v,80): continue
    Q=random.Random(i) if 'cevre' in sys.argv else R                # the same tree in every picture it reaches into
    q=Q.uniform(.9,1.1); h=s*Q.uniform(.9,1.1); w=Q.uniform(0,6.28); u,v=C.warp(u,v)
    for p in proto[kd,i%3].objects:
        e=bpy.data.objects.new('t',p.data); e.location=(u*SC,-v*SC,0); e.scale=(s*q,s*q,h); e.rotation_euler=(0,0,w); e.color=(lv/255.,)*3+(1,); S.collection.objects.link(e)
# ---- land, shore and sea bed as one sheet; the water over it
import numpy as np
def sheet(name,X,Y,Z,mat,col=None):
    ny,nx=X.shape; u,v=(X+Y/C.K)/C.Q2,(Y/C.K-X)/C.Q2; me=bpy.data.meshes.new(name); P=np.stack([u*SC,-v*SC,Z*SC],-1).reshape(-1,3); i=np.arange((ny-1)*(nx-1)).reshape(ny-1,nx-1); i=(np.arange(ny-1)[:,None]*nx+np.arange(nx-1)[None]).ravel(); F=np.stack([i+nx,i+nx+1,i+1,i],-1)
    me.vertices.add(len(P)); me.vertices.foreach_set('co',P.astype('f4').ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.astype('i4').ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,4,dtype='i4')); me.update(calc_edges=True)
    UV=np.stack([(u+3100)/6200,1-(v+3100)/6200],-1).reshape(-1,2)[F.ravel()]; me.uv_layers.new(name='uv').data.foreach_set('uv',UV.astype('f4').ravel())
    if col is not None: c=me.color_attributes.new('su','FLOAT_COLOR','POINT'); c.data.foreach_set('color',col.astype('f4').ravel())
    me.polygons.foreach_set('use_smooth',[True]*len(F)); me.materials.append(mat); o=bpy.data.objects.new(name,me); o.color=(0,0,0,1); S.collection.objects.link(o); return o
m=bpy.data.materials.new('zemin'); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=.95; b.inputs['Specular IOR Level'].default_value=.1
im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(os.getcwd()+f'/r/zemin{n}{"_cevre" if "cevre" in sys.argv else ""}.png'); im.extension='MIRROR'; pos=N.new('ShaderNodeNewGeometry'); g1=N.new('ShaderNodeTexNoise'); g1.inputs['Scale'].default_value=3.4; g1.inputs['Detail'].default_value=8; g1.inputs['Roughness'].default_value=.68; L.new(pos.outputs['Position'],g1.inputs['Vector']); g2=N.new('ShaderNodeTexNoise'); g2.inputs['Scale'].default_value=.22; g2.inputs['Detail'].default_value=4; L.new(pos.outputs['Position'],g2.inputs['Vector'])
q1=N.new('ShaderNodeMapRange'); [setattr(q1.inputs[i+1],'default_value',v_) for i,v_ in enumerate((.3,.7,.66,1.32))]; L.new(g1.outputs[0],q1.inputs[0]); q2=N.new('ShaderNodeMapRange'); [setattr(q2.inputs[i+1],'default_value',v_) for i,v_ in enumerate((.32,.68,.86,1.1))]; L.new(g2.outputs[0],q2.inputs[0]); ao=N.new('ShaderNodeAmbientOcclusion'); ao.samples=6; ao.inputs['Distance'].default_value=1.1; q3=N.new('ShaderNodeMapRange'); [setattr(q3.inputs[i+1],'default_value',v_) for i,v_ in enumerate((.3,1,.55,1.02))]; L.new(ao.outputs['AO'],q3.inputs[0])
mu=N.new('ShaderNodeMath'); mu.operation='MULTIPLY'; L.new(q1.outputs[0],mu.inputs[0]); L.new(q2.outputs[0],mu.inputs[1]); mv=N.new('ShaderNodeMath'); mv.operation='MULTIPLY'; L.new(mu.outputs[0],mv.inputs[0]); L.new(q3.outputs[0],mv.inputs[1]); sc_=N.new('ShaderNodeVectorMath'); sc_.operation='SCALE'; L.new(im.outputs[0],sc_.inputs[0]); L.new(mv.outputs[0],sc_.inputs['Scale']); L.new(sc_.outputs[0],b.inputs['Base Color']); bw=N.new('ShaderNodeRGBToBW'); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.7; bu.inputs['Distance'].default_value=.12; L.new(sc_.outputs[0],bw.inputs[0]); L.new(bw.outputs[0],bu.inputs['Height']); L.new(bu.outputs[0],b.inputs['Normal'])
SEA=-9.
def depths(X,Y):
    x=X[0]; co=np.array([C.E.coast(q) for q in x])[None]; qu=np.array([C.E.quay(q) for q in x])[None]; wide=np.array([1/(1+math.exp((abs(q)-C.E.HARB-30)/38)) for q in x])[None]; d=(Y-co)/C.K; qu=np.where(d>6,qu+(wide-qu)*np.clip((d-6)/60,0,1),qu); r=np.random.default_rng(3); bump=3*np.sin(X*.05+np.sin(Y*.04))+3*np.sin(Y*.083+X*.021)
    z=-np.clip((d+4)/9,0,1)*48*qu-np.clip((d+30)/190,0,1)*46*(1-qu)-np.clip((d-60)/500,0,1)*40
    dx,dy=X-C.E.PIRATE[0],(Y-C.E.PIRATE[1])/C.K; an=np.arctan2(dy,dx); il=np.hypot(dx,dy)/(C.E.ISLE*(1+.07*np.sin(3*an+1)+.05*np.sin(7*an))); zi=np.where(il<.9,0,-(il-.9)*95+bump*np.clip((il-.9)*8,0,1)*np.clip((1.6-il)*3,0,1)*.9)
    return np.maximum(z,np.where(il<1.9,zi,-200)),d,il
x=np.arange(win[0]-330,win[2]+331,6.); y=np.arange(win[1]-260,win[3]+420,3.); X,Y=np.meshgrid(x,y); Z,_,_=depths(X,Y); 
if SUR in(4,5): Z=np.where(sur.in_moat(X,Y),-34.,0.)
g_=sheet('zemin',X,Y,Z if SUR is None or SUR>3 else Z*0,m)
if SUR is not None: g_.is_shadow_catcher=True; S.render.film_transparent=True; S.render.image_settings.color_mode='RGBA'
if SUR is None and not PASS:                                       # grass that stands up, stones that lie about; each takes the colour of its ground
    p_=np.load(f'r/zemin{n}{"_cevre" if "cevre" in sys.argv else ""}_k.npy').astype('f4')/255; q_=p_.shape[0]; Rn=np.random.default_rng(9); m_=int(3000000); U,V=Rn.uniform(-3100,3100,(2,m_)); kind=Rn.random(m_); X=(U-V)/C.Q2; Y=(U+V)/C.Q2*C.K; ok=(X>win[0]-20)&(X<win[2]+20)&(Y>win[1]-20)&(Y<win[3]+30); U,V,kind,X,Y=(a[ok] for a in(U,V,kind,X,Y))
    c_=p_[np.clip(((V+3100)/6200*q_).astype(int),0,q_-1),np.clip(((U+3100)/6200*q_).astype(int),0,q_-1)]; green=np.clip((c_[:,1]-c_[:,0])*9+.75,0,1); grey=np.abs(c_[:,0]-c_[:,2])<.20; z_=depths(X[None],Y[None])[0][0] if len(X)<200000 else np.zeros(len(X))
    land=np.array([C.E.coast(a) for a in np.arange(-2600,2601,10)]); dry=Y<np.interp(X,np.arange(-2600,2601,10),land)-12; lin=lambda a:np.where(a<.04,a/12.9,((a+.055)/1.055)**2.4)
    grass=dry&(kind<.85*green**1.5)&~grey; stone=dry&~grass&(kind>.965)&~grey; 
    def scatter(name,sel,tall):
        k=int(sel.sum()); 
        if not k: return
        r_=Rn; a=r_.uniform(0,6.283,(k,3)); h=(r_.uniform(.18,.42,(k,3)) if tall else r_.uniform(.03,.09,(k,3))); w_=(r_.uniform(.05,.11,(k,3)) if tall else r_.uniform(.05,.14,(k,3))); base=np.stack([U[sel]*SC,-V[sel]*SC,np.zeros(k)],-1)[:,None]+np.concatenate([r_.uniform(-.13,.13,(k,3,2)),np.zeros((k,3,1))],-1)*(1 if tall else 0); side=np.stack([np.cos(a),np.sin(a),0*a],-1); lean=np.stack([np.cos(a+1.3),np.sin(a+1.3),0*a],-1)
        P=np.stack([base-side*w_[...,None],base+side*w_[...,None],base+lean*(h*.45 if tall else w_)[...,None]+np.stack([0*h,0*h,h],-1)],2).reshape(-1,3); me=bpy.data.meshes.new(name); F=np.arange(len(P)); me.vertices.add(len(P)); me.vertices.foreach_set('co',P.astype('f4').ravel()); me.loops.add(len(P)); me.loops.foreach_set('vertex_index',F.astype('i4')); me.polygons.add(len(P)//3); me.polygons.foreach_set('loop_start',F[::3].astype('i4')); me.update(calc_edges=True)
        col_=lin(c_[sel])*(r_.uniform(.95,1.75,(k,1)) if tall else r_.uniform(1.0,1.9,(k,1))); col_=np.repeat(np.concatenate([col_,np.ones((k,1))],-1),9,0); ca=me.color_attributes.new('su','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',col_.astype('f4').ravel())
        ma=bpy.data.materials.new(name); ma.use_nodes=True; b=ma.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.9; b.inputs['Specular IOR Level'].default_value=.1; at_=ma.node_tree.nodes.new('ShaderNodeAttribute'); at_.attribute_name='su'; ma.node_tree.links.new(at_.outputs['Color'],b.inputs['Base Color']); me.materials.append(ma); S.collection.objects.link(bpy.data.objects.new(name,me)); print(name,k)
    scatter('ot',grass,True); scatter('tas_',stone,False)
if win[3]>C.E.QUAYY-80 and SUR is None:
    y=np.arange(max(win[1]-260,C.E.QUAYY-20),win[3]+420,3.); X,Y=np.meshgrid(x,y); Z,d,il=depths(X,Y); D=np.clip((SEA-Z)/58,0,1); deep=np.array([.012,.085,.115]); shal=np.array([.10,.30,.27]); t_=D[...,None]**.55; col=shal*(1-t_)+deep*t_
    q=np.clip(1-D*13,0,1)[...,None]; q=q*(Z<SEA+1.5)[...,None]*(.45+.4*np.sin(X*.11+np.sin(Y*.13)*2))[...,None].clip(0,1); col=col*(1-q)+np.array([.75,.8,.78])*q; al=np.clip(.36+D*1.5,0,1)[...,None]; al=np.maximum(al,q); col=np.concatenate([col,al],-1)
    w=bpy.data.materials.new('deniz'); w.use_nodes=True; N=w.node_tree.nodes; L=w.node_tree.links; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=.22; b.inputs['Specular IOR Level'].default_value=.5; a_=N.new('ShaderNodeAttribute'); a_.attribute_name='su'; L.new(a_.outputs['Color'],b.inputs['Base Color']); L.new(a_.outputs['Alpha'],b.inputs['Alpha'])
    tc=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=(0,0,math.radians(45)); mp.inputs['Scale'].default_value=(.22,.5,1); L.new(tc.outputs['Object'],mp.inputs[0]); no=N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.; no.inputs['Detail'].default_value=5; no.inputs['Distortion'].default_value=.6; L.new(mp.outputs[0],no.inputs['Vector']); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.55; bu.inputs['Distance'].default_value=.8; L.new(no.outputs[0],bu.inputs['Height']); L.new(bu.outputs[0],b.inputs['Normal'])
    sheet('deniz',X,Y,np.full(X.shape,SEA),w,col)
# ---- light and camera
from isik import sahne; sahne(S,float(A.get('exp',.35))); r2=1/math.sqrt(2); view=Vector((r2,-r2,0))
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'; e=math.asin(C.K); d=view*math.cos(e)+Vector((0,0,math.sin(e)))
cx,cy=(win[0]+win[2])/2,(win[1]+win[3])/2; W,H=win[2]-win[0],win[3]-win[1]; u,v=C.gnd(cx,cy); cam.location=Vector((u*SC,-v*SC,0))+d*400; cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=2000; cam.data.ortho_scale=max(W,H)*SC
S.render.resolution_x,S.render.resolution_y=round(W*C.E.PX*scale),round(H*C.E.PX*scale); S.render.resolution_percentage=100
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.cycles.diffuse_bounces=2; S.render.threads_mode='FIXED'; S.render.threads=int(A.get('thr',4)); S.render.filepath=os.path.abspath(out); S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA' if SUR is not None else 'RGB'

if PASS:                                                          # not a picture but a list: which level drew this point
    m=bpy.data.materials.new('sev'); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); at=N.new('ShaderNodeAttribute'); at.attribute_name='lvl'; ob=N.new('ShaderNodeObjectInfo'); ad=N.new('ShaderNodeVectorMath'); L.new(at.outputs['Color'],ad.inputs[0]); L.new(ob.outputs['Color'],ad.inputs[1]); L.new(ad.outputs[0],e.inputs[0]); L.new(e.outputs[0],o.inputs[0])
    zm=bpy.data.materials.new('zsev'); zm.use_nodes=True; N=zm.node_tree.nodes; L=zm.node_tree.links; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(os.getcwd()+f'/r/zsev{n}.png'); im.image.colorspace_settings.name='Non-Color'; im.interpolation='Closest'; L.new(im.outputs[0],e.inputs[0]); L.new(e.outputs[0],o.inputs[0])
    if BOY:
        N=m.node_tree.nodes; L=m.node_tree.links; ge=N.new('ShaderNodeNewGeometry'); sx=N.new('ShaderNodeSeparateXYZ'); mu_=N.new('ShaderNodeMath'); mu_.operation='MULTIPLY'; mu_.inputs[1].default_value=.8146/SC/255; L.new(ge.outputs['Position'],sx.inputs[0]); L.new(sx.outputs[2],mu_.inputs[0]); L.new(mu_.outputs[0],[q for q in N if q.type=='EMISSION'][0].inputs[0]); zm=m
    for me in bpy.data.meshes:
        if me.materials: me.materials[0]=zm if me.name.startswith('zemin') and not ID else m
    for ob in S.collection.objects:
        if ob.name!='t' and not ob.name.startswith('t.'): ob.color=(0,0,0,1)
    S.view_settings.view_transform='Raw'; S.view_settings.look='None'; S.view_settings.exposure=0; S.cycles.samples=1; S.cycles.use_denoising=False; S.render.dither_intensity=0; S.cycles.pixel_filter_type='BOX'; S.cycles.filter_width=.01
if 'kes' in A:                                                     # only some spots again, each x0,y0,x1,y1 in game units: the same picture, empty elsewhere -> out_0.png, out_1.png (yama.py puts them in)
    S.render.use_border=True; S.render.use_crop_to_border=False
    for i,q in enumerate(A['kes'].split(';')):
        q=[float(v) for v in q.split(',')]; S.render.border_min_x,S.render.border_max_x=(min(1,max(0,(v-win[0])/W)) for v in(q[0],q[2])); S.render.border_max_y,S.render.border_min_y=(min(1,max(0,1-(v-win[1])/H)) for v in(q[1],q[3])); S.render.filepath=os.path.abspath(out)[:-4]+f'_{i}.png'; bpy.ops.render.render(write_still=True)
    print('rendered',round(time.time()-t0,1)); sys.exit()
bpy.ops.render.render(write_still=True); print('rendered',round(time.time()-t0,1))
