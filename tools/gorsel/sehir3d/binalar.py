# The public buildings of the town, built from the kit. Each stands on (0,0); +v and +u are the sides one sees.
import math,random
from kit import Kit,SC
CREAM=(1.05,1.02,.95); LEAD=(1,1,1)
def at(T,l):
    """A table of the five looks, read at a half look too (1, 1.5, 2 ... 5.5)."""
    i=int(l); f=l-i; return T[i] if not f else T[i]+(T[i+1]-T[i])*f if i+1<len(T) else T[i]+(T[i]-T[i-1])*f*.8
def arcade(K,a,b,z0,z1,n,depth=9,mat='tas',tint=CREAM,stripe=False,pier=.16,open_=True):
    """A wall of pointed arches from a to b with darkness behind it; before the masons come, a verandah of timber posts."""
    if K.st<3:
        dx,dy=b[0]-a[0],b[1]-a[1]; L=math.hypot(dx,dy); dx/=L;dy/=L; nx,ny=-dy,dx; P=lambda t,o=0.:(a[0]+dx*t-nx*o,a[1]+dy*t-ny*o); w=L/n; H=z1-z0; W=(.95,.74,.54)
        K.wall('cam' if open_ else mat,P(0,depth),P(L,depth),z0,z1,(1.6,1.4,1.2)); K.f('kayrak',[(*P(0),z0+.3),(*P(L),z0+.3),(*P(L,depth),z0+.3),(*P(0,depth),z0+.3)],[(0,0),(L/60,0),(L/60,.15),(0,.15)],(.8,.78,.74))
        for i in range(n+1):
            t=min(L-1.4,max(1.4,i*w)); p,q=P(t-1.4),P(t+1.4); K.wall('ahsap',p,q,z0,z1,W,30); K.wall('ahsap',P(t+1.4),P(t+1.4,3),z0,z1,(.6,.46,.34),30)
            if K.st==2: K.wall('tas',P(t-2.4,-.5),P(t+2.4,-.5),z0,z0+H*.22,(1.05,1.02,.95),60)
            for s in(-1,1):
                if 0<t+s*w*.3<L: A,B=(P(t+s*w*.3),P(t)) if s<0 else (P(t),P(t+s*w*.3)); za,zb=(z1-H*.12,z1-H*.36) if s<0 else (z1-H*.36,z1-H*.12); K.f('ahsap',[(*A,za-1.2),(*B,zb-1.2),(*B,zb+1.2),(*A,za+1.2)],[(0,0),(.2,0),(.2,.05),(0,.05)],W)
        K.wall('ahsap',P(0,-.3),P(L,-.3),z1-H*.14,z1,W,30); return
    dx,dy=b[0]-a[0],b[1]-a[1]; L=math.hypot(dx,dy); dx/=L;dy/=L; nx,ny=-dy,dx; w=L/n; p=w*pier; P=lambda t,o=0.:(a[0]+dx*t-nx*o,a[1]+dy*t-ny*o)
    H=z1-z0; sp=z0+H*.45; top=z0+H*.86; r=(w-2*p)/2
    K.wall('cam' if open_ else mat,P(0,depth),P(L,depth),z0,z1,(1.6,1.4,1.2) if open_ else (.55,.52,.48))
    K.f('kayrak',[(*P(0),z0+.3),(*P(L),z0+.3),(*P(L,depth),z0+.3),(*P(0,depth),z0+.3)],[(0,0),(L/60,0),(L/60,.15),(0,.15)],(.8,.78,.74))
    for i in range(n):
        c=(i+.5)*w; N=8; cu=[]
        for k in range(N+1):
            t=k/N; x=r*(1-t); y=(top-sp)*(1-(1-t)**1.0*1.0)**.0 if 0 else (top-sp)*math.sqrt(max(0,1-(x/r)**1.75)); cu.append((x,sp+y))
        for sg in(-1,1):
            q=(c-w/2,c-r) if sg<0 else (c+r,c+w/2)
            K.wall(mat,P(q[0]),P(q[1]),z0,sp,tint,70,q[0]/70); e=c+sg*r; pa,pb=(P(e),P(e,depth*.5)) if sg<0 else (P(e,depth*.5),P(e)); K.wall(mat,pa,pb,z0,sp,(tint[0]*.8,tint[1]*.78,tint[2]*.74),70)
            x0,x1=(c-w/2,c-r) if sg<0 else (c+r,c+w/2); K.wall(mat,P(x0),P(x1),sp,z1,tint,70,x0/70)
            for k,((xa,za),(xb,zb)) in enumerate(zip(cu,cu[1:])):
                A,B=(c-xa,c-xb) if sg<0 else (c+xb,c+xa); zA,zB=(za,zb) if sg<0 else (zb,za); tt=(1.0,.42,.32) if stripe and k%2 else tint
                K.f(mat,[(*P(A),zA),(*P(B),zB),(*P(B),z1),(*P(A),z1)],[(A/70,zA/70),(B/70,zB/70),(B/70,z1/70),(A/70,z1/70)],tint)
                if stripe:                                        # the ring of the arch in two colours
                    s=1.14; za2,zb2=sp+(zA-sp)*s+1.2,sp+(zB-sp)*s+1.2; A2,B2=c+(A-c)*s,c+(B-c)*s; K.f(mat,[(*P(A,-.4),zA),(*P(B,-.4),zB),(*P(B2,-.4),zb2),(*P(A2,-.4),za2)],[(0,0),(.05,0),(.05,.05),(0,.05)],tt)
                K.f(mat,[(*P(A),zA),(*P(A,depth*.5),zA),(*P(B,depth*.5),zB),(*P(B),zB)],[(0,0),(.1,0),(.1,.05),(0,.05)],(.7,.66,.6))
def cornice(K,x0,y0,x1,y1,z,o=2,h=2.6):
    if K.st<3: K.box('ahsap',x0-.8,y0-.8,x1+.8,y1+.8,z-2.4,z,(.8,.62,.46),30); return
    K.box('tas',x0-o,y0-o,x1+o,y1+o,z-h,z,(1.12,1.09,1.02),70)
    if K.st>=5: K.box('altin',x0-o-.3,y0-o-.3,x1+o+.3,y1+o+.3,z-h*.36,z-h*.05)
def lead(K,x0,y0,x1,y1,z,h=2):
    if K.st<3 and min(x1-x0,y1-y0)>16: K.hip('kursun',x0,y0,x1,y1,z,min(x1-x0,y1-y0)*(.26 if K.st==1 else .22),4); return
    K.box('kursun',x0,y0,x1,y1,z,z+h,LEAD,60)
def windows(K,a,b,z0,z1,n,w=6,mat='cam',arch=True):
    dx,dy=b[0]-a[0],b[1]-a[1]
    for i in range(n):
        t=(i+.5)/n; L=math.hypot(dx,dy); e=w/2/L; p=lambda s:(a[0]+dx*s,a[1]+dy*s); K.window(p(t-e),p(t+e),z0,z1,.5,mat,(1.0,.96,.88))
def steps(K,x0,x1,y,n=5,d=4,h=2):
    for i in range(n): K.box('kayrak',x0-i*2,y,x1+i*2,y+(i+1)*d,0,(n-i)*h,(1.05,1.02,.97))
def banner(K,x,y,z,h=26,c=(1,.35,.3)):
    K.box('ahsap',x-.6,y-.6,x+.6,y+.6,z,z+h+4,(.6,.5,.4)); K.f('kumas',[(x+.6,y,z+h*.35),(x+11,y,z+h*.35),(x+11,y,z+h),(x+.6,y,z+h)],None,c)
def alem(K,x,y,z,s=1.):
    """Gilded finial with a crescent."""
    if K.st<2: return
    if K.civil: K.lathe('altin',x,y,[(1.*s,z-1),(1.7*s,z+3*s),(.6*s,z+5*s),(0,z+9*s)],8); return
    K.lathe('altin',x,y,[(1.2*s,z-1),(.7*s,z+2*s),(2*s,z+4.4*s),(.6*s,z+7*s),(1.3*s,z+9*s),(.4*s,z+11*s),(.4*s,z+13*s)],8)
    P=[(3*math.cos(q),3*math.sin(q)) for q in [math.pi*(-.5)+(k-6)*.40 for k in range(13)]]; c=z+16*s
    for i,((a,b),(d,e)) in enumerate(zip(P,P[1:])): w=.75*math.sin(math.pi*(i+.7)/12.4)+.12; pipe(K,'altin',(x+a*s*.7071,y-a*s*.7071,c+b*s),(x+d*s*.7071,y-d*s*.7071,c+e*s),w*s,(1,1,1),None,5)
def spire(K,x,y,z,r,h,n=8):
    K.lathe('tas',x,y,[(r*1.02,z-3),(r*1.16,z)],n,(1.12,1.09,1.02)); K.lathe('kursun',x,y,[(r*1.3,z),(r*1.3,z+1.4),(r*.86,z+h*.26),(r*.5,z+h*.56),(r*.2,z+h*.86),(0,z+h)],n,LEAD,rep=max(3,round(r/5)),sc=60); alem(K,x,y,z+h,max(.8,r/15))
def merlons(K,x0,y0,x1,y1,z,mat='tas',k=7.5,s=11):
    """Battlements round the top of a block."""
    for a,b,ax in((x0,x1,0),(y0,y1,1)):
        n=max(2,round((b-a)/s))
        for i in range(n):
            t=a+(b-a)*(i+.5)/n
            for o in((y0+1.8,y1-1.8) if ax==0 else (x0+1.8,x1-1.8)):
                p=(t,o) if ax==0 else (o,t); w,d=(3.2,1.8) if ax==0 else (1.8,3.2); K.box(mat,p[0]-w,p[1]-d,p[0]+w,p[1]+d,z,z+k,(1.08,1.05,.98),70)
def divan0(K,tree,l=1):
    f=at([0,.86,.93,1.,1.1,1.2],l); STONE=(1.04,1.01,.94) if l<5 else (1.12,1.09,1.02)
    K.box('kayrak',-152,-152,152,94,0,1.6,(1.02,1.,.95)); [K.box('cim',*q,1.6,2.4) for q in((-104,-70,-14,70),(14,-70,118,70))]
    # the council hall with its three domes and deep eaves
    h=48*f; K.box('tas',-66,-150,66,-100,0,h,STONE,84); cornice(K,-66,-150,66,-100,h+1); lead(K,-66,-150,66,-100,h+1); K.dome(0,-125,h+3,29*f,(9 if l<4 else 13)*f,0); alem(K,0,-125,h+3+((9 if l<4 else 13)*f+1.6)+29*f*.92,1.25) if l>1 else 0
    for x in(-46,46): K.dome(x,-125,h+3,19*f,6*f,0); alem(K,x,-125,h+3+7.6*f+19*f*.92,.95) if l>1 else 0
    windows(K,(-66,-100),(66,-100),h-15,h-4,9,6); windows(K,(66,-100),(66,-150),h-15,h-4,3,6); arcade(K,(-66,-82),(66,-82),2,29*f,9,18,stripe=True); arcade(K,(66,-82),(66,-100),2,29*f,1,14,stripe=True)
    K.f('kursun',[(-74,-74,28*f),(74,-74,28*f),(74,-100,36*f),(-74,-100,36*f)],[(0,0),(3.4,0),(3.4,.5),(0,.5)],LEAD); K.box('altin',-74,-74.6,74,-73.6,26.6*f,28*f); K.f('ahsap',[(-74,-74,27*f),(-74,-100,27*f),(74,-100,27*f),(74,-74,27*f)],None,(.8,.62,.45))
    if 'cini' in K.tex: K.wall('cini',(-66,-99.4),(66,-99.4),36.5*f,h-16.5,(1,1,1),30)
    # the tower of justice
    x,y,r=-88,-124,17; T=at([0,66,86,104,116,130],l); K.box('tas',x-r,y-r,x+r,y+r,0,T,STONE,84)
    for z in(T*.36,T*.69,T): cornice(K,x-r,y-r,x+r,y+r,z,2.2)
    for z in(T*.48,T*.79): windows(K,(x-r,y+r),(x+r,y+r),z,z+15*f,2,7); windows(K,(x+r,y+r),(x+r,y-r),z,z+15*f,2,7)
    r2=13.6; K.box('cam',x-r2+1.5,y-r2+1.5,x+r2-1.5,y+r2-1.5,T,T+21*f)
    for i in range(4):
        for q in((x-r2+i*2*r2/3,y+r2),(x+r2,y-r2+i*2*r2/3),(x-r2,y-r2+i*2*r2/3)): K.lathe('tas',*q,[(1.9,T),(1.5,T+3),(1.4,T+18*f),(2.2,T+21*f)],8,(1.15,1.12,1.05))
    K.box('tas',x-r2-1.5,y-r2-1.5,x+r2+1.5,y+r2+1.5,T+20*f,T+25*f,(1.1,1.07,1),84); spire(K,x,y,T+25*f,r2*1.22,(44 if l>1 else 30)*f)
    # the women's quarter behind it: roofs, small domes and many chimneys
    z=40*f; K.box('tas',-152,-152,-105,-98,0,z,STONE,84); lead(K,-152,-152,-105,-98,z); cornice(K,-152,-152,-105,-98,z); windows(K,(-152,-98),(-105,-98),14,30*f,3,7)
    for x,y in((-141,-139),(-141,-113),(-117,-139),(-117,-111)): K.dome(x,y,z+2,10,3,1,n=16)
    for x,y in ((-129,-126),) if l<3 else ((-129,-146),(-129,-126),(-129,-104)): K.box('tas',x-2.6,y-2.6,x+2.6,y+2.6,z,z+17,(.98,.94,.86),60); K.lathe('kursun',x,y,[(4.4,z+17),(0,z+25)],8)
    # the treasury and its loggia on the right
    z=36*f; K.box('tas',66,-152,152,-104,0,z,STONE,84); cornice(K,66,-152,152,-104,z+1); lead(K,66,-152,152,-104,z+1); [K.dome(x,-128,z+3,16,5,1,n=20) for x in(90,128)]; arcade(K,(74,-90),(152,-90),2,24*f,5,14,stripe=True); arcade(K,(152,-90),(152,-104),2,24*f,1,10,stripe=True); K.f('kursun',[(72,-86,24*f),(156,-86,24*f),(156,-104,30*f),(72,-104,30*f)],[(0,0),(2,0),(2,.4),(0,.4)],LEAD); windows(K,(152,-104),(152,-152),10,26*f,3,7)
    # the kitchens on the left: a row of domes, each with its tall chimney
    z=30*f; K.box('tas',-152,-98,-116,82,0,z,STONE,84); cornice(K,-152,-98,-116,82,z+1); lead(K,-152,-98,-116,82,z+1); arcade(K,(-108,82),(-108,-96),2,22*f,11,10); K.f('kursun',[(-105,84,22*f),(-105,-98,22*f),(-117,-98,27*f),(-117,84,27*f)],[(0,0),(4,0),(4,.3),(0,.3)],LEAD); windows(K,(-152,82),(-116,82),9,22,2,7)
    for i in range(5):
        y=-78+i*34; K.dome(-134,y,z+3,13.5,3,0,n=18); K.lathe('tas',-146,y+16,[(5.2,z),(4,z+24*f),(5,z+25*f),(5,z+28*f)],10,(1.02,.98,.9)); K.lathe('kursun',-146,y+16,[(6,z+28*f),(0,z+39*f)],10)
    # colonnade along the right of the court
    z=23*f
    if l>=3: arcade(K,(152,82),(152,-88),0,z,9,20,stripe=l>=4); K.box('kursun',128,-88,154,84,z,z+1.8,LEAD)
    else:                                                           # at first only a wall, an orchard and a small stable
        K.box('tas',143,-104,152,84,0,z*.8,STONE,84); [tree('cinar',122,y,.62) for y in(-66,-34,-2,30,60)]
        if l>=1.5: K.box('siva',112,-96,143,-50,0,24,(1.02,.95,.84),52); K.hip('kiremit',112,-96,143,-50,24,11,3); windows(K,(112,-50),(143,-50),7,17,3,5)
    if l>=4: [K.dome(140,-74+i*21.5,z+1.8,9,1.6,0,n=14) for i in range(8)]
    # the outer wall and the great gate between its two pointed towers
    z=25*f
    for x0,x1 in((-152,-36),(36,152)): K.box('tas',x0,84,x1,94,0,z,STONE,84); K.box('tas',x0,83.4,x1,94.6,z-4,z-2,(1.12,1.09,1.02),84); merlons(K,x0,84,x1,94,z)
    G=52*f; K.box('tas',-32,76,32,100,0,G,(1.08,1.05,.98),84); cornice(K,-32,76,32,100,G-2,1.6); merlons(K,-32,76,32,100,G); N=10; w=13.5; sp=G*.34; top=G*.68
    cu=[(-w,0),(w,0)]+[(w*math.cos(math.pi*k/N),sp+(top-sp)*math.sqrt(max(0,1-abs(math.cos(math.pi*k/N))**1.7))) for k in range(N+1)]; K.f('altin',[(q*1.16,100.5,p*1.05) for q,p in cu],[(0,0)]*len(cu),(.8,.72,.5)); K.f('cam',[(q,100.9,p) for q,p in cu],[(0,0)]*len(cu)); K.f('ahsap',[(q*.8,101.2,p*.8) for q,p in cu],[(q/40,p/40) for q,p in cu],(.7,.62,.5))
    K.f('cini' if 'cini' in K.tex else 'boya',[(-17,100.6,G*.78),(17,100.6,G*.78),(17,100.6,G*.92),(-17,100.6,G*.92)],[(0,0),(.8,0),(.8,.2),(0,.2)],(1,1,1) if 'cini' in K.tex else (.35,1.1,.95)); K.box('altin',-18,100.4,18,101,G*.92,G*.945); K.box('altin',-18,100.4,18,101,G*.76,G*.785)
    for s in(-1,1):
        x,y=s*42,92; H=at([0,44,58,78,86,97],l); K.lathe('tas',x,y,[(17,0),(16,6),(15.2,H-9),(16.6,H-7),(16.6,H)],8,(1.08,1.05,.98),rep=2,sc=84); spire(K,x,y,H,16.4,(42 if l>2 else 30)*f)
        for z in((H*.34,H*.64) if l>1 else (H*.5,)):
            for q in(1,3): t=math.pi*(q)/4 if 0 else math.pi*(2*q-1)/8; r=15.6*math.cos(math.pi/8)+.3; m=(x+r*math.cos(t),y+r*math.sin(t)); e=(-math.sin(t)*2.6,math.cos(t)*2.6); K.window((m[0]+e[0],m[1]+e[1]),(m[0]-e[0],m[1]-e[1]),z,z+11,.4,'cam',(1.0,.96,.88))
        banner(K,s*70,100,0,40); banner(K,s*96,100,0,40) if l>=2.5 else 0; banner(K,s*122,100,0,40) if l>=4.5 else 0
    steps(K,-15,15,101,3,4,1.2)
    # the court: planes, cypresses, a fountain; at the last a tiled kiosk
    for p in((-88,40),(-60,-30),(40,-52),(96,44),(100,-30)): tree('servi',*p,.95)
    l<5 and (tree('cinar',-46,44,1.15),tree('cinar',60,30,1.2)); l<3 and [tree('cinar',x,y,.6) for x in(-84,-56,56,84) for y in(-34,6)]
    x,y=(0,4) if l<4 else (0,44); K.lathe('tas',x,y,[(13,2),(13,7),(11,7),(11,4)],8,(1.12,1.1,1.05)); K.lathe('su',x,y,[(11,5.6),(0,5.6)],8); K.lathe('tas',x,y,[(1.8,5),(1.4,11),(4,13),(0,13)],8,(1.12,1.1,1.05))
    if 1.5<=l<3:                                                    # a lodge for the guard outside the wall, flower beds along the path
        for s in((-1,) if l<2 else (-1,1)): x=s*118; K.box('siva',x-17,96,x+17,118,0,20,(1.02,.95,.84),52); K.hip('kiremit',x-17,96,x+17,118,20,11,3); windows(K,(x-17,118),(x+17,118),7,16,3,5); windows(K,(x+17,118),(x+17,96),7,16,2,5)
    if l>=1.5: [K.lathe('cicek',s*21,-60+i*7,[(2,2),(2.2,5),(0,6.6)],6,[(1,1,1),(1.4,8,6),(1.5,1.2,.6)][i%3]) for s in(-1,1) for i in range(20) if not -52<-60+i*7<14 or l<3.5]
    if 2.5<=l<4: x,y=0,-34; [pipe(K,'ahsap',(x+20*math.cos(q),y+20*math.sin(q),2),(x+20*math.cos(q),y+20*math.sin(q),24),1.4,WOOD) for q in [math.pi*i/3 for i in range(6)]]; K.lathe('kursun' if l>=3 else 'kiremit',x,y,[(27,23),(12,33),(0,42)],6,rep=6); K.lathe('kayrak',x,y,[(24,2),(24,4),(0,4)],6)
    if l>=3.5:                                                      # corner towers on the outer wall
        for s in(-1,1): h=at([0,0,0,40,50,60],l); K.lathe('tas',s*144,90,[(12.6,0),(12,6),(11.2,h),(12.4,h+2),(12.4,h+8)],8,(1.1,1.07,1.),rep=2,sc=84); spire(K,s*144,90,h+8,12.2,32)
    if l>=5.5:                                                      # gilt lattice on the towers of the gate, a second row of flags, lamps on the wall
        for s in(-1,1): K.lathe('altin',s*42,92,[(17.4,H-10),(17.4,H-7)],8); K.lathe('altin',s*42,92,[(16.2,H*.55),(16.2,H*.575)],8); [K.lathe('altin',s*q,89,[(2,z),(1.4,z+3),(2.8,z+7),(0,z+13)],8) for q in(66,92,118)]; [banner(K,s*q,164,0,46) for q in(30,90,150)]
        K.lathe('altin',-88,-124,[(20,T*.69),(20,T*.72)],4)
    if l>=4.5:                                                      # long pools and rose beds on both sides of the kiosk
        for s in(-1,1): K.box('tas',s*66-13,-40,s*66+13,34,2,4.4,(1.16,1.13,1.06),60); K.f('su',[(s*66-11,32,4.7),(s*66+11,32,4.7),(s*66+11,-38,4.7),(s*66-11,-38,4.7)]); [K.lathe('tas',s*66,y,[(1.5,4),(1.1,9),(4.4,11),(4.4,12),(0,12)],10,(1.15,1.13,1.08)) for y in(-22,16)]
    if l>=4:
        x,y=0,-20; K.lathe('kayrak',x,y,[(30,2),(30,6),(0,6)],8); K.lathe('cini' if 'cini' in K.tex else 'siva',x,y,[(17,6),(17,28)],8,(1,1,1) if 'cini' in K.tex else (.5,.85,.9),rep=5,sc=42)
        for i in range(8): q=2*math.pi*i/8; K.lathe('tas',x+25*math.cos(q),y+25*math.sin(q),[(1.6,6),(1.2,8),(1.1,25),(2,28)],8,(1.15,1.12,1.05)); q+=math.pi/8; r=17*math.cos(math.pi/8)+.4; m=(x+r*math.cos(q),y+r*math.sin(q)); e=(-math.sin(q)*3.4,math.cos(q)*3.4); K.window((m[0]+e[0],m[1]+e[1]),(m[0]-e[0],m[1]-e[1]),10,24,.4,'cam',(1.1,1.06,.98))
        K.lathe('altin',x,y,[(33,27.4),(33.4,28.8)],8); K.lathe('kursun',x,y,[(33.2,28.8),(20,34),(16,36)],8,rep=6); K.dome(x,y,36,16,3,0,n=24); alem(K,x,y,39+16*.92,.9)
    # the square before the gate
    for p in((-130,136),(-96,150),(120,146),(150,120)): tree('servi',*p,1.05)
    tree('cinar',-60,146,1.1); x,y=78,132; K.lathe('tas',x,y,[(15,0),(15,14),(16.5,15),(16.5,17)],8,(1.12,1.1,1.05),rep=2,sc=60); K.lathe('kursun',x,y,[(22,17),(13,22),(9,24)],8,rep=5); K.dome(x,y,24,9,1.5,0,n=16); alem(K,x,y,25+9*.92,.7)
    if l>=2.5:
        for q in range(-150,151,60 if l<4.5 else 30): K.lathe('tas',q,162,[(3.4,0),(2,4),(1.6,20),(2.6,22)],8,(1.1,1.08,1.03)); K.lathe('altin',q,162,[(2.6,22),(3.4,28),(0,34)],8)
