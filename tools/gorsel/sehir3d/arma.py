# The armas on the sancak, gilt metal and enamel, seen from the front: b3/bin/python v40/arma.py <out dir> [spp] [names]
# Afterwards arma_son.py <render dir> <game dir> cuts them to 128 px.
import bpy,sys,os,math
from mathutils import Vector
out=sys.argv[1]; spp=int(sys.argv[2]) if len(sys.argv)>2 else 32; os.makedirs(out,exist_ok=True)
S=None; M={}
C_=dict(hasir=(.5,.27,.08,.0,.6),ekmek=(.52,.22,.05,.0,.5),bez=(.5,.36,.19,.0,.8),bez2=(.42,.28,.14,.0,.8),bugday=(.62,.36,.08,.0,.6),altin=(.86,.52,.13,1,.3),koyu=(.42,.22,.05,1,.38),cini=(.012,.17,.15,.0,.22),al=(.42,.012,.018,.0,.22),krem=(.85,.74,.52,.0,.5),yaprak=(.03,.14,.035,.0,.35),odun=(.22,.09,.035,.0,.45),tas=(.6,.46,.27,.0,.55),celik=(.52,.55,.58,1,.28),kil=(.09,.035,.02,.0,.5),ates=(1,.62,.12,0,.4),mavi=(.03,.1,.32,.0,.22),sarap=(.09,.008,.03,.0,.18),zeytin=(.05,.06,.02,.0,.2),goz=(.85,.36,.02,.0,.2),gri=(.075,.085,.105,.15,.42),acik=(.2,.22,.25,.1,.45),ak=(.85,.83,.78,.0,.5),bal=(.55,.3,.07,.25,.4),yele=(.3,.1,.02,.15,.45),kara=(.012,.01,.012,.0,.15))
def mat(n):
    if n not in M:
        m=bpy.data.materials.new(n); m.use_nodes=True; T=m.node_tree; b=T.nodes['Principled BSDF']; r,g,bl,met,ro=C_[n]; b.inputs['Base Color'].default_value=(r,g,bl,1); b.inputs['Metallic'].default_value=met; b.inputs['Roughness'].default_value=ro
        if met: # chased metal: a fine hammered grain
            no=T.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=11; bu=T.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.35; bu.inputs['Distance'].default_value=.03; T.links.new(no.outputs['Fac'],bu.inputs['Height']); T.links.new(bu.outputs['Normal'],b.inputs['Normal'])
        elif 'Coat Weight' in b.inputs and n not in('hasir','ekmek','bez','bez2','bugday'): b.inputs['Coat Weight'].default_value=.6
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
# --- The second set -------------------------------------------------------------------------------
def boga():
    P=dict(A=(0,.5,.3),B=(.3,.46,.22),C=(.46,.2,.12),D=(.36,-.1,.24),E=(.24,-.5,.3),F=(.27,-.72,.3),G=(0,-.86,.36),H=(0,.1,.46),I=(0,-.42,.56),J=(.2,.12,.38),K=(.15,-.46,.5))
    facets(P,[(('A','H','J','B'),'yele'),(('B','J','C'),'kil'),(('C','J','D'),'yele'),(('J','K','E','D'),'kil'),(('H','I','K','J'),'yele'),(('K','F','E'),'kil'),(('I','G','F','K'),'krem')],'ABCDEFG',.02)
    for s in(1,-1):
        rod(bez([(s*.24,.44),(s*.6,.44),(s*.84,.62),(s*.8,.95)]),.1,'krem',.16,taper=lambda t:1.15-.95*t); rod(circle(s*.3,.44,.1),.03,'altin',.2); enamel([(s*x,y) for x,y in[(.44,.24),(.86,.2),(.72,.02),(.46,.1)]],'kil',.024,.08); ball((s*.25,.1,.42),.055,'goz'); ball((s*.25,.1,.465),.028,'kara'); ball((s*.12,-.66,.46),.045,'kara',(1,.7,.5))
    rod(arc(0,-.76,.15,200,340),.032,'altin',.52); plate([(0,.44),(.08,.3),(0,.14),(-.08,.3)],'altin',.44,.01,.015)
def geyik():
    P=dict(A=(0,.2,.3),B=(.22,.16,.22),C=(.26,-.06,.2),D=(.17,-.46,.24),E=(.12,-.72,.3),F=(0,-.82,.36),G=(0,-.1,.44),H=(.13,-.12,.38),I=(0,-.58,.5))
    facets(P,[(('A','G','H','B'),'bal'),(('B','H','C'),'yele'),(('C','H','D'),'bal'),(('H','I','E','D'),'yele'),(('G','I','H'),'bal'),(('I','F','E'),'krem')],'ABCDEF',.018)
    for s in(1,-1):
        enamel([(s*x,y) for x,y in[(.22,.14),(.5,.26),(.62,.12),(.42,.0),(.26,.02)]],'yele',.022,.06); ball((s*.17,-.1,.4),.045,'kara'); m=lambda L,r=.05:rod(bez([(s*x,y) for x,y in L]),r,'altin',.12,taper=lambda t:1.1-.75*t)
        m([(.1,.18),(.22,.44),(.5,.62),(.62,.96)],.065); m([(.2,.4),(.34,.36),(.52,.44)]); m([(.42,.56),(.66,.54),(.84,.72)]); m([(.56,.76),(.72,.78),(.8,.92)],.04); m([(.3,.5),(.3,.7),(.36,.9)])
    ball((0,-.7,.5),.075,'kara',(1.2,.8,.6))
