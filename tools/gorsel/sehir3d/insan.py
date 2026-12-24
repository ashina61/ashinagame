# The people of the town in 3D, under the same sun: b3/bin/python v40/insan.py <out dir> [spp]
# halk.png 15 townsfolk, eylem.png 8 protesters, asker.png 4 janissaries (two steps of the patrol, on guard, with a musket)
import bpy,sys,os,math
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; from isik import sahne; import kent as C; from binalar import pipe
out=sys.argv[1]; spp=int(sys.argv[2]) if len(sys.argv)>2 else 40; os.makedirs(out,exist_ok=True)
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'
SKIN=(1.35,.92,.66); BLK=(.09,.075,.065); GREY=(.75,.73,.7); WHITE=(1.7,1.66,1.55); LEA=(.42,.24,.14); GOLDEN=(1.5,1.05,.35)
def ball(K,x,y,z,r,t,flat=1.,m='bez',n=14): K.lathe(m,x,y,[(r*math.sin(a),z-r*flat*math.cos(a)) for a in [k*math.pi/8 for k in range(9)]],n,t)
def man(K,coat,trous=(.5,.42,.32),hat=('sarik',WHITE),beard=BLK,sash=None,h=1.,long=False,step=1.,arms=('swing','swing'),woman=False,apron=None,vest=None,ride=False):
    """Stands at 0,0 and looks along +x; 44 units tall."""
    P=lambda m,a,b,r,t,r1=None:pipe(K,m,tuple(c*h for c in a),tuple(c*h for c in b),r*h,t,None if r1 is None else r1*h,10); L=lambda m,pr,t,x=0,y=0,n=16:K.lathe(m,x*h,y*h,[(r*h,z*h) for r,z in pr],n,t); s=3.6*step
    if ride:
        for sy in(-1,1): P('bez',(0,sy*2.6,18),(6.4,sy*7.6,14),3.2,trous,2.7); P('bez',(6.4,sy*7.6,14),(3.4,sy*8.4,4),2.5,LEA,1.7); P('bez',(2.4,sy*8.4,3.4),(7.2,sy*8.4,3.6),1.5,LEA,1.)
    elif not long:
        for sy,sx in((-2.4,s),(2.4,-s)): P('bez',(sx*.25,sy*.9,17),(sx*.8,sy,7),3.1,trous,2.6); P('bez',(sx*.8,sy,8),(sx,sy,1.5),1.7,WHITE if hat[0]=='bork' else trous,1.5); P('bez',(sx-1.2,sy,1.2),(sx+3.6,sy,1.0),1.5,LEA,1.)
    else:
        for sy,sx in((-2,s*.7),(2,-s*.7)): P('bez',(sx-1,sy,1.2),(sx+3.6,sy,1.),1.5,LEA,1.)
    lo=1.8 if long else 14 if ride else 13 if hat[0]!='bork' else 9
    w=1.12 if woman else 1.
    L('bez',[(6.*w if long else 5.6,lo),(5.2*w if long else 5.,lo+(19-lo)*.55),(4.4,19.5),(4.9,25),(5.,28.5),(3.6,31.4),(1.7,32.6),(1.7,34)],coat)
    if vest: L('bez',[(5.1,20),(5.25,25),(5.3,28.3),(3.9,31.3)],vest,-.15)
    if sash: L('bez',[(4.75,17.2),(5.1,18.4),(5.1,20.6),(4.7,21.8)],sash)
    if apron: K.f('bez',[(5.9*h,-4*h,5*h),(5.9*h,4*h,5*h),(5.4*h,3.6*h,21*h),(5.4*h,-3.6*h,21*h)][::-1],None,apron); K.f('bez',[(5.9*h,-4*h,5*h),(5.9*h,4*h,5*h),(5.4*h,3.6*h,21*h),(5.4*h,-3.6*h,21*h)],None,apron)
    ball(K,.3*h,0,36.6*h,3.15*h,SKIN,1.12); ball(K,3.35*h,0,36.4*h,.62*h,SKIN)
    for sy in(-1.15,1.15): ball(K,3.02*h,sy*h,37.4*h,.42*h,BLK)
    if beard and not woman: ball(K,1.35*h,0,34.6*h,2.75*h,beard,.95); 
    k,t=hat
    if k=='sarik': L('bez',[(3.2,37.8),(4.7,39),(5.,40.6),(4.4,42.2),(2.7,43),(2.2,44.4),(0,45)],t); L('bez',[(2.3,42.8),(2.1,45),(0,45.6)],(1.1,.18,.14)); [P('bez',(3.6*math.cos(a),3.6*math.sin(a),39.2),(3.3*math.cos(a+.9),3.3*math.sin(a+.9),42),.7,tuple(c*.88 for c in t)) for a in [i*1.05 for i in range(6)]]
    if k=='fes': L('bez',[(3.4,38.2),(3.,42.6),(0,42.8)],t); L('bez',[(3.6,38),(3.8,39),(3.5,40)],WHITE); P('bez',(-.4,0,42.8),(-3.4,1,40),.35,BLK)
    if k=='takke': L('bez',[(3.35,38),(3.,40.4),(1.6,41.8),(0,42.2)],t)
    if k=='yasmak': L('bez',[(5.4,29),(4.6,32),(3.75,35.5),(3.8,38.4),(2.9,40.6),(0,41.4)],t,-.75); 
    if k=='sac': L('bez',[(3.4,32),(3.7,35),(3.7,38.6),(2.7,40.6),(0,41.2)],t,-.8)
    if k=='migfer': L('bez',[(3.3,32.5),(4.3,33.5),(4.1,37.6)],(.4,.42,.46),-.8); L('demir',[(3.7,37.6),(3.75,39),(3.,42.2),(1.2,45.4),(.35,47.4),(0,49.6)],(5.4,5.6,6.),0); L('altin',[(3.8,37.6),(3.95,38.4),(3.7,39.2)],(1,1,1))
    if k=='bork':                                                 # the tall white cap of the janissary, its fold falling down the back
        L('bez',[(3.45,38),(3.6,39.2),(3.55,40)],GOLDEN); L('bez',[(3.3,40),(3.2,46),(3.,50),(1.2,51.2),(0,51.4)],WHITE); P('altin',(3.5,0,39.5),(3.4,0,46),.55,(1,1,1),.3)
        Q=[(-1,50.4),(-4.,49),(-5.4,45),(-5.8,38),(-5.6,31)]
        for (a,b),(c,d) in zip(Q,Q[1:]): K.box('bez',min(a,c)*h-.5*h,-2.7*h,max(a,c)*h+.5*h,2.7*h,d*h,b*h,(1.55,1.5,1.4))
    for sy,a in zip((-1,1),arms):
        S=(0,sy*4.7,29.4)
        if isinstance(a,tuple): E,H=a
        elif a=='swing': E=(sy*-1.6*step,sy*6.1,23.4); H=(sy*-3.2*step+1.6,sy*6.,18.4)
        elif a=='up': E=(1.5,sy*7.4,34); H=(2.4,sy*6.6,41.5)
        elif a=='fist': E=(3.6,sy*6.6,32.4); H=(5.,sy*5.6,39.4)
        elif a=='front': E=(2.,sy*6.2,23.8); H=(7.,sy*3.,24)
        elif a=='shoulder': E=(2.4,sy*6.2,24.6); H=(4.8,sy*4.6,28.6)
        elif a=='head': E=(1.5,sy*8.,33.4); H=(1.,sy*6.4,41.5)
        elif a=='stick': E=(2.6,sy*6.4,24.6); H=(7.4,sy*5.4,23.6)
        P('bez',S,E,2.1,vest and WHITE or coat,1.8); P('bez',E,H,1.8,vest and WHITE or coat,1.45); ball(K,*(c*h for c in H),1.35*h,SKIN)
