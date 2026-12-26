# The band that plays while the army fights: b3/bin/python v40/mehter.py <out dir> [spp] [mehter_al mehter_mavi mehter_altin]
# mehter_kac_<colour>: the band of a beaten army, who throws it all down and runs: three men's six steps, then what lies on the ground
# one row per player, six moments of two beats: mehterbaşı, davul, zurna, boru, nakkare, zil, çevgân, kös, tuğ (sancak: not in the game, there the player's own flag flies)
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from savas import *
GILT=(1.1,.95,.8); GALA=((1.12,.60,.10),(.40,.05,.045),(.70,.07,.06))      # the feast's band: coats of gold cloth, crimson beside them
def crescent(K,x,y,z,r):
    """A gilt crescent standing on its back at the end of a pole."""
    n=12; P=[(x,y+r*math.cos(a),z+r+r*math.sin(a)) for a in [math.pi*(.75+1.5*i/n) for i in range(n+1)]]; tube(K,'altin',P,[.12*r+.34*r*math.sin(math.pi*i/n) for i in range(n+1)],GILT,8,.6,(0,0,1),2)
def bells(K,x,y,z,w,s):
    """The bar of a çevgân with its little bells and two horsetails; s: how far they swing."""
    tube(K,'altin',[(x,y-w,z+2.4),(x,y-w*.6,z),(x,y,z-.6),(x,y+w*.6,z),(x,y+w,z+2.4)],[.35,.6,.8,.6,.35],GILT,8)
    for i in range(-2,3): q=y+i*w*.42; pipe(K,'altin',(x,q,z-.4),(x+s,q,z-2.6),.18,GILT,None,5); ball(K,x+s,q,z-3.2,.95,GILT,1.,'altin',10)
    for j in(-1,1): tube(K,'tuy',[(x,y+j*w,z+2.),(x+s*.8,y+j*(w+.5),z-3),(x+s*1.8,y+j*(w+.3),z-8.5)],[.6,1.3,.25],(.75,.10,.07),9,.7)
