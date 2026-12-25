# Bodies and clothes: smooth lofts and tubes instead of cans and boxes. man() dresses a man, a woman or a child;
# POSE tells how he moves: gait = (phase 0..1, 'yuru' walk | 'kac' run for his life). horse() for the riders.
import math,random
from mathutils import Vector
from kit import *
SKIN=(1.18,.80,.58); BLK=(.085,.07,.06); GREY=(.72,.70,.67); WHITE=(1.5,1.46,1.36); LEA=(.40,.22,.13); GOLDEN=(1.35,.95,.34)
POSE=dict(gait=None,mute=0.)
mul=lambda t,k:tuple(c*k for c in t)
def loft(K,m,R,t,n=30,tf=None,skip=None,axis='z'):
    """R = rings from the bottom up: (x,y,z,depth,width[,fold depth,folds,phase]). tf(angle,ring share)->tint or None; skip(angle,j) leaves a hole."""
    P=[]
    for r in R:
        x,y,z,a,b=r[:5]; am,k,ph=(tuple(r[5:])+(0,9,0))[:3] if len(r)>5 else (0,9,0); q=[]
        for i in range(n+1):
            th=-2*math.pi*i/n; s=1+am*math.sin(k*th+ph)+am*.5*math.sin((k*2+1)*th+ph*2.3); q.append((x+a*s*math.cos(th),y+b*s*math.sin(th),z))
        P.append(q)
    for j in range(len(P)-1):
        for i in range(n):
            th=2*math.pi*(i+.5)/n; th=th if th<math.pi else th-2*math.pi
            if skip and skip(-th,j): continue
            a,b,c,d=P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]; q=[a,b,c,d]
            if R[j+1][3]<1e-3: q=[a,b,c]
            elif R[j][3]<1e-3: q=[a,c,d]
            K.f(m,q,[(p[1]*.02+p[0]*.02,p[2]*.02) for p in q],(tf and tf(-th,j/(len(P)-1))) or t)
def curve(P,R,k=4):
    """A smooth line through the points, with the radius carried along."""
    P=[Vector(p) for p in P]; n=len(P); o=[]; r=[]
    for i in range(n-1):
        a,b,c,d=P[max(0,i-1)],P[i],P[i+1],P[min(n-1,i+2)]
        for s in range(k): u=s/k; o.append(.5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3)); r.append(R[i]+(R[i+1]-R[i])*(u*u*(3-2*u)))
    return o+[P[-1]],r+[R[-1]]
def tube(K,m,P,R,t,n=12,flat=1.,side=(0,1,0),k=4,wr=0.,tf=None,ends=1):
    """A limb: `side` is the direction in which it keeps its full width, across it is flattened; wr wrinkles the cloth."""
    P,R=curve(P,R,k); s0=Vector(side); rings=[]
    if ends:                                                     # round caps
        d0,d1=(P[0]-P[1]).normalized(),(P[-1]-P[-2]).normalized(); P=[P[0]+d0*R[0]*.55*min(1,flat+.3),P[0]+d0*R[0]*.33*min(1,flat+.3)]+P+[P[-1]+d1*R[-1]*.33*min(1,flat+.3),P[-1]+d1*R[-1]*.55*min(1,flat+.3)]; R=[0.001,R[0]*.72]+R+[R[-1]*.72,.001]
    L=len(P)
    for i,(p,r) in enumerate(zip(P,R)):
        d=(P[min(L-1,i+1)]-P[max(0,i-1)]).normalized(); u=(s0-d*s0.dot(d)); u=u.normalized() if u.length>.05 else d.cross(Vector((1,0,0))).normalized(); v=d.cross(u); q=[]
        for j in range(n+1):
            a=-2*math.pi*j/n; w=r*(1+wr*math.sin(i*2.1+2*math.cos(a))); q.append(tuple(p+u*(w*math.cos(a))+v*(w*flat*math.sin(a))))
        rings.append(q)
    for i in range(L-1):
        for j in range(n): a,b,c,d=rings[i][j],rings[i][j+1],rings[i+1][j+1],rings[i+1][j]; K.f(m,[a,b,c,d] if 0<i<L-2 else ([a,c,d] if i==0 else [a,b,c]),None,(tf and tf(i/(L-1),j/n)) or t)
