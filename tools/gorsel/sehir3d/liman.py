# The life of the harbour: jetties, nets, upturned boats, anchors, ropes, spars, fish stalls, lamps and a pier light.
import math,random
import kent as C, binalar as B
from binalar import pipe,crate,barrel,sack,jar,crane,WOOD,DARK
ROPE=(1.25,1.05,.72); IRON=(3,3,3)
def coil(K,x,y,r=5.):
    for i,(q,z) in enumerate(((r,0),(r*.97,1.6),(r*.9,3.1))): K.lathe('siva',x,y,[(q*.62,z),(q,z+.2),(q,z+1.5),(q*.62,z+1.6)],14,ROPE,rep=1,sc=12)
def anchor(K,x,y,a=.4,s=1.):
    c,d=math.cos(a),math.sin(a); p=lambda u,v,z:(x+(u*c-v*d)*s,y+(u*d+v*c)*s,z*s)
    pipe(K,'demir',p(0,0,1.8),p(0,-24,7),1.7*s,IRON)
    for g in(-1,1):
        pipe(K,'demir',p(0,0,1.8),p(9*g,-4,2),1.6*s,IRON); pipe(K,'demir',p(9*g,-4,2),p(13*g,-11,3),1.3*s,IRON,.5*s)
    pipe(K,'ahsap',p(-9,-22,6.6),p(9,-22,6.6),1.5*s,DARK); K.lathe('demir',*p(0,-26,0)[:2],[(2.8*s,6*s),(2.8*s,8*s),(1.6*s,8*s)],8,IRON)
def nets(K,x,y,L=64,R=random):
    """Fishing nets hung over poles to dry."""
    for i in range(3): u=x-L/2+i*L/2; pipe(K,'ahsap',(u,y,0),(u,y,25),1.3,WOOD); pipe(K,'ahsap',(u,y+7,0),(u,y,15),.9,WOOD)
    pipe(K,'ahsap',(x-L/2-4,y,24),(x+L/2+4,y,24),1.1,WOOD); n=14
    low=[6+3*math.sin(i*1.3)+2*math.sin(i*.6) for i in range(n+1)]; X=[x-L/2+L*i/n for i in range(n+1)]; t=(1.15,.9,.55)
    for i in range(n+1): pipe(K,'siva',(X[i],y+.6,24),(X[i]+1.5*math.sin(i),y+3.5,low[i]),.35,t,None,4)
    for k in range(1,6):
        for i in range(n): z=lambda j:24-(24-low[j])*k/5; pipe(K,'siva',(X[i],y+.6+3*k/5,z(i)),(X[i+1],y+.6+3*k/5,z(i+1)),.35,t,None,4)
    for i in range(0,n+1,2): K.lathe('ahsap',X[i]+1.5*math.sin(i),y+3.5,[(0,low[i]-2),(1.7,low[i]-.5),(1.7,low[i]+1),(0,low[i]+2)],7,(1.6,.7,.4))
def upturned(K,x,y,L=40,a=0.,c=(1.7,1.25,.85)):
    """A boat keel-up on trestles, ready for tar."""
    e,d=math.cos(a),math.sin(a); p=lambda u,v,z:(x+u*e-v*d,y+u*d+v*e,z); n=10; Q=[]
    for i in range(n+1):
        t=i/n; w=L*.19*math.sin(math.pi*min(1,.1+t*.9))**.6 if 0<t<1 else .4; Q.append([p(-L/2+L*t,w*math.cos(math.pi*k/8),5+w*1.05*math.sin(math.pi*k/8)) for k in range(9)])
    for A_,B_ in zip(Q,Q[1:]):
        for k in range(8):
            f=[A_[k],B_[k],B_[k+1],A_[k+1]]; s=1.15 if k%2 else .95; K.f('ahsap',f[::-1],[(0,k*.05),(.2,k*.05),(.2,k*.05+.05),(0,k*.05+.05)],tuple(s*q for q in c)); K.f('ahsap',f,None,DARK)
    pipe(K,'ahsap',p(-L/2,0,6+1),p(L/2,0,6+1),1.,DARK)
    for u in(-L*.28,L*.28): pipe(K,'ahsap',p(u,-10,0),p(u,-6,6),1.1,WOOD); pipe(K,'ahsap',p(u,10,0),p(u,6,6),1.1,WOOD); pipe(K,'ahsap',p(u,-10,5),p(u,10,5),1.1,WOOD)
