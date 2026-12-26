# What the feasts sell for the town and the camp, same sun and view as the town: b3/bin/python v40/senlik.py <out dir> <spp> [names]
# kis_*: the winter fair (stalls under snow, salep, chestnuts on the fire, a snowman in a turban, a lamp post);
# ordu_ota_altin, ordu_cad_altin: the camp in gold cloth, fetih_flama: a long banner on its pole. The band in gold is mehter.py mehter_altin.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import akin; from akin import *
SNOW=(1.75,1.98,2.45); GOLD=(1.12,.58,.09); GOLD2=(.80,.38,.05); CRIM=(.62,.055,.05); IVORY=(1.5,1.38,1.12); PINE=(1.5,1.05,.66)
def snow(K,x,y,r,h=3.,z=0,n=14): K.lathe('siva',x,y,[(r,z),(r*.82,z+h*.55),(r*.45,z+h*.92),(0,z+h)],n,SNOW)
def cloth(K,q,t): K.f('bez',q,None,t); K.f('bez',q[::-1],None,t)
def lantern(K,x,y,z,s=1.): K.lathe('demir',x,y,[(1.5*s,z),(1.7*s,z+.5*s)],8,(2,2,2)); K.lathe('bez',x,y,[(1.3*s,z+.5*s),(1.5*s,z+2.4*s),(1.2*s,z+4.4*s)],8,(3.6,2.2,.7)); K.lathe('demir',x,y,[(1.7*s,z+4.4*s),(.5*s,z+6*s),(0,z+6.8*s)],8,(2,2,2))
def heap(K,x,y,z,r,t,n,R):
    for _ in range(n): a=R.uniform(0,6.28); d=r*math.sqrt(R.random()); q=R.uniform(.75,1.2); K.lathe('bez',x+d*math.cos(a),y+d*math.sin(a),[(1.1,z),(1.3,z+1),(0,z+2.1+(r-d)*.3)],6,tuple(c*q for c in t))
def stall(K,A,B_,goods,seed):
    """A wooden booth with a striped awning that the snow has weighed down; its counter looks to the reader (+x) and its open side to +y."""
    R=random.Random(seed); L,D=23,13
    for x in(-D,D):
        for y in(-L,L): pipe(K,'ahsap',(x,y,0),(x,y,38 if x<0 else 34),1.1,DARK,None,7)
    K.box('ahsap',-D-.6,-L,-D+.6,L,0,28,PINE,26); K.box('ahsap',-D,-L-.6,D-6,-L+.6,0,20,PINE,26)
    K.box('ahsap',D-5,-L-2,D+8,L+2,0,10.4,PINE,18); K.box('ahsap',D-6,-L-3,D+9,L+3,10.4,11.8,(1.35,.9,.55),24); K.box('bez',D+8.1,-L-1,D+8.7,L+1,3.6,10,B_,30)
    n=10; T=lambda u,v,k=1:(-D-4+(2*D+5)*u,-L-4+(2*L+8)*v,42-8*u-1.4*math.sin(math.pi*u)*k)
    for i in range(n):
        c=A if i%2 else IVORY
        for j in range(6): cloth(K,[T(j/6,i/n),T((j+1)/6,i/n),T((j+1)/6,(i+1)/n),T(j/6,(i+1)/n)],c)
        a,b=T(1,i/n),T(1,(i+1)/n); m=[(a[k]+b[k])/2 for k in range(3)]; cloth(K,[a,b,(b[0],b[1],b[2]-3),(m[0],m[1],m[2]-5.2),(a[0],a[1],a[2]-3)],c)
    e=lambda v:.60+.13*math.sin(v*9+seed)+.06*math.sin(v*23+seed)          # snow on the upper part of the awning, ragged at its lower edge
    P=lambda j,v:(lambda t:(t[0]-.8,t[1]*1.02,t[2]+.5+2.8*math.sqrt(max(0,1-(j/7)**2))*(.35+.65*math.sin(math.pi*min(1,max(0,v)))**.4)))(T(e(v)*j/7,v,.4))
    for i in range(36):
        for j in range(7): c=[P(j,i/36),P(j+1,i/36),P(j+1,(i+1)/36),P(j,(i+1)/36)]; K.f('siva',c,None,SNOW)
    goods(K,R,D+2,L); [lantern(K,D+2,y,24,1.) for y in(-L-3.4,L+3.4)]; [snow(K,x,y,r,h) for x,y,r,h in((-D-4,-8,10,4),(-D-3,14,8,3),(D+12,-L-4,6,2.4),(2,-L-5,9,3))]
