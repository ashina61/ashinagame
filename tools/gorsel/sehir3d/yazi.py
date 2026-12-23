# The name of the game in cast gold. b3/bin/python v40/yazi.py <font.ttf> <out.png> [width=1600] [spp=48]
import bpy,sys,math,os
from mathutils import Vector
A=dict(a.split('=') for a in sys.argv[3:] if '=' in a); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; F=bpy.data.fonts.load(os.path.abspath(sys.argv[1]))
def mat(n,c,metal,rough,co=0):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough; b.inputs['Coat Weight'].default_value=co; return m
gold=mat('altin',(1.,.62,.20),1,.20); edge=mat('kenar',(.30,.012,.016),.0,.30,.6); deep=mat('koyu',(.10,.035,.012),.6,.4)
N=gold.node_tree.nodes; L=gold.node_tree.links; N['Principled BSDF'].inputs['Metallic'].default_value=.72; ge=N.new('ShaderNodeNewGeometry'); sp=N.new('ShaderNodeSeparateXYZ'); cr=N.new('ShaderNodeValToRGB'); mr=N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=-.05; mr.inputs['From Max'].default_value=.85; L.new(ge.outputs['Position'],sp.inputs[0]); L.new(sp.outputs['Y'],mr.inputs[0]); L.new(mr.outputs[0],cr.inputs[0]); L.new(cr.outputs[0],N['Principled BSDF'].inputs['Base Color']); q=cr.color_ramp.elements; q[0].color=(.50,.17,.022,1); q[1].color=(1.,.80,.38,1); z=q.new(.46); z.color=(.86,.42,.075,1); z=q.new(.54); z.color=(1.,.66,.20,1); tc=N.new('ShaderNodeTexCoord'); no=N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=9; bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.05; L.new(tc.outputs['Object'],no.inputs[0]); L.new(no.outputs[0],bu.inputs['Height']); L.new(bu.outputs[0],N['Principled BSDF'].inputs['Normal'])
def text(s,x,size,z,ext,bev,off,m):
    c=bpy.data.curves.new('t','FONT'); c.body=s; c.font=F; c.size=size; c.extrude=ext; c.bevel_depth=bev; c.bevel_resolution=3; c.offset=off; c.align_x='LEFT'; o=bpy.data.objects.new('t',c); S.collection.objects.link(o); o.location=(x,0,z); c.materials.append(m); return o
def width(s,size):
    o=text(s,0,size,0,0,0,0,gold); bpy.context.view_layer.update(); a=[v[0] for v in o.bound_box]; w=(min(a),max(a)); bpy.data.objects.remove(o); return w
x=0.; parts=[]
for i,ch in enumerate('PAYITAHT'):
    big=1.22 if i in(0,7) else 1.; a,b=width(ch,big); k={('P','A'):-.10,('A','Y'):-.17,('Y','I'):.0,('T','A'):-.12,('A','H'):.02}.get(('PAYITAHT'[i-1],ch),.03) if i else 0; x+=k; parts.append((ch,x-a,big)); mid=x+(b-a)/2; x+=b-a+.05
    if ch=='I': ix=mid
W=x-.05
for ch,px,big in parts:
    y=-.085 if big>1 else 0
    for z,e,b,off,m in((0,.055,.019,0,gold),):
        o=text(ch,px,big,z,e,b,off,m); o.location.y=y
def moon(cx,cy,r,z,t,m,grow=0):                                   # a crescent lying on its back over the I
    P=[]; n=48; r1=r+grow; r2=r*.80-grow; d=r*.42
    q=lambda R,ox,a:(cx+R*math.cos(a),cy+ox+R*math.sin(a))
    y0=(d*d+r1*r1-r2*r2)/(2*d); a1=math.asin(max(-1,min(1,y0/r1))); a2=math.asin(max(-1,min(1,(y0-d)/r2)))
    for i in range(n+1): P.append(q(r1,0,math.pi-a1+(math.pi+2*a1)*i/n))
    for i in range(n+1): P.append(q(r2,d,a2-(math.pi+2*a2)*i/n))
    c=bpy.data.curves.new('ay','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; s=c.splines.new('POLY'); s.points.add(len(P)-1); s.use_cyclic_u=True
    for p,(a,b) in zip(s.points,P): p.co=(a,b,0,1)
    c.extrude=t; c.bevel_depth=.018; c.bevel_resolution=3; c.materials.append(m); o=bpy.data.objects.new('ay',c); o.location.z=z; S.collection.objects.link(o)
moon(ix,.925,.128,0,.04,gold)
S.world=bpy.data.worlds.new('w'); S.world.use_nodes=True; N=S.world.node_tree.nodes; L=S.world.node_tree.links; bg=N['Background']; tc=N.new('ShaderNodeTexCoord'); se=N.new('ShaderNodeSeparateXYZ'); ra=N.new('ShaderNodeValToRGB'); mp=N.new('ShaderNodeMapRange'); mp.inputs['From Min'].default_value=-1
L.new(tc.outputs['Generated'],se.inputs[0]); L.new(se.outputs['Y'],mp.inputs[0]); L.new(mp.outputs[0],ra.inputs[0]); L.new(ra.outputs[0],bg.inputs[0]); e=ra.color_ramp.elements; e[0].position=.0; e[0].color=(.55,.24,.06,1); e[1].position=1; e[1].color=(1,.96,.86,1)
for p,c in((.40,(.12,.045,.012,1)),(.50,(.30,.13,.035,1)),(.56,(.95,.74,.42,1)),(.72,(1.,.93,.74,1))): q=e.new(p); q.color=c
bg.inputs[1].default_value=1.25
def lamp(x,y,z,en,sz,c): l=bpy.data.lights.new('l','AREA'); l.energy=en; l.size=sz; l.color=c; o=bpy.data.objects.new('l',l); o.location=(x,y,z); o.rotation_euler=(Vector((x,y,z))-Vector((W/2,.4,0))).to_track_quat('Z','Y').to_euler(); S.collection.objects.link(o)
lamp(W*.1,3.2,3.2,230,1.6,(1,.93,.80)); lamp(W*.95,-1.6,2.4,50,1.2,(1,.55,.25))
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='PERSP'; cam.data.lens=85; H=.42*W/2.0; asp=.36; mx=W*1.07; D=mx/2/math.tan(cam.data.angle/2); a=math.radians(-13); t=Vector((W/2,.47,0)); cam.location=t+Vector((0,D*math.sin(a),D*math.cos(a))); cam.rotation_euler=(-a*-1 if 0 else -a,0,0)
cam.rotation_euler=(cam.location-t).to_track_quat('Z','Y').to_euler()
w=int(A.get('width',1600)); S.render.resolution_x,S.render.resolution_y=w,round(w*asp); S.render.film_transparent=True; S.render.engine='CYCLES'; S.cycles.samples=int(A.get('spp',48)); S.cycles.use_denoising=True; S.render.threads_mode='FIXED'; S.render.threads=3; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Punchy'; S.view_settings.exposure=.1
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(sys.argv[2]); bpy.ops.render.render(write_still=True); print('W',W)
