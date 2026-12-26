# The pictures of the menu bar: small 3D still lifes in gold, enamel, cloth and parchment.
# b3/bin/python v40/simge.py <out dir> [px=384] [spp=64] ids...
import bpy,sys,os,math
from mathutils import Vector,Matrix
out=sys.argv[1]; os.makedirs(out,exist_ok=True); A=dict(a.split('=') for a in sys.argv[2:] if '=' in a); ids=[a for a in sys.argv[2:] if '=' not in a]
PX=int(A.get('px',384)); SPP=int(A.get('spp',64)); pi=math.pi
MATS={}
def mat(n):
    if n in MATS: return MATS[n]
    P={'altin':((1,.62,.16),1,.22),'altinkoyu':((.62,.30,.06),1,.35),'celik':((.80,.86,.92),1,.16),'kirmizi':((.62,.02,.025),0,.32),'mum':((.60,.012,.02),0,.22),'mavi':((.02,.11,.36),0,.22),'turkuaz':((.0,.30,.34),0,.22),'yesil':((.02,.28,.10),0,.4),
       'parsomen':((.93,.76,.48),0,.6),'parsomenk':((.70,.46,.20),0,.7),'tahta':((.26,.10,.035),0,.45),'tas':((.86,.76,.58),0,.6),'tasg':((.60,.50,.36),0,.7),'kursun':((.16,.33,.50),.35,.32),'kum':((.95,.74,.40),0,.8),'cim':((.16,.42,.07),0,.7),'palmiye':((.06,.40,.09),0,.45),
       'deniz':((.0,.34,.44),0,.10),'kopuk':((.92,.98,1),0,.4),'beyaz':((.95,.93,.88),0,.45),'murekkep':((.17,.07,.02),0,.6),'kiremit':((.70,.18,.06),0,.55),'zumrut':((.0,.42,.22),0,.12),'kapi':((.12,.05,.02),0,.6)}[n]
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*P[0],1); b.inputs['Metallic'].default_value=P[1]; b.inputs['Roughness'].default_value=P[2]
    if P[1]==0 and P[2]<.35: b.inputs['Coat Weight'].default_value=.7; b.inputs['Coat Roughness'].default_value=.08
    MATS[n]=m; return m
def put(o,m,bevel=0,seg=3,smooth=True):
    o.data.materials.clear(); o.data.materials.append(mat(m))
    if bevel: b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=.6
    if smooth:
        for p in o.data.polygons: p.use_smooth=True
        if bevel: o.modifiers.new('n','WEIGHTED_NORMAL')
    return o
def ops(f,m,loc,rot=(0,0,0),sc=(1,1,1),bevel=0,**k):
    f(location=loc,rotation=rot,**k); o=bpy.context.object; o.scale=sc; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); return put(o,m,bevel)
M=bpy.ops.mesh
cyl=lambda m,loc,r,h,rot=(0,0,0),bevel=.0,v=48: ops(M.primitive_cylinder_add,m,loc,rot,bevel=bevel,radius=r,depth=h,vertices=v)
sph=lambda m,loc,r,sc=(1,1,1),rot=(0,0,0): ops(M.primitive_uv_sphere_add,m,loc,rot,sc,radius=r,segments=48,ring_count=24)
box=lambda m,loc,s,rot=(0,0,0),bevel=.03: ops(M.primitive_cube_add,m,loc,rot,(s[0]/2,s[1]/2,s[2]/2),bevel)
cone=lambda m,loc,r1,r2,h,rot=(0,0,0),v=48,bevel=0: ops(M.primitive_cone_add,m,loc,rot,bevel=bevel,radius1=r1,radius2=r2,depth=h,vertices=v)
tor=lambda m,loc,R,r,rot=(0,0,0): ops(M.primitive_torus_add,m,loc,rot,major_radius=R,minor_radius=r,major_segments=64,minor_segments=16)
def plate(m,pts,y,th,bevel=.03,bulge=0):   # a flat shape in the picture's plane (x, z), th thick, its face at y-th/2
    n=len(pts); V=[(x,y-th/2,z) for x,z in pts]+[(x,y+th/2,z) for x,z in pts]; F=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    d=bpy.data.meshes.new('p'); d.from_pydata(V,[],F); d.update(); o=bpy.data.objects.new('p',d); bpy.context.scene.collection.objects.link(o)
    import bmesh; bm=bmesh.new(); bm.from_mesh(d); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(d); bm.free()
    return put(o,m,bevel)