def medrese(K,tree,l=1):
    a=70; w=30; z=25
    K.box('kayrak',-a,-a,a,a,0,1.5,(1,.98,.93))
    for x0,y0,x1,y1,s in((-a,-a,a,-a+w,'N'),(-a,-a+w,-a+w,a,'W'),(a-w,-a+w,a,a,'E')):
        K.box('tas',x0,y0,x1,y1,0,z,CREAM,84); cornice(K,x0,y0,x1,y1,z,1.4,2); lead(K,x0,y0,x1,y1,z,1.4); n=5 if s=='N' else 4
        for i in range(n):
            t=(i+.5)/n; p=(x0+(x1-x0)*t,(y0+y1)/2) if s=='N' else ((x0+x1)/2,y0+(y1-y0)*t); K.dome(*p,z+1.4,11.5,2,0,n=16)
            if s=='E': K.box('tas',a-7,p[1]-13,a-3,p[1]-9,z,z+13,(.95,.92,.86)); K.lathe('kursun',a-5,p[1]-11,[(3.4,z+13),(0,z+19)],8)
    arcade(K,(-a+w,-a+w+.5),(a-w,-a+w+.5),1.5,21,4,7); arcade(K,(a,a),(a,-a),1.5,1.6,1,1) if 0 else None
    windows(K,(a,a),(a,-a+w),6,17,4,6); windows(K,(a-w,a),(a,a),6,17,1,7); windows(K,(-a,a),(-a+w,a),6,17,1,7)
    # the domed lecture room with the observatory terrace
    r=27; x,y=16,-a+20; K.box('tas',x-r,y-r+4,x+r,y+r,0,50,(1.08,1.05,.98),84); cornice(K,x-r,y-r+4,x+r,y+r,50); lead(K,x-r,y-r+4,x+r,y+r,50); K.dome(x,y+2,52,21,8,1); windows(K,(x-r,y+r),(x+r,y+r),30,43,3,6); windows(K,(x+r,y+r),(x+r,y-r),30,43,2,6); windows(K,(x-r,y+r),(x+r,y+r),3,21,1,11,'ahsap')
    tx,ty,tz=-46,46,z+1.4; K.box('tas',-a-1,a-34,-a+w+8,a+1,z-1,z+8,(1.08,1.05,.98),84,'kayrak'); tz=z+8
    for q in range(3): e=q*2.094+.4; pipe(K,'ahsap',(tx+8*math.cos(e),ty+8*math.sin(e),tz),(tx,ty,tz+19),.9,(1.1,.9,.7))
    pipe(K,'altin',(tx-9,ty+7,tz+11),(tx+15,ty-11,tz+34),3.1,(1,1,1),r1=2.2); pipe(K,'altin',(tx+13.4,ty-9.8,tz+32.5),(tx+17,ty-12.5,tz+36),3.4,(1,1,1)); pipe(K,'altin',(tx-12,ty+9.2,tz+8.2),(tx-9,ty+7,tz+11),1.6,(1,1,1))
    gate(K,-20,20,a-3,28); K.box('moloz',-a+w,a-4,-20,a,0,9,(1,.98,.93),40); K.box('moloz',20,a-4,a-w,a,0,9,(1,.98,.93),40)
    K.lathe('tas',0,14,[(9,1.5),(9,6),(7.6,6),(7.6,3)],8,(1.1,1.08,1.03)); K.lathe('su',0,14,[(7.6,5),(0,5)],8); tree('cinar',-20,30,.62); tree('servi',24,30,.7)
def gate(K,x0,x1,y,h): K.box('tas',x0,y-3,x0+9,y+5,0,h,(1.08,1.05,.98),84); K.box('tas',x1-9,y-3,x1,y+5,0,h,(1.08,1.05,.98),84); K.box('tas',x0,y-3,x1,y+5,h-8,h,(1.08,1.05,.98),84); K.f('ahsap',[(x0+9,y,0),(x1-9,y,0),(x1-9,y,h-8),(x0+9,y,h-8)],[(0,0),(.4,0),(.4,.4),(0,.4)],(.9,.7,.5)); cornice(K,x0,y-3,x1,y+5,h+1,1.5,2)
def pipe(K,mat,a,b,r,tint=(1,1,1),r1=None,n=10):
    from mathutils import Vector
    a,b=Vector(a),Vector(b); d=(b-a).normalized(); u=d.cross(Vector((0,0,1)));  u=(u if u.length>.01 else Vector((1,0,0))).normalized(); v=d.cross(u); r1=r if r1 is None else r1
    P=lambda c,r,t:tuple(c+u*(r*math.cos(t))+v*(r*math.sin(t))); T=[-2*math.pi*i/n for i in range(n+1)]
    for s,t in zip(T,T[1:]): K.f(mat,[P(a,r,s),P(a,r,t),P(b,r1,t),P(b,r1,s)],[(0,0),(.05,0),(.05,.3),(0,.3)],tint)
    K.f(mat,[P(b,r1,t) for t in T[:-1]],[(0,0)]*n,tint); K.f(mat,[P(a,r,t) for t in T[:-1]][::-1],[(0,0)]*n,tint)
