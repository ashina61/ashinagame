# The plan of the 3D town: streets, blocks, parcels, houses.  -> r/kent.json, r/kent.png (a map to look at)
# Ground units u,v (one unit = one game unit); on the screen x=(u-v)/r2, y=(u+v)/r2*K.
import math,random,json,sys,os
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
import eski as E
K=.58; Q2=math.sqrt(2)
def warp(u,v):
    """No street of an old town is dead straight."""
    return u+3.5*math.sin(v/150+.7)+2.5*math.sin(u/260+v/330),v+3.5*math.sin(u/165+2.1)+2.5*math.sin(v/240-u/300+1)
def unwarp(u,v):
    a,b=u,v
    for _ in range(6): x,y=warp(a,b); a+=u-x; b+=v-y
    return a,b
def scr(u,v): return ((u-v)/Q2,(u+v)/Q2*K)
def gnd(x,y): return ((x+y/K)/Q2,(y/K-x)/Q2)
OUT=E.WALL_N[1]+E.WALL_E[1]+E.TOWN_S[1][:]+E.TOWN_S[0][::-1]+E.WALL_E[0][::-1]+E.WALL_N[0][::-1]
def depth(x,y):
    """How far inside the town wall (screen units, y stretched to the ground); negative outside."""
    ins=False; best=1e9; n=len(OUT)
    for i in range(n):
        (a,b),(c,d)=OUT[i],OUT[(i+1)%n]
        if (b>y)!=(d>y) and x<(c-a)*(y-b)/(d-b)+a: ins=not ins
        dx,dy=c-a,(d-b)/K; px,py=x-a,(y-b)/K; L=dx*dx+dy*dy or 1; t=max(0,min(1,(px*dx+py*dy)/L)); best=min(best,math.hypot(px-t*dx,py-t*dy))
    return best if ins else -best
def line(x,y):
    """How far from the middle of the wall, on the ground."""
    best=1e9
    for w in E.WALL_N+E.WALL_E+E.WALL_S:
        for (a,b),(c,d) in zip(w,w[1:]): dx,dy=c-a,(d-b)/K; px,py=x-a,(y-b)/K; t=max(0,min(1,(px*dx+py*dy)/(dx*dx+dy*dy or 1))); best=min(best,math.hypot(px-t*dx,py-t*dy))
    return best
def under_wall(u,v):
    """So close behind the northern wall that a roof would cover its foot."""
    x,y=scr(u,v); return y<-560 and depth(x,y)<92
P_,B_,ST_=196,206,40                               # building site, block of houses, street
T=B_+ST_; O=E.DIVAN[1]/K/Q2-B_-ST_/2
at=lambda i:O+i*T
RANGE=range(-9,11)
def course(c):
    """The line of one length of the wall cut into short pieces: on the ground, and the same points in the picture."""
    g=[]; q=[]; P=[unwarp(*gnd(*p)) for p in c['p']]
    for (a,b),(e,d),(x,y),(z,w) in zip(P,P[1:],c['p'],c['p'][1:]):
        k=max(1,round(math.hypot(e-a,d-b)/26)); g+=[(a+(e-a)*i/k,b+(d-b)*i/k) for i in range(k)]; q+=[(x+(z-x)*i/k,y+(w-y)*i/k) for i in range(k)]
    return g+[P[-1]],q+[tuple(c['p'][-1])]
def stairs(c):
    """The piece of this length with the head of the stairs on the town side (they go down along the wall behind it), None at the water."""
    return None if c['p'][-1][1]>1000 or c['p'][0][1]>1000 else len(course(c)[0])//2+2
def stair_ends(c,H=54):
    """Head and foot of the stairs on the middle line of the wall, in the picture."""
    i=stairs(c)
    if i is None: return None
    g,q=course(c); at=lambda d:next(((q[k][0]+(q[k+1][0]-q[k][0])*(d-a)/l,q[k][1]+(q[k+1][1]-q[k][1])*(d-a)/l) for k,a,l in L if a<=d<=a+l),q[-1]); L=[]; a=0.
    for k in range(i,len(g)-1): l=math.dist(g[k],g[k+1]); L.append((k,a,l)); a+=l
    return at(13),at(26+H)
# The town is seen at seven moments; between two of them a few blocks change with every level of the Divan.
# Blocks with an open square on their near side, houses only along the two far ones: here stand the guard posts and batteries
# that the ruler builds inside the wall, one place each, in the order of data/akin.json "sites".
OPEN=[(-2,1),(4,1),(-3,-2),(3,4),(-2,-1),(-1,-2),(0,-3),(5,4),(1,6),(6,3),(3,6),(-4,1),(1,-4),(0,5),(-1,-6),(0,-5),(-1,4),(-5,-2)]; DEEP=54
def square_of(q):
    """The open square of such a block, on the ground, and where the foot of a tower stands in the picture."""
    u,v=at(q[0]),at(q[1]); r=(u+DEEP,v+DEEP,u+B_,v+B_); return r,scr(*warp((r[0]+r[2])/2+4,(r[1]+r[3])/2+4))
