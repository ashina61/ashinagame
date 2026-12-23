# What the maps share: small trees, houses set down anywhere, sheets of land and sea, the camera.
import bpy,math,random,os,numpy as np
from mathutils import Vector
from kit import *
import kent as C, ev
CE=math.sqrt(1-C.K**2); Q2=math.sqrt(2)
class Kit2(Kit):
    """A kit whose parts can be set down at any spot, height and size."""
    z0=0.
    def f(s,mat,ps,uvs=None,tint=(1,1,1)): super().f(mat,[(p[0],p[1],p[2]+s.z0/s.zs) for p in ps],uvs,tint)
    def put(s,u=0,v=0,z=0,k=1.,a=0.): c,n=math.cos(a),math.sin(a); s.warp=lambda x,y:(u+(x*c-y*n)*k,v+(x*n+y*c)*k); s.zs=k; s.z0=z
def kit(D): return Kit2({k:D+k+'.png' for k in('kiremit','tas','moloz','siva','ahsap','arnavut','kayrak','toprak','kursun','bahce')}|{'cim':D+'cimen.png'})
uv=lambda x,q:((x+q)/Q2,(q-x)/Q2)
def agac(kind,seed,n=0):
    """A small tree of leaf cards for the maps (about 45 units high)."""
    R=np.random.default_rng(seed); k=Kit({}); sz=3.4; mat='yaprak'; t0=(1,1,1); tr=14
    ball=lambda n,m,sp,z,r0,r1,fl:(lambda C_,i,d:C_[i]+d*(R.uniform(r0,r1,m)[i]*np.sqrt(R.uniform(.45,1,n)))[:,None]*[1,1,fl])(R.normal(size=(m,3))*sp+[0,0,z],R.integers(0,m,n),(lambda d:d/np.linalg.norm(d,axis=1)[:,None])(R.normal(size=(n,3))))
    if kind=='servi':
        n=n or 800; t=R.random(n)**.8; r=8.6*np.sin(np.pi*np.clip(t*.93+.06,0,1))**.7*(1-t*.35)*np.sqrt(R.uniform(.55,1,n)); a=R.uniform(0,6.283,n); P=np.c_[r*np.cos(a),r*np.sin(a),4+t*60]; mat='servi'
    elif kind=='cinar': P=ball(n or 1100,11,[9,9,5],32,6,10,.8); t0=(1.05,1.05,.9)
    elif kind=='zeytin': P=ball(n or 800,9,[8,8,3],22,5,8,.75); t0=(1.55,1.32,2.0); tr=12
    elif kind=='cali': P=ball(n or 420,6,[6,6,1.2],7,4,7,.8); t0=(1.0,1.1,.8); tr=0
    else:                                                        # pine: a broad dark crown in tiers
        n=n or 1100; t=R.random(n); tier=np.abs((t*5)%1-.0); r=(17*(1-t)**.85+2)*(1-.45*tier)*np.sqrt(R.uniform(.35,1,n)); a=R.uniform(0,6.283,n); P=np.c_[r*np.cos(a),r*np.sin(a),12+t*46-r*.18]; mat='servi'; t0=(1.25,1.35,1.5); tr=16
    for p in P:
        a=R.normal(size=3); a/=np.linalg.norm(a); b=np.cross(a,R.normal(size=3)); b/=np.linalg.norm(b); g=R.uniform(.6,1.5); y=R.uniform(.85,1.2)
        k.f(mat,[tuple(map(float,v)) for v in(p-a*sz*.5-b*sz*.35,p+a*sz*.5-b*sz*.35,p+a*sz*.5+b*sz*.35,p-a*sz*.5+b*sz*.35)],None,(float(g*y)*t0[0],float(g)*t0[1],float(g*.8)*t0[2]))
    if tr: k.lathe('ahsap',0,0,[(2.4,0),(1.7,tr),(1.0,tr+12)],7,(.8,.7,.6))
    return k
class Wood:
    """Many trees from a few."""
    def __init__(s,K,S,seed=4): s.K,s.S,s.R,s.p=K,S,random.Random(seed),{}
    def add(s,kd,u,v,z,k):
        i=s.R.randrange(3)
        if (kd,i) not in s.p: q=agac(kd,i+5); q.mats=s.K.mats; q.tex=s.K.tex; c=bpy.data.collections.new(f'{kd}{i}'); s.p[kd,i]=q.build(f'{kd}{i}',c)
        w,h=k*s.R.uniform(.9,1.1),k*s.R.uniform(.9,1.12); a=s.R.uniform(0,6.28)
        for o in s.p[kd,i]: e=bpy.data.objects.new('t',o.data); e.location=(u*SC,-v*SC,z*SC); e.scale=(w,w,h); e.rotation_euler=(0,0,a); s.S.collection.objects.link(e)
