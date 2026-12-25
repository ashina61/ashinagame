# The people of the town in 3D, under the same sun: b3/bin/python v40/insan.py <out dir> [spp]
# halk.png 15 townsfolk, eylem.png 8 protesters, asker.png 4 janissaries (two steps of the patrol, on guard, with a musket)
import bpy,sys,os,math
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; from isik import sahne; import kent as C; from binalar import pipe
out=sys.argv[1]; spp=int(sys.argv[2]) if len(sys.argv)>2 else 40; os.makedirs(out,exist_ok=True)
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'
from beden import *; import beden
def stick(K,x,y,z0,z1,t=LEA,r=.6): pipe(K,'bez',(x,y,z0),(x,y,z1),r,t,None,7)
def basket(K,x,y,z,r=3.6,t=(1.05,.66,.3),fill=((.95,.2,.12),(1.3,.62,.1),(.45,.75,.2))):
    K.lathe('ahsap',x,y,[(r*.75,z),(r,z+3.6),(r*.9,z+3.6),(0,z+3)],12,(1.7,1.3,.8)); [ball(K,x+r*.5*math.cos(i*1.3),y+r*.5*math.sin(i*1.3),z+4,1.1,fill[i%len(fill)]) for i in range(5)]
def musket(K,a,b,t=LEA): 
    a,b=Vector(a),Vector(b); p=lambda f:tuple(a.lerp(b,f)); pipe(K,'bez',p(0),p(.22),1.25,t,.9,7); pipe(K,'bez',p(.2),p(.62),.85,t,.7,7); pipe(K,'demir',p(.22),p(1),.55,(7,7,7),.5,7)
def donkey(K):
    G=(.47,.43,.40); D_=mul(G,.55); g=beden.POSE['gait']; up=0 if not g else .4*math.cos(4*math.pi*g[0])
    for i,(x,y) in enumerate(((8,-2.6),(8,2.6),(-7.5,-2.6),(-7.5,2.6))):
        q=(1.5,0.,0.) if i%2 else (-2.,0.,0.)
        if g: q=stride((g[0]+(0,.5,.75,.25)[i])%1,'yuru'); q=(q[0]*.75,q[1]*.7,0)
        hip=Vector((x,y,14+up)); a=Vector((x+q[0],y,1.8+q[1])); k,a=knee(hip,a,6.6,6.6,Vector((1 if i<2 else -1.,0,0))); tube(K,'tuy',[tuple(hip+Vector((0,0,2))),tuple(hip.lerp(k,.6)),tuple(k),tuple(k.lerp(a,.5)),tuple(a)],[2.6,1.9,1.35,1.0,1.05],G,10); tube(K,'deri',[tuple(a),tuple(a+Vector((.3,0,-1.5)))],[1.1,1.5],(.13,.11,.10),9)
    P=lambda x,y,z:(x,y,z+up); tube(K,'tuy',[P(-11,0,17),P(-8,0,17.4),P(-2,0,16.4),P(5,0,16.8),P(10.5,0,18.5)],[3.6,4.8,4.7,4.7,3.4],G,18,.9,(0,0,1)); tube(K,'tuy',[P(8.5,0,19),P(12,0,23.5),P(14.6,0,27.4)],[3.6,2.9,2.3],G,12,.7,(1,0,1)); tube(K,'tuy',[P(13.4,0,28),P(16.4,0,26.8),P(19.4,0,24.2),P(21.,0,22.8)],[2.0,2.2,1.6,1.4],G,12,.8,(0,0,1),tf=lambda u,j:(1.05,.98,.9) if u>.75 else None)
    for s in(-1,1): tube(K,'tuy',[P(13.4,s*1.1,28.8),P(12.4,s*2.2,32.),P(11.9,s*2.7,35.6)],[.9,1.15,.2],G,8,.5); ball(K,*P(17.,s*1.55,27.2),.4,(.04,.03,.03))
    tube(K,'tuy',[P(12.4,0,29.),P(10.4,0,25.5),P(8,0,22.4)],[.5,.9,.5],D_,8,.4,(1,0,-1)); tube(K,'tuy',[P(-12.6,0,18.5),P(-14.8,0,14),P(-15.2,0,8.6)],[.7,.6,1.1],D_,8)
    loft(K,'bez',[(-.5,0,16+up,6.6,5.6,.02,9,0),(-.5,0,20.6+up,6.2,4.4),(-.5,0,21.9+up,0,0)],(1.0,.22,.16),24,lambda a,j:GOLDEN if j<.3 else None)
    for s in(-1,1): basket(K,0,s*8.0,12.6+up,4.4)