SPAN=[(1,1),(2,4),(5,8),(9,12),(13,16),(17,20),(21,24)]
def make():
    """One even net of streets. The square takes four blocks; every second block both ways is a building site."""
    D=(O,O,O+2*B_+ST_,O+2*B_+ST_); cells={}; sites=[]
    for i in RANGE:
        for j in RANGE:
            if i in(0,1) and j in(0,1): continue
            r=(at(i),at(j),at(i)+B_,at(j)+B_); m=scr((r[0]+r[2])/2,(r[1]+r[3])/2); c=[depth(*scr(r[a],r[b])) for a in(0,2) for b in(1,3)]
            if max(c+[depth(*m)])<16: continue
            cells[i,j]=dict(r=r,m=m)
            if i%2==0 and j%2==0 and min(c+[depth(*m)])>16 and m[1]>E.GATE[1]+120: sites.append((i,j))
    sites.sort(key=lambda q:math.hypot(cells[q]['m'][0],(cells[q]['m'][1]-E.DIVAN[1])*1.3)); print('possible sites',len(sites)); return D,cells,sites[:19]      # the last one opens with a study (slot_25)
if __name__=='__main__':
    D,C,S=make(); R=random.Random(5); near=lambda m:math.hypot(m[0],(m[1]+150)*.8); H=[]; YARD=[]; EV={}; WALL=[]
    ids={q:n for n,q in enumerate(C)}; order=sorted(C,key=lambda q:near(C[q]['m'])+R.uniform(-130,130))
    for n,q in enumerate(order):                                  # when a block gets its first houses, and when its lanes are paved
        f=(n+.5)/len(order); kb=1+sum(f>x for x in(.10,.27,.50,.76)); C[q].update(id=ids[q],kb=kb,kp=min(6,kb+2),rank=n)
    ev=lambda i,m,k:EV.setdefault(k,{}).setdefault(i,m)
    def row(c,side,dep):
        """Houses shoulder to shoulder along one side of a block, fronts on the street."""
        u0,v0,u1,v1=c['r']; a0,a1=(u0,u1) if side in'NS' else (v0+dep,v1-dep); a=a0; o=[]
        while a1-a>26:
            f=R.uniform(38,60); f=a1-a if a1-a-f<30 else f; de=dep+R.uniform(-5,3); m=a+f/2
            q={'N':(m,v0+de/2,f,de),'S':(m,v1-de/2,f,de),'W':(u0+de/2,m,de,f),'E':(u1-de/2,m,de,f)}[side]; a+=f
            if min(depth(*scr(q[0]+i*q[2]/2,q[1]+j*q[3]/2)) for i in(-1,1) for j in(-1,1))<26 or R.random()<.05: continue
            o.append(dict(u=round(q[0],1),v=round(q[1],1),w=round(q[2],1),d=round(q[3],1),n=1+(R.random()<.78)+(R.random()<.13),side=side,b=c['id'],k=R.randrange(10**6)))
        return o
    mosq=[]
    for q in order:
        c=C[q]; x,y=c['m']; kb=c['kb']
        if q in S: ev(c['id'],c['m'],c['kp']); continue
        if depth(x,y)>130 and all(math.hypot(x-a,(y-b)*1.5)>640 for a,b in mosq) and len(mosq)<5 and c['rank']>3:
            mosq.append((x,y)); YARD.append(dict(r=[round(z,1) for z in c['r']],ks=kb+1,b=c['id'],k=R.randrange(10**6),mosque=1 if y<-800 else 2)); c['mosque']=1; ev(c['id'],c['m'],kb+1); ev(c['id'],c['m'],c['kp']); continue
        dep=R.uniform(48,56); hs=[h for s in 'NSWE' for h in row(c,s,dep)]; R.shuffle(hs)
        for i,h in enumerate(hs):
            f=(i+.5)/len(hs); h['ks']=min(6,kb+(f>.34)+(f>.70)); h['ks']=0 if c['rank']<4 and i<2 else h['ks']; h['ku']=min(6,max(h['ks'],1)+2) if h['n']>1 else h['ks']
            for k in(h['ks'],h['ku']): ev(c['id'],c['m'],k)
        if q in OPEN: H+=[h for h in hs if h['side'] in 'NW']; YARD.append(dict(r=[round(z,1) for z in square_of(q)[0]],ks=kb,b=c['id'],k=R.randrange(10**6),open=1)); ev(c['id'],c['m'],min(6,kb+1)); ev(c['id'],c['m'],c['kp']); ev(c['id'],c['m'],kb); continue
        H+=hs; u0,v0,u1,v1=c['r']; YARD.append(dict(r=[round(z,1) for z in(u0+dep,v0+dep,u1-dep,v1-dep)],ks=min(6,kb+1),b=c['id'],k=R.randrange(10**6))); ev(c['id'],c['m'],min(6,kb+1)); ev(c['id'],c['m'],c['kp']); ev(c['id'],c['m'],kb)
    # the wall, stretch by stretch: low rubble at first, then battlements, at last its full height
    for w,W_ in enumerate(E.WALL_N+E.WALL_E+E.WALL_S):
        for i in range(0,len(W_)-1,10):                             # the arms to the sea: one length down to the gate of the quay road, one to the water
            p=W_[i:i+11]
            if len(p)<3: continue
            c=dict(p=[[round(x,1),round(y,1)] for x,y in p],id=2000+len(WALL),ka=R.randint(1,3),kb=R.randint(4,6)); m=p[len(p)//2]; ev(c['id'],m,c['ka']); ev(c['id'],m,c['kb']); WALL.append(c)
    # stores and coffee houses of the harbour, straight along the quay between the harbour sites
    HARB=[]
    for i,(x,ks) in enumerate(((-302,2),(302,3),(-880,4),(880,5))): HARB.append(dict(x=x,y=905,ks=ks,ku=min(6,ks+2),id=900+i,k=R.randrange(10**6))); ev(900+i,(x,905),ks); ev(900+i,(x,905),min(6,ks+2))
    # inside one stage a thing in front is never younger than the one behind it
    LV={}
    for k,g in EV.items():
        a,b=SPAN[k]; done=[]; g=dict(g)
        while len(done)<len(g):
            ok=[i for i in g if i not in done and all(j in done for j in g if j!=i and abs(g[j][0]-g[i][0])<290 and 5<g[j][1]-g[i][1]<240)]; done.append(R.choice(ok) if ok else next(i for i in g if i not in done))
        LV[k]={i:a+n*(b-a+1)//len(done) for n,i in enumerate(done)}
    # whoever stands in front of a building site or the square stays low, and the view stays open
    mid=lambda q:((C[q]['r'][0]+C[q]['r'][2])/2,(C[q]['r'][1]+C[q]['r'][3])/2)
    for h in H:
        for u,v,a in [(*mid(q),P_/2) for q in S]+[((D[0]+D[2])/2,)*2+((D[2]-D[0])/2,)]:
            du,dv=h['u']-h['w']/2-(u+a),h['v']-h['d']/2-(v+a)
            if (-10<du<75 and abs(h['v']-v)<a+40) or (-10<dv<75 and abs(h['u']-u)<a+40): h['n']=1
    # lanes: every stretch belongs to the neighbour that is paved first
    LANE=[]; INF=dict(kp=9,kb=9,id=-1); at_=lambda i,j:dict(kp=1,kb=0,id=9000) if i in(0,1) and j in(0,1) else C.get((i,j),INF)
    def lane(r,cs):
        c=min(cs,key=lambda c:c['kp']); d=min(cs,key=lambda c:c['kb'])
        if c['id']>=0 : LANE.append(dict(r=[round(z,1) for z in r],kp=c['kp'],id=c['id'],kb=d['kb'],ib=d['id']))
    for i in range(-9,12):
        for j in range(-9,12):
            x,y=at(i),at(j)
            if not(i==1 and j in(0,1)): lane((x-ST_,y,x,y+B_),[at_(i-1,j),at_(i,j)])
            if not(j==1 and i in(0,1)): lane((x,y-ST_,x+B_,y),[at_(i,j-1),at_(i,j)])
            if not(i==1 and j==1): lane((x-ST_,y-ST_,x,y),[at_(i-1,j-1),at_(i,j-1),at_(i-1,j),at_(i,j)])
    LV.setdefault(1,{})[9000]=2
    PC=[]
    for q in S: u,v=mid(q); x,y=scr(*warp(u,v)); PC.append(dict(u=u,v=v,x=round(x),y=round(y),kp=C[q]['kp'],id=C[q]['id']))
    cells=[dict(r=[round(z,1) for z in c['r']],id=c['id'],kb=c['kb'],site=q in S) for q,c in C.items()]
    DM=scr(*warp((D[0]+D[2])/2,(D[1]+D[3])/2))
    json.dump(dict(square=D,divan=[round(DM[0]),round(DM[1])],cells=cells,lanes=LANE,parcels=PC,coast=[dict(x=round(x),y=round(y)) for x,y in E.COAST.values()],houses=H,yards=YARD,wall=WALL,harbour=HARB,lv={str(k):v for k,v in LV.items()}),open('r/kent.json','w'))
    print('cells',len(C),'houses',len(H),'mosques',len(mosq),'new houses per stage',[sum(h['ks']==k for h in H) for k in range(7)],'first upgrade',[sum(h['ku']==k!=h['ks'] for h in H) for k in range(7)])
    print('sites of the towers',[[round(z) for z in square_of(q)[1]] for q in OPEN]); print('things per level',[(k,len(g)) for k,g in sorted(LV.items())]); print([(p['x'],p['y']) for p in PC],DM)
