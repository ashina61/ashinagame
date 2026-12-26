# A small kit of parts for Blender: walls, tiled roofs, domes, minarets, trees. Everything goes into one mesh per material.
import bpy,math,random,numpy as np
from mathutils import Vector
SC=.1
# How much finer than drawn each texture is laid, its colour (hue, saturation, brightness) and its age (stains, runs, damp foot, dirt in corners).
FINE=dict(kiremit=1.9,tas=1.55,moloz=1.3,ahsap=1.5,kayrak=1.3,kursun=1.35,pedavra=1.3,saz=1.2,arnavut=1.5)
TONE=dict(kiremit=(.521,.80,.80),kursun=(.495,.36,.98),siva=(.5,.85,1.0),tas=(.5,.85,.98),moloz=(.5,.9,.95))
AGED=dict(kiremit=(.34,0,0,.5),kursun=(.18,.24,0,.35),siva=(.12,.22,.34,.42),tas=(.14,.20,.26,.42),moloz=(.18,.14,.30,.45),ahsap=(.20,.18,.25,.45),kayrak=(.14,0,0,.35),pedavra=(.22,0,0,.4),saz=(.18,0,0,.4),mermer=(.08,.12,.12,.35),cini=(.05,0,0,.3))
MOSS=dict(kiremit=.38,moloz=.22,pedavra=.35)
class Mesh:
    def __init__(s): s.v=[];s.f=[];s.uv=[];s.t=[];s.l=[]
    def face(s,ps,uvs,tint,lvl=0):
        i=len(s.v); s.v+=ps; s.f.append(tuple(range(i,i+len(ps)))); s.uv+=uvs; s.t+=[tint]*len(ps); s.l+=[lvl]*len(ps)