def player(T,who,f):
    ph=2*math.pi*f/6; b=math.sin(ph); c=math.cos(ph); hit=(1.,.45,0.,.35,.8,.05)[f]; alt=(.05,.8,.35,0.,.45,1.)[f]        # hit, alt: how high the one and the other stick is
    coat,dark,trim=T; other=(.12,.20,.42) if T is RED else (.66,.06,.05) if T is GALA else (.40,.44,.50)
    cloak=lambda K,t,hat,arms,beard=BLK,sash=None,st=.5: man(K,t,dark,hat,beard,sash or (1.3,1.0,.45),long=True,arms=arms,step=st,trim=GOLDEN)
    KAV=('sarik',WHITE)
    def basi(K):
        h=(6.4,6.2,29+2.6*b); K.zo+=.5*max(0,b); cloak(K,coat,('bork',WHITE),((( 2.4,-6.6,25),(6.6,-5.6+1.5*c,28+1.6*c)),((2.2,7.4,27),h)),GREY,WHITE); K.zo-=.5*max(0,b); pipe(K,'ahsap',(h[0],h[1],h[2]-24),(h[0]+.6*b,h[1],h[2]+27),.75,(.8,.45,.28),.6,8); bells(K,h[0]+.6*b,h[1],h[2]+21,6.4,1.4*c); crescent(K,h[0]+.6*b,h[1],h[2]+26.6,2.7)
    def davul(K):
        R=9.4; x=9.6; z=21.; w=5.4; cloak(K,other,KAV,(((2.6,-8.4,25),(x+1.,-9.6-3.6*alt,24.+4*alt)),((2.,9.4,30+2*hit),(x-1.5+1.*hit,9.8+4.5*hit,27+9*hit))))
        pipe(K,'bez',(x,-w,z),(x,w,z),R,coat,None,24); [pipe(K,'bez',(x,s*w,z),(x,s*(w+.5),z),R*.97,(1.35,1.2,.95),None,24) for s in(-1,1)]; [tube(K,'altin',[(x+(R+.2)*math.cos(q),s*(w-.7),z+(R+.2)*math.sin(q)) for q in [2*math.pi*i/20 for i in range(21)]],[.55]*21,GILT,6,1.,(0,1,0),1,0,None,0) for s in(-1,1)]
        for i in range(12): a=2*math.pi*i/12; pipe(K,'bez',(x+(R+.35)*math.cos(a),-w+.6,z+(R+.35)*math.sin(a)),(x+(R+.35)*math.cos(a+.26),w-.6,z+(R+.35)*math.sin(a+.26)),.28,(1.4,1.25,.9),None,4)
        tube(K,'deri',[(x-6,-w,z+7),(0,-4.5,31.6),(-3.6,0,31.8),(0,4.5,31.6),(x-6,w,z+7)],[.6]*5,LEA,7); p=(x-1.5+1.*hit,9.8+4.5*hit,27+9*hit); q=(x+3.,6.6+7*hit,23+15*hit); pipe(K,'ahsap',p,q,.75,(1.2,.8,.5),None,7); ball(K,*q,1.8,(.9,.35,.22)); pipe(K,'ahsap',(x+1.,-9.6-3.6*alt,24+4*alt),(x+6.,-6.8-3*alt,22+8*alt),.4,(1.4,1.1,.7),None,5)
    def zurna(K):
        z=34.6; e=(15.5,-.6,29.5+2.6*b); s=(3.7,0,z); m=lambda u:tuple(Vector(s).lerp(Vector(e),u)); K.zo+=.4*max(0,c); cloak(K,coat,KAV,(((3.4,-6.4,28),m(.62)),((3.4,6.6,28),m(.38))),(.3,.2,.13)); tube(K,'ahsap',[m(0),m(.08),m(.6),m(.86),m(1)],[.35,.7,.95,1.5,2.9],(.75,.36,.2),12); tube(K,'altin',[m(.97),m(1.02)],[2.8,3.1],GILT,14); K.zo-=.4*max(0,c)
    def boru(K):
        s=(3.7,0,34.8); e=(25.,1.,42+2.4*b); m=lambda u:tuple(Vector(s).lerp(Vector(e),u)); cloak(K,other,KAV,(((3.6,-6.2,29),m(.42)),((3.2,6.6,28.6),m(.2))),(.3,.2,.13)); tube(K,'altin',[m(0),m(.1),m(.7),m(.9),m(1)],[.5,.55,.8,1.4,3.4],(1.1,.95,.75),14); m1=m(.5); K.f('bez',[m(.3),m(.72),(m(.72)[0]+.6*c,1,m(.72)[2]-11),(m(.3)[0]+.6*c,.6,m(.3)[2]-11)],None,coat); K.f('bez',[m(.3),m(.72),(m(.72)[0]+.6*c,1,m(.72)[2]-11),(m(.3)[0]+.6*c,.6,m(.3)[2]-11)][::-1],None,coat)
    def nakkare(K):
        a=((2.6,-7.,25),(8.6,-5.4,25.+5.5*alt)),((2.6,7.,25),(8.6,5.4,25.+5.5*hit)); cloak(K,coat,KAV,a)
        for s,h in((-1,alt),(1,hit)): K.lathe('bakir',9.6,s*4.3,[(1.4,14.4),(3.4,16),(4.3,19.6),(4.1,20.2)],16,(1.1,.8,.6)); K.lathe('bez',9.6,s*4.3,[(4.4,19.6),(4.4,20.4),(0,20.5)],16,(1.35,1.2,.95)); pipe(K,'ahsap',(8.6,s*5.4,25+5.5*h),(12.6,s*3.9,21+10*h),.5,(1.3,.95,.6),None,6); ball(K,12.6,s*3.9,21+10*h,.95,(1.2,.8,.5))
        tube(K,'deri',[(6,-6.5,19.6),(1.5,-5.4,23.6),(1.5,5.4,23.6),(6,6.5,19.6)],[.5]*4,LEA,6)
    def zil(K):
        o=(0.,.5,1.,.75,.35,.12)[f]; z=29+3.5*o; cloak(K,other,KAV,(((3.,-7.2-1.6*o,26.5),(9.,-2.4-6.5*o,z)),((3.,7.2+1.6*o,26.5),(9.,2.4+6.5*o,z))))
        for s in(-1,1): y=s*(1.+6.5*o); pipe(K,'altin',(9.2,y,z),(9.2,y+s*.35,z),5.4,GILT,None,22); pipe(K,'altin',(9.2,y,z),(9.2,y+s*1.5,z),1.8,GILT,1.,12)
    def cevgan(K):
        h=(7.2,1.5+3.4*b,28.5+1.2*c); K.zo+=.35*abs(b); cloak(K,(.18,.36,.20) if T is RED else (.62,.55,.42),KAV,(((3.2,-6.4,25),(6.8,.2+3.2*b,24.5)),((3.2,6.6,26),h)),(.55,.52,.48)); K.zo-=.35*abs(b); t=(h[0]+.4,h[1]+2.4*b,h[2]+21); pipe(K,'ahsap',(6.6,-.4+3*b,h[2]-13),t,.6,(.8,.45,.28),None,7); bells(K,t[0],t[1],t[2]-3.,4.8,1.2*b); crescent(K,t[0],t[1],t[2]-.4,2.1)
    def kos(K):
        x=17.; cloak(K,coat,KAV,(((4.4,-7.6,28+3*alt),(10.5,-8.4,26.5+8*alt)),((4.4,7.6,28+3*hit),(10.5,8.4,26.5+8*hit))),st=.8)
        for s,h in((-1,alt),(1,hit)):
            y=s*10.4; K.lathe('bakir',x,y,[(3,2),(7.4,4.4),(9.8,10),(10.2,16.6)],24,(1.15,.85,.62)); K.lathe('altin',x,y,[(10.3,15.4),(10.7,16.2),(10.3,17)],24,GILT); K.lathe('bez',x,y,[(10.3,16.8),(9.6,17.5),(0,17.8)],24,(1.4,1.25,1.0)); K.lathe('ahsap',x,y,[(6.5,0),(7.4,1.4),(6.8,4)],16,(.9,.58,.38)); [pipe(K,'bez',(x+10.3*math.cos(a),y+10.3*math.sin(a),15.4),(x+8.4*math.cos(a+.24),y+8.4*math.sin(a+.24),6),.26,(1.4,1.2,.8),None,4) for a in [i*math.pi/6 for i in range(12)]]
            q=(16.5,s*9.4,19.4+14*h); pipe(K,'ahsap',(10.5,s*8.4,26.5+8*h),q,.7,(1.2,.8,.5),None,7); ball(K,*q,2.,(1.3,.5,.35))
    def tug(K):
        h=(6.6,5.2,26); cloak(K,(.95,.86,.68),('bork',WHITE),(((3.,-6.4,24.5),(6.4,3.6,20.5)),((3.,7.,26),h)),None,coat); pipe(K,'ahsap',(6.6,5.,1),(6.6,5.2,60),.75,(.85,.2,.14),.65,8); ball(K,6.6,5.2,61.6,1.9,GILT,1.,'altin')
        for z,r,t in((57.6,1.,(.95,.88,.78)),(50.,.86,(.66,.09,.06)),(43.6,.74,(.95,.88,.78))):
            K.lathe('altin',6.6,5.2,[(1.,z+.8),(1.7,z+1.6),(1.,z+2.4)],10,GILT)
            for k in range(7): a=k*.9; s=1.2*math.sin(ph+k*.7); tube(K,'tuy',[(6.6+.7*math.cos(a),5.2+.7*math.sin(a),z+1.),(6.6+2.7*r*math.cos(a)+s*.5,5.2+2.7*r*math.sin(a),z-3.4*r),(6.6+2.2*r*math.cos(a)+s*1.4,5.2+2.2*r*math.sin(a)+s*.5,z-9.5*r)],[.5,1.25*r,.2],t,7,.8)
    def sancak(K):
        h=(6.8,4.6,25); cloak(K,(.95,.86,.68),('bork',WHITE),(((3.,-6.4,24.5),(6.4,3.,19.5)),((3.,7.,26),h)),None,coat); pipe(K,'ahsap',(6.8,4.4,1),(6.8,4.6,62),.75,(1.1,.75,.45),.65,8); crescent(K,6.8,4.6,61.4,2.)
        n,m=20,12; G=lambda i,j:(6.8-i*1.15+.07*j,4.6+1.7*math.sin(ph-i*.38)*(i/n),59.6-j*1.15-1.2*(i/n)**2+.5*math.sin(ph-i*.36)*i/n)
        for i in range(n):
            for j in range(m):
                q=[G(i,j),G(i+1,j),G(i+1,j+1),G(i,j+1)]; x,y=i-9.5,j-5.5; t=(1.4,1.05,.45) if i>=n-1 or j in(0,m-1) else coat
                if x*x+y*y<13.5 and (x-1.7)**2+y*y>8: t=WHITE
                t=mul(t,1.+.28*math.cos(ph-i*.38)); K.f('bez',q,None,t); K.f('bez',q[::-1],None,t)
    return {'basi':basi,'davul':davul,'zurna':zurna,'boru':boru,'nakkare':nakkare,'zil':zil,'cevgan':cevgan,'kos':kos,'tug':tug,'sancak':sancak}[who]