R_=(1.15,.16,.12); BL=(.16,.33,.75); GR=beden.GR_
FOLK=[lambda K:man(K,R_,long=True,sash=(1.2,.8,.25)), lambda K:man(K,BL,hat=('yasmak',WHITE),long=True,woman=True,sash=(.1,.2,.5)), lambda K:man(K,(1.2,1.1,.9),(.25,.36,.42),('fes',R_),GREY,R_,vest=GR),
 lambda K:(man(K,(.62,.4,.22),hat=('takke',WHITE),beard=WHITE,long=True,arms=('swing','stick'),step=.7),stick(K,7.6,5.4,0,29)), lambda K:(man(K,(1.1,.95,.7),(.3,.36,.5),('takke',(.7,.2,.15)),vest=(.6,.2,.12),arms=('up','swing')),ball(K,-6,-3,31,7.4,(1.05,.85,.58),1.1)),
 lambda K:(man(K,(.55,.2,.5),hat=('yasmak',(1.25,.95,.7)),long=True,woman=True,arms=('front','front')),basket(K,8.6,0,21.5)), lambda K:man(K,(1.35,.95,.2),(.36,.3,.25),('takke',R_),None,h=.68,step=1.4), lambda K:(man(K,(1.2,1.1,.95),(.42,.36,.3),('takke',(.5,.36,.25)),sash=(.6,.2,.15),arms=('swing','shoulder')),K.lathe('altin',-7.5,0,[(2.4,18),(4.2,21),(4.4,28),(2.,32),(1.4,36),(0,38)],14)),
 lambda K:(man(K,(.17,.16,.2),beard=WHITE,long=True,arms=('front','front'),step=.5),K.box('bez',6.4,-3.4,9.4,3.4,23.6,24.8,(.55,.26,.12)),K.box('bez',6.6,-3.1,9.2,3.1,24.8,25.3,WHITE)), lambda K:(man(K,(1.4,1.35,1.25),(.42,.36,.3),('takke',WHITE),arms=('head','head'),apron=WHITE),K.lathe('ahsap',0,0,[(8.6,42.2),(9.4,43.4),(0,43.4)],18,(1.6,1.2,.8)),[ball(K,5.2*math.cos(i*1.05),5.2*math.sin(i*1.05),44.4,2.6,(1.5,.85,.32),.7) for i in range(6)],ball(K,0,0,45,2.8,(1.5,.85,.32),.7)),
 lambda K:man(K,(1.2,.42,.45),hat=('yasmak',(1.4,1.2,1.1)),long=True,woman=True,h=.66,step=1.3), donkey, lambda K:(man(K,(.42,.4,.26),(.3,.27,.22),('fes',(.55,.3,.16)),sash=(.7,.24,.15),arms=('swing','stick')),stick(K,7.8,5.4,0,41)), lambda K:(man(K,(.95,.68,.4),hat=('yasmak',(.85,.3,.2)),long=True,woman=True,arms=('shoulder','swing')),K.lathe('siva',4.4,-6.4,[(1.4,25),(3.2,28.5),(2.8,32),(1.2,34),(1.8,35),(0,35)],12,(1.1,.6,.36))),
 lambda K:man(K,(1.25,.6,.14),hat=('sarik',GR),long=True,sash=WHITE)]
