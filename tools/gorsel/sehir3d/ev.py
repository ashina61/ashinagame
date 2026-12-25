# A town house: stone below, jutting timber or plastered storeys above, a tile roof.
import random,math
ROOF=(.98,.92,.88)
PLASTER=[(1.02,.98,.9),(1,.93,.8),(.98,.86,.62),(.93,.9,.84),(1.0,.84,.72),(.9,.78,.6),(.84,.86,.8)]
PAINT=[(3.0,2.6,1.9),(2.7,2.0,1.6),(2.1,2.5,2.8),(2.4,2.7,2.1),(3.5,3.4,3.0),(2.3,1.5,1.2)]      # boards that were painted once
SHUT=[None,(.75,.62,.5),(.55,.85,.62),(.62,.78,1.1),(1.05,.5,.42),(.9,.8,.62)]
def old_tiles(R):
    """No two roofs were laid in the same year."""
    k=R.random(); t=R.uniform(.74,1.2); return tuple(t*a*b for a,b in zip(ROOF,(.74,.84,.94) if k<.22 else (1.16,1.02,.86) if k<.45 else (.88,.84,.84) if k<.6 else (1,1,1)))
def house(K,h,n=2):
    R=random.Random(h['k']); u,v,w,d=h['u'],h['v'],h['w'],h['d']; g=R.uniform(.4,1.6); x0,y0,x1,y1=u-w/2+g,v-d/2+g,u+w/2-g,v+d/2-g; N=h['n'] if n>=h['ku'] else 1; s=h['side']
    if N>1 and (w if s in'NS' else d)>44 and R.random()<.42:         # a high house and its low wing under a second roof
        f=R.uniform(.56,.68); l=R.random()<.5
        if s in'NS': m=x0+(x1-x0)*(f if l else 1-f); a,b=((x0,y0,m,y1),(m,y0+R.uniform(0,6)*(s=='S'),x1,y1-R.uniform(0,6)*(s=='N'))) if l else ((m,y0,x1,y1),(x0,y0+R.uniform(0,6)*(s=='S'),m,y1-R.uniform(0,6)*(s=='N')))
        else: m=y0+(y1-y0)*(f if l else 1-f); a,b=((x0,y0,x1,m),(x0+R.uniform(0,6)*(s=='E'),m,x1-R.uniform(0,6)*(s=='W'),y1)) if l else ((x0,m,x1,y1),(x0+R.uniform(0,6)*(s=='E'),y0,x1-R.uniform(0,6)*(s=='W'),m))
        body(K,R,*b,1,s,n); body(K,R,*a,N,s,n)
    else: body(K,R,x0,y0,x1,y1,N,s,n)
