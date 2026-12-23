# The armas on the sancak, gilt metal and enamel, seen from the front: b3/bin/python v40/arma.py <out dir> [spp] [names]
# Afterwards arma_son.py <render dir> <game dir> cuts them to 128 px.
import bpy,sys,os,math
from mathutils import Vector
out=sys.argv[1]; spp=int(sys.argv[2]) if len(sys.argv)>2 else 32; os.makedirs(out,exist_ok=True)
S=None; M={}
C_=dict(altin=(.86,.52,.13,1,.3),koyu=(.42,.22,.05,1,.38),cini=(.012,.17,.15,.0,.22),al=(.42,.012,.018,.0,.22),krem=(.85,.74,.52,.0,.5),yaprak=(.03,.14,.035,.0,.35),odun=(.22,.09,.035,.0,.45),tas=(.6,.46,.27,.0,.55),celik=(.52,.55,.58,1,.28),kil=(.09,.035,.02,.0,.5),ates=(1,.62,.12,0,.4),mavi=(.03,.1,.32,.0,.22),zeytin=(.05,.06,.02,.0,.2),goz=(.85,.36,.02,.0,.2),gri=(.075,.085,.105,.15,.42),acik=(.2,.22,.25,.1,.45),ak=(.85,.83,.78,.0,.5),bal=(.55,.3,.07,.25,.4),yele=(.3,.1,.02,.15,.45),kara=(.012,.01,.012,.0,.15))
def mat(n):
    if n not in M:
        m=bpy.data.materials.new(n); m.use_nodes=True; T=m.node_tree; b=T.nodes['Principled BSDF']; r,g,bl,met,ro=C_[n]; b.inputs['Base Color'].default_value=(r,g,bl,1); b.inputs['Metallic'].default_value=met; b.inputs['Roughness'].default_value=ro
        if met: # chased metal: a fine hammered grain
            no=T.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=11; bu=T.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.35; bu.inputs['Distance'].default_value=.03; T.links.new(no.outputs['Fac'],bu.inputs['Height']); T.links.new(bu.outputs['Normal'],b.inputs['Normal'])
        elif 'Coat Weight' in b.inputs: b.inputs['Coat Weight'].default_value=.6
        if n=='ates': b.inputs['Emission Color'].default_value=(1,.5,.08,1); b.inputs['Emission Strength'].default_value=1.5
        M[n]=m
    return M[n]
def curve(loops,m,z,extrude=0,bevel=0,fill=True,closed=True,taper=None):
    c=bpy.data.curves.new('c','CURVE'); c.dimensions='2D' if fill else '3D'; c.fill_mode='BOTH' if fill else 'FULL'; c.extrude=extrude; c.bevel_depth=bevel; c.bevel_resolution=3
    for L in loops:
        s=c.splines.new('POLY'); s.points.add(len(L)-1); s.use_cyclic_u=closed
        for i,p in enumerate(L): s.points[i].co=(p[0],p[1],p[2] if len(p)>2 else 0,1); s.points[i].radius=taper(i/(len(L)-1)) if taper else 1
    o=bpy.data.objects.new('o',c); o.location.z=z; c.materials.append(mat(m)); S.collection.objects.link(o); return o
def plate(L,m='altin',z=0,t=.05,b=.03,holes=()): return curve([L,*holes],m,z,t,b)
def rod(L,r,m='altin',z=0,closed=False,taper=None): return curve([L],m,z,0,r,False,closed,taper)
def enamel(L,m,rim=.045,z=0,edge='altin'): plate(L,m,z,.04,.0); rod(L,rim,edge,z+.05,True)
def ball(p,r,m='altin',s=(1,1,1),rz=0): bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,radius=r,location=(p[0],p[1],p[2] if len(p)>2 else 0),rotation=(0,0,rz)); o=bpy.context.object; o.scale=s; o.data.materials.append(mat(m)); bpy.ops.object.shade_smooth(); return o
def lathe(prof,m,p=(0,0,0),rz=0,n=48,sz=1):                      # prof: (radius, height); the axis lies in the picture
    V=[];F=[]
    for r,h in prof:
        for i in range(n): a=2*math.pi*i/n; V.append((r*math.cos(a),h,r*math.sin(a)*sz))
    for j in range(len(prof)-1):
        for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    me=bpy.data.meshes.new('l'); me.from_pydata(V,[],F); me.update(); o=bpy.data.objects.new('l',me); o.location=p; o.rotation_euler.z=rz; me.materials.append(mat(m)); [setattr(f,'use_smooth',True) for f in me.polygons]; S.collection.objects.link(o); return o
