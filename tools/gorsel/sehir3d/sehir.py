# The town in 3D. b3/bin/python v40/sehir.py <stage> <out.png> [scale=.5] [spp=24] [x0,y0,x1,y1 in game units] [flags: bos]
import bpy,sys,os,json,math,random,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; import kent as C; import binalar as B
n=int(sys.argv[1]); out=sys.argv[2]; A=dict(a.split('=') for a in sys.argv[3:] if '=' in a); scale=float(A.get('scale',.5)); spp=int(A.get('spp',24)); PASS='pass' in sys.argv
win=[float(v) for v in A['win'].split(',')] if 'win' in A else [-C.E.ART[0]/2,-C.E.ART[1]/2,C.E.ART[0]/2,C.E.ART[1]/2]
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'; K=Kit({k:D+k+'.png' for k in('kiremit','tas','moloz','siva','ahsap','arnavut','kayrak','toprak','kursun','bahce')}|{'cim':D+'cimen.png'})
K.warp=C.warp; J=json.load(open('r/kent.json')); LV={int(k):{int(i):l for i,l in v.items()} for k,v in J['lv'].items()}.get(n,{}); new=lambda i,*ks:LV.get(i,0) if n in ks else 0; inside=lambda u,v,m=60:win[0]-m*2<C.scr(u,v)[0]<win[2]+m*2 and win[1]-m<C.scr(u,v)[1]<win[3]+m*4
ROOF=(.84,.78,.74)
PLASTER=[(1.02,.98,.9),(1,.93,.8),(.98,.86,.62),(.93,.9,.84),(1.0,.84,.72),(.9,.78,.6),(.84,.86,.8)]
def house(h):
    R=random.Random(h['k']); u,v,w,d=h['u'],h['v'],h['w'],h['d']; g=R.uniform(.4,1.6); x0,y0,x1,y1=u-w/2+g,v-d/2+g,u+w/2-g,v+d/2-g; N=h['n'] if n>=h['ku'] else 1; s=h['side']; off=R.random()*7
    base=15+R.uniform(-2,3); tint=R.choice(PLASTER); m=R.random(); tone=R.uniform(.78,.94); stone=(tone,tone*.98,tone*.93)
    K.box('moloz' if m<.6 else 'tas',x0,y0,x1,y1,0,base,stone,46 if m<.6 else 70,off=off); z=base
    up='ahsap' if R.random()<.24 else 'siva' if R.random()<.8 else 'tas'; ut=(R.uniform(.8,1.25),)*3 if up=='ahsap' else tuple(c*tone for c in tint) if up=='siva' else stone
    j=R.uniform(3,5.5) if N>1 and R.random()<.7 else 0; X0,Y0,X1,Y1=x0,y0,x1,y1
    if j: X0,Y0,X1,Y1=(x0,y0-j,x1,y1) if s=='N' else (x0,y0,x1,y1+j) if s=='S' else (x0-j,y0,x1,y1) if s=='W' else (x0,y0,x1+j,y1)
    top=base+(N-1)*R.uniform(14,16)+ (0 if N>1 else 4)
    if N>1:
        K.box(up,X0,Y0,X1,Y1,base,top,ut,52,off=off)
        if j:                                                     # brackets under the jutting storey
            for q in range(4):
                t=(q+.5)/4
                if s=='S': px=x0+(x1-x0)*t; K.box('ahsap',px-.8,y1,px+.8,y1+j,base-3.5,base,(.6,.5,.42))
                if s=='E': py=y0+(y1-y0)*t; K.box('ahsap',x1,py-.8,x1+j,py+.8,base-3.5,base,(.6,.5,.42))
        if up=='siva' and R.random()<.8:                          # corner posts and a beam between the storeys
            for a,b in((X0,Y1),(X1,Y1),(X1,Y0)): K.box('ahsap',a-.9,b-.9,a+.9,b+.9,base,top,(.7,.58,.45))
            K.box('ahsap',X0-.5,Y0-.5,X1+.5,Y1+.5,base-.4,base+1.5,(.7,.58,.45))
    else: K.box('siva',x0,y0,x1,y1,base,top,tuple(c*tone for c in tint),52,off=off)
    sh=R.choice([None,None,(.75,.62,.5),(.7,1.0,.8),(.8,.95,1.25),(1.2,.6,.5)])
    for a,b,L,st in(((X0,Y1),(X1,Y1),X1-X0,s=='S'),((X1,Y1),(X1,Y0),Y1-Y0,s=='E')):
        dx,dy=(b[0]-a[0])/L,(b[1]-a[1])/L; pt=lambda t:(a[0]+dx*t,a[1]+dy*t); c=max(1,int(L/(12.5 if st else 17)))
        for f in range(N-1):
            zz=base+5+f*17
            if zz+9>top-1: break
            for i in range(c):
                t=L*(i+.5)/c
                if not st and R.random()<.3: continue
                K.window(pt(t-2.2),pt(t+2.2),zz,zz+8.5,.35,shutter=sh)
        aa,bb=((x0,y1),(x1,y1)) if dy==0 else ((x1,y1),(x1,y0)); pl=lambda t:(aa[0]+dx*t,aa[1]+dy*t); L0=math.hypot(bb[0]-aa[0],bb[1]-aa[1]); o=.3
        if st:
            t=L0*R.uniform(.3,.7); K.window(pl(t-3),pl(t+3),0,11.5,o,'ahsap',(.5,.38,.28))
            if N>2 and R.random()<.5 and n>1:                     # a shop: wide opening and an awning
                q=L0*.5; K.window(pl(q-L0*.36),pl(q+L0*.36),1.5,11,o); ex=9; nx,ny=-dy,dx; e0,e1=pl(q-L0*.4),pl(q+L0*.4); co=R.choice([(.95,.9,.8),(1.0,.45,.35),(.55,.75,.6),(.6,.6,.8)])
                K.f('siva',[(e0[0]+nx*ex,e0[1]+ny*ex,10.5),(e1[0]+nx*ex,e1[1]+ny*ex,10.5),(e1[0],e1[1],14.5),(e0[0],e0[1],14.5)],[(0,0),(.6,0),(.6,.2),(0,.2)],co)
        for i in range(max(1,int(L0/19))):
            t=L0*(i+.5)/max(1,int(L0/19)); 
            if R.random()<.55 and not(st and N>2): K.window(pl(t-1.6),pl(t+1.6),7,12.5,o)
    rt=R.uniform(.82,1.16); q=R.uniform(-.06,.08); K.hip('kiremit',X0,Y0,X1,Y1,top,min(X1-X0,Y1-Y0)*R.uniform(.27,.35),R.uniform(3.5,5.5),(rt*(1+q)*ROOF[0],rt*ROOF[1],rt*(1-q)*ROOF[2]),58,off,gable=1 if R.random()<.75 else .45)
    if R.random()<.7: cx,cy=X0+(X1-X0)*R.uniform(.25,.4),Y0+(Y1-Y0)*R.uniform(.25,.4); K.box('tas',cx-2.2,cy-2.2,cx+2.2,cy+2.2,top,top+min(w,d)*.33+7,(.9,.86,.8)); K.box('kiremit',cx-3,cy-3,cx+3,cy+3,top+min(w,d)*.33+7,top+min(w,d)*.33+8.4,(.8,.8,.8))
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
if 1:
    for h in J['houses']:
        K.lvl=new(h['b'],h['ks'],h['ku'])
        if h['ks']<=n and inside(h['u'],h['v']): house(h)
    for y in J['yards']:
        K.lvl=new(y['b'],y['ks'])
        if y['ks']>n or not inside((y['r'][0]+y['r'][2])/2,(y['r'][1]+y['r'][3])/2,140): continue
        if 'mosque' in y: mosque(y); continue
        R=random.Random(y['k']); u0,v0,u1,v1=y['r']; x,yy=C.scr((u0+u1)/2,(v0+v1)/2)
        if C.depth(x,yy)<60: continue
        m=u0+(u1-u0)*R.uniform(.35,.65); gwall(m,v0,m+2.6,v1,8)
        if v1-v0>70: q=v0+(v1-v0)*R.uniform(.35,.65); gwall(u0,q,m,q+2.6,8)
        for _ in range(max(1,int((u1-u0)*(v1-v0)/1100))): tree(R.choice(['servi','servi','cinar','cinar','cinar']),R.uniform(u0+8,u1-8),R.uniform(v0+8,v1-8),R.uniform(.55,.95))
