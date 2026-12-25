# A town house: stone below, jutting timber or plastered storeys above, a tile roof.
import random,math
ROOF=(.84,.78,.74)
PLASTER=[(1.02,.98,.9),(1,.93,.8),(.98,.86,.62),(.93,.9,.84),(1.0,.84,.72),(.9,.78,.6),(.84,.86,.8)]
def house(K,h,n=2):
    R=random.Random(h['k']); u,v,w,d=h['u'],h['v'],h['w'],h['d']; g=R.uniform(.4,1.6); x0,y0,x1,y1=u-w/2+g,v-d/2+g,u+w/2-g,v+d/2-g; N=h['n'] if n>=h['ku'] else 1; s=h['side']; off=R.random()*7
    base=15+R.uniform(-2,3); tint=R.choice(PLASTER); m=R.random(); tone=R.uniform(.78,.94); stone=(tone,tone*.98,tone*.93)
    K.box('moloz' if m<.6 else 'tas',x0,y0,x1,y1,0,base,stone,46 if m<.6 else 70,off=off); z=base
    up='ahsap' if R.random()<.24 else 'siva' if R.random()<.8 else 'tas'; ut=(R.uniform(.8,1.25),)*3 if up=='ahsap' else tuple(c*tone for c in tint) if up=='siva' else stone
    j=R.uniform(3,5.5) if N>1 and R.random()<.7 else 0; X0,Y0,X1,Y1=x0,y0,x1,y1
    if j: X0,Y0,X1,Y1=(x0,y0-j,x1,y1) if s=='N' else (x0,y0,x1,y1+j) if s=='S' else (x0-j,y0,x1,y1) if s=='W' else (x0,y0,x1+j,y1)
    top=base+(N-1)*R.uniform(14,16)+ (0 if N>1 else 4)
    if N>1:
        K.box(up,X0,Y0,X1,Y1,base,top,ut,52,off=off)
        if j:                                                     # brackets under the jutting storey
            for q in range(4):
                t=(q+.5)/4
                if s=='S': px=x0+(x1-x0)*t; K.box('ahsap',px-.8,y1,px+.8,y1+j,base-3.5,base,(.6,.5,.42))
                if s=='E': py=y0+(y1-y0)*t; K.box('ahsap',x1,py-.8,x1+j,py+.8,base-3.5,base,(.6,.5,.42))
        if up=='siva' and R.random()<.8:                          # corner posts and a beam between the storeys
            for a,b in((X0,Y1),(X1,Y1),(X1,Y0)): K.box('ahsap',a-.9,b-.9,a+.9,b+.9,base,top,(.7,.58,.45))
            K.box('ahsap',X0-.5,Y0-.5,X1+.5,Y1+.5,base-.4,base+1.5,(.7,.58,.45))
    else: K.box('siva',x0,y0,x1,y1,base,top,tuple(c*tone for c in tint),52,off=off)
    sh=R.choice([None,None,(.75,.62,.5),(.7,1.0,.8),(.8,.95,1.25),(1.2,.6,.5)])
    for a,b,L,st in(((X0,Y1),(X1,Y1),X1-X0,s=='S'),((X1,Y1),(X1,Y0),Y1-Y0,s=='E')):
        dx,dy=(b[0]-a[0])/L,(b[1]-a[1])/L; pt=lambda t:(a[0]+dx*t,a[1]+dy*t); c=max(1,int(L/(12.5 if st else 17)))
        for f in range(N-1):
            zz=base+5+f*17
            if zz+9>top-1: break
            for i in range(c):
                t=L*(i+.5)/c
                if not st and R.random()<.3: continue
                K.window(pt(t-2.2),pt(t+2.2),zz,zz+8.5,.35,shutter=sh)
        aa,bb=((x0,y1),(x1,y1)) if dy==0 else ((x1,y1),(x1,y0)); pl=lambda t:(aa[0]+dx*t,aa[1]+dy*t); L0=math.hypot(bb[0]-aa[0],bb[1]-aa[1]); o=.3
        if st:
            t=L0*R.uniform(.3,.7); K.window(pl(t-3),pl(t+3),0,11.5,o,'ahsap',(.5,.38,.28))
            if N>2 and R.random()<.5 and n>1:                     # a shop: wide opening and an awning
                q=L0*.5; K.window(pl(q-L0*.36),pl(q+L0*.36),1.5,11,o); ex=9; nx,ny=-dy,dx; e0,e1=pl(q-L0*.4),pl(q+L0*.4); co=R.choice([(.95,.9,.8),(1.0,.45,.35),(.55,.75,.6),(.6,.6,.8)])
                K.f('siva',[(e0[0]+nx*ex,e0[1]+ny*ex,10.5),(e1[0]+nx*ex,e1[1]+ny*ex,10.5),(e1[0],e1[1],14.5),(e0[0],e0[1],14.5)],[(0,0),(.6,0),(.6,.2),(0,.2)],co)
        for i in range(max(1,int(L0/19))):
            t=L0*(i+.5)/max(1,int(L0/19)); 
            if R.random()<.55 and not(st and N>2): K.window(pl(t-1.6),pl(t+1.6),7,12.5,o)
    rt=R.uniform(.82,1.16); q=R.uniform(-.06,.08); K.hip('kiremit',X0,Y0,X1,Y1,top,min(X1-X0,Y1-Y0)*R.uniform(.27,.35),R.uniform(3.5,5.5),(rt*(1+q)*ROOF[0],rt*ROOF[1],rt*(1-q)*ROOF[2]),58,off,gable=1 if R.random()<.75 else .45)
    if R.random()<.7: cx,cy=X0+(X1-X0)*R.uniform(.25,.4),Y0+(Y1-Y0)*R.uniform(.25,.4); K.box('tas',cx-2.2,cy-2.2,cx+2.2,cy+2.2,top,top+min(w,d)*.33+7,(.9,.86,.8)); K.box('kiremit',cx-3,cy-3,cx+3,cy+3,top+min(w,d)*.33+7,top+min(w,d)*.33+8.4,(.8,.8,.8))

