# The town wall: old rubble and brick courses on a spreading foot, a walk behind a parapet, towers of several shapes.
import math,random
import kent as C, binalar as B
BR=(.86,.52,.42)
def cannon(K,x,y,z,d,s=1.):
    """A bronze gun on its truck, looking along d, with a heap of shot beside it."""
    ux,uy=d; p=lambda a,b,h:(x+(ux*a-uy*b)*s,y+(uy*a+ux*b)*s,z+h*s); pipe=B.pipe; T=(.86,1.3,1.15)
    pipe(K,'bakir',p(-9,0,6.4),p(4,0,7.6),3.1,T,2.7,12); pipe(K,'bakir',p(4,0,7.6),p(16,0,8.8),2.6,T,2.1,12); pipe(K,'bakir',p(14.6,0,8.6),p(16.4,0,8.8),2.9,T,2.9,12); pipe(K,'cam',p(16.4,0,8.8),p(16.7,0,8.8),1.7); pipe(K,'bakir',p(-11,0,6.2),p(-9,0,6.4),1.2,T,2.6,8)
    for b in(-3.2,3.2): pipe(K,'ahsap',p(-9,b,3.6),p(5,b,5.2),1.5,(1.2,.75,.5),1.7,6); [pipe(K,'ahsap',p(a,b*1.25,2.3),p(a,b*1.75,2.3),2.4,(.8,.55,.4),None,12) for a in(-6,3)]
    for a,b,h in((-6,9,1.6),(-9.4,9,1.6),(-7.7,12,1.6),(-7.7,10,4.2)): q=p(a,b,h); K.lathe('demir',q[0],q[1],[(1.8*s*math.sin(k*math.pi/6),q[2]-1.8*s*math.cos(k*math.pi/6)) for k in range(7)],8)