# parcels and the square: a low kerb, cypresses at the corners
K.lvl=0; R=random.Random(2)
for p in J['parcels']:
    u,v=p['u'],p['v']; a=C.P_/2; K.lvl=0; gwall(u-a-4,v-a-4,u+a+4,v-a,7); gwall(u-a-4,v-a,u-a,v+a+4,7); gwall(u+a,v-a,u+a+4,v+a+4,3.4); gwall(u-a,v+a,u+a,v+a+4,3.4)
    K.lvl=new(p['id'],p['kp'])
    if n>=p['kp']: tree('servi',u-a-9,v-a-9,.8)
for h in J['houses']:
    K.lvl=new(h['b'],h['ks'])
    if h['ks']<=n and h['k']%9==0: tree('servi',h['u']+(h['w']/2+4)*(1 if h['side']=='E' else -1 if h['side']=='W' else .8),h['v']+(h['d']/2+4)*(1 if h['side']=='S' else -1 if h['side']=='N' else .8),.75)
K.lvl=0
# ---- the town wall
def citywall(c):
    st=(n>=c['ka'])+(n>=c['kb']); K.lvl=new(c['id'],c['ka'],c['kb']); HW=(15,36,58)[st]; TW=(9,15,19)[st]; g=[C.unwarp(*C.gnd(*p)) for p in c['p']]; off=0; z=HW; mm='tas' if st>1 else 'moloz'
    for (a,b),(e,d) in zip(g,g[1:]):
        L=math.hypot(e-a,d-b)
        if L<1: continue
        dx,dy=(e-a)/L,(d-b)/L; nx,ny=-dy*TW/2,dx*TW/2; o=1.2; a-=dx*o;b-=dy*o;e+=dx*o;d+=dy*o; q=[(a+nx,b+ny),(e+nx,d+ny),(e-nx,d-ny),(a-nx,b-ny)]
        K.wall(mm,q[0],q[1],0,z,(1,.98,.93),70,off/70); K.wall(mm,q[2],q[3],0,z,(1,.98,.93),70,off/70); K.wall(mm,q[1],q[2],0,z,(1,.98,.93),70); K.wall(mm,q[3],q[0],0,z,(1,.98,.93),70); K.f('kayrak' if st else 'moloz',[(*p,z) for p in q],[(p[0]/60,p[1]/60) for p in q],(.95,.93,.88))
        if st:
            k=max(1,round(L/13))
            for i in range(k):
                for sg in(1,-1):
                    t=L*(i+.5)/k; cx,cy=a+dx*t+nx*sg*.86,b+dy*t+ny*sg*.86; w=3.4; p=[(cx-dx*w-nx*.14,cy-dy*w-ny*.14),(cx+dx*w-nx*.14,cy+dy*w-ny*.14),(cx+dx*w+nx*.14,cy+dy*w+ny*.14),(cx-dx*w+nx*.14,cy-dy*w+ny*.14)]
                    for r in range(4): K.wall(mm,p[(r+1)%4],p[r],z,z+7.5,(1.03,1,.95),70)
                    K.f(mm,[(*r,z+7.5) for r in p],[(0,0),(.1,0),(.1,.05),(0,.05)],(1.05,1.02,.97))
        off+=L
    if st:                                                        # a tower at the start of every stretch
        for x,y in ([c['p'][0]] if abs(c['p'][0][0])>90 or c['p'][0][1]>0 else [])+([c['p'][-1]] if abs(c['p'][-1][0])<120 and c['p'][-1][1]>0 else []):
            u,v=C.unwarp(*C.gnd(x,y)); r=(0,16,23)[st]; h=HW+(0,12,24)[st]; K.box('tas',u-r,v-r,u+r,v+r,0,h,(1.02,1,.95),84); K.box('tas',u-r-1.5,v-r-1.5,u+r+1.5,v+r+1.5,h-9,h-7,(1.05,1.02,.97))
            for i in range(-2,3):
                for a,b in((i*r/2.3,r-1.5),(i*r/2.3,-r+1.5),(r-1.5,i*r/2.3),(-r+1.5,i*r/2.3)): K.box('tas',u+a-2.6,v+b-2.6 if abs(b)<r-2 else v+b-1.5,u+a+2.6,v+b+2.6 if abs(b)<r-2 else v+b+1.5,h,h+7.5,(1.05,1.02,.97),70)
            K.window((u-2,v+r),(u+2,v+r),h*.55,h*.55+9,.4,frame=None); K.window((u+r,v+2),(u+r,v-2),h*.55,h*.55+9,.4,frame=None)