def move(objs,mx):
    for o in objs: o.matrix_world=mx@o.matrix_world
def made(f):
    a=set(bpy.data.objects); f(); return [o for o in bpy.data.objects if o not in a]
ROT=lambda a,ax='Y',at=(0,0,0): Matrix.Translation(at)@Matrix.Rotation(a,4,ax)@Matrix.Translation([-v for v in at])
star=lambda R,r,n=8,a0=0,c=(0,0): [(c[0]+math.sin(a0+i*pi/n)*(R if i%2==0 else r),c[1]+math.cos(a0+i*pi/n)*(R if i%2==0 else r)) for i in range(2*n)]
circle=lambda R,c=(0,0),n=64: [(c[0]+math.cos(i*2*pi/n)*R,c[1]+math.sin(i*2*pi/n)*R) for i in range(n)]
def hilal(c,R,y,m='altin',th=.05,a=0):
    P=[]; n=28; off=.42*R; r2=.80*R
    xi=(R*R-r2*r2+off*off)/(2*off); t1=math.acos(xi/R); t2=math.acos((xi-off)/r2)
    P=[(R*math.cos(t1+(2*pi-2*t1)*i/n),R*math.sin(t1+(2*pi-2*t1)*i/n)) for i in range(n+1)]+[(off+r2*math.cos(2*pi-t2-(2*pi-2*t2)*i/n),r2*math.sin(2*pi-t2-(2*pi-2*t2)*i/n)) for i in range(1,n)]
    ca,sa=math.cos(a),math.sin(a); plate(m,[(c[0]+x*ca-z*sa,c[1]+x*sa+z*ca) for x,z in P],y,th,.012)
def alem(x,z,y=0,s=1): sph('altin',(x,y,z+.05*s),.06*s); cyl('altin',(x,y,z+.13*s),.018*s,.14*s); hilal((x,z+.28*s),.10*s,y,a=pi/2,th=.04)
def seal(x,z,y,r):
    import random; R=random.Random(3); plate('mum',[(x+math.cos(i*2*pi/40)*r*(1+.09*math.sin(i*.9+1)+R.uniform(-.02,.02)),z+math.sin(i*2*pi/40)*r*(1+.09*math.sin(i*.9+1))) for i in range(40)],y,.13,.05)
    tor('mum',(x,y-.07,z),r*.66,.028,(pi/2,0,0)); plate('altin',star(r*.50,r*.27,8,0,(x,z)),y-.075,.05,.012)
def cloth(m,x0,x1,z1,z0,y,wave=.10,tail=.30,edge=None,n=36,k=14):   # a hung or flying cloth, waving along x
    d=bpy.data.meshes.new('c'); V=[];F=[]
    for i in range(n+1):
        t=i/n; x=x0+(x1-x0)*t
        for j in range(k+1):
            s=j/k; cut=tail*(1-abs(2*s-1)) if tail else 0; xx=x0+(x1-x0-(cut if x1>x0 else -cut))*t
            V.append((xx,y+wave*math.sin(t*5.2+.4)*t**.5,z1+(z0-z1)*s+.05*math.sin(t*4.5)*t))
    for i in range(n):
        for j in range(k): a=i*(k+1)+j; F.append((a,a+1,a+k+2,a+k+1))
    d.from_pydata(V,[],F); d.materials.append(mat(m)); o=bpy.data.objects.new('c',d); bpy.context.scene.collection.objects.link(o)
    if edge:
        d.materials.append(mat(edge))
        for i in range(n):
            for j in range(k): d.polygons[i*k+j].material_index=1 if j in(0,k-1) or i>=n-2 else 0
    for p in d.polygons: p.use_smooth=True
    s=o.modifiers.new('s','SOLIDIFY'); s.thickness=.045; return o

