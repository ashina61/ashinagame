# What makes a stronghold of the sea look like one: great round towers, a throne hall under tiles, batteries on the
# shore, janissaries drawn up in ranks, tents in the grass and galleys lying off. No domes, no crescents: this is a
# castle, not a mosque. Used by maket.on_island for the islands of the world map (names ending _t, _h and _k).
import sys,math,random
from arac import *
import binalar as B, sur
from binalar import CREAM,pipe,door,windows
from beden import man,WHITE
pi=math.pi; STONE=(1.06,1.02,.94); RED=(1.2,.35,.3)
_a,sys.argv=sys.argv,[sys.argv[0],'x']; import ordugah as O; sys.argv=_a
# Flags, men and ships are not painted: the game itself puts them on the island, in the colours of its lord and moving.
# What it needs to know is gathered here: [kind, x, y] in units of the picture's plane, and written beside the picture.
LIVE=[]
def mark(K,kind,x=0,y=0,z=0,*more): u,v=K.warp(x,y); X,Q=(u-v)/math.sqrt(2),(u+v)/math.sqrt(2); LIVE.append([kind,X,Q*C.K-(K.z0+z*K.zs)*CE,*more])
def staff(K,x,y,z,h):
    """A bare pole with its gilt head; the cloth is the game's."""
    pipe(K,'ahsap',(x,y,z),(x,y,z+h+3),1.1,(.5,.36,.24),.9,6); K.lathe('altin',x,y,[(1.,z+h+2),(1.9,z+h+5),(0,z+h+8)],8); mark(K,'sancak',x,y,z+h+3,h*CE)
def janissary(K,i=0):
    man(K,(1.15,.16,.12) if i%5 else (.16,.33,.75),(.16,.33,.75),('bork',WHITE),(.16,.11,.08),(1.45,1.2,.5),arms=('shoulder','swing'),step=.3)
    pipe(K,'ahsap',(6.6,-4.4,24.5),(-9,-4.2,50),1.3,(.5,.3,.2),.9,6); pipe(K,'demir',(-4,-4.3,40),(-11,-4.2,54),.8,(6,6,6),.6,6)
def gun(K,*a):
    """Old bronze, dark from the salt of the sea."""
    k=K.swap; K.swap={**k,'bakir':('bakir',(.40,.36,.30))}; sur.cannon(K,*a); K.swap=k
def tower(m,u,v,r,h,z=0,flag=0,guns=0,top=True):
    """A great round tower: battered foot, a walk that juts out on corbels, teeth all round."""
    K=m.put(u,v,1.,0,z); K.lathe('moloz',0,0,[(r*1.16,-6),(r*1.02,h*.3),(r*.96,h-6),(r*1.12,h-1),(r*1.12,h+4),(r*.94,h+4),(r*.94,h+1),(0,h+1)],30,STONE,rep=max(4,round(r/4)),sc=46); n=max(8,round(r*.8))
    for j in range(n): c=2*pi*j/n; x,y=r*1.03*math.cos(c),r*1.03*math.sin(c); K.box('tas',x-1.9,y-1.9,x+1.9,y+1.9,h+4,h+9.5,CREAM,30)
    for zz in (h*.42,h*.68):
        for c in(pi*.10,pi*.40,pi*.72,-pi*.18): x,y=r*.99*math.cos(c),r*.99*math.sin(c); d=(-math.sin(c)*1.7,math.cos(c)*1.7); K.window((x+d[0],y+d[1]),(x-d[0],y-d[1]),zz,zz+8,1.,'cam',(1.1,1.06,1.))
    if guns:
        for c in(pi*.02,pi*.25,pi*.48)[:guns]: gun(K,r*.55*math.cos(c),r*.55*math.sin(c),h+2.5,(math.cos(c),math.sin(c)),.62)
    if flag<0: mark(K,'burc',0,0,h+1)          # the great sancak of the lord stands here, pole and all
    if flag>0: staff(K,0,0,h+1,flag)