for c in J['wall']: citywall(c)
K.lvl=0
# ---- the stores of the harbour, straight along the quay
def straight(x,y):
    w=C.warp(*C.unwarp(*C.gnd(x,y))); f=lambda p,q:(p*.70710678+q*.70710678,-p*.70710678+q*.70710678); K.warp=lambda p,q:(lambda a:(a[0]+w[0],a[1]+w[1]))(f(p,q))
for s in J['harbour']:
    if n<s['ks']: continue
    K.lvl=new(s['id'],s['ks'],s['ku']); w0=K.warp; straight(s['x'],s['y']); R=random.Random(s['k']); N=2 if n>=s['ku'] else 1; x=-84 if abs(s['x'])<500 else -62
    while x<(84 if abs(s['x'])<500 else 62)-10:
        w=R.uniform(36,52); w=min(w,(84 if abs(s['x'])<500 else 62)-x); w=w+0 if (84 if abs(s['x'])<500 else 62)-x-w>26 else (84 if abs(s['x'])<500 else 62)-x; d=R.uniform(50,58); h=18+(N-1)*15+R.uniform(-1,3); t=R.uniform(.82,.95); K.box('tas' if R.random()<.5 else 'moloz',x,-d,x+w-1,0,0,17,(t,t*.98,t*.93),70)
        if N>1: K.box('siva',x-.5,-d,x+w-.5,3,17,h,tuple(c*t for c in R.choice(PLASTER)),52); B.windows(K,(x,3),(x+w-1,3),21,30,max(2,int(w/13)),4.5)
        K.hip('kiremit',x,-d,x+w-1,3 if N>1 else 0,h,R.uniform(13,16),4,tuple(c*R.uniform(.95,1.1) for c in ROOF),58,R.random(),gable=.6); q=x+w/2; K.window((q-w*.3,0),(q+w*.3,0),0,12.5,.4,'cam',(.62,.46,.32)); c=R.choice([(.95,.9,.8),(1.0,.45,.35),(.55,.75,.6),(.6,.6,.8)]); K.f('siva',[(q-w*.38,11,11),(q+w*.38,11,11),(q+w*.38,.6,16),(q-w*.38,.6,16)],[(0,0),(.6,0),(.6,.2),(0,.2)],c); x+=w
    K.warp=w0
