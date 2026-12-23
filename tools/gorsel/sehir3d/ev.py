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