def ferman():
    w=.84
    # the sheet, bowed a little
    d=bpy.data.meshes.new('f'); V=[];F=[]
    for i in range(25):
        z=.92-1.84*i/24; y=.10*math.cos(i/24*2*pi)-.02
        for x in(-w,w): V.append((x,y,z))
    for i in range(24): F.append((2*i,2*i+1,2*i+3,2*i+2))
    d.from_pydata(V,[],F); o=bpy.data.objects.new('f',d); bpy.context.scene.collection.objects.link(o); put(o,'parsomen'); s=o.modifiers.new('s','SOLIDIFY'); s.thickness=.05
    for z in(.98,-.98):
        cyl('parsomen',(0,.0,z),.19,2*w,(0,pi/2,0),.02); cyl('parsomenk',(0,.0,z),.13,2*w+.03,(0,pi/2,0))
        for s in(-1,1): cyl('altin',(s*(w+.06),0,z),.15,.12,(0,pi/2,0),.03); sph('altin',(s*(w+.20),0,z),.105)
    yy=lambda z:.10*math.cos((.92-z)/1.84*2*pi)-.075
    for i,(z,l) in enumerate(((.62,.80),(.40,1.20),(.20,1.20),(.0,1.0))): box('murekkep' if i else 'altin',(0,yy(z),z),(l,.07,.085 if i else .14),bevel=.02)
    for s in(-1,1): plate('kirmizi',[(.06*s,-.42),(.30*s,-.42),(.34*s,-.98),(.20*s,-.88),(.08*s,-.98)],-.20,.05,.01)
    seal(0,-.42,-.24,.38)
def kalkan_(m='turkuaz',s=1.):
    P=[]; n=16
    top=[(-.80,.74),(-.42,.80),(0,.95),(.42,.80),(.80,.74)]
    side=[(.80*(1-(t)**2.2*.999)+.0,.74-1.80*t) for t in [i/n for i in range(1,n+1)]]
    pts=top+side[:-1]+[(0,-1.06)]+[(-x,z) for x,z in side[:-1][::-1]]
    q=lambda k,dz=0:[(x*k*s,(z*k+dz)*s) for x,z in pts]
    plate('altin',q(1.0),0,.30,.07); plate('altinkoyu',q(.86),-.10,.16,.02); plate(m,q(.82),-.14,.16,.07); return q
def ittifak():
    for s,c in((-1,'kirmizi'),(1,'yesil')):
        def one():
            cyl('altin',(0,.34,.0),.060,2.3,v=24); sph('altin',(0,.34,1.20),.12); sph('altin',(0,.34,-1.17),.09)
            cloth(c,0,s*1.16,1.10,.12,.34,.10,.34,'altin')
        move(made(one),ROT(s*.50,'Y',(0,0,-.30)))
    a=made(lambda:kalkan_('mavi',.92)); b=made(lambda:(plate('altin',star(.52,.32,8,0,(0,.04)),-.24,.08,.02),plate('kirmizi',star(.32,.20,8,0,(0,.04)),-.28,.07,.02),sph('altin',(0,-.31,.04),.11,(1,.6,1))))
    move(a+b,Matrix.Translation((0,-.12,-.12)))