# who runs for his life when the enemy is in the streets (halk_kac: six moments of the run, seen from the front and from behind)
FLEE=[lambda K:man(K,R_,long=True,sash=(1.2,.8,.25),arms=('kac','kac')), lambda K:man(K,BL,hat=('yasmak',WHITE),long=True,woman=True,sash=(.1,.2,.5),arms=('kac','swing')), lambda K:man(K,(1.2,1.1,.9),(.25,.36,.42),('fes',R_),GREY,R_,vest=GR,arms=('swing','swing')),
 lambda K:(man(K,(.55,.2,.5),hat=('yasmak',(1.25,.95,.7)),long=True,woman=True,arms=((( 3,-6,24.5),(7.5,-2,25)),((3,6,24.5),(7.5,2,25)))),tube(K,'bez',[(8.4,-3.4,24),(9.,0,25),(8.6,3.,26.4)],[1.6,2.3,1.7],(1.3,1.2,1.0),12),ball(K,8.8,3.4,28.2,1.55,SKIN,1.,'ten')), lambda K:man(K,(1.1,.95,.7),(.3,.36,.5),('takke',(.7,.2,.15)),vest=(.6,.2,.12),arms=('kac','kac')), lambda K:man(K,(1.35,.95,.2),(.36,.3,.25),('takke',R_),None,h=.68,arms=('kac','swing')),
 lambda K:(man(K,(.42,.4,.26),(.3,.27,.22),('dolama',WHITE),sash=(.7,.24,.15),arms=('swing',((-2,8,31),(-1.5,5,35)))),ball(K,-3.4,3.4,33.6,5.2,(1.0,.82,.56),.9),tube(K,'bez',[(-1.5,5,35),(-3,3.6,38.4),(-4.4,3,39.6)],[1.,.8,1.3],(1.,.82,.56),8)), lambda K:man(K,(1.2,.42,.45),hat=('yasmak',(1.4,1.2,1.1)),long=True,woman=True,h=.66,arms=('swing','kac')), lambda K:man(K,(.17,.16,.2),beard=WHITE,long=True,arms=('kac','swing')), lambda K:man(K,(1.25,.6,.14),hat=('sarik',GR),long=True,sash=WHITE,arms=('swing','swing'))]
def going(f,ph,kind):
    def go(K): beden.POSE['gait']=(ph,kind); f(K); beden.POSE['gait']=None
    return go
def flag(K,y,t): stick(K,3.6,y,18,58,LEA,.6); K.f('bez',[(3.6,y,45),(3.6,y+15,44),(3.6,y+15,56),(3.6,y,57)],None,t); K.f('bez',[(3.6,y,45),(3.6,y+15,44),(3.6,y+15,56),(3.6,y,57)][::-1],None,t)
def torch(K,x,y,z): stick(K,x,y,z-7,z+5,LEA,.7); ball(K,x,y,z+7,2.1,(2.6,1.2,.2),1.5)
def fork(K,x,y): stick(K,x,y,14,58,LEA,.7); [pipe(K,'demir',(x,y,57),(x,y+q,60),.5,(7,7,7),None,5) for q in(-2.6,0,2.6)]; [pipe(K,'demir',(x,y+q,60),(x,y+q,66),.5,(7,7,7),.2,5) for q in(-2.6,0,2.6)]
CROWD=[lambda K:man(K,R_,long=True,sash=WHITE,arms=('up','fist'),step=.6), lambda K:man(K,BL,hat=('yasmak',WHITE),long=True,woman=True,arms=('fist','up'),step=.6), lambda K:(man(K,(1.2,1.1,.9),(.25,.36,.42),('fes',R_),BLK,R_,vest=GR,arms=('fist','swing')),fork(K,5.,-5.6)), lambda K:(man(K,(.62,.4,.22),hat=('sarik',WHITE),beard=GREY,long=True,arms=('up','up'),step=.5)),
 lambda K:(man(K,(1.1,.95,.7),(.3,.36,.5),('takke',(.7,.2,.15)),vest=(.6,.2,.12),arms=('swing','fist')),torch(K,5.,5.6,43)), lambda K:(man(K,(1.25,.6,.14),hat=('sarik',GR),long=True,arms=('fist','fist'),step=.6)), lambda K:(man(K,(.42,.4,.26),(.3,.27,.22),('fes',(.55,.3,.16)),sash=(.7,.24,.15),arms=('fist','up')),stick(K,5.,-5.6,16,60)), lambda K:man(K,(.55,.2,.5),hat=('yasmak',(1.25,.95,.7)),long=True,woman=True,arms=('up','up'),step=.6)]
