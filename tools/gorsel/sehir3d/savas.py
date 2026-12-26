# The fighters of the battle film in 3D, under the same sun: b3/bin/python v40/savas.py <out dir> [spp] [names]
# er_al / er_mavi: one row per soldier, fifteen pictures each: 0-5 walk, 6 stands, 7-9 strike, 10 struck, 11 down, 12 victory,
#   13-14: bow taking an arrow and nocking it, musket rammed (rod up, rod down), the rest guard and backhand
# er_al_arka: the same men going away from us: 0-5 walk, 6 stands, 7-9 strike, 10-11 load. Inside this file a pose is a number
#   as of old (0-3 walk, 4-11 the rest); the six steps are pose 0 with beden.POSE['gait'].
# agir_*: guns (0 ready, 1 firing, 2 wrecked, 3 loading); agir_*_yon: the same guns laid other ways, a row for each of LAID
#   (ready, firing, loading), the ways to the left are their mirror pictures; gemi_*: ships (two strokes of the oars, 2 shot to pieces);
#   gemi_*_yon: every ship laid thirteen ways (WAYS), whole and wrecked
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from insan import *
from mathutils import Matrix
import maket as MK, sur
from arac import Kit2
RED=((.86,.10,.075),(.42,.07,.06),(1.2,.84,.3)); BLUE=((.085,.20,.46),(.05,.10,.24),(.95,.93,.88))      # coat, dark, trim
STEEL=(8,8,8)
CW,CH,TALL=176,168,70
WALK=(1.25,.35,-1.25,-.35)
def saber(K,h,a,y=0.,L=19):                                                     # from the hand h, a = the angle above the horizon
    h=Vector(h); p=lambda r,q:tuple(h+Vector((r*math.cos(a+q),y*r/L,r*math.sin(a+q)))); tube(K,'demir',[p(1.2,0),p(L*.35,-.05),p(L*.65,.0),p(L*.88,.12),p(L*1.02,.24)],[.8,.85,.95,.8,.12],STEEL,8,.3,(0,0,1) if abs(math.cos(a))>.7 else (1,0,0)); n=Vector((-math.sin(a),0,math.cos(a))); tube(K,'altin',[tuple(h+n*2.1+Vector((.6,0,0))),tuple(h),tuple(h-n*2.1+Vector((.6,0,0)))],[.45,.6,.45],(1,1,1),7); tube(K,'deri',[p(0,0),p(-2.4,.0)],[.6,.75],(.15,.09,.06),7)
def shield(K,x,y,z,t,r=6.6):
    """A round wicker shield bound with silk, a gilt boss in its middle."""
    R=[(r,0,mul(t,.5)),(r*.96,.7,(1.25,1.0,.5)),(r*.86,1.15,t),(r*.62,1.7,(1.3,1.12,.8)),(r*.52,1.9,t),(r*.30,2.2,None),(r*.2,3.3,None),(0,3.7,None)]; n=26
    for (a,b,c),(d,e,_) in zip(R,R[1:]):
        for i in range(n):
            u,v=2*math.pi*i/n,2*math.pi*(i+1)/n; P=[(x+b,y+a*math.cos(u),z+a*math.sin(u)),(x+b,y+a*math.cos(v),z+a*math.sin(v)),(x+e,y+d*math.cos(v),z+d*math.sin(v)),(x+e,y+d*math.cos(u),z+d*math.sin(u))]; K.f('bez' if c else 'altin',P if d else P[:3],None,c or (1,1,1))
    K.f('bez',[(x,y+r*math.cos(-a),z+r*math.sin(-a)) for a in [i*math.pi/13 for i in range(26)]],None,mul(t,.3))