def ball(K,x,y,z,r,t,flat=1.,m='bez',n=18): K.lathe(m,x,y,[(r*math.sin(a),z-r*flat*math.cos(a)) for a in [k*math.pi/10 for k in range(11)]],n,t)
def knee(h,a,l1,l2,fwd=Vector((1,0,0))):
    """Where the joint of two bones lies that reach from h to a, bent towards fwd."""
    d=a-h; L=min(d.length,(l1+l2)*.995); e=d.normalized(); x=(l1*l1-l2*l2+L*L)/(2*L); y=math.sqrt(max(.0,l1*l1-x*x)); f=(fwd-e*fwd.dot(e)).normalized(); return h+e*x+f*y,h+e*L
def stride(p,kind):
    """Ankle of one leg at the moment p of its step: x, lift, pitch of the foot."""
    S,up=(6.0,4.6) if kind=='yuru' else (9.5,10.)
    if p<.5: u=p/.5; return S*(1-2*u),0.,(-.25*max(0,1-u*5)+.45*max(0,u*4-3))
    u=(p-.5)/.5; return -S*math.cos(math.pi*u),up*math.sin(math.pi*u)*(1 if kind=='yuru' else (1.25-.5*u)),.7*(1-u)**1.5-.3*u
def shoe(K,a,pitch,t,s=1.,out=0.,tall=0.,m='deri',shin=None):
    c,q=math.cos(pitch),math.sin(pitch); f=lambda x,z:(a[0]+(x*c+z*q)*s,a[1]+out*x*s,a[2]+(z*c-x*q)*s); tube(K,m,[f(-1.3,-.75),f(.6,-.55),f(2.6,-.85),f(4.1,-.7),f(4.9,.1)],[1.0*s,1.35*s,1.25*s,.9*s,.3*s],t,10,.8)
    if tall and shin is not None: d=(shin-Vector(a)); tube(K,m,[tuple(Vector(a)+d*w) for w in(-.02,.25,.6,tall)],[1.35*s,1.55*s,2.05*s,2.2*s],t,12,wr=.02)
def turban(K,x,z,r,cap,cloth,n=5,big=1.):
    loft(K,'bez',[(x,0,z,r*.9,r*.85),(x,0,z+2.8*big,r*.98,r*.92),(x-.1,0,z+4.6*big,r*.72,r*.68),(x-.2,0,z+5.6*big,r*.3,r*.28),(x-.2,0,z+5.9*big,0,0)],cap)
    for i in range(n):
        a=(.26,-.24,.17,-.13,.05)[i%5]; b=i*1.3; zz=z+.5+i*.72*big; R=r*(1.02+.10*math.sin(math.pi*(i+.6)/n)); g=cloth and mul(cloth,(1.,.9,.97,.87,.95)[i%5]); P=[(x+R*math.cos(q),R*.94*math.sin(q),zz+R*a*math.cos(q+b)) for q in [2*math.pi*j/14 for j in range(15)]]; tube(K,'bez',P,[.98*big]*15,g,9,.9,(0,0,1),2,.05,None,0)