def kilic():   # along +z, the point up
    n=20; L=[];R_=[]
    for i in range(n+1):
        t=i/n; bend=.30*t*t; w=.10+.055*math.sin(min(1,t*1.15)*pi*.9)*(t>.35)-.0; w=w if t<.74 else w*((1-t)/.26)**.8
        L.append((bend-w,-.62+2.15*t)); R_.append((bend+w,-.62+2.15*t))
    plate('celik',L+R_[::-1],0,.085,.028)
    plate('altinkoyu',[(-.02,-.6),(.02,-.6),(.05,.2),(.16,.75),(.11,.75),(.0,.2)],-.045,.02,.004)
    box('altin',(0,0,-.66),(.56,.17,.12),bevel=.05); [sph('altin',(s*.30,0,-.66),.085) for s in(-1,1)]
    cyl('tahta',(0,0,-.90),.082,.40,v=24); [tor('altin',(0,0,z),.084,.02) for z in(-.78,-.90,-1.02)]; sph('altin',(-.03,0,-1.14),.125,(1.25,1,.85)); sph('mum',(-.03,-.10,-1.14),.06)
def sefer():
    def k():
        cyl('altin',(0,0,0),.92,.16,(pi/2,0,0),.05,96); cyl('kirmizi',(0,-.06,0),.80,.18,(pi/2,0,0),.07,96); tor('altin',(0,-.15,0),.52,.032,(pi/2,0,0))
        for i in range(12): a=i*pi/6; sph('altin',(math.cos(a)*.665,-.16,math.sin(a)*.665),.052)
        plate('altin',star(.42,.24,8),-.17,.07,.02); sph('altin',(0,-.20,0),.20,(1,.75,1)); sph('turkuaz',(0,-.33,0),.075)
    move(made(k),Matrix.Translation((0,.22,.04)))
    for s in(-1,1):
        o=made(kilic); 
        if s<0: move(o,Matrix.Scale(-1,4,(1,0,0)))
        move(o,Matrix.Translation((0,-.20-.12*(s>0),0))@ROT(s*.80,'Y'))
def rapor():
    def zarf(m,y):
        box(m,(0,y,0),(2.05,.12,1.36),bevel=.05)
    move(made(lambda:zarf('parsomenk',.22)),ROT(-.16,'Y')@Matrix.Translation((.10,0,.16)))
    zarf('parsomen',0)
    for s in(-1,1): plate('parsomen',[(s*1.0,-.64),(s*1.0,.62),(s*.06,.02)],-.075,.05,.018)
    plate('parsomen',[(-.98,-.66),(.98,-.66),(0,.12)],-.10,.05,.02)
    plate('beyaz',[(-1.0,.67),(1.0,.67),(.10,-.16),(-.10,-.16)],-.135,.06,.025)
    seal(0,-.06,-.22,.34)
    def tuy():   # a quill
        n=16; L=[];Q=[]
        for i in range(n+1): t=i/n; L.append((-.20*math.sin(t*pi)**.7+.12*t*t,.1+1.35*t)); Q.append((.17*math.sin(t*pi)**.7+.12*t*t,.1+1.35*t))
        plate('turkuaz',L+Q[::-1],0,.05,.02); plate('altin',[(-.02,-.42),(.02,-.42),(.14,1.44),(.10,1.44)],-.03,.05,.01); cone('altin',(0,0,-.50),.045,.0,.2,(pi,0,0))
    move(made(tuy),Matrix.Translation((.62,-.34,-.10))@Matrix.Rotation(.42,4,'Y'))
def deniz(R=1.22):
    cyl('altin',(0,0,-.94),R+.06,.16,(0,0,0),.06,96); cyl('deniz',(0,0,-.86),R,.20,(0,0,0),.07,96)