def body(K,R,x0,y0,x1,y1,N,s,n):
    off=R.random()*7; w,d=x1-x0,y1-y0; base=15+R.uniform(-2,3); m=R.random(); tone=R.uniform(.80,.98); stone=(tone,tone*.97,tone*.91); K.box('moloz' if m<.72 else 'tas',x0,y0,x1,y1,0,base,stone,46 if m<.72 else 70,off=off)
    k=R.random(); up='ahsap' if k<.46 else 'siva' if k<.92 else 'tas'; tint=R.choice(PLASTER); ut=tuple(c*tone for c in R.choice(PAINT)) if up=='ahsap' and R.random()<.55 else (R.uniform(.8,1.3),)*3 if up=='ahsap' else tuple(c*tone for c in tint) if up=='siva' else stone
    j=R.uniform(3.5,6) if N>1 and R.random()<.75 else 0; X0,Y0,X1,Y1=x0,y0,x1,y1; bay=j and R.random()<.45      # the whole storey juts out, or only a bay in its middle
    if j and not bay: X0,Y0,X1,Y1=(x0,y0-j,x1,y1) if s=='N' else (x0,y0,x1,y1+j) if s=='S' else (x0-j,y0,x1,y1) if s=='W' else (x0,y0,x1+j,y1)
    top=base+(N-1)*R.uniform(16,18.5)+(0 if N>1 else 5); wood=(.62,.5,.40)
    if N>1:
        K.box(up,X0,Y0,X1,Y1,base,top,ut,52,off=off)
        if bay:
            a_,b_=.5-R.uniform(.17,.24),.5+R.uniform(.17,.24); q=dict(S=(x0+w*a_,y1-1,x0+w*b_,y1+j+1.5),N=(x0+w*a_,y0-j-1.5,x0+w*b_,y0+1),E=(x1-1,y0+d*a_,x1+j+1.5,y0+d*b_),W=(x0-j-1.5,y0+d*a_,x0+1,y0+d*b_))[s]; bq=q; K.box(up,*q,base+.5,top,ut,52,off=off)
            if s=='S': [K.window((q[0]+(q[2]-q[0])*e-1.9,q[3]),(q[0]+(q[2]-q[0])*e+1.9,q[3]),base+4,base+13,.35) for e in(.27,.73)]; K.window((q[2],q[3]-1.6),(q[2],q[1]+2.6),base+4,base+13,.35)
            if s=='E': [K.window((q[2],q[1]+(q[3]-q[1])*e+1.9),(q[2],q[1]+(q[3]-q[1])*e-1.9),base+4,base+13,.35) for e in(.27,.73)]; K.window((q[0]+2.6,q[3]),(q[2]-1.6,q[3]),base+4,base+13,.35)
            K.box('ahsap',q[0]-.5,q[1]-.5,q[2]+.5,q[3]+.5,base-.6,base+.9,wood)
        elif j:                                                     # brackets under the jutting storey
            c=max(3,round((w if s in'NS' else d)/9))
            for q in range(c):
                t=(q+.5)/c
                if s=='S': px=x0+w*t; K.f('ahsap',[(px,y1,base-6),(px,y1+j,base),(px,y1,base)],None,wood); K.f('ahsap',[(px,y1,base),(px,y1+j,base),(px,y1,base-6)],None,wood); K.box('ahsap',px-.7,y1,px+.7,y1+j,base-1.4,base,wood)
                if s=='E': py=y0+d*t; K.f('ahsap',[(x1,py,base-6),(x1+j,py,base),(x1,py,base)],None,wood); K.f('ahsap',[(x1,py,base),(x1+j,py,base),(x1,py,base-6)],None,wood); K.box('ahsap',x1,py-.7,x1+j,py+.7,base-1.4,base,wood)
        if up!='tas':                                             # corner posts, a beam between the storeys, one under the eaves
            for a,b in((X0,Y1),(X1,Y1),(X1,Y0)): K.box('ahsap',a-.8,b-.8,a+.8,b+.8,base,top,wood)
            K.box('ahsap',X0-.5,Y0-.5,X1+.5,Y1+.5,base-.4,base+1.3,wood); K.box('ahsap',X0-.4,Y0-.4,X1+.4,Y1+.4,top-1.6,top,wood)
    else: K.box('siva' if up!='ahsap' else 'ahsap',x0,y0,x1,y1,base,top,ut if up=='ahsap' else tuple(c*tone for c in tint),52,off=off)
    sh=R.choice(SHUT) if up!='ahsap' or R.random()<.4 else None
    for a,b,L,st in(((X0,Y1),(X1,Y1),X1-X0,s=='S'),((X1,Y1),(X1,Y0),Y1-Y0,s=='E')):
        dx,dy=(b[0]-a[0])/L,(b[1]-a[1])/L; pt=lambda t:(a[0]+dx*t,a[1]+dy*t); c=max(1,int(L/(8.2 if st else 11.5)))
        for f in range(N-1):
            zz=base+4.6+f*17.5
            if zz+9>top-1: break
            for i in range(c):
                t=L*(i+.5)/c
                if bay and st and .24<(i+.5)/c<.76: continue
                if not st and R.random()<.25: continue
                K.window(pt(t-1.75),pt(t+1.75),zz,zz+8.6,.35,shutter=sh if R.random()<.8 else None)
        aa,bb=((x0,y1),(x1,y1)) if dy==0 else ((x1,y1),(x1,y0)); pl=lambda t:(aa[0]+dx*t,aa[1]+dy*t); L0=math.hypot(bb[0]-aa[0],bb[1]-aa[1]); o=.3; nx,ny=-dy,dx
        door=None
        if st and L0>13:
            t=door=L0*R.uniform(.3,.7); K.window(pl(t-2.6),pl(t+2.6),0,10.4,o,'ahsap',(.5,.38,.28)); K.f('tas',[(*pl(t-3.6),.5),(pl(t-3.6)[0]+nx*2.6,pl(t-3.6)[1]+ny*2.6,.5),(pl(t+3.6)[0]+nx*2.6,pl(t+3.6)[1]+ny*2.6,.5),(*pl(t+3.6),.5)][::-1],None,(.95,.92,.86))
            if N>1 and n>1 and R.random()<.24:                    # a shop: wide opening, an awning, goods before it
                q=L0*.5; door=q; K.window(pl(q-L0*.36),pl(q+L0*.36),1.5,11,o); ex=8; e0,e1=pl(q-L0*.4),pl(q+L0*.4); co=R.choice([(.95,.9,.8),(.80,.42,.34),(.52,.66,.54),(.55,.58,.72),(.9,.74,.5)])
                K.f('siva',[(e0[0]+nx*ex,e0[1]+ny*ex,9.5),(e1[0]+nx*ex,e1[1]+ny*ex,9.5),(e1[0],e1[1],14),(e0[0],e0[1],14)],[(0,0),(.6,0),(.6,.2),(0,.2)],co)
                for i in range(int(L0/7)): a_=pl(q-L0*.34+i*7+R.uniform(0,2)); x_,y_=a_[0]+nx*R.uniform(4,7),a_[1]+ny*R.uniform(4,7); goods(K,R,x_,y_)
            elif R.random()<.35:                                   # what stands beside a door
                a_=pl(max(3,min(L0-3,t+R.choice((-1,1))*R.uniform(6,10)))); goods(K,R,a_[0]+nx*3.2,a_[1]+ny*3.2)
        for i in range(max(1,int(L0/13))):
            t=L0*(i+.5)/max(1,int(L0/13))
            if R.random()<.5 and (door is None or abs(t-door)>6) and not(st and N>2): K.window(pl(t-1.3),pl(t+1.3),5.5,11,o,frame=(.5,.4,.3))
    rt=old_tiles(R); e=R.uniform(3.2,5.2); hh=min(X1-X0,Y1-Y0)*R.uniform(.25,.33); K.hip('kiremit',X0,Y0,X1,Y1,top,hh,e,rt,58,off,gable=1 if R.random()<.8 else .45)
    if bay and N>1: K.hip('kiremit',bq[0],bq[1] if s!='S' else bq[1]-6,bq[2],bq[3],top-1.4,3.4,2.4,rt,58,off) if s in'SN' else K.hip('kiremit',bq[0]-6*(s=='E'),bq[1],bq[2],bq[3],top-1.4,3.4,2.4,rt,58,off)
    if N>1 and min(w,d)>34 and R.random()<.10:                      # a little room above the roof to look at the sea from
        cx,cy=(X0+X1)/2,(Y0+Y1)/2; q=min(w,d)*.15; z=top+hh*.62; K.box(up,cx-q,cy-q,cx+q,cy+q,z,z+11,ut,52); K.window((cx-q*.7,cy+q),(cx+q*.7,cy+q),z+3.6,z+9,.35); K.window((cx+q,cy+q*.7),(cx+q,cy-q*.7),z+3.6,z+9,.35); K.hip('kiremit',cx-q,cy-q,cx+q,cy+q,z+11,q*.55,2.4,rt,58)
    for _ in range(1+(R.random()<.35)):
        if R.random()<.8: cx,cy=X0+(X1-X0)*R.uniform(.2,.42),Y0+(Y1-Y0)*R.uniform(.2,.42); q=R.uniform(1.3,1.9); z=top+min(w,d)*.27+R.uniform(5,9); c_=R.choice(((.95,.9,.82),(.8,.66,.55))); K.box('siva',cx-q,cy-q,cx+q,cy+q,top,z,c_); K.box('tas',cx-q-.5,cy-q-.5,cx+q+.5,cy+q+.5,z,z+.9,(.8,.76,.7)); K.box('cam',cx-q*.6,cy-q*.6,cx+q*.6,cy+q*.6,z+.9,z+1.1); K.hip('kiremit',cx-q,cy-q,cx+q,cy+q,z+3.1,1.2,.6,(.85,.8,.75),58)