def stick(K,x,y,z0,z1,t=LEA,r=.6): pipe(K,'bez',(x,y,z0),(x,y,z1),r,t,None,7)
def basket(K,x,y,z,r=3.6,t=(1.05,.66,.3),fill=((.95,.2,.12),(1.3,.62,.1),(.45,.75,.2))):
    K.lathe('ahsap',x,y,[(r*.75,z),(r,z+3.6),(r*.9,z+3.6),(0,z+3)],12,(1.7,1.3,.8)); [ball(K,x+r*.5*math.cos(i*1.3),y+r*.5*math.sin(i*1.3),z+4,1.1,fill[i%len(fill)]) for i in range(5)]
def musket(K,a,b,t=LEA): 
    a,b=Vector(a),Vector(b); p=lambda f:tuple(a.lerp(b,f)); pipe(K,'bez',p(0),p(.22),1.25,t,.9,7); pipe(K,'bez',p(.2),p(.62),.85,t,.7,7); pipe(K,'demir',p(.22),p(1),.55,(7,7,7),.5,7)
def donkey(K):
    G=(.52,.47,.43); [pipe(K,'bez',(x,y,13),(x+q,y,0),1.7,G,1.1,8) for x,y,q in((-7,-2.6,1.5),(-7,2.6,-2),(8,-2.6,-1.5),(8,2.6,2))]; pipe(K,'bez',(-9,0,16.5),(9,0,17),4.6,G,4.2,12); ball(K,-9,0,16.5,4.6,G); ball(K,9,0,17,4.3,G); pipe(K,'bez',(9,0,18),(14.5,0,26),2.9,G,2.1,10); pipe(K,'bez',(13.6,0,27),(20.4,0,23.4),2.3,G,1.5,10); ball(K,20.4,0,23.3,1.6,(1.2,1.1,1.)); [pipe(K,'bez',(13.2,s*1.2,28),(11.6,s*2.6,33.6),1.,G,.3,7) for s in(-1,1)]; pipe(K,'bez',(-13,0,18),(-15.4,0,8),.7,G,.4,6); K.box('bez',-5,-5,5,5,20.4,21.4,(1.2,.25,.18)); 
    for s in(-1,1): basket(K,0,s*7.6,13.6,4.4)