def ada():
    deniz(); sph('kopuk',(0,0,-.80),.98,(1,1,.10)); sph('kum',(0,0,-.78),.92,(1,1,.20)); sph('cim',(-.10,.18,-.70),.70,(1,.85,.42)); sph('cim',(-.42,.30,-.62),.40,(1,1,.8)); sph('tasg',(-.52,.38,-.42),.24,(1,1,1.3))
    P=[(.16+.34*(t/8)**1.7,-.05,-.66+1.30*t/8) for t in range(9)]
    for i in range(8): a,b=Vector(P[i]),Vector(P[i+1]); v=b-a; cone('tahta',(a+b)/2,.115-.006*i,.085-.005*i,v.length*1.12,v.to_track_quat('Z','Y').to_euler(),20)
    top=Vector(P[-1])
    for k in range(9):
        a=k*2*pi/9+.25; n=10; V=[];F=[]
        for i in range(n+1):
            t=i/n; r=.95*t; z=.34*math.sin(t*2.35)-.42*t*t; w=.17*math.sin(min(1,t*1.02+.08)*pi)**.6
            c=top+Vector((math.cos(a)*r,math.sin(a)*r,z)); sd=Vector((-math.sin(a),math.cos(a),0))*w; V+=[c-sd+Vector((0,0,-w*.5)),c,c+sd+Vector((0,0,-w*.5))]
        for i in range(n): F+=[(3*i,3*i+1,3*i+4,3*i+3),(3*i+1,3*i+2,3*i+5,3*i+4)]
        d=bpy.data.meshes.new('y'); d.from_pydata(V,[],F); o=bpy.data.objects.new('y',d); bpy.context.scene.collection.objects.link(o); put(o,'palmiye'); s=o.modifiers.new('s','SOLIDIFY'); s.thickness=.03
    for a in(.4,2.4,4.6): sph('tahta',top+Vector((math.cos(a)*.13,math.sin(a)*.13,-.10)),.10)
    # a small lighthouse
    cone('beyaz',(-.44,-.34,-.24),.20,.14,.82,v=32); cyl('kirmizi',(-.44,-.34,-.22),.178,.17,v=32); cyl('altin',(-.44,-.34,.19),.19,.05,v=32,bevel=.01); cyl('altin',(-.44,-.34,.29),.10,.16,v=24); cone('kirmizi',(-.44,-.34,.46),.17,0,.20,v=32); sph('altin',(-.44,-.34,.58),.04)
    def boat(): sph('tahta',(0,0,0),.20,(1,.42,.42)); cyl('tahta',(0,0,.22),.014,.44); plate('beyaz',[(.03,.06),(.26,.08),(.03,.44)],0,.02,.004)
    move(made(boat),Matrix.Translation((.72,-.74,-.72)))
def sehir():
    cyl('altin',(0,0,-1.0),1.28,.14,bevel=.05,v=96); cyl('cim',(0,0,-.93),1.20,.14,bevel=.05,v=96); cyl('tasg',(0,0,-.88),1.02,.12,bevel=.03,v=8)
    box('tas',(0,.05,-.45),(1.34,1.0,.80),bevel=.03); box('altinkoyu',(0,.05,-.05),(1.42,1.08,.06),bevel=.02)
    cyl('tas',(0,.05,.08),.56,.24,v=24,bevel=.02); sph('kursun',(0,.05,.18),.58,(1,1,.92)); alem(0,.70,.05,1.35)
    for x in(-.47,.47): sph('kursun',(x,-.36,-.04),.24,(1,1,.9)); alem(x,.16,-.36,.5)
    for x in(-.36,0,.36): plate('kapi' if x==0 else 'mavi',[(x-.10,-.84),(x+.10,-.84),(x+.10,-.42),(x+.06,-.32),(x,-.27),(x-.06,-.32),(x-.10,-.42)],-.47,.05,.008); plate('altin',[(x-.14,-.86),(x+.14,-.86),(x+.14,-.40),(x+.08,-.27),(x,-.21),(x-.08,-.27),(x-.14,-.40)],-.452,.05,.01)
    for x in(-.92,.92):
        cyl('tas',(x,.10,-.62),.15,.50,v=12,bevel=.01); cyl('beyaz',(x,.10,.15),.098,1.50,v=20); cyl('altin',(x,.10,.52),.165,.07,v=24,bevel=.02); cone('tas',(x,.10,.45),.10,.155,.10,v=24); cone('kursun',(x,.10,1.09),.125,0,.42,v=24); alem(x,1.26,.10,.45)
    for x in(-.62,.66): cone('palmiye',(x,-.72,-.52),.13,0,.66,v=16)