# the near arm (elbow, hand) in the ten pictures: carry x4, back, forward, half, struck, down, up
A_SW=[((1,7,24),(5,7,20))]*4+[((-1,8.5,34),(-1,8,41)),((6,7,29),(12,6,27)),((4,8,30),(9,7,32)),((-3,8,33),(-5,9,38)),((-2,8,32),(-3,9,39)),((1.5,8,35),(2.4,7,43)),((4,8,29),(10,3,31)),((3,5,31),(9,-1,34))]
G_SW=[1.15,1.05,1.15,1.05,2.2,-.25,.7,2.5,2.,1.5,1.9,1.1]
def front(K,T,i,hat,beard,sash,vest=None,trous=None,sh=True,mail=False,spear=False,arm=None):
    st=WALK[i] if i<4 else (.9,1.6,1.1,.3,.5,.4,.9,1.3)[i-4]
    if spear:
        H=[(5,6.6,24)]*4+[(-4,8,27),(11,6.6,28),(3,7.6,28),(-3,9,30),(-3,9,33),(2.4,7,43),(5,6.6,30),(7,6.6,26)]; H=H[i]; E=((H[0]*.35-1),8,(H[2]+27)*.5-2 if H[2]<35 else 35); near=(E,H)
    else: near=A_SW[i]
    far=((3,-6.5,24),(7.6,-4,24.5)) if i not in(7,8,9) else ((1.5,-7.4,34),(1.4,-8,41)) if i==9 else ((-3,-8,27),(-4,-10,31))
    man(K,T[0],trous or T[1],hat,beard,sash,vest=vest,arms=(far,near),step=st,boot=(.62,.17,.10) if hat[0]=='bork' else LEA,trim=GOLDEN if hat[0]=='bork' else None)
    if mail: K.lathe('bez',0,0,[(5.2,20.5),(5.5,25),(5.5,28.3),(4.1,31.4)],16,(.34,.36,.4)); [pipe(K,'demir',(0,s*4.9,29.6),(.3,s*6.6,28.),2.5,(3.4,3.5,3.8),1.8,9) for s in(-1,1)]
    h=near[1]
    if spear:
        if i<4 or i==9: mizrak(K,(h[0]+.6,h[1],h[2]-22),(h[0]-1.4,h[1],h[2]+(30 if i<4 else 18)))
        else: d=(-.05,.02,.1,.6,.9,0,.5,-.25)[i-4]; c,s=math.cos(d),math.sin(d); mizrak(K,(h[0]-17*c,h[1],h[2]-17*s),(h[0]+(19 if i!=5 else 16)*c,h[1],h[2]+19*s))
    elif arm: arm(K,h,i)
    else: saber(K,h,G_SW[i])
    if sh and i!=8: shield(K,8.6 if i not in(7,9) else 2.,-4.4 if i not in(7,9) else -9,24. if i not in(7,9) else 33 if i==7 else 42,T[0])
def shooter(K,T,i,hat,beard,kind,sash=None,vest=None,trous=None):
    """Bow or musket: carried on the march, then drawn or levelled."""
    st=WALK[i] if i<4 else (.8,.8,.6,.3,.5,.4,.6,.7)[i-4]; bow=kind=='yay'
    if i==10 and bow: far,near=((4,-6,28),(10,-4,29)),((-4,8,34),(-6,2,37))
    elif i==11 and bow: far,near=((5,-5,29),(12,-3.4,30.4)),((1,8,30),(7,3,30.6))
    elif i in(10,11): far,near=((4,-6,25),(7.4,-1.6,23)),(((3,8,33),(8,4,46)) if i==10 else ((3,8,30),(8,4,38)))
    elif i<4 or i==6: far,near=((3,-6.4,24),(8,-4.4,25)),((2,7,24),(6,4.5,26))
    elif i in(4,5): far,near=((6,-5,30),(13.5,-3,31.5)),(((-2,9,31),(1.5,6,32)) if i==4 or not bow else ((-4,9,33),(-4,8.4,33)))
    elif i==9: far,near=((1.5,-7.4,34),(1.6,-7,42)),((1.5,7.6,34),(2,7.4,41))
    else: far,near=((-3,-8,27),(-4,-10,31)),((-2,8,32),(-3,9,38))
    man(K,T[0],trous or T[1],hat,beard,sash,vest=vest,arms=(far,near),step=st)
    if bow:
        c=Vector(far[1]); n=8; R_b=13; drawn=i==4
        P=[tuple(c+Vector((4.6*math.cos(a)-3.6-(1.6 if drawn else 0)*abs(math.sin(a)),0,R_b*math.sin(a)))) for a in [(-1.35+2.7*k/n) for k in range(n+1)]]
        [pipe(K,'bez',a,b,.75,(.62,.28,.1),None,6) for a,b in zip(P,P[1:])]; s=near[1] if drawn else tuple((Vector(P[0])+Vector(P[-1]))/2); [pipe(K,'bez',p,s,.16,(1.6,1.5,1.3),None,4) for p in(P[0],P[-1])]
        if drawn: pipe(K,'bez',s,tuple(c+Vector((3,0,0))),.3,(1.6,1.3,.8),None,5); pipe(K,'demir',tuple(c+Vector((3,0,0))),tuple(c+Vector((6,0,0))),.7,STEEL,.1,5)
        if i==11: pipe(K,'bez',tuple(Vector(near[1])),tuple(c+Vector((4,0,0))),.3,(1.6,1.3,.8),None,5); pipe(K,'demir',tuple(c+Vector((4,0,0))),tuple(c+Vector((7,0,0))),.7,STEEL,.1,5)
        pipe(K,'bez',(-6.6,2,19),(-7.6,-3,33),2.2,LEA,2.6,9); [pipe(K,'bez',(-7.6+j*.6,-3+j*.5,33),(-7.8+j*.8,-3.6+j*.8,38.5),.5,(1.5,1.4,1.3),.8,5) for j in range(-1,3)]
    else:
        if i<4: musket(K,(6.,5.4,22),(-9,6.6,46))
        elif i in(4,5): musket(K,(-5,4.6,30.6),(25,-3.4,32.6))
        elif i in(10,11): musket(K,(8.4,0,.5),(8.4,0,40)); h=46 if i==10 else 38; pipe(K,'demir',(8.4,.4,h-14),(8.4,.4,h+13),.45,STEEL,None,5)
        elif i==6: musket(K,(8.4,0,.5),(8.4,0,44)); pipe(K,'bez',(8.6,.6,40),(8.8,.6,54),.35,LEA,None,5)
        elif i==9: musket(K,(-9,0,41),(15,0,45))
        else: musket(K,(7,-10,18),(-12,-12,44))