R_=(1.15,.16,.12); BL=(.16,.33,.75); GR=(.22,.5,.24)
FOLK=[lambda K:man(K,R_,long=True,sash=(1.2,.8,.25)), lambda K:man(K,BL,hat=('yasmak',WHITE),long=True,woman=True,sash=(.1,.2,.5)), lambda K:man(K,(1.2,1.1,.9),(.25,.36,.42),('fes',R_),GREY,R_,vest=GR),
 lambda K:(man(K,(.62,.4,.22),hat=('takke',WHITE),beard=WHITE,long=True,arms=('swing','stick'),step=.7),stick(K,7.6,5.4,0,29)), lambda K:(man(K,(1.1,.95,.7),(.3,.36,.5),('takke',(.7,.2,.15)),vest=(.6,.2,.12),arms=('up','swing')),ball(K,-6,-3,31,7.4,(1.05,.85,.58),1.1)),
 lambda K:(man(K,(.55,.2,.5),hat=('yasmak',(1.25,.95,.7)),long=True,woman=True,arms=('front','front')),basket(K,8.6,0,21.5)), lambda K:man(K,(1.35,.95,.2),(.36,.3,.25),('takke',R_),None,h=.68,step=1.4), lambda K:(man(K,(1.2,1.1,.95),(.42,.36,.3),('takke',(.5,.36,.25)),sash=(.6,.2,.15),arms=('swing','shoulder')),K.lathe('altin',-7.5,0,[(2.4,18),(4.2,21),(4.4,28),(2.,32),(1.4,36),(0,38)],14)),
 lambda K:(man(K,(.17,.16,.2),beard=WHITE,long=True,arms=('front','front'),step=.5),K.box('bez',6.4,-3.4,9.4,3.4,23.6,24.8,(.55,.26,.12)),K.box('bez',6.6,-3.1,9.2,3.1,24.8,25.3,WHITE)), lambda K:(man(K,(1.4,1.35,1.25),(.42,.36,.3),('takke',WHITE),arms=('head','head'),apron=WHITE),K.lathe('ahsap',0,0,[(8.6,42.2),(9.4,43.4),(0,43.4)],18,(1.6,1.2,.8)),[ball(K,5.2*math.cos(i*1.05),5.2*math.sin(i*1.05),44.4,2.6,(1.5,.85,.32),.7) for i in range(6)],ball(K,0,0,45,2.8,(1.5,.85,.32),.7)),
 lambda K:man(K,(1.2,.42,.45),hat=('yasmak',(1.4,1.2,1.1)),long=True,woman=True,h=.66,step=1.3), donkey, lambda K:(man(K,(.42,.4,.26),(.3,.27,.22),('fes',(.55,.3,.16)),sash=(.7,.24,.15),arms=('swing','stick')),stick(K,7.8,5.4,0,41)), lambda K:(man(K,(.95,.68,.4),hat=('yasmak',(.85,.3,.2)),long=True,woman=True,arms=('shoulder','swing')),K.lathe('siva',4.4,-6.4,[(1.4,25),(3.2,28.5),(2.8,32),(1.2,34),(1.8,35),(0,35)],12,(1.1,.6,.36))),
 lambda K:man(K,(1.25,.6,.14),hat=('sarik',GR),long=True,sash=WHITE)]