K.lvl=0
# ---- the quay: ashlar face, coping stones, bollards, steps and small boats
if win[3]>C.E.QUAYY-120:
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
                k=[(xa,ya*.5,-10),(xb,yb*.5,-10),(xb,yb,-3+abs(xb)/L_*4),(xa,ya,-3+abs(xa)/L_*4)]; K.f('ahsap',k if sg>0 else k[::-1],[(0,0),(.3,0),(.3,.1),(0,.1)],tuple(1.5*o for o in c)); k=[(p,q*.86,z) for p,q,z in k]; K.f('ahsap',k[::-1] if sg>0 else k,None,(1.3,1.05,.75)); k=[(xa,ya*1.06,k[3][2]+.5),(xb,yb*1.06,k[2][2]+.5),(xb,yb*.84,k[2][2]+.5),(xa,ya*.84,k[3][2]+.5)]; K.f('ahsap',k[::-1] if sg>0 else k,None,(1.9,1.5,1.05))
        for q in(-.2,.05,.28): K.box('ahsap',L_*q-1.2,-L_*.13,L_*q+1.2,L_*.13,-5.5,-4.6,(1.5,1.2,.85))
        K.f('ahsap',[(-L_/2,-L_*.12,-8),(L_/2,-L_*.05,-8),(L_/2,L_*.05,-8),(-L_/2,L_*.12,-8)][::-1],None,(1.2,.95,.7)); end()
    def f0(p,q,a): c,s=math.cos(a),math.sin(a); return p*c-q*s,p*s+q*c
    boat(-300,Yq+22,34,-math.pi/4+.12); boat(-262,Yq+30,28,-math.pi/4-.2,(1.0,.5,.4)); boat(285,Yq+22,34,-math.pi/4-.1,(.7,.9,.9)); boat(-1090,Yq+80,30,.3); boat(1100,Yq+40,30,1.2)
    if n>2: boat(330,Yq+34,30,-math.pi/4+.3); boat(-880,Yq+24,32,-math.pi/4); boat(850,Yq+26,30,-math.pi/4+.15,(1.0,.5,.4))
    if 1:                                                       # planes and goods along the quay
        for x in(-745,-455,-150,150,455,745): tree('cinar',*un(x,836),R.uniform(.75,.95))
        for i in range(46):
            x=R.choice((-300,-450,-160,160,300,450,-760,760,-860,860))+R.uniform(-48,48); y=R.uniform(952,990); u,v=un(x,y); q=R.random()
            if q<.4: B.crate(K,u,v,R.uniform(6,9))
            elif q<.65: B.barrel(K,u,v)
            elif q<.85: B.sack(K,u,v,1.1)
            else: B.jar(K,u,v,1.)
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
for _ in range(560):                                              # the woods outside
    x,y=R.uniform(-1400,1400),R.uniform(-1800,C.E.GATE[1]-40)
    if min(abs(x-p[0])+abs(y-p[1])*.6 for p in C.E.MAIN[0])>70: tree(R.choice(['servi','cinar','cinar']),*C.unwarp(*C.gnd(x,y)),R.uniform(.7,1.35))
