# The five great works outside the walls, each at three moments: foundations, half built, finished.
# b3/bin/python v40/eserler.py <out dir> [px=2] [spp=24] [thr=2] ids...   id = <work>_<1..3>; the model stands at (50 %, FY)
import sys,os,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from maket import *
_a,sys.argv=sys.argv,[sys.argv[0],sys.argv[1]]; import santiye as Y; sys.argv=_a          # its scaffolds; it reads its own words at import
STONE=(1.05,1.0,.9); Y.POLE=(1.0,.84,.66)
def clip(K,top):
    """Nothing above `top` is built yet: faces are cut off there."""
    raw=K.f
    def f(mat,ps,uvs=None,tint=(1,1,1)):
        if all(p[2]<=top for p in ps): return raw(mat,ps,uvs,tint)
        if all(p[2]>=top for p in ps): return
        uvs=uvs or [(0,0)]*len(ps); P,U=[],[]
        for i in range(len(ps)):
            a,b,ua,ub=ps[i],ps[(i+1)%len(ps)],uvs[i],uvs[(i+1)%len(ps)]; ia,ib=a[2]<=top,b[2]<=top
            if ia: P.append(a); U.append(ua)
            if ia!=ib: t=(top-a[2])/(b[2]-a[2]); P.append(tuple(a[k]+(b[k]-a[k])*t for k in range(3))); U.append(tuple(ua[k]+(ub[k]-ua[k])*t for k in range(2)))
        if len(P)>2: raw(mat,P,U,tint)
    K.f=f; return raw
def arches(K,x0,x1,y0,y1,z0,z1,n,pier=.26,t=STONE,m='tas'):
    """A free-standing wall of pointed arches one can look through."""
    w=(x1-x0)/n; p=w*pier/2; H=z1-z0; sp=z0+H*.46; top=z0+H*.86; r=w/2-p; N=9; cu=[(r*(1-k/N),sp+(top-sp)*math.sqrt(max(0,1-(1-k/N)**1.8))) for k in range(N+1)]
    for i in range(n+1): x=x0+i*w; K.box(m,max(x0,x-p),y0,min(x1,x+p),y1,z0,sp,t,60); K.box(m,max(x0,x-p)-1,y0-1.4,min(x1,x+p)+1,y1+1.4,sp-2.2,sp,(t[0]*1.12,t[1]*1.12,t[2]*1.12),60)
    for i in range(n):
        c=x0+(i+.5)*w
        for s in(-1,1):
            for (xa,za),(xb,zb) in zip(cu,cu[1:]):
                A,B_=(c-xa,c-xb) if s<0 else (c+xb,c+xa); zA,zB=(za,zb) if s<0 else (zb,za)
                K.f(m,[(A,y1,zA),(B_,y1,zB),(B_,y1,z1),(A,y1,z1)],[(A/60,zA/60),(B_/60,zB/60),(B_/60,z1/60),(A/60,z1/60)],t)
                K.f(m,[(A,y1,zA),(A,y0,zA),(B_,y0,zB),(B_,y1,zB)],[(0,0),(.3,0),(.3,.1),(0,.1)],(t[0]*.62,t[1]*.6,t[2]*.58))
            q=(c-w/2,c-r) if s<0 else (c+r,c+w/2); K.wall(m,(q[0],y1),(q[1],y1),sp,z1,t,60,q[0]/60)
    K.wall(m,(x1,y1),(x1,y0),sp,z1,t,60); K.f(m,[(x0,y1,z1),(x1,y1,z1),(x1,y0,z1),(x0,y0,z1)],None,(t[0]*1.1,t[1]*1.1,t[2]*1.08))