def grenadier(K,T,i):
    h=A_SW[i]; near=h if i not in(5,6) else ((5,8,33),(11,7,37)); st=WALK[i] if i<4 else (.8,1.5,.9,.3,.5,.4,.8,.8)[i-4]
    man(K,T[0],T[1],('sarik',WHITE),BLK,LEA,vest=(.3,.24,.2),arms=(((3,-6.4,24),(7,-3.6,24)),near),step=st); p=near[1]
    if i in(0,1,2,3,4,9): ball(K,p[0]+1,p[1],p[2]+3.4,3.2,(.14,.14,.15)); pipe(K,'bez',(p[0]+1,p[1],p[2]+6),(p[0]+2,p[1],p[2]+8.6),.35,(1.4,1.1,.6),None,5)
    ball(K,-4,-5.6,17,3.4,LEA)
def pick(K,h,i):
    a=(1.2,1.1,1.2,1.1,2.1,-.5,.9,2.4,2.,1.5,1.7,1.)[i]; h=Vector(h); t=h+Vector((15*math.cos(a),0,15*math.sin(a))); b=h-Vector((9*math.cos(a),0,9*math.sin(a))); pipe(K,'bez',tuple(b),tuple(t),.8,LEA,None,6); n=Vector((-math.sin(a),0,math.cos(a))); q=Vector((math.cos(a),0,math.sin(a)))
    pipe(K,'demir',tuple(t),tuple(t+n*7-q*1.6),1.2,STEEL,.2,6); pipe(K,'demir',tuple(t),tuple(t-n*7-q*1.6),1.2,STEEL,.4,6)
def support(K,T,i,cook):
    st=WALK[i] if i<4 else .5; near=A_SW[i] if 7<=i<10 else ((2,7,24),(7,5.5,25)); far=((2.4,-6.4,24.6),(6,-4.6,24)) if i!=9 else ((1.5,-7.4,34),(1.4,-8,41))
    if cook: man(K,WHITE,T[1],('bork',WHITE),BLK,T[0],arms=(far,near),step=st); h=near[1]; pipe(K,'bez',(h[0]-3,h[1],h[2]-8),(h[0]+2,h[1],h[2]+16),.7,LEA,None,6); ball(K,h[0]+2.6,h[1],h[2]+17,2.6,(.95,.6,.3),.7)
    else: man(K,T[0],T[1],('sarik',WHITE),GREY,WHITE,long=True,arms=(far,near),step=st); K.box('bez',5,-8,11,-3,16,21,(.6,.36,.2)); K.box('bez',4.8,-8.2,11.2,-2.8,21,21.8,WHITE)
RUN=[((11,2),(7,7),(-9,3),(-5,0)),((4,0),(12,3),(-11,6),(-10,2)),((-5,0),(3,0),(-1,8),(-8,7)),((-9,3),(-6,1),(8,5),(3,7)),((-2,9),(-8,5),(9,0),(9,2)),((6,9),(0,9),(1,0),(6,0))]      # six moments of a gallop: x and lift of the hooves
def steed(K,i,t,T,mane):
    """The horse in this pose with its cloth and saddle; returns how much higher the rider sits."""
    g=beden.POSE['gait']; rear=0.
    if g: n=int(round(g[0]*6))%6; legs=RUN[n]; up=(0,.6,1.6,2.6,1.6,.4)[n]
    else: legs={4:((9,13),(5,15),(3,0),(1,0)),9:((9,14),(5,16),(3,0),(1,0)),5:((7,3),(4,0),(-3,0),(-6,0))}.get(i,((1,0),(4,5),(-1,0),(-3,0)) if i<4 else ((3,0),(-2,0),(1,0),(-3,0))); up=0; rear=6 if i in(4,9) else 0
    beden.horse(K,legs,t,mane,rear,up); q=(rear*.5+up)
    loft(K,'bez',[(-1,0,15.5+q,8.6,7.2,.02,9,0),(-1,0,20+q,8.4,7.5,.02,9,1),(-1,0,27+q,7.6,6.6),(-1,0,30.6+q,6.6,4.2),(-1,0,31.2+q,0,0)],T[0],30,lambda a,j:(1.2,.84,.3) if j<.12 else None); tube(K,'deri',[(-7,0,32.4+q),(-4,0,30.9+q),(2,0,30.9+q),(5.4,0,33.6+q)],[1.6,3.,2.8,1.1],(.32,.12,.07),12,.55)
    tube(K,'altin',[(12.6,-5.2,25+q*1.6),(16.6,0,23.4+q*1.7),(12.6,5.2,25+q*1.6)],[.35,.5,.35],(1,1,1),6)
    return q