def yeniceri(K,step,arms,gun): man(K,R_,BL,('bork',WHITE),(.16,.11,.08),(1.45,1.2,.5),arms=arms,step=step); gun(K); pipe(K,'demir',(-6,5.2,12),(4,5.4,18.5),.7,(5,5,5),.4,7)
SH=lambda K:musket(K,(6.6,-4.4,24.5),(-11,-4.2,47)); GU=lambda K:musket(K,(7.4,-5.4,.5),(7.4,-5.4,45))
GUARD=[lambda K:yeniceri(K,1.25,('shoulder','swing'),SH), lambda K:yeniceri(K,-1.25,('shoulder','swing'),SH), lambda K:yeniceri(K,.25,('stick','swing'),GU), lambda K:yeniceri(K,.5,('front','front'),lambda K:musket(K,(-5,-1,20),(22,-1,30)))]
def sheet(name,who,cw,ch,cols,tall,turn=24.):
    """All in one picture: every figure stands in its own cell, feet 4 pixels above the lower edge."""
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; rows=(len(who)+cols-1)//cols; e=math.asin(C.K); view=Vector((1,-1,0)).normalized(); d=view*math.cos(e)+Vector((0,0,math.sin(e))); up=(Vector((0,0,1))-d*d.z).normalized(); right=Vector((1,1,0)).normalized(); u=tall*math.cos(e)*SC/(ch-12)   # Blender units per pixel
    base=None; beden.POSE['mute']=.13 if name in('halk','halk_kac','eylem','isci') else 0.
    for i,f in enumerate(who):
        K=Kit({k:D+k+'.png' for k in('ahsap','siva')}); 
        if base: K.mats=base
        a=math.radians(turn if not isinstance(turn,(list,tuple)) else turn[i]); K.warp=lambda x,y,a=a:(x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a)); g=C.Q2/2; w=K.warp; K.warp=lambda x,y,w=w:(lambda p:((p[0]+p[1])*.7071,(-p[0]+p[1])*.7071))(w(x,y)); f(K); o=K.build(name+str(i)); base=K.mats; c,r=i%cols,i//cols; at=right*((c+.5)*cw-cols*cw/2)*u+up*((rows*ch/2-(r+1)*ch+(14 if name=='isci' else 12 if name[:4]=='halk' else 6)))*u
        for q in o: q.location=at
        beden.cloth(base); beden.finish(o)
    sahne(S,.45); S.render.film_transparent=True; cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'; W,H=cols*cw,rows*ch; cam.data.sensor_fit='HORIZONTAL'; cam.data.ortho_scale=W*u; cam.location=d*200; cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=1000
    S.render.resolution_x,S.render.resolution_y=W,H; S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=False; S.render.threads_mode='FIXED'; S.render.threads=4; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{name}.png'); bpy.ops.render.render(write_still=True)
CAP=('takke',(.62,.48,.32)); CLOTH=(1.0,.88,.66); LEG=(.42,.36,.3)
def mallet(K,h,a,r=9.):                                             # held at h, pointing along the angle a
    t=(h[0]+r*math.cos(a),h[1],h[2]+r*math.sin(a)); pipe(K,'bez',h,t,.7,LEA,None,6); pipe(K,'demir',(t[0]-2.6*math.sin(a),t[1],t[2]+2.6*math.cos(a)),(t[0]+2.6*math.sin(a),t[1],t[2]-2.6*math.cos(a)),1.7,(5,5,5),None,8)
def plank(K,z=33.,y=-5.5): [K.box('ahsap',-24,y-2.2+q*2.4,25,y+q*2.4,z+q*.5,z+1.6+q*.5,(1.7,1.25,.75),60) for q in(0,1)]
def hod(K): K.box('ahsap',-11,-5,-5,5,20,30,(1.3,.95,.6)); [K.box('tas',-11+q*.6,-4.6+q*3.1,-5.6,-1.8+q*3.1,30,33.4,(1.1,1.06,.98)) for q in range(3)]
def spade(K,a,b): pipe(K,'bez',a,b,.7,LEA,None,6); ball(K,*b,2.6,(.9,.85,.8),.6)
def asker_(K,step,arms):                                           # a governor's man: pointed helmet, mail over a coat of the governor's colour
    man(K,R_,(.2,.19,.2),('migfer',0),(.12,.09,.07),(.3,.18,.1),arms=arms,step=step); K.lathe('bez',0,0,[(5.2,20.5),(5.5,25),(5.5,28.3),(4.1,31.4)],16,(.34,.36,.4)); [pipe(K,'demir',(0,s*4.9,29.6),(.3,s*6.6,28.),2.5,(3.4,3.5,3.8),1.8,9) for s in(-1,1)]