def g_kestane(K,R,x,L):                                              # chestnuts, bread rings on a rod, sacks beside
    for y,t in((-17,(.55,.26,.12)),(-6,(.62,.30,.15)),(5,(1.3,.8,.35)),(16,(1.15,.55,.2))): K.lathe('ahsap',x,y,[(4,11.8),(5,14),(4.6,14),(0,13)],12,(1.4,.95,.55)); heap(K,x,y,13.4,3.6,t,16,R)
    sack(K,24,31); sack(K,15,34); barrel(K,30,-29,0,1.05)
def g_kumas(K,R,x,L):                                                # bolts of cloth and copper
    for i,t in enumerate((CRIM,(.10,.22,.44),(1.2,.84,.3),(.13,.36,.22),(1.3,1.15,.9),(.45,.12,.3))): y=-18+i*5.6; pipe(K,'bez',(x-4,y,13.8),(x+4,y,13.8),2.1,t,None,9); i%2 or pipe(K,'bez',(x-4,y+2.8,17),(x+4,y+2.8,17),2.,(t[1],t[0],t[2]),None,9)
    for y,s in((19,1.),(23.4,.75)): K.lathe('bakir',x,y,[(2.6*s,11.8),(3.4*s,14*1),(1.5*s,17.5),(1.9*s,19.6),(0,19.6)],12,(1.15,.85,.62))
    [cloth(K,[(x-6,y,30),(x-6,y+7,30),(x-6.4,y+7,18),(x-6.4,y,18)],t) for y,t in((-19,(1.1,.3,.2)),(-9,(.15,.4,.42)),(3,(1.2,.8,.3)))]
def g_fener(K,R,x,L):                                                # painted lanterns and toys
    for i in range(6): lantern(K,x+(-3 if i%2 else 2),-18+i*7,11.8,1.05)
    for i,t in enumerate(((3.0,.7,.3),(3.2,1.9,.6),(.5,1.5,1.7),(3.0,.8,.35),(1.0,1.7,.7))): y=-18+i*9; K.lathe('bez',x+.5,y,[(.4,25),(2.4,27),(2.7,28.6),(2.2,30.4),(.4,31.6)],10,t)
def kis_tezgah_0(K): stall(K,CRIM,(1.2,.8,.3),g_kestane,1)
def kis_tezgah_1(K): stall(K,(.09,.24,.36),CRIM,g_kumas,2)
def kis_tezgah_2(K): stall(K,(.14,.34,.22),(1.2,.8,.3),g_fener,3)
def kis_salep(K):                                                    # the salep man's cart: a tall copper urn on coals, cups on a tray
    K.box('ahsap',-9,-14,9,14,9,11,(1.3,.55,.32),20); K.box('ahsap',-8,-13,8,13,4,9,(1.2,.42,.25),20); K.box('altin',8.1,-13,8.5,13,6,7,(1,1,1)); [K.lathe('ahsap',0,0,[(0,0)],3) for _ in()]
    for y in(-15.2,15.2):
        P=[(7*math.cos(a),y,7+7*math.sin(a)) for a in[2*math.pi*i/16 for i in range(17)]]; [pipe(K,'ahsap',p,q,.8,(.9,.5,.3),None,6) for p,q in zip(P,P[1:])]; [pipe(K,'ahsap',(0,y,7),P[i],.5,(1.1,.65,.4),None,5) for i in range(0,16,2)]
    K.lathe('bakir',-1,-3,[(5.4,11),(6.6,13),(7.2,18),(5.4,24),(3,27),(3.6,28.4),(1.4,31),(0,31.6)],18,(1.25,.9,.62)); K.lathe('altin',-1,-3,[(1.2,31),(1.7,32.4),(0,35)],10,(1.2,1.,.7)); pipe(K,'altin',(5,-3,15.5),(9.6,-3,17),.8,(1.2,1.,.7),None,7); K.lathe('bez',-1,-3,[(5,11),(5.6,11.8),(5,12.4)],12,(3.4,1.1,.2))
    K.lathe('bakir',3,8.6,[(5,11),(5.4,11.8),(0,11.6)],16,(1.2,.95,.7)); [K.lathe('siva',3+2.8*math.cos(a),8.6+2.8*math.sin(a),[(.7,11.8),(1.2,13.4),(0,13)],8,(1.7,1.6,1.4)) for a in[i*1.05 for i in range(6)]]
    [pipe(K,'ahsap',(-9,y,10),(-24,y,8),.8,DARK,None,6) for y in(-9,9)]; pipe(K,'ahsap',(-7,12,11),(-7,12,42),.8,DARK,None,6); n=10
    for i in range(n): a,b=-2*math.pi*i/n,-2*math.pi*(i+1)/n; cloth(K,[(-7+17*math.cos(a),12+17*math.sin(a)*.0+17*math.sin(a),35),(-7+17*math.cos(b),12+17*math.sin(b),35),(-7,12,43)],CRIM if i%2 else IVORY)
    K.lathe('siva',-7,12,[(11,38.6),(8,41),(4,43.6),(0,44.8)],14,SNOW); snow(K,-14,-16,7,2.6); snow(K,12,18,5,2)