def goods(K,R,x,y):
    """Something small on the pavement: a barrel, a sack, a crate, a jar, a pot with a green in it."""
    k=R.randrange(6); r=R.uniform(1.3,1.8)
    if k==0: K.lathe('ahsap',x,y,[(r*.85,0),(r*1.1,2.2),(r*.85,4.6),(0,4.6)],9,(1.0,.72,.5))
    elif k==1: [K.lathe('siva',x+a*2.2,y+b*2.2,[(1.3,0),(1.7,1.4),(1.1,3.2),(0,3.4)],8,(.95,.80,.55)) for a,b in((0,0),(1,.4),(.2,1))]
    elif k==2: K.box('ahsap',x-1.7,y-1.3,x+1.7,y+1.3,0,2.4,(1.35,1.0,.68),20); K.box('ahsap',x-1.2,y-1.,x+1.4,y+1.2,2.4,4.6,(1.15,.85,.58),20)
    elif k==3: K.lathe('siva',x,y,[(.7,0),(1.7,2),(1.5,3.6),(.7,4.8),(1.,5.4),(0,5.2)],10,(.86,.56,.40))
    elif k==4: K.lathe('siva',x,y,[(1.0,0),(1.5,2.4),(0,2.4)],9,(.80,.50,.36)); K.lathe('yaprak',x,y,[(.6,2.3),(1.9,3.8),(1.4,5.4),(0,6)],7,(1.3,1.35,1.1))
    else: K.box('ahsap',x-2.6,y-.9,x+2.6,y+.9,2.2,2.8,(1.3,1.,.7),20); [K.box('ahsap',x+a-.35,y-.7,x+a+.35,y+.7,0,2.2,(1.1,.85,.6),20) for a in(-2.1,2.1)]
