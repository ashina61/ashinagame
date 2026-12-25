# The bandits' camp of the Akın, same sun and view as the town: b3/bin/python v40/akin.py <out dir> <spp> [names]
# zemin: the field with the trodden ground of the camp; cit_<0-7>[_y]: a stretch of palisade at 22.5 degrees each, whole and broken;
# savun_*: guard posts and the battery in a town's own streets, whole and in ruins (_y);
# yikik_*: fallen buildings of a town, moloz_*: a breach in its wall;
# kule, otag, cadir, ambar, topyeri, barut, ates and the first five in ruins (_y).
# ordu_*: what an army sets up before the battle: ota/cad (al, mavi), revir, metris_<0-7> and tabya_<0-7> looking towards k * 45 degrees.
import bpy,sys,os,math,random,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
import numpy as np
from kit import *; from arac import *; import kent as C, maket as MK, sur; from binalar import pipe; from isik import sahne
out,spp=sys.argv[1],int(sys.argv[2]); os.makedirs(out,exist_ok=True); D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'
W_,H_=574,958; PX=2.1                                             # the field in units of the town (1.5 of the film's), pixels for one
LOG=(1.75,1.25,.82); DARK=(1.0,.70,.46); WOOD=(1.7,1.2,.78); HIDE=((.46,.31,.19),(.36,.24,.15),(.56,.40,.25)); RED=(.50,.06,.05); BLACK=(.12,.10,.10); BONE=(1.3,1.2,1.0); SOOT=(.09,.08,.075)
def scene(): bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; return S,kit(D)
def cone(K,prof,n,colours,k=3,x=0,y=0):
    for (r0,z0),(r1,z1) in zip(prof,prof[1:]):
        for i in range(n):
            for j in range(k):
                a,b=-2*math.pi*(i+j/k)/n,-2*math.pi*(i+(j+1)/k)/n; s=lambda t:1-.05*math.sin(math.pi*t); ra,rb=s(j/k),s((j+1)/k); p=lambda r,q,t,z:(x+r*q*math.cos(t),y+r*q*math.sin(t),z); q=[p(r0,ra,a,z0),p(r0,rb,b,z0),p(r1,rb,b,z1),p(r1,ra,a,z1)]
                K.f('bez',q if r1>1e-3 else q[:3],None,colours[i%len(colours)])
def ropes(K,r,z,R,n): [(pipe(K,'bez',(r*math.cos(a),r*math.sin(a),z),(R*math.cos(a),R*math.sin(a),0),.3,(.8,.66,.45),None,4),pipe(K,'ahsap',(R*math.cos(a),R*math.sin(a),0),(R*1.02*math.cos(a),R*1.02*math.sin(a),4),.8,WOOD,None,5)) for a in[2*math.pi*(i+.5)/n for i in range(n)]]
def flap(K,r,h,w,a,t):
    c,n=math.cos(a),math.sin(a); p=lambda u,v,z:(u*c-v*n,u*n+v*c,z); K.f('bez',[p(r,-w,0),p(r,w,0),p(r*.96,w*.7,h*.8),p(r*.95,0,h),p(r*.96,-w*.7,h*.8)],None,(.04,.03,.03)); K.f('bez',[p(r+.3,w,0),p(r+5,w+5,0),p(r*.97,w*.75,h*.86)],None,t); K.f('bez',[p(r+5,-w-5,0),p(r+.3,-w,0),p(r*.97,-w*.75,h*.86)],None,t)
def skull(K,x,y,z,s=1.): K.lathe('bez',x,y,[(0,z-2.2*s),(1.6*s,z-1.6*s),(2.3*s,z),(1.8*s,z+1.6*s),(0,z+2.3*s)],9,BONE); [K.lathe('bez',x+d[0]*s,y+d[1]*s,[(.6*s,z-.3*s),(.6*s,z+.4*s),(0,z+.7*s)],6,BLACK) for d in((2.0,.7),(.7,2.0))]
def chest(K,x,y,s,open_=1,z=0): K.box('ahsap',x-s,y-s*.7,x+s,y+s*.7,z,z+s*.9,(1.1,.62,.34),20); [K.box('altin',x+a*s-.5,y-s*.72,x+a*s+.5,y+s*.72,z,z+s*.94,(1,1,1)) for a in(-.6,.6)]; open_ and (K.lathe('altin',x,y,[(s*.62,z+s*.9),(s*.4,z+s*1.2),(0,z+s*1.35)],10,(1.2,1.,.6)),K.box('ahsap',x-s,y-s*.8,x+s,y-s*.62,z+s*.9,z+s*1.8,(1.0,.56,.3),20))
def barrel(K,x,y,z=0,s=1.,t=(1.25,.82,.5)): K.lathe('ahsap',x,y,[(3.6*s,z),(4.6*s,z+5*s),(3.6*s,z+10*s),(0,z+10*s)],13,t); [K.lathe('demir',x,y,[(a*s,z+b*s),(a*s,z+(b+1)*s)],13,(3,3,3)) for a,b in((4.25,2),(4.25,7))]
def sack(K,x,y,z=0): K.lathe('bez',x,y,[(3.8,z),(4.6,z+2.6),(3.2,z+6),(1.1,z+7),(1.7,z+8.4),(0,z+8.2)],10,(1.2,1.0,.68))
def soot(K,r,n,R):                                                 # burnt ground, charred ends, ash
    for i in range(n): a=R.uniform(0,6.28); q=r*math.sqrt(R.random()); l=R.uniform(6,16); b=R.uniform(0,6.28); x,y=q*math.cos(a),q*math.sin(a); pipe(K,'ahsap',(x,y,1.2),(x+l*math.cos(b),y+l*math.sin(b),R.uniform(.8,7)),R.uniform(.9,1.9),R.choice(((.16,.12,.10),(.28,.20,.15),(.10,.09,.085))),None,6)
    K.lathe('bez',0,0,[(r*1.02,.1),(r*.8,.9),(r*.4,1.3),(0,1.5)],22,SOOT)
    for i in range(5): a=R.uniform(0,6.28); q=r*R.random()*.8; K.lathe('bez',q*math.cos(a),q*math.sin(a),[(3.4,.6),(2,2.2),(0,2.9)],8,(.30,.28,.26))
# --- the pieces: +u and +v are the sides one sees
def otag(K):
    cone(K,[(35,0),(34,22)],18,[HIDE[0],BLACK,RED]); cone(K,[(40,20),(25,36),(11,54),(2,66),(0,67)],18,[RED,BLACK]); cone(K,[(40.4,16),(40,20)],18,[(1.0,.62,.16)]); ropes(K,39,20,54,12); flap(K,35.4,21,7,0,RED); flap(K,35.4,21,7,-math.pi/2,RED)
    pipe(K,'ahsap',(0,0,60),(0,0,84),1.,WOOD,None,6); K.lathe('bez',0,0,[(0,82),(3.4,84),(3.8,87),(0,91)],9,BONE); [pipe(K,'bez',(0,0,86),(s*7,-s*7,92),1.1,BONE,.2,6) for s in(-1,1)]
    for x,y in((50,-12),(50,12)): pipe(K,'ahsap',(x,y,0),(x,y,30),1.2,DARK,None,6); skull(K,x,y,32)
    chest(K,40,34,5.5); chest(K,30,44,4.6)