def kis_mangal(K):                                                   # chestnuts over the coals, low stools round them
    R=random.Random(5); [pipe(K,'demir',(6*math.cos(a),6*math.sin(a),0),(4.6*math.cos(a),4.6*math.sin(a),6),.6,(3,3,3),None,5) for a in(.3,1.87,3.4,5.)]; K.lathe('bakir',0,0,[(4,5.6),(8.4,8),(9,9.6),(8.2,9.4),(0,8.4)],20,(1.1,.8,.55)); heap(K,0,0,8.4,6.4,(3.6,.95,.15),26,R); K.lathe('demir',0,0,[(6.8,11),(7,12),(0,11.6)],18,(1.6,1.6,1.6)); heap(K,0,0,11.6,5,(.6,.28,.13),26,R); pipe(K,'ahsap',(6,-3,12),(15,-8,14),.6,(1.2,.8,.5),None,6)
    for a in(.6,2.2,3.7,5.3): x,y=19*math.cos(a),19*math.sin(a); K.lathe('ahsap',x,y,[(3.4,0),(3,5),(3.9,5),(3.9,6),(0,6)],11,PINE); K.lathe('bez',x,y,[(3.6,6),(3.4,7.2),(0,7.6)],11,CRIM if a<3 else (.10,.22,.44))
    sack(K,-15,-14)
def kis_kardan(K):                                                   # the children's snowman in a turban
    ball=lambda z,r,x=0,y=0:K.lathe('siva',x,y,[(r*math.sin(a),z-r*math.cos(a)) for a in[k*math.pi/9 for k in range(10)]],18,SNOW); ball(8,10); ball(21,7.2); ball(31,5.2); f=(.7071,.7071)
    p=lambda u,v,z:(u*f[0]-v*f[1],u*f[1]+v*f[0],z); [ball_(K,*p(9.2 if z<16 else 7,0,z)[:2],z,.1) for z in()]; [K.lathe('demir',*p(u,0,0)[:2],[(0,z-.9),(.9,z),(0,z+.9)],7,(.4,.4,.4)) for u,z in((9.8,10),(8.,19),(7.2,23))]; [K.lathe('demir',*p(4.7,s*1.8,0)[:2],[(0,31.6),(.7,32.3),(0,33)],7,(.4,.4,.4)) for s in(-1,1)]; pipe(K,'bez',p(4.8,0,30.6),p(9.4,0,30),.8,(2.2,.75,.15),.15,7)
    [K.lathe('bez',.4*math.sin(k*2),.4*math.cos(k*2),[(4.6,33.6+k*1.7),(6.5-k*.5,34.4+k*1.7),(6.2-k*.6,35.6+k*1.7),(4,36+k*1.7)],16,(1.25,.80,.26) if k%2 else (1.05,.60,.16)) for k in range(3)]; K.lathe('bez',0,0,[(4.2,37),(3.6,41),(2.2,43),(0,43.6)],14,CRIM); K.lathe('bez',0,0,[(5.8,25.6),(6.2,27),(5.6,28.4)],16,CRIM); cloth(K,[p(6,1,27),p(6.4,3.6,27),p(8.8,4,16),p(8.4,1.4,16)],CRIM)
    [pipe(K,'ahsap',(6*s*f[1]*-1,6*s*f[0],22),(17*s*f[1]*-1,17*s*f[0],27),.55,(.8,.5,.32),.3,5) for s in(-1,1)]; snow(K,2,2,15,3)