def ground(K,w,d,t=(1.35,1.2,.95)): K.lathe('toprak',0,0,[(w,0),(w*.96,.8),(0,.9)],40,t) if d is None else K.box('kayrak',-w,-d,w,d,0,2,(1.05,1.02,.95),60)
def su_kemeri(m,s):
    K=m.put(0,0,1.,-pi/4); L=150; cut={1:20,2:62,3:999}[s]; raw=clip(K,cut)
    arches(K,-L,L,-9,9,0,54,7,.3); K.box('tas',-L-1,-11,L+1,11,54,57,(1.16,1.12,1.03),60); arches(K,-L,L,-7,7,57,96,14,.3,(1.08,1.04,.95)); K.box('tas',-L-1,-9.5,L+1,9.5,96,101,(1.18,1.14,1.05),60)
    K.box('kursun',-L,-5,L,5,101,104,(1,1,1),60); K.f('su',[(-L,3,104.3),(L,3,104.3),(L,-3,104.3),(-L,-3,104.3)],None,(1,1,1))
    for i in(0,7): x=-L+i*2*L/7; K.box('tas',x-13,-14,x+13,14,0,108,(1.1,1.06,.98),60); B.merlons(K,x-14,-15,x+14,15,108,k=6,s=7)
    K.f=raw
    if s<3: works(K,((-L,20,L,20),),(20,44) if s==1 else (24,52,80),L)
    m.put(0,0,1.); [m.tree('servi',x,y,1.1) for x,y in((-110,70),(-60,110),(30,-120))]; K=m.put()
    if s==3: K.lathe('tas',40,40,[(20,0),(20,7),(17,7),(17,5)],8,CREAM); K.lathe('su',40,40,[(17,6),(0,6)],8); K.lathe('tas',40,40,[(3,5),(2.2,16),(6,17),(5,18.5),(0,18.5)],10,CREAM)
def works(K,lines,levels,W):
    for x0,y0,x1,y1 in lines: v=abs(x0-x1)<1; Y.run(K,(x0,y0),(x1,y1),levels[-1]+8,levels,30,1 if v else 0,0 if v else 1,8)
def yard(m,pts):
    """Stone, timber and a crane where they are in nobody's way."""
    for i,(x,y) in enumerate(pts):
        K=m.put(x,y,1.)
        if i%3==0: Y.blocks(K,0,0)
        elif i%3==1: Y.timber(K,-16,0)
        else: Y.heap(K,0,0,13,9,'toprak',(1.35,1.2,.95))
def reef(K,r):
    """The rocks in the bay it is built on."""
    R=random.Random(7); N=46
    for i in range(N*3):
        q=i%N; a=2*pi*q/N+R.uniform(-.06,.06); d=r*(R.uniform(.96,1.2) if i<N else R.uniform(.9,1.08)); s=R.uniform(7,15)*(1 if i<N else .8); x,y=d*math.cos(a),d*math.sin(a); n=R.randint(6,8); g=R.uniform(.62,.95)
        K.lathe('moloz',x,y,[(s*1.15,-3),(s,s*.35),(s*.62,s*R.uniform(.7,.95)),(0,s*R.uniform(.85,1.1))],n,(g,g*.93,g*.82),rep=1,sc=30)
    K.lathe('toprak',0,0,[(r*1.02,0),(r*.98,4),(0,4)],40,(1.15,1.02,.8),rep=6)