def ayi():
    P=dict(A=(0,.62,.2),B=(.36,.56,.12),C=(.66,.2,.0),D=(.68,-.2,.0),E=(.44,-.6,.05),F=(0,-.78,.1),G=(0,.2,.44),H=(.3,.18,.34),I=(.3,-.2,.42),J=(0,-.06,.6),K=(.22,-.42,.5),L=(0,-.52,.56))
    facets(P,[(('A','G','H','B'),'yele'),(('B','H','C'),'kil'),(('C','H','I','D'),'yele'),(('D','I','K','E'),'kil'),(('E','K','L','F'),'yele'),(('G','J','I','H'),'odun'),(('J','L','K','I'),'bal')],'ABCDEF',.02)
    for s in(1,-1): ball((s*.54,.6,.02),.2,'yele',(1,1,.5)); ball((s*.54,.6,.09),.11,'odun',(1,1,.5)); ball((s*.24,.1,.44),.05,'kara'); rod([(s*.12,.18,.48),(s*.36,.26,.42)],.035,'kil')
    ball((0,-.1,.66),.11,'kara',(1.3,.85,.6)); rod([(-.17,-.4,.58),(0,-.32,.66),(.17,-.4,.58)],.022,'kara'); [plate([(s*.09,-.38),(s*.15,-.38),(s*.12,-.52)],'krem',.56,.02,.008) for s in(1,-1)]
def at():
    H=bez([(-.62,-.86),(-.56,-.4),(-.46,.1),(-.28,.5),(-.06,.7),(-.02,.96),(.12,.74),(.24,.56),(.46,.2),(.66,-.06),(.68,-.22),(.52,-.36),(.32,-.24),(.1,-.12),(.1,-.4),(.3,-.86)],16)
    plate(H,'krem',0,.05,.03); rod(H,.03,'altin',.08); ball((.2,.4,.1),.055,'kara'); ball((.58,-.13,.09),.03,'kara')
    for i in range(9): t=i/8; x,y=-.08-.5*t,.74-1.35*t; rod(bez([(x+.1,y+.04),(x-.1,y+.05),(x-.26,y-.14),(x-.2,y-.36)]),.065,('kil','yele')[i%2],.08-.01*(i%2),taper=lambda t:1.15-.95*t)
    for L in([(.36,.36),(.18,-.1)],[(.5,.13),(.38,-.26)],[(.27,.13),(.43,.0)],[(.24,.55),(.3,.3)]): rod(L,.034,'al',.12)
    [ball((x,y,.15),.055) for x,y in((.27,.13),(.43,-.04))]
def baykus():
    B=bez([(0,-.86),(.34,-.7),(.56,-.2),(.5,.3),(.52,.78),(.26,.62),(0,.6)]); L=B+[(-x,y) for x,y in B[-2:0:-1]]; plate(L,'yele',0,.06,.04); rod(L,.026,'altin',.09,True)
    for r in range(4):
        for i in range(5-r): x=(i-(4-r)/2)*.17; y=-.12-r*.15; enamel([(x-.075,y+.05),(x+.075,y+.05),(x+.05,y-.06),(x,y-.1),(x-.05,y-.06)],'bal' if (i+r)%2 else 'krem',.014,.1+.01*r)
    for s in(1,-1): plate(circle(s*.23,.3,.23),'krem',.1,.02,.02); rod(circle(s*.23,.3,.23),.028,'altin',.13); ball((s*.23,.3,.13),.13,'goz',(1,1,.5)); ball((s*.23,.3,.19),.07,'kara',(1,1,.5)); enamel([(s*x,y) for x,y in[(.5,.2),(.62,-.1),(.52,-.5),(.34,-.7),(.42,-.3)]],'kil',.024,.11); [rod([(s*(.12+.08*k),-.8),(s*(.12+.08*k),-.94)],.035,'altin',.1) for k in range(3)]
    plate([(-.09,.24),(.09,.24),(0,.0)],'altin',.2,.03,.02)
def yilan():
    L=bez([(.62,-.42),(.3,-.72),(-.3,-.7),(-.52,-.4),(-.2,-.14),(.3,-.06),(.46,.2),(.16,.42),(-.16,.36),(-.3,.56),(-.1,.8)],30); rod(L,.14,'yaprak',0,taper=lambda t:.25+.95*min(1,t*1.6)); [ball((*L[i],.125),.045,'altin') for i in range(26,len(L)-8,9)]
    enamel([(-.24,.74),(-.1,.98),(.2,.96),(.42,.78),(.22,.62),(-.1,.62)],'yaprak',.03,.1); ball((.1,.86,.18),.045,'goz'); ball((.1,.86,.215),.022,'kara'); rod([(.4,.76),(.58,.72)],.02,'al',.14); [rod([(.58,.72),(.7,.72+s*.08)],.018,'al',.14) for s in(1,-1)]
def akrep():
    for i in range(5): y=.2-.17*i; w=.26-.035*i; enamel([(-w,y+.07),(w,y+.07),(w*.86,y-.08),(-w*.86,y-.08)],'kil',.026,.05); rod([(-w*.6,y),(w*.6,y)],.016,'altin',.12)
    T=bez([(0,-.56),(.1,-.82),(.42,-.84),(.62,-.6),(.56,-.32)],18); [ball((*T[i],.06),.085-.0007*i,'kil') for i in range(0,len(T),4)]; rod(T,.02,'altin',.14); plate([(.48,-.32),(.64,-.32),(.6,-.04)],'altin',.06,.03,.02)
    enamel([(-.22,.28),(.22,.28),(.16,.46),(-.16,.46)],'kil',.026,.06); [ball((s*.08,.38,.15),.032,'al') for s in(1,-1)]
    for s in(1,-1):
        for k in range(4): y=.18-.15*k; rod(bez([(s*.22,y),(s*.46,y+.1-.05*k),(s*.62,y-.14-.03*k)]),.034,'altin',.0)
        rod(bez([(s*.16,.4),(s*.5,.4),(s*.62,.62)]),.05,'kil',.06); plate([(s*x,y) for x,y in[(.52,.6),(.42,.86),(.6,.98),(.56,.78),(.66,.72)]],'kil',.04,.04,.03); plate([(s*x,y) for x,y in[(.7,.6),(.84,.8),(.72,.98),(.72,.8),(.62,.7)]],'altin',.04,.04,.02)
