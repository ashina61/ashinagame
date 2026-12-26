# The models that stand on the maps: towns, works, monuments, camps, ships.
# b3/bin/python v40/maket.py <out dir> [px=2] [spp=24] [thr=4] ids...   (transparent pictures; the model stands at (50 %, 70.3 %))
import sys,os,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from arac import *; from isik import sahne; import binalar as B
from binalar import CREAM,WOOD,DARK,pipe,hall,door,windows,logs,crane,jar,sack,barrel,crate,chimney,alem,spire
pi=math.pi; KT=.42
class M:
    """A model under construction: the kit, the wood and the spot it stands on."""
    def __init__(s,K,W,u=0,v=0,z=0): s.K,s.W,s.u,s.v,s.z=K,W,u,v,z
    def put(s,u=0,v=0,k=1.,a=0.,z=0): s.K.put(s.u+u,s.v+v,s.z+z,k,a); return s.K
    def tree(s,kd,u,v,k=1.): s.W.add(kd,s.u+u,s.v+v,s.z,k*.42)
    def b(s,id_,u,v,k,l=3,a=0.):
        K=s.put(u,v,k,a); c,n=math.cos(a),math.sin(a); K.civil=id_ not in B.DOMED; B.BASE[id_](K,lambda kd,x,y,q:s.W.add('servi' if kd=='servi' else 'cinar',s.u+u+(x*c-y*n)*k,s.v+v+(x*n+y*c)*k,s.z,q*k),l); K.civil=False
    def house(s,u,v,R,k=KT,o=0,n=0): farm(s.K,s.u+u,s.v+v,s.z+2-.6,R,k,o,n)
# ---------------------------------------------------------------- towns
def wall(m,r,h,towers=1,n=12,t=(1.04,1.0,.92)):
    """A ring of town wall with its gate towards the viewer."""
    P=[(r*math.cos(pi/4+pi/n+2*pi*i/n),r*math.sin(pi/4+pi/n+2*pi*i/n)) for i in range(n)]
    for i,(a,b) in enumerate(zip(P,P[1:]+P[:1])):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); K=m.put((a[0]+b[0])/2,(a[1]+b[1])/2,1,math.atan2(b[1]-a[1],b[0]-a[0])); K.box('moloz',-L/2,-1.8,L/2,1.8,0,h,t,26,'tas'); q=int(L/4.6)
        for j in range(q): x=-L/2+L*(j+.5)/q; K.box('moloz',x-1.2,-1.8,x+1.2,-.7,h,h+2.2,t,26)
        if i==n-1:                                                  # the gate lies on the diagonal, facing us
            for x in(-8,8): K.box('tas',x-4.4,-4.4,x+4.4,4.4,0,h+9,t,40); K.hip('kursun',x-4.4,-4.4,x+4.4,4.4,h+9,6,1)
            K.box('tas',-4,-3,4,3,0,h+4,(1.08,1.05,.98),40); K.window((3,-3),(-3,-3),0,h*.66,.3,'ahsap',(1.1,1.06,.98)); K.window((-3,3),(3,3),0,h*.66,.3,'ahsap',(1.1,1.06,.98))
    K=m.put()
    if towers:
        for i,(a,b) in enumerate(P):
            K.lathe('moloz',a,b,[(5,0),(4.4,h+4),(5.2,h+5),(5.2,h+7),(4.4,h+7),(4.4,h+5.6),(0,h+5.6)],10,t,rep=2,sc=26)
            for j in range(6): q=2*pi*j/6; K.box('tas',a+4.8*math.cos(q)-.8,b+4.8*math.sin(q)-.8,a+4.8*math.cos(q)+.8,b+4.8*math.sin(q)+.8,h+7,h+8.8,t,20)
def town(m,n,seed=None):
    R=random.Random(seed or n*5+2); r=(58,72,80,86)[n-1]; keep=[]
    if n==2: m.b('cami',-6,-8,.24,1); keep=[(-34,-36,22,20)]
    if n>2: K=m.put(); K.lathe('arnavut',0,0,[(90 if n==4 else 86,0),(89 if n==4 else 85,.5),(0,.5)],36,(1.0,.97,.9),rep=1,sc=60)
    if n==3: wall(m,88,8,0); m.b('cami',-14,-16,.31,6); m.b('hamam',42,-30,.20,6); keep=[(-46,-48,18,16),(20,-50,64,-10)]
    if n==4: wall(m,92,12); m.b('cami',-16,-18,.34,13); m.b('hamam',52,-32,.18,13); m.b('bedesten',-34,50,.19,13); keep=[(-46,-48,14,12),(35,-49,69,-15),(-52,32,-16,68)]
    dens=(.55,.82,.96,1.)[n-1]; rows=[]; v=-r; j=0
    while v<r:
        u=-r+R.uniform(0,6); 
        while u<r:
            o=R.random()<.45; w=17.6
            ok=math.hypot(u,v)<r-(9 if n<3 else 6) and not any(a-6<u<c+6 and b-5<v<d+5 for a,b,c,d in keep) and not(abs(u-v)<7 and u+v>20)
            if n==1 and math.hypot(u-8,v-8)<17: ok=0                    # a green in the middle of the village
            if ok: rows.append((u,v,o))
            u+=w+(6 if R.random()<.22 else 0)
        j+=1; v+=14.6+(5.5 if j%2==0 else 0)
    for u,v,o in rows:
        if R.random()<dens: m.house(u+R.uniform(-1.5,1.5),v+R.uniform(-1.2,1.2),R,KT,o,(1 if n==1 else R.choice((1,2)) if n==2 else R.choice((2,2,3))))
        elif R.random()<.8: m.tree(R.choice(('cinar','servi','cinar')),u,v,R.uniform(.6,.95))
        if R.random()<.22: m.tree(R.choice(('servi','cinar')),u+9.5,v+8,R.uniform(.45,.75))
    if n==1:
        m.tree('cinar',2,2,1.15); K=m.put(12,12,.5); K.lathe('tas',0,0,[(9,0),(9,7),(7,7),(7,3)],10,CREAM); K.lathe('su',0,0,[(7,5),(0,5)],10)
        for q in range(5): a=q*1.25+.4; m.tree('zeytin' if q%2 else 'servi',56*math.cos(a),56*math.sin(a),R.uniform(.7,1))
    if n<4:
        for q in range((10,9,7)[n-1]): a=R.uniform(0,2*pi); m.tree(R.choice(('servi','cinar','cinar')),(r+7)*math.cos(a),(r+7)*math.sin(a),R.uniform(.6,1.)) if n<3 or abs(math.cos(a-pi/4))<.9 else 0
def cadir(m):
    """Settlers on their way: tents, a banner, their chests."""
    for u,v,k in((-14,-12,1.),(20,-18,.8),(-22,22,.75)): tent(m,u,v,k,(1.0,.98,.9))
    K=m.put(6,14,.6); B.banner(K,0,0,0,62); [crate(K,18+i*9,8+i%2*8,8,0) for i in range(3)]; barrel(K,14,26); barrel(K,24,28); logs(K,-60,34,3,30,2.4)