def spars(K,x,y,L=70,n=4):
    """Masts and yards laid up in a rack."""
    for u in(-L*.3,L*.3): K.box('ahsap',x+u-1.5,y-12,x+u+1.5,y+12,0,3,DARK,20); [pipe(K,'ahsap',(x+u,y+v,0),(x+u,y+v,13),1.1,DARK) for v in(-12,12)]
    for r in range(3):
        for i in range(n-r): v=(i-(n-r-1)/2)*5.2; pipe(K,'ahsap',(x-L/2+r*3,y+v,5.6+r*4.4),(x+L/2-r*2,y+v,5.6+r*4.4),2.3,(1.5,1.2,.82),1.5,8)
def lamp(K,x,y):
    K.lathe('tas',x,y,[(3,0),(2.6,4)],8,(.95,.9,.8)); pipe(K,'ahsap',(x,y,4),(x,y,31),1.1,DARK); pipe(K,'demir',(x,y,29),(x+7,y,31),.7,IRON); K.lathe('altin',x+7,y,[(1.6,22),(2.6,24),(2.2,28.5)],6,(1.2,1.,.55)); K.lathe('demir',x+7,y,[(3,28.5),(0,32)],6,IRON)
def stall(K,x,y,c=(.55,.8,.95)):
    """A fishmonger: sloping trays of fish under an awning."""
    for u in(-13,13):
        for v in(-8,8): pipe(K,'ahsap',(x+u,y+v,0),(x+u,y+v,21 if v<0 else 17),.9,WOOD)
    n=6
    for i in range(n): a,b=x-16+32*i/n,x-16+32*(i+1)/n; k=[(a,y+13,15.5),(b,y+13,15.5),(b,y-10,22),(a,y-10,22)]; K.f('siva',k,[(0,0),(.1,0),(.1,.4),(0,.4)],c if i%2 else (1.1,1.06,.98)); K.f('siva',[(p,q,z-.3) for p,q,z in k[::-1]],None,(.6,.58,.52))
    K.box('ahsap',x-14,y+6,x+14,y+13,0,6,WOOD,20); K.f('ahsap',[(x-14,y+13,6.2),(x+14,y+13,6.2),(x+14,y+3,10),(x-14,y+3,10)],[(0,0),(1,0),(1,.3),(0,.3)],(1.4,1.2,.95))
    for i in range(8):
        for j in range(2): u=x-12+i*3.4; v=y+11-j*4.6; z=7.4+j*1.8; K.lathe('kursun',u,v,[(0,z-.6),(1.4,z),(.9,z+1),(0,z+1.3)],6,(1.5,1.55,1.6) if (i+j)%3 else (1.7,.9,.7))
    for u in(-18,18): K.lathe('ahsap',x+u,y+9,[(3.6,0),(4.6,6),(3.9,6),(3.9,5)],10,(1.5,1.2,.8)); K.lathe('kursun',x+u,y+9,[(3.9,5),(2,6.6),(0,7)],8,(1.5,1.55,1.6))
def oars(K,x,y):
    pipe(K,'ahsap',(x-14,y,0),(x-14,y,15),1.1,DARK); pipe(K,'ahsap',(x+14,y,0),(x+14,y,15),1.1,DARK); pipe(K,'ahsap',(x-16,y,14),(x+16,y,14),1,DARK)
    for i in range(6): u=x-11+i*4.4; pipe(K,'ahsap',(u-2,y+8,0),(u+1,y-2,30),.8,(1.6,1.3,.9),None,6); K.box('ahsap',u+.2,y-2.8,u+2.4,y-2,26,35,(1.5,.5,.4) if i%2 else (1.6,1.3,.9),20)
def cargo(K,x,y,R,n=5):
    """A tidy stack waiting for the ship: bales and casks, not scattered boxes."""
    for i in range(n): K.box('siva',x+i*9-n*4.5,y-7,x+i*9-n*4.5+8,y+5,0,7,(1.15,.95,.66) if i%2 else (.95,.8,.6),18); K.box('ahsap',x+i*9-n*4.5+3.4,y-7.2,x+i*9-n*4.5+4.4,y+5.2,0,7.3,DARK,20)
    for i in range(n-2): K.box('siva',x+i*9-n*4.5+8,y-6,x+i*9-n*4.5+16,y+4,7.3,14,(1.05,.88,.62),18)
    for i in range(3): barrel(K,x+n*4.5+7+i*8.5,y,0,4,11); 
    barrel(K,x+n*4.5+11,y+8,0,4,11)