def otag_y(K): R=random.Random(1); soot(K,38,34,R); cone(K,[(33,1),(24,9),(9,12),(0,8)],13,[SOOT,(.24,.07,.06),(.2,.16,.13)]); [pipe(K,'ahsap',(x,y,0),(x*.6,y*.6,h),1.6,(.18,.13,.1),None,6) for x,y,h in((30,8,26),(-22,20,20),(-6,-28,30),(16,-24,14))]
def cadir(K): i=1; cone(K,[(19,0),(18,8)],11,[HIDE[i]]); cone(K,[(20.6,7),(12,20),(1.6,33),(0,34)],11,[HIDE[i],HIDE[0],HIDE[2]]); ropes(K,20,7.8,28,8); flap(K,19.2,10.5,4.6,0,HIDE[2]); flap(K,19.2,10.5,4.6,-math.pi/2,HIDE[2]); [pipe(K,'ahsap',(0,0,31),(a,b,42),.8,DARK,None,5) for a,b in((3,2),(-3,1),(0,-3))]
def cadir_y(K): R=random.Random(2); soot(K,19,14,R); cone(K,[(17,.6),(11,6),(3,6),(0,3)],9,[SOOT,(.24,.18,.13)]); pipe(K,'ahsap',(4,-3,0),(9,-9,20),1.2,(.18,.13,.1),None,6)
def ambar(K):
    K.box('ahsap',-25,-20,25,20,0,2.6,WOOD,30); [K.box('ahsap',a,b,c,d,2.6,25,LOG,30) for a,b,c,d in((-25,-20,25,-18),(-25,-20,-23,20))]
    for x in(-23,0,23): [K.box('ahsap',x-1.5,y-1.5,x+1.5,y+1.5,0,27 if y>0 else 33,DARK,20) for y in(-18,18)]
    K.f('saz' if 'saz' in K.tex else 'bez',[(-29,24,25.4),(29,24,25.4),(29,-24,37),(-29,-24,37)],None,(.62,.43,.21)); K.f('bez',[(-29,-24,35.4),(29,-24,35.4),(29,24,23.8),(-29,24,23.8)],None,(.3,.22,.15)); [K.f('bez',[(29,24,23.6),(29,-24,35.2),(29,-24,37),(29,24,25.4)],None,(.7,.5,.3)),K.f('bez',[(-29,24,23.6),(29,24,23.6),(29,24,25.4),(-29,24,25.4)],None,(.7,.5,.3))]
    for i in range(6): y=-22+i*8.6; pipe(K,'ahsap',(-30,y,37-(y+24)*.2417),(30,y,37-(y+24)*.2417),.7,DARK,None,5)
    chest(K,-13,10,6,z=2.6); chest(K,6,12,7,z=2.6); [sack(K,x,y,2.6) for x,y in((17,9),(18,1),(-3,2))]; barrel(K,33,8); barrel(K,34,-4); sack(K,10,29); sack(K,18,28); K.lathe('altin',2,27,[(4.6,0),(3,2),(0,3)],10,(1.2,1.,.6)); chest(K,-10,29,5.)
def ambar_y(K): R=random.Random(4); soot(K,27,26,R); [K.box('ahsap',x-1.4,y-1.4,x+1.4,y+1.4,0,h,(.16,.12,.1),20) for x,y,h in((-23,-18,22),(0,-18,13),(23,-18,17),(-23,18,8))]; barrel(K,30,10,0,1,(.4,.28,.2)); K.lathe('altin',8,24,[(3,0),(2,1.4),(0,2)],9,(1.2,1.,.6))
def kule(K):
    H=66; g=lambda z:15-5.*z/H; c=lambda sx,sy,z:(sx*g(z),sy*g(z),z)
    for a in((-1,-1),(1,-1),(-1,1),(1,1)): pipe(K,'ahsap',c(*a,0),c(*a,H),2.1,LOG,None,7)
    for z0,z1 in((6,34),(34,62)):
        for p,q in(((-1,1),(1,1)),((1,1),(1,-1)),((-1,-1),(1,-1)),((-1,1),(-1,-1))): pipe(K,'ahsap',c(*p,z0),c(*q,z1),1.1,DARK,None,5); pipe(K,'ahsap',c(*q,z0),c(*p,z1),1.1,DARK,None,5); pipe(K,'ahsap',c(*p,z1),c(*q,z1),1.3,LOG,None,6)
    K.box('ahsap',-15,-15,15,15,H,H+2.6,WOOD,24); [K.box('ahsap',a,b,c_,d,H+2.6,H+12,LOG,24) for a,b,c_,d in((-15,-15,15,-13.4),(-15,13.4,15,15),(-15,-15,-13.4,15),(13.4,-15,15,15))]; [K.box('ahsap',x-1.2,y-1.2,x+1.2,y+1.2,H+2.6,H+27,DARK,20) for x in(-13.4,13.4) for y in(-13.4,13.4)]
    n=4; r=22; z=H+26; P=[(-19,-19,z),(19,-19,z),(19,19,z),(-19,19,z)]; [K.f('bez',[P[(i+1)%4],P[i],(0,0,z+15)],None,(.62,.43,.21) if i in(1,2) else (.5,.34,.17)) for i in range(4)]; K.f('bez',P,None,(.25,.18,.12)); pipe(K,'ahsap',(0,0,z+12),(0,0,z+32),.9,WOOD,None,6); K.f('bez',[(0,0,z+31),(9,9,z+28),(0,0,z+20)],None,RED); K.f('bez',[(0,0,z+20),(9,9,z+28),(0,0,z+31)],None,RED)
    [pipe(K,'ahsap',(17,s*3,0),(12.6,s*3,H),.8,WOOD,None,5) for s in(-1,1)]; [pipe(K,'ahsap',(17-4.4*i/11,-3,H*i/11),(17-4.4*i/11,3,H*i/11),.6,WOOD,None,5) for i in range(1,11)]; barrel(K,22,-14,0,.9); [K.lathe('moloz',12*a+4,12*b+4,[(3.4,0),(2.6,3),(0,4)],7,(.9,.85,.8)) for a,b in((1,1),(1,-1),(-1,1))]