def flag(K,y,t): stick(K,3.6,y,18,58,LEA,.6); K.f('bez',[(3.6,y,45),(3.6,y+15,44),(3.6,y+15,56),(3.6,y,57)],None,t); K.f('bez',[(3.6,y,45),(3.6,y+15,44),(3.6,y+15,56),(3.6,y,57)][::-1],None,t)
def torch(K,x,y,z): stick(K,x,y,z-7,z+5,LEA,.7); ball(K,x,y,z+7,2.1,(2.6,1.2,.2),1.5)
def fork(K,x,y): stick(K,x,y,14,58,LEA,.7); [pipe(K,'demir',(x,y,57),(x,y+q,60),.5,(7,7,7),None,5) for q in(-2.6,0,2.6)]; [pipe(K,'demir',(x,y+q,60),(x,y+q,66),.5,(7,7,7),.2,5) for q in(-2.6,0,2.6)]
CROWD=[lambda K:man(K,R_,long=True,sash=WHITE,arms=('up','fist'),step=.6), lambda K:man(K,BL,hat=('yasmak',WHITE),long=True,woman=True,arms=('fist','up'),step=.6), lambda K:(man(K,(1.2,1.1,.9),(.25,.36,.42),('fes',R_),BLK,R_,vest=GR,arms=('fist','swing')),fork(K,5.,-5.6)), lambda K:(man(K,(.62,.4,.22),hat=('sarik',WHITE),beard=GREY,long=True,arms=('up','up'),step=.5)),
 lambda K:(man(K,(1.1,.95,.7),(.3,.36,.5),('takke',(.7,.2,.15)),vest=(.6,.2,.12),arms=('swing','fist')),torch(K,5.,5.6,43)), lambda K:(man(K,(1.25,.6,.14),hat=('sarik',GR),long=True,arms=('fist','fist'),step=.6)), lambda K:(man(K,(.42,.4,.26),(.3,.27,.22),('fes',(.55,.3,.16)),sash=(.7,.24,.15),arms=('fist','up')),stick(K,5.,-5.6,16,60)), lambda K:man(K,(.55,.2,.5),hat=('yasmak',(1.25,.95,.7)),long=True,woman=True,arms=('up','up'),step=.6)]
def yeniceri(K,step,arms,gun): man(K,R_,BL,('bork',WHITE),(.16,.11,.08),(1.45,1.2,.5),arms=arms,step=step); gun(K); pipe(K,'demir',(-6,5.2,12),(4,5.4,18.5),.7,(5,5,5),.4,7)
SH=lambda K:musket(K,(6.6,-4.4,24.5),(-11,-4.2,47)); GU=lambda K:musket(K,(7.4,-5.4,.5),(7.4,-5.4,45))
GUARD=[lambda K:yeniceri(K,1.25,('shoulder','swing'),SH), lambda K:yeniceri(K,-1.25,('shoulder','swing'),SH), lambda K:yeniceri(K,.25,('stick','swing'),GU), lambda K:yeniceri(K,.5,('front','front'),lambda K:musket(K,(-5,-1,20),(22,-1,30)))]
def sheet(name,who,cw,ch,cols,tall):
    """All in one picture: every figure stands in its own cell, feet 4 pixels above the lower edge."""
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; rows=(len(who)+cols-1)//cols; e=math.asin(C.K); view=Vector((1,-1,0)).normalized(); d=view*math.cos(e)+Vector((0,0,math.sin(e))); up=(Vector((0,0,1))-d*d.z).normalized(); right=Vector((1,1,0)).normalized(); u=tall*math.cos(e)*SC/(ch-12)   # Blender units per pixel
    base=None
    for i,f in enumerate(who):
        K=Kit({k:D+k+'.png' for k in('ahsap','siva')}); 
        if base: K.mats=base
        a=math.radians(17); K.warp=lambda x,y,a=a:(x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a)); g=C.Q2/2; w=K.warp; K.warp=lambda x,y,w=w:(lambda p:((p[0]+p[1])*.7071,(-p[0]+p[1])*.7071))(w(x,y)); f(K); o=K.build(name+str(i)); base=K.mats; c,r=i%cols,i//cols; at=right*((c+.5)*cw-cols*cw/2)*u+up*((rows*ch/2-(r+1)*ch+(14 if name=='isci' else 6)))*u
        for q in o: q.location=at
        for q in o:
            for p in q.data.polygons: p.use_smooth=True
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
SHEETS=dict(halk=(FOLK,112,128,8,50),eylem=(CROWD,128,150,8,62),asker=(GUARD,112,144,4,54),isci=(WORK,128,144,8,58),isgalci=(ISGAL,128,168,8,68))
if __name__=='__main__':
    for n in sys.argv[3:] or SHEETS: sheet(n,*SHEETS[n])