def runner(T,who,f):
    """One of the band without his instrument, running (six steps)."""
    coat,dark,trim=T; other=(.12,.20,.42) if T is RED else (.66,.06,.05) if T is GALA else (.40,.44,.50); c,hat,beard=((coat,('sarik',WHITE),BLK),(other,('sarik',WHITE),GREY),(coat,('bork',WHITE),GREY))[who]
    def go(K):
        g=beden.POSE['gait']; beden.POSE['gait']=((f+who*.33)/6,'kac'); man(K,c,dark,hat,beard,(1.3,1.0,.45),long=False,arms=('kac','kac') if who!=1 else ('swing','swing'),trim=GOLDEN); beden.POSE['gait']=g
    return go
def lying(T,what):
    """What the band left behind."""
    coat=T[0]
    def davul(K):
        R=9.4; z=R; a=.5; ax=(math.cos(a),math.sin(a)); P=lambda s:(ax[0]*s,ax[1]*s,z); pipe(K,'bez',P(-5.4),P(5.4),R,coat,None,24); [pipe(K,'bez',P(s*5.4),P(s*5.9),R*.97,(1.35,1.2,.95),None,24) for s in(-1,1)]; [pipe(K,'altin',P(s*4.6),P(s*5.3),R+.4,GILT,None,24) for s in(-1,1)]; pipe(K,'ahsap',(6,-13,1),(17,-9,1),.75,(1.2,.8,.5),None,7); ball(K,17,-9,1.6,1.8,(.9,.35,.22))
    def kos(K):
        for s,x in((-1,-6.),(1,6.)): y=s*9.; K.lathe('bakir',x,y,[(3,2),(7.4,4.4),(9.8,10),(10.2,16.6)],24,(1.15,.85,.62)); K.lathe('altin',x,y,[(10.3,15.4),(10.7,16.2),(10.3,17)],24,GILT); K.lathe('bez',x,y,[(10.3,16.8),(9.6,17.5),(0,17.8)],24,(1.4,1.25,1.0)); K.lathe('ahsap',x,y,[(6.5,0),(7.4,1.4),(6.8,4)],16,(.9,.58,.38))
        pipe(K,'ahsap',(14,2,1),(20,13,1),.7,(1.2,.8,.5),None,7); ball(K,20,13,1.6,2.,(1.3,.5,.35))
    def boru(K):
        L=[(-13,-3,1.),(-8,-2,1.1),(6,1,1.6),(11,2,2.4),(13.5,2.6,3.4)]; tube(K,'altin',L,[.5,.55,.8,1.4,3.4],(1.1,.95,.75),14); q=[(-6,-1.6,.6),(5,.9,.8),(3,8,.4),(-7,5.6,.4)]; K.f('bez',q,None,coat); K.f('bez',q[::-1],None,coat)
    def zil(K):
        for x,y in((-5,-3),(6,4)): K.lathe('altin',x,y,[(5.4,.4),(3,1.),(1.8,1.4),(0,2.6)],24,GILT)
    def zurna(K): tube(K,'ahsap',[(-7,2,.9),(-6,1.8,.9),(4,-1.4,1.2),(7,-2.4,2.),(9,-3,2.9)],[.35,.7,.95,1.5,2.9],(.75,.36,.2),12); tube(K,'altin',[(8.6,-2.9,2.8),(9.3,-3.1,3.)],[2.8,3.1],GILT,14)
    def tug(K): pipe(K,'ahsap',(-26,-6,1.),(22,5,1.4),.75,(.85,.2,.14),.65,8); ball(K,23.4,5.4,1.9,1.9,GILT,1.,'altin'); [tube(K,'tuy',[(x,x*.23,1.8),(x-4,x*.23+a*1.5,1.2),(x-9,x*.23+a*3,.8)],[.8,1.5,.3],t,7,.8) for x,t in((21,(.95,.88,.78)),(14,(.66,.09,.06))) for a in(-1,0,1)]
    return dict(davul=davul,kos=kos,boru=boru,zil=zil,zurna=zurna,tug=tug)[what]
LEFT=('davul','kos','boru','zil','zurna','tug')
BAND=os.environ.get('WHO','').split() or ['basi','davul','zurna','boru','nakkare','zil','cevgan','kos','tug']
for tn,T in(('al',RED),('mavi',BLUE),('altin',GALA)):
    SETS['mehter_'+tn]=lambda n,T=T:sheet2(n,[(player(T,w,f),None) for w in BAND for f in range(6)],CW,CH+22,6,TALL,42,30.,px=PX)
    SETS['mehter_kac_'+tn]=lambda n,T=T:sheet2(n,[(runner(T,w,f),None) for w in range(3) for f in range(6)]+[(lying(T,w),None) for w in LEFT],CW,CH+22,6,TALL,42,30.,px=PX)
if __name__=='__main__':
    for n in sys.argv[3:] or ('mehter_al','mehter_mavi'): SETS[n](n)