def kule_y(K): R=random.Random(5); soot(K,21,20,R); [pipe(K,'ahsap',(x,y,0),(x*.9+q,y*.9,h),2.1,(.2,.15,.11),None,7) for x,y,h,q in((-15,-15,28,2),(15,-15,16,-2),(-15,15,11,3),(15,15,7,0))]; [pipe(K,'ahsap',(a,b,2),(c_,d,5),1.9,(.35,.25,.17),None,7) for a,b,c_,d in((-24,6,20,22),(4,-20,30,-4))]
def topyeri(K):
    for i in range(11):                                             # gabions round the gun, open behind
        a=-math.pi*.62+i*math.pi*1.24/10+math.pi/4+math.pi/2*0; x,y=25*math.cos(a),25*math.sin(a); K.lathe('ahsap',x,y,[(5.6,0),(6.2,7),(5.6,14),(0,14)],12,(1.7,1.25,.72)); K.lathe('toprak',x,y,[(5.2,14),(3,16.4),(0,17)],10,(.9,.8,.7)); K.lathe('ahsap',x,y,[(6.2,4),(6.2,5)],12,DARK); K.lathe('ahsap',x,y,[(6.2,9.6),(6.2,10.6)],12,DARK)
    K.box('ahsap',-15,-15,15,15,0,1.6,WOOD,24); K.lathe('ahsap',0,0,[(9,1.6),(9,7),(0,7)],16,DARK); pipe(K,'bakir',(-10,-2,14),(20,8,24),4.4,(.86,1.3,1.15),3.4,14); pipe(K,'bakir',(17.6,7.2,23.2),(20.4,8.2,24.2),4.8,(.86,1.3,1.15),None,14); pipe(K,'cam',(20.4,8.2,24.2),(20.8,8.3,24.3),2.6,(1,1,1),None,12); [K.box('ahsap',-9,-1+s*6-1.2,9,-1+s*6+1.2,7,17,(1.0,.62,.4),20) for s in(-1,1)]
    [K.lathe('demir',x,y,[(0,z-2.4),(2.4,z),(0,z+2.4)],9,(1,1,1)) for x,y,z in((-20,10,2.4),(-24.6,10,2.4),(-22,14,2.4),(-22,11.4,6))]; barrel(K,-20,-10)
def topyeri_y(K): R=random.Random(6); soot(K,25,16,R); [K.lathe('ahsap',25*math.cos(a),25*math.sin(a),[(5.6,0),(6,5),(4,h),(0,h-2)],11,(.42,.31,.2)) for a,h in((-.9,9),(0.1,6),(.9,11),(1.9,7))]; pipe(K,'bakir',(-12,4,4),(17,-6,5),4.2,(.4,.55,.5),3.3,12)
def barut(K): [barrel(K,x,y,z,1.15,(1.35,.45,.3)) for x,y,z in((-6,-5,0),(6,-6,0),(-1,6,0),(0,-2,11.5))]; pipe(K,'bez',(0,-2,23),(5,3,27),.4,(1.2,1.1,.9),None,5)
def ates(K):
    [pipe(K,'ahsap',(11*math.cos(a),11*math.sin(a),0),(0,0,28),.9,DARK,None,6) for a in(.5,2.6,4.7)]; pipe(K,'demir',(0,0,28),(0,0,16),.4,(4,4,4),None,5); K.lathe('demir',0,0,[(3,6.5),(7,8.5),(8,12.5),(6.9,16),(7.6,16.8),(6.7,16.6),(0,15.6)],16,(1.6,1.6,1.6)); [pipe(K,'ahsap',(8*math.cos(a),8*math.sin(a),.8),(1,1,2.8),1.3,(.4,.26,.18),None,6) for a in(.2,1.4,2.7,3.9,5.1)]; [K.lathe('moloz',9.6*math.cos(a),9.6*math.sin(a),[(2.3,0),(1.9,2.),(0,2.6)],7,(.9,.85,.8)) for a in[i*.63 for i in range(10)]]; K.lathe('bez',0,0,[(5,1.2),(3.4,3.6),(0,5.4)],8,(3.4,1.2,.2)); [pipe(K,'ahsap',(a,b,2),(c_,d,2),2.6,LOG,None,8) for a,b,c_,d in((-22,-8,-20,14),(-4,22,18,19))]
CL=38.                                                             # one stretch of palisade
def cit(K,i,broken=0):
    R=random.Random(i*7+broken); t=i*math.pi/8; n=9; P=lambda s,o=0.:uv(s*math.cos(t)-o*math.sin(t),s*math.sin(t)+o*math.cos(t))
    for j in range(n):
        s=(j+.5-n/2)*CL/n+R.uniform(-.4,.4); u,v=P(s,R.uniform(-.8,.8)); h=R.uniform(23,30); q=R.uniform(.82,1.12); T=(LOG[0]*q,LOG[1]*q,LOG[2]*q); r=R.uniform(2.2,2.7)
        if not broken: K.lathe('ahsap',u,v,[(r,0),(r*.94,h),(0,h+6)],8,T)
        elif R.random()<.62: K.lathe('ahsap',u,v,[(r,0),(r*.9,R.uniform(2,9)),(0,R.uniform(4,10))],8,(T[0]*.7,T[1]*.7,T[2]*.7))
    if not broken: a,b=P(-CL/2,3.),P(CL/2,3.); [pipe(K,'ahsap',(*a,z),(*b,z+R.uniform(-1,1)),1.1,DARK,None,6) for z in(9,19)]; a,b=P(-CL/2,-3.),P(CL/2,-3.); pipe(K,'ahsap',(*a,14),(*b,14),1.1,DARK,None,6)
    else:
        for _ in range(4): s,o,w=R.uniform(-14,14),R.uniform(-12,12),R.uniform(0,3.1); a=P(s,o); l=R.uniform(12,24); pipe(K,'ahsap',(*a,2),(a[0]+l*math.cos(w),a[1]+l*math.sin(w),R.uniform(1.8,5)),2.1,(LOG[0]*.85,LOG[1]*.85,LOG[2]*.85),None,7)
def kapi(K):                                                         # the gate, two stretches wide, towards the road
    P=lambda s,o=0.:uv(s,o); [pipe(K,'ahsap',(*P(s),0),(*P(s),44),3.4,LOG,3.0,9) for s in(-35,35)]; pipe(K,'ahsap',(*P(-41),39),(*P(41),39),2.4,LOG,None,8); pipe(K,'ahsap',(*P(-39),33),(*P(39),33),1.4,DARK,None,6)
    for j in range(13): s=-31.5+j*5.25; h=25+3*math.sin(j*1.7); K.lathe('ahsap',*P(s),[(2.6,1),(2.5,h),(0,h+3)],7,(1.45,1.0,.64))
    [pipe(K,'ahsap',(*P(a,3),z0),(*P(b,3),z1),1.2,DARK,None,6) for a,b,z0,z1 in((-32,-2,7,7),(2,32,7,7),(-32,-2,21,21),(2,32,21,21),(-32,-2,7,21),(32,2,7,21))]; K.box('demir',*P(-2,3.6),P(-2,3.6)[0]+2,P(-2,3.6)[1]+2,12,15,(2,2,2)); skull(K,*P(0,2),40,1.5); [skull(K,*P(s,1),45,1.) for s in(-35,35)]; [K.f('bez',[(*P(s-5,3),38),(*P(s+5,3),38),(*P(s+4,3),20),(*P(s,3),16),(*P(s-4,3),20)],None,RED) for s in(-22,22)]