class Kit:
    def __init__(s,tex): s.m={}; s.tex=tex; s.mats={}; s.warp=None; s.zs=1.; s.lvl=0; s.st=3; s.swap={}; s.zo=0.; s.civil=False      # civil: no domes and no crescents, tiled lanterns instead
    def f(s,mat,ps,uvs=None,tint=(1,1,1)):
        if mat in s.swap: mat,q=s.swap[mat]; tint=(tint[0]*q[0],tint[1]*q[1],tint[2]*q[2])
        if s.warp: ps=[(*s.warp(p[0],p[1]),p[2]) for p in ps]
        ps=[(p[0]*SC,-p[1]*SC,(p[2]*s.zs+s.zo)*SC) for p in ps][::-1]
        s.m.setdefault(mat,Mesh()).face(ps,(uvs or [(0,0)]*len(ps))[::-1],tint,s.lvl)
    def wall(s,mat,a,b,z0,z1,tint=(1,1,1),sc=60.,off=0):
        """Upright quad from a to b (seen from the side where b lies to the right)."""
        L=math.hypot(b[0]-a[0],b[1]-a[1]); s.f(mat,[(a[0],a[1],z0),(b[0],b[1],z0),(b[0],b[1],z1),(a[0],a[1],z1)],[(off,z0/sc),(off+L/sc,z0/sc),(off+L/sc,z1/sc),(off,z1/sc)],tint)
    def box(s,mat,x0,y0,x1,y1,z0,z1,tint=(1,1,1),sc=60.,top=None,ttint=None,off=0):
        P=[(x0,y1),(x1,y1),(x1,y0),(x0,y0)]
        for i in range(4): s.wall(mat,P[i],P[(i+1)%4],z0,z1,tint,sc,off+i*.37)
        s.f(top or mat,[(x0,y1,z1),(x1,y1,z1),(x1,y0,z1),(x0,y0,z1)],[(x0/sc,-y1/sc),(x1/sc,-y1/sc),(x1/sc,-y0/sc),(x0/sc,-y0/sc)],ttint or tint)
    def hip(s,mat,x0,y0,x1,y1,z,h,e=5,tint=(1,1,1),sc=46.,off=0,thick=2.2,gable=0):
        """Hipped tile roof with eaves; tiles run down every slope."""
        x0-=e;y0-=e;x1+=e;y1+=e; w,d=x1-x0,y1-y0; r=min(w,d)/2; lo=z-h*e/r*.55
        a,b=((x0+(r if not gable else r*gable),(y0+y1)/2),(x1-(r if not gable else r*gable),(y0+y1)/2)) if w>=d else (((x0+x1)/2,y0+(r if not gable else r*gable)),((x0+x1)/2,y1-(r if not gable else r*gable)))
        A,B=(a[0],a[1],z+h),(b[0],b[1],z+h); c=[(x0,y0,lo),(x1,y0,lo),(x1,y1,lo),(x0,y1,lo)]
        def slope(ps):
            p,q=Vector(ps[0]),Vector(ps[1]); ax=(q-p).normalized(); n=(q-p).cross(Vector(ps[2])-p).normalized(); up=n.cross(ax)
            s.f(mat,ps,[(off+(Vector(k)-p).dot(ax)/sc,off*.7+(Vector(k)-p).dot(up)/sc) for k in ps],tint)
        if w>=d: slope([c[3],c[2],B,A]); slope([c[1],c[0],A,B]); slope([c[2],c[1],B]); slope([c[0],c[3],A])
        else: slope([c[2],c[1],A,B]); slope([c[0],c[3],B,A]); slope([c[3],c[2],B]); slope([c[1],c[0],A])
        if mat=='kiremit' and min(w,d)>14:
            for P_,Q_ in((A,B),)+tuple(zip(c,(A,B,B,A) if w>=d else (A,A,B,B))):
                L=math.hypot(Q_[0]-P_[0],Q_[1]-P_[1])
                if L<2: continue
                nx,ny=-(Q_[1]-P_[1])/L*.95,(Q_[0]-P_[0])/L*.95; u_=L/14; t_=(tint[0]*1.12,tint[1]*1.14,tint[2]*1.16); up=lambda p,k,o:(p[0]+nx*k,p[1]+ny*k,p[2]+o)
                for k in(1,-1): e=[up(P_,k,.1),up(Q_,k,.1),up(Q_,0,1.),up(P_,0,1.)]; s.f(mat,e if k<0 else e[::-1],[(0,0),(u_,0),(u_,.05),(0,.05)],t_)
        for i in range(4):
            p,q=c[(3-i)%4],c[(2-i)%4]; s.f('ahsap',[(p[0],p[1],lo-thick),(q[0],q[1],lo-thick),(q[0],q[1],lo),(p[0],p[1],lo)],[(0,0),(1,0),(1,.05),(0,.05)],(.7,.6,.5))
        s.f('ahsap',[(c[0][0],c[0][1],lo-thick),(c[1][0],c[1][1],lo-thick),(c[2][0],c[2][1],lo-thick),(c[3][0],c[3][1],lo-thick)],None,(.45,.38,.32))
    def lathe(s,mat,x,y,prof,n=24,tint=(1,1,1),rep=1.,sc=60.):
        """Turned body: prof = [(radius, z)...] from the bottom up."""
        L=0
        for (r0,z0),(r1,z1) in zip(prof,prof[1:]):
            dl=math.hypot(r1-r0,z1-z0)
            for i in range(n):
                a,b=-2*math.pi*i/n,-2*math.pi*(i+1)/n; p=lambda r,t,z:(x+r*math.cos(t),y+r*math.sin(t),z); u0,u1=i/n*rep,(i+1)/n*rep
                q=[p(r0,a,z0),p(r0,b,z0),p(r1,b,z1),p(r1,a,z1)]; uv=[(u0,L/sc),(u1,L/sc),(u1,(L+dl)/sc),(u0,(L+dl)/sc)]
                if r1<1e-3: q,uv=q[:3],uv[:3]
                elif r0<1e-3: q,uv=[q[0]]+q[2:],[uv[0]]+uv[2:]
                s.f(mat,q,uv,tint)
            L+=dl
    def lantern(s,x,y,z,r,drum=0,fin=1):
        """What a trade has where a house of God has a dome: a storey of windows under its own tiled roof."""
        if r<11: q=r*.98; s.hip('kiremit',x-q,y-q,x+q,y+q,z+drum*.5,r*.72,1.6); return
        q=r*.74; h=drum+r*.36; s.box('siva',x-q,y-q,x+q,y+q,z-4,z+h,(1.12,1.07,.97),52); s.box('ahsap',x-q-.7,y-q-.7,x+q+.7,y+q+.7,z+h-1.6,z+h,(1.0,.72,.48),20); s.hip('kiremit',x-q,y-q,x+q,y+q,z+h,r*.52,4.4); m=max(2,round(r/8)); w=q/m*.52
        for i in range(m):
            t=(i+.5)/m*2-1; c=x+t*q; s.window((c-w,y+q),(c+w,y+q),z+h*.22,z+h*.82); c=y+t*q; s.window((x+q,c+w),(x+q,c-w),z+h*.22,z+h*.82)
        if fin and s.st>3: t=z+h+r*.52; s.lathe('altin',x,y,[(1.,t-1),(1.6,t+2.4),(.5,t+4),(0,t+8)],8)
    def dome(s,x,y,z,r,drum=0,fin=1,tint=(1,1,1),flat=.92,n=28):
        if s.civil and s.st>2: s.lantern(x,y,z,r,drum,fin); return
        if s.st<3:                                                  # no lead yet: a lantern storey with its own small roof
            if r<17: return
            q=r*.66; h=drum+r*.42; s.box('tas',x-q,y-q,x+q,y+q,z-4,z+h); s.hip('kursun',x-q,y-q,x+q,y+q,z+h,r*.62,4); w=2.4
            for a,b in(((x-q*.7,y+q),(x+q*.7,y+q)),((x+q,y+q*.7),(x+q,y-q*.7))):
                for k in(.18,.82): c=(a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k); e=((b[0]-a[0])/(2*q*.7)*w,(b[1]-a[1])/(2*q*.7)*w); s.window((c[0]-e[0],c[1]-e[1]),(c[0]+e[0],c[1]+e[1]),z+h*.3,z+h*.85)
            if s.st==2 and fin: s.lathe('altin',x,y,[(1.2,z+h+r*.6),(1.8,z+h+r*.6+4),(0,z+h+r*.6+11)],8)
            return
        if drum:
            s.lathe('tas',x,y,[(r*1.03,z),(r*1.03,z+drum),(r*1.1,z+drum),(r*1.1,z+drum+1.6)],n,(1.02,1,.95),rep=r/9)
            for i in range(8 if r<30 else 14):
                t=2*math.pi*(i+.5)/(8 if r<30 else 14); w=r*.09 if r<30 else r*.07; cx,cy=x+r*1.045*math.cos(t),y+r*1.045*math.sin(t); tx,ty=-math.sin(t)*w,math.cos(t)*w
                s.f('cam',[(cx+tx,cy+ty,z+drum*.2),(cx-tx,cy-ty,z+drum*.2),(cx-tx,cy-ty,z+drum*.8),(cx+tx,cy+ty,z+drum*.8)],None,(1,1,1))
            z+=drum+1.6
        s.lathe('kursun',x,y,[(r*math.cos(t),z+r*flat*math.sin(t)) for t in [k*math.pi/2/9 for k in range(9)]]+[(0,z+r*flat)],n,tint,rep=max(2,round(r/6)),sc=60)
        if s.st>=4 and r>=11: s.lathe('altin',x,y,[(r*1.035,z-.4),(r*1.035,z+max(1.2,r*.05)),(r*.99,z+max(1.6,r*.07))],n)
        if s.st>=5 and r>=11:                                       # gilt ribs and a gilt cap
            g=lambda t,o=1.012:(r*o*math.cos(t),z+r*flat*o*math.sin(t)); s.lathe('altin',x,y,[g(t) for t in(1.16,1.26,1.36,1.46)]+[(0,z+r*flat*1.012)],n); m=8 if r<24 else 12
            for i in range(m):
                a=2*math.pi*i/m; w=max(.35,r*.017)
                for k in range(6):
                    (r0,z0),(r1,z1)=g(k*.2,1.02),g((k+1)*.2,1.02); s.f('altin',[(x+r0*math.cos(a)+w*math.sin(a),y+r0*math.sin(a)-w*math.cos(a),z0),(x+r0*math.cos(a)-w*math.sin(a),y+r0*math.sin(a)+w*math.cos(a),z0),(x+r1*math.cos(a)-w*math.sin(a),y+r1*math.sin(a)+w*math.cos(a),z1),(x+r1*math.cos(a)+w*math.sin(a),y+r1*math.sin(a)-w*math.cos(a),z1)][::-1])
            fin=1
        if fin: k=max(.7,r/26); t=z+r*flat; s.lathe('altin',x,y,[(1.3*k,t-1),(.7*k,t+2*k),(1.9*k,t+4*k),(.6*k,t+6*k),(1.3*k,t+8*k),(.3*k,t+10*k),(0,t+15*k)],8)
    def minaret(s,x,y,z,h,r=6):
        if s.st<3: h*=.56 if s.st==1 else .76; r*=.95
        s.box('tas',x-r*1.7,y-r*1.7,x+r*1.7,y+r*1.7,z,z+h*.16,sc=60)
        b=z+h*.16; g=z+h*.62; s.lathe('tas',x,y,[(r*1.5,b),(r,b+h*.06),(r*.94,g),(r*1.7,g+h*.035),(r*1.7,g+h*.075),(r*1.5,g+h*.075),(r*1.5,g+h*.04),(r*.8,g+h*.04),(r*.76,z+h*.82),(r*.95,z+h*.825)],14,(1.03,1.01,.96),rep=2)
        s.lathe('kursun',x,y,[(r*1.0,z+h*.825),(0,z+h)],14,rep=2); s.lathe('altin',x,y,[(.8,z+h-2),(1.3,z+h+2),(.4,z+h+4),(0,z+h+9)],6)
    def window(s,a,b,z0,z1,out=.5,mat='cam',frame=(.55,.42,.3),shutter=None):
        """Dark opening with a frame on the upright line a-b."""
        dx,dy=b[0]-a[0],b[1]-a[1]; L=math.hypot(dx,dy); dx/=L;dy/=L; nx,ny=-dy,dx
        def q(m,p0,p1,z0,z1,o,t): s.f(m,[(a[0]+dx*p0+nx*o,a[1]+dy*p0+ny*o,z0),(a[0]+dx*p1+nx*o,a[1]+dy*p1+ny*o,z0),(a[0]+dx*p1+nx*o,a[1]+dy*p1+ny*o,z1),(a[0]+dx*p0+nx*o,a[1]+dy*p0+ny*o,z1)],[(0,0),(.1,0),(.1,.1),(0,.1)],t)
        if frame: q('ahsap',-1.1,L+1.1,z0-1.1,z1+1.1,out,frame)
        q(mat,0,L,z0,z1,out+.35,(1,1,1)); 
        if frame: q('ahsap',L/2-.3,L/2+.3,z0,z1,out+.5,frame)
        if shutter: q('boya',-L*.52,-1.1,z0-.4,z1+.4,out+.7,shutter); q('boya',L+1.1,L*1.52,z0-.4,z1+.4,out+.7,shutter)
    # ---- to Blender
    def material(s,n):
        if n in s.mats: return s.mats[n]
        m=bpy.data.materials.new(n); m.use_nodes=True; T=m.node_tree; N=T.nodes; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=.9; b.inputs['Specular IOR Level'].default_value=.2; Lk=T.links.new
        at=N.new('ShaderNodeAttribute'); at.attribute_name='tint'; mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; Lk(at.outputs['Color'],mx.inputs[7])
        plain=dict(cam=(.022,.026,.03),altin=(.62,.42,.17),boya=(.25,.3,.24),kumas=(.62,.12,.09),yaprak=(.10,.12,.04),servi=(.035,.055,.024),erguvan=(.42,.13,.24),su=(.05,.2,.22),hendeksu=(.040,.062,.034),demir=(.05,.05,.055),bakir=(.5,.2,.09),cicek=(.6,.08,.07))
        if n in s.tex:
            im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(s.tex[n]); im.extension='REPEAT'; hs=N.new('ShaderNodeHueSaturation'); h,q,v=TONE.get(n,(.5,1,1)); hs.inputs['Hue'].default_value=h; hs.inputs['Saturation'].default_value=q; hs.inputs['Value'].default_value=v; Lk(im.outputs['Color'],hs.inputs['Color']); Lk(hs.outputs[0],mx.inputs[6])
            if n in FINE: uv=N.new('ShaderNodeUVMap'); mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(FINE[n],)*3; Lk(uv.outputs[0],mp.inputs[0]); Lk(mp.outputs[0],im.inputs[0])      # stones and tiles of a size a man could lift
            bw=N.new('ShaderNodeRGBToBW'); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=dict(saz=1.,pedavra=.9,kiremit=1.,moloz=.9,arnavut=.8,tas=.6).get(n,.4); bu.inputs['Distance'].default_value=.16 if n in('kiremit','saz','pedavra') else .08
            Lk(im.outputs['Color'],bw.inputs[0]); Lk(bw.outputs[0],bu.inputs['Height']); Lk(bu.outputs[0],b.inputs['Normal'])
        else: mx.inputs[6].default_value=(*plain.get(n,(.5,.5,.5)),1)
        out=mx.outputs[2]
        if n in AGED:                                                # years of rain, soot and sun: broad stains, runs down the walls, damp at the foot, dirt in the corners
            def math_(op,x,y,cl=False):
                q=N.new('ShaderNodeMath'); q.operation=op; q.use_clamp=cl
                for i,k in enumerate((x,y)):
                    if isinstance(k,(int,float)): q.inputs[i].default_value=k
                    else: Lk(k,q.inputs[i])
                return q.outputs[0]
            def ramp(x,a,b_,lo,hi): q=N.new('ShaderNodeMapRange'); [setattr(q.inputs[i+1],'default_value',v_) for i,v_ in enumerate((a,b_,lo,hi))]; Lk(x,q.inputs[0]); return q.outputs[0]
            def cloud(sc,det,stretch=None,seed=0.):
                q=N.new('ShaderNodeTexNoise'); q.inputs['Scale'].default_value=1.; q.inputs['Detail'].default_value=det; mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=stretch or (sc,)*3; mp.inputs['Location'].default_value=(seed,)*3; Lk(geo.outputs['Position'],mp.inputs[0]); Lk(mp.outputs[0],q.inputs['Vector']); return q.outputs[0]
            geo=N.new('ShaderNodeNewGeometry'); wide,run,foot,dirt=AGED[n]; k=ramp(cloud(.16,4),.34,.66,1-wide,1+wide*.55)
            if run: k=math_('MULTIPLY',k,ramp(cloud(0,3,(1.5,1.5,.12),7.),.38,.66,1+run*.25,1-run))
            if foot: z=N.new('ShaderNodeSeparateXYZ'); Lk(geo.outputs['Position'],z.inputs[0]); k=math_('MULTIPLY',k,ramp(math_('ADD',z.outputs[2],math_('MULTIPLY',cloud(.9,3,None,3.),.9)),.35,1.5,1-foot,1.))
            if dirt: ao=N.new('ShaderNodeAmbientOcclusion'); ao.samples=6; ao.inputs['Distance'].default_value=.9; k=math_('MULTIPLY',k,ramp(ao.outputs['AO'],.25,.95,1-dirt,1.03))
            v=N.new('ShaderNodeVectorMath'); v.operation='SCALE'; Lk(out,v.inputs[0]); Lk(k,v.inputs['Scale']); out=v.outputs[0]
            if n in MOSS:                                            # moss and lichen where the damp stays
                mo=N.new('ShaderNodeMix'); mo.data_type='RGBA'; Lk(math_('MULTIPLY',ramp(cloud(.42,5,None,11.),.56,.72,0,1),MOSS[n]),mo.inputs[0]); Lk(out,mo.inputs[6]); mo.inputs[7].default_value=(.095,.095,.042,1); out=mo.outputs[2]
        Lk(out,b.inputs['Base Color'])
        if n in('yaprak','servi','erguvan'):                         # light shines through leaves; no two trees are of one green
            ob=N.new('ShaderNodeObjectInfo'); hs=N.new('ShaderNodeHueSaturation'); q=N.new('ShaderNodeMapRange'); [setattr(q.inputs[i+1],'default_value',v_) for i,v_ in enumerate((0,1,.468,.515))]; Lk(ob.outputs['Random'],q.inputs[0]); Lk(q.outputs[0],hs.inputs['Hue']); q=N.new('ShaderNodeMapRange'); [setattr(q.inputs[i+1],'default_value',v_) for i,v_ in enumerate((0,1,1.35,.8))]; Lk(ob.outputs['Random'],q.inputs[0]); Lk(q.outputs[0],hs.inputs['Value']); hs.inputs['Saturation'].default_value=.9; Lk(out,hs.inputs['Color']); Lk(hs.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.6
        if n=='altin': b.inputs['Metallic'].default_value=1; b.inputs['Roughness'].default_value=.42
        if n=='kursun': b.inputs['Roughness'].default_value=.5; b.inputs['Metallic'].default_value=.3
        if n=='hendeksu': b.inputs['Roughness'].default_value=.08; b.inputs['Specular IOR Level'].default_value=.6; no=N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.1; no.inputs['Detail'].default_value=3; ge=N.new('ShaderNodeNewGeometry'); Lk(ge.outputs['Position'],no.inputs['Vector']); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.25; Lk(no.outputs[0],bu.inputs['Height']); Lk(bu.outputs[0],b.inputs['Normal'])
        if n in('cam','su'): b.inputs['Roughness'].default_value=.12; b.inputs['Specular IOR Level'].default_value=.6
        s.mats[n]=m; return m
    def build(s,name='kent',col=None):
        o=[]
        for n,q in s.m.items():
            me=bpy.data.meshes.new(name+'_'+n); me.from_pydata(q.v,[],q.f); me.uv_layers.new(name='uv').data.foreach_set('uv',[c for p in q.uv for c in p])
            c=me.color_attributes.new('tint','FLOAT_COLOR','CORNER'); c.data.foreach_set('color',[x for p in q.t for x in (*p,1)]); c=me.color_attributes.new('lvl','FLOAT_COLOR','CORNER'); c.data.foreach_set('color',[x for p in q.l for x in ((*(e/255. for e in p),1) if isinstance(p,tuple) else (p/255.,p/255.,p/255.,1))]); me.materials.append(s.material(n))
            ob=bpy.data.objects.new(me.name,me); (col or bpy.context.scene.collection).objects.link(ob); o.append(ob)
            if n in('kursun','altin','yaprak','servi','erguvan'):
                me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
        return o
def tufts(k,kind,R):
    """A sheep in its fleece or a stack of hay: a body of locks and straws laid down its sides."""
    if kind=='saman':
        n=5200; t=R.random(n)**.85; pr=np.array([(0,7.6),(.22,9.2),(.5,8.0),(.75,4.9),(.92,2.0),(1,.3)]); r=np.interp(t,pr[:,0],pr[:,1])*R.uniform(.93,1.05,n); a=R.uniform(0,6.283,n); N_=np.c_[np.cos(a),np.sin(a),t*.9-.1]; P=np.c_[r*np.cos(a),r*np.sin(a),.4+t*19.5]; sz,wd=3.4,.42; col=(.98,.66,.29); k.lathe('bez',0,0,[(7.2,0),(8.6,4.4),(7.5,10),(4.4,15),(.2,19)],18,(.55,.36,.15)); k.lathe('ahsap',0,0,[(.45,18),(.4,23)],6)
    else:
        s=1.3; n=2600; d=R.normal(size=(n,3)); d/=np.linalg.norm(d,axis=1)[:,None]; lump=1+.10*np.sin(d[:,0]*7+seed_(R))*np.sin(d[:,1]*9)
        P=np.array([0,0,5.2*s])+d*np.array([4.9,2.7,2.6])*s*lump[:,None]*R.uniform(.9,1.05,n)[:,None]; N_=d; sz,wd=1.15,.75; col=(1.16,1.04,.84)
        skin=(.30,.25,.22) if R.random()<.7 else (1.2,1.1,.92); ell=lambda x,y,z,a_,b_,c_,t: [k.f('bez',[(x+a_*s*math.cos(p)*math.sin(q),y+b_*s*math.sin(p)*math.sin(q),z+c_*s*math.cos(q)) for p,q in((i*.524,j*.45),((i+1)*.524,j*.45),((i+1)*.524,(j+1)*.45),(i*.524,(j+1)*.45))][::-1],None,t) for i in range(12) for j in range(7)]
        low=R.random()<.5; ell(5.9*s,0,(3.4 if low else 6.6)*s,1.9,1.0,1.15,skin); ell(4.6*s,0,(4.8 if low else 6.2)*s,1.8,1.3,1.5,tuple(.8*c for c in col)); ell(0,0,5.2*s,4.6,2.5,2.4,tuple(.6*c for c in col))
        for x in(-2.8,2.8):
            for y in(-1.3,1.3): k.lathe('bez',x*s,y*s,[(.42*s,0),(.38*s,1.6*s),(.62*s,3.6*s)],6,tuple(.8*c for c in skin))
        for y in(-1.25,1.25): ell(5.2*s,y*s,(3.9 if low else 7.0)*s,.35,.75,.3,skin)
    for p,q in zip(P,N_):                                        # each lock hangs down the side it grows on
        q=q/np.linalg.norm(q); down=np.array([0,0,-1.])-q*-q[2]; down/=np.linalg.norm(down)+1e-6; down=down+R.normal(size=3)*(.28 if kind=='saman' else .75); down/=np.linalg.norm(down); b=np.cross(q,down); b/=np.linalg.norm(b)+1e-6; g=R.uniform(.72,1.16); u=q*R.uniform(.1,.5)*sz*.4
        k.f('bez',[tuple(map(float,v)) for v in(p-b*sz*wd*.2,p+b*sz*wd*.2,p+down*sz+u+b*sz*wd*.12,p+down*sz+u-b*sz*wd*.12)],None,tuple(float(c*g) for c in col))
    return k
seed_=lambda R: float(R.uniform(0,6))
def leaves(kind,seed):
    """A tree of real leaves: thousands of small turned cards."""
    R=np.random.default_rng(seed); k=Kit({}); 
    if kind in('koyun','saman'): return tufts(k,kind,R)
    if kind=='servi':
        h=64; n=2600; t=R.random(n)**.8; r=8.6*np.sin(np.pi*np.clip(t*.93+.06,0,1))**.7*(1-t*.35)*np.sqrt(R.uniform(.55,1,n)); z=4+t*h; sz=2.5; mat='servi'
        a=R.uniform(0,6.283,n); P=np.c_[r*np.cos(a),r*np.sin(a),z]
    elif kind=='kavak':                                            # a poplar: high, loose, silver green
        n=2600; h=70; t=R.random(n)**.9; r=11*np.sin(np.pi*np.clip(t*.9+.08,0,1))**.8*np.sqrt(R.uniform(.35,1,n)); a=R.uniform(0,6.283,n); P=np.c_[r*np.cos(a),r*np.sin(a),12+t*h]+R.normal(size=(n,3))*1.2; sz=2.4; mat='yaprak'
    else:
        big=kind=='cinar'; n=5200 if big else 2400; m=19 if big else 9; C=R.normal(size=(m,3))*([11,11,6.5] if big else [6,6,3.5])+[0,0,36 if big else 21]; C[0]=[0,0,43 if big else 25]; i=R.integers(0,m,n); d=R.normal(size=(n,3)); d/=np.linalg.norm(d,axis=1)[:,None]; P=C[i]+d*((R.uniform(5,9,m) if big else R.uniform(3.6,6,m))[i]*np.sqrt(R.uniform(.5,1,n)))[:,None]*[1,1,.8]; sz=2.1 if big else 1.8; mat='erguvan' if kind=='erguvan' else 'yaprak'
    for p in P:
        a=R.normal(size=3); a/=np.linalg.norm(a); b=np.cross(a,R.normal(size=3)); b/=np.linalg.norm(b); g=R.uniform(.6,1.5); y=R.uniform(.85,1.2)
        q=[p-a*sz*.5-b*sz*.35,p+a*sz*.5-b*sz*.35,p+a*sz*.5+b*sz*.35,p-a*sz*.5+b*sz*.35]; k.f(mat,[tuple(map(float,v)) for v in q],None,(float(g*y),float(g),float(g*.8)))
    if kind in('cinar','meyve','erguvan'):                         # trunk and boughs
        q=1. if kind=='cinar' else .6; k.lathe('ahsap',0,0,[(3.0*q,0),(1.9*q,5*q),(1.6*q,15*q),(1.0*q,34*q)],8,(.95,.86,.76))
        for c in C[1:7]:
            b0=np.array([0,0,13*q]); e=c-b0; s1=np.cross(e,[0,0,1.]); s1/=np.linalg.norm(s1)+1e-6; s2=np.cross(e,s1); s2/=np.linalg.norm(s2); V=[s1,s2,-s1,-s2]
            for j in range(4): k.f('ahsap',[tuple(map(float,v)) for v in(b0+V[j]*q,b0+V[(j+1)%4]*q,c+V[(j+1)%4]*.3*q,c+V[j]*.3*q)],None,(.95,.86,.76))
    else: k.lathe('ahsap',0,0,[(1.6,0),(1.5,14),(1.0,30)],8,(.8,.7,.6))
    return k