for _ in range(170):
    x=R.choice((-1,1))*R.uniform(1185,1400); tree(R.choice(['servi','cinar']),*C.unwarp(*C.gnd(x,R.uniform(-1150,960))),R.uniform(.7,1.3))
proto={}
for kd in('servi','cinar'):
    for i in range(3):
        k=leaves(kd,i+5); k.mats=K.mats; k.tex=K.tex; c=bpy.data.collections.new(f'{kd}{i}'); k.build(f'{kd}{i}',c); proto[kd,i]=c
for i,(kd,u,v,s,lv) in enumerate(TREES):
    if not inside(u,v,80): continue
    q=R.uniform(.9,1.1); h=s*R.uniform(.9,1.1); w=R.uniform(0,6.28); u,v=C.warp(u,v)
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
im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(os.getcwd()+f'/r/zemin{n}.png'); L.new(im.outputs[0],b.inputs['Base Color']); bw=N.new('ShaderNodeRGBToBW'); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.6; bu.inputs['Distance'].default_value=.12; L.new(im.outputs[0],bw.inputs[0]); L.new(bw.outputs[0],bu.inputs['Height']); L.new(bu.outputs[0],b.inputs['Normal'])
SEA=-9.
def depths(X,Y):
    x=X[0]; co=np.array([C.E.coast(q) for q in x])[None]; qu=np.array([C.E.quay(q) for q in x])[None]; wide=np.array([1/(1+math.exp((abs(q)-C.E.HARB-30)/38)) for q in x])[None]; d=(Y-co)/C.K; qu=np.where(d>6,qu+(wide-qu)*np.clip((d-6)/60,0,1),qu); r=np.random.default_rng(3); bump=3*np.sin(X*.05+np.sin(Y*.04))+3*np.sin(Y*.083+X*.021)
    z=-np.clip((d+4)/9,0,1)*48*qu-np.clip((d+30)/190,0,1)*46*(1-qu)-np.clip((d-60)/500,0,1)*40
    dx,dy=X-C.E.PIRATE[0],(Y-C.E.PIRATE[1])/C.K; an=np.arctan2(dy,dx); il=np.hypot(dx,dy)/(C.E.ISLE*(1+.07*np.sin(3*an+1)+.05*np.sin(7*an))); zi=np.where(il<.9,0,-(il-.9)*95+bump*np.clip((il-.9)*8,0,1)*np.clip((1.6-il)*3,0,1)*.9)
    return np.maximum(z,np.where(il<1.9,zi,-200)),d,il
x=np.arange(win[0]-330,win[2]+331,6.); y=np.arange(win[1]-260,win[3]+420,3.); X,Y=np.meshgrid(x,y); Z,_,_=depths(X,Y); sheet('zemin',X,Y,Z,m)
if win[3]>C.E.QUAYY-80:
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
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.cycles.diffuse_bounces=2; S.render.threads_mode='FIXED'; S.render.threads=int(A.get('thr',4)); S.render.filepath=os.path.abspath(out); S.render.image_settings.file_format='PNG'

if PASS:                                                          # not a picture but a list: which level drew this point
    m=bpy.data.materials.new('sev'); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); at=N.new('ShaderNodeAttribute'); at.attribute_name='lvl'; ob=N.new('ShaderNodeObjectInfo'); ad=N.new('ShaderNodeVectorMath'); L.new(at.outputs['Color'],ad.inputs[0]); L.new(ob.outputs['Color'],ad.inputs[1]); L.new(ad.outputs[0],e.inputs[0]); L.new(e.outputs[0],o.inputs[0])
    zm=bpy.data.materials.new('zsev'); zm.use_nodes=True; N=zm.node_tree.nodes; L=zm.node_tree.links; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(os.getcwd()+f'/r/zsev{n}.png'); im.image.colorspace_settings.name='Non-Color'; im.interpolation='Closest'; L.new(im.outputs[0],e.inputs[0]); L.new(e.outputs[0],o.inputs[0])
    for me in bpy.data.meshes:
        if me.materials: me.materials[0]=zm if me.name.startswith('zemin') else m
    for ob in S.collection.objects:
        if ob.name!='t' and not ob.name.startswith('t.'): ob.color=(0,0,0,1)
    S.view_settings.view_transform='Raw'; S.view_settings.look='None'; S.view_settings.exposure=0; S.cycles.samples=1; S.cycles.use_denoising=False; S.cycles.pixel_filter_type='BOX'; S.cycles.filter_width=.01
bpy.ops.render.render(write_still=True); print('rendered',round(time.time()-t0,1))