def yunus():
    U=bez([(-.86,-.5),(-.6,-.1),(-.2,.36),(.26,.5),(.6,.3),(.78,.06),(.98,-.06)],20); D=bez([(.98,-.1),(.7,-.14),(.36,.0),(-.02,-.04),(-.4,-.34),(-.68,-.62)],20); enamel(U+D,'cini',.035,.04); enamel(bez([(.7,-.1),(.4,.06),(.02,.04),(-.3,-.2)],18)+[(-.02,-.04),(.36,-.0)],'krem',.012,.09)
    enamel([(-.02,.44),(.02,.8),(.28,.5)],'cini',.03,.02); enamel([(.3,.02),(.12,-.36),(.44,-.1)],'cini',.028,.1); enamel([(-.7,-.42),(-.98,-.36),(-.94,-.58),(-.72,-.9),(-.62,-.62)],'cini',.03,.05); ball((.62,.12,.12),.035,'kara')
    [rod(bez([(-.95+i*.19,-.78+(.07 if i%2 else -.04)-k*.0) for i in range(11)]),.055,'mavi',.0) for k in range(1)]
def ari():
    [enamel(turn([(0,0),(.2,.18),(.55,.24),(.78,.06),(.6,-.14),(.24,-.12)],d,1,s*.1,.16,s),'krem',.022,-.02+.02*k) for s in(1,-1) for k,d in((0,-22),(1,26))]
    for i,(y,w) in enumerate(((.12,.24),(-.06,.31),(-.24,.32),(-.42,.27),(-.6,.17))): ball((0,y,.05),w,'bal' if i%2==0 else 'kara',(1,.42,.62))
    plate([(-.05,-.7),(.05,-.7),(0,-.94)],'kara',.05,.02,.02); ball((0,.32,.06),.24,'yele',(1,.8,.7)); ball((0,.58,.08),.17,'kara'); [ball((s*.11,.62,.2),.055,'al') for s in(1,-1)]; [rod(bez([(s*.06,.7),(s*.16,.86),(s*.34,.9)]),.022,'kara',.1) for s in(1,-1)]
def atnali():
    A=arc(0,.1,.72,-52,232,50); B=arc(0,.1,.42,226,-46,50); L=A+[(-.56,-.72),(-.34,-.72)]+B[0:]+[(.34,-.72),(.56,-.72)]; plate(L,'celik',0,.06,.04); rod(arc(0,.1,.57,-44,224,50),.03,'koyu',.09)
    [ball((.57*math.cos(math.radians(a)),.1+.57*math.sin(math.radians(a)),.1),.05) for a in(-30,0,30,60,120,150,180,210)]; enamel(circle(0,.06,.2),'mavi',.03,.02); plate(circle(0,.06,.12),'ak',.07,.01,.005); ball((0,.06,.1),.06,'kara',(1,1,.4))
def terazi():
    rod([(0,-.76),(0,.72)],.055); lathe([(.34,-.92),(.3,-.86),(.1,-.8),(.05,-.7),(0,-.7)],'altin',sz=.6); ball((0,.82),.1); rod(bez([(-.72,.5),(-.4,.62),(0,.56),(.4,.62),(.72,.5)]),.045,'altin',.04); ball((0,.56,.08),.08,'al')
    for s in(1,-1): [rod([(s*.72,.5),(s*.72+x,-.14)],.014,'altin',.03) for x in(-.24,0,.24)]; lathe([(.26,.0),(.24,-.08),(.13,-.17),(0,-.2)],'altin',(s*.72,-.14,.03)); lathe([(.265,-.02),(.285,0),(.265,.02)],'koyu',(s*.72,-.14,.03))
    [ball((.72+x,-.08+y,.12),.075,'al') for x,y in((-.08,0),(.08,0),(0,.1))]; plate([(-.86,-.12),(-.58,-.12),(-.6,.06),(-.84,.06)],'celik',.1,.03,.02)
def kumsaati():
    [lathe([(0,y-.07),(.5,y-.07),(.55,y),(.5,y+.07),(0,y+.07)],'odun',sz=.6) for y in(-.82,.82)]; [lathe([(.5,y-.03),(.565,y),(.5,y+.03)],'altin',sz=.62) for y in(-.76,.76)]; [lathe([(.05,-.76),(.07,-.76),(.07,.76),(.05,.76)],'altin',(s*.44,0,.0)) for s in(1,-1)]
    lathe([(.34,-.75),(.37,-.5),(.27,-.2),(.045,0),(.27,.2),(.37,.5),(.34,.75)],'krem'); lathe([(.355,-.74),(.385,-.56),(.35,-.42),(.0,-.34)],'yele',sz=1.03); lathe([(.05,.03),(.2,.13),(.3,.24),(.0,.3)],'yele',sz=1.05); lathe([(.05,-.04),(.085,0),(.05,.04)],'altin')
def yaba():
    rod([(0,-.95),(0,.36)],.055,'odun'); [lathe([(0,-.05),(.09,-.04),(.09,.04),(0,.05)],'altin',(0,y,0)) for y in(-.92,-.3,.3)]
    plate([(-.06,.3),(.06,.3),(.055,.72),(.14,.68),(0,.98),(-.14,.68),(-.055,.72)],'celik',.02,.03,.02)
    for s in(1,-1): rod(bez([(0,.32),(s*.3,.3),(s*.46,.44),(s*.46,.66)]),.065,'celik',.02); plate([(s*x,y) for x,y in[(.34,.6),(.58,.6),(.48,.92)]],'celik',.02,.03,.02); rod(bez([(s*.04,.14),(s*.22,.06),(s*.3,.18)]),.03,'altin',.05)
    rod(bez([(-.12,.2),(.12,.08),(-.12,-.04),(.12,-.16)]),.04,'al',.07); ball((0,.32,.1),.09,'cini')