def kis_direk(K):                                                    # the post the strings of lanterns hang from
    pipe(K,'ahsap',(0,0,0),(0,0,62),1.5,(1.1,.42,.25),1.,8); ball_(K,0,0,63.5,2.1); [pipe(K,'demir',(0,0,54),(s*8,-s*8,56),.5,(3,3,3),None,6) for s in(-1,1)]; [lantern(K,s*8,-s*8,48,1.15) for s in(-1,1)]; K.lathe('tas',0,0,[(4.6,0),(4.2,3),(2.4,4),(0,4)],10,(.9,.86,.8)); snow(K,0,0,7,2.6)
def ordu_ota_altin(K):
    """The great pavilion in gold cloth: two roofs one over the other, crimson seams, horsetails before its porch."""
    W=66
    def screen(P,n):
        for (x0,y0),(x1,y1) in zip(P,P[1:]):
            for i in range(n):
                f=lambda q:(x0+(x1-x0)*q,y0+(y1-y0)*q); a,b=f(i/n),f((i+1)/n); m=f(.5/n+i/n); K.f('bez',[(*a,0),(*b,0),(*b,17),(*a,17)],None,CRIM if i%2 else GOLD2)
                for z0,z1 in((1,2.6),(14,15.8)): K.f('bez',[(a[0]+.3,a[1]+.3,z0),(b[0]+.3,b[1]+.3,z0),(b[0]+.3,b[1]+.3,z1),(a[0]+.3,a[1]+.3,z1)],None,ALTIN)
                l,r=f((i+.22)/n),f((i+.78)/n); K.f('bez',[(l[0]+.4,l[1]+.4,3.6),(r[0]+.4,r[1]+.4,3.6),(r[0]+.4,r[1]+.4,9),(m[0]+.4,m[1]+.4,13),(l[0]+.4,l[1]+.4,9)],None,ALTIN if i%2 else CRIM); pipe(K,'ahsap',(*a,0),(*a,21),.85,(1.0,.30,.18),None,6); ball_(K,*a,22,1.6)
    screen([(38,-W),(-W,-W),(-W,38)],9); screen([(W,-W+26),(W,-W),(38,-W)],2); screen([(-W,38),(-W,W),(-W+26,W)],2)
    x=y=-8; K.lathe('bez',x,y,[(52,.2),(0,.4)],30,(.40,.045,.04)); drum(K,x,y,40,0,25,24,[CRIM,GOLD]); R1=[(47,24),(35,36),(24,46),(19,51)]; R2=[(27,50),(17,62),(6,80),(1.4,88)]
    cone(K,R1,24,[GOLD,GOLD2],4,x,y); drum(K,x,y,19.5,46,53,24,[CRIM,IVORY]); cone(K,[*R2,(0,88.5)],24,[GOLD,GOLD2],4,x,y); valance(K,x,y,47.2,24.6,8,40,[CRIM,IVORY]); valance(K,x,y,27.2,50.6,5.5,30,[CRIM,IVORY])
    for i in range(24):
        a=-2*math.pi*i/24
        for R_ in(R1,R2): [pipe(K,'bez',(x+r0*1.004*math.cos(a),y+r0*1.004*math.sin(a),z0+.3),(x+r1*1.004*math.cos(a),y+r1*1.004*math.sin(a),z1+.3),.5,CRIM,None,4) for (r0,z0),(r1,z1) in zip(R_,R_[1:])]
        m=a-math.pi/24; w_=.08; K.f('bez',[(x+40.8*math.cos(m+q),y+40.8*math.sin(m+q),z) for q,z in((w_,2),(w_,12),(w_*.7,16),(0,18.6),(-w_*.7,16),(-w_,12),(-w_,2))],None,ALTIN if i%2==0 else CRIM); K.f('bez',[(x+36*math.cos(m+q),y+36*math.sin(m+q),z) for q,z in((.05,36.6),(0,40),(-.05,36.6),(0,33.4))],None,CRIM)
    alem(K,x,y,87,2.)
    for a in(0,math.pi/2):
        c,n=math.cos(a),math.sin(a); p=lambda u,v,z:(x+u*c-v*n,y+u*n+v*c,z); door_(K,x,y,40,24,9,a,GOLD)
        for q,t in(([p(41,-17,30),p(41,17,30),p(72,17,25),p(72,-17,25)],GOLD),([p(72,-17,25),p(72,17,25),p(72,17,20),p(72,-17,20)],CRIM),([p(41,17,30),p(72,17,25),p(72,17,20),p(41,17,25)],CRIM),([p(41,-17,30),p(72,-17,25),p(72,-17,20),p(41,-17,25)],CRIM)): K.f('bez',q,None,t)
        for i in range(8): v=-17+34*(i+.5)/8; K.f('bez',[p(72.3,v-2.1,20),p(72.3,v+2.1,20),p(72.3,v,16)][::-1],None,ALTIN); K.f('bez',[p(72.3,v-2.1,20),p(72.3,v+2.1,20),p(72.3,v,16)],None,ALTIN)
        K.f('bez',[p(46,-1.6,29.6),p(46,1.6,29.6),p(71.5,1.6,25.5),p(71.5,-1.6,25.5)],None,CRIM); [pipe(K,'altin',p(71,s*16.2,0),p(71,s*16.2,27.6),1.1,(1.2,1.,.7),None,8) for s in(-1,1)]; [ball_(K,*p(71,s*16.2,0)[:2],29,2.) for s in(-1,1)]; K.f('bez',[p(41,-7,.6),p(41,7,.6),p(88,7,.6),p(88,-7,.6)],None,CRIM); [K.f('bez',[p(41,s*7-.8,.8),p(41,s*7+.8,.8),p(88,s*7+.8,.8),p(88,s*7-.8,.8)],None,ALTIN) for s in(-1,1)]
        for s in(-1,1):                                               # a horsetail on either side of the carpet
            q=p(84,s*17,0); pipe(K,'ahsap',q,(q[0],q[1],46),.8,(1.0,.2,.14),.7,7); ball_(K,q[0],q[1],48,2.3)
            for z,r,t in((44,1.,IVORY),(36,.86,CRIM)): K.lathe('altin',q[0],q[1],[(1,z),(1.9,z+1),(1,z+2)],10,(1.2,1.,.7)); K.lathe('bez',q[0],q[1],[(.3,z-10*r),(2.9*r,z-6*r),(2.4*r,z-1.5),(.8,z+.4)],9,t)