def kapi_y(K): R=random.Random(9); P=lambda s,o=0.:uv(s,o); pipe(K,'ahsap',(*P(-35),0),(*P(-34),27),3.4,LOG,3.0,9); pipe(K,'ahsap',(*P(35),0),(*P(36),11),3.4,LOG,2.4,9); [pipe(K,'ahsap',(*P(a,b),2),(*P(c,d),4),2.3,(1.2,.84,.54),None,7) for a,b,c,d in((-30,14,6,22),(-8,-10,28,-3),(12,16,30,4),(-26,-6,-12,16),(2,2,20,26))]
# --- a town in ruins: buildings that fell and the rubble of its wall
TILE=((.52,.47,.44),(.36,.33,.31),(.66,.58,.52)); STONE=(.90,.83,.72)
def wreck(K,h,R,dome=0,n=1.):
    """Broken walls round a court (h: half its side), the roof fallen in between."""
    K.lathe('bez',0,0,[(h*1.12,.1),(h*.7,.8),(0,1.4)],24,(.20,.18,.16)); T=9*n
    def wall(x0,y0,x1,y1,top):
        L=math.hypot(x1-x0,y1-y0); k=max(3,round(L/9)); z=top*R.uniform(.5,1)
        for i in range(k):
            z=max(4,min(top,z+R.uniform(-.34,.30)*top)); a,b=i/k,(i+1)/k; xa,ya,xb,yb=x0+(x1-x0)*a,y0+(y1-y0)*a,x0+(x1-x0)*b,y0+(y1-y0)*b; q=R.uniform(.62,.95); t=T/2
            K.box('moloz',min(xa,xb)-(t if x0==x1 else 0),min(ya,yb)-(t if y0==y1 else 0),max(xa,xb)+(t if x0==x1 else 0),max(ya,yb)+(t if y0==y1 else 0),0,z,(STONE[0]*q,STONE[1]*q,STONE[2]*q),46.)
            if R.random()<.7: x,y=(xa+xb)/2+R.uniform(-3,3),(ya+yb)/2; e=R.uniform(2,6); K.lathe('moloz',x,y,[(t*1.05,z-1),(t*.8,z+e*.7),(t*.3,z+e),(0,z+e)],5,(STONE[0]*q,STONE[1]*q,STONE[2]*q),sc=30)
    H=34*n; wall(-h,-h,h,-h,H*1.25); wall(-h,-h,-h,h,H*1.25); wall(-h,h,h,h,H*.62); wall(h,-h,h,h,H*.62); wall(-h*.1,-h,-h*.1,h*.5,H*.9)
    for _ in range(int(34*n*h/70)):                                  # tiles in heaps
        a,b=R.uniform(-h,h)*.86,R.uniform(-h,h)*.86; r=R.uniform(6,19)*n; K.lathe('kiremit' if 'kiremit' in K.tex else 'bez',a,b,[(r,.5),(r*.72,r*.2),(r*.3,r*.34),(0,r*.36)],7,tuple(c*R.uniform(.55,.95) for c in R.choice(TILE)),sc=26)
    for _ in range(int(20*h/70)):                                    # burnt beams, leaning and lying
        a,b,w=R.uniform(-h,h)*.8,R.uniform(-h,h)*.8,R.uniform(0,6.28); l=R.uniform(20,48)*n; pipe(K,'ahsap',(a,b,3),(a+l*math.cos(w),b+l*math.sin(w),R.choice((5,8,26*n,34*n))),1.9*n,R.choice(((.18,.13,.10),(.34,.24,.17),(.11,.09,.08))),None,6)
    for _ in range(int(46*h/70)):                                    # stones thrown out of the court
        a=R.uniform(0,6.28); d=h*R.uniform(.7,1.32); r=R.uniform(2,6.5)*n; q=R.uniform(.6,.95); K.lathe('moloz',d*math.cos(a),d*math.sin(a),[(r*1.2,-1),(r,r*.6),(0,r*1.1)],R.randint(5,7),(STONE[0]*q,STONE[1]*q,STONE[2]*q),sc=30)
    if dome:                                                          # a lead dome that came down whole, cracked, on its side
        for x,y,r in((h*.30,h*.28,dome),(-h*.45,-h*.30,dome*.7)): K.lathe('kursun' if 'kursun' in K.tex else 'bez',x,y,[(r*math.cos(i*math.pi/16),2+r*.72*math.sin(i*math.pi/16)) for i in range(7)],20,(.55,.55,.56)); K.lathe('bez',x,y,[(r*.40,2+r*.70),(0,2+r*.5)],14,(.07,.06,.06))
def yikik_0(K): wreck(K,74,random.Random(3))
def yikik_1(K): wreck(K,74,random.Random(11),24)
def yikik_divan(K): wreck(K,140,random.Random(5),40,1.35)
def yikik_liman(K):
    c=math.sqrt(.5); K.warp=lambda a,b:(a*c+b*c,-a*c+b*c); wreck(K,66,random.Random(8)); K.warp=None
def moloz(K,seed):
    """What a breach leaves of the town wall."""
    R=random.Random(seed); K.lathe('toprak',0,0,[(58,.1),(40,5),(18,10),(0,11)],22,(.80,.74,.62))
    for _ in range(120): a=R.uniform(0,6.28); d=62*math.sqrt(R.random()); r=R.uniform(3,10)*(1.15-d/90); q=R.uniform(.62,1.0); z=max(0,11-d*.2); x,y=d*math.cos(a),d*math.sin(a); K.lathe('moloz',x,y,[(r*1.15,z-1),(r,z+r*.6),(r*.3,z+r*1.05),(0,z+r*1.05)],R.randint(5,7),(STONE[0]*q,STONE[1]*q,STONE[2]*q),sc=30)
    for _ in range(9): a=R.uniform(0,6.28); d=R.uniform(8,48); w=R.uniform(0,3.1); x,y=d*math.cos(a),d*math.sin(a); s=R.uniform(6,11); K.box('moloz',x-s,y-s*.6,x+s,y+s*.6,0,R.uniform(9,19),(.80,.75,.65),46.)