def hamam(K,tree,l=1):
    K.box('tas',-58,-50,58,40,0,34,CREAM,84); cornice(K,-58,-50,58,40,35); lead(K,-58,-50,58,40,35)
    def eyes(x,y,z,r):                                            # round glass eyes in the dome
        if K.st<3: return
        for ring,(el,n) in enumerate(((.55,8),(.95,5))):
            for i in range(n):
                t=2*math.pi*(i+ring*.5)/n; c,s=math.cos(el),math.sin(el); K.lathe('cam',x+r*c*math.cos(t)*1.0,y+r*c*math.sin(t)*1.0,[(1.7,z+r*.92*s-1.2),(1.7,z+r*.92*s+1.1),(0,z+r*.92*s+1.9)],7,(3,4,4))
    K.dome(-14,-6,37,34,6,1); eyes(-14,-6,44.6,34)
    for x,y in((36,-34),(36,-8),(36,20),(-44,28) if 0 else (12,31)): K.dome(x,y,37,12.5,2,1 if x>30 else 0,n=18); eyes(x,y,40.6,12.5)
    K.box('tas',-46,40,-8,52,0,36,(1.15,1.13,1.08),84); cornice(K,-46,40,-8,52,37); K.window((-37,52),(-17,52),0,26,.4,'cam',(1.1,1.08,1.03)); K.window((-32,52),(-22,52),0,17,.9,'ahsap',(.6,.45,.32))
    windows(K,(0,40),(58,40),14,25,3,6); windows(K,(58,40),(58,-50),14,25,4,6)
    K.box('moloz',58,-50,76,-16,0,24,(1,.98,.93),46); K.hip('kiremit',58,-50,76,-16,24,6); K.box('tas',62,-44,71,-35,24,74,(.95,.9,.82),70); K.box('kursun',61,-45,72,-34,74,76)
    for i in range(5):
        for j in range(3-i//2): pipe(K,'ahsap',(66+i*3.4+j*1.7,-10,2+j*3),(66+i*3.4+j*1.7,8,2+j*3),1.6,(1.6,1.2,.8),n=7)
    for i,c in enumerate(((1,.35,.3),(1.6,2.6,2.6),(1,.35,.3),(1.6,2.6,2.6))): x=2+i*13; K.f('kumas',[(x,60,5),(x+11,60,5),(x+11,60,17),(x,60,17)],None,c)
    pipe(K,'ahsap',(0,60,17),(54,60,17),.4); pipe(K,'ahsap',(0,60,0),(0,60,18),.8); pipe(K,'ahsap',(54,60,0),(54,60,18),.8)
def bedesten(K,tree,l=1):
    x0,y0,x1,y1=-74,-46,70,40; K.box('tas',x0,y0,x1,y1,0,40,CREAM,84); cornice(K,x0,y0,x1,y1,41); lead(K,x0,y0,x1,y1,41)
    for i in range(4):
        for j in range(2): K.dome(x0+18+i*36,y0+22+j*42,43,16.5,4,1,n=20)
    arcade(K,(x0-2,y1+20),(x1+20,y1+20),0,24,8,18); arcade(K,(x1+20,y1+20),(x1+20,y0),0,24,6,18)
    K.f('kiremit',[(x0-6,y1+25,23),(x1+25,y1+25,23),(x1,y1,31),(x0-6,y1,31)],[(0,0),(2.9,0),(2.4,.5),(0,.5)],(.95,.95,.95)); K.f('kiremit',[(x1+25,y1+25,23),(x1+25,y0-3,23),(x1,y0-3,31),(x1,y1,31)],[(0,0),(2,0),(2,.5),(.45,.5)],(.95,.95,.95))
    windows(K,(x0,y1),(x1,y1),32,38,8,5); windows(K,(x1,y1),(x1,y0),32,38,5,5); R=random.Random(1)
    cols=[(1,.35,.3),(1,.4,.32),(.5,2.2,2.6),(1.1,2.2,.8),(1,.3,.3),(1.2,2.4,1)]
    for i in range(6): x=x0+8+i*26; K.f('kumas',[(x-9,y1+33,11),(x+9,y1+33,11),(x+9,y1+20,18),(x-9,y1+20,18)],None,cols[i%4])
    for i in range(16):
        x,y=(R.uniform(x0,x1+10),y1+R.uniform(27,34)) if i<10 else (x1+R.uniform(27,33),R.uniform(y0,y1)); 
        if i%3==0: K.lathe('bakir',x,y,[(2,0),(3.2,3),(1.4,6),(2,7)],8,(1.3,1.2,1.1))
        elif i%3==1: K.box('kumas',x-4,y-3,x+4,y+3,0,R.uniform(3,6),cols[i%6])
        else: K.lathe('siva',x,y,[(2.6,0),(3,3),(1.8,5.5)],8,(.9,.75,.5))
def kahvehane(K,tree,l=1):
    K.box('moloz',-64,-54,40,40,0,6,(1,.98,.93),46,'kayrak'); K.box('siva',-60,-50,0,2,6,30,(1.02,.95,.82),52)
    for a,b in((0,2),(0,-50),(-60,2)): K.box('ahsap',a-1,b-1,a+1,b+1,6,30,(.8,.65,.5))
    windows(K,(-60,2),(0,2),13,25,4,8); windows(K,(0,2),(0,-50),13,25,4,8); K.hip('kiremit',-60,-50,0,2,30,17,8,(.98,1,1.02))
    for x in(-60,-36,-12,12,36):
        K.box('ahsap',x-1,35,x+1,37,6,23,(.9,.7,.5))
    for y in(-50,-28,-6,14): K.box('ahsap',35,y-1,37,y+1,6,23,(.9,.7,.5))
    K.f('kiremit',[(-66,42,22),(42,42,22),(4,6,31),(-66,6,31)],[(0,0),(2.1,0),(1.4,.75),(0,.75)],(.92,.95,1)); K.f('kiremit',[(42,42,22),(42,-56,22),(4,-56,31),(4,6,31)],[(0,0),(2,0),(2,.75),(.7,.75)],(.92,.95,1))
    for x,y in((-48,24),(-18,24),(10,26),(24,0),(24,-32)): K.box('kumas',x-9,y-4,x+9,y+4,6,10,(1,.4,.32) if x<0 else (.5,1.9,1.6)); K.lathe('bakir',x+2,y+8,[(4,6),(4.5,10),(0,10.2)],10,(1.5,1.4,1.2))
    for x,y in((58,20),(62,-14),(52,52),(14,58),(-24,58)): K.lathe('bakir',x,y,[(1,0),(1,5),(5.5,6),(0,6.4)],12,(1.6,1.5,1.3)); [K.lathe('ahsap',x+8*math.cos(q),y+8*math.sin(q),[(2.4,0),(2.4,4),(0,4)],8,(1.1,.85,.6)) for q in(.3,2.4,4.5)]
    tree('cinar',56,2,2.05); tree('cinar',-50,-62,1.0)
    x,y=-52,56; K.box('tas',x-8,y-6,x+8,y+6,0,8,(.95,.9,.82),50); K.lathe('bakir',x,y,[(4,8),(5.4,12),(3.2,17),(4.2,19)],12,(1.8,1.6,1.3)); pipe(K,'ahsap',(x+4,y,15),(x+15,y,20),.8)
ALL=dict(medrese=medrese,hamam=hamam,bedesten=bedesten,kahvehane=kahvehane)
# ---- the other trades
WOOD=(1.1,.85,.62); DARK=(.62,.5,.4); RED=(1,.35,.3)
def hall(K,x0,y0,x1,y1,h,mat='tas',tint=CREAM,roof='kiremit',rh=20,e=6,win=0,wz=(12,24),gable=1,rt=(1,1,1)):
    K.box(mat,x0,y0,x1,y1,0,h,tint,84 if mat=='tas' else 52)
    if roof=='kiremit': K.hip('kiremit',x0,y0,x1,y1,h,rh,e,rt,gable=gable)
    elif roof=='kursun': cornice(K,x0,y0,x1,y1,h+1); lead(K,x0,y0,x1,y1,h+1)
    if win: windows(K,(x0,y1),(x1,y1),*wz,max(1,round(win*(x1-x0)/100)),6); windows(K,(x1,y1),(x1,y0),*wz,max(1,round(win*(y1-y0)/100)),6)
def door(K,x,y,w,h,side='S',tint=(.75,.55,.38)):
    a,b=((x-w/2,y),(x+w/2,y)) if side=='S' else ((x,y+w/2),(x,y-w/2)); K.window(a,b,0,h,.6,'ahsap',(1.1,1.06,.98)); K.window(((a[0]+b[0])/2-.1*(b[0]-a[0]),(a[1]+b[1])/2-.1*(b[1]-a[1])),((a[0]+b[0])/2+.1*(b[0]-a[0]),(a[1]+b[1])/2+.1*(b[1]-a[1])),0,h*.98,1.1,'cam',None)
def crate(K,x,y,s=7,z=0,t=WOOD): K.box('ahsap',x-s/2,y-s/2,x+s/2,y+s/2,z,z+s,t,14)
def barrel(K,x,y,z=0,r=3.6,h=10,t=WOOD,band=None):
    K.lathe('ahsap',x,y,[(r*.82,z),(r,z+h*.35),(r,z+h*.65),(r*.82,z+h),(0,z+h)],12,t,rep=1,sc=30)
    for q in(.2,.72): K.lathe('kumas' if band else 'demir',x,y,[(r*1.04,z+h*q),(r*1.04,z+h*(q+.09))],12,band or (1,1,1))
def sack(K,x,y,s=1.,t=(1.0,.84,.58)): K.lathe('siva',x,y,[(3.4*s,0),(4.3*s,3*s),(3.4*s,7*s),(1.2*s,8.6*s),(1.9*s,10*s),(0,9.6*s)],9,t)
def jar(K,x,y,s=1.,t=(.8,.55,.35),z=0): K.lathe('siva',x,y,[(2*s,z),(4.4*s,z+5*s),(4*s,z+9*s),(1.8*s,z+12*s),(2.5*s,z+13.5*s),(0,z+13*s)],11,t)
def balls(K,x,y,r=2.6):
    for z,n in((0,3),(1,2),(2,1)):
        for i in range(n):
            for j in range(n): c=(n-1)/2; q=(x+(i-c)*2*r,y+(j-c)*2*r,z*r*1.45+r); K.lathe('demir',q[0],q[1],[(r*math.sin(a),q[2]-r*math.cos(a)) for a in [k*math.pi/6 for k in range(7)]],8)
def cannon(K,x,y,L=26,t=(1.3,1.1,.7)):
    pipe(K,'bakir',(x-L/2,y,6),(x+L/2,y,10),3.2,t,2.3,12); pipe(K,'bakir',(x+L/2-2,y,9.7),(x+L/2+1,y,10.2),3.1,t,3.1,12)
    for s in(-4.6,4.6): pipe(K,'ahsap',(x-3,y+s-.8,5),(x-3,y+s+.8,5),5,WOOD,None,12)
    K.box('ahsap',x-L/2-2,y-3,x+3,y+3,2,5,WOOD,20)
def logs(K,x,y,n=4,L=30,r=2.6,t=(1.25,1,.75)):
    for z in range(n):
        for i in range(n-z): pipe(K,'ahsap',(x,y+(i-(n-z)/2)*2*r+r,r+z*r*1.75),(x+L,y+(i-(n-z)/2)*2*r+r,r+z*r*1.75),r,t,None,8)
def chimney(K,x,y,z,h,r=5,brick=(1,.62,.48),cone=True):
    K.lathe('moloz',x,y,[(r*1.15,z),(r*.9,z+h*.8),(r*1.15,z+h*.82),(r*1.15,z+h*.9)],12,brick); 
    if cone: K.lathe('kursun',x,y,[(r*1.35,z+h*.93),(0,z+h*1.2)],12)
    K.lathe('cam',x,y,[(r*.95,z+h*.9),(0,z+h*.9)],12)
def crane(K,x,y,h=60,L=36,t=WOOD,a=.6):
    pipe(K,'ahsap',(x-9,y,0),(x,y,h),1.5,t); pipe(K,'ahsap',(x+7,y-8,0),(x,y,h),1.5,t); pipe(K,'ahsap',(x+7,y+8,0),(x,y,h),1.5,t); e=(x+L*math.cos(a),y+L*math.sin(a)); pipe(K,'ahsap',(x-L*.35*math.cos(a),y-L*.35*math.sin(a),h*.86),(*e,h*1.14),1.7,t); pipe(K,'demir',(*e,h*1.13),(*e,h*.42),.35); return (*e,h*.42)
def flagpole(K,x,y,h,c=RED,z=0): banner(K,x,y,z,h,c)
def lantern(K,x,y,z,c=(1,1,1)): K.lathe('altin',x,y,[(1.4,z),(1.8,z+1),(1.8,z+4),(0,z+6)],6,c)
def palace(K,tree,l=1):
    K.box('tas',-62,-62,50,50,0,6,(1.12,1.1,1.05),84,'kayrak'); steps(K,-24,12,50,3,4,2); c=(-6,-6); n=8
    K.lathe('cini' if 'cini' in K.tex else 'siva',*c,[(46,6),(46,40)],n,(1,1,1) if 'cini' in K.tex else (.5,.85,.9),rep=6,sc=52)
    for i in range(8):
        t=2*math.pi*(i+.5)/8; r=46*math.cos(math.pi/8)+.6; m=(c[0]+r*math.cos(t),c[1]+r*math.sin(t)); q=(-math.sin(t),math.cos(t)); 
        for k in(-9,9): K.window((m[0]-q[0]*(k-4.2),m[1]-q[1]*(k-4.2)),(m[0]-q[0]*(k+4.2),m[1]-q[1]*(k+4.2)),12,32,.4,'cam',(1.1,1.08,1.02))
    for i in range(8): t=2*math.pi*i/8; K.lathe('tas',c[0]+57*math.cos(t),c[1]+57*math.sin(t),[(2.4,6),(1.6,9),(1.5,36),(2.8,40)],10,(1.15,1.13,1.08))
    K.lathe('altin',*c,[(66,39),(67,41)],8); K.lathe('kursun',*c,[(67,41),(44,50),(36,54)],8,rep=10); K.lathe('tas',*c,[(34,53),(34,60)],8,CREAM,rep=3); K.st<3 and K.lathe('kursun',*c,[(37,59),(0,70)],8,rep=8); K.dome(*c,60,33,0,1); 
    K.box('tas',58,-50,84,60,0,4,(1.12,1.1,1.05),84); K.f('su',[(61,57,4.4),(81,57,4.4),(81,-47,4.4),(61,-47,4.4)]); K.lathe('tas',71,5,[(1.6,4),(1.2,10),(5,12),(5,13),(0,13)],10,(1.15,1.13,1.08))
    for p in((-72,60),(-72,20),(-72,-20),(40,-76),(0,-76),(74,72),(-40,76)): tree('servi',*p,.95)
    tree('cinar',30,72,.6)
def ambar(K,tree,l=1):
    hall(K,-72,-46,40,34,56,'tas',CREAM,rh=26,e=6)
    for i in range(6): x=-68+i*20.8; K.box('tas',x-3,34,x+3,42,0,40,(1.08,1.05,.98),84); K.f('tas',[(x-3,42,40),(x+3,42,40),(x+3,34,48),(x-3,34,48)],[(0,0),(.1,0),(.1,.1),(0,.1)],(1.1,1.07,1))
    for i in range(4): y=-40+i*22; K.box('tas',40,y-3,48,y+3,0,40,(1.08,1.05,.98),84); K.f('tas',[(48,y+3,40),(48,y-3,40),(40,y-3,48),(40,y+3,48)],[(0,0),(.1,0),(.1,.1),(0,.1)],(1.1,1.07,1))
    door(K,-16,34,18,24); K.window((-22,34),(-10,34),36,49,.6,'cam',WOOD); pipe(K,'ahsap',(-16,30,53),(-16,48,53),1.2,DARK); pipe(K,'demir',(-16,47,53),(-16,47,24),.35); sack(K,-16,47,1.2)
    for i in range(4): K.window((-60+i*30-3,34) if i not in(1,2) else (-60+i*30-1,34),(-60+i*30+3,34) if i not in(1,2) else (-60+i*30+1,34),42,48,.4)
    R=random.Random(3)
    for i in range(17): sack(K,-66+R.random()*42,50+R.random()*18,R.uniform(.9,1.25))
    for x in(22,40): 
        for s in(-9,9): pipe(K,'ahsap',(x,60+s-1,7),(x,60+s+1,7),7,WOOD,None,14)
    K.box('ahsap',12,52,52,68,8,11,WOOD,20)
    for i in range(26): x,y=R.uniform(14,50),R.uniform(53,67); pipe(K,'altin',(x,y,10),(x+R.uniform(-3,3),y+R.uniform(-3,3),R.uniform(20,27)),1.5,(1.1,1,.8),2.4,6)
    tree('cinar',66,-50,.9)
def kisla(K,tree,l=1):
    a=70; w=34
    for x0,y0,x1,y1 in((-a,-a,a,-a+w),(-a,-a+w,-a+w,a),(a-w,-a+w,a,a-6)):
        K.box('tas',x0,y0,x1,y1,0,20,CREAM,84); K.box('siva',x0-1,y0-1,x1+1,y1+1,20,42,(.78,.36,.3),52); K.hip('kiremit',x0-1,y0-1,x1+1,y1+1,42,13,4)
    windows(K,(-a,a),(-a+w,a),26,37,3,5); windows(K,(a-w,a-6),(a,a-6),26,37,3,5); windows(K,(a,a-6),(a,-a),26,37,13,5); windows(K,(a,a-6),(a,-a),7,15,10,4); windows(K,(-a+w,-a+w),(a-w,-a+w),26,37,6,5); arcade(K,(-a+w,-a+w+.4),(a-w,-a+w+.4),0,20,5,8)
    gate(K,-24,14,a-6,34); K.box('siva',-24,a-10,14,a,34,44,(.78,.36,.3),52); K.hip('kiremit',-24,a-10,14,a,44,8,4); K.box('moloz',-a+w,a-8,-24,a-4,0,16,CREAM,46); K.box('moloz',14,a-8,a-w,a-4,0,16,CREAM,46)
    if l>=4:
        for x,y in((-a+13,a-13),(a-13,-a+13),(a-13,a-19)): K.box('siva',x-15.3,y-15.3,x+15.3,y+15.3,20,62,(.78,.36,.3),52); K.box('tas',x-16.1,y-16.1,x+16.1,y+16.1,40,42,CREAM,84); cornice(K,x-15.3,y-15.3,x+15.3,y+15.3,63); [windows(K,q,w_,47,58,2,5) for q,w_ in(((x-15.3,y+15.3),(x+15.3,y+15.3)),((x+15.3,y+15.3),(x+15.3,y-15.3)))]; K.hip('kursun' if l>=5 else 'kiremit',x-15.3,y-15.3,x+15.3,y+15.3,63,18 if l<5 else 26,4); K.lathe('altin',x,y,[(1.4,79 if l<5 else 87),(2,84 if l<5 else 92),(0,92 if l<5 else 101)],8)
        if l>=5: K.box('tas',-17,a-9,7,a+1,44,58,CREAM,84); K.dome(-5,a-4,58,11,3,1,n=20)
    flagpole(K,-32,a+8,44); flagpole(K,22,a+8,44)
    K.lathe('bakir',-52,a+15,[(5,3),(9,7),(8,14),(9.5,16),(0,14)],14,(1.7,1.5,1.2)); [pipe(K,'demir',(-52+9*math.cos(q),a+15+9*math.sin(q),0),(-52,a+15,24),.6) for q in(0,2.1,4.2)]
    for i in range(3): K.lathe('altin',a+1.5,40-i*30,[(0,0)],3) if 0 else pipe(K,'altin',(a+.5,40-i*34,17),(a+2.5,40-i*34,17),6,(1,1,1),2,14)
    for i in range(6): x=-24+i*9; pipe(K,'ahsap',(x,10,0),(x+3,4,22),.7,DARK); 
    pipe(K,'ahsap',(-26,5,17),(26,5,17),.9,WOOD); balls(K,40,a+14)
def hafiyehane(K,tree,l=1):
    K.box('moloz',-62,-66,-4,-4,0,24,(.95,.93,.88),46); K.box('ahsap',-66,-66,-4,2,24,64,(.62,.52,.45),44)
    for x in(-52,-22): K.box('ahsap',x-9,2,x+9,10,30,56,(.7,.58,.5),44); windows(K,(x-9,10),(x+9,10),35,50,2,5,'cam'); K.hip('kursun',x-9,2,x+9,10,56,5,1.5)
    K.box('ahsap',-4,-46,5,-20,30,56,(.7,.58,.5),44); windows(K,(5,-20),(5,-46),35,50,3,5); K.hip('kiremit',-66,-66,-4,2,64,18,8,(.62,.6,.62)); door(K,-36,-4,12,18); windows(K,(-4,-4),(-4,-66),8,17,3,5)
    K.box('ahsap',-44,-44,-24,-24,76,96,(.62,.52,.45),44); windows(K,(-44,-24),(-24,-24),80,92,2,6); windows(K,(-24,-24),(-24,-44),80,92,2,6); K.hip('kursun',-44,-44,-24,-24,96,12,4); K.lathe('altin',-34,-34,[(1,107),(1.4,110),(0,116)],6)
    pipe(K,'altin',(-26,-20,84),(-8,-8,94),1.8,(1,1,1),1.3); K.box('ahsap',-24,-24,-14,-14,78,79.5,DARK)
    K.box('moloz',-66,64,62,69,0,15,CREAM,46); K.box('moloz',62,-66,67,69,0,15,CREAM,46); K.box('moloz',4,-68,62,-64,0,15,CREAM,46); K.box('moloz',-68,4,-64,64,0,15,CREAM,46); door(K,67,16,10,12,'E'); 
    for p in((40,-44),(46,40),(10,48)): tree('servi',*p,1.05)
    tree('cinar',24,-20,.75); lantern(K,-10,12,14,(1,1.2,.8))
def baltaci_ocagi(K,tree,l=1):
    for x in(-66,-34,-2,30):
        for y in(-52,-8): K.box('tas',x-3,y-3,x+3,y+3,0,8,CREAM,40); K.box('ahsap',x-2.2,y-2.2,x+2.2,y+2.2,8,32,WOOD,30); pipe(K,'ahsap',(x,y,22),(x+9 if x<30 else x-9,y,32),1.2,WOOD)
    K.box('moloz',-68,-56,32,-52,0,30,CREAM,46); K.box('ahsap',-68,-56,-64,-8,0,30,DARK,44); K.box('cam',-64,-51,30,-50,0,30); K.hip('kiremit',-68,-56,32,-6,32,20,8)
    logs(K,-60,-30,4,34); logs(K,-14,-32,3,30); logs(K,-64,46,5,40,3.2); logs(K,46,-40,4,30); 
    for x in(6,44): pipe(K,'ahsap',(x-7,28,0),(x+5,28,26),1.6,WOOD); pipe(K,'ahsap',(x+7,28,0),(x-5,28,26),1.6,WOOD); pipe(K,'ahsap',(x-7,44,0),(x+5,44,26),1.6,WOOD); pipe(K,'ahsap',(x+7,44,0),(x-5,44,26),1.6,WOOD)
    pipe(K,'ahsap',(-6,36,23),(58,36,23),5,(1.5,1.2,.85),None,12); K.f('demir',[(25,36,4),(27,36,4),(27,36,44),(25,36,44)],None,(9,9,9)); K.box('ahsap',22,34,30,38,43,45,WOOD); 
    for x,y in((4,62),(26,66),(50,62)): pipe(K,'ahsap',(x,y,0),(x,y,8),5.5,(1.4,1.1,.8),None,12); pipe(K,'ahsap',(x+1,y,8),(x+11,y+3,19),.8,WOOD); K.box('demir',x-1.5,y-1,x+4,y+1,7,13,(9,9,10))
    tree('cinar',62,-66,1.1); tree('servi',70,10,.9)
def tascibasi(K,tree,l=1):
    hall(K,-70,-62,-6,-6,36,win=4,roof='kursun'); K.dome(-38,-34,38,24,6,1); door(K,-38,-6,14,22)
    x0,x1=14,66; K.box('mermer',x0,-34,x1,-22,0,8,(1.2,1.18,1.12),84); K.box('mermer',x0,-34,x0+13,-22,8,58,(1.2,1.18,1.12),84); K.box('mermer',x1-13,-34,x1,-22,8,46,(1.2,1.18,1.12),84); K.box('mermer',x0+13,-34,x1-22,-22,44,56,(1.2,1.18,1.12),84)
    for i in range(5): K.box('mermer',x0+13+i*2.2,-31,x0+15+i*2.2,-22,36+i*1.7,44,(1.05,1.02,.97),40)
    for x in(x0-5,(x0+x1)/2,x1+5):
        for y in(-18,-10): pipe(K,'ahsap',(x,y,0),(x,y,66),1,WOOD)
        for z in(22,44,64): pipe(K,'ahsap',(x,-20,z),(x,-8,z),.8,WOOD)
    for z in(23,45): K.box('ahsap',x0-8,-19,x1+8,-9,z,z+1.4,WOOD,30)
    e=crane(K,-22,34,62,40,a=-.35); K.box('mermer',e[0]-6,e[1]-5,e[0]+6,e[1]+5,e[2]-9,e[2],(1.2,1.18,1.12),40)
    for i in range(5): pipe(K,'mermer',(-66,20+i*9,4.2),(-34,20+i*9,4.2),4,(1.25,1.22,1.16),None,12)
    R=random.Random(2)
    for i in range(12): x,y=R.uniform(10,72),R.uniform(24,70); s=R.uniform(5,9); K.box('mermer',x-s,y-s*.7,x+s,y+s*.7,0,s,(1.2,1.18,1.12),40)
    for i in range(3): K.lathe('mermer',14+i*16,16,[(4,0),(4,3),(2.8,5),(2.6,24),(4.4,28)],12,(1.25,1.22,1.16))
def kahve_degirmeni(K,tree,l=1):
    hall(K,-60,-58,10,6,44,'moloz',CREAM,win=4,wz=(24,35),rh=20); door(K,-26,6,14,20); K.box('tas',22,-62,26,40,0,10,CREAM,50); K.box('tas',46,-62,50,40,0,10,CREAM,50); K.f('su',[(26,40,7),(46,40,7),(46,-62,7),(26,-62,7)]); 
    c=(30,-24,27); r=27
    for x in(24,36):
        T=[2*math.pi*i/20 for i in range(21)]
        for s,t in zip(T,T[1:]): pipe(K,'ahsap',(x,c[1]+r*math.cos(s),c[2]+r*math.sin(s)),(x,c[1]+r*math.cos(t),c[2]+r*math.sin(t)),1.7,WOOD,None,6)
        for i in range(8): t=2*math.pi*i/8; pipe(K,'ahsap',(x,c[1],c[2]),(x,c[1]+r*math.cos(t),c[2]+r*math.sin(t)),1,WOOD,None,6)
    for i in range(20): t=2*math.pi*i/20; p=lambda x,q:(x,c[1]+q*math.cos(t),c[2]+q*math.sin(t)); K.f('ahsap',[p(24,r-5),p(36,r-5),p(36,r+3),p(24,r+3)],[(0,0),(.3,0),(.3,.2),(0,.2)],WOOD)
    pipe(K,'ahsap',(10,c[1],c[2]),(40,c[1],c[2]),2.4,DARK); chimney(K,-46,-40,50,34,5)
    K.lathe('moloz',-52,40,[(15,0),(15,9),(11,17),(0,21)],14,(1,.75,.6)); K.window((-57,54),(-47,54),2,9,1.5,'altin',None); chimney(K,-52,36,16,16,3.4)
    R=random.Random(5)
    for i in range(11): x,y=-28+R.random()*38,24+R.random()*30; sack(K,x,y,1.1); K.lathe('demir',x,y,[(3.6,8.3),(0,10.4)],9,(1.6,.8,.5))
    for x,y in((-8,66),(14,62)): K.lathe('altin',x,y,[(4.2,0),(3.6,3),(4,16),(4.6,18),(0,20)],14); pipe(K,'altin',(x,y,21),(x+9,y,22),.8); pipe(K,'altin',(x+9,y,22),(x+9,y,26),1)
    tree('cinar',68,-54,1.05); tree('cinar',66,58,.8)
def cinihane(K,tree,l=1):
    hall(K,-66,-56,14,4,34,'tas',CREAM,rh=17); m='cini' if 'cini' in K.tex else 'siva'; t=(1,1,1) if m=='cini' else (.45,.65,1.1)
    K.wall(m,(-66,4.5),(14,4.5),3,32,t,42); K.wall(m,(14.5,4),(14.5,-56),3,32,t,42); door(K,-26,5,14,23); windows(K,(-62,5),(-36,5),12,25,2,7); windows(K,(-16,5),(12,5),12,25,2,7); windows(K,(15,4),(15,-56),12,25,4,7)
    for x,y,s in((44,-40,1.),(50,12,.86)): 
        K.lathe('moloz',x,y,[(19*s,0),(20*s,14*s),(17*s,30*s),(9*s,46*s),(6*s,62*s),(7*s,64*s),(5*s,64*s)],18,(1.05,.62,.48),rep=3,sc=46); K.window((x-6*s,y+20*s),(x+6*s,y+20*s),0,13*s,.8,'altin',(1,.7,.55)); K.lathe('cam',x,y,[(5*s,63*s),(0,63*s)],10)
    B=(.35,.55,1.25)
    for r in range(3):
        for i in range(7): pipe(K,'siva',(-58+i*9,30-r*4+.6,8+r*9),(-58+i*9,28.8-r*4,8.4+r*9),3.7,B if (i+r)%2 else (1.05,1.05,1.05),None,12)
    for x in(-64,2): pipe(K,'ahsap',(x,34,0),(x,18,32),1,WOOD); pipe(K,'ahsap',(x,16,0),(x,18,32),1,WOOD)
    for z in(3,12,21): pipe(K,'ahsap',(-64,33-z*.45,z),(2,33-z*.45,z),.8,WOOD)
    for i,(x,y,s) in enumerate(((-54,56,1.7),(-34,62,1.3),(-14,54,1.5),(6,60,1.1),(22,50,1.3))): jar(K,x,y,s,B if i%2==0 else (1.08,1.08,1.08))
    logs(K,20,70,3,34,2.2); tree('servi',72,-70,.9)
def baruthane(K,tree,l=1):
    a=72; K.box('moloz',-a,-a,a,-a+8,0,24,CREAM,46,'tas'); K.box('moloz',-a,-a+8,-a+8,a,0,24,CREAM,46,'tas'); K.box('moloz',a-8,-a+8,a,a,0,24,CREAM,46,'tas'); K.box('moloz',-a+8,a-8,-16,a,0,24,CREAM,46,'tas'); K.box('moloz',20,a-8,a-8,a,0,24,CREAM,46,'tas'); gate(K,-18,22,a-5,32)
    c=(-14,-16); K.lathe('tas',*c,[(40,0),(37,12),(36,52),(40,56),(40,60)],28,CREAM,rep=4,sc=70); K.lathe('kursun',*c,[(41,60),(0,86)],28,rep=8); K.lathe('altin',*c,[(1.6,85),(2.4,90),(0,98)],8)
    for t in(.15,.8,1.45): p=(c[0]+37*math.cos(t),c[1]+37*math.sin(t)); q=(-math.sin(t)*3,math.cos(t)*3); K.window((p[0]-q[0],p[1]-q[1]),(p[0]+q[0],p[1]+q[1]),34,46,1.2)
    t=1.1; p=(c[0]+38*math.cos(t),c[1]+38*math.sin(t)); q=(-math.sin(t)*7,math.cos(t)*7); K.window((p[0]+q[0],p[1]+q[1]),(p[0]-q[0],p[1]-q[1]),0,20,1.6,'demir',(1.1,1.05,.98))
    for i in range(4):
        for j in range(3): barrel(K,38+j*8.6,-52+i*9,0,4,11,(.75,.55,.4),(1,.4,.3))
    for i in range(3): barrel(K,42+i*8.6,-46,11,4,11,(.75,.55,.4),(1,.4,.3))
    for i in range(4): barrel(K,-52+i*9,46,0,4,11,(.75,.55,.4),(1,.4,.3))
    balls(K,48,18); balls(K,48,40); cannon(K,34,a+16,30)
    if l>=4:
        for x,y in((-a+6,-a+6),(a-6,-a+6),(-a+6,a-6),(a-6,a-6)): K.lathe('tas',x,y,[(11,0),(10,32),(11.6,34),(11.6,38)],8,CREAM,sc=84); K.lathe('kursun',x,y,[(13,38),(0,56)],8,rep=4); l==5 and alem(K,x,y,56,.7)
        K.lathe('tas',*c,[(15,72),(15,84),(17,85)],12,CREAM); K.dome(*c,85,16,0,1,n=20)
def neccarhane(K,tree,l=1):
    K.box('moloz',-68,-58,34,-52,0,34,CREAM,46); K.box('siva',-68,-52,-62,0,0,34,(1.02,.95,.82),52); K.box('cam',-62,-51.5,32,-50.5,0,32)
    for x in(-64,-32,0,32): K.box('ahsap',x-2.2,-3,x+2.2,1.4,0,34,WOOD,30)
    for y in(-26,-50): K.box('ahsap',30,y-2,34,y+2,0,34,WOOD,30)
    K.box('ahsap',-68,-3,36,1.5,31,35,WOOD,30); K.hip('kiremit',-68,-58,34,2,35,19,8)
    for x in(-46,-12,18): K.box('ahsap',x-11,-26,x+11,-14,9,11,(1.5,1.2,.85),20); [K.box('ahsap',x+i,-25+j,x+i+2,-23+j,0,9,WOOD,20) for i in(-10,8) for j in(0,8)]
    # a walnut door with stars, drying against posts
    K.box('ahsap',-60,18,-34,21,0,38,(.95,.62,.4),30); [K.f('altin',[(x-4,21.6,z),(x,21.6,z-4),(x+4,21.6,z),(x,21.6,z+4)],None,(.9,.7,.5)) for x in(-53,-41) for z in(9,19,29)]
    for x in(0,34):
        for s in(28,48): 
            T=[2*math.pi*i/14 for i in range(15)]; [pipe(K,'ahsap',(x+9*math.cos(a),s,10+9*math.sin(a)),(x+9*math.cos(b),s,10+9*math.sin(b)),1.2,(1.4,1.1,.8),None,6) for a,b in zip(T,T[1:])]; [pipe(K,'ahsap',(x,s,10),(x+9*math.cos(a),s,10+9*math.sin(a)),.7,(1.4,1.1,.8),None,5) for a in T[::2]]
    K.box('ahsap',-10,30,46,46,12,15,(1.4,1.1,.8),24); [K.box('ahsap',-10+i*11,30,-9+i*11,31,15,26,(1.4,1.1,.8)) for i in range(6)]; K.box('ahsap',-10,29.6,46,31,25,27,(1.4,1.1,.8))
    for z in range(6): K.box('ahsap',-66+z%2,44+z%2*2,-20,66,z*3,z*3+2.2,(1.5,1.2,.9),24)
    for z in range(4): K.box('ahsap',50,-60,68,-10,z*3.2,z*3.2+2.4,(1.5,1.2,.9),24)
    logs(K,14,66,3,40,2.8); tree('cinar',62,14,.9)
def mimar_odasi(K,tree,l=1):
    hall(K,-66,-60,0,4,36,win=4,roof='kursun'); K.dome(-33,-28,38,27,7,1); door(K,-33,4,14,22); K.box('tas',12,-52,74,24,0,10,(1.1,1.07,1),84,'kayrak')
    x,y=43,-14; K.box('ahsap',x-22,y-22,x+22,y+22,10,16,WOOD,30); W=(1.35,1.33,1.28); K.box('siva',x-14,y-14,x+14,y+14,16,26,W); merlons(K,x-14,y-14,x+14,y+14,26,'siva',2.4,5)      # the plaster model of a castle still to be built
    K.box('siva',x-8,y-8,x+6,y+6,26,44,W); merlons(K,x-8,y-8,x+6,y+6,44,'siva',2.6,5); K.box('siva',x-4,y-4,x+2,y+2,44,54,W); K.hip('siva',x-4,y-4,x+2,y+2,54,6,1.4,W)
    for i in(-1,1):
        for j in(-1,1): K.lathe('siva',x+i*15,y+j*15,[(5,16),(4.4,34),(5.4,35),(5.4,37.5),(0,37.5)],12,W); [K.box('siva',x+i*15+4.4*math.cos(q)-.8,y+j*15+4.4*math.sin(q)-.8,x+i*15+4.4*math.cos(q)+.8,y+j*15+4.4*math.sin(q)+.8,37.5,39.6,W) for q in(0,1.26,2.51,3.77,5.03)]
    for i in(-1,1):
        for j in(-1,1): pipe(K,'ahsap',(x+i*27,y+j*27,10),(x+i*27,y+j*27,66),1,WOOD)
        for z in(30,50,66): pipe(K,'ahsap',(x+i*27,y-27,z),(x+i*27,y+27,z),.8,WOOD); pipe(K,'ahsap',(x-27,y+i*27,z),(x+27,y+i*27,z),.8,WOOD)
    for q in((-50,34),(-22,40),(10,46)): K.box('ahsap',q[0]-10,q[1]-7,q[0]+10,q[1]+7,8,9.4,WOOD,20); K.box('siva',q[0]-8,q[1]-5,q[0]+8,q[1]+5,9.5,9.9,(1.0,1.1,1.25)); [K.box('ahsap',q[0]+i,q[1]+j,q[0]+i+1.4,q[1]+j+1.4,0,8,WOOD) for i in(-9,7.6) for j in(-6,4.6)]
    # a mason's square and compasses, standing by the door
    pipe(K,'altin',(-8,20,0),(2,20,34),1.4); pipe(K,'altin',(12,20,0),(2,20,34),1.4); pipe(K,'altin',(2,20,33),(2,20,38),2)
    for i in range(4): pipe(K,'tas',(-60+i*10,64,4),(-60+i*10,46,4),3.6,(1.25,1.22,1.16),None,12) if 0 else None
    tree('servi',-70,62,.95); tree('servi',66,64,.95); tree('cinar',30,64,.7)
def sancakbeyi_konagi(K,tree,l=1):
    K.box('tas',-66,-60,36,8,0,18,CREAM,84); Y=(1.0,.78,.42); K.box('siva',-68,-60,36,10,18,60,Y,52)
    for x in(-50,-16,18): K.box('siva',x-11,10,x+11,18,20,58,(1.05,.84,.48),52); windows(K,(x-11,18),(x+11,18),24,35,3,5); windows(K,(x-11,18),(x+11,18),42,53,3,5); K.box('ahsap',x-11.6,10,x+11.6,18.6,38,39.6,WOOD); windows(K,(x-22,10),(x-12,10),42,53,1,5)
    K.box('ahsap',-68.6,-60.6,36.6,10.6,38,39.6,WOOD); K.box('ahsap',-68.6,-60.6,36.6,10.6,17,19,WOOD); windows(K,(36,10),(36,-60),24,35,6,5); windows(K,(36,10),(36,-60),42,53,6,5); K.hip('kiremit',-68,-60,36,16,60,22,10); door(K,-16,8.4,14,17); steps(K,-24,-8,8,3,4,1.6)
    K.box('moloz',-72,64,-14,68,0,13,CREAM,46,'tas'); K.box('moloz',24,64,72,68,0,13,CREAM,46,'tas'); K.box('moloz',68,-70,72,64,0,13,CREAM,46,'tas'); gate(K,-16,26,64,26); K.hip('kiremit',-18,60,28,70,27,6,3)
    for x in(-30,40): K.box('ahsap',x-.7,56,x+.7,57.4,0,56,DARK); K.lathe('altin',x,56.7,[(2.6,56),(3,59),(0,63)],8); K.lathe('kumas',x,56.7,[(3,36),(3.6,46),(1,55)],9,(1.2,.9,.7))
    tree('cinar',52,-34,1.0); tree('servi',54,30,.9); tree('servi',-58,46,.9); tree('servi',54,2,.9)
def cami(K,tree,l=1):
    u=v=-12; a=46; K.box('kayrak',-86,-86,86,86,0,2,(1,.98,.94)); K.box('tas',u-a,v-a,u+a,v+a,2,42,CREAM,84); cornice(K,u-a,v-a,u+a,v+a,43); lead(K,u-a,v-a,u+a,v+a,43); b=33
    for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): K.dome(u+dx*b*.78,v+dy*b*.78,45,22,3,0,n=22)
    K.box('tas',u-b,v-b,u+b,v+b,43,62,CREAM,84); lead(K,u-b,v-b,u+b,v+b,62); K.dome(u,v,64,32,9,1)
    for i in(-1,1):
        for j in(-1,1): K.lathe('tas',u+i*b,v+j*b,[(6,45),(6,74)],8,CREAM); K.dome(u+i*b,v+j*b,74,6,0,0,n=10); K.dome(u+i*a*.84,v+j*a*.84,45,8,3,0,n=12)
    arcade(K,(u-a,v+a+20),(u+a,v+a+20),2,30,5,18,stripe=True); arcade(K,(u+a,v+a+20),(u+a,v+a),2,30,1,12,stripe=True); K.box('kursun',u-a-1,v+a,u+a+1,v+a+21,30,31.6); [K.dome(u-a+(i+.5)*2*a/5,v+a+10,31.6,8.4,1.6,0,n=16) for i in range(5)]
    windows(K,(u-a,v+a),(u+a,v+a),34,41,5,5); windows(K,(u+a,v+a),(u+a,v-a),8,20,5,7); windows(K,(u+a,v+a),(u+a,v-a),27,38,5,6); windows(K,(u+b,v+b),(u+b,v-b),50,59,4,5); windows(K,(u-b,v+b),(u+b,v+b),50,59,4,5)
    K.minaret(u+a+10,v+a-6,2,190,6.4); 
    if l>=4: K.minaret(u-a-10,v+a-6,2,190,6.4)
    if l>=5: K.minaret(u+a+10,v-a+6,2,178,6.); K.minaret(u-a-10,v-a+6,2,178,6.)
    K.lathe('tas',18,72,[(9,2),(9,8),(7.4,8),(7.4,5)],8,(1.1,1.08,1.03)); K.lathe('su',18,72,[(7.4,6.6),(0,6.6)],8); [K.lathe('tas',18+8*math.cos(q),72+8*math.sin(q),[(.9,8),(.9,20)],6) for q in(.4,1.97,3.54,5.1)]; K.lathe('kursun',18,72,[(12,19.5),(8,23),(0,28)],8)
    K.box('moloz',-86,82,-20,86,0,11,CREAM,46,'tas'); K.box('moloz',14+20,82,86,86,0,11,CREAM,46,'tas'); K.box('moloz',82,-86,86,82,0,11,CREAM,46,'tas'); 
    for p in((66,60),(66,20),(66,-60),(-70,66),(-72,-70)): tree('servi',*p,1.05)