TILE=((.52,.47,.44),(.36,.33,.31),(.70,.60,.52)); RUBBLE=(.90,.83,.72)
def wreck(K,h):
    """What a fire and a siege leave of the same house: broken walls, the roof fallen in between them."""
    R=random.Random(h['k']+7); u,v,w,d=h['u'],h['v'],h['w']-1.6,h['d']-1.6; x0,y0,x1,y1=u-w/2,v-d/2,u+w/2,v+d/2; T=3.6; lean=lambda c:tuple(R.uniform(.55,.95)*q for q in c)
    K.f('bez',[(x0-4,y1+4,.25),(x1+4,y1+4,.25),(x1+4,y0-4,.25),(x0-4,y0-4,.25)],None,(.19,.17,.15))
    def wall(xa,ya,xb,yb,top):
        L=math.hypot(xb-xa,yb-ya); k=max(3,round(L/6)); z=top*R.uniform(.3,1)
        for i in range(k):
            z=max(1.5,min(top,z+R.uniform(-.5,.42)*top)); a,b=i/k,(i+1)/k; p,q=(xa+(xb-xa)*a,ya+(yb-ya)*a),(xa+(xb-xa)*b,ya+(yb-ya)*b); t=T/2; sx,sy=(t,0) if xa==xb else (0,t); g=R.uniform(.55,.95)
            K.box('moloz' if h['k']%3 else 'tas',min(p[0],q[0])-sx,min(p[1],q[1])-sy,max(p[0],q[0])+sx,max(p[1],q[1])+sy,0,z,tuple(c*g for c in RUBBLE),46)
    H=R.uniform(15,27); wall(x0,y0,x1,y0,H); wall(x0,y0,x0,y1,H); wall(x0,y1,x1,y1,H*.5); wall(x1,y0,x1,y1,H*.5)
    if R.random()<.5: m=x0+w*R.uniform(.35,.65); wall(m,y0,m,y1-d*.3,H*.7)
    for _ in range(int(w*d/210)): a,b=R.uniform(x0+4,x1-4),R.uniform(y0+4,y1-4); r=R.uniform(4,10); K.lathe('kiremit',a,b,[(r,.4),(r*.72,r*.26),(r*.3,r*.44),(0,r*.46)],7,lean(R.choice(TILE)),sc=24)
    for _ in range(int(w*d/330)):
        a,b,q,l=R.uniform(x0+5,x1-5),R.uniform(y0+5,y1-5),R.uniform(0,6.28),R.uniform(12,30); e=(max(x0,min(x1,a+l*math.cos(q))),max(y0,min(y1,b+l*math.sin(q)))); r=R.uniform(.8,1.4); z=R.choice((3,5,14,20)); c=R.choice(((.18,.13,.10),(.34,.24,.17),(.11,.09,.08)))
        n_=(-(e[1]-b),e[0]-a); L=math.hypot(*n_) or 1; n_=(n_[0]/L*r,n_[1]/L*r); P=[(a-n_[0],b-n_[1],2.),(e[0]-n_[0],e[1]-n_[1],z),(e[0]+n_[0],e[1]+n_[1],z),(a+n_[0],b+n_[1],2.)]; K.f('ahsap',P,None,c); K.f('ahsap',P[::-1],None,c); Q=[(x,y,zz+2*r) for x,y,zz in P]; K.f('ahsap',Q,None,tuple(1.5*i for i in c)); K.f('ahsap',Q[::-1],None,tuple(1.5*i for i in c)); K.f('ahsap',[P[0],P[1],Q[1],Q[0]],None,c); K.f('ahsap',[P[1],P[0],Q[0],Q[1]],None,c); K.f('ahsap',[P[3],P[2],Q[2],Q[3]],None,c); K.f('ahsap',[P[2],P[3],Q[3],Q[2]],None,c)
    for _ in range(int((w+d)/9)):                                   # stones thrown into the street
        a=R.uniform(0,6.28); x,y=u+math.cos(a)*w*R.uniform(.45,.66),v+math.sin(a)*d*R.uniform(.45,.66); r=R.uniform(1.2,3.2); g=R.uniform(.6,.95); K.lathe('moloz',x,y,[(r*1.2,-.5),(r,r*.6),(0,r*1.1)],R.randint(5,6),tuple(c*g for c in RUBBLE),sc=30)