def oklar():
    for a in(-34,34,0):
        t=lambda L:turn(L,a,1,0,-.06); z=.1 if a==0 else .0; rod(t([(0,-.72),(0,.7)]),.035,'odun',z); plate(t([(-.11,.64),(0,.72),(.11,.64),(0,1.0)]),'celik',z,.03,.02); [enamel(t([(s*.02,-.5),(s*.16,-.62),(s*.16,-.92),(s*.02,-.8)]),'al' if a else 'cini',.018,z+.02) for s in(1,-1)]
    rod([(-.17,-.08),(.17,-.08)],.075,'altin',.16); [rod(bez([(s*.02,-.1),(s*.22,-.24),(s*.12,-.44)]),.035,'al',.2) for s in(1,-1)]; ball((0,-.08,.24),.075,'al')
def gurz():
    for a in(-40,40):
        t=lambda x,y:turn([(x,y)],a,1,0,-.04)[0]; z=.12 if a>0 else -.02; rod([t(0,-.86),t(0,.46)],.05,'odun',z); [ball((*t(0,y),z),.075) for y in(-.86,-.62,.38)]; c=t(0,.64); ball((*c,z),.2,'celik')
        for i in range(8): q=math.radians(a+i*45); r=lambda k,w=0:(c[0]+k*math.cos(q)-w*math.sin(q),c[1]+k*math.sin(q)+w*math.cos(q)); plate([r(.12,.08),r(.34),r(.12,-.08)],'altin',z,.03,.012)
        ball((*c,z+.17),.075,'al')
def dumen():
    for i in range(8): q=math.radians(22.5+i*45); p=lambda r:(r*math.cos(q),r*math.sin(q)); rod([p(.16),p(.66)],.05,'odun',.02); rod([p(.66),p(.96)],.07,'odun',.02,taper=lambda t:.7+.7*math.sin(math.pi*(t*.8+.15))); ball((*p(.98),.02),.05)
    plate(circle(0,0,.7),'odun',.02,.05,.03,[circle(0,0,.52)[::-1]]); rod(circle(0,0,.61),.028,'altin',.1); rod(circle(0,0,.72),.022,'altin',.06); ball((0,0,.04),.2,'altin',(1,1,.7)); ball((0,0,.16),.09,'al')
def fener():
    lathe([(.36,-.7),(.33,-.66),(.22,.24),(0,.24)],'krem'); [lathe([(r,y),(r+.012,y),(r-.018,y+.17),(r-.03,y+.17)],'al',sz=1.02) for r,y in((.336,-.62),(.292,-.26),(.248,.08))]; lathe([(.3,.24),(.32,.28),(.3,.32),(0,.32)],'altin'); lathe([(.17,.32),(.18,.34),(.18,.58),(0,.58)],'ates'); [rod([(.19*math.cos(a),.32,.19*math.sin(a)),(.19*math.cos(a),.6,.19*math.sin(a))],.018,'altin') for a in[math.pi*(i+.5)/4 for i in range(4)]]
    lathe([(.27,.58),(.2,.68),(.05,.8),(0,.82)],'cini'); ball((0,.86),.06); plate([(-.07,-.7),(.07,-.7),(.07,-.5),(0,-.42),(-.07,-.5)],'kil',.34,.01,.012)
    [rod(turn([(.3,0),(.82-.1*abs(k),0)],k*18+(0 if s>0 else 180),1,0,.46),.045,'altin',-.05,taper=lambda t:1.1-.8*t) for s in(1,-1) for k in(-1,0,1)]
    plate(bez([(-.72,-.9),(-.6,-.7),(-.3,-.62),(.3,-.62),(.62,-.72),(.76,-.9)]),'tas',.0,.1,.04); rod(bez([(-.92+i*.184,-.86+(.05 if i%2 else -.03)) for i in range(11)]),.06,'mavi',.16)
def gul():
    rod(bez([(.0,-.1),(.05,-.5),(-.04,-.95)]),.045,'yaprak'); leaf(.03,-.5,32,.56,.16,'yaprak',.02); leaf(.0,-.62,148,.56,.16,'yaprak',.02); [leaf(0,.3,a,.72,.13,'yaprak',-.08,False) for a in(215,270,325)]
    for k,(n,R,r) in enumerate(((5,.36,.33),(5,.22,.27),(3,.1,.2))):
        for i in range(n): q=math.radians(90+360*(i+.5*(k%2))/n); c=(R*math.cos(q),.32+R*math.sin(q)); enamel(arc(*c,r,0,350,28),'al',.026,.0+.1*k+.004*i)
    rod([(.02+.012*i*math.cos(i*.42),.32+.012*i*math.sin(i*.42)) for i in range(15)],.024,'altin',.36)
def simsek():
    L=[(.18,.98),(-.46,.04),(-.06,.06),(-.3,-.98),(.5,.18),(.08,.16),(.52,.98)]; plate(L,'altin',.06,.07,.03); plate([(.22,.86),(-.28,.12),(.06,.13),(-.12,-.56),(.32,.26),(-.04,.24),(.36,.86)],'ates',.15,.02,.01)
    [ball((x,y,-.08),r,'celik',(1.2,.8,.5)) for x,y,r in((-.6,.62,.24),(-.3,.78,.26),(.62,.66,.24),(.82,.5,.17),(-.82,.46,.16))]
def alev():
    f=lambda k,m,z:enamel([(x*k,-.86+(y+.86)*k) for x,y in bez([(0,-.86),(.46,-.72),(.62,-.3),(.44,.1),(.4,.4),(.22,.14),(.12,.6),(-.08,.98),(-.12,.5),(-.34,.24),(-.42,.5),(-.6,.06),(-.6,-.42),(-.4,-.74),(0,-.86)],18)[:-1]],m,.03,z); f(1,'al',0); f(.72,'altin',.1); f(.44,'ates',.18)