def ordu_cad_altin(K):
    cone(K,[(19,0),(18.4,9)],14,[IVORY,GOLD]); cone(K,[(21,8.4),(12.6,20),(1.6,35),(0,35.6)],14,[GOLD,GOLD2]); valance(K,0,0,21.1,8.8,3.4,28,[CRIM]); alem(K,0,0,34.6,.9); ropes(K,20,8.6,28,8); [door_(K,0,0,18.8,12,4.6,a,CRIM) for a in(0,math.pi/2)]; [pipe(K,'bez',(20.9*math.cos(a),20.9*math.sin(a),8.9),(12.6*math.cos(a),12.6*math.sin(a),20.4),.35,CRIM,None,4) for a in[2*math.pi*i/14 for i in range(14)]]
def fetih_flama(K):                                                  # a long banner of crimson and gold hanging from its cross-bar
    f=(.7071,.7071); p=lambda u,v,z:(u*f[0]-v*f[1],u*f[1]+v*f[0],z); pipe(K,'ahsap',(0,0,0),(0,0,74),1.4,(1.0,.36,.2),.9,8); K.lathe('tas',0,0,[(5,0),(4.6,3),(2.4,4.4),(0,4.4)],10,(.95,.9,.82)); ball_(K,0,0,76,2.4); K.lathe('altin',0,0,[(.9,77),(.5,81),(0,84)],8,(1.2,1.,.7)); pipe(K,'altin',p(1.6,-10,69),p(1.6,10,69),.8,(1.2,1.,.7),None,7); [ball_(K,*p(1.6,s*10.6,0)[:2],69,1.3) for s in(-1,1)]; n=12
    G=lambda i,v:p(2.2+1.5*math.sin(i*.8),v,69-i*3.6)
    for i in range(n):
        w0,w1=9.4,9.4
        if i>=9: w0,w1=9.4*(1-(i-9)/3),9.4*(1-(i-8)/3)
        cloth(K,[G(i,-w0),G(i+1,-w1),G(i+1,w1),G(i,w0)],ALTIN if i in(0,8) else CRIM); i<9 and [cloth(K,[tuple(a+b for a,b in zip(G(j,s*w-d),(f[0]*.3,f[1]*.3,0))) for j,w,d in((i,8.6,.8),(i+1,8.6,.8),(i+1,8.6,-.8),(i,8.6,-.8))],ALTIN) for s in(-1,1)]
    m=[tuple(a+b for a,b in zip(G(4,0),(f[0]*1.,f[1]*1.,0)))][0]; P=lambda r,a,o=0:(m[0]-f[1]*(r*math.cos(a)+o)*1,m[1]+f[0]*(r*math.cos(a)+o),m[2]+r*math.sin(a)-4); n=18
    for i in range(n):
        a,b=[math.radians(35+290*(i+k)/n) for k in(0,1)]; cloth(K,[P(5.6,a),P(5.6,b),P(4.5,b,1.5),P(4.5,a,1.5)],ALTIN)