def deniz_hisari(m,s):
    K=m.put(); reef(K,97); K=m.put(0,0,1.,0,3); cut={1:16,2:46,3:999}[s]; raw=clip(K,cut); n=10; R=86; P=[(R*math.cos(pi/n+2*pi*i/n),R*math.sin(pi/n+2*pi*i/n)) for i in range(n)][::-1]; t=(1.04,1.0,.92)
    K.lathe('kayrak',0,0,[(R*.97,0),(R*.97,2),(0,2)],40,(1.04,1.0,.92),rep=9)
    for i,(a,b) in enumerate(zip(P,P[1:]+P[:1])):
        o=lambda p,k:(p[0]*k,p[1]*k); K.wall('moloz',a,b,0,34,t,46); K.wall('moloz',o(b,.9),o(a,.9),0,34,(.9,.86,.78),46); K.f('tas',[(*a,34),(*b,34),(*o(b,.9),34),(*o(a,.9),34)],None,(1.12,1.08,1.0))
        for k in range(5): q=(k+.5)/5; x,y=a[0]+(b[0]-a[0])*q,a[1]+(b[1]-a[1])*q; K.lathe('tas',x*.985,y*.985,[(3,34),(3,40),(0,42)],4,CREAM)
        for q in(.3,.7): x,y=a[0]+(b[0]-a[0])*q,a[1]+(b[1]-a[1])*q; e=((b[0]-a[0])/53*3.4,(b[1]-a[1])/53*3.4); K.window((x-e[0],y-e[1]),(x+e[0],y+e[1]),10,18,.6,'cam',(1.1,1.06,1.))
    for i in range(0,n,2): x,y=P[i]; K.lathe('moloz',x,y,[(17,0),(14.6,48),(17,51),(17,54),(0,54)],18,(1.08,1.04,.96),rep=3,sc=46); [K.box('tas',x+15*math.cos(c)-2,y+15*math.sin(c)-2,x+15*math.cos(c)+2,y+15*math.sin(c)+2,54,60,CREAM,30) for c in [2*pi*j/9 for j in range(9)]]
    K.lathe('moloz',0,0,[(38,2),(33,24),(31,82),(36,87),(36,93),(31,93),(31,89),(0,89)],28,(1.06,1.02,.94),rep=5,sc=50)
    for j in range(16): c=2*pi*j/16; K.box('tas',33.5*math.cos(c)-2.4,33.5*math.sin(c)-2.4,33.5*math.cos(c)+2.4,33.5*math.sin(c)+2.4,93,100,CREAM,30)
    for z in(34,60): 
        for c in(pi*.18,pi*.5,pi*.32): x,y=32.4*math.cos(c),32.4*math.sin(c); d=(-math.sin(c)*2.6,math.cos(c)*2.6); K.window((x+d[0],y+d[1]),(x-d[0],y-d[1]),z,z+11,1.,'cam',(1.12,1.08,1.))
    K.lathe('tas',0,0,[(20,89),(19,112),(21,114),(21,116)],20,(1.12,1.08,1.),rep=3); [K.box('tas',19.4*math.cos(c)-2,19.4*math.sin(c)-2,19.4*math.cos(c)+2,19.4*math.sin(c)+2,116,122,CREAM,30) for c in [2*pi*j/10 for j in range(10)]]; K.lathe('moloz',0,0,[(18,117),(0,117)],20,CREAM); B.banner(K,0,0,117,40,(1.2,.35,.3))
    K.f=raw
    if s==3:
        for c in(pi*.25,pi*.02,pi*.5): K=m.put(74*math.cos(c),74*math.sin(c),.75,c+pi/2 if 0 else 0,35); 
        K=m.put(); B.banner(K,P[0][0],P[0][1],54,34,(1.2,.35,.3)); B.banner(K,P[4][0],P[4][1],54,34,(1.2,.35,.3))
    else: works(K,((-34,44,34,44),(44,34,44,-34)),(18,38) if s==1 else (24,50,76),44); yard(m,((58,40),(30,62)))
def ulu_kulliye(m,s):
    K=m.put(); W=132; cut={1:14,2:44,3:999}[s]; K.box('kayrak',-W,-W,W,W,0,2.5,(1.06,1.03,.96),70); raw=clip(K,cut)
    for a,b,c,d in((-W,-W,W,-W+30),(-W,-W+30,-W+30,W),(W-30,-W+30,W,W-76)):          # rows of domed rooms round the court
        K.box('tas',a,b,c,d,2.5,28,CREAM,84); B.cornice(K,a,b,c,d,28,1.4,2); B.lead(K,a,b,c,d,28,1.4); v=c-a<d-b; n=round(max(c-a,d-b)/28)
        for i in range(n): q=(i+.5)/n; x,y=((a+c)/2,b+(d-b)*q) if v else (a+(c-a)*q,(b+d)/2); K.dome(x,y,29.4,11.5,2,0,n=16)
        if c==W and v: windows(K,(c,d),(c,b),8,20,5,6); windows(K,(a,d),(c,d),8,20,1,7)
    if a: windows(K,(-W,W),(-W+30,W),8,20,1,7)
    K.f=raw; K=m.put(4,6,1.06); raw=clip(K,cut/1.06); B.cami(K,lambda *a:0,5); K.f=raw
    K=m.put()
    if s<3: works(K,((-40,62,60,62),(66,54,66,-44)),(18,38) if s==1 else (24,50,76),60); yard(m,((-84,88),(20,104),(96,86),(-60,108)))
    else: [m.tree('servi',x,y,1.) for x,y in((-88,60),(-88,96),(96,100),(-70,116))]
    [m.tree('servi',x,y,1.1) for x,y in((-120,140),(140,-120))]