def dag():
    for P,z in(([(-.98,-.6),(-.5,.36),(-.02,-.6)],-.08),([(.06,-.6),(.56,.22),(.98,-.6)],-.06)): plate(P,'gri',z,.06,.03); a,b,c=P; plate([tuple(b[j]+(a[j]-b[j])*.34 for j in(0,1)),b,tuple(b[j]+(c[j]-b[j])*.34 for j in(0,1)),(b[0]+.03,b[1]-.2)],'ak',z+.09,.02,.01)
    plate([(-.66,-.6),(0,.82),(.66,-.6)],'acik',.04,.08,.03); plate([(0,.82),(.66,-.6),(.1,-.6),(.16,-.1),(-.02,.2)],'gri',.14,.01,.006); plate([(-.24,.3),(0,.82),(.24,.3),(.12,.38),(.04,.2),(-.08,.36)],'ak',.17,.02,.012)
    [leaf(x,-.76,90,.44,.13,'yaprak',.22,False) for x in(-.72,-.46,.5,.76)]; rod([(-.96,-.66),(.96,-.66)],.06,'altin',.2)
def yuzuk():
    rod(arc(0,-.26,.52,80,450,60),.11); rod(arc(0,-.26,.52,80,450,60),.035,'koyu',.09); lathe([(.2,.2),(.3,.3),(.32,.36),(0,.36)],'altin'); [ball((s*.36,.16,.06),.075,'cini') for s in(1,-1)]
    P=[(0,.3),(.3,.52),(.2,.78),(-.2,.78),(-.3,.52)]; plate(P,'al',.12,.08,.03); [rod([a,b],.022,'altin',.24) for a,b in(((-.3,.52),(.3,.52)),((-.12,.52),(0,.3)),((.12,.52),(0,.3)),((-.12,.52),(-.2,.78)),((.12,.52),(.2,.78)))]; rod(P,.032,'altin',.22,True); [rod([(s*.5,.6),(s*.7,.68)],.028,'altin',.05) for s in(1,-1)]; rod([(0,.88),(0,1.0)],.028,'altin',.05)
def ibrik():
    lathe([(.26,-.92),(.28,-.86),(.12,-.76),(.36,-.5),(.44,-.22),(.34,.04),(.14,.22),(.1,.44),(.16,.52)],'altin',(-.06,0,0)); lathe([(.17,.52),(.16,.58),(.06,.74),(.03,.86),(0,.88)],'cini',(-.06,0,0)); ball((-.06,.92),.05)
    rod(bez([(.26,-.3),(.56,-.16),(.6,.2),(.82,.44)]),.075,'altin',0,taper=lambda t:1.2-.6*t); rod(bez([(-.18,.44),(-.56,.42),(-.64,.0),(-.42,-.26)]),.05,'altin'); [lathe([(r,y-.03),(r+.025,y),(r,y+.03)],'koyu',(-.06,0,0)) for r,y in((.44,-.22),(.14,.24),(.37,-.48))]
    [leaf(-.06,-.24,a,.24,.07,'al',.44,False) for a in range(0,360,60)]; ball((-.06,-.24,.5),.05)
def cinar():
    rod(bez([(0,-.8),(-.03,-.4),(.0,.1)]),.13,'odun',taper=lambda t:1.35-.6*t); [rod(bez([(0,-.25),(s*.16,.0),(s*x,y)]),.055,'odun',.02,taper=lambda t:1.2-.6*t) for s,x,y in((1,.42,.24),(-1,.42,.24),(1,.16,.4),(-1,.2,.42))]; [rod(bez([(s*.04,-.72),(s*.2,-.8),(s*.42,-.86)]),.07,'odun',0,taper=lambda t:1.2-.8*t) for s in(1,-1)]
    for k,(x,y,r) in enumerate(((-.58,.16,.27),(.58,.16,.27),(-.36,.48,.29),(.36,.48,.29),(0,.68,.29),(0,.3,.3))): C=[(x+r*(1+.12*math.cos(i*math.pi*2/9*3))*math.cos(math.radians(i*10)),y+r*(1+.12*math.cos(i*math.pi*2/9*3))*math.sin(math.radians(i*10))) for i in range(36)]; enamel(C,'yaprak',.024,.1+.02*k); [leaf(x+r*.45*math.cos(math.radians(a)),y+r*.45*math.sin(math.radians(a))-.06,90,.15,.045,'bal',.17+.02*k,False) for a in(90,210,330)]
    rod([(-.6,-.9),(.6,-.9)],.05,'altin',.04)
def basak():
    for s,b in((-1,.42),(1,.42),(0,0)):
        st=bez([(0,-.92),(s*b*.3,-.3),(s*b*.8,.3),(s*b*1.3,.72)]) if s else [(0,-.92+.09*i) for i in range(20)]; z=.0 if s else .08; rod(st,.026,'altin',z)
        for i in range(7):
            p=st[int((.5+.075*i)*(len(st)-1))]; d=90-s*24; [leaf(*p,d+q*38,.24,.062,'bal' if i%2 else 'altin',z+.03+.01*i,False) for q in(1,-1)]
        leaf(*st[-1],90-s*26,.24,.06,'bal',z+.1,False)
    rod([(-.13,-.4),(.13,-.4)],.06,'al',.14); [rod(bez([(0,-.42),(s*.2,-.54),(s*.16,-.72)]),.034,'al',.15) for s in(1,-1)]
def uzum():
    for r,n in enumerate((4,5,4,3,2,1)):
        for i in range(n): x=(i-(n-1)/2)*.25; y=.3-r*.21; ball((x,y,.06+.05*((i+r)%2)),.15,'al' if r==9 else 'sarap'); ball((x-.04,y+.05,.19+.05*((i+r)%2)),.022,'krem')
    rod(bez([(0,.36),(.02,.66),(.14,.95)]),.045,'odun'); [enamel(turn([(0,0),(.1,.24),(.3,.2),(.36,.36),(.56,.2),(.5,.02),(.3,-.1)],a,1,0,.52,s),'yaprak',.028,.16) for s,a in((1,12),(-1,-12))]; rod(bez([(.02,.7),(-.2,.84),(-.3,.72),(-.42,.9)]),.02,'altin',.1)