def moloz_0(K): moloz(K,1)
def moloz_1(K): moloz(K,2)
def moloz_2(K): moloz(K,7)
# --- what a town keeps in its own streets: guard posts and a battery (savun_*), units of the town
QUOIN=(1.0,.94,.84); RUBBLE=(.98,.91,.80); PLANK=(1.05,.72,.46)
def slit(K,a,b,z0,z1): K.window(a,b,z0,z1,.3,'cam',(.42,.31,.22))
def posts_(K,h,z0,z1,r=1.5,t=DARK,mid=0): [K.box('ahsap',x-r,y-r,x+r,y+r,z0,z1,t,20) for x in((-h,0,h) if mid else (-h,h)) for y in((-h,0,h) if mid else (-h,h)) if abs(x)+abs(y)>0]
def savun_karakol_1(K):
    """The first post: a boarded timber tower on a footing of rubble."""
    K.box('moloz',-18,-18,18,18,0,11,RUBBLE,46); K.box('kayrak',-19,-19,19,19,11,12.6,(.95,.9,.82),40)
    K.box('ahsap',-14,-14,14,14,12.6,50,PLANK,26); posts_(K,14,12.6,50,1.7,(.62,.42,.27))
    for z in(24,37): K.box('ahsap',-15,-15,15,15,z,z+2.2,(.62,.42,.27),26)
    K.f('ahsap',[(14.4,5,12.6),(14.4,-5,12.6),(14.4,-5,29),(14.4,5,29)],[(0,0),(.3,0),(.3,.5),(0,.5)],(.36,.25,.17)); slit(K,(-3,14.2),(3,14.2),40,47); slit(K,(14.2,3),(14.2,-3),40,47)
    K.box('ahsap',-20,-20,20,20,50,53,(.8,.56,.36),26)
    for a in(-13,0,13): pipe(K,'ahsap',(a,14,41),(a,19.4,50),1.1,DARK,None,6); pipe(K,'ahsap',(14,a,41),(19.4,a,50),1.1,DARK,None,6)
    for a,b,c,d in((-20,-20,20,-18.4),(-20,18.4,20,20),(-20,-20,-18.4,20),(18.4,-20,20,20)): K.box('ahsap',a,b,c,d,53,62,PLANK,26)
    posts_(K,18.4,53,74,1.3,DARK,1); K.box('ahsap',-14,-14,14,14,53,53.6,(.3,.2,.14),26); K.hip('kiremit',-19,-19,19,19,74,15,4,(1,1,1)); alem(K,0,0,88,.8)
    pipe(K,'ahsap',(-9,25,0),(-9,15,50),.9,WOOD,None,5); pipe(K,'ahsap',(-15,25,0),(-15,15,50),.9,WOOD,None,5); [pipe(K,'ahsap',(-15,25-i*.9,4.5*i+3),(-9,25-i*.9,4.5*i+3),.6,WOOD,None,5) for i in range(10)]; barrel(K,24,10); sack(K,23,20)
def savun_karakol_2(K):
    """The later one: a stone tower, the guard room of timber and plaster juts out over it."""
    K.box('tas',-21,-21,21,21,0,6,QUOIN,70); K.box('moloz',-19,-19,19,19,6,52,RUBBLE,46)
    for x in(-19,19):
        for y in(-19,19):
            for i in range(6): q=5.4 if i%2 else 3.6; w=9-q; K.box('tas',x-(w if x>0 else .6),y-(q if y>0 else .6),x+(.6 if x>0 else w),y+(.6 if y>0 else q),6+i*7.7,6+i*7.7+7.2,QUOIN,60)
    K.box('tas',-20.4,-20.4,20.4,20.4,31,33.4,QUOIN,70)
    a=6; K.f('tas',[(19.4,a+2.4,6),(19.4,-a-2.4,6),(19.4,-a-2.4,24),(19.4,-a*.5,28.6),(19.4,a*.5,28.6),(19.4,a+2.4,24)],[(0,0),(.3,0),(.3,.4),(.2,.5),(.1,.5),(0,.4)],QUOIN); K.f('ahsap',[(19.9,a,6),(19.9,-a,6),(19.9,-a,22),(19.9,-a*.45,25.6),(19.9,a*.45,25.6),(19.9,a,22)],[(0,0),(.3,0),(.3,.4),(.2,.5),(.1,.5),(0,.4)],(.42,.27,.17))
    for z0,z1 in((14,24),(39,48)):
        for c in(-8,8) if z0>20 else (0,): slit(K,(c-1.5,19.2),(c+1.5,19.2),z0,z1)
    for c in(-8,8): slit(K,(19.2,c+1.5),(19.2,c-1.5),39,48)
    for c in(-18,-6,6,18): pipe(K,'ahsap',(c,18.6,46),(c,25,54.4),1.4,DARK,None,6); pipe(K,'ahsap',(18.6,c,46),(25,c,54.4),1.4,DARK,None,6)
    K.box('ahsap',-26,-26,26,26,54,57,(.72,.5,.33),26); K.box('siva',-24.4,-24.4,24.4,24.4,57,79,(1.1,1.03,.9),60); posts_(K,24.2,57,79,1.5,(.6,.4,.26)); K.box('ahsap',-25,-25,25,25,65.6,67,(.6,.4,.26),26)
    for c in(-14,0,14): K.window((c-3.6,24.5),(c+3.6,24.5),68.4,77,.4,'cam',(.5,.35,.23)); K.window((24.5,c+3.6),(24.5,c-3.6),68.4,77,.4,'cam',(.5,.35,.23))
    K.hip('kiremit',-24,-24,24,24,79,17,6,(1,1,1)); alem(K,0,0,95,1.); K.box('tas',19,-13,31,13,0,2.6,QUOIN,60); barrel(K,30,20); barrel(K,24,26); K.lathe('demir',34,-9,[(1.6,0),(.8,2),(.7,20),(2.2,21),(2.6,26),(0,30)],8,(1.6,1.6,1.6))
def tabya_ring(K,front):
    n=22
    for i in range(n):
        m=2*math.pi*(i+.5)/n; near=math.cos(m-math.pi/4)>0
        if near!=front: continue
        a0,a1=[2*math.pi*(i+q)/n for q in(0,1)]; h=6.5 if i%4==1 else 12.5; ri,ro=37,44; P=[(r*math.cos(t),r*math.sin(t)) for r,t in((ro,a0),(ro,a1),(ri,a1),(ri,a0))]; q=.94+.1*((i*7)%5)/5; t=(RUBBLE[0]*q,RUBBLE[1]*q,RUBBLE[2]*q)
        for j in range(4): A,B=P[j],P[(j+1)%4]; K.wall('moloz',B,A,0,h,t,46.)
        ri-=.9; ro+=.9; P=[(r*math.cos(t_),r*math.sin(t_)) for r,t_ in((ro,a0),(ro,a1),(ri,a1),(ri,a0))]; K.f('tas',[(*p,h+1.8) for p in P][::-1],[(p[0]/60,p[1]/60) for p in P][::-1],QUOIN); [K.wall('tas',P[(j+1)%4],P[j],h,h+1.8,QUOIN,60.) for j in range(4)]
def savun_tabya(K):
    """A battery in the street: a paved stand within a breastwork of cut stone, its far half. The game puts the gun into it."""
    K.lathe('tas',0,0,[(46,0),(46,1.2),(0,1.4)],36,(.80,.74,.64),4); K.lathe('toprak',0,0,[(30,1.4),(29,1.9),(0,2.0)],30,(.80,.70,.56)); tabya_ring(K,False)
    barrel(K,-29,8,1.4,1.1,(1.2,.55,.34)); barrel(K,-30,-3,1.4,1.1,(1.2,.55,.34)); [K.lathe('demir',x,y,[(0,z-2.4),(2.4,z),(0,z+2.4)],9,(1.2,1.2,1.2)) for x,y,z in((8,-29,3.6),(13,-28,3.6),(3,-30,3.6),(10.5,-28.5,7.4),(5.5,-29.5,7.4))]