def head(K,h,hat,beard,woman,x=.45,skin=SKIN):
    q=lambda *r:[(x*h+a*h,0,z*h,b*h,c*h) for a,z,b,c in r]
    tube(K,'ten',[(0,0,30.5*h),(.35*h,0,34.5*h)],[1.75*h,1.6*h],skin,12)
    loft(K,'ten',q((1.2,32.9,0,0),(1.15,33.2,.95,.95),(.75,34.3,1.95,1.55),(.45,35.6,2.35,1.95),(.2,37.2,2.55,2.12),(0,38.9,2.5,2.1),(-.1,40.4,1.95,1.7),(-.1,41.4,0,0)),skin,22)
    tube(K,'ten',[(x*h+2.55*h,0,37.7*h),(x*h+3.1*h,0,36.7*h),(x*h+3.15*h,0,36.2*h)],[.28*h,.42*h,.48*h],skin,8)
    for s in(-1,1):
        ball(K,(x+2.28)*h,s*1.0*h,37.3*h,.32*h,(.09,.06,.05),.8); tube(K,'bez',[((x+2.62)*h,s*.35*h,38.15*h),((x+2.5)*h,s*1.0*h,38.4*h),((x+1.95)*h,s*1.75*h,38.0*h)],[.13*h,.2*h,.1*h],(.20,.13,.10) if beard not in(WHITE,GREY) else GREY,6)
        if hat[0] not in('yasmak','migfer'): ball(K,(x-.1)*h,s*2.15*h,36.9*h,.62*h,skin,1.3,'ten',10)
        if not woman and h>.8: tube(K,'bez',[((x+2.75)*h,s*.1*h,35.75*h),((x+2.5)*h,s*1.0*h,35.45*h),((x+1.9)*h,s*1.9*h,35.75*h),((x+1.6)*h,s*2.3*h,36.3*h)],[.36*h,.46*h,.3*h,.1*h],beard or BLK,7)
    if woman or h<=.8: tube(K,'bez',[((x+2.45)*h,-.5*h,35.0*h),((x+2.62)*h,0,34.95*h),((x+2.45)*h,.5*h,35.0*h)],[.12*h,.2*h,.12*h],(.8,.28,.22),6)
    if beard and not woman: loft(K,'bez',q((1.75,31.3,0,0),(1.55,31.7,.8,.75),(1.3,32.8,1.6,1.45),(.95,34.,2.2,1.9),(.55,35.1,2.45,2.12),(.2,36.2,2.42,2.16),(-.1,37.6,2.3,2.17)),beard,22,skip=lambda a,j:j>=4 and abs(a)<(.95 if j==4 else 1.25))
    k,t=hat; dark=mul(t,.72) if t else 0
    if k=='sarik': turban(K,(x-.15)*h,38.*h,2.85*h,(.62,.13,.10) if t!=GR_ else t,WHITE if t==GR_ else t,5,h)
    if k=='dolama': turban(K,(x-.15)*h,38.*h,2.7*h,dark,t,3,h)       # a cap with a thin cloth wound round it
    if k=='fes': loft(K,'bez',[((x-.1)*h,0,38.1*h,2.75*h,2.42*h),((x-.15)*h,0,40*h,2.6*h,2.3*h),((x-.25)*h,0,42.4*h,2.2*h,1.95*h),((x-.25)*h,0,42.7*h,0,0)],t); tube(K,'bez',[(x*h+2.95*h*math.cos(q),2.55*h*math.sin(q),38.4*h) for q in [2*math.pi*j/14 for j in range(15)]],[.62*h]*15,WHITE,8,1.,(0,0,1),1,0,None,0); tube(K,'bez',[((x-.3)*h,0,42.8*h),((x-2.4)*h,.5*h,42.2*h),((x-2.9)*h,.6*h,39.4*h)],[.2*h,.3*h,.5*h],BLK,6)
    if k=='takke': loft(K,'bez',[((x-.1)*h,0,38.*h,2.75*h,2.4*h),((x-.12)*h,0,38.9*h,2.78*h,2.45*h),((x-.15)*h,0,40.6*h,2.35*h,2.05*h),((x-.2)*h,0,41.9*h,1.2*h,1.05*h),((x-.2)*h,0,42.3*h,0,0)],t,tf=lambda a,j:dark if j<.2 else None)
    if k=='yasmak':
        R=[(-.2,0,27.6,3.9,5.7,.05,8,0),(-.2,0,30.2,3.3,4.7,.045,8,.4),(-.1,0,32.3,2.45,2.9,.04,8,.8),(x-.35,0,34.6,2.55,2.45,.02,7,0),(x-.4,0,37.,2.75,2.5),(x-.35,0,39.4,2.72,2.4),(x-.35,0,41.1,1.9,1.7),(x-.4,0,42.,0,0)]
        loft(K,'bez',[tuple(c*h for c in r[:5])+tuple(r[5:]) for r in R],t,32,skip=lambda a,j:j in(3,4) and abs(a)<.98)
    if k=='migfer':
        loft(K,'demir',[(x*h,0,z*h,a*h,a*.92*h) for z,a in((38.,2.95),(38.8,2.98),(40.8,2.75),(43.,1.7),(45.,.7),(47.4,.22),(48.4,0))],(6.2,6.2,6.4),24); loft(K,'altin',[(x*h,0,z*h,a*h,a*.92*h) for z,a in((37.7,3.0),(37.9,3.16),(38.6,3.14),(38.8,2.98))],(1,1,1),24); loft(K,'demir',[((x-.3)*h,0,z*h,a*h,b*h,.03,14,0) for z,a,b in((31.2,3.4,4.3),(33.4,2.7,3.0),(36.,2.65,2.6),(38.,2.8,2.6))],(3.4,3.4,3.6),28,skip=lambda a,j:abs(a)<1.0); tube(K,'demir',[((x+3.0)*h,0,39*h),((x+3.25)*h,0,36.6*h)],[.3*h,.42*h],(7,7,7),6)
    if k=='bork':                                                 # the tall white felt of the janissary, its fold falling down the back
        loft(K,'altin',[(x*h,0,z*h,a*h,a*.9*h) for z,a in((37.9,2.7),(38.,2.95),(39.7,2.95),(39.8,2.7))],(1.1,.95,.8),24); loft(K,'bez',[((x-.05)*h,0,39.7*h,2.8*h,2.55*h),((x-.2)*h,0,43.5*h,2.7*h,2.6*h),((x-.5)*h,0,47.4*h,2.6*h,2.75*h),((x-.9)*h,0,49.2*h,2.0*h,2.5*h),((x-1.2)*h,0,49.8*h,0,0)],WHITE,26); tube(K,'altin',[((x+2.95)*h,0,39.6*h),((x+2.95)*h,0,43.6*h),((x+2.7)*h,0,45.4*h)],[.5*h,.4*h,.15*h],(1,1,1),8)
        tube(K,'bez',[((x-1.)*h,0,48.6*h),((x-3.4)*h,0,47.6*h),((x-4.5)*h,0,43.5*h),((x-4.9)*h,0,37.5*h),((x-5.3)*h,0,30.5*h)],[2.5*h,2.75*h,2.7*h,2.6*h,2.75*h],mul(WHITE,.95),16,.24,(0,1,0),4,.03)