def throne(m):
    """The hall of the throne: a tall stone house with an arcade before it, a storey of windows, and roofs of old tile."""
    K=m.put(0,0,1); K.box('kayrak',-74,-60,74,60,0,5,(1.1,1.06,.98),50); [K.box('tas',-20+i*3,60+i*4,20-i*3,64+i*4,0,5-i,(1.14,1.1,1.02),30) for i in range(4)]
    K.box('tas',-62,-50,62,34,5,50,(1.08,1.04,.96),70); B.cornice(K,-62,-50,62,34,50,2,3); windows(K,(-58,34),(58,34),30,43,9,6); windows(K,(62,30),(62,-46),12,24,6,6); windows(K,(62,30),(62,-46),30,43,6,6); door(K,0,34.6,17,24,tint=(1.2,.8,.42))
    B.arcade(K,(-66,52),(66,52),5,28,9,11,stripe=True); B.arcade(K,(74,40),(74,-54),5,28,7,11,stripe=True); K.f('kiremit',[(-69,55,28),(78,55,28),(66,33,35),(-66,33,35)],[(0,0),(3.4,0),(3.2,.6),(.1,.6)]); K.f('kiremit',[(78,55,28),(78,-58,28),(61,-50,35),(61,33,35)],[(0,0),(2.6,0),(2.4,.6),(.1,.6)])
    K.hip('kiremit',-62,-50,62,34,53,17,7); K.box('siva',-33,-29,33,13,60,79,(1.14,1.09,.98),52); K.box('ahsap',-34,-30,34,14,76.5,79,(1.,.72,.48),20); windows(K,(-31,13),(31,13),66,75,6,6); windows(K,(33,11),(33,-27),66,75,4,6); K.hip('kiremit',-33,-29,33,13,79,17,7)
    for x in(-12,12): K.lathe('altin',x,-8,[(1.3,94),(2.2,98),(.7,101),(0,107)],8)
def barrack(m,u,v,a,w=64):
    K=m.put(u,v,1,a); K.box('moloz',-w/2,-15,w/2,15,0,20,STONE,46); K.hip('kiremit',-w/2,-15,w/2,15,20,13,4); windows(K,(-w/2+3,15),(w/2-3,15),8,16,7,4); windows(K,(w/2,12),(w/2,-12),8,16,3,4); door(K,0,15.4,8,13); K.box('moloz',w*.25-3,-4,w*.25+3,2,24,40,(1.,.74,.62),30)
def arc(K,r0,r1,z0,z1,t0,t1,n=6,mat='moloz',t=STONE):
    P=lambda r,q,z:(r*math.cos(q),r*math.sin(q),z)
    for i in range(n):
        a,b=t0+(t1-t0)*i/n,t0+(t1-t0)*(i+1)/n; L=r1*(b-a)/46; H=(z1-z0)/46
        for r,s in((r1,1),(r0,-1)): q=[P(r,a,z0),P(r,b,z0),P(r,b,z1),P(r,a,z1)]; uvs=[(i*L,0),(i*L+L,0),(i*L+L,H),(i*L,H)]; K.f(mat,q if s>0 else q[::-1],uvs if s>0 else uvs[::-1],t)
        K.f('tas',[P(r0,a,z1),P(r1,a,z1),P(r1,b,z1),P(r0,b,z1)],None,(1.14,1.1,1.02))
    for q,s in((t0,1),(t1,-1)): w=[P(r0,q,z0),P(r1,q,z0),P(r1,q,z1),P(r0,q,z1)]; K.f(mat,w if s>0 else w[::-1],None,t)