def kalkan_(K,x,y,z): [K.f('bez',[(x+.5*q,y+5.6*math.cos(a),z+5.6*math.sin(a)) for a in [i*math.pi/9*q for i in range(18)]],None,R_) for q in(1,-1)]; pipe(K,'altin',(x,y,z),(x+1.8,y,z),1.7,(1,1,1),.6,9)
def mizrak(K,a,b): pipe(K,'bez',a,b,.6,LEA,None,6); a,b=Vector(a),Vector(b); d=(b-a).normalized(); pipe(K,'demir',tuple(b),tuple(b+d*5.5),1.15,(8,8,8),.1,6)
def davul(K): pipe(K,'bez',(8.6,-5.5,17),(8.6,5.5,17),6.4,R_,None,16); [pipe(K,'bez',(8.6,s*5.5,17),(8.6,s*6.1,17),6.8,(1.5,1.35,1.05),None,16) for s in(-1,1)]
ISGAL=[lambda K:(asker_(K,1.25,('shoulder','swing')),mizrak(K,(7.,-4.6,16),(-7.,-4.4,56))), lambda K:(asker_(K,-1.25,('shoulder','swing')),mizrak(K,(7.,-4.6,16),(-7.,-4.4,56))),
 lambda K:(asker_(K,.25,('stick','front')),mizrak(K,(7.6,-5.4,0),(7.6,-5.4,57)),kalkan_(K,7.8,4.2,23)), lambda K:(asker_(K,.4,('up','fist')),mizrak(K,(6.4,-7.,24),(-1.2,-6.6,58))),
 lambda K:(asker_(K,.3,('front','front')),davul(K),pipe(K,'bez',(7,-3,24),(9,-7.4,20),.5,LEA,None,6)), lambda K:(asker_(K,.3,('fist','front')),davul(K),pipe(K,'bez',(5,-5.6,39.4),(10,-6.,43),.5,LEA,None,6)),
 lambda K:(man(K,R_,hat=('sarik',WHITE),beard=GREY,long=True,sash=GOLDEN,arms=('up','swing'),step=.6),pipe(K,'demir',(2.4,-6.6,41.5),(9.,-7.,57),.9,(8,8,8),.3,7)), lambda K:(asker_(K,.4,('front','front')),stick(K,7.2,0,4,63,LEA,.75))]
W_=lambda K,arms,step,vest=(.5,.3,.17),t=CLOTH:man(K,t,LEG,CAP,BLK,(.6,.2,.13),vest=vest,arms=arms,step=step)
WORK=[lambda K:(W_(K,('up','front'),.6),mallet(K,(2.4,-6.6,41.5),2.0)), lambda K:(W_(K,('front','front'),.6),mallet(K,(7.,-3.,24),-.35)),
 lambda K:(W_(K,('shoulder','swing'),1.25,(.2,.34,.5)),plank(K)), lambda K:(W_(K,('shoulder','swing'),-1.25,(.2,.34,.5)),plank(K)),
 lambda K:(W_(K,('front','front'),1.2,(.32,.42,.22)),hod(K)), lambda K:(W_(K,('front','front'),-1.2,(.32,.42,.22)),hod(K)),
 lambda K:(W_(K,('front','stick'),.7,(.6,.2,.12)),spade(K,(3.,4.,31),(13.,4.6,3))), lambda K:(W_(K,('fist','front'),.7,(.6,.2,.12)),spade(K,(2.,4.6,24),(17.,1.,33)))]
STEPS=[k/6 for k in range(6)]; SHEETS=dict(halk=([going(f,p,'yuru') for f in FOLK for p in STEPS],112,128,6,50),halk_kac=([going(f,p,'kac') for f in FLEE for _ in(0,1) for p in STEPS],112,128,12,50,[28.]*0+([28.]*6+[-50.]*6)*len(FLEE)),eylem=(CROWD,128,150,8,62),asker=(GUARD,112,144,4,54),isci=(WORK,128,144,8,58),isgalci=(ISGAL,128,168,8,68))
if __name__=='__main__':
    for n in sys.argv[3:] or SHEETS: sheet(n,*SHEETS[n])