def farm(K,u,v,z,R,k=.42,o=0,n=0):
    """One house of the town, set down at (u,v,z) at the scale of the map."""
    K.put(u,v,z-2,k); w,d=R.uniform(34,46),R.uniform(30,38); ev.house(K,dict(k=R.randrange(10**6),u=0,v=0,w=w if not o else d,d=d if not o else w,n=n or R.choice((1,2,2)),ku=0,side='S' if not o else 'E'),9)
def sheet(S,name,X,Q,Z,mat,uvs=None,col=None):
    ny,nx=X.shape; u,v=(X+Q)/Q2,(Q-X)/Q2; me=bpy.data.meshes.new(name); P=np.stack([u*SC,-v*SC,Z*SC],-1).reshape(-1,3); i=(np.arange(ny-1)[:,None]*nx+np.arange(nx-1)[None]).ravel(); F=np.stack([i+nx,i+nx+1,i+1,i],-1)
    me.vertices.add(len(P)); me.vertices.foreach_set('co',P.astype('f4').ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.astype('i4').ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,4,dtype='i4')); me.update(calc_edges=True)
    if uvs is not None: me.uv_layers.new(name='uv').data.foreach_set('uv',uvs.reshape(-1,2)[F.ravel()].astype('f4').ravel())
    if col is not None: c=me.color_attributes.new('su','FLOAT_COLOR','POINT'); c.data.foreach_set('color',col.astype('f4').ravel())
    me.polygons.foreach_set('use_smooth',[True]*len(F)); me.materials.append(mat); o=bpy.data.objects.new(name,me); S.collection.objects.link(o); return o
def ground_mat(path):
    m=bpy.data.materials.new('zemin'); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=.95; b.inputs['Specular IOR Level'].default_value=.1
    im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(path); L.new(im.outputs[0],b.inputs['Base Color']); bw=N.new('ShaderNodeRGBToBW'); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.6; bu.inputs['Distance'].default_value=.12; L.new(im.outputs[0],bw.inputs[0]); L.new(bw.outputs[0],bu.inputs['Height']); L.new(bu.outputs[0],b.inputs['Normal']); return m
def water_mat(k=1.7):
    w=bpy.data.materials.new('deniz'); w.use_nodes=True; N=w.node_tree.nodes; L=w.node_tree.links; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=.22; b.inputs['Specular IOR Level'].default_value=.5; a=N.new('ShaderNodeAttribute'); a.attribute_name='su'; L.new(a.outputs['Color'],b.inputs['Base Color']); L.new(a.outputs['Alpha'],b.inputs['Alpha'])
    tc=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=(0,0,math.radians(45)); mp.inputs['Scale'].default_value=(.22*k,.5*k,1); L.new(tc.outputs['Object'],mp.inputs[0]); no=N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.; no.inputs['Detail'].default_value=5; no.inputs['Distortion'].default_value=.6; L.new(mp.outputs[0],no.inputs['Vector']); bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.55; bu.inputs['Distance'].default_value=.8/k; L.new(no.outputs[0],bu.inputs['Height']); L.new(bu.outputs[0],b.inputs['Normal']); return w
def water_col(Z,X,Q,full=52.):
    """Depth to colour: turquoise over sand, deep blue-green out at sea, a ragged line of foam at the shore."""
    D=np.clip(-Z/full,0,1); t=D[...,None]**.6; col=np.array([.12,.34,.30])*(1-t)+np.array([.012,.085,.115])*t; w=.5+.5*np.sin(X*.13+np.sin(Q*.09)*2+np.sin(X*.031)*3)
    q=np.clip(1-D*full/2.6,0,1)*(Z<1.2)*(.35+.65*w); q=np.maximum(q,.42*np.exp(-((D*full-6.5-2*w)/1.0)**2)*np.clip(w*1.6-.5,0,1)); q=q[...,None]; col=col*(1-q)+np.array([.78,.83,.80])*q; al=np.maximum(np.clip(.30+D*1.5,0,1)[...,None],q); return np.concatenate([col,al],-1)
def camera(S,x0,y0,x1,y1,px,out,spp=12,thr=4,alpha=False,z=0.):
    r2=1/Q2; view=Vector((r2,-r2,0)); e=math.asin(C.K); d=view*math.cos(e)+Vector((0,0,math.sin(e))); cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'
    cx,cy=(x0+x1)/2,(y0+y1)/2; W,H=x1-x0,y1-y0; u,v=uv(cx,cy/C.K); cam.location=Vector((u*SC,-v*SC,z*SC))+d*500; cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=2500; cam.data.ortho_scale=max(W,H)*SC
    S.render.resolution_x,S.render.resolution_y=round(W*px),round(H*px); S.render.resolution_percentage=100; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.cycles.diffuse_bounces=2; S.render.threads_mode='FIXED'; S.render.threads=thr
    S.render.film_transparent=alpha; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA' if alpha else 'RGB'; S.render.filepath=os.path.abspath(out)