def ditch(K,c,tree):
    """Before there is a wall: a dry moat, its earth thrown up on the town side with a row of stakes."""
    R=random.Random(c['id']*7); g=[]; P=[C.unwarp(*C.gnd(*p)) for p in c['p']]
    for (a,b),(e,d) in zip(P,P[1:]):
        k=max(1,round(math.hypot(e-a,d-b)/15)); g+=[(a+(e-a)*i/k,b+(d-b)*i/k) for i in range(k)]
    g.append(P[-1]); m=len(g); T=[]
    for i in range(m):
        a,b=g[max(0,i-1)],g[min(m-1,i+1)]; L=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; T.append(((b[0]-a[0])/L,(b[1]-a[1])/L))
    mid,t=g[m//2],T[m//2]; s=1 if -t[1]*mid[0]+t[0]*mid[1]>0 else -1
    at=lambda i,o:(g[i][0]-T[i][1]*s*o,g[i][1]+T[i][0]*s*o)
    # across the line, from the fields (+) to the town (-): bank, floor in shadow, rampart
    sec=[(27,.1,(1.1,1.0,.8)),(20,4.6,(1.05,.95,.76)),(14,3.6,(.78,.68,.52)),(9,.5,(.46,.40,.31)),(-3,.5,(.40,.36,.29)),(-8,6.,(.80,.70,.54)),(-14,12.5,(1.12,1.0,.8)),(-19,12.,(1.12,1.02,.8)),(-31,.1,(1.0,.98,.7))]
    J=[[(o+R.uniform(-1.6,1.6),max(.1,z+(R.uniform(-1.,1.) if z>1 else 0))) for o,z,_ in sec] for _ in range(m)]
    J[0]=J[-1]=[(o,z) for o,z,_ in sec]
    for i in range(m-1):
        for q in range(len(sec)-1):
            a,b,e,d=(*at(i,J[i][q][0]),J[i][q][1]),(*at(i+1,J[i+1][q][0]),J[i+1][q][1]),(*at(i+1,J[i+1][q+1][0]),J[i+1][q+1][1]),(*at(i,J[i][q+1][0]),J[i][q+1][1]); k=[a,b,e,d]
            if sum(k[j][0]*k[(j+1)%4][1]-k[(j+1)%4][0]*k[j][1] for j in range(4))>0: k=k[::-1]
            w=R.uniform(.92,1.06); K.f('toprak',k,[(p[0]/70,p[1]/70) for p in k],tuple(c_*w*f_ for f_,c_ in zip((.86,.88,.90),sec[q+(sec[q+1][1]<sec[q][1])][2])))
        for f in(.25,.75):                                        # stakes along the crest
            if R.random()<.08: continue
            a,b=at(i,-16.5),at(min(i+1,m-1),-16.5); x,y=a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f; h=R.uniform(21,25); K.lathe('ahsap',x,y,[(1.5,9),(1.4,h),(0,h+4)],6,(1.35,1.,.68))
        a,b=at(i,-15.2),at(i+1,-15.2); B.pipe(K,'ahsap',(*a,18.5),(*b,18.5),.8,(1.2,.88,.58),None,6)
        if R.random()<.10: tree('cinar',*at(i,R.uniform(26,36)),R.uniform(.14,.28))
def citywall(K,c,n,new,tree):
    R=random.Random(c['id']*7); st=(n>=c['ka'])+(n>=c['kb']); K.lvl=new(c['id'],c['ka'],c['kb']); H=(22,34,54)[st]; TW=(22,58,74)[st]; OUT=(0,9,11)[st]   # wide enough for men to fight on; most of it was gained from the fields
    g=[]                                                          # the line of the wall, smoothed and cut into short lengths
    P=[C.unwarp(*C.gnd(*p)) for p in c['p']]
    for (a,b),(e,d) in zip(P,P[1:]):
        k=max(1,round(math.hypot(e-a,d-b)/26)); g+=[(a+(e-a)*i/k,b+(d-b)*i/k) for i in range(k)]
    g.append(P[-1]); m=len(g); T=[]; near=lambda q,e:q and (lambda r,l:(e[0]+(r[0]-e[0])*26/l,e[1]+(r[1]-e[1])*26/l))(C.unwarp(*C.gnd(*q)),math.dist(C.unwarp(*C.gnd(*q)),e) or 1); before,after=near(c.get('before'),P[0]),near(c.get('after'),P[-1])
    for i in range(m):
        a,b=g[i-1] if i else before or g[0],g[i+1] if i<m-1 else after or g[-1]; L=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; T.append(((b[0]-a[0])/L,(b[1]-a[1])/L))
    mid=g[m//2]; t=T[m//2]; s=1 if -t[1]*mid[0]+t[0]*mid[1]>0 else -1    # s: which side looks out to the fields
    N=[(-t[1]*s,t[0]*s) for t in T]; at=lambda i,o:(g[i][0]+N[i][0]*(o+OUT),g[i][1]+N[i][1]*(o+OUT))
    tone=[R.uniform(.80,.97) for _ in range(m)]; tone=[(tone[max(0,i-1)]+tone[i]+tone[min(m-1,i+1)])/3 for i in range(m)]
    hs=[H+(R.uniform(-2,2) if st==0 else R.uniform(-.8,.8)) for _ in range(m)]
    off=0; Lh=TW/2
    def skin(i,o0,o1,z0a,z0b,z1a,z1b,mat,tint,sc=58.):
        """One length of the face between offsets o0 (below) and o1 (above); the sign of the offset is its side."""
        nonlocal off
        p,q=at(i,o0),at(i+1,o0); r,w=at(i+1,o1),at(i,o1); L=math.hypot(q[0]-p[0],q[1]-p[1])
        k=[(*p,z0a),(*q,z0b),(*r,z1b),(*w,z1a)]; uv=[(off/sc,z0a/sc),((off+L)/sc,z0b/sc),((off+L)/sc,z1b/sc),(off/sc,z1a/sc)]
        if (o0>0)!=(s>0): k,uv=k[::-1],uv[::-1]
        K.f(mat,k,uv,tint)
    def flat(i,o0,o1,za,zb,mat,tint,sc=50.):
        k=[(*at(i,o0),za),(*at(i+1,o0),zb),(*at(i+1,o1),zb),(*at(i,o1),za)]
        if s<0: k=k[::-1]
        ar=sum(k[j][0]*k[(j+1)%4][1]-k[(j+1)%4][0]*k[j][1] for j in range(4))
        if ar>0: k=k[::-1]
        K.f(mat,k,[(p[0]/sc,p[1]/sc) for p in k],tint)
    foot=(5,11,13)[st]
    for i in range(m-1):
        q=tone[i]; W=(q*1.0,q*.94,q*.83); ha,hb=hs[i],hs[i+1]
        for sd in(1,-1):
            skin(i,sd*(Lh+foot*.55),sd*Lh,0,0,foot*1.4,foot*1.4,'moloz',(q*.82,q*.79,q*.68),46.)     # damp, mossy foot
            z=foot*1.4
            if st:
                step=(14 if st==1 else 13)+0
                while z<H-9:
                    top=min(H-6,z+step); skin(i,sd*Lh,sd*Lh,z,z,top,top,'moloz',W,46.); z=top
                    if z<H-9: skin(i,sd*(Lh+.35),sd*(Lh+.35),z,z,z+2.8,z+2.8,'moloz',tuple(b*q*1.12 for b in BR),26.); z+=2.8
                skin(i,sd*Lh,sd*Lh,z,z,ha,hb,'moloz',W,46.); skin(i,sd*(Lh+1),sd*(Lh+1),H-3,H-3,H-1,H-1,'tas',(q*.95,q*.89,q*.78),40.); flat(i,sd*Lh,sd*(Lh+1),H-1,H-1,'tas',(q,q*.95,q*.85))
            else: skin(i,sd*Lh,sd*Lh,z,z,ha,hb,'moloz',W,46.)
        flat(i,-Lh,Lh,ha,hb,'kayrak' if st else 'moloz',(q*.80,q*.75,q*.66))
        if st and i%3==0 and 0<i<m-2:                              # buttresses on the side of the fields
            (px_,py_),(dx,dy),(nx,ny)=at(i,Lh),T[i],N[i]; zt=ha-13; o_=8 if st==2 else 6; F_=lambda a,b,z:(px_+dx*a+nx*b,py_+dy*a+ny*b,z); w_=5.5; Q=[[F_(-w_,o_+3,0),F_(w_,o_+3,0),F_(w_,o_*.7,zt),F_(-w_,o_*.7,zt)],[F_(-w_,0,0),F_(-w_,o_+3,0),F_(-w_,o_*.7,zt),F_(-w_,0,zt)],[F_(w_,o_+3,0),F_(w_,0,0),F_(w_,0,zt),F_(w_,o_*.7,zt)]]; top_=[F_(-w_,o_*.7,zt),F_(w_,o_*.7,zt),F_(w_,0,zt+7),F_(-w_,0,zt+7)]
            for k_,uv_ in[(k_,[(0,0),(.25,0),(.25,zt/46),(0,zt/46)]) for k_ in Q]+[(top_,[(0,0),(.25,0),(.25,.2),(0,.2)])]: K.f('moloz',k_ if (s>0)==(k_ is top_) else k_[::-1],uv_,W)
        if st and R.random()<.34:                                   # what the garrison keeps on the walk
            e0=at(i,-Lh+7.5); c_=R.random()
            if c_<.4: K.lathe('ahsap',e0[0],e0[1],[(2.5,ha+.3),(3.2,ha+4),(2.5,ha+7.6),(0,ha+7.6)],10,(1.0,.66,.4))
            elif c_<.75: [K.lathe('demir',e0[0]+a_,e0[1]+b_,[(0,ha+z_-2),(1.5,ha+z_-1.4),(2,ha+z_),(1.4,ha+z_+1.5),(0,ha+z_+2)],8) for a_,b_,z_ in((-2.1,-1.6,2),(2.1,-1.6,2),(0,2,2),(0,-.3,5.2))]
            else: K.box('ahsap',e0[0]-3.4,e0[1]-2.6,e0[0]+3.4,e0[1]+2.6,ha+.3,ha+5.4,(1.25,.85,.52),20)
        if st:
            # the parapet to the fields with its teeth; a low kerb on the town side
            for sd,h,th in((1,5.2,4.6),(-1,4.4,3.4)):
                skin(i,sd*(Lh+.2),sd*(Lh+.2),ha,hb,ha+h,hb+h,'moloz',W,46.); o=sd*(Lh-th); a_,b_=at(i,o),at(i+1,o); k=[(*a_,ha),(*b_,hb),(*b_,hb+h),(*a_,ha+h)]; k=k if (sd>0)!=(s>0) else k[::-1]; K.f('moloz',k,[(0,0),(.5,0),(.5,.1),(0,.1)],W); flat(i,o,sd*(Lh+.2),ha+h,hb+h,'tas',(q,q*.95,q*.85),40.)
            L=math.hypot(g[i+1][0]-g[i][0],g[i+1][1]-g[i][1]); k=max(1,round(L/15.5))
            gun=st==2 and i%5==2 and i not in(0,m-2)
            if gun: a_=at(i,Lh-17.6); b_=at(i+1,Lh-17.6); cannon(K,(a_[0]+b_[0])/2,(a_[1]+b_[1])/2,ha+.3,N[i],1.42)
            for j in range(k):
                if gun and k>1 and abs((j+.5)/k-.5)<.3: continue      # an opening for the gun
                if R.random()<(.13 if st==1 else .05): continue    # a tooth lost to the years
                f=(j+.5)/k; cx,cy=[at(i,Lh-2.2)[e]*(1-f)+at(i+1,Lh-2.2)[e]*f for e in(0,1)]; dx,dy=T[i]; nx,ny=N[i]; w,d=4.3,2.2; h=ha+5.2; e_=R.uniform(6.4,7.8)
                p=[(cx-dx*w-nx*d,cy-dy*w-ny*d),(cx+dx*w-nx*d,cy+dy*w-ny*d),(cx+dx*w+nx*d,cy+dy*w+ny*d),(cx-dx*w+nx*d,cy-dy*w+ny*d)]
                if s<0: p=p[::-1]
                for r in range(4): K.f('moloz',[(*p[(r+1)%4],h),(*p[r],h),(*p[r],h+e_),(*p[(r+1)%4],h+e_)],[(0,0),(.13,0),(.13,.13),(0,.13)],W); K.f('tas',[(*p[(r+1)%4],h+e_),(*p[r],h+e_),(cx,cy,h+e_+3.2)],[(0,0),(.1,0),(.05,.05)],(q*1.05,q,q*.9))
            if i%4==2:                                             # slits for the archers
                f=at(i,Lh+.5); dx,dy=T[i]; u=(f[0]+dx*13,f[1]+dy*13); k=[(u[0]-dx,u[1]-dy),(u[0]+dx,u[1]+dy)]; k=k if s>0 else k[::-1]; K.window(k[1],k[0],H*.5,H*.5+8,.4,frame=None); K.window(k[0],k[1],H*.5,H*.5+8,.4,frame=None)
        off+=math.hypot(g[i+1][0]-g[i][0],g[i+1][1]-g[i][1])
    # what gathers at the foot of an old wall: brush, ivy, a fallen stone
    for i in range(1,m-1):
        for sd in(1,-1):
            if R.random()<(.55 if sd>0 else .2): tree('cinar',*at(i,sd*(Lh+foot*.55+R.uniform(1,9))),R.uniform(.16,.34))
            if R.random()<.35: x,y=at(i,sd*(Lh+foot*.6+R.uniform(1,12))); r=R.uniform(1.5,4); K.lathe('moloz',x,y,[(r*1.2,-1),(r,r*.5),(0,r*1.1)],R.randint(5,7),(.78,.74,.64),sc=30)
    if not st: return
    ends=([0] if abs(c['p'][0][0])>90 or c['p'][0][1]>0 else [])+([m-1] if abs(c['p'][-1][0])<120 and c['p'][-1][1]>0 else [])
    for i in ends+[m//2]: tower(K,at(i,0),T[i],N[i],s,st,H,R,main=i!=m//2,tree=tree)
def tower(K,at,t,nn,s,st,H,R,main,tree):
    """Square, eight-sided or round, standing out towards the fields."""
    kind=R.choice((0,0,1,2)) if main else R.choice((0,1)); r=((0,38,49) if main else (0,34,43))[st]; h=H+((0,18,28) if main else (0,8,13))[st]; q=R.uniform(.86,.98); W=(q,q*.94,q*.83); D=(q*1.02,q*.96,q*.86)
    x,y=at[0]+nn[0]*r*.22,at[1]+nn[1]*r*.22; w0=K.warp; ca,sa=t; f=lambda a,b:(x+a*ca-b*sa,y+a*sa+b*ca); K.warp=(lambda a,b:w0(*f(a,b))) if w0 else f
    if kind==0:
        def ring(k,z0,z1,mat,tint,sc): K.box(mat,-k,-k,k,k,z0,z1,tint,sc,off=.3)
    else:
        nn_=8 if kind==1 else 20
        def ring(k,z0,z1,mat,tint,sc): K.lathe(mat,0,0,[(k*1.07,z0),(k*1.07,z1)],nn_,tint,rep=2*math.pi*k/sc,sc=sc)
    for i in range(3): ring(r+4-i*1.3,i*4,i*4+4.2,'moloz',(q*.82,q*.79,q*.68),46.)
    z=12
    while z<h-8:
        e=min(h-6,z+13); ring(r,z,e,'moloz',W,46.); z=e
        if z<h-8: ring(r+.4,z,z+2.8,'moloz',tuple(b*q*1.12 for b in BR),26.); z+=2.8
    ring(r,z,h,'moloz',W,46.); ring(r+1.8,h-5,h-2.6,'tas',D,40.)
    if kind==0:
        K.f('kayrak',[(-r,r,h+.4),(r,r,h+.4),(r,-r,h+.4),(-r,-r,h+.4)],[(0,0),(.7,0),(.7,.7),(0,.7)],D)
        k=max(3,round(2*r/13)); C_=[(-r+2*r*(i+.5)/k,o) for i in range(k) for o in(r-1.6,-r+1.6)]+[(o,-r+2*r*(i+.5)/k) for i in range(k) for o in(r-1.6,-r+1.6)]
        for a,b in C_: hx,hy=(3,1.6) if abs(b)>=abs(a) else (1.6,3); K.box('moloz',a-hx,b-hy,a+hx,b+hy,h,h+8,W,46.); K.lathe('tas',a,b,[(3,h+8),(0,h+10.5)],4,D)
        for sg in(1,-1): K.window((-2,sg*r),(2,sg*r),h*.55,h*.55+9,.5*1,'cam',None) if sg>0 else K.window((2,-r),(-2,-r),h*.55,h*.55+9,.5,'cam',None); K.window((sg*r,2*sg),(sg*r,-2*sg),h*.7,h*.7+9,.5,'cam',None)
    else:
        K.lathe('kayrak',0,0,[(r*1.07,h),(0,h)],nn_,D); N=max(8,round(6.283*r/12.5))
        for i in range(N):
            a=2*math.pi*(i+.5)/N; u,v=(r*1.07-1.7)*math.cos(a),(r*1.07-1.7)*math.sin(a); K.lathe('moloz',u,v,[(3.6,h),(3.4,h+8),(0,h+10.5)],4,W,sc=46)
        for i in range(8): a=2*math.pi*(i+.5)/8 if kind==1 else 2*math.pi*i/8; e=r*1.07*(math.cos(math.pi/8) if kind==1 else 1); c_=(e*math.cos(a),e*math.sin(a)); d=(math.sin(a)*1.6,-math.cos(a)*1.6); K.window((c_[0]+d[0],c_[1]+d[1]),(c_[0]-d[0],c_[1]-d[1]),h*.55,h*.55+9,.6,'cam',None)
    if st==2 and main: [cannon(K,a,0,h+.6,(0,1) if (-sa*nn[0]+ca*nn[1])>0 else (0,-1),1.55) for a in(-14,14)]
    K.warp=w0
    for _ in range(4): a=R.uniform(0,6.28); tree('cinar',x+(r+7)*math.cos(a)*1.2,y+(r+7)*math.sin(a)*1.2,R.uniform(.18,.36))