def antrepo(K,tree,l=1):
    for i in range(3):
        y0=-66+i*36; K.box('tas',-66,y0,32,y0+34,0,32,CREAM,84); T=[math.pi*k/10 for k in range(11)]
        for s,t in zip(T,T[1:]): f=lambda q:(y0+17-17*math.cos(q),32+15*math.sin(q)); A,Bq=f(s),f(t); K.f('kursun',[(-68,Bq[0],Bq[1]),(34,Bq[0],Bq[1]),(34,A[0],A[1]),(-68,A[0],A[1])],[(0,t),(1.7*1.5,t),(1.7*1.5,s),(0,s)],LEAD); K.f('tas',[(32.2,*A),(32.2,*Bq),(32.2,y0+17,32)],[(0,0),(.1,0),(.05,.1)],CREAM)
        door(K,32,y0+17,16,22,'E')
    windows(K,(-66,40),(32,40),14,24,5,6)
    if l>=4:
        for i in range(3): [(K.lathe('tas',x,-49+i*36,[(8,44),(8,54),(9,55)],10,CREAM),K.dome(x,-49+i*36,55,8.4 if l==4 else 9.4,0,1,n=16)) for x in((-17,) if l==4 else (-46,12))]
        if l==5: K.lathe('tas',-17,-13,[(13,42),(13,64),(14.4,65)],12,CREAM,sc=84); K.dome(-17,-13,65,13.5,0,1); [K.lathe('cam',-17+13.2*math.cos(q),-13+13.2*math.sin(q),[(2.2,52),(2.2,62)],6) for q in(.1,.8,1.5)]
    x,y=56,54; K.box('tas',x-8,y-8,x+8,y+8,0,4,CREAM,40); pipe(K,'demir',(x,y,4),(x,y,46),1.3,(3,3,3)); pipe(K,'altin',(x-20,y+8,43),(x+20,y-8,43),1)
    for s in(-1,1): c=(x+s*20,y-s*8); [pipe(K,'demir',(*c,43),(c[0]+7*math.cos(q),c[1]+7*math.sin(q),18),.35,(2,2,2),None,5) for q in(0,2.1,4.2)]; K.lathe('altin',*c,[(0,15),(6,16),(8,18.5),(0,17.5)],14)
    R=random.Random(8)
    for i in range(26): x,y=(R.uniform(-66,30),R.uniform(50,74)) if i<17 else (R.uniform(44,74),R.uniform(-66,28)); s=R.uniform(6,10); (crate(K,x,y,s),crate(K,x+.5,y,s*.8,s) if i%3==0 else 0) if i%2 else (jar(K,x,y,1.1) if i%4 else K.box('siva',x-5,y-4,x+5,y+4,0,6,(1.0,.8,.55)))
def tophane(K,tree,l=1):
    B=(1.0,.66,.54); K.box('moloz',-72,-60,40,14,0,36,B,50); K.box('tas',-73,-61,41,15,0,6,CREAM,84); cornice(K,-72,-60,40,14,37); lead(K,-72,-60,40,14,37)
    for i,(x,y) in enumerate(((-52,-40),(-14,-40),(22,-40),(-34,-6),(6,-6))): K.dome(x,y,39,15,4,0,n=20); chimney(K,x,y,56,26,4.6,B)
    K.box('moloz',-26,14,6,26,0,30,B,50); K.window((-20,26),(0,26),0,18,.5,'altin',(1.1,1.05,.98)); K.window((-16,26),(-4,26),0,13,1.1,'altin',None); windows(K,(-72,14),(-28,14),12,26,3,8); windows(K,(8,14),(40,14),12,26,2,8); windows(K,(40,14),(40,-60),12,26,5,8)
    cannon(K,-48,50,40); cannon(K,-46,70,40); cannon(K,14,54,44); cannon(K,62,-30,26); balls(K,50,56,3.2); balls(K,66,4,3); logs(K,46,-66,3,28,2.2)
def nakkashane(K,tree,l=1):
    hall(K,-68,-58,6,4,38,'siva',(1.08,1.02,.9),win=0,roof='kursun'); K.dome(-31,-27,40,26,7,1); R=random.Random(9); P=[(1,.3,.25),(.15,.75,.75),(1,.7,.15),(.2,.35,.9),(.9,.4,.6)]
    for i in range(24): x=-66+i*3.02; K.f('siva',[(x,4.6,30),(x+1.5,4.6,27.4),(x+3,4.6,30),(x+1.5,4.6,35)],None,P[i%5])
    for i in range(20): y=2-i*3; K.f('siva',[(6.6,y,30),(6.6,y-1.5,27.4),(6.6,y-3,30),(6.6,y-1.5,35)],None,P[i%5])
    arcade(K,(-68,4.4),(6,4.4),0,26,4,8); windows(K,(6,4),(6,-58),7,22,4,8)
    for i,(x,y) in enumerate(((-54,40),(-22,48),(16,34),(44,20))):
        pipe(K,'ahsap',(x-8,y+4,0),(x,y,34),.9,WOOD); pipe(K,'ahsap',(x+8,y+4,0),(x,y,34),.9,WOOD); pipe(K,'ahsap',(x,y-9,0),(x,y,34),.9,WOOD); K.box('ahsap',x-10,y+1.5,x+10,y+2.5,10,30,(1.2,.95,.7)); K.f('siva',[(x-9,y+2.9,11),(x+9,y+2.9,11),(x+9,y+2.9,29),(x-9,y+2.9,29)],None,(1.05,.95,.75)); [K.f('siva',[(x-6+k*4,y+3.1,16),(x-4+k*4,y+3.1,13),(x-2+k*4,y+3.1,16),(x-4+k*4,y+3.1,25)],None,P[(i+k)%5]) for k in range(3)]
    for i in range(5): K.lathe('siva',-40+i*15,70,[(3,0),(6.4,3),(7,6),(5.6,6)],14,(1.1,1.05,.95)); K.lathe('siva',-40+i*15,70,[(5.8,5.2),(0,5.2)],14,P[i])
    for i in range(3): x=30+i*3; K.box('ahsap',40,-60+i*22,43,-42+i*22,0,30,WOOD); K.f('siva',[(43.3,-43+i*22,2),(43.3,-59+i*22,2),(43.3,-59+i*22,28),(43.3,-43+i*22,28)],None,P[i+1])
    tree('servi',-74,30,.9); tree('cinar',66,58,.8)
def fisekhane(K,tree,l=1):
    hall(K,-66,-62,-4,0,38,win=4,roof='kursun'); c=(-35,-31); door(K,-35,0,14,22)                # the powder is mixed under a high vented roof, well away from the chimney
    K.box('siva',c[0]-20,c[1]-19,c[0]+20,c[1]+19,38,56,(.86,.90,1.0),52); K.box('ahsap',c[0]-21,c[1]-20,c[0]+21,c[1]+20,54,56.4,WOOD,20); windows(K,(c[0]-20,c[1]+19),(c[0]+20,c[1]+19),43,52,4,5); windows(K,(c[0]+20,c[1]+19),(c[0]+20,c[1]-19),43,52,4,5); K.hip('kiremit',c[0]-20,c[1]-19,c[0]+20,c[1]+19,56.4,17,5.5); chimney(K,-60,-54,38,40,5)
    if l>=4: arcade(K,(-66,14),(-4,14),0,24,4,12); K.f('kiremit',[(-69,17,24),(-1,17,24),(-1,0,30),(-69,0,30)],[(0,0),(1.6,0),(1.6,.4),(0,.4)])
    if l>=5: K.lathe('altin',*c,[(1.2,72),(2,76),(.7,79),(0,86)],8)
    def rocket(x,y,z,s,t): K.lathe('kumas',x,y,[(2.6*s,z),(2.6*s,z+17*s)],10,t); K.lathe('altin',x,y,[(3.1*s,z+17*s),(0,z+25*s)],10); K.lathe('altin',x,y,[(2.8*s,z+4*s),(2.8*s,z+6*s)],10); pipe(K,'ahsap',(x+2.8*s,y,z-14*s),(x+2.8*s,y,z+8*s),.5,WOOD)
    for y in(-44,-10): [pipe(K,'ahsap',(x,y,0),(x,y,46),1.3,WOOD) for x in(18,66)]; pipe(K,'ahsap',(18,y,40),(66,y,40),1.1,WOOD); pipe(K,'ahsap',(18,y,16),(66,y,16),1.1,WOOD); [rocket(24+i*9,y+3,20,1.25,(1,.4,.3) if i%2 else (.35,.8,2.4)) for i in range(5)]
    for i in range(3):
        for j in range(8): pipe(K,'siva',(-56+j*6,34+i*8,3),(-56+j*6,34+i*8,12),2.2,[(1,.45,.35),(1.05,.9,.6),(.5,.7,1.1)][(i+j)%3])
    K.box('ahsap',-62,28,-6,56,0,3,WOOD,30); C_=[(1,.3,.25),(.2,.8,.35),(.25,.45,1.1),(1,.75,.2)]
    for x,y in((6,66),(66,66)): pipe(K,'ahsap',(x,y,0),(x,y,40),1.2,WOOD)
    for i in range(9): t=(i+.5)/9; z=39-14*(1-(2*t-1)**2); K.lathe('siva',6+60*t,66,[(1,z-1),(2.8,z-4),(2.6,z-7),(0,z-8.6)][::-1],8,C_[i%4])
    pipe(K,'demir',(6,66,40),(36,66,26),.3); pipe(K,'demir',(36,66,26),(66,66,40),.3); barrel(K,20,44); barrel(K,30,48); tree('servi',-72,68,.8)