GR_=(.17,.36,.18)
def man(K,coat,trous=(.5,.42,.32),hat=('sarik',WHITE),beard=BLK,sash=None,h=1.,long=False,step=1.,arms=('swing','swing'),woman=False,apron=None,vest=None,ride=False,boot=LEA,trim=None,skin=SKIN):
    """Stands at 0,0 and looks along +x; 44 units tall."""
    if POSE['mute']: q_=lambda t:t and tuple(.80*(c*(1-POSE['mute'])+(t[0]*.4+t[1]*.45+t[2]*.15)*POSE['mute']) for c in t); coat,trous,vest,sash=q_(coat),q_(trous),q_(vest),q_(sash); hat=(hat[0],q_(hat[1]) if isinstance(hat[1],tuple) and hat[1]!=GR_ else hat[1])
    V=lambda p:tuple(c*h for c in p); g=POSE['gait']; limb=[]; run=g and g[1]=='kac'; soldier=hat[0] in('bork','migfer'); lo=1.9 if long else 13.5 if ride else 11.5 if not hat[0]=='bork' else 8.5; bob=0.; s=4.2*step; feet=[]
    if g:
        p,kind=g; bob=(.55*math.cos(4*math.pi*p+.6) if kind=='yuru' else 1.6*math.cos(4*math.pi*p+1.2)+.6); swing=math.cos(2*math.pi*p)
        for sy,q in((-1,p),(1,(p+.5)%1)): x,up,pi_=stride(q,kind); feet.append((sy,x*(.8 if long and kind=='yuru' else 1),2.+up,pi_))
        if kind=='yuru' and arms[0]=='swing': arms=(((-1.6*swing,-6.1,23.6),(1.2-4.6*swing,-5.9,18.4+.9*abs(swing))),arms[1])
        if kind=='yuru' and arms[1]=='swing': arms=(arms[0],((1.6*swing,6.1,23.6),(1.2+4.6*swing,5.9,18.4+.9*abs(swing))))
        K.zo+=bob*h
    else: feet=[(-1,s,2.,0.),(1,-s,2.,.25 if abs(s)>3 else 0.)]
    lean=.16 if run else 0.; Z=lambda p:(p[0]+max(0.,p[2]-17)*lean,p[1],p[2])                   # who runs bends forward
    hemx=max(abs(f[1]) for f in feet)
    if ride:
        for sy in(-1,1): tube(K,'bez',[V((-1,sy*2.6,17.5)),V((4,sy*6.4,16.4)),V((6.6,sy*7.8,12.6)),V((5.,sy*8.2,8.5))],[3.4*h,3.3*h,2.5*h,2.*h],trous,12,wr=.04); tube(K,'deri',[V((5.8,sy*8.1,10.5)),V((3.9,sy*8.4,4.4))],[2.0*h,1.45*h],boot,10); shoe(K,V((3.8,sy*8.4,3.6)),-.1,boot,h)
    else:
        for sy,x,z,pi_ in feet:
            hip=Vector((0,sy*2.2,19.2)); an=Vector((x,sy*(2.5 if not long else 2.2),z-bob)); kn,an=knee(hip,an,9.2,9.0)
            if long: limb+=[(kn.x,kn.z),(an.x,max(lo,an.z))]; shoe(K,V(an),pi_,boot,h); continue
            tube(K,'bez',[V(hip),V(hip.lerp(kn,.55)),V(kn),V(kn.lerp(an,.45)),V(kn.lerp(an,.72))],[3.3*h,3.6*h,3.2*h,2.5*h,1.75*h],trous,14,wr=.05); shoe(K,V(an),pi_,boot,h,0.,.62,'deri',Vector(V(kn)))
    w=.93 if woman else 1.; T=lambda r:(r[0]*h+max(0.,r[2]-17)*lean*h,r[1]*h,r[2]*h,r[3]*h,r[4]*h)+tuple(r[5:]); line=trim or mul(coat,.55)
    opened=not woman and not apron
    def shade(a,j):                                                # the open front, its border, the darker hem
        if opened and abs(a)<.10: return mul(coat,.35)
        if opened and abs(a)<.30: return line
        if j<.10: return line if trim else mul(coat,.8)
    hx=(max(4.7,hemx*.78+1.6) if long else 4.4+hemx*.12)*(1.12 if woman else 1); hy=(5.4 if long else 5.2)*(1.1 if woman else 1); f=.075 if long else .06; ph=(g[0]*6.28 if g else step*2); zz=lambda u:lo+(20.4-lo)*u
    back=(-1.6 if run and not long else 0); shape=None
    if long and limb:                                              # the skirt follows the knees and the heels under it
        def shape(z,a):
            f=[x*math.exp(-((z-q)/6.5)**2) for x,q in limb]+[0]; m=lambda p,q:.5*(p+q+math.sqrt((p-q)**2+1.2)); hi,lo_=m(a,max(f)+2.0),m(a,1.6-min(f)); return (hi-lo_)/2,(hi+lo_)/2
    if hat[0]=='bork' and not ride: hx,hy=hx*.98,hy*1.02
    loft(K,'bez',[T(r) for r in(*([] if shape else [(back,0,lo,hx,hy,f,9,ph),(back*.9,0,zz(.12),hx*.99,hy*.99,f,9,ph+.1),(back*.6,0,zz(.45),(hx+3.2)*.52,(hy+4)*.52,f*.7,9,ph+.3)]),*([(shape(zz(u),a)[0],0,zz(u),shape(zz(u),a)[1],b,f*q,9,ph) for u,a,b,q in((0,3.9,hy*.98,1.5),(.1,3.9,hy*.98,1.5),(.22,3.8,hy*.96,1.4),(.34,3.6,hy*.93,1.2),(.46,3.4,hy*.89,1.),(.58,3.3,hy*.86,.8),(.7,3.2,hy*.82,.5))] if shape else []),((shape(zz(.8),3.2)[0]*.7 if shape else 0),0,zz(.8),(shape(zz(.8),3.4)[1] if shape else 3.5),4.35*w,f*.35,9,ph+.5),(0,0,20.6,3.05,3.95*w),(.05,0,23,3.3,4.25*w,.012,7,1),(.1,0,26.4,3.65,4.8*w,.012,7,2),(0,0,29,3.35,5.05*w),(-.1,0,30.8,2.6,4.2*w),(0,0,32.1,1.95,2.5*w),(.2,0,33.3,1.75,1.8*w))],coat,36,shade)
    if vest: loft(K,'bez',[T(r) for r in((0,0,19.6,3.5,4.45,.02,9,0),(.05,0,23,3.6,4.55),(.1,0,26.4,3.92,4.9),(0,0,29,3.6,4.7),(-.1,0,30.9,2.8,3.9),(0,0,32.,2.1,2.5))],vest,36,lambda a,j:(trim or mul(vest,.55)) if .36<abs(a)<.56 or j<.08 else None,lambda a,j:abs(a)<.36)
    if sash: loft(K,'bez',[T(r) for r in((0,0,17.6,3.2,4.1),(0,0,18.,3.75,4.65,.03,13,0),(0,0,19.4,3.85,4.75,.035,13,2),(0,0,20.8,3.7,4.6,.03,13,4),(0,0,22.,3.6,4.45,.02,13,1),(0,0,22.4,3.2,4.1))],sash,36,lambda a,j:mul(sash,.74) if int(j*5)%2 else None); tube(K,'bez',[V((2.6+17*0,3.4,18.6)),V((3.1,3.9,15.5)),V((3.0,4.1,12.4))],[1.1*h,1.3*h,1.5*h],mul(sash,.9),10,.35,(1,0,0))
    if soldier or trim:                                            # braid across the chest
        for z in(23.4,25.2,27.,28.7): r=3.45 if z<24 else 3.75 if z<28 else 3.45; tube(K,'altin' if trim==GOLDEN else 'bez',[T((r*math.cos(a)+.12,r*1.28*math.sin(a),z+.35*abs(a),0,0))[:3] for a in(-.62,-.3,0,.3,.62)],[.18*h,.24*h,.3*h,.24*h,.18*h],GOLDEN if trim==GOLDEN else trim or GOLDEN,6,1.,(0,0,1),2)
    if apron: loft(K,'bez',[T(r) for r in((0,0,6,4.9+hemx*.1,5.6,.05,9,ph),(0,0,14,4.1,4.9,.03,9,ph),(0,0,20.6,3.35,4.25))],apron,36,None,lambda a,j:abs(a)>1.1)
    if lean:                                                       # the head comes along with the bent back
        w0=K.warp; dx=15.5*lean*h; K.warp=lambda x,y:(w0 or (lambda a,b:(a,b)))(x+dx,y); head(K,h,hat,beard,woman,skin=skin); K.warp=w0
    else: head(K,h,hat,beard,woman,skin=skin)
    for sy,a in zip((-1,1),arms):
        S=(0,sy*4.5*w,29.3)
        if run and a=='swing': r_=math.cos(2*math.pi*g[0])*-sy; E=(-1.5+3.2*r_,sy*6.3,24.6); H=(3.2+3.6*r_,sy*5.2,25.4+2.6*r_)
        elif run and a=='kac': r_=2*math.pi*g[0]+(0 if sy<0 else 2.2); E=(1.6+.8*math.sin(r_),sy*7.6,32.6+.8*math.cos(r_)); H=(3.4+1.6*math.sin(r_),sy*(6.8+1.2*math.cos(r_)),40.2+1.2*math.sin(r_))
        elif isinstance(a,tuple): E,H=a
        elif a=='swing': E=(sy*-1.6*step,sy*6.1,23.4); H=(sy*-3.2*step+1.6,sy*6.,18.2)
        elif a=='up': E=(1.5,sy*7.4,34); H=(2.4,sy*6.6,41.5)
        elif a=='fist': E=(3.6,sy*6.6,32.4); H=(5.,sy*5.6,39.4)
        elif a=='front': E=(2.,sy*6.2,23.8); H=(7.,sy*3.,24)
        elif a=='shoulder': E=(2.4,sy*6.2,24.6); H=(4.8,sy*4.6,28.6)
        elif a=='head': E=(1.5,sy*8.,33.4); H=(1.,sy*6.4,41.5)
        elif a=='stick': E=(2.6,sy*6.4,24.6); H=(7.4,sy*5.4,23.6)
        S,E,H=Vector(Z(S)),Vector(Z(E)),Vector(Z(H)); c=vest and (WHITE if vest and coat==WHITE else coat) or coat; wide=long and not soldier; W_=H.lerp(E,.16); d=(H-E).normalized()
        tube(K,'bez',[V(S+Vector((0,-sy*1.2,.2))),V(S.lerp(E,.45)),V(E),V(E.lerp(W_,.55)),V(W_)],[2.25*h,2.05*h,1.8*h,(1.95 if wide else 1.6)*h,(2.25 if wide else 1.35)*h],c,12,wr=.045); tube(K,'bez',[V(W_-d*.9),V(W_+d*.1)],[(2.35 if wide else 1.5)*h]*2,line if trim or wide else mul(c,.7),12,1.,(0,1,0),2,0,None,0)
        if wide: tube(K,'bez',[V(E.lerp(W_,.6)),V(W_+d*.3)],[1.3*h,1.2*h],WHITE,10)
        ball(K,*V(H+d*.25),1.2*h,skin,1.15,'ten',12); q=H+d*.6+Vector((.5,-sy*.55,.55)); ball(K,*V(q),.55*h,skin,1.,'ten',8)
    if g: K.zo-=bob*h