def buyuk_carsi(m,s):
    K=m.put(); X,Y_=118,92; cut={1:12,2:34,3:999}[s]; K.box('kayrak',-X-26,-Y_-14,X+26,Y_+34,0,1.6,(1.02,.99,.92),70); raw=clip(K,cut); t=(1.08,1.02,.9)
    K.box('tas',-X,-Y_,X,Y_,1.6,36,t,84); B.cornice(K,-X,-Y_,X,Y_,37); B.lead(K,-X,-Y_,X,Y_,37)
    for i in range(6):
        for j in range(4):
            if (i in(2,3)) and j in(1,2): continue
            K.dome(-X+20+i*39.2,-Y_+22+j*49.3,39,16.5,4,1,n=20)
    if s<3: [K.box('tas',-X+39.5*i-5,-Y_+46*j-5,-X+39.5*i+5,-Y_+46*j+5,1.6,60,(1.1,1.05,.95),40) for i in range(1,6) for j in range(1,4)]
    K.box('tas',-34,-40,34,40,37,58,t,84); B.cornice(K,-34,-40,34,40,59); B.lead(K,-34,-40,34,40,59); K.dome(0,0,61,30,9,1); windows(K,(-34,40),(34,40),44,55,4,6); windows(K,(34,40),(34,-40),44,55,5,6)
    for x in(-78,0,78):                                                             # the gates
        w=15 if x else 21; h=44 if x else 56; K.box('tas',x-w,Y_,x+w,Y_+9,1.6,h,(1.18,1.13,1.02),70); B.cornice(K,x-w,Y_,x+w,Y_+9,h+1,1.6); K.window((x-w*.5,Y_+9),(x+w*.5,Y_+9),1.6,h*.7,.7,'cam',(1.25,1.2,1.1)); K.hip('kursun',x-w,Y_,x+w,Y_+9,h+1,7,3); alem(K,x,Y_+4.5,h+8,.7)
    windows(K,(-X,Y_),(X,Y_),24,33,16,5) if 0 else [windows(K,(a,Y_),(b,Y_),20,31,3,6) for a,b in((-60,-24),(24,60),(-X,-96),(96,X))]
    K.box('tas',X,-13,X+9,13,1.6,48,(1.18,1.13,1.02),70); K.window((X+9,8),(X+9,-8),1.6,34,.7,'cam',(1.25,1.2,1.1)); K.hip('kursun',X,-13,X+9,13,49,7,3); windows(K,(X,Y_-6),(X,20),20,31,5,6); windows(K,(X,-20),(X,-Y_+6),20,31,5,6)
    K.f=raw; R=random.Random(4); C=[(1,.35,.3),(1.1,.95,.6),(.45,.8,1.3),(.6,1.2,.6)]
    if s==3:
        for i in range(9):
            x=-110+i*27; 
            if min(abs(x-g) for g in(-78,0,78))<16: continue
            K.f('kumas',[(x-10,Y_+22,13),(x+10,Y_+22,13),(x+10,Y_+6,22),(x-10,Y_+6,22)],None,C[i%4]); [pipe(K,'ahsap',(x+d,Y_+22,0),(x+d,Y_+22,13),.7,WOOD,None,6) for d in(-9,9)]
            for k in range(4): q=x-8+k*5; (sack if (i+k)%3 else jar)(K,q,Y_+16,.7,C[(i+k)%4])
        for y in(-70,-40,44,70): K.f('kumas',[(X+22,y+10,13),(X+22,y-10,13),(X+6,y-10,22),(X+6,y+10,22)],None,C[int(y)%4]); [crate(K,X+14,y-6+k*7,5,1.6) for k in range(3)]
    else: works(K,((-X,Y_+4,X,Y_+4),(X+4,Y_,X+4,-Y_)),(18,38) if s==1 else (22,46),X); yard(m,((-90,Y_+30),(-20,Y_+28),(60,Y_+30)))