def savun_tabya_on(K): tabya_ring(K,True)                                          # its near half, over the gun's crew
def savun_karakol_y(K): R=random.Random(21); moloz_(K,R,30,60,.75); [pipe(K,'ahsap',(x,y,3),(x+R.uniform(-24,24),y+R.uniform(-24,24),R.uniform(4,24)),1.6,R.choice(((.18,.13,.10),(.34,.24,.17))),None,6) for x,y in [(R.uniform(-16,16),R.uniform(-16,16)) for _ in range(11)]]; [K.box('moloz',a,b,c,d,0,h,(RUBBLE[0]*.82,RUBBLE[1]*.8,RUBBLE[2]*.78),46.) for a,b,c,d,h in((-19,-19,-13,4,30),(-19,-19,3,-13,22),(-19,4,-13,17,13),(12,-19,19,-10,12))]; [K.lathe('kiremit',R.uniform(-18,18),R.uniform(-18,18),[(q,.5),(q*.6,q*.24),(0,q*.36)],7,tuple(c*R.uniform(.6,1) for c in R.choice(TILE)),sc=26) for q in(9,11,8,12,7)]
def savun_tabya_y(K): R=random.Random(23); moloz_(K,R,36,70,.7); K.lathe('bez',0,0,[(26,.4),(12,3),(0,3.4)],18,SOOT); pipe(K,'bakir',(-16,6,5),(15,-3,8),3.8,(.5,.6,.55),3.,12); [pipe(K,'ahsap',(x,y,2),(x+R.uniform(-15,15),y+R.uniform(-15,15),R.uniform(2,10)),1.5,(.24,.17,.12),None,6) for x,y in((-10,-10),(8,12),(14,-8),(-18,14),(2,-18))]
def moloz_(K,R,r,n,k):
    K.lathe('toprak',0,0,[(r*1.05,.1),(r*.7,3),(r*.3,6),(0,6.6)],20,(.70,.63,.52))
    for _ in range(n): a=R.uniform(0,6.28); d=r*1.1*math.sqrt(R.random()); s=R.uniform(3,8)*k*(1.1-d/r*.4); q=R.uniform(.6,.98); z=max(0,6-d*.2); x,y=d*math.cos(a),d*math.sin(a); K.lathe('moloz',x,y,[(s*1.15,z-1),(s,z+s*.6),(s*.3,z+s*1.05),(0,z+s*1.05)],R.randint(5,7),(STONE[0]*q,STONE[1]*q,STONE[2]*q),sc=30)
# --- the camp of an army before the battle
CREAM=(1.35,1.22,.98); AL=(.74,.085,.07); MAVI=(.10,.21,.48); ALTIN=(1.5,1.05,.35); YESIL=(.16,.42,.22)
def drum(K,x,y,r,z0,z1,n,cols,k=4): cone(K,[(r,z0),(r*.985,z1)],n,cols,k,x,y)
def alem(K,x,y,z,s=1.): K.lathe('altin',x,y,[(1.4*s,z),(2.6*s,z+2.4*s),(1.*s,z+4.6*s),(1.8*s,z+7*s),(.4*s,z+9*s),(0,z+13*s)],12,(1.2,1.,.7))
def valance(K,x,y,r,z,h,n,cols):                                     # the scalloped edge that hangs from the roof
    for i in range(n):
        a,b=-2*math.pi*i/n,-2*math.pi*(i+1)/n; m=(a+b)/2; p=lambda t,q:(x+r*math.cos(t),y+r*math.sin(t),q); K.f('bez',[p(a,z),p(a,z-h*.55),p(m,z-h),p(b,z-h*.55),p(b,z)][::-1],None,cols[i%len(cols)])
def door_(K,x,y,r,h,w,a,t):
    c,n=math.cos(a),math.sin(a); p=lambda u,v,z:(x+u*c-v*n,y+u*n+v*c,z); f=lambda q,t:K.f('bez',q,None,t)
    f([p(r+.5,-w,0),p(r+.5,w,0),p(r+.4,w,h*.72),p(r+.2,0,h),p(r+.4,-w,h*.72)],(.05,.035,.03)); f([p(r+.8,w,0),p(r+6,w+6,0),p(r+.6,w*.8,h*.84)],t); f([p(r+6,-w-6,0),p(r+.8,-w,0),p(r+.6,-w*.8,h*.84)],t); [tube_(K,[p(r+.7,s*w,0),p(r+.6,s*w,h*.72),p(r+.4,0,h)]) for s in(-1,1)]
def tube_(K,P,r=.55,t=ALTIN): [pipe(K,'bez',a,b,r,t,None,5) for a,b in zip(P,P[1:])]
def ordu_ota(K,T):
    """The commander's pavilion: a great round tent with its porch, inside a wall of cloth."""
    D_=tuple(c*.62 for c in T); W=64
    def screen(P,n):
        for (x0,y0),(x1,y1) in zip(P,P[1:]):
            for i in range(n):
                f=lambda q:(x0+(x1-x0)*q,y0+(y1-y0)*q); a,b=f(i/n),f((i+1)/n); c=T if i%2 else CREAM; q=[(*a,0),(*b,0),(*b,17),(*a,17)]; K.f('bez',q,None,c); q=[(a[0]+.3,a[1]+.3,12.6),(b[0]+.3,b[1]+.3,12.6),(b[0]+.3,b[1]+.3,15.4),(a[0]+.3,a[1]+.3,15.4)]; K.f('bez',q,None,ALTIN); m=f((i+.5)/n); K.f('bez',[(m[0]+.3,m[1]+.3,1.6),(*[v+.3 for v in f((i+.8)/n)],6.5),(m[0]+.3,m[1]+.3,11.4),(*[v+.3 for v in f((i+.2)/n)],6.5)],None,T if c is CREAM else CREAM); pipe(K,'ahsap',(*a,0),(*a,20.5),.75,WOOD,None,6); ball_(K,*a,21,1.2)
    screen([(38,-W),(-W,-W),(-W,38)],9); screen([(W,-W+26),(W,-W),(38,-W)],2); screen([(-W,38),(-W,W),(-W+26,W)],2)
    x=y=-8; K.lathe('bez',x,y,[(50,.2),(0,.4)],30,(.62,.12,.10) if T is AL else (.12,.17,.32)); drum(K,x,y,40,0,25,24,[CREAM,T]); R_=[(46,24),(33,38),(18,56),(5,76),(1.2,82)]; cone(K,[*R_,(0,82.5)],24,[T,D_],4,x,y); valance(K,x,y,46.2,24.6,7.5,40,[ALTIN,YESIL if T is AL else CREAM])
    for i in range(24):                                               # gilt seams, and an arch sewn on every panel of the wall
        a=-2*math.pi*i/24; [pipe(K,'bez',(x+r0*1.004*math.cos(a),y+r0*1.004*math.sin(a),z0+.3),(x+r1*1.004*math.cos(a),y+r1*1.004*math.sin(a),z1+.3),.42,ALTIN,None,4) for (r0,z0),(r1,z1) in zip(R_[:4],R_[1:4])]; m=a-math.pi/24; w_=.082; p=lambda q,z:(x+40.7*math.cos(m+q),y+40.7*math.sin(m+q),z); K.f('bez',[p(w_,2),p(w_,12),p(w_*.7,16),p(0,18.6),p(-w_*.7,16),p(-w_,12),p(-w_,2)],None,T if i%2==0 else ALTIN); K.f('bez',[(x+41*math.cos(m+q),y+41*math.sin(m+q),z) for q,z in((w_*.5,5),(0,14),(-w_*.5,5))],None,CREAM if i%2==0 else D_)
    alem(K,x,y,81,1.5)
    for a in(0,math.pi/2):                                             # the porch on two sides
        c,n=math.cos(a),math.sin(a); p=lambda u,v,z:(x+u*c-v*n,y+u*n+v*c,z); door_(K,x,y,40,23,8,a,T)
        for q,t in(([p(41,-15,27),p(41,15,27),p(68,15,23),p(68,-15,23)],T),([p(68,-15,23),p(68,15,23),p(68,15,19),p(68,-15,19)],ALTIN),([p(41,15,27),p(68,15,23),p(68,15,19),p(41,15,23)],ALTIN),([p(41,-15,27),p(68,-15,23),p(68,-15,19),p(41,-15,23)],ALTIN)): K.f('bez',q,None,t)
        [pipe(K,'ahsap',p(67,s*14.4,0),p(67,s*14.4,26),.9,(1.2,.5,.3),None,7) for s in(-1,1)]; [ball_(K,*p(67,s*14.4,0)[:2],27,1.5) for s in(-1,1)]; K.f('bez',[p(41,-6,.6),p(41,6,.6),p(80,6,.6),p(80,-6,.6)],None,D_)
    [(pipe(K,'bez',(x+45*math.cos(a),y+45*math.sin(a),24),(x+58*math.cos(a),y+58*math.sin(a),0),.3,(.8,.66,.45),None,4)) for a in[math.pi*(.62+i*.13) for i in range(10)]]