def jetty(K,x,y0,L,w=13,shed=0):
    """Planks on piles out into the water; y0 at the quay face."""
    k=int(L/4)
    for i in range(k): t=.9+.35*((i*7919)%10)/10; K.box('ahsap',x-w,y0+i*4,x+w,y0+i*4+3.6,.8,2.6,(1.35*t,1.12*t,.84*t),24)
    for y in range(int(y0)+6,int(y0+L)+1,18):
        for s in(-1,1): pipe(K,'ahsap',(x+s*(w+.6),y,-30),(x+s*(w+.6),y,8),1.9,(.85,.7,.55),None,8); K.lathe('siva',x+s*(w+.6),y,[(2.6,3.6),(2.6,5.6)],8,ROPE)
    crate(K,x-6,y0+L*.4,8,2.6); barrel(K,x+6,y0+L*.62,2.6,3.6,9)
def light(K,x,y,h=62):
    """The light at the end of the mole."""
    for i in range(24): a=i*2.4; r=9+i*.95; K.lathe('moloz',x+r*math.cos(a),y+r*math.sin(a),[(8,-34),(6.5,-6),(4,1),(0,2.5)],6,(.74,.7,.62),sc=30)
    K.lathe('moloz',x,y,[(16,-30),(15,5),(0,5)],14,(.95,.9,.8),rep=3,sc=46); K.lathe('tas',x,y,[(9.5,5),(6.6,h),(9,h+2),(9,h+4)],12,(.98,.93,.84),rep=2,sc=60); K.lathe('altin',x,y,[(4.2,h+4),(4.2,h+13)],8,(1.2,1.,.5)); K.lathe('kursun',x,y,[(7,h+13),(0,h+22)],10); K.window((x-2.6,y+9.4),(x+2.6,y+9.4),5,15,.4,'ahsap',(.6,.45,.32))
def dress(K,n,new,un,tree,straight,harbour):
    """Everything on and off the quay. Moves in with the stores beside it."""
    Yq=C.E.QUAYY; R=random.Random(21); Q2=C.K
    def on(x,y,f,*a,**k):
        w=K.warp; straight(x,y); f(K,0,0,*a,**k); K.warp=w
    # from the first day: a fishing shore
    K.lvl=0
    for x in(-140,140,-463,463,-745,745): on(x,979,lamp)
    on(-180,942,nets,58,R); on(170,948,upturned,54,.12); on(232,960,upturned,46,-.12,(1.3,.62,.42)); on(-455,950,nets,54,R); on(455,946,upturned,56,.08,(.8,1.05,1.15))
    on(-128,962,anchor,.5); on(-236,968,coil); on(120,966,coil); on(-420,972,coil,4.4); on(478,970,anchor,-.5); on(-420,944,oars)
    for x,y in((262,968),(272,974),(266,980),(-262,972),(-252,978)): on(x,y,barrel)
    sg=((900,-302),(901,302),(902,-880),(903,880)); KS={s['id']:s for s in harbour}
    for id_,x in sg:
        s=KS[id_]
        if n<s['ks']: continue
        K.lvl=new(id_,s['ks'],s['ku']); g=1 if x>0 else -1; full=n>=s['ku']
        on(x-52,960,stall,(.55,.8,.95) if abs(x)<500 else (1.0,.5,.4)); on(x+34,964,lambda k,a,b:cargo(k,a,b,R)); on(x-6,974,coil)
        if abs(x)<500:
            on(g*182 if g<0 else 160,850,spars,64); on(g*470,852,lambda k,a,b:crane(k,a,b,52,30,a=1.4)); on(g*430,856,anchor,.3*g,1.25)
        else: on(x-g*106,944,nets,46,R); on(x-g*100,852,spars,54,3); on(x+g*60,858,upturned,40,.2)
        if full: on(x+4,948,anchor,.8,1.1); on(x-g*88,972,barrel); on(x-g*96,978,barrel)
    K.lvl=0