def pusula():
    cyl('altin',(0,0,0),1.14,.26,(pi/2,0,0),.08,96); cyl('mavi',(0,-.08,0),.98,.22,(pi/2,0,0),.04,96); tor('altin',(0,-.20,0),.80,.025,(pi/2,0,0))
    for i in range(24): a=i*pi/12; box('altin',(math.sin(a)*.89,-.20,math.cos(a)*.89),(.03,.04,.10),(0,a,0),.005)
    plate('altinkoyu',star(.60,.17,4,pi/4),-.21,.06,.015)
    for i in range(4):
        a=i*pi/2; R=lambda x,z:(x*math.cos(a)+z*math.sin(a),-x*math.sin(a)+z*math.cos(a)); m='mum' if i==0 else 'altin'
        plate(m,[R(0,.80),R(.16,.16),R(0,0)],-.25,.10,.01); plate('beyaz',[R(0,.80),R(0,0),R(-.16,.16)],-.25,.10,.01)
    sph('altin',(0,-.32,0),.12); tor('altin',(0,0,1.28),.15,.045,(pi/2,0,0))
def sancak():
    cyl('altinkoyu',(-.86,0,-.08),.06,2.6,v=24); sph('altin',(-.86,0,1.25),.12); sph('altin',(-.86,0,-1.38),.09)
    cloth('kirmizi',-.84,1.12,1.10,-.18,0,.13,.42,'altin')
    plate('altin',star(.36,.21,8,0,(-.06,.50)),-.16,.06,.015); sph('mum',(-.06,-.18,.50),.10,(1,.5,1))
def sohbet():   # coffee in a gilt holder on its tray, over it a word on parchment
    L=lambda prof,m,x=0,y=0,z=0,n=64: turned(prof,m,x,y,z,n)
    L([(.0,-.98),(1.10,-.98),(1.18,-.92),(1.24,-.84),(1.20,-.84),(1.10,-.90),(.0,-.90)],'altin'); tor('altin',(0,0,-.84),1.22,.04)
    L([(.0,-.88),(.30,-.88),(.33,-.82),(.14,-.72),(.13,-.60),(.34,-.44),(.50,-.16),(.55,.06),(.50,.06),(.45,-.14),(.0,-.40)],'altin')
    for i in range(12):
        a=i*2*pi/12; sph('altinkoyu',(math.cos(a)*.52,math.sin(a)*.52,-.10),.055)
    L([(.0,-.30),(.40,-.20),(.52,.06),(.58,.30),(.59,.34),(.53,.34),(.50,.26),(.0,.24)],'beyaz'); tor('altin',(0,0,.34),.56,.022); tor('mavi',(0,0,.16),.565,.022)
    for i in range(10):
        a=i*2*pi/10; sph('kirmizi' if i%2 else 'turkuaz',(math.cos(a)*.555,math.sin(a)*.555,.25),.045)
    cyl('murekkep',(0,0,.27),.50,.03)
    w,h,r=1.02,.44,.20; c=(.10,1.02)
    P=[]
    for cx,cz,a0 in((w-r,h-r,0),(-w+r,h-r,pi/2),(-w+r,-h+r,pi)): P+=[(c[0]+cx+r*math.cos(a0+i*pi/16),c[1]+cz+r*math.sin(a0+i*pi/16)) for i in range(9)]
    P+=[(c[0]-.44,c[1]-h),(c[0]-.52,c[1]-h-.34),(c[0]-.10,c[1]-h)]+[(c[0]+w-r+r*math.cos(1.5*pi+i*pi/16),c[1]-h+r+r*math.sin(1.5*pi+i*pi/16)) for i in range(9)]
    plate('altin',[(c[0]+(x-c[0])*1.07,c[1]+(z-c[1])*1.13) for x,z in P],-.02,.12,.03); plate('parsomen',P,-.08,.12,.03)
    for i,l in enumerate((1.30,1.44,.92)): box('murekkep',(c[0]-(1.44-l)/2,-.15,c[1]+.20-i*.20),(l,.02,.055),bevel=.01)