def kilerhane(K,tree,l=1):
    T=[math.pi*k/14 for k in range(15)]; f=lambda q:(-22-40*math.cos(q),34*math.sin(q)*1.05)
    for s,t in zip(T,T[1:]): A,Bq=f(s),f(t); K.f('cim',[(-72,Bq[0],Bq[1]),(26,Bq[0],Bq[1]),(26,A[0],A[1]),(-72,A[0],A[1])],[(0,t),(1.6,t),(1.6,s),(0,s)],(1,1,1)); K.f('tas',[(26.2,*A),(26.2,*Bq),(26.2,-22,0)],[(A[0]/70,A[1]/70),(Bq[0]/70,Bq[1]/70),(-22/70,0)],CREAM); a2=lambda q:(-22-42.5*math.cos(q),36.5*math.sin(q)*1.05); C_,D_=a2(s),a2(t); K.f('tas',[(29,*C_),(29,*D_),(29,*Bq),(29,*A)],[(0,0),(.1,0),(.1,.05),(0,.05)],(1.15,1.12,1.05)); K.f('tas',[(29,*D_),(29,*C_),(26,*C_),(26,*D_)],[(0,0),(.1,0),(.1,.05),(0,.05)],(1.05,1.02,.96))
    door(K,26.2,-22,24,24,'E'); [K.box('tas',x-3,-26,x+3,-18,34,50,CREAM,40) for x in(-50,-6)]; [K.box('kiremit',x-4,-27,x+4,-17,50,52) for x in(-50,-6)]
    G=[(.45,.6,.35),(.85,.55,.32),(.4,.55,.38),(.75,.45,.28)]
    for i in range(5): jar(K,-58+i*19,34,2.1,G[i%4]); jar(K,-50+i*19,54,1.7,G[(i+1)%4])
    for i in range(4): barrel(K,46+i%2*12,6+i//2*13,0,5.4,14); 
    barrel(K,52,12,14,5.4,14); pipe(K,'ahsap',(38,40,0),(38,40,32),1.1,WOOD); pipe(K,'ahsap',(76,40,0),(76,40,32),1.1,WOOD); pipe(K,'ahsap',(38,40,31),(76,40,31),1,WOOD); [K.lathe('kumas',42+i*5,40,[(0,17),(1.9,23),(1.2,30)],6,(1,.4,.25) if i%2 else (1.3,2.2,.6)) for i in range(7)]; [K.lathe('altin',44+i*12,60,[(5.4,0),(5.8,2),(5.4,4.5),(0,4.5)],14,(1.1,1.05,.8)) for i in range(3)]
    tree('cinar',-60,-70,.9); tree('cinar',10,-72,.8); tree('servi',66,-60,.95)
def haritahane(K,tree,l=1):
    c=(18,-22); K.lathe('tas',*c,[(33,0),(33,6),(30,8),(28,84),(33,88),(33,96)],8,CREAM,rep=3,sc=84); m='cini' if 'cini' in K.tex else 'siva'; K.lathe(m,*c,[(29.6,60),(29.3,72)],8,(1,1,1) if m=='cini' else (.45,.65,1.1),rep=5,sc=42)
    for z0,z1 in((16,30),(38,52)):
        for i in range(8): t=2*math.pi*(i+.5)/8; r=29.3*math.cos(math.pi/8); p=(c[0]+r*math.cos(t),c[1]+r*math.sin(t)); q=(-math.sin(t)*4,math.cos(t)*4); K.window((p[0]+q[0],p[1]+q[1]),(p[0]-q[0],p[1]-q[1]),z0,z1,1)
    for i in range(16): t=2*math.pi*i/16; K.box('tas',c[0]+31*math.cos(t)-2.6,c[1]+31*math.sin(t)-2.6,c[0]+31*math.cos(t)+2.6,c[1]+31*math.sin(t)+2.6,96,103,(1.1,1.07,1)) if 0 else None
    K.lathe('kayrak',*c,[(31,94),(0,94)],8); K.lathe('altin',*c,[(8,94),(3,98),(2,108)],10); o=(c[0],c[1],126); r=20; U=[2*math.pi*i/26 for i in range(27)]
    for f in(lambda a:(math.cos(a),math.sin(a),0),lambda a:(math.cos(a),0,math.sin(a)),lambda a:(0,math.cos(a),math.sin(a)),lambda a:(math.cos(a)*.92,math.sin(a)*.8,math.sin(a)*.45)):
        for s,t in zip(U,U[1:]): p,q=f(s),f(t); pipe(K,'altin',tuple(o[k]+r*p[k] for k in range(3)),tuple(o[k]+r*q[k] for k in range(3)),1.1,(1,1,1),None,6)
    K.lathe('boya',o[0],o[1],[(7*math.sin(k*.35),o[2]-7*math.cos(k*.35)) for k in range(10)],14,(.5,1.4,3.2))
    hall(K,-72,-40,-16,24,28,win=4,wz=(9,20),roof='kursun'); K.dome(-44,-8,30,22,5,1); door(K,-44,24,13,18)
    for x,y in((-46,50),(-8,48),(28,46)): K.box('ahsap',x-13,y-7,x+13,y+7,8,9.4,WOOD,20); [K.box('ahsap',x+i,y+j,x+i+1.4,y+j+1.4,0,8,WOOD) for i in(-12,10.6) for j in(-6,4.6)]; K.box('siva',x-11,y-5,x+4,y+5,9.5,9.9,(1.05,.92,.66)); [pipe(K,'siva',(x+7+k*2.2,y-5,10.6),(x+7+k*2.2,y+5,10.6),1,(1.08,.95,.7),None,7) for k in range(2)]
    tree('servi',66,40,1.0); tree('servi',-74,60,.85); tree('cinar',60,-66,.8)
def karaborsa(K,tree,l=1):
    D_=(.72,.7,.64); K.box('moloz',-62,-58,22,8,0,38,D_,46); K.box('moloz',-62,-58,-30,-30,38,48,D_,46); lead(K,-56,-30,16,2,38,1.2); K.dome(-18,-18,39,24,4,0,(.75,.78,.75)); K.window((-34,8),(-4,8),0,28,.5,'cam',D_); arcade(K,(-36,9),(-2,9),0,33,1,12,'moloz',D_)
    V=(.5,.3,1.0); 
    for x0,x1,y in((-62,-38,30),(0,24,30)): K.f('kumas',[(x0,y,17),(x1,y,17),(x1,8,27),(x0,8,27)],None,V); [pipe(K,'ahsap',(x,y,0),(x,y,17),.9,DARK) for x in(x0+1,x1-1)]
    K.f('kumas',[(44,8,17),(44,-40,17),(22,-40,27),(22,8,27)],None,V); [pipe(K,'ahsap',(44,y,0),(44,y,17),.9,DARK) for y in(7,-39)]
    for x,y,z in((-50,28,12),(12,28,12),(-19,20,24),(42,-16,12)): K.lathe('siva',x,y,[(0,z-5),(3,z-2),(3,z+2),(1,z+4)],8,(.25,1.3,.5))
    R=random.Random(4)
    for i in range(20): x,y=R.uniform(-64,60),R.uniform(34,70); (K.box('ahsap',x-6,y-4,x+6,y+4,0,6,(.8,.6,.42),20),K.box('altin',x-5,y-3,x+5,y+3,6,7.2)) if i%4==0 else jar(K,x,y,R.uniform(.7,1.2),(.6,.45,.4)) if i%4==1 else crate(K,x,y,R.uniform(6,9),0,(.8,.65,.5)) if i%4==2 else K.box('kumas',x-6,y-3,x+6,y+3,0,3.4,[(1,.35,.3),V,(.2,1.2,1.0)][i%3])
    K.box('moloz',52,-66,72,-20,0,14,D_,46); tree('cinar',56,-6,.9); tree('servi',-72,-10,.9)
def vakif_dairesi(K,tree,l=1):
    hall(K,-74,-52,40,-8,32,roof='kursun'); [K.dome(-58+i*27,-30,34,12.5,3,1 if i==2 else 0,n=18) for i in range(4)]
    for x in(-72+27*.5,-72+27*1.5,-72+27*2.5,30): chimney(K,x+1,-46,34,34,5,CREAM)
    arcade(K,(-74,14),(40,14),0,26,7,20); arcade(K,(40,14),(40,-8),0,26,1,14); K.f('kursun',[(-77,18,26),(43,18,26),(43,-8,31),(-77,-8,31)],[(0,0),(3,0),(3,.5),(0,.5)]); windows(K,(40,-8),(40,-52),10,22,3,6)
    for x in(-52,-18,16): K.box('ahsap',x-13,34,x+13,41,7,8.4,WOOD,20); [K.box('ahsap',x+i,34+j,x+i+1.4,35.4+j,0,7,WOOD) for i in(-12,10.6) for j in(0,5)]; [K.box('ahsap',x-13,y,x+13,y+3,3.4,4.4,WOOD,20) for y in(29,43)]; [K.lathe('altin',x-9+k*6,37.5,[(2.2,8.4),(1.8,10.4),(0,10.8)],8,(1.05,.85,.6)) for k in range(4)]
    for x,y,s in((52,34,1.25),(60,-2,1.),(-54,64,1.1)): 
        for q in range(7): t=q*.9; K.box('moloz',x+11*s*math.cos(t)-2.4,y+11*s*math.sin(t)-2.4,x+11*s*math.cos(t)+2.4,y+11*s*math.sin(t)+2.4,0,4,(.8,.76,.7),30)
        K.lathe('altin',x,y,[(5*s,.4),(0,3)],7,(1.4,.6,.2)); K.lathe('bakir',x,y,[(5*s,4),(10*s,9),(9.4*s,17),(10.6*s,18.4),(8.8*s,18),(8.6*s,15.5),(0,15.5)],16,(1.7,1.5,1.25))
    [jar(K,-20+i*10,64,.9) for i in range(4)]; [sack(K,26+i*8,66) for i in range(3)]; tree('cinar',66,-54,1.0); tree('servi',-78,34,.85)
def kervansaray(K,tree,l=1):
    a=74; w=30; G=(1.1,.95,.72)
    for x0,y0,x1,y1 in((-a,-a,a,-a+w),(-a,-a+w,-a+w,a),(a-w,-a+w,a,a)): K.box('tas',x0,y0,x1,y1,0,42,G,84); K.box('kayrak',x0,y0,x1,y1,42,43.4,(.95,.85,.7)); K.box('tas',x0-1.5,y0-1.5,x1+1.5,y0+1,42,47,G,84) if 0 else None
    K.box('tas',-a+w,a-w,a-w,a,0,42,G,84); K.box('kayrak',-a+w,a-w,a-w,a,42,43.4,(.95,.85,.7))
    b=a-w; arcade(K,(-b,-b+.5),(b,-b+.5),0,20,4,8,tint=G); arcade(K,(-b,-b+.5),(b,-b+.5),21,41,4,8,tint=G); arcade(K,(-b+.5,b),(-b+.5,-b),0,20,4,8,tint=G) ; arcade(K,(-b+.5,b),(-b+.5,-b),21,41,4,8,tint=G)
    windows(K,(-a,a),(-20,a),24,34,3,5); windows(K,(20,a),(a,a),24,34,3,5); windows(K,(a,a),(a,-a),24,34,7,5)
    K.box('tas',-20,a-4,20,a+7,0,60,(1.18,1.05,.82),84); cornice(K,-20,a-4,20,a+7,61,2,3); K.window((-12,a+7),(12,a+7),0,42,.5,'cam',(1.25,1.12,.9)); K.window((-8,a+7),(8,a+7),0,24,1.2,'ahsap',(.7,.5,.35))
    for x in(-a+3,a-3): 
        for y in(-a+3,a-3): K.lathe('tas',x,y,[(9,0),(8,46),(9.5,48),(9.5,52)],12,G); K.lathe('kursun',x,y,[(9.5,52),(0,62)],12)
    [K.dome(-a+15+i*29.5,-a+15,43.4,10,1.5,0,n=16) for i in range(6)]
    if l>=4: K.dome(0,a-1,61,16,5,1); [K.dome(a-15,-a+45+i*29.5,43.4,10,1.5,0,n=16) for i in range(4)]
    def camel(x,y,s=1.,d=1,sit=False):
        z=2 if sit else 10; C_=(1.25,.95,.6); [pipe(K,'siva',(x+i,y+j,0),(x+i,y+j,z+4),1.1*s,C_,None,6) for i in(-6,6) for j in(-2,2)] if not sit else 0; pipe(K,'siva',(x-8*s,y,z+5),(x+8*s,y,z+5),4.4*s,C_,3.8*s,10); K.lathe('siva',x,y,[(5*s,z+6),(3*s,z+11),(0,z+13.5)],10,C_); pipe(K,'siva',(x+8*s*d,y,z+5),(x+13*s*d,y,z+15),2,C_,1.6,8); pipe(K,'siva',(x+12.5*s*d,y,z+15),(x+17*s*d,y,z+14),1.9,C_,1.2,8); K.box('kumas',x-4,y-5,x+4,y+5,z+3,z+9.6,RED if int(x)%2 else (.3,1.2,1.4)); [K.box('siva',x-4,y+o-2,x+4,y+o+2,z+1,z+6,(.95,.75,.5)) for o in(-6.4,6.4)]
    camel(-20,-8); camel(16,10,1,-1,True); camel(12,-24,1,1,True); camel(-46,a+24,1.15); camel(40,a+22,1.15,-1); crate(K,-22,22,8); sack(K,-10,24); K.lathe('tas',0,0,[(0,0)],3) if 0 else None
def surlar(K,tree,l=1):
    pass
ALL.update(palace=palace,ambar=ambar,kisla=kisla,hafiyehane=hafiyehane,baltaci_ocagi=baltaci_ocagi,tascibasi=tascibasi,kahve_degirmeni=kahve_degirmeni,cinihane=cinihane,baruthane=baruthane,neccarhane=neccarhane,mimar_odasi=mimar_odasi,sancakbeyi_konagi=sancakbeyi_konagi,cami=cami,antrepo=antrepo,tophane=tophane,nakkashane=nakkashane,fisekhane=fisekhane,kilerhane=kilerhane,haritahane=haritahane,karaborsa=karaborsa,vakif_dairesi=vakif_dairesi,kervansaray=kervansaray)
# ---- gate, harbour and the corsairs' island
def turned(K,a):
    """Turn everything drawn from here on by a (radians) round the site's centre. Returns a function that ends it."""
    w=K.warp; c,s=math.cos(a),math.sin(a); f=lambda x,y:(x*c-y*s,x*s+y*c); K.warp=(lambda x,y:w(*f(x,y))) if w else f
    def end(): K.warp=w
    return end
def surlar(K,tree,l=1):
    e=turned(K,-math.pi/4); H=at([0,48,60,70,80,90],l); BR=(.86,.52,.42)
    def band(x0,y0,x1,y1,h):                                      # rubble, brick courses, dressed corners
        K.box('moloz',x0-2.4,y0-2.4,x1+2.4,y1+2.4,0,9,(.78,.74,.64),46); z=9
        while z<h-1:
            K.box('moloz',x0,y0,x1,y1,z,min(h,z+15),(.94,.88,.77),46); z+=15
            if z<h-4: K.box('moloz',x0-.5,y0-.5,x1+.5,y1+.5,z,z+3.2,BR,26); z+=3.2
        for x,y in((x0,y1),(x1,y1),(x1,y0)):
            for i in range(int((h-9)/6)): w=4.4 if i%2 else 3; K.box('tas',x-w if x==x1 else x-.7,y-(7.4-w) if y==y1 else y-.7,x+.7 if x==x1 else x+w,y+.7 if y==y1 else y+(7.4-w),9+i*6,14.7+i*6,(.92,.87,.77),30)
    def merlon(x0,y0,x1,y1,z,k=7.5):
        for a,b,n,ax in((x0,x1,max(2,round((x1-x0)/12)),0),(y0,y1,max(2,round((y1-y0)/12)),1)):
            for i in range(n):
                t=a+(b-a)*(i+.5)/n
                for o in((y0+2,y1-2) if ax==0 else (x0+2,x1-2)): p=(t,o) if ax==0 else (o,t); K.lathe('tas',p[0],p[1],[(3,z+k),(0,z+k+2.6)],4,(1.0,.95,.85)); K.box('moloz',p[0]-(3.2 if ax==0 else 2),p[1]-(2 if ax==0 else 3.4),p[0]+(3.4 if ax==0 else 2),p[1]+(2 if ax==0 else 3.4),z,z+k,(.96,.91,.8),46)
    band(-34,-16,34,14,H*.82); K.box('kayrak',-34,-16,34,14,H*.82,H*.82+1); merlon(-34,-16,34,14,H*.82)
    for sx in(-1,1):
        x=sx*54; band(x-23,-26,x+23,26,H); K.box('tas',x-24.5,-27.5,x+24.5,27.5,H-10,H-7.5,(.98,.92,.82),40); K.box('kayrak',x-23,-26,x+23,26,H,H+1); l>1 and merlon(x-23,-26,x+23,26,H); windows(K,(x-23,26),(x+23,26),H*.6,H*.6+11,2,4)
        if l==1: K.box('ahsap',x-26,-29,x+26,29,H-1,H+13,(.9,.7,.52),30); windows(K,(x-26,29),(x+26,29),H+3,H+10,5,4); K.hip('pedavra',x-26,-29,x+26,29,H+13,16,4)
        elif l>=2: flagpole(K,x-3,20,34,RED,H)
        if l>=2.5: K.box('ahsap',x-9,26,x+9,33,H*.34,H*.34+13,(.85,.66,.5),30); K.hip('kursun',x-9,26,x+9,33,H*.34+13,6,2); windows(K,(x-7,33),(x+7,33),H*.34+3,H*.34+10,2,4)
        if l>=3.5: pipe(K,'bakir',(x,14,H+9),(x,38,H+12),3.4,(1.3,1.1,.7),2.6,12); balls(K,x+13,16,2.4) if 0 else None
        if l>=5.5: K.box('altin',x-23.8,-26.8,x+23.8,26.8,H-7.4,H-5.8); K.box('altin',x-23.8,-26.8,x+23.8,26.8,H-12,H-10.6); [lamp(K,x+q,34,0,1) for q in(-20,20)]
        if l>=4.5: K.lathe('kursun',x,-2,[(16,H+1),(16,H+8),(13,H+16),(0,H+22)],8,rep=6); K.lathe('altin',x,-2,[(1.4,H+21),(0,H+30)],6)
    if l>=1.5: [lamp(K,q,22,0,l>=5) for q in(-24,24)]
    if l>=4.5:                                                      # a low outwork before the gate
        for s in(-1,1): K.box('moloz',s*52-28,46,s*52+28,52,0,14,(.96,.91,.8),46,'tas'); [K.box('tas',s*52-26+i*13,46,s*52-20+i*13,52,14,20,(1.,.95,.85),40) for i in range(5)]; K.lathe('tas',s*22,49,[(6,0),(5.4,22),(6.4,24),(6.4,27)],8,CREAM); K.lathe('kursun',s*22,49,[(7.6,27),(0,40)],8)
    # the great arch
    K.wall('tas',(-19,15.2),(19,15.2),0,H*.72,(1.06,1.02,.94),60); N=10; w=14.5; sp=H*.3; top=H*.6; cu=[(-w,0),(w,0)]+[(w*math.cos(math.pi*k/N),sp+(top-sp)*math.sqrt(max(0,1-abs(math.cos(math.pi*k/N))**1.7))) for k in range(N+1)]
    K.f('cam',[(x,15.4,z) for x,z in cu],[(0,0)]*len(cu)); cu2=[(x*.86,z*.93) for x,z in cu]; K.f('ahsap',[(x,15.9,z) for x,z in cu2],[((x+w)/40,z/40) for x,z in cu2],(.95,.66,.45)); K.box('cam',-.4,15.8,.4,16.5,0,top*.9)
    for z in range(3): K.box('demir',-w*.8,15.9,w*.8,16.5,6+z*11,7.6+z*11,(2,2,2))
    if l>=4: K.f('cini' if 'cini' in K.tex else 'siva',[(-15,15.5,H*.63),(15,15.5,H*.63),(15,15.5,H*.71),(-15,15.5,H*.71)],[(0,0),(.7,0),(.7,.15),(0,.15)],(1,1,1) if 'cini' in K.tex else (.45,.65,1.1))
    e()
def galley(K,x0,x1,y,z,s=1.):
    """A slim war galley along u, bow at x1."""
    n=14; L=x1-x0; P=[]
    for i in range(n+1): t=i/n; w=9*s*math.sin(math.pi*min(1,.12+t*.92))**.6 if t<1 else .3; k=z+2+7*s*(abs(t-.45)*1.7)**3; P.append((x0+L*t,max(.4,w),k))
    for (xa,wa,ka),(xb,wb,kb) in zip(P,P[1:]):
        for sg in(-1,1):
            a,b=(xa,y+sg*wa),(xb,y+sg*wb); q=[(xa,y+sg*wa*.35,ka-1),(xb,y+sg*wb*.35,kb-1),(xb,b[1],kb+9*s),(xa,a[1],ka+9*s)]; K.f('ahsap',q if sg>0 else q[::-1],[(xa/44,0),(xb/44,0),(xb/44,.25),(xa/44,.25)],(1.25,.85,.55)); r=[(xa,a[1],ka+9*s),(xb,b[1],kb+9*s),(xb,y+sg*(wb+.8),kb+10.6*s),(xa,y+sg*(wa+.8),ka+10.6*s)]; K.f('kumas',r if sg>0 else r[::-1],None,(1,.42,.3))
        K.f('ahsap',[(xa,y+wa,ka+7*s),(xb,y+wb,kb+7*s),(xb,y-wb,kb+7*s),(xa,y-wa,ka+7*s)],[(xa/44,0),(xb/44,0),(xb/44,.3),(xa/44,.3)],(1.6,1.25,.85))
    for i in range(9):
        x=x0+L*(.18+.066*i)
        for sg in(-1,1): pipe(K,'ahsap',(x,y+sg*7*s,z+10*s),(x-5,y+sg*27*s,z+1),.6,(1.5,1.2,.85),None,5)
    pipe(K,'ahsap',(x1-4,y,z+9*s),(x1+16*s,y,z+13*s),1.2,(1.3,.9,.6)); pipe(K,'ahsap',(x0+L*.5,y,z+6),(x0+L*.5,y,z+62*s),1.5,(1.3,.95,.65)); a,b=(x0+L*.2,y,z+38*s),(x0+L*.86,y,z+74*s); pipe(K,'ahsap',a,b,1.1,(1.3,.95,.65)); K.box('kumas',x0+3,y-7*s,x0+L*.2,y+7*s,z+16*s,z+17*s,(1,.4,.3))
    return a,b
SEA=('tersane','iskele')
def tersane(K,tree,l=1):
    H=at([0,28,34,38,43,50],l); e=turned(K,-math.pi/4); w=64; GL=(1.06,1.03,.96)
    for i in ((1,),(0,1),(0,1,2))[min(2,round(l*2)-2)]:                          # one, two, three great sheds with open arches towards the water
        x0=-96+i*w; x1=x0+w; c=(x0+x1)/2; K.box('tas',x0,-92,x1,8,0,H,GL,84); N=12; r=w/2-9; sp=H*.42; top=H*.94+(w*.12)
        K.f('tas',[(x0,8.2,0),(x1,8.2,0),(x1,8.2,H),(c,8.2,H+17),(x0,8.2,H)],[(0,0),(.9,0),(.9,.6),(.45,.8),(0,.6)],GL)
        cu=[(-r,0),(r,0)]+[(r*math.cos(math.pi*k/N),sp+(top-sp)*math.sqrt(max(0,1-abs(math.cos(math.pi*k/N))**1.8))) for k in range(N+1)]
        ring=cu[2:]
        for (xa,za),(xb,zb) in zip(ring,ring[1:]): K.f('tas',[(c+xa*1.13,9,sp+(za-sp)*1.1),(c+xa,9,za),(c+xb,9,zb),(c+xb*1.13,9,sp+(zb-sp)*1.1)],[(0,0),(.05,0),(.05,.05),(0,.05)],(1.15,1.12,1.05) if ring.index((xa,za))%2 else (1.0,.55,.42))
        K.f('cam',[(c+x,8.6,z) for x,z in cu],[(0,0)]*len(cu),(1.5,1.3,1.1))
        roof='kursun' if l>=5 or (l==4 and i==1) or (l==4.5 and i>0) else 'kiremit'; ey=5
        for sg in(-1,1):
            q=[(c+sg*(w/2+(2 if (i==0 and sg<0) or (i==2 and sg>0) else 0)),11,H-1),(c+sg*(w/2+(2 if (i==0 and sg<0) or (i==2 and sg>0) else 0)),-95,H-1),(c,-95,H+18.5),(c,11,H+18.5)]; K.f(roof,q if sg>0 else q[::-1],[(0,0),(1.8,0),(1.8,.65),(0,.65)] if sg>0 else [(0,.65),(1.8,.65),(1.8,0),(0,0)],(1.05,1.02,1))
        K.box('ahsap',x0,8,x1,11,H-2.6,H-1,DARK) if 0 else None
        # the slip and what stands on it
        for x in(c-9,c+9): pipe(K,'ahsap',(x,0,2),(x,112,1),1.8,WOOD,None,6)
        for y in range(16,112,13): pipe(K,'ahsap',(c-13,y,1),(c+13,y,1),1.2,DARK,None,6)
        if l>=3 and i!=1: K.lathe('kursun',c,-40,[(9,H+16),(9,H+21),(6,H+26),(0,H+29)],10)
    if 'cini' in K.tex and l>=4: K.f('cini',[(-30,8.9,H+1),(30,8.9,H+1),(0,8.9,H+14)],[(0,0),(1.4,0),(.7,.3)])
    def hull(c,y0,y1,done):                                       # a hull on the slip, bow to the sea
        n=11
        for i in range(n):
            t_=i/(n-1); y=y0+(y1-y0)*t_; q=15*math.sin(math.pi*min(1,.18+t_*.86))**.55 if t_<1 else 1; P_=[(c+q*math.cos(math.pi*(1+k/8)),20+3*(2*t_-1)**2*3+14*math.sin(math.pi*(1+k/8))) for k in range(9)]
            for (xa,za),(xb,zb) in zip(P_,P_[1:]): pipe(K,'ahsap',(xa,y,za),(xb,y,zb),1.2,(1.6,1.25,.85),None,5)
            if i and done:
                for (xa,za),(xb,zb),(xc,zc),(xd,zd) in zip(P0,P0[1:],P_,P_[1:]): k=[(xa,yo,za),(xb,yo,zb),(xd,y,zd),(xc,y,zc)]; K.f('ahsap',k,[(0,0),(.1,0),(.1,.2),(0,.2)],(1.25,.85,.55)); K.f('ahsap',k[::-1],[(0,0),(.1,0),(.1,.2),(0,.2)],(1.5,1.2,.8))
            P0,yo=P_,y
        pipe(K,'ahsap',(c,y0,5),(c,y1+4,6),1.8,(1.4,1.05,.7),None,6)
    hull(-64 if l>1 else 0,16,88,0); 
    if l>=1.5: hull(64,14,92,int(l>=2.5))
    if l>=4.5: hull(0,14,90,int(l>=5.5))
    x,y=(-58,62) if l==1 else (4,52) if l<4.5 else (32,70); pipe(K,'demir',(x,y,1),(x,y-26,7),1.9,(3,3,3)); pipe(K,'demir',(x,y,1),(x-14,y-5,3),1.6,(3,3,3)); pipe(K,'demir',(x,y,1),(x+14,y-5,3),1.6,(3,3,3)); pipe(K,'demir',(x-6,y-26,7),(x+6,y-26,7),1.4,(3,3,3))
    if l<1.5: 
        for z in range(4): K.box('ahsap',46,34,94,56,z*3.2,z*3.2+2.4,(1.5,1.2,.9),24)
        barrel(K,60,72); barrel(K,69,70); crate(K,82,72,9)
    for x in(-94,94): K.lathe('ahsap',x,106,[(3,0),(2.4,8),(3.4,9),(0,10)],8,DARK)
    if l>=4: flagpole(K,-96,10,30,RED,H); flagpole(K,96,10,30,RED,H)
    crane(K,33,88,56,30,a=1.2); l>=3.5 and crane(K,-32,88,52,28,a=1.9)
    if l>=5.5: K.lathe('tas',0,-40,[(15,H+10),(15,H+30),(16.4,H+31)],12,CREAM); K.dome(0,-40,H+31,15,0,1); [K.lathe('altin',-96+i*64,9,[(2,H+1),(2.6,H+5),(0,H+15)],8) for i in range(4)]
    if l>=2.5: [lamp(K,x,100,0,l>=5) for x in(-96,-32,32,96)]
    if l<1.5: K.box('ahsap',-84,118,-60,132,-9,-4,WOOD,20)
    if l>=1.5: galley(K,-96,-8 if l<2.5 else 4,150,-9,.8 if l<2.5 else .95)
    if l>=3.5: galley(K,6,106,186,-9,.95)
    if l>=4.5: galley(K,-104,-2,226,-9,.95)
    e()
def iskele(K,tree,l=1):
    e=turned(K,-math.pi/4); H=at([0,26,30,34,38,43],l); R=random.Random(6)
    # the customs house: a domed hall between two wings, an arcade along the front
    A0,A1=(-62,26) if l<1.5 else (-96,60); K.box('tas',A0,-88,A1,-14,0,H,CREAM,84); cornice(K,A0,-88,A1,-14,H+1); 
    if l>=4: lead(K,-96,-88,60,-14,H+1)
    else: K.hip('kiremit',A0,-88,A1,-14,H,20,5)
    arcade(K,(A0,6),(A1,6),0,24,9 if l>1 else 5,18,stripe=l>=4); K.f('kursun' if l>=4 else 'kiremit',[(A0-3,10,24),(A1+3,10,24),(A1+3,-14,31),(A0-3,-14,31)],[(0,0),(3,0),(3,.45),(0,.45)]); windows(K,(A1,-14),(A1,-88),9,21,4,6)
    K.box('tas',-44,-80,8,-16,0,H+14,(1.1,1.07,1),84); cornice(K,-44,-80,8,-16,H+15); lead(K,-44,-80,8,-16,H+15); K.dome(-18,-48,H+17,25,7,1); windows(K,(-44,-16),(8,-16),H-1,H+10,4,6)
    if l>=4: 
        for x in(-72,36): K.dome(x,-50,H+3,16,4,1,n=20)
    x,y=80,-66; h=at([0,40,54,68,82,98],l); K.lathe('tas',x,y,[(14,0),(9.6,h),(12.4,h+2),(12.4,h+5)],14,(1.12,1.1,1.05),rep=2,sc=84); K.lathe('altin',x,y,[(6,h+5),(6,h+15)],8,(1,.8,.4)); K.lathe('kursun',x,y,[(10,h+15),(0,h+27)],12); [pipe(K,'demir',(x+8*math.cos(q),y+8*math.sin(q),h+5),(x+8*math.cos(q),y+8*math.sin(q),h+15),.7) for q in(.4,1.97,3.54,5.1)]
    # goods on the quay
    for i in range(8 if l<1.5 else 22): x,y=R.uniform(-92,92),R.uniform(28,96); x=x if not 26<x<62 else x-60; (crate(K,x,y,R.uniform(7,10)) if i%3==0 else jar(K,x,y,1.1,(.85,.58,.38)) if i%3==1 else barrel(K,x,y,0,4.2,11))
    crane(K,78,70,58,36,a=2.2); 
    if l>=4: flagpole(K,-96,16,34,RED); flagpole(K,58,16,34,RED)
    L=round(at([0,58,76,92,108,128],l)); y0=108; K.box('ahsap',28,y0,58,y0+L,1,3.4,(1.5,1.2,.85),40)
    for y in range(y0+14,y0+L,16):
        for x in(28,58): pipe(K,'ahsap',(x,y,-24),(x,y,9),1.8,(.9,.75,.6),None,8)
    if l>=4: K.box('ahsap',58,y0+L-28,108,y0+L-6,1,3.4,(1.5,1.2,.85),40); [pipe(K,'ahsap',(x,y,-24),(x,y,9),1.8,(.9,.75,.6),None,8) for x in(82,108) for y in(y0+L-28,y0+L-6)]
    for i in range(7): x,y=R.uniform(32,54),R.uniform(y0+16,y0+L-8); (crate(K,x,y,7,3.4) if i%2 else barrel(K,x,y,3.4,3,8))
    if l>=2.5: [lamp(K,x,24,0,l>=5) for x in(-90,-54,-18,18)]
    if l>=5.5: [(K.lathe('tas',x,-8,[(8,24),(8,40),(9,41)],10,CREAM),K.dome(x,-8,41,8.4,0,1,n=16)) for x in(-86,50)]
    for x0,x1,yy,sz in ([(-70,-18,140,.55)],[(-80,-8,144,.72)],[(-92,8,148,.95)],[(-92,8,148,.95),(-70,-10,192,.6)],[(-96,10,148,1.),(-80,0,196,.75)],[(-96,10,146,1.),(-72,20,196,.85)],[(-96,10,146,1.),(-92,14,198,1.)],[(-96,10,146,1.),(-92,14,198,1.)],[(-96,10,146,1.),(-92,14,198,1.)],[(-96,10,146,1.),(-92,14,198,1.)])[round(l*2)-2]:
        a,b=galley(K,x0,x1,yy,-9,sz); f=.55; m=(a[0]+(b[0]-a[0])*f,a[1]+9,a[2]+(b[2]-a[2])*f-18); m2=(a[0]+(b[0]-a[0])*.9,a[1]+4,a[2]-4); k=[a,(a[0]+8,a[1]+3,a[2]-14),m,m2,b]; K.f('siva',k,[(0,0),(.2,0),(.5,0),(.8,0),(1,1)],(1.1,1.03,.9)); K.f('siva',[(p[0],p[1]-.6,p[2]) for p in k[::-1]],[(0,0)]*5,(.95,.9,.8))
    e()
def korsan_kalesi(K,tree,l=1):
    G=(.82,.76,.66); r=at([0,38,46,51,56,60],l); H=at([0,19,31,38,45,52],l); W=H+at([0,18,34,40,40,40],l); K.lathe('moloz',0,0,[(r*1.08,0),(r,H),(r*1.05,H),(r*1.05,H+2)],26,G,rep=7,sc=46); K.lathe('kayrak',0,0,[(r,H-3),(0,H-3)],26,(.7,.66,.58))
    for i in range(18): t=2*math.pi*i/18; x,y=(r-1.5)*math.cos(t),(r-1.5)*math.sin(t); K.box('moloz',x-4,y-4,x+4,y+4,H+1,H+10,G,46)
    for i in range(7): t=-.9+i*.55; p=lambda q:(q*math.cos(t),q*math.sin(t)); K.lathe('cam',*p(r*1.02),[(0,0)],3) if 0 else pipe(K,'demir',(*p(r-8),H*.55),(*p(r+9),H*.55),2.6,(2,2,2),2.1,10)
    K.box('moloz',-26,-26,4,4,H-3,W,G,46); [K.box('moloz',a-3,b-3,a+3,b+3,W,W+7,G,46) for a in(-23,-11,1) for b in(-23,-11,1) if a!=-11 or b!=-11]; windows(K,(-26,4),(4,4),W-22,W-10,2,5) if l>1 else None; windows(K,(4,4),(4,-26),W-22,W-10,2,5) if l>1 else None
    K.dome(24,-14,H-3,14,5,0,(.8,.82,.8)); pipe(K,'ahsap',(18,24,H-3),(18,24,H+78),2,DARK); pipe(K,'ahsap',(-6,24,H+62),(42,24,H+62),1.3,DARK); K.lathe('ahsap',18,24,[(4,H+66),(6,H+72),(5.2,H+72)],10,WOOD)
    pts=[(-4,H+62),(40,H+62),(37,H+44),(41,H+30),(30,H+34),(24,H+24),(14,H+32),(4,H+25),(-1,H+42)]; K.f('kumas',[(x,24.6+3*math.sin(i),z) for i,(x,z) in enumerate(pts)],[(0,0)]*9,(.09,.32,.42))
    q=r*1.02 if l<3 else r+18; K.window((-9,q),(9,q),0,18,1.6,'ahsap',G); a=0 if l<3 else 12; K.box('ahsap',34+a,40+a,48+a,50+a,0,7,WOOD,20); K.box('altin',35+a,41+a,47+a,49+a,7,9); barrel(K,-40-a,48+a); barrel(K,-50-a,42+a); crate(K,52+a,34+a,8); balls(K,-24-a,58+a); 
    if l>=3:                                                        # an outer ring with its own guns
        q=r*1.0+17; K.lathe('moloz',0,0,[(q*1.04,0),(q,13+l*2),(q-5,13+l*2)],26,G,rep=8,sc=46); K.lathe('kayrak',0,0,[(q-5,11+l*2),(r,11+l*2)],26,(.7,.66,.58))
        for i in range(24): t=2*math.pi*i/24; x,y=(q-2)*math.cos(t),(q-2)*math.sin(t); K.box('moloz',x-3.4,y-3.4,x+3.4,y+3.4,13+l*2,20+l*2,G,46)
    if l>=4:
        for t in(-.5,.79,2.1): x,y=(r+13)*math.cos(t),(r+13)*math.sin(t); K.lathe('moloz',x,y,[(12,0),(11,H*.86),(12.4,H*.88),(12.4,H*.96)],12,G,rep=2,sc=46); K.lathe('kursun' if l>=5 else 'kiremit',x,y,[(14,H*.96),(0,H*.96+17)],12,rep=4); l>=5 and K.lathe('altin',x,y,[(1.4,H*.96+16),(2,H*.96+20),(0,H*.96+27)],8)
    if l>=1.5: crate(K,-54,56,9); barrel(K,-36,64); balls(K,66,20) if l<3 else None
    if l>=2.5: [(pipe(K,'ahsap',(x,y,0),(x,y,30),1.2,DARK),K.f('kumas',[(x,y+.6,14),(x+13,y+.6,16),(x+13,y+.6,29),(x,y+.6,30)],None,(.09,.32,.42))) for x,y in((-30,80),(26,80))]
    if l>=4.5: K.hip('kursun',-26,-26,4,4,H+47,20,3); K.lathe('altin',-11,-11,[(1.8,H+66),(2.6,H+71),(0,H+80)],8)
ALL.update(surlar=surlar,tersane=tersane,iskele=iskele,korsan_kalesi=korsan_kalesi)
# ---- how a building grows: it fills its site from the first day, then rises and gains ornament
_TILE=('kiremit',(.98,1,1.02))
DIVAN=[{},{'kursun':_TILE,'cini':('siva',(.62,.8,.86)),'tas':('tas',(.96,.92,.84))},{'cini':('siva',(.62,.8,.86))},{},{},{}]
def divan(K,tree,l=1):
    n=int(l)
    w=K.warp; s=1.3; K.warp=(lambda x,y:w(x*s,y*s)) if w else (lambda x,y:(x*s,y*s)); K.zs=1.34; K.st=[0,2,3,3,4,5][n]; K.swap=DIVAN[n]; divan0(K,lambda k,x,y,q:tree(k,x*s,y*s,q*1.15),l); K.warp=w; K.zs=1.; K.st=3; K.swap={}
ALL['divan']=divan
BASE=dict(ALL); FIXED=SEA+('divan',); SIDE=97.; _ext={}
def extent(id_,l):
    l=int(l)
    if (id_,l) not in _ext: k=Kit({}); k.st=l; BASE[id_](k,lambda *a:None,l); p=[v for m in k.m.values() for v in m.v]; _ext[id_,l]=(max(max(abs(v[0]),abs(v[1])) for v in p)/SC,max(v[2] for v in p)/SC)
    return _ext[id_,l]


# ---- five looks of one trade: a yard of mud brick and timber; rubble and tiles; ashlar and lead; a walled court with
#      pavilions; and at last a marble terrace with gilt domes. What the trade is known by stays the same from the first day.
WHITE=(1.1,1.06,.97); OCRE=(1.0,.80,.52); MUD=(.92,.78,.60); ROSE=(1.02,.74,.60); GREY=(.88,.85,.80); PLANK=(1.0,.80,.60); T1=(.93,.95,.98)
FIRST=dict(medrese=('siva',WHITE,'pedavra'),hamam=('moloz',GREY,'pedavra'),bedesten=('ahsap',PLANK,'pedavra'),kahvehane=('siva',OCRE,'saz'),palace=('ahsap',(1.1,.9,.72),'pedavra'),ambar=('ahsap',PLANK,'saz'),kisla=('siva',ROSE,'pedavra'),
 hafiyehane=('moloz',GREY,'pedavra'),baltaci_ocagi=('ahsap',PLANK,'pedavra'),tascibasi=('moloz',(1.05,1.02,.96),'pedavra'),kahve_degirmeni=('moloz',GREY,'saz'),cinihane=('siva',MUD,'saz'),baruthane=('moloz',GREY,'pedavra'),neccarhane=('ahsap',(1.15,.92,.68),'pedavra'),
 mimar_odasi=('siva',WHITE,'pedavra'),sancakbeyi_konagi=('moloz',CREAM,'pedavra'),cami=('siva',(1.14,1.11,1.04),'pedavra'),antrepo=('ahsap',(.86,.70,.55),'pedavra'),tophane=('moloz',(1.0,.78,.68),'pedavra'),nakkashane=('siva',OCRE,'saz'),fisekhane=('siva',(.86,.90,1.0),'pedavra'),
 kilerhane=('moloz',GREY,'saz'),haritahane=('ahsap',PLANK,'pedavra'),karaborsa=('siva',(.72,.66,.58),'saz'),vakif_dairesi=('siva',WHITE,'pedavra'),kervansaray=('siva',(1.0,.84,.60),'pedavra'),tersane=('ahsap',PLANK,'pedavra'),iskele=('ahsap',(1.08,.86,.64),'pedavra'))
# the tiled halls: where the ridge runs (x0,y0,x1,y1, eaves, rise)
HALLS=dict(ambar=(-72,-46,40,34,56,26),cinihane=(-66,-56,14,4,34,17),kahvehane=(-60,-50,0,2,30,17),baltaci_ocagi=(-68,-56,32,-6,32,20),kahve_degirmeni=(-60,-58,10,6,44,20),neccarhane=(-68,-58,34,2,35,19),sancakbeyi_konagi=(-68,-60,36,16,60,22),hafiyehane=(-66,-66,-4,2,64,18),kisla=(-36,-70,36,-36,42,13))
def crown(K,id_,l):
    """A tiled hall that has done well: leaded cupolas on the ridge, painted tiles under the eaves."""
    x0,y0,x1,y1,z,h=HALLS[id_]; c=((x0+x1)/2,(y0+y1)/2); w,d=x1-x0,y1-y0; r=min(w,d)*(.20 if l==4 else .25); u=(1,0) if w>=d else (0,1); m=max(0,abs(w-d)/2); t=z+h*.62
    if K.civil:                                                     # a tower room over the ridge, and at last two gilt poles beside it
        q=r*.86; b=t+h*.6+4; id_!='hafiyehane' and (K.box('siva',c[0]-q,c[1]-q,c[0]+q,c[1]+q,t-2,b,(1.12,1.07,.97),52),K.box('ahsap',c[0]-q-.8,c[1]-q-.8,c[0]+q+.8,c[1]+q+.8,b-1.8,b,WOOD,20),K.hip('kiremit',c[0]-q,c[1]-q,c[0]+q,c[1]+q,b,r*.62,5),K.lathe('altin',*c,[(1.,b+r*.6),(1.8,b+r*.6+4),(0,b+r*.6+11)],8),windows(K,(c[0]-q,c[1]+q),(c[0]+q,c[1]+q),b-9,b-3,2,4),windows(K,(c[0]+q,c[1]+q),(c[0]+q,c[1]-q),b-9,b-3,2,4))
        if l==5: [K.lathe('altin',c[0]+u[0]*s*m,c[1]+u[1]*s*m,[(1.,z+h-1),(1.8,z+h+4),(.6,z+h+7),(0,z+h+14)],8) for s in(-1,1)]
    elif id_!='hafiyehane': K.lathe('tas',*c,[(r,t),(r,t+h*.6+5),(r*1.1,t+h*.6+6)],12,CREAM,rep=2,sc=84); K.dome(*c,t+h*.6+6,r,0,1,n=22); [K.lathe('cam',c[0]+(r+.2)*math.cos(q),c[1]+(r+.2)*math.sin(q),[(1.7,t+h*.42),(1.7,t+h*.6+3)],6) for q in(.15,.8,1.45,2.1,-.5)]
    if l==5 and not K.civil:
        for s in(-1,1):
            q=(c[0]+u[0]*s*max(m,r*1.7),c[1]+u[1]*s*max(m,r*1.7)); k=r*.55; K.lathe('tas',*q,[(k,z+h*.7),(k,z+h+5),(k*1.12,z+h+6)],10,CREAM); K.dome(*q,z+h+6,k,0,1,n=16)
    K.wall('cini',(x0,y1+.7),(x1,y1+.7),z-9,z-2,(1,1,1),30); K.wall('cini',(x1+.7,y1),(x1+.7,y0),z-9,z-2,(1,1,1),30)
    if l==5: K.box('altin',x0-.6,y0-.6,x1+1.1,y1+1.1,z-10.4,z-9.2)
# Only these wear a dome and a crescent; every other house is a house, a hall or a workshop with a tiled roof.
DOMED=('cami','hamam','medrese','divan','bedesten')
def swaps(id_,l):
    l=int(l)
    if id_ in('surlar','korsan_kalesi') or l>2: return {'tas':('tas',(1.07,1.06,1.03))} if l==5 and id_ not in('surlar','korsan_kalesi','kervansaray') else {}
    m,c,r=FIRST[id_]
    if l==1: return {**({'siva':('ahsap',(1.05,1.0,1.3))} if id_=='sancakbeyi_konagi' else {}),'tas':(m,tuple(a/1.04 for a in c)),'kursun':(r,T1),'kiremit':(r,T1),'cini':('siva',(.62,.80,.86)),'kayrak':('toprak',(1,1,1))}
    return {'tas':('moloz',(1.02,.97,.88)) if m!='siva' else ('siva',tuple(min(1.12,a*1.06) for a in c)),'kursun':('kiremit',T1),'cini':('siva',(.62,.84,.92))}
def lamp(K,x,y,z=0,gilt=0): K.lathe('altin' if gilt else 'demir',x,y,[(2.6,z),(1.2,z+3),(.8,z+19),(2.2,z+20),(2.8,z+25),(0,z+29)],8,(1,1,1) if gilt else (2,2,2))
TILED=('ambar','baltaci_ocagi','neccarhane','kahvehane','kahve_degirmeni','kisla','cinihane','sancakbeyi_konagi','hafiyehane','kilerhane','bedesten','vakif_dairesi'); BRICK=('tophane','kisla','cinihane','karaborsa'); TIMBER=('baltaci_ocagi','neccarhane','kahvehane','hafiyehane','sancakbeyi_konagi')
def pavilion(K,x,y,l,z=0,id_=''):
    """The small houses at the corners of the court: a tiled lodge, later a tower with a spire."""
    if id_ in TILED or K.civil:
        r=11.5 if l>4 else 13.5; h=31 if l<5 else 47; w=('moloz',(1.0,.70,.58),46) if id_ in BRICK else ('tas',CREAM,84); K.box(w[0],x-r,y-r,x+r,y+r,z,z+(14 if id_ in TIMBER else h),w[1],w[2])
        if id_ in TIMBER: K.box('ahsap',x-r-1.5,y-r-1.5,x+r+1.5,y+r+1.5,z+14,z+h,(1.0,.80,.60),30)
        o=r+(1.5 if id_ in TIMBER else 0); [windows(K,a,b,q,q+9,2,4.4) for q in((z+18,) if l<5 else (z+17,z+33)) for a,b in(((x-o,y+o),(x+o,y+o)),((x+o,y+o),(x+o,y-o)))]; K.hip('kiremit',x-o,y-o,x+o,y+o,z+h,11 if l<5 else 17,4); K.lathe('altin',x,y,[(1.2,z+h+(10 if l<5 else 16)),(1.8,z+h+(14 if l<5 else 21)),(0,z+h+(20 if l<5 else 30))],8); return
    if l<5: r=13.5; K.box('tas',x-r,y-r,x+r,y+r,z,z+31,CREAM,84); cornice(K,x-r,y-r,x+r,y+r,z+32,1.4,2); K.dome(x,y,z+32,12.6,2.4,1,n=20); [windows(K,a,b,z+9,z+24,2,5) for a,b in(((x-r,y+r),(x+r,y+r)),((x+r,y+r),(x+r,y-r)))]; return
    r=11.6; K.lathe('tas',x,y,[(r*1.08,z),(r,z+5),(r*.94,z+46),(r*1.1,z+48),(r*1.1,z+53)],8,(1.12,1.09,1.02),rep=2,sc=84); spire(K,x,y,z+53,r*1.02,30)
    for q in(1,3):
        t=math.pi*(2*q-1)/8; p=r*math.cos(math.pi/8); m=(x+p*math.cos(t),y+p*math.sin(t)); e=(-math.sin(t)*2.3,math.cos(t)*2.3); [K.window((m[0]+e[0],m[1]+e[1]),(m[0]-e[0],m[1]-e[1]),z+a,z+a+11,.5,'cam',(1.0,.96,.88)) for a in(12,31)]
def fountain(K,x,y,z=0,s=1.): K.lathe('tas',x,y,[(11*s,z),(11*s,z+6*s),(9.2*s,z+6*s),(9.2*s,z+3)],8,(1.14,1.11,1.05)); K.lathe('su',x,y,[(9.2*s,z+4.4*s),(0,z+4.4*s)],8); K.lathe('tas',x,y,[(1.5*s,z+3),(1.2*s,z+9*s),(4.4*s,z+11*s),(4.4*s,z+12*s),(0,z+12*s)],10,(1.14,1.11,1.05))
def stall(K,x,y,c,z=0): [pipe(K,'ahsap',(x+i,y+j,z),(x+i,y+j,z+18),.8,WOOD) for i in(-10,10) for j in(-6,6)]; K.f('kumas',[(x-12,y+9,z+15),(x+12,y+9,z+15),(x+12,y,z+22),(x-12,y,z+22)],None,c); K.f('kumas',[(x+12,y-9,z+15),(x-12,y-9,z+15),(x-12,y,z+22),(x+12,y,z+22)],None,c); K.box('ahsap',x-9,y-4,x+9,y+4,z+6,z+8,WOOD,20); [K.lathe('kumas',x-6+i*6,y,[(2.6,z+8),(2.2,z+11),(0,z+12)],8,q) for i,q in enumerate(((1,.5,.3),(1.2,2.2,.6),(1.3,1.1,.5)))]
def token(K,id_,x,y,z,l):
    """What stands at the front corner of the court: the sign of the trade once more."""
    up=lambda f,*a,**k:(setattr(K,'zo',K.zo+z*K.zs),f(*a,**k),setattr(K,'zo',K.zo-z*K.zs)); big=l>=5
    def silo(): K.lathe('siva',x,y,[(11,0),(12,8),(11,24)],16,(1.05,.92,.72),rep=2); K.lathe('kiremit',x,y,[(13.5,23),(0,37)],16,rep=5); K.window((x-3,y+11.6),(x+3,y+11.6),3,13,.6,'ahsap',(1,.96,.88))
    def tomb():
        K.lathe('tas',x,y,[(13,0),(13,27),(14.4,28),(14.4,30)],8,CREAM,rep=2,sc=84); K.dome(x,y,30,12,2,1,n=20)
        for q in(1,3): t=math.pi*(2*q-1)/8; p=13*math.cos(math.pi/8); m=(x+p*math.cos(t),y+p*math.sin(t)); e=(-math.sin(t)*2.6,math.cos(t)*2.6); K.window((m[0]+e[0],m[1]+e[1]),(m[0]-e[0],m[1]-e[1]),7,21,.5)
    def kiln(): K.lathe('moloz',x,y,[(12,0),(12.6,9),(10.6,19),(5.6,29),(3.8,39),(4.6,40),(3,40)],16,(1.05,.62,.48),rep=2,sc=46); K.window((x-3.6,y+12.6),(x+3.6,y+12.6),0,8,.8,'altin',(1,.7,.55))
    def guns(): cannon(K,x-3,y+3,26); balls(K,x+9,y-9,2.8)
    def globe(): K.lathe('tas',x,y,[(8,0),(6,3),(3,6),(2.6,14),(5,16)],10,(1.14,1.11,1.05)); K.lathe('boya',x,y,[(8.6*math.sin(k*.35),26-8.6*math.cos(k*.35)) for k in range(10)],16,(.5,1.4,3.2)); K.lathe('altin',x,y,[(9.6,25),(9.6,27),(8.6,27)],16)
    def pots(): [jar(K,x+a,y+b,s,c) for a,b,s,c in((-7,2,1.7,(.35,.55,1.25)),(6,4,1.4,(1.08,1.08,1.08)),(2,-8,1.9,(.3,1.0,1.1)))]
    def goods(): crate(K,x-6,y,10); crate(K,x+6,y-3,9); crate(K,x-1,y-1,8,9.4); barrel(K,x+4,y+9); sack(K,x-8,y+10,1.3)
    def casks(): [barrel(K,x+a,y+b,q,5.2,13) for a,b,q in((-6,-5,0),(6,-5,0),(-6,7,0),(6,7,0),(0,1,13))]
    def trunks(): logs(K,x-13,y,4,26,2.8)
    def columns(): [K.lathe('mermer',x+a,y+b,[(4.4,0),(4.4,3),(3,5),(2.7,h),(4.8,h+4),(4.8,h+6)],12,(1.25,1.22,1.16)) for a,b,h in((-7,-5,34),(7,-5,26),(0,7,18))]
    def watch(): [pipe(K,'ahsap',(x+a*9,y+b*9,0),(x+a*7,y+b*7,42),1.2,WOOD) for a in(-1,1) for b in(-1,1)]; K.box('ahsap',x-9,y-9,x+9,y+9,42,51,DARK,30); K.box('cam',x-6,y-6,x+6,y+6,51,58); K.hip('kursun',x-8,y-8,x+8,y+8,59,9,3)
    def rockets(): [(K.lathe('kumas',x+a,y+b,[(2.6,6),(2.6,30)],10,c),K.lathe('altin',x+a,y+b,[(3.2,30),(0,41)],10),pipe(K,'ahsap',(x+a+3,y+b,0),(x+a+3,y+b,14),.6,WOOD)) for a,b,c in((-8,0,(1,.4,.3)),(1,4,(.35,.8,2.4)),(8,-3,(1,.4,.3)))]
    def cauldron(): K.lathe('bakir',x,y,[(5,4),(11,9),(10,18),(11.6,19.5),(9.4,19),(9.2,16),(0,16)],16,(1.7,1.5,1.25)); [K.box('moloz',x+9*math.cos(q)-2.4,y+9*math.sin(q)-2.4,x+9*math.cos(q)+2.4,y+9*math.sin(q)+2.4,0,6,GREY,30) for q in range(6)]
    def model(): K.box('ahsap',x-11,y-11,x+11,y+11,8,10,WOOD,20); [K.box('ahsap',x+a-1,y+b-1,x+a+1,y+b+1,0,8,WOOD) for a in(-9,9) for b in(-9,9)]; K.box('siva',x-7,y-7,x+7,y+7,10,17,(1.35,1.33,1.28)); K.box('siva',x-3.6,y-3.6,x+3.6,y+3.6,17,27,(1.35,1.33,1.28)); merlons(K,x-3.6,y-3.6,x+3.6,y+3.6,27,'siva',2,3.4); [K.lathe('siva',x+a*7,y+b*7,[(2.6,10),(2.4,20),(3,21),(3,23),(0,23)],8,(1.35,1.33,1.28)) for a in(-1,1) for b in(-1,1)]
    def planks(): [K.box('ahsap',x-12+k%2,y-8+k%2*2,x+12+k%2,y+8,k*3,k*3+2.2,(1.5,1.2,.9),24) for k in range(6)]
    R=dict(ambar=silo,cami=tomb,cinihane=kiln,baruthane=guns,tophane=guns,kisla=guns,haritahane=globe,nakkashane=pots,antrepo=goods,kilerhane=casks,baltaci_ocagi=trunks,neccarhane=planks,tascibasi=columns,hafiyehane=watch,fisekhane=rockets,vakif_dairesi=cauldron,mimar_odasi=model,kahve_degirmeni=silo,
        bedesten=lambda:stall(K,x,y,(1,.35,.3)),karaborsa=lambda:stall(K,x,y,(.5,.3,1.0)),medrese=globe)
    up(R.get(id_,lambda:fountain(K,x,y,0,1.15)))
# what is not built yet: till which look, and where (x0,y0,x1,y1 and from what height), so that a house begins small and gains its wings
LATER=dict(medrese=[(2,34,-47,78,78)],kisla=[(2,30,-44,78,68),(1,-26,54,34,72)],kervansaray=[(2,42,-45,80,80)],antrepo=[(1,-70,-70,36,5),(2,-70,-70,36,-31)],haritahane=[(1,-80,-46,-11,28)],hamam=[(1,57.5,-52,78,10),(1,-48,39.5,-7,53)],
 cinihane=[(2,20,-62,66,-18)],palace=[(2,57,-52,86,62)],cami=[(1,-62,34.2,40,60)],sancakbeyi_konagi=[(2,-76,58,76,76),(2,66,-76,76,70)],baruthane=[(1,-20,63,76,80),(1,63,-65,76,80),(1,-73,63,-15,76)],bedesten=[(1,69.8,-50,100,70)],tophane=[(1,-28,14.2,9,28)],
 hafiyehane=[(1,-46,-46,-6,-8,75),(1,-70,61,72,72),(1,60,-70,72,72)],karaborsa=[(1,50,-70,74,-18),(2,22,-42,46,10,1)],vakif_dairesi=[(1,-68,-48,-30,-44,33),(1,44,-20,80,60)],kilerhane=[(1,36,38,78,42)],mimar_odasi=[(1,-70,24,30,56)],nakkashane=[(1,38,-62,48,6)],fisekhane=[(1,4,60,70,70),(1,-64,26,-4,60)],
 kahve_degirmeni=[(1,-70,22,-34,58)],tascibasi=[(1,8,10,56,24)],neccarhane=[(1,-12,18,46,58)],baltaci_ocagi=[(1,0,54,64,76),(2,44,-44,80,-10)],ambar=[(1,10,48,54,72)],kahvehane=[(1,46,-22,72,30)])
SOLO=('ambar','kahvehane','palace','hafiyehane','bedesten','hamam','karaborsa','vakif_dairesi','kilerhane','kahve_degirmeni','neccarhane','baltaci_ocagi','sancakbeyi_konagi','cinihane','tophane','baruthane','nakkashane','fisekhane','mimar_odasi','tascibasi','haritahane')     # one house: it grows as a whole
GROW=[(.74,.78),(.80,.88),(.86,.97),(.89,1.05),(.93,1.14),(.94,1.22),(.92,1.26),(.91,1.34),(.92,1.38),(.90,1.46)]     # how wide and how high the trade itself stands, look by look
def grown(id_):
    f=BASE[id_]
    def g(K,tree,l=1):
        """l: 1, 1.5, 2 ... 5.5 - ten looks; the whole ones change what it is built of, the halves add to it."""
        st=int(l); n=round(l*2)-2; K.civil=id_ not in DOMED
        if id_ in FIXED:
            if id_!='divan': K.st=st; K.swap=swaps(id_,st)
            f(K,tree,l); K.st=3; K.swap={}; K.civil=False; return
        lone=id_ in('surlar','korsan_kalesi'); e,h=extent(id_,3); w=K.warp; a=SIDE; full=1.24 if lone else min(1.42,max(1.,(SIDE-6)/e))
        y=[(.90,.86),(.93,.90),(.97,.96)][n] if id_ in SOLO and n<3 else (1,1); s=full*(1. if lone else GROW[n][0]*y[0]); o=0 if lone else [-9,-8,-4,-6,-2,-5,-7,-7,-6,-7][n]; pod=0. if lone else [0,0,0,0,0,0,0,4.,8.,8.][n]
        T=[]; put=lambda k,x,y,q,z=0:T.append((k,x,y,q,z)); K.st=st; K.swap=swaps(id_,st); K.warp=(lambda x,y:w(x*s+o,y*s+o)) if w else (lambda x,y:(x*s+o,y*s+o))
        K.zs=full*(1.24 if lone else GROW[n][1]/(1.08 if n<8 else 1.17) if h>95 else GROW[n][1]*y[1]); K.zo=pod
        no=[q[1:] for q in LATER.get(id_,()) if n<q[0]]; draw=K.f
        if no: K.f=lambda m,ps,*q,**k:None if any(all(b[0]<=v[0]<=b[2] and b[1]<=v[1]<=b[3] and v[2]>=(b[4] if len(b)>4 else -9) for v in ps) for b in no) else draw(m,ps,*q,**k)
        f(K,lambda k,x,y,q:put(k,x*s+o,y*s+o,q*s*(.8+.03*n if n<5 else .95),pod),l if lone else st); id_ in HALLS and l>=3.5 and crown(K,id_,5 if l>=4.5 else 4); K.warp=w; zs=K.zs; K.zs=1.; K.zo=0.; K.f=draw
        if not lone: SITE[n](K,id_,put,a,pod)
        K.st=3; K.swap={}; K.civil=False
        for t in T: tree(*t)
    return g
def fence(K,x0,y0,x1,y1,h=11):
    L=math.hypot(x1-x0,y1-y0); n=max(2,round(L/9)); R=random.Random(int(x0*3+y1))
    for i in range(n+1): t=i/n; x,y=x0+(x1-x0)*t,y0+(y1-y0)*t; pipe(K,'ahsap',(x,y,0),(x+R.uniform(-.7,.7),y+R.uniform(-.7,.7),h*R.uniform(.9,1.2)),1.05,(.95,.78,.6),.7,6)
    for q in(.36,.76): pipe(K,'ahsap',(x0,y0,h*q),(x1,y1,h*q),.75,(1.05,.86,.66),None,6)
def shed(K,id_,x,y,n):
    """An outhouse in a corner of the yard: planks and thatch, then plaster and tiles, then ashlar."""
    if n==0: K.box('ahsap',x-13,y-10,x+13,y+10,0,14,(1.05,.84,.62),30); K.hip('saz',x-13,y-10,x+13,y+10,14,11,4,T1); door(K,x,y+10,8,11); K.window((x+13,y+3),(x+13,y-3),4,10,.4)
    elif n==1: K.box('siva' if id_ not in BRICK else 'moloz',x-14,y-13,x+14,y+13,0,22,(1.06,1.,.9) if id_ not in BRICK else (1.,.74,.62),52); K.box('ahsap',x-14.6,y-13.6,x+14.6,y+13.6,20,22,WOOD); K.hip('kiremit',x-14,y-13,x+14,y+13,22,12,5); door(K,x-6,y+13,8,14); windows(K,(x,y+13),(x+13,y+13),8,16,1,5); windows(K,(x+14,y+13),(x+14,y-13),8,16,2,5)
    else:
        K.box('tas',x-15,y-14,x+15,y+14,0,24,CREAM,84); cornice(K,x-15,y-14,x+15,y+14,25,1.4,2); windows(K,(x-15,y+14),(x+15,y+14),6,18,3,5); windows(K,(x+15,y+14),(x+15,y-14),6,18,3,5)
        if id_ in TILED: K.hip('kiremit',x-15,y-14,x+15,y+14,25,13,5)
        else: K.dome(x,y,25,12,2,1,n=18)
def well(K,x,y): K.lathe('moloz',x,y,[(7,0),(7,6),(5.4,6),(5.4,2)],12,CREAM,sc=46); K.lathe('su',x,y,[(5.4,3.6),(0,3.6)],10); [pipe(K,'ahsap',(x+q,y,0),(x+q,y,19),.9,WOOD) for q in(-7,7)]; pipe(K,'ahsap',(x-8,y,17),(x+8,y,17),1.1,WOOD); pipe(K,'demir',(x,y,17),(x,y,9),.3); barrel(K,x,y,7,1.8,3.4)
def bed(K,x0,y0,x1,y1,z=0):
    """A bed of roses and tulips with a stone rim."""
    K.box('tas',x0,y0,x1,y1,z,z+2,(1.12,1.09,1.02),60); K.box('cim',x0+1,y0+1,x1-1,y1-1,z+2,z+2.6); C_=[(1,1,1),(1.4,8,6),(1.5,1.2,.6)]; nx,ny=max(1,round((x1-x0-2)/3.4)),max(1,round((y1-y0-2)/3.4))
    for i in range(nx):
        for j in range(ny): K.lathe('cicek',x0+1+(i+.5)*(x1-x0-2)/nx,y0+1+(j+.5)*(y1-y0-2)/ny,[(1.3,z+2.6),(1.5,z+4.6),(0,z+5.8)],6,C_[(i+j)%3])
def cart(K,x,y,t=(1.0,.84,.58)): K.box('ahsap',x-10,y-5,x+10,y+5,6,8,WOOD,20); [pipe(K,'ahsap',(x+q,y+s-.6,5),(x+q,y+s+.6,5),5,(1.3,1.,.7),None,12) for q in(-4,) for s in(-6,6)]; [pipe(K,'ahsap',(x+10,y+s,7),(x+22,y+s,2),.7,WOOD) for s in(-4,4)]; [sack(K,x+q,y,.8,t) if 0 else K.lathe('siva',x+q,y,[(3,8),(3.6,11),(1.4,15),(0,15)],8,t) for q in(-6,1,7)]
def site0(K,id_,put,a,z):                                        # a bare yard: a few stakes, stumps and a heap of stones
    k=a-12; fence(K,-k,k,-52,k,9); fence(K,k,k-34,k,k-62,9); R=random.Random(id_+'0')
    for i in range(9): x,y,s=k-8-R.uniform(0,20),k-8-R.uniform(0,14),R.uniform(2,4.4); K.box('moloz',x-s,y-s*.8,x+s,y+s*.8,0,s*1.2,GREY,30)
    for x,y in((-k+14,k-14),(k-16,-k+10)): pipe(K,'ahsap',(x,y,0),(x,y,5),3.6,(1.4,1.1,.8),None,10)
def site1(K,id_,put,a,z):                                        # wattle, an outhouse, a woodpile, a hen-run of a yard
    k=a-7; fence(K,-k,k,-26,k); fence(K,24,k,k,k); fence(K,k,k,k,20); fence(K,k,-22,k,-k); shed(K,id_,-k+17,k-16,0)
    logs(K,k-30,k-16,3,22,2.2); cart(K,k-24,k-34); well(K,k-14,-k+34)
    put('cinar',k-10,-k+14,.55)
def site2(K,id_,put,a,z):                                        # a low dry-stone wall, a gate of planks, a kitchen garden
    k=a-5; W=(1.0,.95,.86)
    for q in((-k,k-4,-24,k),(22,k-4,k,k),(k-4,20,k,k-4),(k-4,-k,k,-20)): K.box('moloz',*q,0,9,W,46)
    for x in(-24,22): K.box('moloz',x-3.4,k-6,x+3.4,k+2,0,17,W,46); K.box('ahsap',x-4.4,k-7,x+4.4,k+3,17,18.6,(.9,.7,.52),20)
    K.box('ahsap',-21,k-2.6,-1,k-1,1,13,(1.1,.85,.62),24); barrel(K,k-14,k-14); jar(K,k-24,k-12,1.3); shed(K,id_,-k+18,k-20,0) if z<0 else None
    for i in range(3): K.box('toprak',-k+8,k-12-i*7,-k+36,k-8-i*7,0,1.6,(.8,.7,.6),30); [K.lathe('yaprak',-k+11+j*5,k-10-i*7,[(2,1),(1.6,3),(0,4.4)],6,(1,1.4,.8)) for j in range(6)]
    well(K,k-14,-k+36); put('cinar',k-12,-k+16,.7)
def site2b(K,id_,put,a,z):                                       # the wall made good, two tiled lodges, cobbles before the door, the sign of the trade
    k=a-3; W=(1.04,1.,.92); K.box('arnavut',-k,k-22,k,k,0,1); K.box('arnavut',k-22,-k,k,k-22,0,1)
    for q in((-k,k-5,-24,k),(22,k-5,k,k),(k-5,22,k,k-5),(k-5,-k,k,-22)): K.box('moloz',*q,0,12,W,46); K.box('kiremit',q[0]-1,q[1]-1,q[2]+1,q[3]+1,12,14,T1)
    for x in(-24,22): K.box('moloz',x-4,k-7,x+4,k+2,0,22,W,46); K.hip('kiremit',x-4,k-7,x+4,k+2,22,5,2)
    shed(K,id_,-k+19,k-22,1); shed(K,id_,k-22,-k+19,1); token(K,id_,k-22,k-22,1,4); put('servi',-34,k-14,.5); put('servi',k-14,-34,.5); put('cinar',k-16,30,.5)
def site3(K,id_,put,a,z):                                        # a paved forecourt with lamps
    K.box('kayrak',-a,a-9,a,a,0,1.3,(1.,.98,.93)); K.box('kayrak',a-9,-a,a,a-9,0,1.3,(1.,.98,.93))
    for x,y in((a-4,a-4),(-a+4,a-4),(a-4,-a+4)): K.box('tas',x-4,y-4,x+4,y+4,0,15,(1.12,1.09,1.02),60); K.lathe('tas',x,y,[(4.6,15),(4.6,16.4),(0,22)],4,(1.14,1.11,1.05))
    lamp(K,-30,a-3); lamp(K,30,a-3); lamp(K,a-3,-30); lamp(K,a-3,30); shed(K,id_,-a+22,a-26,2); shed(K,id_,a-26,-a+22,2); put('servi',-50,a-15,.5); put('servi',a-15,-52,.5)
def site3b(K,id_,put,a,z):                                       # the forecourt with stone lodges, rose beds, a flag at the way in
    site3(K,id_,put,a,z)
    for x0,y0,x1,y1 in((-a+9,a-3,-16,a),(16,a-3,a-9,a),(a-3,-a+9,a,-16),(a-3,16,a,a-9)): K.box('tas',x0,y0,x1,y1,0,7,(1.12,1.09,1.02),60); K.box('tas',x0-.8,y0-.8,x1+.8,y1+.8,7,8.6,(1.2,1.17,1.1),60)
    token(K,id_,a-24,a-24,1.3,4)
    for q in((-44,a-19,-14,a-11),(14,a-19,44,a-11),(a-19,-44,a-11,-14),(a-19,12,a-11,42)): bed(K,*q)
    for x in(-8,8): banner(K,x,a-3,0,34,RED)
    put('servi',52,a-15,.6); put('servi',a-15,50,.6)
def court(K,a,z,h,t):
    for x0,y0,x1,y1 in((-a+14,a-5,-26,a),(26,a-5,a-1,a),(a-5,-a+14,a,-26),(a-5,26,a,a-5)):
        K.box('tas',x0,y0,x1,y1,z,z+h,t,60); K.box('tas',x0-.8,y0-.8,x1+.8,y1+.8,z+h,z+h+1.8,(1.2,1.17,1.1),60)
def site4(K,id_,put,a,z):                                        # a walled and paved court, lodges at its corners, two flags at the gate
    K.box('kayrak',-a,-a,a,a,0,1.2,(1.,.98,.93)); court(K,a,0,8,(1.12,1.09,1.02)); pavilion(K,-a+13,a-13,4,0,id_); pavilion(K,a-13,-a+13,4,0,id_); token(K,id_,a-21,a-21,1.2,4)
    for x in(-26,26): K.box('tas',x-3.6,a-6,x+3.6,a+1,0,18,(1.14,1.11,1.04),60); K.lathe('altin',x,a-2.5,[(1.6,18),(2.6,21),(0,26)],8); banner(K,x,a+1,0,38,RED)
    lamp(K,a-9,-34); lamp(K,a-9,34); put('servi',-42,a-15,.62); put('servi',42,a-15,.62); put('servi',a-15,0,.62)
def colonnade(K,a,id_,z,h=8):
    """A covered walk behind the front walls of the court."""
    for x0,y0,x1,y1 in((-a+27,a-15,-25,a-5),(25,a-15,a-36,a-5),(a-15,-a+27,a-5,-25),(a-15,25,a-5,a-36)):
        ax=x1-x0>y1-y0; L=(x1-x0) if ax else (y1-y0); m=max(2,round(L/12)); r='kiremit' if id_ in TILED or K.civil else 'kursun'
        for i in range(m+1): p=(x0+L*i/m,y1-1.6) if ax else (x1-1.6,y0+L*i/m); K.lathe('tas',*p,[(1.8,z+h),(1.3,z+10),(1.2,z+19),(2,z+21)],8,(1.15,1.12,1.05))
        K.f(r,[(x0-1,y1+1,z+20.6),(x1+1,y1+1,z+20.6),(x1+1,y0-1,z+27),(x0-1,y0-1,z+27)] if ax else [(x1+1,y1+1,z+20.6),(x1+1,y0-1,z+20.6),(x0-1,y0-1,z+27),(x0-1,y1+1,z+27)],[(0,0),(L/46,0),(L/46,.3),(0,.3)],(1,1,1)); K.f(r,[(x0-1,y0-1,z+27),(x1+1,y0-1,z+27),(x1+1,y0-3,z+22),(x0-1,y0-3,z+22)] if ax else [(x0-1,y1+1,z+27),(x0-1,y0-1,z+27),(x0-3,y0-1,z+22),(x0-3,y1+1,z+22)],[(0,0),(L/46,0),(L/46,.1),(0,.1)])
def tower(K,x,y,id_,z=0): pavilion(K,x,y,5,z,id_)
def site4b(K,id_,put,a,z):                                       # the lodges have become towers; a colonnade along the front, a stone gate
    K.box('kayrak',-a,-a,a,a,0,1.2,(1.,.98,.93)); court(K,a,0,8,(1.12,1.09,1.02)); tower(K,-a+13,a-13,id_); tower(K,a-13,-a+13,id_); token(K,id_,a-21,a-21,1.2,4)
    colonnade(K,a,id_,0)
    for u in(0,1):
        for q in(-20,20): c=(q,a-2) if u==0 else (a-2,q); K.box('tas',c[0]-4.4,c[1]-4.4,c[0]+4.4,c[1]+4.4,0,25,(1.14,1.11,1.04),60); K.lathe('kursun',*c,[(6.6,25),(0,37)],4); K.lathe('altin',*c,[(1.2,36),(1.8,39),(0,44)],8)
    for x in(-30,30): banner(K,x,a+1,0,44,RED)
    lamp(K,a+1,-30,0,1); lamp(K,a+1,30,0,1); bed(K,a-25,-19,a-16,19,1.2); put('servi',-42,a-20,.62); put('servi',a-20,-42,.62); put('servi',a-20,34,.62)
def site5(K,id_,put,a,z):                                        # a marble terrace with stairs, towers, water and cypresses
    M=(1.18,1.15,1.09); K.box('tas',-a,-a,a,a,0,z,M,60,'kayrak',(1.08,1.06,1.)); K.box('altin',-a-.4,-a-.4,a+.4,a+.4,z-1.5,z-.5)
    for i in range(3): K.box('kayrak',-20-i*2,a,20+i*2,a+(i+1)*2.4,0,z-(i+1)*2,(1.16,1.13,1.07)); K.box('kayrak',a,-20-i*2,a+(i+1)*2.4,20+i*2,0,z-(i+1)*2,(1.16,1.13,1.07))
    for x0,y0,x1,y1 in((-a+22,a-3,-24,a-1),(24,a-3,a-2,a-1),(a-3,-a+22,a-1,-24),(a-3,24,a-1,a-2)):
        K.box('tas',x0,y0,x1,y1,z+5.4,z+7,M,60); n=max(3,round(max(x1-x0,y1-y0)/5.4))
        for i in range(n): t=(i+.5)/n; K.lathe('tas',x0+(x1-x0)*t if x1-x0>4 else (x0+x1)/2,y0+(y1-y0)*t if y1-y0>4 else (y0+y1)/2,[(1.1,z),(1.5,z+2),(.8,z+4),(1.1,z+5.4)],6,M)
    colonnade(K,a,id_,z,0); pavilion(K,-a+13,a-13,5,z,id_); pavilion(K,a-13,-a+13,5,z,id_); token(K,id_,a-20,a-20,z,5)
    for x,y in((-24,a-2),(24,a-2),(a-2,-24),(a-2,24)): K.lathe('altin',x,y,[(2.6,z),(1.6,z+4),(1.1,z+15),(3,z+18),(3,z+22),(0,z+28)],8)
    for x in(-32,32): banner(K,x,a+2,0,48,RED)
    for q in(-1,1): K.f('su',[(q*47-11,a-7,z+.6),(q*47+11,a-7,z+.6),(q*47+11,a-13,z+.6),(q*47-11,a-13,z+.6)]) if q<0 else 0
    for i in range(14): K.lathe('cicek',a-7-(i%2)*4,-60+i*2.6,[(1.3,z),(1.5,z+2.4),(0,z+3.6)],6,(1,1,1) if i%3 else (1.4,8,6))
    put('servi',-40,a-19,.66,z); put('servi',a-15,-4,.66,z); put('servi',40,a-11,.6,z)
def site5b(K,id_,put,a,z):                                      # and at last a gilt gateway over both stairs, statuesque lamps, tiled friezes, flags all round
    site5(K,id_,put,a,z); g=(1.2,1.17,1.11)
    for u in(0,1):
        P=(lambda s,o:(s,a-3+o)) if u==0 else (lambda s,o:(a-3+o,-s)); c='cini' if 'cini' in K.tex else 'siva'
        for q in(-17,17): p=P(q,0); K.lathe('tas',*p,[(4,z),(4,z+4),(2.6,z+6),(2.3,z+30),(4,z+33),(4,z+35)],10,g)
        A,Bq=P(-21,2.4),P(21,-2.4); x0,x1=sorted((A[0],Bq[0])); y0,y1=sorted((A[1],Bq[1])); K.box('tas',x0,y0,x1,y1,z+35,z+45,g,60); K.box('altin',x0-.8,y0-.8,x1+.8,y1+.8,z+45,z+47)
        A,Bq=P(-19,2.8),P(19,2.8); K.wall(c,A,Bq,z+36.4,z+43.8,(1,1,1),30)
        for q in(-17,0,17): p=P(q,0); K.dome(*p,z+47,4.6 if q else 7.4,0,1,n=14)
    for x0,y0,x1,y1 in((-a+22,a+.4,-28,a+.4),(28,a+.4,a,a+.4),(a+.4,a,a+.4,28),(a+.4,-28,a+.4,-a+22)): K.wall('cini' if 'cini' in K.tex else 'siva',(x0,y0),(x1,y1),1,z-1.8,(1,1,1),24)
    for x in(-52,52): banner(K,x,a+2,0,52,RED)
    bed(K,a-26,-30,a-18,30,z); bed(K,30,a-26,58,a-18,z)
SITE=[site0,site1,site2,site2b,site3,site3b,site4,site4b,site5,site5b]
ALL={k:grown(k) for k in ALL}