def plinth(K,w,h,t=(1.12,1.08,1.)):
    for a,z0,z1 in((w+4,0,2.4),(w+2,2.4,4.4),(w,4.4,h-2),(w+2,h-2,h)): K.box('tas',-a,-a,a,a,z0,z1,t,40)
def serdar_anit(K):                                                  # the monument of the victory: arms and colours taken in war, heaped on a stone bed
    for a,z0,z1 in((36,0,4),(32,4,8),(27,8,30),(30,30,33.5)): K.box('tas',-a,-a,a,a,z0,z1,(1.08,1.04,.96),40)
    for x0,y0,x1,y1 in((-19,27,19,28),(27,-19,28,19)): K.box('bakir',x0,y0,x1,y1,12,26,BRONZE,30)
    pipe(K,'ahsap',(0,0,33),(0,0,82),1.8,(.6,.36,.24),1.4,8); K.lathe('demir',0,0,[(6.4,78),(6.6,83),(5.2,89),(2,94),(.6,99),(0,101)],16,(3.4,3.3,3.2)); K.lathe('altin',0,0,[(6.9,77.4),(7.1,79),(6.7,80)],16,(1.2,1.,.7))
    K.lathe('demir',0,0,[(3,58),(8.4,62),(9.4,70),(7,76),(3,78)],14,(2.6,2.55,2.5))                      # a cuirass and a helmet on a stake
    for i,(a,t) in enumerate(((-.95,CRIM),(-.55,(.10,.20,.42)),(-.2,GOLD2),(.2,CRIM),(.55,(.10,.26,.16)),(.95,CRIM))):   # the colours, fanned out
        f=(.7071,-.7071); e=math.sin(a); u=math.cos(a); q=lambda r,w=0:(f[0]*(e*r+u*w)-3,f[1]*(e*r+u*w)-3,40+u*r-e*w); pipe(K,'ahsap',q(0),q(62),.9,(.7,.42,.26),.7,6); ball_(K,*q(64),1.7)
        n=6; w=15*(1 if a>0 else -1)
        for k in range(n):
            g=lambda j:(lambda p,o:(p[0]+o,p[1]+o,p[2]-j*j*.35))(q(58,w*j/n),1.2*math.sin(j*1.5)); h=lambda j:(lambda p,o:(p[0]+o,p[1]+o,p[2]-j*j*.35))(q(36,w*j/n),1.2*math.sin(j*1.5)); cloth(K,[h(k),h(k+1),g(k+1),g(k)],t if k!=n-1 else ALTIN)
    for x,y in((21,8),(8,21)):                                                                            # round shields leaning on it
        for r,d,m,t in((9,0,'bakir',BRONZE),(6.4,.7,'bez',CRIM),(2.4,1.8,'altin',(1.2,1.,.7))): pipe(K,m,(x+d*.6,y+d*.6,42+d*.5),(x+d*.6+.7,y+d*.6+.7,42.5+d*.5),r,t,r*.92,18)
    for s in(-1,1): f=(.7071*s,-.7071*s); a,b=(-f[0]*22+13,-f[1]*22+13,36),(f[0]*20+13,f[1]*20+13,46); pipe(K,'bakir',a,b,3.6,BRONZE,2.8,12); pipe(K,'cam',b,tuple(q+w for q,w in zip(b,(f[0]*.3,f[1]*.3,.1))),1.6,(.3,.3,.3),None,10)
    for sx in(-1,1):
        for sy in(-1,1): K.lathe('demir',sx*31,sy*31,[(4.4*math.sin(k*math.pi/7),8.4-4.4*math.cos(k*math.pi/7)) for k in range(8)],12,(1.4,1.4,1.45))