def ulu_dokumhane(m,s):
    K=m.put(); BR=(1.0,.66,.54); W=116; cut={1:12,2:40,3:999}[s]; K.box('kayrak',-W-10,-W+6,W+10,W-6,0,1.6,(.98,.94,.88),70); raw=clip(K,cut)
    for k,(x0,x1) in enumerate(((-W,-42),(-34,34),(42,W))):                            # three casting halls side by side
        h=44 if k!=1 else 58; K.box('moloz',x0,-84,x1,26,1.6,h,BR,50); K.box('tas',x0-1,-85,x1+1,27,1.6,9,CREAM,84); B.cornice(K,x0,-84,x1,26,h+1); w=(x1-x0)/2; cx=(x0+x1)/2
        K.hip('kursun',x0,-84,x1,26,h+1,22,5,gable=.4); K.window((cx-14,26),(cx+14,26),1.6,34,.8,'altin',(1.1,1.05,.98)); K.window((cx-9,26),(cx+9,26),1.6,26,1.4,'altin',None)
        for y in(-66,-10): chimney(K,cx-w*.55,y,h-6,58 if k!=1 else 74,7.4,BR)
        windows(K,(cx+17,26),(x1,26),20,34,1,7); windows(K,(x0,26),(cx-17,26),20,34,1,7)
    windows(K,(W,20),(W,-80),16,32,6,8)
    K.f=raw
    if s==3:
        B.cannon(K,-86,62,58); B.cannon(K,-30,70,58); B.cannon(K,30,58,58); B.cannon(K,86,70,46); B.balls(K,2,92,3.6); B.balls(K,64,92,3.2); B.logs(K,-110,92,4,40,2.6); B.crane(K,104,44,60)
    else: works(K,((-W,34,W,34),(W+8,26,W+8,-84)),(18,38) if s==1 else (24,50),W); yard(m,((-84,72),(-20,70),(44,76),(96,64)))
WORKS=dict(su_kemeri=su_kemeri,deniz_hisari=deniz_hisari,ulu_kulliye=ulu_kulliye,buyuk_carsi=buyuk_carsi,ulu_dokumhane=ulu_dokumhane)
if __name__=='__main__':
    out=sys.argv[1]; A=dict(a.split('=') for a in sys.argv[2:] if '=' in a); ids=[a for a in sys.argv[2:] if '=' not in a] or [f'{w}_{i}' for w in WORKS for i in(1,2,3)]; os.makedirs(out,exist_ok=True); D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku1')+'/'
    for id_ in ids:
        try:
            t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=kit(D); W=Wood(K,S); n,s=id_.rsplit('_',1); WORKS[n](M(K,W),int(s)); K.build()
            g=bpy.data.meshes.new('g'); g.from_pydata([(-60,-60,0),(60,-60,0),(60,60,0),(-60,60,0)],[],[(0,1,2,3)]); o=bpy.data.objects.new('g',g); o.is_shadow_catcher=True; S.collection.objects.link(o)
            sahne(S,.35); camera(S,-215,-250,215,130,float(A.get('px',2)),f'{out}/{id_}.png',int(A.get('spp',24)),int(A.get('thr',2)),True); bpy.ops.render.render(write_still=True); print('oldu',id_,round(time.time()-t0,1),flush=True)
        except Exception: import traceback; print('HATA',id_,traceback.format_exc()[-700:],flush=True)