def koc():
    P=dict(A=(0,.5,.3),B=(.24,.46,.24),C=(.3,.16,.2),D=(.22,-.3,.26),E=(.16,-.66,.32),F=(0,-.8,.38),G=(0,.12,.5),H=(.15,.1,.42),I=(0,-.46,.56))
    facets(P,[(('A','G','H','B'),'ak'),(('B','H','C'),'acik'),(('C','H','D'),'ak'),(('H','I','E','D'),'acik'),(('G','I','H'),'krem'),(('I','F','E'),'krem')],'ABCDEF',.018)
    for s in(1,-1):
        L=[(s*(.5+(.42-.052*t)*math.cos(math.radians(150-t*62))),.18+(.42-.052*t)*math.sin(math.radians(150-t*62))) for t in[i*.14 for i in range(50)]]; rod(L,.125,'bal',.08,taper=lambda t:1.15-.85*t); [ball((*L[i],.17),.034,'altin') for i in range(3,40,5)]
        enamel([(s*x,y) for x,y in[(.26,.1),(.5,-.02),(.46,-.18),(.28,-.06)]],'krem',.02,.2); ball((s*.19,.06,.42),.045,'kara')
    [ball((x,y,.3),.11,'krem') for x,y in((0,.6),(-.15,.55),(.15,.55),(-.08,.45),(.08,.45))]; rod([(-.09,-.62),(0,-.7),(.09,-.62)],.02,'kara',.5)
def fil():
    for s in(1,-1): enamel([(s*x,y) for x,y in bez([(.2,.5),(.66,.72),(.96,.4),(.88,-.12),(.52,-.36),(.26,-.14)],16)],'gri',.03,.0); enamel([(s*x,y) for x,y in bez([(.32,.36),(.62,.5),(.78,.28),(.72,-.02),(.5,-.16),(.32,.0)],16)],'acik',.014,.06)
    P=dict(A=(0,.7,.2),B=(.28,.6,.16),C=(.4,.22,.16),D=(.24,-.2,.24),E=(0,-.2,.4),G=(0,.3,.44),H=(.2,.24,.38)); facets(P,[(('A','G','H','B'),'acik'),(('B','H','C'),'gri'),(('C','H','D'),'acik'),(('G','E','D','H'),'gri')],'ABCD',.018)
    T=bez([(0,.0),(0,-.4),(.02,-.8),(.26,-.92),(.4,-.7)],22); rod(T,.16,'acik',.36,taper=lambda t:1.1-.65*t); [rod([(T[i][0]-.11+.001*i,T[i][1]),(T[i][0]+.11-.001*i,T[i][1])],.014,'koyu',.5) for i in range(4,26,5)]
    for s in(1,-1): rod(bez([(s*.2,-.2),(s*.3,-.52),(s*.54,-.56),(s*.62,-.34)]),.065,'krem',.3,taper=lambda t:1.2-.95*t); lathe([(.08,-.03),(.1,0),(.08,.03)],'altin',(s*.215,-.27,.3)); ball((s*.22,.16,.4),.042,'kara')
    enamel([(-.18,.62),(.18,.62),(.14,.4),(0,.26),(-.14,.4)],'al',.024,.36); ball((0,.46,.46),.06)
def hancer():
    t=lambda L:turn(L,-32,1.0,-.02,0); B=bez([(-.13,.1),(-.16,-.3),(-.04,-.66),(.34,-.9)],20)+bez([(.34,-.9),(.14,-.56),(.1,-.3),(.13,.1)],20)[1:]; plate(t(B),'celik',0,.04,.03); rod(t(bez([(0,.06),(-.03,-.3),(.06,-.6),(.24,-.8)])),.022,'altin',.07)
    plate(t([(-.34,.06),(-.3,.2),(.3,.2),(.34,.06),(.1,.1),(-.1,.1)]),'altin',.03,.05,.03); enamel(t([(-.1,.2),(.1,.2),(.14,.44),(.08,.66),(-.08,.66),(-.14,.44)]),'cini',.028,.04); plate(t([(-.2,.66),(.2,.66),(.16,.8),(0,.92),(-.16,.8)]),'altin',.04,.05,.03)
    [ball((*t([q])[0],.13),r,m) for q,r,m in(((0,.32),.055,'al'),((0,.5),.055,'al'),((0,.76),.065,'al'),((0,.12),.05,'cini'))]
def nazar():
    plate(circle(0,-.12,.8),'mavi',0,.07,.05); rod(circle(0,-.12,.8),.035,'altin',.03,True); plate(circle(0,-.12,.54),'ak',.13,.02,.02); plate(circle(0,-.12,.36),'cini',.18,.02,.02); ball((0,-.12,.2),.2,'kara',(1,1,.4)); ball((-.07,-.03,.29),.04,'ak'); rod(circle(0,.8,.1),.035,'altin',.02,True)
