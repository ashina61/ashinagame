# A small kit of parts for Blender: walls, tiled roofs, domes, minarets, trees. Everything goes into one mesh per material.
import bpy,math,random,numpy as np
from mathutils import Vector
SC=.1
class Mesh:
    def __init__(s): s.v=[];s.f=[];s.uv=[];s.t=[];s.l=[]
    def face(s,ps,uvs,tint,lvl=0):
        i=len(s.v); s.v+=ps; s.f.append(tuple(range(i,i+len(ps)))); s.uv+=uvs; s.t+=[tint]*len(ps); s.l+=[lvl]*len(ps)
class Kit:
    def __init__(s,tex): s.m={}; s.tex=tex; s.mats={}; s.warp=None; s.zs=1.; s.lvl=0; s.st=3; s.swap={}; s.zo=0.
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
    def dome(s,x,y,z,r,drum=0,fin=1,tint=(1,1,1),flat=.92,n=28):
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
        m=bpy.data.materials.new(n); m.use_nodes=True; T=m.node_tree; N=T.nodes; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=.9; b.inputs['Specular IOR Level'].default_value=.2
        at=N.new('ShaderNodeAttribute'); at.attribute_name='tint'; mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; T.links.new(at.outputs['Color'],mx.inputs[7])
        plain=dict(cam=(.022,.026,.03),altin=(.8,.52,.16),boya=(.25,.3,.24),kumas=(.62,.12,.09),yaprak=(.09,.12,.035),servi=(.035,.06,.022),su=(.05,.2,.22),demir=(.05,.05,.055),bakir=(.5,.2,.09),cicek=(.6,.08,.07))
        if n in s.tex:
            im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(s.tex[n]); im.extension='REPEAT'; T.links.new(im.outputs['Color'],mx.inputs[6])
            bw=N.new('ShaderNodeRGBToBW'); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=dict(saz=1.,pedavra=.9,kiremit=.9,moloz=.8,arnavut=.7,tas=.5).get(n,.35); bu.inputs['Distance'].default_value=.22 if n in('kiremit','saz','pedavra') else .1
            T.links.new(im.outputs['Color'],bw.inputs[0]); T.links.new(bw.outputs[0],bu.inputs['Height']); T.links.new(bu.outputs[0],b.inputs['Normal'])
        else: mx.inputs[6].default_value=(*plain.get(n,(.5,.5,.5)),1)
        T.links.new(mx.outputs[2],b.inputs['Base Color'])
        if n=='altin': b.inputs['Metallic'].default_value=1; b.inputs['Roughness'].default_value=.35
        if n in('kursun',): b.inputs['Roughness'].default_value=.55; b.inputs['Metallic'].default_value=.25
        if n in('cam','su'): b.inputs['Roughness'].default_value=.12; b.inputs['Specular IOR Level'].default_value=.6
        s.mats[n]=m; return m
    def build(s,name='kent',col=None):
        o=[]
        for n,q in s.m.items():
            me=bpy.data.meshes.new(name+'_'+n); me.from_pydata(q.v,[],q.f); me.uv_layers.new(name='uv').data.foreach_set('uv',[c for p in q.uv for c in p])
            c=me.color_attributes.new('tint','FLOAT_COLOR','CORNER'); c.data.foreach_set('color',[x for p in q.t for x in (*p,1)]); c=me.color_attributes.new('lvl','FLOAT_COLOR','CORNER'); c.data.foreach_set('color',[x for p in q.l for x in ((*(e/255. for e in p),1) if isinstance(p,tuple) else (p/255.,p/255.,p/255.,1))]); me.materials.append(s.material(n))
            ob=bpy.data.objects.new(me.name,me); (col or bpy.context.scene.collection).objects.link(ob); o.append(ob)
            if n in('kursun','altin','yaprak','servi'):
                me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
        return o
def leaves(kind,seed):
    """A tree of real leaves: thousands of small turned cards."""
    R=np.random.default_rng(seed); k=Kit({}); 
    if kind=='servi':
        h=64; n=2600; t=R.random(n)**.8; r=8.6*np.sin(np.pi*np.clip(t*.93+.06,0,1))**.7*(1-t*.35)*np.sqrt(R.uniform(.55,1,n)); z=4+t*h; sz=2.5; mat='servi'
        a=R.uniform(0,6.283,n); P=np.c_[r*np.cos(a),r*np.sin(a),z]
    else:
        n=3400; C=R.normal(size=(13,3))*[9,9,5]+[0,0,34]; C[0]=[0,0,40]; i=R.integers(0,13,n); d=R.normal(size=(n,3)); d/=np.linalg.norm(d,axis=1)[:,None]; P=C[i]+d*(R.uniform(6,10,13)[i]*np.sqrt(R.uniform(.5,1,n)))[:,None]*[1,1,.8]; sz=2.7; mat='yaprak'
    for p in P:
        a=R.normal(size=3); a/=np.linalg.norm(a); b=np.cross(a,R.normal(size=3)); b/=np.linalg.norm(b); g=R.uniform(.6,1.5); y=R.uniform(.85,1.2)
        q=[p-a*sz*.5-b*sz*.35,p+a*sz*.5-b*sz*.35,p+a*sz*.5+b*sz*.35,p-a*sz*.5+b*sz*.35]; k.f(mat,[tuple(map(float,v)) for v in q],None,(float(g*y),float(g),float(g*.8)))
    k.lathe('ahsap',0,0,[(2.4 if kind!='servi' else 1.6,0),(1.6,14),(1.0,30)],8,(.8,.7,.6))
    return k