def turned(prof,m,x=0,y=0,z=0,n=64):
    V=[];F=[]
    for r,h in prof: V+=[(x+math.cos(i*2*pi/n)*r,y+math.sin(i*2*pi/n)*r,z+h) for i in range(n)]
    for k in range(len(prof)-1): F+=[(k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for i in range(n)]
    d=bpy.data.meshes.new('t'); d.from_pydata(V,[],F); o=bpy.data.objects.new('t',d); bpy.context.scene.collection.objects.link(o)
    import bmesh; bm=bmesh.new(); bm.from_mesh(d); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(d); bm.free(); return put(o,m)
def menu():     # the book of the state between its covers, the seal on it, the key of the Divan beside it
    A0=set(bpy.data.objects)
    box('zumrut',(0,.10,0),(1.70,.42,2.10),bevel=.07); box('parsomen',(.10,.10,0),(1.62,.34,1.96),bevel=.03); box('zumrut',(0,-.14,0),(1.74,.10,2.14),bevel=.05); cyl('zumrut',(-.86,.08,0),.24,2.12,bevel=.04)
    for z in(-.66,0,.66): tor('altin',(-.86,.08,z),.25,.035)
    F=[(-.72,-.96),(.78,-.96),(.78,.96),(-.72,.96)]
    for i in range(4):
        a,b=F[i],F[(i+1)%4]; box('altin',((a[0]+b[0])/2,-.205,(a[1]+b[1])/2),(abs(a[0]-b[0])+.05,.04,abs(a[1]-b[1])+.05),bevel=.01)
        plate('altin',star(.20,.11,8,0,a),-.21,.06,.012)
    plate('altin',star(.62,.42,8,0,(.03,.05)),-.21,.06,.02); plate('mavi',star(.52,.35,8,0,(.03,.05)),-.25,.05,.012); hilal((.0,.05),.24,-.30,th=.07); plate('altin',star(.10,.045,5,0,(.22,.05)),-.30,.06,.01)
    for z in(-.50,.50): box('altin',(.88,-.02,z),(.16,.40,.20),bevel=.04)
def odul():
    box('mum',(0,0,-.30),(1.70,1.30,1.10),bevel=.08); box('kirmizi',(0,0,.40),(1.90,1.50,.36),bevel=.08)
    for a in(0,1): box('altin',(0,0,-.30),(.34,1.34,1.12) if a else (1.74,.34,1.12),bevel=.03); box('altin',(0,0,.40),(.36,1.54,.38) if a else (1.94,.36,.38),bevel=.03)
    for s in(-1,1):
        o=ops(M.primitive_torus_add,'altin',(s*.36,0,.86),(pi/2,0,0),(1,.75,1),major_radius=.27,minor_radius=.10,major_segments=48,minor_segments=14); move([o],Matrix.Translation((s*.02,0,.02))@ROT(-s*.45,'Y',(s*.36,0,.86)))
    sph('altin',(0,0,.72),.18,(1,1,.85))
def kupa():
    prof=[(.0,-.10),(.20,-.08),(.46,.12),(.62,.45),(.70,.95),(.74,1.0),(.66,1.0),(.60,.92),(.0,.80)]; n=64; V=[];F=[]
    for r,z in prof: V+=[(math.cos(i*2*pi/n)*r,math.sin(i*2*pi/n)*r,z) for i in range(n)]
    for k in range(len(prof)-1): F+=[(k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for i in range(n)]
    d=bpy.data.meshes.new('k'); d.from_pydata(V,[],F); o=bpy.data.objects.new('k',d); bpy.context.scene.collection.objects.link(o); put(o,'altin')
    for s in(-1,1): ops(M.primitive_torus_add,'altin',(s*.74,0,.52),(pi/2,0,0),(.85,1,1.1),major_radius=.27,minor_radius=.065,major_segments=48,minor_segments=14)
    cyl('altin',(0,0,-.24),.12,.36,bevel=.02); tor('altin',(0,0,-.16),.15,.05); cone('altin',(0,0,-.46),.40,.14,.18); cyl('altin',(0,0,-.58),.46,.10,bevel=.03); box('mavi',(0,0,-.80),(1.10,.90,.36),bevel=.06); box('altin',(0,-.45,-.80),(.52,.04,.18),bevel=.01)
    plate('mum',star(.30,.18,8,0,(0,.52)),-.66,.10,.02); sph('altin',(0,-.72,.52),.09)
ALL=dict(gorev=(ferman,0,1.30),ittifak=(ittifak,0,1.50),sefer=(sefer,0,1.38),rapor=(rapor,-.0,1.30),ada=(ada,1,1.42),sehir=(sehir,1,1.46),dunya=(pusula,0,1.40),sancak=(sancak,0,1.40),menu=(menu,0,1),sohbet=(sohbet,1,1),odul=(odul,1,1),kupa=(kupa,0,1))
def shot(i):
    MATS.clear(); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; f,above,half=ALL[i]; f(); bpy.context.view_layer.update()
    el=.42 if above else .16; az={'gorev':-.30,'rapor':-.22,'ittifak':0,'sefer':0,'dunya':-.18,'sancak':-.1,'odul':.5,'menu':.42,'sohbet':0}.get(i,.12)
    d=Vector((math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el))); cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'
    q=d.to_track_quat('Z','Y'); r=q.to_matrix().inverted(); dg=bpy.context.evaluated_depsgraph_get(); P=[]
    for o in S.objects:
        if o.type=='MESH': e=o.evaluated_get(dg); P+=[r@(o.matrix_world@v.co) for v in e.data.vertices]
    x0,x1,y0,y1=min(p.x for p in P),max(p.x for p in P),min(p.y for p in P),max(p.y for p in P); c=r.inverted()@Vector(((x0+x1)/2,(y0+y1)/2,0)); cam.location=c+d*20; cam.rotation_euler=q.to_euler(); cam.data.ortho_scale=max(x1-x0,y1-y0)*1.05
    def area(loc,size,e,col):
        L=bpy.data.lights.new('l','AREA'); L.size=size; L.energy=e; L.color=col; o=bpy.data.objects.new('l',L); S.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(loc)).to_track_quat('Z','Y').to_euler()
    area((-4,-4.5,5.5),2.2,620,(1,.90,.74)); area((4.5,-3.5,1.5),3.5,130,(.70,.84,1)); area((1.5,4.5,4),2.2,420,(1,.86,.62)); area((0,-6,-1.5),4,60,(1,.92,.8))
    W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True; nt=W.node_tree; N=nt.nodes; bg=N['Background']; g=N.new('ShaderNodeTexCoord'); m=N.new('ShaderNodeSeparateXYZ'); cr=N.new('ShaderNodeValToRGB'); nt.links.new(g.outputs['Generated'],m.inputs[0]); nt.links.new(m.outputs['Z'],cr.inputs[0]); nt.links.new(cr.outputs[0],bg.inputs[0]); E=cr.color_ramp.elements; E[0].position=.0; E[0].color=(.10,.055,.03,1); E[1].position=1; E[1].color=(1,.95,.85,1); e=E.new(.45); e.color=(.20,.17,.15,1); bg.inputs[1].default_value=.75
    S.render.engine='CYCLES'; S.cycles.samples=SPP; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=PX; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - High Contrast' if A.get('look') else 'AgX - Punchy'; S.view_settings.exposure=float(A.get('exp',.35)); S.render.threads_mode='FIXED'; S.render.threads=int(A.get('thr',4)); S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{i}.png'); bpy.ops.render.render(write_still=True)
for i in ids or list(ALL):
    try: shot(i)
    except Exception: import traceback; print('HATA',i,traceback.format_exc()[-600:],flush=True)