def arc(cx,cy,r,a,b,n=40,ry=None): return [(cx+r*math.cos(math.radians(a+(b-a)*i/n)),cy+(ry or r)*math.sin(math.radians(a+(b-a)*i/n))) for i in range(n+1)]
def circle(cx,cy,r,n=48): return arc(cx,cy,r,0,360-360/n,n-1)
def turn(L,d,s=1,x=0,y=0,flip=1): a=math.radians(d); return [(x+s*(flip*p[0]*math.cos(a)-p[1]*math.sin(a)),y+s*(flip*p[0]*math.sin(a)+p[1]*math.cos(a))) for p in L]
def bez(P,n=24):                                                  # smooth line through the points
    o=[]; Q=[P[0],*P,P[-1]]
    for i in range(1,len(Q)-2):
        for k in range(n//2): t=k/(n//2); o.append(tuple(.5*(2*Q[i][j]+(Q[i+1][j]-Q[i-1][j])*t+(2*Q[i-1][j]-5*Q[i][j]+4*Q[i+1][j]-Q[i+2][j])*t*t+(3*Q[i][j]-Q[i-1][j]-3*Q[i+1][j]+Q[i+2][j])*t**3) for j in(0,1)))
    return o+[P[-1]]
def leaf(x,y,d,l,w,m='yaprak',z=0,vein=True): # points along d
    L=[(l*t,w*math.sin(math.pi*t**.8)) for t in[i/16 for i in range(17)]]; L=L+[(p[0],-p[1]) for p in L[-2:0:-1]]; enamel(turn(L,d,1,x,y),m,.022,z)
    if vein: rod(turn([(l*.08,0),(l*.85,0)],d,1,x,y),.014,'altin',z+.07)

def capa():
    rod(circle(0,.76,.15),.05); rod([(0,.6),(0,-.72)],.085); lathe([(0,-.62),(.055,-.62),(.075,0),(.055,.62),(0,.62)],'altin',(0,.44,.02),math.pi/2); [ball((s*.62,.44,.02),.1) for s in(-1,1)]
    rod(arc(0,-.12,.68,205,335),.085,taper=lambda t:.75+.5*math.sin(math.pi*t)); [plate(turn([(0,.3),(.2,-.1),(-.02,-.02),(-.2,-.14)],s*22,1,s*.64,-.42),'altin',.02,.03,.02) for s in(-1,1)]; ball((0,.02,.1),.1,'al'); rod(circle(0,.02,.11),.03,'altin',.1)
    rod(bez([(.12,.78),(.34,.6),(.1,.34),(-.2,.16),(.16,-.1),(.2,-.34),(-.16,-.5)]),.036,'krem',.13)
def gunes():
    for i in range(16):
        d=i*22.5
        if i%2: plate(turn([(.42,-.1),(.92,0),(.42,.1)],d),'altin',0,.03,.02)
        else: rod(turn(bez([(.42,0),(.58,.07),(.74,-.06),(.95,.03)]),d),.075,'altin',0,taper=lambda t:1.15-t)
    enamel(circle(0,0,.45),'al',.055,.06); rod(circle(0,0,.32),.018,'altin',.13); [leaf(0,0,i*45+22.5,.3,.07,'krem' if i%2 else 'cini',.11,False) for i in range(8)]; ball((0,0,.16),.085)
def yay():
    L=bez([(-.3,.92),(-.16,.8),(.02,.72),(.26,.42),(.12,.0),(.26,-.42),(.02,-.72),(-.16,-.8),(-.3,-.92)]); rod(L,.075,'altin',0,taper=lambda t:.55+.7*math.sin(math.pi*t)); rod([(-.18,.8),(-.62,0),(-.18,-.8)],.016,'krem',0)
    rod([(.14,-.16),(.12,0),(.14,.16)],.1,'al',.02); [rod(arc(.13,y,.1,0,180),.02,'altin',.05) for y in(-.17,.17)]; rod([(-.72,0),(.7,0)],.035,'odun',.12); plate([(.62,-.12),(.97,0),(.62,.12),(.7,0)],'celik',.12,.02,.02)
    [plate([(-.92,s*.17),(-.66,s*.17),(-.5,s*.02),(-.8,s*.02)],'cini',.12,.02,.012) for s in(-1,1)]
def tug():
    rod([(0,-.95),(0,.42)],.05,'al'); [lathe([(0,-.06),(.09,-.05),(.09,.05),(0,.06)],'altin',(0,y,0)) for y in(-.9,-.5,.3)]; ball((0,.52),.15); lathe([(.0,.0),(.05,.0),(.04,.1),(0,.1)],'altin',(0,.64,0)); a=arc(0,.84,.15,130,410,30); b=arc(0,.89,.115,60+360,120,30); plate(a+[p for p in arc(0,.88,.115,400,140,30)],'altin',0,.02,.012)
    lathe([(.0,.4),(.2,.38),(.26,.28),(.2,.24),(0,.24)],'altin',(0,.02,0),sz=.6)
    for i in range(27): s=(i-13)/13; w=math.sin(i*2.3)*.05; rod(bez([(s*.2,.26),(s*.42+w,.0),(s*.46-w,-.3),(s*.34+w,-.62-.1*math.cos(s*3)+w)]),.045,('kil','al','kil')[i%3],.06-abs(s)*.08+.03*(i%2),taper=lambda t:1.2-.9*t)
    lathe([(.19,.27),(.23,.22),(.19,.17)],'altin',(0,.02,.03),sz=.7)
def karanfil():
    for k,(R,h,n,m,z) in enumerate(((.7,74,9,'al',0),(.52,66,7,'al',.1),(.34,54,5,'al',.2))):
        F=[]                                                      # one fan of cloth with a pinked edge
        for i in range(n*4+1): a=math.radians(90+h*(1-2*i/(n*4))); F.append((R*(1.07 if i%4==2 else 1.0 if i%2 else .9)*math.cos(a),.2+R*(1.07 if i%4==2 else 1.0 if i%2 else .9)*math.sin(a)))
        enamel([(-.05,.1),*F,(.05,.1)],m,.026,z); [rod([(.0,.2),(R*.84*math.cos(a),.2+R*.84*math.sin(a))],.013,'altin',z+.05) for a in[math.radians(90+h*(1-2*i/n)) for i in range(1,n)]]
    enamel([(-.12,.26),(-.2,.36),(-.02,.24),(.0,.38),(.02,.24),(.2,.36),(.12,.26),(.08,-.02),(-.08,-.02)],'yaprak',.026,.3); rod(bez([(0,0),(.03,-.4),(-.02,-.95)]),.04,'altin',.05); leaf(.01,-.5,35,.62,.1,'yaprak',.05); leaf(-.0,-.62,145,.62,.1,'yaprak',.05)
def anahtar():
    r=lambda L:turn(L,-45,1.0,0,0)
    for x,y in((-.0,.72),(-.2,.5),(.2,.5)): rod(r(circle(x,y,.17)),.055)
    p=r([(0,.53)])[0]; ball((*p,.05),.11,'al'); rod(r([(0,.34),(0,-.88)]),.075); [rod(r([(-.09,y),(.09,y)]),.07) for y in(.3,.2,-.5)]
    plate(r([(.04,-.9),(.36,-.9),(.36,-.76),(.27,-.76),(.27,-.7),(.36,-.7),(.36,-.56),(.04,-.56)]),'altin',0,.05,.02)
    c=r([(0,-.9)])[0]; ball(c,.1)
def kandil():
    prof=[(0,-.72),(.2,-.7),(.12,-.6),(.3,-.5),(.47,-.26),(.44,-.02),(.24,.14),(.21,.2),(.36,.42),(.4,.46)]; lathe(prof,'cini',(0,0,0)); [lathe([(r+.0,y-w),(r+.03,y),(r-.0,y+w)],'altin') for r,y,w in((.405,.46,.035),(.225,.17,.045),(.445,-.36,.05),(.475,-.13,.05),(.19,-.7,.045))]
    for i in range(7): a=math.pi*(i+.5)/7; ball((.47*math.cos(a),-.25,.47*math.sin(a)),.05,'al' if i%2 else 'altin')
    [rod([(s*.4,.44,.0),(0,.86,0)],.024,'altin',0) for s in(-1,1)]; rod([(0,.44,.36),(0,.86,0)],.024,'altin'); rod(circle(0,.9,.07),.03); lathe([(0,.44),(.1,.46),(.12,.55),(.05,.7),(0,.8)],'ates')
def migfer():
    lathe([(.5,-.3),(.52,-.1),(.47,.12),(.34,.34),(.15,.5),(.06,.62),(.03,.8),(0,.95)],'altin'); lathe([(.52,-.34),(.56,-.3),(.56,-.14),(.52,-.1)],'cini'); [lathe([(.52,y-.03),(.575,y),(.52,y+.03)],'altin') for y in(-.34,-.1)]
    for i in range(9): a=math.pi*(i+.5)/9; rod([(.5*math.cos(a),-.08,.5*math.sin(a)),(.45*math.cos(a),.14,.45*math.sin(a)),(.32*math.cos(a),.35,.32*math.sin(a)),(.13*math.cos(a),.52,.13*math.sin(a))],.02,'koyu')
    [ball((.57*math.cos(a),-.22,.57*math.sin(a)),.04,'al') for a in[math.pi*(i+.5)/6 for i in range(6)]]
    plate([(-.05,.1),(.05,.1),(.05,-.52),(.12,-.62),(0,-.72),(-.12,-.62),(-.05,-.52)],'altin',.6,.015,.015); [enamel([(s*.5,-.36),(s*.2,-.36),(s*.17,-.6),(s*.3,-.86),(s*.44,-.74)],'cini',.03,.36) for s in(-1,1)]
def top():
    a=math.radians(-72); lathe([(0,-.62),(.07,-.6),(.05,-.5),(.2,-.46),(.24,-.3),(.21,-.1),(.18,.3),(.16,.62),(.22,.68),(.22,.78),(.13,.78),(.12,.5),(0,.5)],'altin',(.02,.2,.1),a); [lathe([(r,y-.035),(r+.035,y),(r,y+.035)],'koyu',(.02,.2,.1),a) for r,y in((.235,-.36),(.215,-.02),(.185,.34))]
    plate([(-.9,-.62),(-.7,-.62),(.12,-.12),(.3,.06),(.0,.14),(-.3,-.04)],'odun',0,.06,.03); c=(.06,-.3); rod(circle(*c,.42),.065,'odun',.3); rod(circle(*c,.48),.03,'altin',.3); [rod([(c[0]+.1*math.cos(t),c[1]+.1*math.sin(t)),(c[0]+.4*math.cos(t),c[1]+.4*math.sin(t))],.035,'odun',.3) for t in[i*math.pi/4 for i in range(8)]]; ball((*c,.32),.11)
    [ball(p,.12,'celik') for p in((.68,-.66,.1),(.92,-.66,.0),(.8,-.47,.05))]
def teber():
    rod([(0,-.95),(0,.7)],.055,'odun'); [lathe([(0,-.05),(.085,-.04),(.085,.04),(0,.05)],'altin',(0,y,0)) for y in(-.92,-.55,-.1,.62)]; plate([(0,.98),(.09,.72),(0,.64),(-.09,.72)],'altin',0,.02,.03)
    for s in(-1,1):
        L=[(s*.05,.42),*[(s*p[0],p[1]) for p in bez([(.05,.42),(.3,.5),(.5,.78),(.68,.7),(.78,.3),(.68,-.1),(.5,-.18),(.3,.1),(.05,.18)])]]; plate(L,'celik',0,.02,.03); rod([(s*p[0],p[1]) for p in bez([(.5,.78),(.68,.7),(.78,.3),(.68,-.1),(.5,-.18)])],.03,'altin',.02); enamel(circle(s*.36,.3,.12),'al',.03,.05); rod(circle(s*.6,.3,.05),.02,'altin',.05)
    ball((0,.3,.08),.1,'cini')
def kilic():
    for s in(-1,1):
        t=lambda L:[(s*x,y) for x,y in turn(L,-42,1.08,.0,-.02)]; z=.1 if s>0 else -.02
        up=bez([(-.06,-.48),(-.1,0),(-.02,.5),(.24,.95)]); dn=bez([(.24,.95),(.17,.5),(.08,.0),(.08,-.48)]); plate(t(up+dn[1:]),'celik',z,.012,.015); rod(t(bez([(.02,-.42),(-.01,0),(.07,.45),(.17,.74)])),.018,'altin',z+.03); rod(t([(-.24,-.44),(-.1,-.5),(.12,-.5),(.26,-.44)]),.05,'altin',z+.02); rod(t(bez([(.0,-.52),(.0,-.7),(.09,-.86)])),.06,'cini',z+.02); ball((*t([(.12,-.9)])[0],z+.03),.085)
    enamel(circle(0,.06,.13),'al',.035,.2)
def zeytin():
    st=bez([(-.52,-.86),(-.26,-.45),(-.04,.0),(.12,.35),(.26,.66)]); rod(st,.04,'altin',0,taper=lambda t:1.4-t)
    for i,f in enumerate((.12,.27,.42,.57,.72,.86)):
        p=st[int(f*(len(st)-1))]; leaf(*p,62+58,.52-.03*i,.115,'yaprak',.02+.01*i); leaf(*p,62-52,.52-.03*i,.115,'yaprak',.02+.01*i)
    leaf(*st[-1],66,.26,.08,'yaprak',.06)
    for x,y in((-.1,-.36),(.24,-.02),(-.12,.22),(.44,.36)): rod([(x,y+.18),(x,y+.08)],.018,'altin',.12); ball((x,y,.14),.115,'zeytin',(.85,1.15,.85)); ball((x-.03,y+.05,.225),.02,'krem')
def ruzgar():
    enamel(circle(0,0,.56),'cini',.05,-.05); [rod([(.5*math.cos(t),.5*math.sin(t)),(.62*math.cos(t),.62*math.sin(t))],.02,'altin',.02) for t in[i*math.pi/12 for i in range(24)]]
    for i in(1,3,5,7,0,2,4,6):
        R,w,z=(.6,.13,.02) if i%2 else (.97,.16,.07); q=i*45; plate(turn([(0,0),(w,w),(R,0)],q),'altin',z,.03,.012); plate(turn([(0,0),(w,-w),(R,0)],q),'al' if i%2==0 else 'koyu',z,.03,.012)
    ball((0,0,.12),.09)
def kopru():
    top_=[(-.95,.0),(-.55,.2),(0,.38),(.55,.2),(.95,.0)]; T=bez(top_); L=T+[(.95,-.42),(-.95,-.42)]; h=[arc(x,-.44,r,8,172,24,ry) +[(x-r,-.42),(x+r,-.42)] for x,r,ry in((0,.27,.56),(-.58,.18,.36),(.58,.18,.36))]; plate(L,'tas',0,.12,.02,h); rod([(p[0],p[1]+.02) for p in T],.05,'altin',.1); [rod(q[:-2],.035,'altin',.13) for q in h]
    [ball((x,y,.12),.075) for x,y in((-.95,.06),(.95,.06),(0,.47))]; lathe([(0,0),(.05,.0),(.04,.14),(0,.2)],'altin',(0,.5,.12))
    [rod(bez([(-.95+i*.19,-.55-k*.16+(.06 if i%2 else -.03)) for i in range(11)]),.06,('mavi','cini')[k%2],.12+k*.06) for k in range(3)]
def kavuk():
    lathe([(0,.86),(.12,.84),(.27,.7),(.31,.4),(.3,.2)],'al'); [rod([(.0,.86,.0)]+[(r*math.cos(a),y,r*math.sin(a)) for r,y in((.13,.84),(.28,.7),(.32,.4))],.02,'altin') for a in[math.pi*(i+.5)/7 for i in range(7)]]
    for i in range(13): s=(i-6)/6; rod(bez([(s*.5-.24,-.34+.1*abs(s)),(s*.56-.06,-.1),(s*.56+.1,.12),(s*.42+.2,.32-.06*abs(s))]),.13,'krem',.12-abs(s)*.25,taper=lambda t:.55+.6*math.sin(math.pi*t))
    lathe([(.44,-.5),(.53,-.42),(.5,-.32)],'altin',sz=.75); enamel(circle(.0,.0,.13),'cini',.04,.3); [ball((.19*math.cos(t),.19*math.sin(t),.3),.03,'krem') for t in[i*math.pi/5 for i in range(10)]]
    [rod(bez([(0,.14),(s*.05,.45),(s*.2,.8)]),.045,m,.3,taper=lambda t:1.1-.8*t) for s,m in((-1.2,'cini'),(1.2,'cini'),(0,'krem'))]
def kitap():
    enamel([(-.9,-.55),(0,-.68),(.9,-.55),(.9,.52),(0,.4),(-.9,.52)],'al',.05,-.1)
    for s in(-1,1):
        P=[(s*x,y) for x,y in bez([(0,-.52),(.3,-.42),(.8,-.46)])]+[(s*x,y) for x,y in bez([(.8,.55),(.3,.6),(0,.48)])]; [plate(P,'krem',.0+k*.035,.012,.006) for k in range(3)]; rod([(s*.12,-.34),(s*.12,.4),(s*.68,.42),(s*.68,-.33)],.016,'altin',.12,True)
        [rod([(s*.2,.28-k*.12),(s*.6,.3-k*.12)],.014,'kil',.11) for k in range(5)]
    rod([(0,-.6),(0,.5)],.05,'altin',.05); rod(bez([(0,.46),(.05,.1),(-.03,-.3),(.05,-.86)]),.04,'cini',.18); a=arc(0,.78,.16,120,420,30); plate(a+arc(0,.83,.125,410,130,30),'altin',0,.02,.012)
def facets(P,F,edge,r=.022):                                     # a chiselled head: the right half is given, the left mirrors it
    for s in(1,-1):
        for f,m in F:
            me=bpy.data.meshes.new('f'); me.from_pydata([(s*P[k][0],P[k][1],P[k][2]) for k in(f if s>0 else f[::-1])],[],[tuple(range(len(f)))]); me.materials.append(mat(m)); o=bpy.data.objects.new('f',me); S.collection.objects.link(o)
        rod([(s*P[k][0],P[k][1],P[k][2]) for k in edge],r)
def kurt():
    P=dict(A=(.5,.97,.0),B=(.15,.5,.24),C=(.62,.3,.05),D=(0,.42,.32),E=(0,.14,.44),F=(.12,.08,.42),G=(.42,.22,.25),V=(.27,.03,.35),H=(.7,.1,.0),I=(.88,-.16,-.08),J=(.56,-.16,.1),K=(.62,-.5,-.08),L=(.38,-.4,.14),M=(.33,-.72,-.02),N=(.15,-.12,.56),O=(0,-.06,.6),P=(0,-.4,.8),Q=(.13,-.41,.74),R=(0,-.55,.74),S=(.24,-.42,.42),T=(.15,-.74,.3),U=(0,-.86,.34),a=(.45,.8,.05),b=(.25,.5,.22),c=(.52,.36,.13))
    facets(P,[(('A','B','C'),'gri'),(('B','G','C'),'gri'),(('D','G','B'),'acik'),(('D','F','G'),'gri'),(('D','E','F'),'acik'),(('C','G','H'),'acik'),(('G','J','H'),'ak'),(('H','J','I'),'acik'),(('G','V','J'),'acik'),(('F','N','V'),'gri'),(('V','L','J'),'ak'),(('J','L','K'),'acik'),(('V','S','L'),'acik'),(('V','N','S'),'ak'),(('S','M','L'),'ak'),(('S','T','M'),'ak'),(('E','O','N','F'),'gri'),(('O','P','Q','N'),'acik'),(('N','Q','S'),'ak'),(('Q','R','T','S'),'ak'),(('R','U','T'),'acik'),(('P','R','Q'),'kara')],'DBACHIJKLMTU')
    for s in(1,-1): plate([(s*.45,.8),(s*.27,.52),(s*.53,.38)],'al',.2,.012,.008); plate([(s*.13,.085),(s*.41,.215),(s*.27,.035)],'goz',.43,.01,.006); ball((s*.265,.105,.455),.035,'kara'); rod([(s*.09,.13,.46),(s*.44,.27,.42)],.035,'kara',0,taper=lambda t:1.2-.6*t)
    ball((0,-.42,.78),.095,'kara',(1.25,.75,.6)); [plate([(s*.06,-.58),(s*.13,-.58),(s*.095,-.72)],'krem',.62,.02,.008) for s in(1,-1)]; rod([(-.17,-.55,.6),(0,-.6,.76),(.17,-.55,.6)],.018,'kara')
def aslan():
    for k,(n,R,m,z) in enumerate(((15,.98,'yele',-.12),(15,.84,'bal',-.02),(13,.68,'yele',.07))):
        for i in range(n):
            d=90+360*(i+.5*(k%2))/n; sq=1-.06*abs(math.cos(math.radians(d))); plate(turn([(.2,-.15),(R*.68*sq,-.13),(R*sq,.05),(R*.7*sq,.13),(.2,.15)],d),m,z,.02,.02); rod(turn(bez([(.3,0),(R*.6*sq,-.02),(R*.96*sq,.045)]),d),.014,'altin',z+.05)
    P=dict(B=(.2,.46,.24),C=(.46,.3,.14),D=(0,.5,.28),E=(0,.16,.46),F=(.1,.08,.46),G=(.4,.17,.3),V=(.25,-.0,.4),J=(.5,-.12,.18),L=(.4,-.42,.18),N=(.15,-.12,.6),O=(0,-.06,.62),P=(0,-.3,.76),Q=(.17,-.29,.68),R=(0,-.42,.74),S=(.3,-.4,.46),T=(.2,-.6,.36),U=(0,-.72,.4))
    facets(P,[(('D','G','C','B'),'bal'),(('D','E','F','G'),'altin'),(('C','G','J'),'bal'),(('G','V','J'),'altin'),(('F','N','V'),'bal'),(('V','S','L','J'),'bal'),(('V','N','S'),'altin'),(('E','O','N','F'),'bal'),(('O','P','Q','N'),'altin'),(('N','Q','S'),'krem'),(('Q','R','T','S'),'krem'),(('S','T','L'),'bal'),(('R','U','T'),'krem'),(('P','R','Q'),'kil')],'DBCJLTU',.02)
    for s in(1,-1): ball((s*.45,.46,.16),.13,'bal',(1,1,.5)); ball((s*.45,.45,.21),.075,'al',(1,1,.5)); plate([(s*.12,.075),(s*.38,.16),(s*.25,.0)],'goz',.47,.01,.006); ball((s*.245,.07,.5),.035,'kara'); rod([(s*.07,.13,.5),(s*.42,.23,.46)],.032,'kil',0,taper=lambda t:1.2-.6*t)
    plate([(-.13,-.27),(.13,-.27),(.05,-.4),(-.05,-.4)],'kara',.74,.02,.02); rod([(0,-.4,.78),(0,-.5,.74)],.016,'kara'); rod([(-.2,-.54,.58),(-.1,-.56,.66),(0,-.5,.74),(.1,-.56,.66),(.2,-.54,.58)],.018,'kara')
ALL='kurt aslan capa gunes yay tug karanfil anahtar kandil migfer top teber kilic zeytin ruzgar kopru kavuk kitap'.split()
for n in sys.argv[3:] or ALL:
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; M.clear(); globals()[n]()
    w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; T=w.node_tree; g=T.nodes.new('ShaderNodeTexGradient'); mp=T.nodes.new('ShaderNodeMapping'); tc=T.nodes.new('ShaderNodeTexCoord'); r=T.nodes.new('ShaderNodeValToRGB'); mp.inputs['Rotation'].default_value=(0,0,math.radians(-115)); mp.inputs['Location'].default_value=(.5,0,0); T.links.new(tc.outputs['Generated'],mp.inputs['Vector']); T.links.new(mp.outputs['Vector'],g.inputs['Vector']); T.links.new(g.outputs['Color'],r.inputs['Fac']); r.color_ramp.elements[0].color=(.05,.035,.03,1); r.color_ramp.elements[1].color=(1.3,1.15,.95,1); T.links.new(r.outputs['Color'],T.nodes['Background'].inputs['Color'])
    for d,e,ang in((( -.55,.75,.8),4.2,.25),((.7,-.3,.6),.8,.6)): l=bpy.data.lights.new('l','SUN'); l.energy=e; l.angle=ang; l.color=(1,.93,.8); o=bpy.data.objects.new('l',l); o.rotation_euler=Vector(d).to_track_quat('Z','Y').to_euler(); S.collection.objects.link(o)
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=2.16; o=bpy.data.objects.new('c',c); o.location=(0,-.6,5); o.rotation_euler=(math.atan2(.6,5),0,0); S.collection.objects.link(o); S.camera=o
    S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=5; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=320; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Punchy'; S.view_settings.exposure=.35; S.render.threads_mode='FIXED'; S.render.threads=2; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{n}.png'); bpy.ops.render.render(write_still=True)