def sorguc():
    for s,x,y,m in((-1,.7,.5,'ak'),(1,.7,.5,'ak'),(-1,.4,.72,'al'),(1,.4,.72,'al'),(0,0,.84,'ak')):
        st=bez([(0,-.2),(s*x*.35,.2),(s*x,y)]) if s else [(0,-.2+.055*i) for i in range(20)]; n=len(st); z=.02+(.05 if m=='al' else .1 if not s else 0)
        W=[.03+.13*math.sin(math.pi*min(1,.12+.86*i/n)) for i in range(n)]; N=[(st[max(0,i-1)],st[min(i+1,n-1)]) for i in range(n)]; N=[((b[1]-a[1])/math.dist(a,b),-(b[0]-a[0])/math.dist(a,b)) for a,b in N]; e=lambda q:[(p[0]+q*w*k[0]*(1 if i%2 else .84),p[1]+q*w*k[1]*(1 if i%2 else .84)) for i,(p,w,k) in enumerate(zip(st,W,N))]; plate(e(1)+e(-1)[::-1],m,z,.02,.015)
        rod(st,.02,'altin',z+.09)
    enamel([(0,.1),(.26,-.12),(.36,-.42),(.2,-.74),(0,-.92),(-.2,-.74),(-.36,-.42),(-.26,-.12)],'cini',.04,.16); ball((0,-.42,.24),.17,'al',(1,1.2,.6)); [ball((.27*math.cos(q),-.42+.33*math.sin(q),.24),.04,'krem') for q in[i*math.pi/5 for i in range(10)]]; [ball((s*.44,-.42,.14),.07) for s in(1,-1)]
def davul():
    lathe([(.62,-.42),(.64,-.38),(.64,.3),(.62,.34)],'al',sz=.5); plate([(p[0],p[1]) for p in arc(0,.34,.62,0,354,50,.26)],'krem',.1,.03,.02); rod(arc(0,.34,.64,0,354,50,.28),.05,'altin',.12,True); rod(arc(0,-.42,.64,180,360,40,.24),.05,'altin',.28)
    Z=[(-.62+i*.155,.12 if i%2 else -.6) for i in range(9)]; rod([(x,y-.16*math.sqrt(max(0,1-(x/.64)**2))) for x,y in Z],.022,'krem',.36); [(rod([(s*.05,.42),(s*.72,.92)],.038,'odun',.26),ball((s*.02,.4,.27),.075,'odun')) for s in(1,-1)]
# ---- not armas: the pictures of the governor's page (assets/ui/vali, vali_son.py)
def ekmek():
    lathe([(0,-.8),(.6,-.8),(.7,-.74),(.86,-.18),(.9,-.12),(.84,-.1),(.6,-.3),(0,-.34)],'hasir',sz=.55)
    for j in range(5): rod([(p[0],p[1]) for p in arc(0,-.68+j*.125,.675+j*.045,180,360,30,.1)],.03,'odun' if j%2 else 'hasir',.36+.028*j)
    [rod([(x*.8,-.78-.08*(1-x*x)),(x*.98,-.2-.1*(1-x*x))],.03,'odun',.44*math.sqrt(1-x*x)+.06) for x in(-.86,-.6,-.32,0,.32,.6,.86)]; rod(arc(0,-.14,.88,0,360,60,.2),.055,'odun',.1,True)
    for x,y,z,r,g in((-.42,.12,.0,.4,20),(.42,.1,.02,.4,-24),(0,.36,-.1,.42,4),(-.02,.0,.34,.42,-8)):
        ball((x,y,z),r,'ekmek',(1.05,.72,.7),math.radians(g)); [rod(turn([(d-.07,-.17),(d+.0,.03),(d+.07,.2)],g,1,x,y),.022,'krem',z+r*.655-abs(d)*.2) for d in(-.2,0,.2)]
def ambar():
    for x,y,z,k,m in((-.44,-.1,.0,1.,'bez'),(.46,-.16,.04,.94,'bez2'),(.0,-.36,.44,.92,'bez')):
        o=lathe([(0,-.54*k),(.34*k,-.54*k),(.47*k,-.44*k),(.5*k,-.2*k),(.44*k,.06*k),(.33*k,.24*k),(.29*k,.32*k),(.37*k,.42*k),(.36*k,.47*k),(.27*k,.41*k),(0,.4*k)],m,(x,y,z)); [setattr(v,'co',Vector((v.co.x*f,v.co.y,v.co.z*f))) for v in o.data.vertices for f in[1+.045*math.sin(7*math.atan2(v.co.z,v.co.x)+x*9)*(1-abs(v.co.y)/k)+.03*math.sin(13*math.atan2(v.co.z,v.co.x)+v.co.y*6)]]; rod(arc(x,y+.42*k,.35*k,0,350,30,.12*k),.05*k,m,z+.08,True)
        ball((x,y+.4*k,z+.06),.3*k,'bugday' if z!=.04 else 'kil',(1,.5,.9)); R_=__import__('random').Random(int(x*100)); [ball((x+R_.uniform(-.24,.24)*k,y+.42*k+R_.uniform(-.06,.1)*k,z+.26*k),.034,'ekmek' if z!=.04 else 'odun',(1.5,1,1),R_.random()*3) for _ in range(26)]
        rod([(x-.16*k,y-.2*k),(x,y-.06*k),(x+.16*k,y-.2*k),(x,y-.34*k),(x-.16*k,y-.2*k)],.018,'koyu',z+.44*k)
    plate([(-.95,-.86),(.95,-.86),(.95,-.76),(-.95,-.76)],'odun',-.05,.2,.02)
def asker():
    rod([(-.62,-.95),(-.62,.86)],.045,'odun'); ball((-.62,.92,0),.085); F=bez([(-.6,.8),(-.2,.86),(.22,.72),(.62,.8)],20); G=bez([(.62,.8),(.4,.5),(.62,.2)],10)+bez([(.62,.2),(.22,.12),(-.2,.26),(-.6,.18)],20); enamel(F+G[1:],'al',.03,.02); rod([(-.05+.17*math.cos(math.radians(a)),.5+.17*math.sin(math.radians(a))) for a in range(50,311,10)],.045,'altin',.1,taper=lambda t:.3+math.sin(math.pi*t))
    lathe([(.4,-.27),(.42,-.24),(.42,.2),(.4,.23)],'cini',(.16,-.5,.12),.0,sz=.6); plate([(.16+p[0],-.5+p[1]) for p in arc(0,.23,.4,0,354,40,.17)],'krem',.2,.03,.02); rod([(.16+p[0],-.5+p[1]) for p in arc(0,.23,.41,0,354,40,.18)],.036,'altin',.22,True); rod([(.16+p[0],-.5+p[1]) for p in arc(0,-.27,.41,180,360,30,.16)],.036,'altin',.34)
    Q=[(-.24+i*.1,-.34 if i%2 else -.74) for i in range(9)]; rod([(x,y-.08*math.sqrt(max(0,1-((x-.16)/.42)**2))) for x,y in Q],.018,'krem',.42); [(rod([(.16+s*.05,-.22),(.16+s*.5,.12)],.03,'odun',.36),ball((.16+s*.02,-.24,.37),.06,'odun')) for s in(1,-1)]