def rider(K,T,i,heavy):
    zo=steed(K,i,((.50,.25,.13) if heavy else (.92,.87,.80)),T,((.07,.055,.05) if heavy else (.42,.38,.35))); K.zo=zo+12.5
    near=[((1,8,27),(5,8,24))]*4+[((-1,8.5,34),(-1,8,41)),((6,8,28),(12,8,24)),((4,8,30),(10,8,30)),((-3,8,33),(-5,9,38)),((-3,8,33),(-5,9,38)),((1.5,8,35),(2.4,7,43)),((4,8,29),(10,4,31)),((3,5,31),(9,0,34))]; far=((4,-6,24),(9,-3,24))
    if heavy: man(K,T[0],T[1],('migfer',0),BLK,(1.45,1.0,.35),vest=None,arms=(far,near[i]),ride=True); K.lathe('bez',0,0,[(5.2,18.5),(5.6,25),(5.6,28.3),(4.1,31.4)],16,(.5,.53,.58)); [pipe(K,'demir',(0,s*4.9,29.6),(.3,s*6.8,27.6),2.7,(3.6,3.7,4.),1.8,9) for s in(-1,1)]
    else:
        man(K,(1.3,.85,.4),T[1],('fes',T[0]),BLK,T[0],vest=T[0],arms=(far,near[i]),ride=True); [pipe(K,'bez',(-1,s*2,40),(-5,s*8,52),1.6,(1.4,1.3,1.1),.3,7) for s in(-1,1)]
        r=random.Random(3); [ball(K,-4.6+r.uniform(-.8,.8),r.uniform(-4,4),r.uniform(17,30),1.,(.1,.07,.05)) for _ in range(12)]; K.lathe('bez',-1.6,0,[(5.4,15),(5.4,24),(4.8,30)],14,(1.35,.85,.35))
    i==8 or saber(K,near[i][1],[.9,.8,.9,.8,2.2,-.35,.6,2.4,2.4,1.4,1.9,1.1][i],0,21); K.zo=0
import random
ROWS=['azap','yeniceri','kemankes','tufekci','humbaraci','lagimci','asci','cerrah','sipahi','deli']
POSES=[('g',k/6) for k in range(6)]+[1,4,5,6,7,8,9,10,11]
def soldier(id_,T,i):
    """i: a pose of old, or ('g', moment of the step)."""
    if isinstance(i,tuple):
        f,_=soldier(id_,T,0); ph=i[1]
        def step_(K): beden.POSE['gait']=(ph,'yuru'); f(K); beden.POSE['gait']=None
        return step_,None
    d=dict(azap=lambda K:front(K,((.95,.86,.68),T[1],T[2]),i,('dolama',(1.25,1.2,1.08)),BLK,T[0],vest=T[0],sh=True,spear=True),
     yeniceri=lambda K:front(K,T,i,('bork',WHITE),None,T[2],trous=(.20,.27,.46) if T is RED else (.95,.86,.70),sh=False),
     kemankes=lambda K:shooter(K,((.20,.34,.17),T[1],T[2]),i,('dolama',(1.2,1.15,1.02)),BLK,'yay',sash=T[0],trous=(.62,.52,.38)),
     tufekci=lambda K:shooter(K,T,i,('sarik',T[0]),BLK,'tufek',sash=T[2],vest=(.12,.15,.3) if T is RED else (.4,.12,.1)),
     humbaraci=lambda K:grenadier(K,T,i), lagimci=lambda K:front(K,((1.05,.82,.55),(.4,.3,.22),T[2]),i,('takke',T[0]),BLK,T[0],vest=(.5,.34,.2),sh=False,arm=pick),
     asci=lambda K:support(K,T,i,1), cerrah=lambda K:support(K,T,i,0), sipahi=lambda K:rider(K,T,i,1), deli=lambda K:rider(K,T,i,0))
    return d[id_],({7:'fall',8:'down'} if id_ not in('sipahi','deli') else {7:'kneel',8:'roll'}).get(i)