def horse(K,legs,T,mane,rear=0.,up=0.):
    """legs = x and lift of the four hooves (fore left, fore right, hind left, hind right), rear = how high the forehand stands."""
    F=lambda x:rear*(x+13)/26 if x>-13 else 0; P=lambda x,y,z:(x,y,z+F(x)+up); dark=mul(T,.55)
    tube(K,'tuy',[P(-15.5,0,24.5),P(-12,0,25),P(-5,0,23.6),P(3,0,23.4),P(10,0,24.6),P(14.5,0,26.5)],[5.,7.0,6.7,6.8,6.7,4.6],T,20,.86,(0,0,1))
    for i,(x,z) in enumerate(legs):
        s=-1 if i%2==0 else 1; fore=i<2; hip=Vector(P(11.5 if fore else -12.,s*3.6,23.)); a=Vector((hip.x+x,s*3.5,1.9+z)); k,a=knee(hip,a,11.4,11.6,Vector((1 if fore else -1.,0,0))); f=(a-k).normalized()
        tube(K,'tuy',[tuple(hip+Vector((0,-s*.6,3))),tuple(hip),tuple(hip.lerp(k,.6)),tuple(k),tuple(k.lerp(a,.4)),tuple(k.lerp(a,.86)),tuple(a)],[3.6,3.9 if not fore else 3.3,2.5,1.75,1.25,1.15,1.4],T,11,tf=lambda u,j:dark if u>.72 else None); tube(K,'deri',[tuple(a),tuple(a+Vector((.5,0,-1.6)))],[1.45,1.9],(.12,.10,.09),10)
    tube(K,'tuy',[P(10,0,27),P(15.5,0,31.5),P(20,0,38),P(23,0,42.6)],[5.4,4.6,3.5,3.0],T,14,.62,(1,0,1)); tube(K,'tuy',[P(21.6,0,43.),P(25.5,0,41.6),P(29.5,0,37.8),P(32.4,0,34.6)],[2.7,3.1,2.1,1.75],T,14,.72,(0,0,1),tf=lambda u,j:dark if u>.86 else None)
    for s in(-1,1): tube(K,'tuy',[P(21.6,s*1.4,44.6),P(21.4,s*1.8,47),P(21.8,s*1.9,49.2)],[1.0,.9,.1],T,7,.5); ball(K,*P(25.8,s*2.0,42.2),.55,(.04,.03,.03)); tube(K,'deri',[P(31,s*1.8,36.4),P(26,s*2.6,38),P(16,s*4.2,36),P(9,s*3.6,38)],[.3]*4,(.3,.1,.07),5)
    tube(K,'deri',[P(28.4,s*1.0,40.3) for s in(-2.,0.,2.)],[.35]*3,(.3,.1,.07),5)
    tube(K,'tuy',[P(21.4,0,47.4),P(17.4,.6,42.5),P(13.4,1.,36.4),P(9.4,.8,31.5)],[1.0,2.3,2.5,1.0],mane,12,.35,(1,0,-1),4,.12)
    tube(K,'tuy',[P(-18.5,0,28),P(-22.5,0,27.5),P(-25.,0,21),P(-26.2,.4,12)],[1.2,1.9,2.4,.4],mane,11,.7,(0,1,0),4,.10)