def _para(L):
    for x,y,n,z in L:
        for i in range(n): k=(.018*((i*7)%3-1)); lathe([(0,-.045),(.3,-.045),(.325,-.03),(.325,.03),(.3,.045),(.24,.045),(.235,.03),(0,.03)],'altin',(x+k,y+i*.1,z),0,40,.5)
def hafif(): _para([(-.2,-.35,2,.2),(.3,-.3,1,.0)])
def orta(): _para([(-.36,-.4,4,.1),(.36,-.44,3,.2),(.02,-.62,1,.5)])
def agir(): _para([(-.5,-.36,6,.0),(.5,-.4,5,.05),(.0,-.5,8,.3),(-.3,-.8,2,.62),(.42,-.82,1,.66)])
def altin_sandik():
    R_=__import__('random').Random(4)
    B=lambda P,m,z,t:plate(P,m,z,t,.02); B([(-.86,-.86),(.86,-.86),(.92,-.06),(-.92,-.06)],'odun',.0,.36); [B([(x-.06,-.9),(x+.06,-.9),(x+.06,-.04),(x-.06,-.04)],'altin',.02,.37) for x in(-.82,-.42,.42,.82)]; B([(-.95,-.14),(.95,-.14),(.95,-.02),(-.95,-.02)],'altin',.02,.38); B([(-.9,-.92),(.9,-.92),(.9,-.82),(-.9,-.82)],'altin',.02,.38)
    enamel([(-.17,-.42),(.17,-.42),(.2,-.1),(-.2,-.1)],'altin',.03,.4); ball((0,-.24,.46),.06,'kara'); rod([(0,-.24),(0,-.35)],.03,'kara',.46)
    lathe([(0,.0),(.3,.0),(.34,.02)],'odun',(0,2,-9)); B([(-.92,.12),(.92,.12),(.86,.86),(.6,.97),(-.6,.97),(-.86,.86)],'odun',-.44,.05); [B([(x-.05,.1),(x+.05,.1),(x+.05,.96),(x-.05,.96)],'altin',-.42,.06) for x in(-.8,-.4,.4,.8)]; rod([(-.92,.12),(-.86,.86),(-.6,.97),(.6,.97),(.86,.86),(.92,.12)],.045,'altin',-.36)
    ball((0,-.06,-.05),.8,'altin',(1,.42,.38))
    for i in range(150): x=R_.uniform(-.78,.78); h=.3*math.sqrt(max(0,1-(x/.84)**2)); y=R_.uniform(-.02,h); lathe([(0,-.018),(.1,-.018),(.112,0),(.1,.018),(0,.018)],'altin',(x,y,.1+.24*(1-y/.34)),R_.uniform(-.7,.7),20,1.); bpy.context.view_layer.update(); S.collection.objects[-1].rotation_euler.x=R_.uniform(.2,1.4)
    [ball((x,y,.42),.07,m) for x,y,m in((-.34,.12,'al'),(.3,.16,'cini'),(.05,.26,'al'),(-.55,.06,'krem'),(-.49,.1,'krem'),(-.44,.04,'krem'))]
ALL='kurt aslan capa gunes yay tug karanfil anahtar kandil migfer top teber kilic zeytin ruzgar kopru kavuk kitap boga geyik ayi at baykus yilan akrep yunus ari atnali terazi kumsaati yaba oklar gurz dumen fener gul simsek alev dag yuzuk ibrik cinar basak uzum davul koc fil hancer nazar sorguc'.split()
for n in sys.argv[3:] or ALL:
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; M.clear(); globals()[n]()
    w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; T=w.node_tree; g=T.nodes.new('ShaderNodeTexGradient'); mp=T.nodes.new('ShaderNodeMapping'); tc=T.nodes.new('ShaderNodeTexCoord'); r=T.nodes.new('ShaderNodeValToRGB'); mp.inputs['Rotation'].default_value=(0,0,math.radians(-115)); mp.inputs['Location'].default_value=(.5,0,0); T.links.new(tc.outputs['Generated'],mp.inputs['Vector']); T.links.new(mp.outputs['Vector'],g.inputs['Vector']); T.links.new(g.outputs['Color'],r.inputs['Fac']); r.color_ramp.elements[0].color=(.05,.035,.03,1); r.color_ramp.elements[1].color=(1.3,1.15,.95,1); T.links.new(r.outputs['Color'],T.nodes['Background'].inputs['Color'])
    for d,e,ang in((( -.55,.75,.8),4.2,.25),((.7,-.3,.6),.8,.6)): l=bpy.data.lights.new('l','SUN'); l.energy=e; l.angle=ang; l.color=(1,.93,.8); o=bpy.data.objects.new('l',l); o.rotation_euler=Vector(d).to_track_quat('Z','Y').to_euler(); S.collection.objects.link(o)
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=2.16; o=bpy.data.objects.new('c',c); o.location=(0,-.6,5); o.rotation_euler=(math.atan2(.6,5),0,0); S.collection.objects.link(o); S.camera=o
    S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=5; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=320; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Punchy'; S.view_settings.exposure=.35; S.render.threads_mode='FIXED'; S.render.threads=2; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{n}.png'); bpy.ops.render.render(write_still=True)