def garden(K,R,u0,v0,u1,v1,tree):
    """A yard behind the houses: beds, a well, a vine on poles, washing on a line, firewood."""
    w,d=u1-u0,v1-v0; P=lambda e=9:(R.uniform(u0+e,u1-e),R.uniform(v0+e,v1-e))
    for _ in range(R.randint(1,2)):
        x,y=P(16); a,b=R.uniform(9,14),R.uniform(7,11)
        K.f('toprak',[(x-a,y+b,.35),(x+a,y+b,.35),(x+a,y-b,.35),(x-a,y-b,.35)],[(0,0),(.3,0),(.3,.3),(0,.3)],(.62,.55,.48)); k=int(b*2/3)
        for i in range(k):
            yy=y-b+1.5+i*3
            for q in range(int(a*2/2.4)): xx=x-a+1.2+q*2.4; r=R.uniform(.6,1.1); g=R.uniform(.9,1.6); K.lathe('yaprak',xx,yy,[(r*.6,.3),(r,r*.9),(0,r*1.7)],5,(g*(1.2 if i%2 else .9),g*1.15,g*.9))
    if R.random()<.55: x,y=P(14); K.lathe('tas',x,y,[(3.4,0),(3.2,4.4),(2.5,4.4),(2.5,2)],12,(.92,.88,.8)); K.lathe('su',x,y,[(2.5,2.2),(0,2.2)],10); [K.box('ahsap',x+a-.35,y-.35,x+a+.35,y+.35,0,11,(.9,.7,.5)) for a in(-3.4,3.4)]; K.box('ahsap',x-4,y-.4,x+4,y+.4,10.4,11.2,(.9,.7,.5)); K.hip('kiremit',x-3.4,y-2.4,x+3.4,y+2.4,11.4,2.4,1,(.9,.85,.8),58)
    if R.random()<.6:                                             # the vine
        x,y=P(18); a,b=R.uniform(8,12),R.uniform(6,8); [K.box('ahsap',x+i*a-.5,y+j*b-.5,x+i*a+.5,y+j*b+.5,0,11,(1.,.76,.52)) for i in(-1,0,1) for j in(-1,1)]; [K.box('ahsap',x-a-1,y-b+b*2*i/5-.25,x+a+1,y-b+b*2*i/5+.25,11,11.5,(1.,.76,.52)) for i in range(6)]
        for _ in range(110): xx,yy=x+R.uniform(-a,a),y+R.uniform(-b,b); r=R.uniform(1,2.2); g=R.uniform(.8,1.7); z=11.6+R.uniform(0,1.4); q=R.uniform(0,6.28); K.f('yaprak',[(xx+r*math.cos(q+i*1.57),yy+r*math.sin(q+i*1.57),z+R.uniform(-.6,.6)) for i in(3,2,1,0)],None,(g*1.1,g*1.15,g*.8))
    if R.random()<.5:                                             # washing
        x,y=P(16); a=R.uniform(9,13); [K.box('ahsap',x+i*a-.3,y-.3,x+i*a+.3,y+.3,0,9.5,(.9,.7,.5)) for i in(-1,1)]; q=x-a+1
        while q<x+a-4: l=R.uniform(2.6,4.6); c=R.choice(((1.05,1.03,.98),(1.05,1.03,.98),(.72,.34,.30),(.42,.52,.70),(.86,.70,.42))); e=[(q,y,9-R.uniform(3.5,5.5)),(q+l,y+.5,9-R.uniform(3.5,5.5)),(q+l,y,9),(q,y,9)]; K.f('siva',e,None,c); K.f('siva',e[::-1],None,c); q+=l+.7
    if R.random()<.6:
        x,y=P(12)
        for r_ in range(3):
            for i in range(6-r_): K.lathe('ahsap',x+i*1.9+r_*.95,y,[(.95,r_*1.7),(.95,r_*1.7+1.7),(0,r_*1.7+1.7)],6,(1.5,1.12,.75)) if 0 else K.box('ahsap',x+i*1.9+r_*.95-.85,y-3,x+i*1.9+r_*.95+.85,y+3,r_*1.7,r_*1.7+1.6,(R.uniform(.9,1.5),1.0,.68),20)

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