def battery(K,u,v,z,a,guns=3,k=1.,flag=1):
    """A half-moon of stone at the edge of the cliff, with its guns run out over the sea. Local +x looks out."""
    put=lambda:K.put(u,v,z,k,a); put(); R=31; K.lathe('moloz',0,0,[(R+2,-34),(R,2.6),(0,2.6)],30,STONE,rep=6,sc=46); K.lathe('kayrak',0,0,[(R-5,2.7),(0,2.7)],24,(1.06,1.02,.94)); g=.62 if guns==3 else .5; A=[(i-(guns-1)/2)*g for i in range(guns)]; e=.12; ed=[-1.45]+[q for c in A for q in(c-e,c+e)]+[1.45]
    for t0,t1 in zip(ed[::2],ed[1::2]): arc(K,R-5,R,2.6,11,t0,t1,max(2,round((t1-t0)*6)))
    for c in A: arc(K,R-5,R,2.6,5.,c-e,c+e,1); gun(K,14.5*math.cos(c),14.5*math.sin(c),2.7,(math.cos(c),math.sin(c)),1.)
    mark(K,'tabya',-6,0,2.7,math.degrees(a)); [mark(K,'namlu',30*math.cos(c),30*math.sin(c),7) for c in A]
class Land:
    """The heights of an island, and the places on it that are taken."""
    def __init__(s,J,Z,name):
        s.Z,s.HX,s.HQ,s.st=Z,J['HX'],J['HQ'],2*J['HX']/(Z.shape[1]-1); s.kind=name[-1]; x,q,h,_=J['places'][0]; s.c=(x,q); s.taken=[]; px=J['piers'][0][0] if J['piers'] else 0; s.taken+=[(p[0],p[1]-20,44) for p in J['piers']]
        n,A=dict(t=(3,(.62,1.1,1.6,2.1,2.62)),h=(3,(.86,1.5,2.25)),k=(2,(1.05,2.0)))[s.kind]; s.guns=[]      # none before the gate: there the landing road and the ranks are
        for a in [pi/2+d*o for o in A for d in(-1,1)]+[pi*1.5]: u=s.shore(a); s.guns.append((*u,a,n)); s.taken.append((u[0],u[1],46))
        r=dict(t=232,h=150,k=100)[s.kind]
        s.ranks=[(x+px*.6+d*dict(t=60,h=50,k=34)[s.kind],q+r*dict(t=1.,h=1.05,k=1.06)[s.kind]) for d in(-1,1)]; s.taken+=[(*p,44) for p in s.ranks]
        s.camps=[] if s.kind=='k' else [(x+r*1.10*math.cos(t),q+r*1.02*math.sin(t)) for t in((.20,2.92,3.68,5.74) if s.kind=='t' else (3.75,5.65))]; s.taken+=[(*p,58) for p in s.camps]
    def z(s,x,q): j,i=int((x+s.HX)/s.st+.5),int((q+s.HQ)/(2*s.HQ/(s.Z.shape[0]-1))+.5); return float(s.Z[max(0,min(s.Z.shape[0]-1,i)),max(0,min(s.Z.shape[1]-1,j))])
    def shore(s,a,back=30):
        r=60
        while r<540 and s.z(s.c[0]+r*math.cos(a),s.c[1]+r*math.sin(a))>5: r+=3
        r-=back; p=(s.c[0]+r*math.cos(a),s.c[1]+r*math.sin(a)); return (*p,s.z(*p))
    def free(s,x,q): return all((x-a)**2+(q-b)**2>r*r for a,b,r in s.taken)
def garrison(K,W,L):
    """Everything outside the walls: batteries round the coast, ranks before the gate, tents, and galleys at sea."""
    toward=lambda a:math.atan2(*uv(math.cos(a),math.sin(a))[::-1]); k=dict(t=1.,h=.92,k=.84)[L.kind]
    for i,(x,q,z,a,n) in enumerate(L.guns): battery(K,*uv(x,q),z,toward(a),n,k,1)
    look=toward(pi/2)
    for x,q in L.ranks: K.put(*uv(x,q),L.z(x,q)); mark(K,'talim')
    for n,(x,q) in enumerate(L.camps):
        for i,(dx,dq,w) in enumerate(((0,0,2),(-34,14,1),(32,16,1),(-20,-34,1),(24,-30,1),(4,38,1))):
            X,Q=x+dx,q+dq
            if L.z(X,Q)>12: K.put(*uv(X,Q),L.z(X,Q),(.62 if w==2 else .62),look); (O.otag if w==2 and L.kind=='t' else O.cadir)(K)