def finish(o,seed=0):
    """One skin per part, soft where it is round and sharp where it is cut."""
    import bmesh
    for q in o:
        b=bmesh.new(); b.from_mesh(q.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=.0012); b.to_mesh(q.data); b.free(); q.data.shade_smooth(); q.data.set_sharp_from_angle(angle=math.radians(58))
def cloth(mats):
    """Weave and wear for the cloth, a little light in the skin."""
    for n,sc,st,di,ro in(('bez',2.6,.55,.10,.92),('tuy',5.,.35,.05,.55),('deri',7.,.4,.04,.5),('ten',3.,.12,.03,.55)):
        m=mats.get(n)
        if not m or m.get('dokuma'): continue
        m['dokuma']=1; T=m.node_tree; N=T.nodes; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=ro; tc=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,1,.45); T.links.new(tc.outputs['Object'],mp.inputs[0]); no=N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=sc; no.inputs['Detail'].default_value=4; T.links.new(mp.outputs[0],no.inputs['Vector'])
        bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=st; bu.inputs['Distance'].default_value=di; T.links.new(no.outputs[0],bu.inputs['Height']); T.links.new(bu.outputs[0],b.inputs['Normal'])
        src=b.inputs['Base Color'].links[0].from_socket; mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; ra=N.new('ShaderNodeMapRange'); ra.inputs[1].default_value=.3; ra.inputs[2].default_value=.7; ra.inputs[3].default_value=.80 if n!='ten' else .94; ra.inputs[4].default_value=1.12 if n!='ten' else 1.04; T.links.new(no.outputs[0],ra.inputs[0]); T.links.new(src,mx.inputs[6]); T.links.new(ra.outputs[0],mx.inputs[7]); T.links.new(mx.outputs[2],b.inputs['Base Color'])
        if n=='ten': b.inputs['Subsurface Weight'].default_value=.12; b.inputs['Subsurface Radius'].default_value=(.3,.12,.08)