def ball_(K,x,y,z,r): K.lathe('altin',x,y,[(r*math.sin(a),z-r*math.cos(a)) for a in[k*math.pi/6 for k in range(7)]],10,(1.2,1.,.7))
def ordu_cad(K,T):
    cone(K,[(19,0),(18.4,9)],14,[CREAM,CREAM,CREAM,T]); cone(K,[(21,8.4),(12.6,20),(1.6,35),(0,35.6)],14,[CREAM,CREAM,CREAM,T]); valance(K,0,0,21.1,8.8,3,28,[T]); alem(K,0,0,34.6,.75); ropes(K,20,8.6,28,8); [door_(K,0,0,18.8,12,4.6,a,CREAM) for a in(0,math.pi/2)]
def ordu_revir(K):
    W=(1.75,1.56,1.25); f=lambda q,t:K.f('bez',q,None,t); L,w,h=30,17,31      # a long white tent, its sides turned up
    [f([(s*w,-L,9),(s*w,L,9),(0,L,h),(0,-L,h)],W) for s in(-1,1)]; [f([(-w,y,9),(w,y,9),(0,y,h)],(1.3,1.24,1.1)) for y in(-L,)]; f([(-w,-L,0),(-w,L,0),(-w,L,9),(-w,-L,9)],W); [pipe(K,'ahsap',(s*w,y,0),(s*w,y,9.4),.7,WOOD,None,6) for s in(-1,1) for y in(-L,-L/3,L/3,L)]; [pipe(K,'ahsap',(0,y,0),(0,y,h+3),.9,WOOD,None,6) for y in(-L,L)]; [ball_(K,0,y,h+3.6,1.6) for y in(-L,L)]; [f([(s*w,-L,9),(s*w,L,9),(s*w,L,6.4),(s*w,-L,6.4)],YESIL) for s in(-1,1)]
    [(K.box('ahsap',-5,y-4,13,y+4,2.4,3.6,WOOD,20),K.box('bez',-4.6,y-3.6,12.6,y+3.6,3.6,5.4,W),K.box('bez',-4.6,y-3,-1,y+3,5.4,7,(1.2,1.1,.95)),K.box('bez',2,y-3.7,12.7,y+3.7,5.3,6.3,YESIL)) for y in(-20,-4,12)]; K.box('ahsap',23,-10,33,8,8,9.2,WOOD,20); [pipe(K,'ahsap',(a,b,0),(a,b,8),.7,DARK,None,5) for a in(24,32) for b in(-9,7)]; [K.lathe('siva',28+q,b,[(1.4,9.2),(2,11),(1.2,13.4),(1.5,14.4),(0,14.4)],10,t) for q,b,t in((0,-7,(.5,.8,.9)),(2,-2,(1.2,.6,.35)),(-1,3,(.6,.9,.6)))]; sack(K,26,22); K.lathe('ahsap',16,33,[(5,0),(6,6),(5.4,6),(0,4.6)],14,WOOD)
def gabion(K,x,y,r=5.6,h=14):
    q=.92+.16*math.sin(x*3.1+y*1.7); K.lathe('ahsap',x,y,[(r,0),(r*1.1,h*.5),(r,h),(0,h)],12,(1.6*q,1.15*q,.68*q)); [K.lathe('ahsap',x,y,[(r*1.1,z),(r*1.1,z+1)],12,DARK) for z in(h*.26,h*.66)]; K.lathe('toprak',x,y,[(r*.95,h),(r*.6,h+2.4),(0,h+3)],10,(.9,.8,.7))
def facing(K,k): a=k*math.pi/4; c,n=math.cos(a),math.sin(a); K.warp=lambda x,y:uv(x*c-y*n,x*n+y*c)       # +x is the enemy; k * 45 degrees on the picture, clockwise
def ordu_metris(K,k):
    facing(K,k); R=random.Random(4); s=[(9*math.cos(b)-9+7,34*math.sin(b)) for b in[-1.25+2.5*i/40 for i in range(41)]]
    for x,y in s[::2]: K.lathe('toprak',x+7,y,[(9,0),(6,5),(2.4,8.5),(0,9)],10,(.78*R.uniform(.9,1.1),.68,.55))
    [gabion(K,*s[i],4.7,13.5) for i in(1,6,11,16,20,24,29,34,39)]; [K.box('bez',s[i][0]-4,s[i][1]-3,s[i][0]+3,s[i][1]+3,13.5,16.6,(1.1,.92,.64)) for i in(4,13,27,36)]
    for i in range(7): y=-30+i*10; pipe(K,'ahsap',(9,y,3),(24+R.uniform(-2,2),y+R.uniform(-2,2),13),.95,LOG,.25,6)