def tent(m,u,v,k,t,band=(1,.4,.3)):
    K=m.put(u,v,k); K.lathe('bez',0,0,[(15,0),(14,8),(1.6,27),(0,28)],10,(t[0]*1.3,t[1]*1.25,t[2]*1.1),rep=1); K.lathe('kumas',0,0,[(14.6,7.4),(14.4,9.4)],10,band); K.window((-3,13.6),(3,13.6),0,9,1.4,'cam',None); K.window((13.6,3),(13.6,-3),0,9,1.4,'cam',None); K.lathe('altin',0,0,[(.9,27),(1.4,29),(0,33)],6)
# ---------------------------------------------------------------- works of the island
def kereste(m):
    R=random.Random(4)
    for i in range(34):
        a=R.uniform(pi*.62,pi*1.88); r=R.uniform(58,96); m.tree(R.choice(('cam_','cam_','cinar')),r*math.cos(a+pi/4-.1),r*math.sin(a+pi/4-.1),R.uniform(1.,1.7))
    K=m.put(-22,-26,.62); hall(K,-46,-26,40,22,26,'ahsap',(1.2,1.0,.8),rh=20,e=8); door(K,-22,22,18,20); windows(K,(0,22),(34,22),9,19,3,6); K.box('ahsap',40,-22,74,18,0,1.4,WOOD)
    for x in(44,70):
        for y in(-18,14): K.box('ahsap',x-1.4,y-1.4,x+1.4,y+1.4,0,20,WOOD)
    K.hip('ahsap',40,-22,74,18,20,9,4,(1.25,.95,.7)); logs(K,46,-2,3,24,3)
    K=m.put(0,0,.62); logs(K,-30,34,5,46,4); logs(K,34,30,4,44,4); logs(K,-84,30,4,40,3.6)
    for i in range(5): K.box('ahsap',22,64+0*i,66,80,i*3.2,i*3.2+2.2,(1.6,1.25,.85),20); K.box('ahsap',-34+i,66,8+i,78,i*3.2,i*3.2+2.2,(1.55,1.2,.8),20)
    crane(K,86,-8,58,34,a=2.2)
    for i in range(12): u,v=R.uniform(-90,96),R.uniform(20,104); (abs(u)+abs(v)<150) and K.lathe('ahsap',u,v,[(3.6,0),(3,4),(0,4.2)],9,(1.5,1.2,.85))
def rock(K,u,v,s,h,R,t=(1.5,1.4,1.2),z=-6):
    g=R.uniform(.82,1.1); n=R.randint(6,8); a=R.uniform(0,6); rr=[R.uniform(.75,1.2) for _ in range(n)]; T=lambda i:a-2*pi*i/n; L=[(1.15,z),(1.0,h*R.uniform(.3,.5)),(R.uniform(.55,.8),h*R.uniform(.75,.95))]
    P=[[(u+s*q*rr[i%n]*math.cos(T(i)),v+s*q*rr[i%n]*math.sin(T(i)),y+(R.uniform(-.08,.08)*h if y>0 else 0)) for i in range(n)] for q,y in L]; c=(u+R.uniform(-.2,.2)*s,v+R.uniform(-.2,.2)*s,h)
    for A,B_ in zip(P,P[1:]):
        for i in range(n): f=g*R.uniform(.9,1.1); K.f('kaya',[A[i],A[(i+1)%n],B_[(i+1)%n],B_[i]],None,(t[0]*f,t[1]*f,t[2]*f))
    for i in range(n): f=g*R.uniform(.95,1.15); K.f('kaya',[P[-1][i],P[-1][(i+1)%n],c],None,(t[0]*f,t[1]*f,t[2]*f))
def mermer(m):
    R=random.Random(9); W=lambda:(lambda g:(1.30*g,1.31*g,1.30*g))(R.uniform(.86,1.05)); K=m.put()
    for r,(h,d,s) in enumerate(((36,19,15.),(24,16,13.5),(12,15,12.))):              # steps cut into the hill, open to us
        o=-66+sum((19,16)[:r]); q=round((104-r*20)/s)
        for i in range(q):
            a=o+i*s; hh=h+R.uniform(-5,4)*(1 if r<2 else .5)-(0 if i<q*.6 else (i-q*.6)*h*.16)
            if hh>3: K.box('tas',a,o+R.uniform(-1,1),a+s-.5,o+d-.4+R.uniform(-1.5,1),0,hh,W(),30)
            if i and hh>3: K.box('tas',o+R.uniform(-1,1),a+.2,o+d-.4+R.uniform(-1.5,1),a+s-.3,0,hh+R.uniform(-3,3),W(),30)
    for i in range(30): a=R.uniform(-74,40); u,v=((a,-76+R.uniform(-6,6)) if i%2 else (-76+R.uniform(-6,6),a)); s=R.uniform(7,13); rock(K,u,v,s,s*R.uniform(1.8,3.),R,(.86,.82,.72))
    for i in range(26): a=R.uniform(0,6.28); q=R.uniform(20,74); s=R.uniform(2,4.5); rock(K,14+q*math.cos(a)*.8,14+q*math.sin(a)*.8,s,s*1.3,R,(1.3,1.28,1.2)) if math.cos(a)+math.sin(a)>-.6 else 0
    for i in range(9): m.tree(R.choice(('servi','zeytin','zeytin')),*((R.uniform(-92,70),-94) if i%2 else (-94,R.uniform(-92,70))),R.uniform(.7,1.1))
    K=m.put(0,0,.62); crane(K,14,10,74,46,a=.9); crane(K,-34,64,58,36,a=.3)
    for u,v,s,z in((48,62,15,0),(66,62,15,0),(57,62,14,15.2),(88,30,14,0),(88,48,14,0),(36,92,16,0),(8,86,13,0),(-14,96,12,0)): K.box('tas',u-s/2,v-s/2,u+s/2,v+s/2,z,z+s,W(),34)
    K.box('ahsap',84,-14,122,10,4,6,WOOD); K.box('tas',90,-10,112,6,6,18,W(),34); [pipe(K,'ahsap',(x,y,4),(x,y+1.6,4),4,WOOD,None,12) for x in(92,114) for y in(-16,10)]
    K=m.put(56,-44,.5); hall(K,-24,-18,24,18,22,'moloz',CREAM,rh=14); door(K,0,18,12,17)