# ---- guns: two gunners by the piece
def gun(K,T,i,L,big):
    if i==2:
        pipe(K,'bakir',(-14,2,4),(12,8,5),4.6*L,(1.1,.9,.6),3.6*L,14); [pipe(K,'ahsap',a,b,1.6,(.7,.5,.35),None,6) for a,b in(((-16,-10,1),(10,-4,2)),((-6,-14,1),(4,8,6)),((8,-12,1),(20,0,1)))]; wheel(K,16,-9,2,8*L,1); [ball(K,-10+q*7,12,2.4,2.4,(.2,.2,.21)) for q in range(3)]; return
    r=-6 if i==1 else 0; a=(-17+r,0,14*L); b=(24+r,0,(19 if big else 20)*L); pipe(K,'bakir',a,b,6.2*L,(.66,.92,1.0),4.5*L,18); pipe(K,'bakir',(a[0]-2,0,a[2]),(a[0]+3,0,a[2]+.4),7*L,(.5,.7,.75),7*L,18); pipe(K,'bakir',(b[0]-3,0,b[2]-.3),(b[0]+1,0,b[2]),5.8*L,(.5,.7,.75),5.8*L,18); pipe(K,'bez',(b[0]+.9,0,b[2]),(b[0]+1.4,0,b[2]),3.1*L,(.03,.03,.03),None,14); pipe(K,'bakir',(r-1,0,16*L),(r+3,0,16.4*L),6.9*L,(.75,1.05,1.1),6.9*L,18)
    [K.box('ahsap',-26*L+r,s*6.4*L-1.6,14*L+r,s*6.4*L+1.6,7*L,12*L,(1.15,.75,.45)) for s in(-1,1)]; [wheel(K,(4 if big else 2)+r,s*10*L,9.5*L,9.5*L) for s in(-1,1)]
    if big: [wheel(K,-18+r,s*10*L,7*L,7*L) for s in(-1,1)]
    [ball(K,-30+(q%3)*5.4+(q//3)*2.6,17+(q//3)*1.,2.6+(q//3)*4.2,2.7,(.2,.2,.21)) for q in range(5)]
def wheel(K,x,y,z,r,flat=0):
    p=lambda a,q:(x+q*math.cos(a),y,z+q*math.sin(a)) if not flat else (x+q*math.cos(a),y+q*math.sin(a),z); n=14; A=[2*math.pi*k/n for k in range(n+1)]; [pipe(K,'ahsap',p(a,r),p(b,r),1.3,(.85,.55,.35),None,6) for a,b in zip(A,A[1:])]; [pipe(K,'ahsap',p(a,0),p(a,r),.8,(1.1,.75,.45),None,5) for a in A[:-1:2]]; ball(K,x,y,z,2.2,(3,3,3),1.,'demir')
def sling(K,T,i):
    w=(1.25,.85,.5)
    if i==2: [pipe(K,'ahsap',a,b,1.9,w,None,7) for a,b in(((-18,-8,1),(16,-2,3)),((-10,10,1),(12,-10,6)),((4,12,1),(22,2,1)),((-20,4,1),(0,8,10)))]; wheel(K,14,-9,2,6,1); return
    [K.box('ahsap',-22,s*9-1.6,22,s*9+1.6,5,8.6,w) for s in(-1,1)]; [K.box('ahsap',x-1.6,-10,x+1.6,10,5.4,8.2,w) for x in(-20,0,20)]; [wheel(K,x,s*12,5.6,5.6) for x in(-16,16) for s in(-1,1)]
    [(pipe(K,'ahsap',(-10,s*8,8),(2,s*7,33),1.7,w,None,7),pipe(K,'ahsap',(16,s*8,8),(2,s*7,33),1.7,w,None,7)) for s in(-1,1)]; pipe(K,'ahsap',(2,-9,33),(2,9,33),1.8,w,None,8)
    a=(2.75 if i in(0,3) else 1.15); t=(2+27*math.cos(a),0,14+27*math.sin(a)) if i in(1,2) else (-25,0,24); pipe(K,'ahsap',(2,0,11),t,1.9,(1.35,.95,.6),1.5,8); pipe(K,'bez',(2,-7,11),(2,7,11),3.4,(1.1,.85,.55),None,10); ball(K,t[0],0,t[2]+1,4.4,(.9,.6,.35),.6)
    if i==0: ball(K,t[0],0,t[2]+4.6,4.2,(.95,.92,.86))
def crew(K,T,i,x,y,r=0):
    if i==2: return
    w=K.warp; K.warp=lambda a,b:w(a+x,b+y); arms=(((5,-5,30),(11,-3,30)),((4,8,28),(10,6,29))) if r==0 else (((1.5,-7,33),(1,-6,41)),((1.5,7,33),(1,6,41))) if i==1 else ('swing','front')
    if r==0 and i==3:                                                                # round to the muzzle with the rammer
        K.warp=lambda a,b:w(38-a,3-b); man(K,T[0],T[1],('takke',T[0]),BLK,T[2],vest=(.3,.22,.18),arms=(((5,-5,29),(10,-2,26)),((3,8,28),(6,3,25))),step=.9); pipe(K,'bez',(-9,1,26),(20,1,21.5),.8,LEA,None,6); ball(K,-9,1,26,2.4,(.9,.8,.65)); K.warp=w; return
    man(K,T[0],T[1],('sarik' if r else 'takke',WHITE if r else T[0]),BLK,T[2],vest=(.3,.22,.18),arms=arms,step=.7)
    if r==0: pipe(K,'bez',(10,1,29.5),(24,1,24),.7,LEA,None,6); (i==0 and ball(K,25,1,23.6,2.6,(.9,.75,.55)))
    K.warp=w
HEAVY=['topcu','sahi','mancinik']
def heavy(id_,T,i):
    def f(K):
        w=K.warp
        if id_=='mancinik': sling(K,T,i); crew(K,T,i,-32,12,1)
        else: gun(K,T,i,1. if id_=='topcu' else 1.32,id_=='sahi'); crew(K,T,i,-34 if id_=='topcu' else -44,-8,1); crew(K,T,i,-22,19,0)
    return f,None
# ---- ships
def flagat(K,x,z,t): K.f('bez',[(x,0,z),(x+22,3,z-3),(x+22,3,z-13),(x,0,z-12)],None,t)
def ship(id_,T,i):
    def f(K):
        cl=(1.12,1.06,.92); st=T[0]; wood=(2.1,1.35,.85); L,W_,H,ms,oars,guns=dict(ates_kayigi=(92,11,15,[],5,0),cektiri=(118,12,17,[(4,66,58)],6,0),kadirga=(158,16,20,[(-30,72,54),(26,84,66)],9,2),bastarda=(182,20,25,[(-46,82,58),(10,102,76),(58,74,48)],11,4),mavna=(150,27,30,[(-26,72,56),(26,84,64)],0,6),kalyon=(178,29,38,[(-48,84,54),(4,108,72),(54,88,54)],0,8),levazim=(134,24,26,[(-24,66,52),(24,78,60)],0,0))[id_]
        P=MK.hull(K,L,W_,H,wood,T[0] if id_!='levazim' else (1.2,1.,.7),-9)
        hurt=i==2; oar=(9,-7,3)[i]
        if hurt: cl=(.72,.66,.54); oars=max(0,oars-3); [ball(K,x,W_*.92,H*z,r_,(.03,.025,.02)) for x,z,r_ in((-L*.16,.55,4.4),(L*.12,.7,3.6),(L*.27,.45,3.8))]; [pipe(K,'ahsap',(-L*.2+j*9,(-1)**j*6-6,H*.72),(-L*.2+j*9+12,(-1)**j*5+7,H*.8+2),1.3,(.45,.3,.2),None,6) for j in range(5)]
        for j_,(x,h,w) in enumerate(ms):
            if hurt and j_==len(ms)-1:                                                       # this one has gone overboard
                pipe(K,'ahsap',(x,0,6),(x,0,20+h*.3),1.9,(.9,.62,.4),1.6); pipe(K,'ahsap',(x+1,2,20+h*.3),(x+h*.36,W_+16,2),1.5,(1.,.7,.45),1.,7); K.f('siva',[(x+4,6,20+h*.22),(x+h*.3,W_+12,8),(x+h*.12,W_+20,-2),(x-10,W_*.8,H)],None,cl); continue
            if hurt: h*=.92; w*=.74
            pipe(K,'ahsap',(x,0,6),(x,0,20+h),1.9,(1.2,.9,.62),1.2)
            if id_=='kalyon':
                for z,s in((22,1.),(22+h*.42,.78),(22+h*.74,.5)): square(K,x,z,w*s,h*(.38 if s>.6 else .22),cl if s<1 or x else cl,st if s==1. else None)
            else: MK.lateen(K,x,19,w,h,cl,st)
            flagat(K,x,24+h,st)
        if ms: pipe(K,'ahsap',(L/2-6,0,H*.9),(L/2+20,0,H*1.4),1.4,(1.2,.9,.62),.9)
        a=-L/2
        if id_ in('kalyon','mavna','levazim'): q=W_*.62; K.box('ahsap',a+3,-q,a+L*.17,q,H*.6,H*1.4,(1.1,.8,.55),30); K.hip('kumas' if id_=='bastarda' else 'ahsap',a+3,-q,a+L*.17,q,H*1.4,6,1.5,(1.,.7,.5)); [K.window((x-2.6,q),(x+2.6,q),H*.8,H*1.2,.5,'cam',(1.2,.9,.5)) for x in(a+9,a+L*.17-6)]; K.lathe('altin',a+2,0,[(1.4,H*1.4),(2.6,H*1.4+3),(1.4,H*1.4+6),(0,H*1.4+9)],8)
        if id_ in('cektiri','kadirga','bastarda'): MK.awning(K,a+3,a+L*(.15 if id_=='cektiri' else .2),W_*.66,H*1.32,H*.42,cl if hurt else (1.15,1.1,.98),st)
        if id_!='ates_kayigi': MK.stern(K,P,H,T[0] if id_!='levazim' else (1.2,1.,.7),dict(kalyon=4,mavna=3,bastarda=3,kadirga=2,levazim=2).get(id_,1),1.25 if id_=='kalyon' else 1.)
        s_=oar
        for k in range(oars): x=-L*.3+k*L*.62/max(1,oars-1); [pipe(K,'ahsap',(x,s*W_*.8,H*.6),(x+s_,s*(W_+21),-7+(2 if i else 0)),.8,(1.6,1.25,.9),None,5) for s in(-1,1)]
        for k in range(guns): x=-L*.24+k*L*.5/max(1,guns-1); [pipe(K,'bakir',(x,s*W_*.86,H*.52),(x,s*(W_+7),H*.55),2.1,(1.2,1,.7),1.8,8) for s in(-1,1)]
        if id_=='ates_kayigi':
            r=random.Random(5); [pipe(K,'ahsap',(r.uniform(-26,18),r.uniform(-6,6),8),(r.uniform(-26,18),r.uniform(-6,6),20),1.5,(.6,.4,.28),None,6) for _ in range(16)]; [barrel_(K,x,y) for x,y in((-20,3),(-8,-3),(6,3),(18,-2))]
        elif id_=='levazim': [(K.box('ahsap',-8+j*9,(-1)**j*6-4,0+j*9,(-1)**j*6+4,H*.62,H*.62+8,(1.35,.95,.6),20)) for j in range(4)]
        else: [guard(K,-L*.2+j*L*.13,((-1)**j)*W_*.35,H*.62,T) for j in range(6 if L>130 else 4)]
    return f,None
def barrel_(K,x,y): K.lathe('ahsap',x,y,[(3.4,9),(4.3,14),(3.4,19),(0,19)],12,(1.1,.7,.42))
def guard(K,x,y,z,T): K.lathe('bez',x,y,[(3,z),(3.4,z+10),(1.4,z+13)],8,T[0]); K.lathe('bez',x,y,[(1.4,z+13),(2.3,z+15.4),(1.2,z+17.6)],8,SKIN); K.lathe('bez',x,y,[(2.4,z+16.6),(2.4,z+18.6),(0,z+19.8)],8,WHITE)
def square(K,x,z,w,h,t,stripe):
    o=K.warp; c_,s_=math.cos(.85),math.sin(.85); K.warp=lambda a,b:o(x+(a-x)*c_-b*s_*-1,(a-x)*-s_+b*c_); square_(K,x,z,w,h,t,stripe); K.warp=o
def square_(K,x,z,w,h,t,stripe):
    n=8; y0=lambda s:w*.5*(2*s-1); B=lambda s,r:(x+9*math.sin(math.pi*(.15+.75*r))*math.sin(math.pi*(.1+.8*s)),y0(s),z+h*(1-r)); pipe(K,'ahsap',(x,-w*.54,z+h),(x,w*.54,z+h),1.1,(1.3,.95,.6),None,7)
    for i in range(n):
        for j in range(n): q=[B(i/n,j/n),B(i/n,(j+1)/n),B((i+1)/n,(j+1)/n),B((i+1)/n,j/n)]; tt=stripe if stripe and i in(3,4) else t; K.f('siva',q,[(i/n,j/n),(i/n,(j+1)/n),((i+1)/n,(j+1)/n),((i+1)/n,j/n)],tt)
FLEET=['cektiri','kadirga','bastarda','kalyon','mavna','ates_kayigi','levazim']
def sheet2(name,who,cw,ch,cols,tall,foot=12,turn=17.,px=1.):
    """Every figure in its own cell, its feet `foot` pixels above the lower edge."""
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; rows=(len(who)+cols-1)//cols; e=math.asin(C.K); view=Vector((1,-1,0)).normalized(); d=view*math.cos(e)+Vector((0,0,math.sin(e))); up=(Vector((0,0,1))-d*d.z).normalized(); right=Vector((1,1,0)).normalized(); u=tall*math.cos(e)*SC/(ch-foot-4)
    base=None; ways=lambda t,a=0:(lambda x,y,a=math.radians(t):(lambda p:((p[0]+p[1])*.7071,(-p[0]+p[1])*.7071))((x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a)))); w=ways(turn if not isinstance(turn,list) else 0); hx,hy=w(1,0); head=Vector((hx,-hy,0)).normalized(); Z=Vector((0,0,1))
    for i,(f,pose) in enumerate(who):
        K=Kit2({k:D+k+'.png' for k in('ahsap','siva')})
        if base: K.mats=base
        K.warp=ways(turn[i]) if isinstance(turn,list) else w; f(K); o=K.build(name+str(i)); base=K.mats; c,r=i%cols,i//cols; at=right*((c+.5)*cw-cols*cw/2)*u+up*((rows*ch/2-(r+1)*ch+foot))*u
        M=Matrix.Identity(4)
        if pose=='fall': M=Matrix.Translation(head*.6)@Matrix.Rotation(math.radians(34),4,Z.cross(-head))
        if pose=='down': M=Matrix.Translation(head*2.2+Z*.5)@Matrix.Rotation(math.radians(86),4,Z.cross(-head))
        if pose=='kneel': M=Matrix.Translation(Z*-.2)@Matrix.Rotation(math.radians(20),4,Z.cross(head))
        if pose=='roll': M=Matrix.Translation(Vector((1,-1,0)).normalized()*-3.6+Z*.8)@Matrix.Rotation(math.radians(80),4,Z.cross(Vector((1,-1,0)).normalized()))
        for q in o:
            q.matrix_world=Matrix.Translation(at)@M
        beden.cloth(base); beden.finish(o)
    sahne(S,.45); S.render.film_transparent=True; cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'; W,H=cols*cw,rows*ch; cam.data.sensor_fit='HORIZONTAL'; cam.data.ortho_scale=W*u; cam.location=d*400; cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=2000
    S.render.resolution_x,S.render.resolution_y=int(W*px),int(H*px); S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=False; S.cycles.max_bounces=4; S.render.threads_mode='FIXED'; S.render.threads=int(os.environ.get('THR','4')); S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{name}.png'); bpy.ops.render.render(write_still=True); print('oldu',name,flush=True)
SETS={}; WHO=os.environ.get('WHO','').split() or ROWS
for tn,T in(('al',RED),('mavi',BLUE)):
    SETS['er_'+tn]=lambda n,T=T:sheet2(n,[soldier(r,T,i) for r in WHO for i in POSES],CW,CH,15,TALL,20,26.,px=PX)
    SETS['er_'+tn+'_arka']=lambda n,T=T:sheet2(n,[soldier(r,T,i) for r in WHO for i in POSES[:10]+POSES[13:]],CW,CH,12,TALL,20,-52.,px=PX)
    SETS['agir_'+tn]=lambda n,T=T:sheet2(n,[heavy(r,T,i) for r in HEAVY for i in range(4)],288,176,4,77,20,px=PX)
    SETS['agir_'+tn+'_yon']=lambda n,T=T:sheet2(n,[heavy(r,T,i) for r in HEAVY for _ in LAID for i in(0,1,3)],256,216,3,77,60,[t for _ in HEAVY for t in LAID for _ in range(3)],px=PX)
    SETS['gemi_'+tn]=lambda n,T=T:sheet2(n,[ship(r,T,i) for r in FLEET for i in range(3)],448,352,3,180,56,14.,px=PX)
    SETS['gemi_'+tn+'_yon']=lambda n,T=T:sheet2(n,[ship(r,T,i) for r in FLEET for i in(0,2) for _ in WAYS],448,392,len(WAYS),159,134,list(WAYS)*14,px=PX*4/7)
SETS['deneme']=lambda n:sheet2(n,[ship(r,RED,0) for r in FLEET[:5] for _ in range(3)],448,392,3,159,134,[-60,-15,-150]*5,px=.7)      # a look at the sterns
LAID=[55,90,-40,-88]      # degrees: 0 right, 90 towards us
WAYS=list(range(-90,91,15))      # the live sea battle: a row for the whole ship and one for the wreck, the ways to the left are mirrored
PX=float(os.environ.get('PX','1'))
if __name__=='__main__':
    for n in sys.argv[3:] or SETS: SETS[n](n)