def ordu_tabya(K,k):
    facing(K,k); K.lathe('toprak',0,0,[(38,0),(34,2.4),(0,2.8)],26,(.8,.7,.56)); K.box('ahsap',-22,-15,18,15,2.4,4.2,WOOD,24); R=random.Random(6)
    for i in range(11):
        a=-1.75+3.5*i/10
        if abs(a)<.12: continue
        x,y=31*math.cos(a),31*math.sin(a); K.lathe('toprak',x*1.16,y*1.16,[(9,0),(6.5,6),(2,10),(0,10)],10,(.78*R.uniform(.9,1.1),.68,.55)); gabion(K,x,y,5.8,16)
    [K.lathe('demir',x,y,[(0,z-2.4),(2.4,z),(0,z+2.4)],9,(1,1,1)) for x,y,z in((-14,21,5),(-19,21,5),(-16.5,25,5),(-16.5,22.4,8.8))]; barrel(K,-18,-22,2.4,1.05,(1.35,.55,.34)); barrel(K,-26,-17,2.4,1.05,(1.35,.55,.34))
def ordu_ota_al(K): ordu_ota(K,AL)
def ordu_ota_mavi(K): ordu_ota(K,MAVI)
def ordu_cad_al(K): ordu_cad(K,AL)
def ordu_cad_mavi(K): ordu_cad(K,MAVI)
def _faced(f,k): return lambda K:f(K,k)
for k in range(8): globals()[f'ordu_metris_{k}']=_faced(ordu_metris,k); globals()[f'ordu_tabya_{k}']=_faced(ordu_tabya,k)
SIZE=dict(savun_karakol_1=150,savun_karakol_2=170,savun_karakol_y=110,savun_tabya=150,savun_tabya_on=150,savun_tabya_y=120,yikik_0=330,yikik_1=330,yikik_divan=600,yikik_liman=300,moloz_0=190,moloz_1=190,moloz_2=190,kapi=110,kapi_y=110,otag=150,otag_y=110,cadir=74,cadir_y=60,ambar=96,ambar_y=80,kule=112,kule_y=76,topyeri=80,topyeri_y=72,barut=44,ates=62,ordu_ota_al=236,ordu_ota_mavi=236,ordu_cad_al=80,ordu_cad_mavi=80,ordu_revir=112,**{f'ordu_metris_{k}':104 for k in range(8)},**{f'ordu_tabya_{k}':120 for k in range(8)})   # the side of the square picture; its foot lies 30 hundredths above the lower edge
def sprite(name):
    S,K=scene(); K.put(); w=64. if name[:3]=='cit' else float(SIZE[name])
    if name[:3]=='cit': cit(K,int(name[4]),name.endswith('_y'))
    else: globals()[name](K)
    K.build(); m=bpy.data.meshes.new('g'); q=w; m.from_pydata([(-q*SC,-q*SC,0),(q*SC,-q*SC,0),(q*SC,q*SC,0),(-q*SC,q*SC,0)],[],[(0,1,2,3)]); g=bpy.data.objects.new('g',m); g.is_shadow_catcher=True; S.collection.objects.link(g)
    sahne(S,.35); camera(S,-w/2,-w*(.7 if name!='kule' else 1.0),w/2,w*(.3 if name!='kule' else .25),1.2 if name[:3] in('yik','mol') else 2.4 if name[:3]=='sav' else PX,f'{out}/{name}.png',spp,int(os.environ.get('THR','4')),True); bpy.ops.render.render(write_still=True); print('oldu',name,flush=True)
def zemin():
    import importlib.util as iu
    src=open('v40/alan.py').read().split("def ground")[0]; src='\n'.join(l for l in src.split('\n') if not l.startswith(('out,px','os.chdir'))); ns=dict(globals()); exec(src,ns); gf,picture,keep,noise=(ns[k] for k in('gf','picture','keep','noise'))
    S,K=scene(); W=Wood(K,S); R=random.Random(12); G=np.random.default_rng(31); q=4; w,h=700,1760; s=(h*q//2,w*q//2); tile=lambda a:np.tile(a,(s[0]//a.shape[0]+1,s[1]//a.shape[1]+1,1))[:s[0],:s[1]]
    g,e=tile(picture(D+'cimen.png')),tile(picture(D+'toprak.png')); yy,xx=np.mgrid[:s[0],:s[1]]; X=xx*2/q-w/2; Y=yy*2/q-h/2; n=.5*noise(G,s,50)+.32*noise(G,s,16)+.18*noise(G,s,5)
    r=np.sqrt((X/222)**2+((Y+50)/392)**2); camp=np.clip((1.10-r)*1.5,-.1,.40); road=.42*np.exp(-((X-14*np.sin(Y/90))/24)**2)*(Y>300); m=np.clip((n-.60+camp+road)*5+.5,0,1)[...,None]; m=gf(m,(1,1,0)); v=(.80+.38*noise(G,s,80))[...,None]
    gg=g*np.array([.92,.80,.60]); ee=e*np.array([.86,.78,.64]); p=os.path.abspath(f'{out}/_zemin.png'); keep(np.clip((gg*(1-m)+ee*m)*v,0,255),p)
    ny,nx=352,141; x=np.linspace(-w/2,w/2,nx); y=np.linspace(-h/2,h/2,ny); XX,Q=np.meshgrid(x,y); Z=(gf(G.normal(size=XX.shape),7)*40).clip(-1,1)*1.2-.6; sheet(S,'zemin',XX,Q,Z,ground_mat(p),np.stack([XX/w+.5,.5-Q/h],-1))
    at=lambda x,y:uv(x,y/C.K); edge=lambda x,y:max(abs(x)/(W_/2),abs(y)/(H_/2))
    for _ in range(900):                                             # the wood all round, thick at the back, thin on the sides
        x,y=R.uniform(-W_/2-20,W_/2+20),R.uniform(-H_/2-30,H_/2+60); lim=(y<-H_/2+58+R.uniform(-14,18)) or (y>H_/2-26 and abs(x)>70) or abs(x)>W_/2-R.uniform(2,20)
        if lim: W.add(R.choice(('cinar','cam_','cam_','zeytin','servi')),*at(x,y),0,R.uniform(1.,1.6))
    for _ in range(90):
        x,y=R.uniform(-W_/2,W_/2),R.uniform(-H_/2,H_/2); d=math.hypot(x/222,(y/C.K+50)/392)
        if d>1.16 and abs(x)>30: W.add('cali',*at(x,y),0,R.uniform(.35,.75))
    for _ in range(80):
        x,y=R.uniform(-W_/2,W_/2),R.uniform(-H_/2,H_/2); d=math.hypot(x/222,(y/C.K+50)/392)
        if d>1.2 or R.random()<.12: K.put(); z=R.uniform(2,6); MK.rock(K,*at(x,y),z,z*R.uniform(.7,1.1),R,(.42,.38,.31),-2)
    K.build(); sahne(S,.35); camera(S,-W_/2,-H_/2,W_/2,H_/2,PX,f'{out}/zemin.png',spp,int(os.environ.get('THR','4'))); t=time.time(); bpy.ops.render.render(write_still=True); print('oldu zemin',round(time.time()-t),flush=True)
ALL=[*SIZE]+[f'cit_{i}{e}' for i in range(8) for e in('','_y')]+['zemin']
def hepsi(names):
    for n in names:
        try: zemin() if n=='zemin' else sprite(n)
        except Exception: import traceback; print('HATA',n,traceback.format_exc()[-900:],flush=True)
if __name__=='__main__': hepsi(sys.argv[3:] or ALL)