def kahve(m):
    R=random.Random(12); K=m.put()
    for r in range(6):                                                               # terraces of coffee bushes
        v=-78+r*15; h=14-r*2.8
        if h>0: K.box('moloz',-86+r*2,v-8,50,v+7,0,h,(1,.95,.86),24,'toprak',(.85,.75,.66))
        for i in range(12): m.W.add('cali',m.u-82+r*2+i*11.4+R.uniform(-1,1),m.v+v+R.uniform(-1,1),m.z+max(0,h),.62*R.uniform(.9,1.1))
    K=m.put(58,-46,.6); hall(K,-28,-24,26,24,30,'siva',(1.0,.95,.84),rh=18); door(K,-2,24,14,20); windows(K,(26,20),(26,-20),10,22,3,6)
    K=m.put(0,0,.6)
    for i in range(3):                                                               # beans drying on mats
        for j in range(2): x,y=-92+i*40,48+j*32; K.box('ahsap',x,y,x+34,y+25,0,2.2,WOOD); K.box('toprak',x+1.6,y+1.6,x+32.4,y+23.4,2.3,3.2,((.62,.36,.26),(.85,.38,.24),(.5,.32,.24))[(i+j)%3],20)
    for i in range(9): sack(K,46+i%3*10,58+i//3*10,1.25,(1.0,.82,.58))
    sack(K,56,68,1.25); [barrel(K,86+i*9,40) for i in range(3)]; crate(K,92,58,10); crate(K,104,62,9)
    for a,b,s in((-94,10,1.),(88,8,1.),(80,60,.9),(-88,70,.8),(36,-90,1.1)): m.tree('cinar',a,b,s)
def cini(m):
    K=m.put(-26,-30,.66); hall(K,-54,-30,40,20,30,'siva',(1.05,1.0,.9),rh=20); t=(.4,.62,1.15); K.wall('siva',(-54,20.5),(40,20.5),2,12,t,42); K.wall('siva',(40.5,20),(40.5,-30),2,12,t,42); door(K,-8,21,16,22); windows(K,(-48,20),(-20,20),14,25,2,6); windows(K,(6,20),(36,20),14,25,3,6)
    for x,y,s in((58,-46,.92),(68,2,.74)):
        K=m.put(x,y,s); K.lathe('moloz',0,0,[(19,0),(20,14),(17,30),(9,46),(6,62),(7,64),(5,64)],18,(1.1,.62,.48),rep=3,sc=46); K.window((-6,20),(6,20),0,13,.8,'altin',(1,.7,.55)); K.lathe('cam',0,0,[(5,63),(0,63)],10)
    K=m.put(0,0,.66); BL=(.30,.52,1.3); TQ=(.35,1.05,1.05); WH=(1.12,1.12,1.12)
    for r in range(4):                                                               # tiles laid out to dry
        for i in range(7): x,y=-96+i*12.5,26+r*12.5; K.box('ahsap',x-.6,y-.6,x+11.6,y+11.6,0,2,WOOD); K.box('siva',x,y,x+11,y+11,2,3,(BL,WH,TQ,WH)[(i+r*2)%4]); K.box('siva',x+3.4,y+3.4,x+7.6,y+7.6,3,3.3,(WH,BL,WH,TQ)[(i+r*2)%4])
    for i in range(7): jar(K,18+i%4*13,48+i//4*15,1.7,(BL,WH,(.95,.6,.42))[i%3])
    K.lathe('toprak',66,74,[(26,.6),(21,2.6),(17,-.4),(0,-.4)],18,(1.35,.62,.42)); K.lathe('toprak',34,92,[(14,0),(7,9),(0,12)],12,(1.4,.66,.44)); logs(K,-96,84,4,34,2.6)
    for a,b,s in((-84,-52,1.),(-92,4,.9),(10,-88,1.1),(90,48,.8)): m.tree('servi',a,b,s)
def guherchile(m):
    K=m.put(); R=random.Random(5); WT=(1.18,1.18,1.2)
    for i in range(4):                                                               # shallow pans where the salt settles
        for j in range(3):
            x,y=-88+i*27,-14+j*27; K.box('moloz',x,y,x+25,y+25,0,3,(1.1,1.05,.95),20); K.box('siva',x+2,y+2,x+23,y+23,3,3.5,((1.2,1.2,1.22),(.82,.95,.98),(1.1,1.12,1.14))[(i+j*2)%3])
            if (i+j)%3==0: K.lathe('siva',x+12,y+12,[(6,3.5),(2.4,7.6),(0,8.6)],12,WT)
    for x,y,s in((40,8,14),(58,24,11),(36,34,12),(56,48,9),(74,6,9)): K.lathe('siva',x,y,[(s,0),(s*.52,s*.62),(s*.16,s*.98),(0,s)],16,WT)
    K=m.put(-14,-54,.62); hall(K,-52,-26,48,24,28,'moloz',CREAM,rh=19); door(K,-10,24,17,20); windows(K,(10,24),(44,24),9,20,3,6); chimney(K,-34,-4,30,42,6); chimney(K,30,-8,30,36,5.4)
    K=m.put(0,0,.62); [barrel(K,84+i%3*9,-46+i//3*9,0,4,11) for i in range(6)]; [sack(K,96+i%2*10,-20+i//2*10,1.2,(1.05,1.0,.9)) for i in range(4)]; logs(K,60,-66,4,34,2.6)
    for a,b,s in((-86,-60,1.2),(-70,-84,1.3),(60,-62,1.2),(84,-42,1.),(20,-92,1.3)): m.tree('cam_',a,b,s)
def eskiya(m):
    R=random.Random(3); T=((.30,.20,.12),(.20,.15,.11),(.36,.27,.17))
    K=m.put()
    for i in range(46):                                                              # a rough palisade, open towards the road
        a=pi/4+.42+(2*pi-.84)*i/45; h=R.uniform(15,20); K.lathe('ahsap',76*math.cos(a),76*math.sin(a),[(2.2,0),(2,h),(0,h+4.5)],7,(R.uniform(.6,.85),)*3)
    for u,v,k,i in((-34,-30,1.25,0),(14,-44,1.,1),(-46,16,1.,2),(44,-14,.9,0),(-8,50,.85,1)): tent(m,u,v,k,T[i],(.5,.12,.1))
    K=m.put(48,-50,.8); [pipe(K,'ahsap',(x*13,y*13,0),(x*9,y*9,58),1.7,DARK) for x in(-1,1) for y in(-1,1)]; [pipe(K,'ahsap',(-12,s*11.4,12+i*15),(12,s*11.4,24+i*15),1,DARK) for i in range(2) for s in(-1,1)]; K.box('ahsap',-13,-13,13,13,56,58.5,WOOD); [K.box('ahsap',a,b,c,d,58.5,67,DARK) for a,b,c,d in((-13,-13,13,-12),(-13,12,13,13),(-13,-13,-12,13),(12,-13,13,13))]; [K.box('ahsap',x-1,y-1,x+1,y+1,58,78,DARK) for x in(-12,12) for y in(-12,12)]; K.hip('ahsap',-13,-13,13,13,78,15,4,(.9,.7,.5))
    K=m.put(4,4,.8); [K.lathe('moloz',11*math.cos(q*.7),11*math.sin(q*.7),[(3,0),(2.4,3),(0,4)],6,(.8,.78,.74)) for q in range(9)]; [pipe(K,'ahsap',(8*math.cos(q),8*math.sin(q),1),(0,0,8),1.2,(.5,.4,.32)) for q in(0,1.2,2.4,3.6,4.8)]; K.lathe('altin',0,0,[(5,1),(3,8),(0,15)],8,(1.4,.62,.3))
    K=m.put(0,0,.8); [barrel(K,38+i*9,24+i%2*7) for i in range(3)]; crate(K,40,42,10); crate(K,52,46,9); sack(K,30,46,1.2); logs(K,-60,54,3,26,2.6); B.banner(K,-70,-70,0,60,(.35,.2,.2)); B.banner(K,60,60,0,44,(.35,.2,.2))
    for a,b,s in((-90,-20,1.2),(-70,-66,1.3),(-10,-92,1.3),(94,-20,1.),(-88,40,1.)): m.tree('cam_',a,b,s)
# ---------------------------------------------------------------- monuments
def base(m,a=46,k=1.,tr=1):
    K=m.put(); K.box('tas',-a,-a,a,a,0,2.4,CREAM,50,'kayrak',(1.06,1.04,.98)); K.box('tas',-a*.72,-a*.72,a*.72,a*.72,2.4,5,CREAM,50,'kayrak',(1.1,1.07,1.0))
    if tr: [m.tree('servi',x*(a-7),y*(a-7),.85) for x,y in((-1,-1),(-1,1),(1,-1))]
    return K
def rail(K,r,z,h=5,n=14,t=CREAM):
    for i in range(n): q=2*pi*i/n; K.lathe('tas',r*math.cos(q),r*math.sin(q),[(.7,z),(.55,z+h)],5,t)
    K.lathe('tas',0,0,[(r-.8,z+h),(r+.9,z+h),(r+.9,z+h+1),(r-.8,z+h+1),(r-.8,z+h)],24,t)
def kandil_kulesi(m):
    K=base(m,44); K.box('moloz',-24,-24,24,24,5,24,CREAM,40,'tas'); windows(K,(-20,24),(20,24),10,19,3,5); windows(K,(24,20),(24,-20),10,19,3,5); door(K,0,24.6,9,14)
    K.lathe('moloz',0,0,[(17,24),(14,58),(16,59.5),(16,62)],20,(1.04,1.02,.97),rep=3,sc=50); K.lathe('moloz',0,0,[(12.5,62),(10.4,96),(16,99),(16,101.5),(0,101.5)],20,(1.08,1.05,.98),rep=3,sc=50)
    for z in(34,46,72,84): K.window((-2,13.5 if z>62 else 16.4),(2,13.5 if z>62 else 16.4),z,z+6,.4,'cam',(1.1,1.06,1.)); K.window((13.5 if z>62 else 16.4,2),(13.5 if z>62 else 16.4,-2),z,z+6,.4,'cam',(1.1,1.06,1.))
    rail(K,14.6,101.5); K.lathe('altin',0,0,[(6,101.5),(6.6,108),(6,116),(0,116)],12,(1.6,1.15,.6))
    for i in range(8): q=2*pi*i/8; K.lathe('tas',9*math.cos(q),9*math.sin(q),[(1.1,101.5),(1.,118)],6,CREAM)
    K.lathe('kursun',0,0,[(11.6,118),(11.6,119.5),(8,125),(3,131),(0,134)],20,rep=5); alem(K,0,0,134,.9)
def saat_kulesi(m):
    K=base(m,42); z=5
    for a,h,t in((17,32,1.0),(14.5,30,1.04),(12.5,32,1.08)):
        K.box('tas',-a,-a,a,a,z,z+h,(1.04*t,1.0*t,.92*t),46); K.box('tas',-a-1.8,-a-1.8,a+1.8,a+1.8,z+h,z+h+2.4,(1.14,1.1,1.04),46); K.window((-4,a),(4,a),z+7,z+h-8,.5,'cam',(1.15,1.1,1.02)); K.window((a,4),(a,-4),z+7,z+h-8,.5,'cam',(1.15,1.1,1.02))
        for sx,sy in((-1,1),(1,1),(1,-1)): K.box('tas',sx*a-1.4,sy*a-1.4,sx*a+1.4,sy*a+1.4,z,z+h,(1.18,1.14,1.06),46)
        z+=h+2.4
    a=12.5; c=z-14; hand=lambda f,o,t,L,w,mt,tt:K.f(mt,[f(-w*math.cos(t),-w*math.sin(t)*-1,o),f(w*math.cos(t),-w*math.sin(t),o),f(L*math.sin(t)+w*.4*math.cos(t),L*math.cos(t)-w*.4*math.sin(t),o),f(L*math.sin(t)-w*.4*math.cos(t),L*math.cos(t)+w*.4*math.sin(t),o)][::1],None,tt)
    for f in(lambda x,y,o:(x,a+o,c+y),lambda x,y,o:(a+o,-x,c+y)):
        disc=lambda r,o,mt,t:K.f(mt,[f(r*math.cos(q),r*math.sin(q),o) for q in [2*pi*i/24 for i in range(24)]],None,t); disc(9.6,.9,'altin',(.9,.8,.6)); disc(8.4,1.2,'siva',(1.2,1.18,1.1))
        for i in range(12): q=2*pi*i/12; K.f('demir',[f(7*math.cos(q)+dx,7*math.sin(q)+dy,1.4) for dx,dy in((-.6,-.6),(.6,-.6),(.6,.6),(-.6,.6))],None)
        hand(f,1.6,.9,6.6,.7,'demir',(1,1,1)); hand(f,1.8,-1.1,4.6,.9,'demir',(1,1,1))
    for i in range(4): q=pi/4+i*pi/2; K.lathe('tas',11*math.cos(q),11*math.sin(q),[(1.6,z),(1.4,z+15)],8,CREAM)
    K.box('tas',-10.5,-10.5,10.5,10.5,z+15,z+17.4,(1.14,1.1,1.04),46); K.lathe('altin',0,0,[(4.4,z+4),(3.4,z+8),(1.6,z+11),(0,z+12)],12); K.dome(0,0,z+17.4,9.6,2,0,n=20); alem(K,0,0,z+29.5,.9)
def sancak_kulesi(m,flag=1):
    K=base(m,42); K.lathe('moloz',0,0,[(24,5),(20,20),(18,62),(22,66),(22,71),(18.6,71),(18.6,67),(0,67)],22,(1.04,1.0,.93),rep=4,sc=46)
    for i in range(12): q=2*pi*i/12; K.box('tas',20.4*math.cos(q)-2,20.4*math.sin(q)-2,20.4*math.cos(q)+2,20.4*math.sin(q)+2,71,76.5,CREAM,30)
    for z in(24,42): [K.window((x-2,18.5+(62-z)*.05),(x+2,18.5+(62-z)*.05),z,z+9,1.2,'cam',(1.1,1.06,1.)) for x in(0,)]; K.window((19.4,2),(19.4,-2),z,z+9,1.2,'cam',(1.1,1.06,1.))
    door(K,0,24.4,9,15); K.lathe('moloz',0,0,[(10,67),(9,86),(11,88),(11,91),(0,91)],14,(1.08,1.04,.97),rep=2,sc=40); pipe(K,'ahsap',(0,0,88),(0,0,140),1.1,(1.2,.9,.6)); alem(K,0,0,140,.9); n=30*flag                              # the banner in the wind
    for i in range(n):
        P=lambda t,z:(t*44*.7071+3*math.sin(t*7),-t*44*.7071+3*math.sin(t*7),z-t*4+1.5*math.sin(t*6)); a,b=i/n,(i+1)/n; q=[P(a,112),P(b,112+2*b),P(b,137-2*b),P(a,137)]; K.f('kumas',q,None,(1.15,.5,.4)); K.f('kumas',q[::-1],None,(1.0,.4,.32))
def sebil(m):
    K=base(m,46); n=8; r=25; P=[(r*math.cos(pi/8+2*pi*i/n),r*math.sin(pi/8+2*pi*i/n)) for i in range(n)][::-1]
    for i,(a,b) in enumerate(zip(P,P[1:]+P[:1])):
        f=lambda t,o=0:(a[0]+(b[0]-a[0])*t+(a[0]+b[0])/2/r*o,a[1]+(b[1]-a[1])*t+(a[1]+b[1])/2/r*o); K.wall('tas',a,b,5,42,(1.12,1.09,1.02),50); K.wall('siva',f(.1,.4),f(.9,.4),31,39,(.36,.6,1.15),40); K.window(f(.18),f(.82),13,30,.5,'cam',(1.0,.8,.5)); K.wall('tas',f(-.02,2.4),f(1.02,2.4),5,11,(1.15,1.12,1.05),50); K.f('tas',[(*f(-.02,2.4),11),(*f(1.02,2.4),11),(*f(1.02),11),(*f(-.02),11)],None,(1.2,1.16,1.1))
        for t in(.34,.5,.66): pipe(K,'altin',(*f(t,1.),13),(*f(t,1.),29.6),.45,(1,1,1),None,5)
        K.lathe('tas',*a,[(2.2,5),(1.8,10),(1.7,36),(2.8,42)],8,(1.2,1.16,1.08))
    K.lathe('ahsap',0,0,[(27,42),(34,40.8),(34,42.4)],8,(1.0,.8,.55)); K.lathe('kursun',0,0,[(34,42.4),(24,48),(17.5,50)],24,rep=8); K.dome(0,0,50,16.5,7,0,n=26); alem(K,0,0,74,1.1)
    for x,y in((39,24),(24,39)): K.lathe('tas',x,y,[(6,2.4),(6.4,8),(5,8),(4.6,5)],10,CREAM); K.lathe('su',x,y,[(5,6.8),(0,6.8)],10)
def yildiz_rasathanesi(m):
    K=base(m,50); K.box('tas',-32,-34,20,20,5,36,(1.08,1.04,.96),60); K.box('tas',-33.6,-35.6,21.6,21.6,36,38.4,(1.16,1.12,1.05),60); windows(K,(-28,20),(16,20),12,28,4,6); windows(K,(20,16),(20,-30),12,28,4,6); door(K,-6,20.6,10,19)
    K.lathe('tas',-6,-7,[(21,38),(21,50),(22.6,50),(22.6,52)],26,(1.12,1.08,1.),rep=4); K.lathe('kursun',-6,-7,[(21*math.cos(t),52+20*math.sin(t)) for t in [k*pi/2/10 for k in range(10)]]+[(0,72)],30,rep=8)
    c=(-6,-7,52); D=lambda t,w,r=21.4:(lambda e,s:(c[0]+(e*.7071+s*.7071)*r+w*.7071,c[1]+(e*.7071-s*.7071)*r*0+(e*.7071)*r-w*.7071,c[2]+math.sin(t)*20.6))(math.cos(t),0)   # the open slit of the dome, with the great tube in it
    T=[pi/2*i/10 for i in range(1,11)]
    for t0,t1 in zip(T,T[1:]): K.f('cam',[D(t0,-4),D(t0,4),D(t1,4),D(t1,-4)],None); 
    pipe(K,'altin',(-6,-7,60),(13,12,84),4.2,(.95,.8,.55),3.2,14); pipe(K,'demir',(12.4,11.4,83.2),(13.6,12.6,84.8),3.7,(1,1,1),3.7,14)
    x,y=33,33; K.lathe('tas',x,y,[(6,2.4),(4,5),(3.4,13),(5,15)],10,CREAM); z=30                                                       # an armillary sphere on its foot
    ring=lambda ax,ay,r,t:[pipe(K,'altin',tuple(map(float,Vector((x,y,z))+Vector(ax)*r*math.cos(2*pi*i/22)+Vector(ay)*r*math.sin(2*pi*i/22))),tuple(map(float,Vector((x,y,z))+Vector(ax)*r*math.cos(2*pi*(i+1)/22)+Vector(ay)*r*math.sin(2*pi*(i+1)/22))),t,(1,1,1),None,5) for i in range(22)]
    ring((1,0,0),(0,1,0),14,.9); ring((.7071,-.7071,0),(0,0,1),15,1.); ring((.7071,.7071,0),(0,0,1),13.6,.7); ring((1,0,.4),(0,1,.2),12.6,.7); K.lathe('altin',x,y,[(3*math.sin(q),z-3*math.cos(q)) for q in [k*pi/6 for k in range(7)]],10)
def bereket_ambari(m):
    K=base(m,48); 
    for i,(x,y) in enumerate(((-26,-24),(12,-26),(-26,14))):
        K.lathe('tas',x,y,[(17,5),(16.4,42),(18,43),(18,45.5)],22,(1.1,1.03,.9),rep=4,sc=50); K.lathe('kursun',x,y,[(17.4*math.cos(t),45.5+14*math.sin(t)) for t in [k*pi/2/8 for k in range(8)]]+[(0,59.5)],22,rep=7); alem(K,x,y,59.5,.7)
        for q in range(8): a=2*pi*q/8; K.lathe('tas',x+17*math.cos(a),y+17*math.sin(a),[(1.6,5),(1.4,42)],6,(1.18,1.12,1.0))
    hall(K,-6,-6,34,24,28,'tas',(1.12,1.06,.95),rh=17,e=5); door(K,14,24,13,19); windows(K,(34,20),(34,-2),12,21,2,5)
    for i in range(9): sack(K,-2+i%3*8-22,34+i//3*7-2,1.1,(1.05,.85,.5))
    K.lathe('siva',40,38,[(9,2.4),(5,8),(0,11)],14,(1.3,.92,.36)); jar(K,38,6,1.5); jar(K,40,-8,1.3); crate(K,-40,40,8,2.4)
def hazine_burcu(m):
    K=base(m,48,tr=0); a=26; K.box('moloz',-a-3,-a-3,a+3,a+3,5,16,(1.0,.96,.88),46,'tas'); K.box('tas',-a,-a,a,a,16,62,(1.02,.98,.9),46); B.merlons(K,-a-2,-a-2,a+2,a+2,65,k=6.5,s=9); K.box('tas',-a-2,-a-2,a+2,a+2,62,65,(1.14,1.1,1.02),46)
    for x,y in((a,a),(-a,a),(a,-a),(-a,-a)): K.lathe('tas',x,y,[(8.6,5),(7.6,70),(9,72),(9,75)],14,(1.08,1.04,.96),rep=2,sc=46); spire(K,x,y,75,7.6,20)
    door(K,0,29.4,14,22,tint=(1.2,.8,.4)); K.f('altin',[(-5,30.9,8),(5,30.9,8),(5,30.9,23),(-5,30.9,23)],None); [K.lathe('altin',x,34,[(3.4,5),(3.8,9),(0,10)],10) for x in(-13,13)]
    for z in(34,48): windows(K,(-16,a),(16,a),z,z+7,3,4); windows(K,(a,16),(a,-16),z,z+7,3,4)
    K.dome(0,0,62,17,6,0,n=26); alem(K,0,0,84,1.); m.tree('servi',-42,42,.8); m.tree('servi',42,-42,.8)
def lale_bahcesi(m):
    R=random.Random(8); K=base(m,58,tr=0); C=((1.5,.32,.26),(1.45,1.0,.3),(1.35,.55,.62),(1.5,1.4,1.25),(1.0,.35,.75))
    for i in(-1,1):
        for j in(-1,1):                                                             # four beds of tulips round a kiosk
            x,y=i*32,j*32; K.box('tas',x-20,y-20,x+20,y+20,2.4,6.6,CREAM,40,'bahce',(.9,1.05,.8)); c=C[(i+1)+(j+1)//2]
            for p in range(9):
                for q in range(9): u,v=x-16+p*4+R.uniform(-.6,.6),y-16+q*4+R.uniform(-.6,.6); t=C[(p//3+q//3+(i+1)+(j>0))%5]; h=R.uniform(9.5,11.5); K.lathe('yaprak',u,v,[(.9,6.6),(.25,h-1)],4,(1.4,1.6,1)); K.lathe('boya',u,v,[(.3,h-1.2),(1.45,h+.4),(1.0,h+2.6),(0,h+1.6)],6,(t[0]*2.4,t[1]*1.6,t[2]*2))
    K.box('tas',-13,-13,13,13,5,8,CREAM,40)
    for q in range(8): a=pi/8+q*pi/4; K.lathe('tas',12*math.cos(a),12*math.sin(a),[(1.5,8),(1.1,10),(1.1,27),(1.9,29)],8,(1.2,1.16,1.08))
    K.lathe('ahsap',0,0,[(13,29),(20,28.4),(20,30)],8,(1.1,.85,.55)); K.lathe('kursun',0,0,[(20,30),(12,35),(10,36)],24,rep=6); K.dome(0,0,36,10,2.4,0,n=20); alem(K,0,0,48,.8); K.lathe('tas',0,0,[(7,8),(7,12),(5.6,12),(5.6,10)],12,CREAM); K.lathe('su',0,0,[(5.8,11.2),(0,11.2)],12)
    [m.tree('servi',x*51,y*51,.8) for x,y in((-1,-1),(-1,1),(1,-1),(1,1))]
# ---------------------------------------------------------------- at sea
def hull(K,L,W_,H,t,band,z=-7,castle=1.):
    n=18; P=[]
    for i in range(n+1): q=i/n; w=W_*min(1,(q*7+.55))**.5*(1 if q<.55 else max(0,1-((q-.55)/.45)**2.2)); s=H*(.62+castle*.55*max(0,(.26-q)/.26)**.8+.42*max(0,(q-.62)/.38)**1.7); P.append((-L/2+L*q,max(.25,w),s))
    for (xa,wa,ha),(xb,wb,hb) in zip(P,P[1:]):
        for sg in(-1,1):
            L3=[(.55,z),(.94,z+(ha-z)*.45),(1.,ha*.72),(1.03,ha)]; R3=[(.55,z),(.94,z+(hb-z)*.45),(1.,hb*.72),(1.03,hb)]
            for k,((a0,z0),(a1,z1),(b0,y0),(b1,y1)) in enumerate(zip(L3,L3[1:],R3,R3[1:])):
                q=[(xa,sg*wa*a0,z0),(xb,sg*wb*b0,y0),(xb,sg*wb*b1,y1),(xa,sg*wa*a1,z1)]; K.f('kumas' if k==2 and band else 'ahsap',q if sg>0 else q[::-1],[(xa/40,z0/40),(xb/40,z0/40),(xb/40,z1/40),(xa/40,z1/40)],band if k==2 and band else t)
            q=[(xa,sg*wa*1.03,ha),(xb,sg*wb*1.03,hb),(xb,sg*wb*.9,hb),(xa,sg*wa*.9,ha)]; K.f('ahsap',q if sg>0 else q[::-1],None,(1.7,1.35,.95)); q=[(xa,sg*wa*.9,ha*.6),(xb,sg*wb*.9,hb*.6),(xb,sg*wb*.9,hb),(xa,sg*wa*.9,ha)]; K.f('ahsap',q[::-1] if sg>0 else q,None,(1.2,.95,.7))
        K.f('ahsap',[(xa,wa*.9,ha*.62),(xb,wb*.9,hb*.62),(xb,-wb*.9,hb*.62),(xa,-wa*.9,ha*.62)],[(xa/30,0),(xb/30,0),(xb/30,.5),(xa/30,.5)],(1.7,1.4,1.))
    x,w,h=P[0]; q=[(.55,z),(.94,z+(h-z)*.45),(1.,h*.72),(1.03,h)]                      # the flat of the stern, in the shape of the ribs
    for k,((a0,z0),(a1,z1)) in enumerate(zip(q,q[1:])): r=[(x,-w*a0,z0),(x,w*a0,z0),(x,w*a1,z1),(x,-w*a1,z1)]; m=k==2 and band; K.f('kumas' if m else 'ahsap',r,[(0,z0/40),(w/20,z0/40),(w/20,z1/40),(0,z1/40)],band if m else t)
    return P
def stern(K,P,H,trim,n,arch=1.):
    """What dresses a great ship's stern: a carved and gilded crest, a row of cabin windows, mouldings."""
    x,w,h=P[0]; x-=.5; w*=1.03; m=9; top=lambda s:h+H*.30*arch*math.cos((s)*pi/2)**.8
    for i in range(m):
        a,b=-1+2*i/m,-1+2*(i+1)/m; q=[(x,w*a,h*.98),(x,w*b,h*.98),(x,w*b,top(b)),(x,w*a,top(a))]; K.f('kumas',q,None,trim); K.f('ahsap',[(o[0]+1.4,*o[1:]) for o in q[::-1]],None,(1.2,.85,.55)); pipe(K,'altin',(x,w*a,top(a)),(x,w*b,top(b)),.9,(1.2,1.,.6),None,6)
    for z0,r in((h*.98,1.),(h*.70,.98),(h*.42,.93)): pipe(K,'altin' if r==1. else 'ahsap',(x,-w*r,z0),(x,w*r,z0),.8,(1.2,1.,.6) if r==1. else (2.4,1.7,1.),None,6)
    for i in range(n):
        c=w*.86*(-1+2*(i+.5)/n); e=w*.86/n*.62; z0,z1=h*.46,h*.67; K.f('cam',[(x-.4,c-e,z0),(x-.4,c+e,z0),(x-.4,c+e,z1),(x-.4,c-e,z1)],None,(1.5,1.1,.6)); [pipe(K,'altin',(x-.6,c+k*e,z0),(x-.6,c+k*e,z1),.5,(1.1,.9,.5),None,5) for k in(-1,1)]
def awning(K,x0,x1,w,z,h,t,stripe):
    """The striped cloth a galley's captain sits under, on hoops."""
    n,m=6,10; A=lambda j:(w*math.cos(pi*j/m),z+h*math.sin(pi*j/m)**.8)
    for i in range(n):
        a,b=x0+(x1-x0)*i/n,x0+(x1-x0)*(i+1)/n
        for j in range(m): (ya,za),(yb,zb)=A(j),A(j+1); q=[(a,ya,za),(b,ya,za),(b,yb,zb),(a,yb,zb)]; c=stripe if i%2 else t; K.f('kumas',q,None,c); K.f('kumas',q[::-1],None,tuple(o*.6 for o in c))
    for x in(x0,x1): [pipe(K,'altin',(x,*A(j)),(x,*A(j+1)),.8,(1.2,1.,.6),None,5) for j in range(m)]
    for x in(x0,x1): [pipe(K,'ahsap',(x,s*w,z-h*.9),(x,s*w,z),.8,(1.3,.95,.6),None,5) for s in(-1,1)]
def lateen(K,x,z,L,H,t,stripe=None,b=9.):
    """A three-cornered sail on a slanted yard, full of wind."""
    a,c,e=Vector((x-L*.42,0,z+H*.98)),Vector((x+L*.58,0,z+H*.18)),Vector((x-L*.44,0,z+H*.10)); n=9; tip=Vector((x+L*.62,0,z+H*.14)); pipe(K,'ahsap',tuple(Vector((x-L*.48,0,z+H*1.04))),tuple(tip),1.0,(1.3,.95,.6),.7)
    def P(i,j): s,r=i/n,j/n; p=a.lerp(c,s); q=e.lerp(c,s); w=p.lerp(q,r); return (w.x,w.y+b*math.sin(pi*r*.9+.1)*math.sin(pi*(1-s)*.85+.15),w.z)
    for i in range(n):
        for j in range(n): q=[P(i,j),P(i,j+1),P(i+1,j+1),P(i+1,j)]; tt=stripe if stripe and j%3==1 else t; uv_=[(i/n,j/n),(i/n,(j+1)/n),((i+1)/n,(j+1)/n),((i+1)/n,j/n)]; K.f('siva',q,uv_,tt); K.f('siva',q[::-1],uv_[::-1],tuple(o*.9 for o in tt))
def gemi(m,war=0):
    K=m.put(0,0,1,-pi/4+.34); L=150 if not war else 172; t=(1.15,.8,.52) if not war else (.85,.6,.45); P=hull(K,L,21 if not war else 17,24 if not war else 21,t,(.55,.75,.6) if not war else (1.05,.36,.28),-9)
    cl=(1.12,1.06,.92); st=(1.1,.42,.34) if war else None
    for x,H,W_ in(((-34,92,62),(26,104,74)) if not war else ((-46,84,60),(8,104,78),(56,76,50))): pipe(K,'ahsap',(x,0,8),(x,0,22+H),1.8,(1.2,.9,.62),1.2); lateen(K,x,20,W_,H,cl,st); q=22+H; K.f('kumas',[(x,0,q),(x+20,3,q-3),(x,0,q-8)],None,(1,.4,.3)); K.f('kumas',[(x,0,q-8),(x+20,3,q-3),(x,0,q)],None,(1,.4,.3))
    pipe(K,'ahsap',(L/2-6,0,22),(L/2+22,0,34),1.4,(1.2,.9,.62),.9); a=-L/2; K.box('ahsap',a+4,-14,a+30,14,14,30,(1.1,.8,.55),30); [K.window((x-3,14),(x+3,14),18,26,.5,'cam',(1.2,.9,.5)) for x in(a+10,a+19)]; K.hip('ahsap',a+4,-14,a+30,14,30,5,1.5,(1.,.7,.5)); B.lantern(K,a+1,0,34)
    if war:
        for i in range(9):
            x=-46+i*12; [pipe(K,'ahsap',(x,s*13,15),(x-9,s*37,-7),.75,(1.6,1.25,.9),None,5) for s in(-1,1)]
        for x in(-20,0,20,40): pipe(K,'bakir',(x,15,17),(x,24,17.5),1.9,(1.2,1,.7),1.6,8); pipe(K,'bakir',(x,-15,17),(x,-24,17.5),1.9,(1.2,1,.7),1.6,8)
    else:
        for i in range(5): crate(K,-6+i*8,(-1)**i*7,8,14); barrel(K,44,5,15); barrel(K,50,-4,15); sack(K,10,3,1.2)
def gemi_savas(m): gemi(m,1)
def kayalik(m):
    R=random.Random(6); K=m.put()
    for i in range(20): a,q=R.uniform(0,6.28),R.uniform(0,1)**.8*66; s=R.uniform(10,24)*(1.2-q/90); rock(K,q*math.cos(a),q*math.sin(a)*.85,s,s*R.uniform(1.,1.9)*(1.25-q/80),R,(.62,.56,.46),-20)
    for i in range(7): m.W.add('cali',m.u+R.uniform(-28,28),m.v+R.uniform(-22,22),m.z+20,.6)
# ---------------------------------------------------------------- the islands of the world map carry the same models
class Big(M):
    """A model set down larger or smaller than it was drawn."""
    def __init__(s,m,f): super().__init__(m.K,m.W,m.u,m.v,m.z); s.g=f
    def put(s,u=0,v=0,k=1.,a=0.,z=0): s.K.put(s.u+u*s.g,s.v+v*s.g,s.z+z*s.g,k*s.g,a); return s.K
    def tree(s,kd,u,v,k=1.): s.W.add(kd,s.u+u*s.g,s.v+v*s.g,s.z,k*.42*max(s.g,.7))
    def b(s,id_,u,v,k,l=3,a=0.):
        K=s.put(u,v,k,a); c,n=math.cos(a),math.sin(a); K.civil=id_ not in B.DOMED; B.BASE[id_](K,lambda kd,x,y,q:s.W.add('servi' if kd=='servi' else 'cinar',s.u+(u+(x*c-y*n)*k)*s.g,s.v+(v+(x*n+y*c)*k)*s.g,s.z,q*k*s.g),l); K.civil=False
def hisar(m):
    """A fort of the narrows: a ring of wall with five round towers, and a great keep with guns on its roof."""
    import kale as F; wall(m,98,20,0,10); K=m.put(); K.lathe('arnavut',0,0,[(95,0),(95,1),(0,1)],40,(1.0,.97,.9),rep=1,sc=60)
    for i,a in enumerate((pi/4-.62,pi/4+.62,pi/4+1.9,pi/4-1.9,pi/4+pi)): F.tower(m,96*math.cos(a),96*math.sin(a),17,40 if i<2 else 48,0,24 if i in(0,1) else 0)
    K=m.put(-6,-6); K.lathe('moloz',0,0,[(48,0),(45,12),(47,13),(0,13)],30,F.STONE,rep=6,sc=46); F.tower(m,-6,-6,35,82,12,0,3); F.tower(m,-14,-14,14,26,94,-1)
    F.barrack(m,54,-34,pi/2,50); F.barrack(m,-34,56,0,50); m.tree('servi',62,18,.8); m.tree('servi',18,64,.8)
def karakol(m):
    import kale as F; wall(m,66,16,1,8); b=Big(m,1.06); K=b.put(); K.lathe('arnavut',0,0,[(64,0),(63,.6),(0,.6)],30,(1.0,.97,.9),rep=1,sc=60); F.tower(m,-6,-6,21,62,0,-1,2); R=random.Random(5)
    F.barrack(m,38,-24,pi/2,40); F.barrack(m,-26,40,0,40)
    [m.tree('servi',u,v,.8) for u,v in((-62,-44),(62,-58),(-70,30))]
def taht(m):
    """The seat of the seas: a castle in three rings, with great round towers and the hall of the throne on its terrace."""
    import kale as F; wall(m,168,22,0,18); K=m.put(); K.lathe('arnavut',0,0,[(165,0),(165,1),(0,1)],48,(1.0,.97,.9),rep=1,sc=60); z0=m.z; R=random.Random(8)
    for i in range(9):                                              # the outer towers; the gate lies between two of them
        a=pi/4+(i+.5)*2*pi/9; F.tower(m,167*math.cos(a),167*math.sin(a),14,34,0,20 if i%2==0 else 0)
    K=m.put(); K.lathe('moloz',0,0,[(118,0),(116,26),(118,27),(118,29),(0,29)],40,F.STONE,rep=8,sc=60)
    for i in range(12):                                             # quarters of the guard between the rings
        a=2*pi*i/12+.26
        if math.cos(a-pi/4)<.93: F.barrack(m,141*math.cos(a),141*math.sin(a),a+pi/2 if math.cos(a-pi/4)<0 else a-pi/2,44)
    m.z=z0+28; wall(m,113,18,0,14)
    for a in(pi/4-.95,pi/4+.95): F.tower(m,110*math.cos(a),110*math.sin(a),20,54,0,28,2)
    for a,r,h in((pi/4+pi,31,104),(pi/4+pi-.86,24,78),(pi/4+pi+.86,24,78)): F.tower(m,92*math.cos(a),92*math.sin(a),r,h,0,40 if r>30 else 28,3)
    n=M(m.K,m.W,m.u-8,m.v-8,m.z); F.throne(n)
    for u,v in((78,-52),(-52,78),(84,16),(16,84),(66,-74),(-74,66)): m.tree('servi',u,v,1.1)
    m.z=z0
def on_island(K,W,J,Z,name,land=None):
    good,ab=name.split('_'); n=Z.shape
    if land:
        import kale as F; F.garrison(K,W,land); px,pq=J['piers'][0][:2]; K.put(*uv(px,pq),0); F.mark(K,'iskele'); K.put(*uv(px*.8,pq-70),land.z(px*.8,pq-70)); F.mark(K,'yol')
    for x,q,h,k in J['places']:
        m=M(K,W,*uv(x,q),h-.4)
        if k=='yer': globals()[good](m)
        elif k=='sehir': town(m,3 if ab=='a' else 2,len(name)+ord(ab))
        elif k=='fener': kandil_kulesi(m)
        elif k in('hisar','karakol','taht'): globals()[k](m)
    for x,q,L,a in J['piers']:                                      # a landing stage with its boats
        K.put(*uv(x,q),0,1,-pi/4+a); K.box('ahsap',-5,-14,5,L,2.4,4,(1.5,1.2,.9),24)
        for i in range(int(L/12)): [pipe(K,'ahsap',(s*5,-4+i*12,-14),(s*5,-4+i*12,7),1.,WOOD,None,6) for s in(-1,1)]
        for sx,y,c in((-13,L*.45,(1.3,.9,.6)),(14,L*.7,(1.2,.55,.42)),(13,L*.2,(.75,.9,.85))): K.put(*uv(x,q),0,1,-pi/4+a); K.lathe('ahsap',sx,y,[(2,-2),(4.6,2.6),(3.8,2.6),(1,.6)],4,c)
ART=dict(town_1=lambda m:town(m,1),town_2=lambda m:town(m,2),town_3=lambda m:town(m,3),town_4=lambda m:town(m,4),cadir=cadir,yer_kereste=kereste,yer_mermer=mermer,yer_kahve=kahve,yer_cini=cini,yer_guherchile=guherchile,eskiya=eskiya,gemi=gemi,gemi_savas=gemi_savas,kayalik=kayalik,**{'abide_'+k:globals()[k] for k in('kandil_kulesi','lale_bahcesi','saat_kulesi','sancak_kulesi','sebil','yildiz_rasathanesi','bereket_ambari','hazine_burcu')})
if __name__=='__main__':
    out=sys.argv[1]; A=dict(a.split('=') for a in sys.argv[2:] if '=' in a); ids=[a for a in sys.argv[2:] if '=' not in a] or list(ART); os.makedirs(out,exist_ok=True); D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku1')+'/'
    for id_ in ids:
        try:
            t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=kit(D); W=Wood(K,S); ART[id_](M(K,W)); K.build(); sea=id_ in('gemi','gemi_savas','kayalik')
            if not sea: g=bpy.data.meshes.new('g'); g.from_pydata([(-40,-40,0),(40,-40,0),(40,40,0),(-40,40,0)],[],[(0,1,2,3)]); o=bpy.data.objects.new('g',g); o.is_shadow_catcher=True; S.collection.objects.link(o)
            else: g=bpy.data.meshes.new('g'); g.from_pydata([(-40,-40,0),(40,-40,0),(40,40,0),(-40,40,0)],[],[(0,1,2,3)]); o=bpy.data.objects.new('g',g); o.is_holdout=True; S.collection.objects.link(o)
            sahne(S,.35); camera(S,-128,-180,128,76,float(A.get('px',2)),f'{out}/{id_}.png',int(A.get('spp',24)),int(A.get('thr',4)),True); bpy.ops.render.render(write_still=True); print('oldu',id_,round(time.time()-t0,1),flush=True)
        except Exception: import traceback; print('HATA',id_,traceback.format_exc()[-500:],flush=True)