BRONZE=(.34,.42,.30)
def serdar_top(K):                                                   # a great gun of the conquest on its stone bed, shot heaped before it
    K.box('tas',-34,-14,30,14,0,6,(1.1,1.06,.98),40); K.box('tas',-32,-12,28,12,6,9,(1.16,1.12,1.04),40); D_=BRONZE
    for x,h in((-20,15),(10,18)): K.box('ahsap',x-3,-10,x+3,10,9,h,(.8,.5,.32),16)
    P=lambda t:(-30+66*t,0,17+9*t); L=[(0,.16,8.4,8.4),(.16,.2,9.6,9.6),(.2,.52,8.2,7.6),(.52,.56,9.,9.),(.56,.92,7.4,6.6),(.92,1.,8.6,8.6)]
    for a,b,r0,r1 in L: pipe(K,'bakir' if r0<8.5 and a not in(0,) else 'altin',P(a),P(b),r0,D_ if r0<8.5 else (.75,.6,.36),r1,18)
    pipe(K,'cam',P(1.),P(1.004),4.6,(.3,.3,.3),4.6,14); ball_(K,-34,0,17,3.4)
    for x,y,z in((20,22,3.6),(12,22,3.6),(28,22,3.6),(16,28,3.6),(24,28,3.6),(20,24.4,9.4)): K.lathe('demir',x,y,[(3.7*math.sin(k*math.pi/7),z-3.7*math.cos(k*math.pi/7)) for k in range(8)],12,(1.3,1.3,1.35))
def serdar_tug(K):                                                   # the standard of a commander: three horsetails under a gilt ball
    K.lathe('tas',0,0,[(8,0),(8,4),(6,4),(6,8),(3,9),(0,9)],8,(1.14,1.1,1.02)); pipe(K,'ahsap',(0,0,8),(0,0,92),1.5,(.95,.18,.13),1.1,8); ball_(K,0,0,97,4.2); K.lathe('altin',0,0,[(1.2,100),(.7,105),(0,110)],8,(1.2,1.,.7)); pipe(K,'ahsap',(-7,7,80),(7,-7,80),.9,(1.0,.3,.18),None,7)
    for x,y,z,r,t in((0,0,90,1.25,IVORY),(-7,7,79,1.,CRIM),(7,-7,79,1.,(.20,.13,.10))): K.lathe('altin',x,y,[(1.2,z),(2.7,z+1.4),(1.2,z+2.8)],10,(1.2,1.,.7)); K.lathe('bez',x,y,[(.4,z-26*r),(3.6*r,z-19*r),(4.2*r,z-10*r),(3.*r,z-3),(1.,z+.4)],12,t)
NEW=dict(kis_tezgah_0=106,kis_tezgah_1=106,kis_tezgah_2=106,kis_salep=84,kis_mangal=66,kis_kardan=64,kis_direk=92,ordu_ota_altin=252,ordu_cad_altin=80,fetih_flama=120,serdar_anit=170,serdar_top=104,serdar_tug=128)
if __name__=='__main__':
    akin.SIZE.update(NEW)
    for n in NEW: setattr(akin,n,globals()[n])
    akin.hepsi(sys.argv[3:] or NEW)
