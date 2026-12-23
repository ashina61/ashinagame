# The cover of the game: the grown town on its hill at sunset, seen from the sea. Makes v40/_kapak.py out of sehir.py and runs it.
# b3/bin/python v40/kapak_yap.py <out.png> [scale=.4] [spp=16] [thr=4] [derin]     (derin: the distance of every point instead of its colour)
import os,sys
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); t=open('v40/sehir.py').read()
def r(a,b):
    global t; assert t.count(a)==1,(t.count(a),a[:70]); t=t.replace(a,b)
r("K.build(); print('built'","""import maket as MK
class _W:
    def add(s,kd,u,v,z,k): pass
K2=MK.kit(D)
def ship(x,q,a,war,k):                                            # x across, q towards the viewer
    u,v=(x+q)/C.Q2,(q-x)/C.Q2; m=MK.M(K2,_W()); m.put=lambda *p,**o:(K2.put(u,v,-9.,k,a-math.pi/4),K2)[1]; MK.gemi(m,war)
SHIPS=[(4,1975,-.22,1,1.10),(-212,1900,math.pi+.30,0,.74),(232,1880,.25,0,.70)]
for q in SHIPS: ship(*q)
K2.build('gemiler')
K.build(); HILL=lambda x,q:(lambda s,b:430*s*s*(3-2*s)*(1-.34*min(1,abs(x)/1500)**2)+b*b*(520+190*math.sin(x/420+1.1)+120*math.sin(x/170)))(max(0,min(1,(1250-q)/1900)),max(0,min(1,(-1750-q)/1700)))
def lift(p): u,v=p.x/SC,-p.y/SC; return HILL((u-v)/C.Q2,(u+v)/C.Q2)*SC
for o in list(S.collection.objects):
    if o.type=='MESH':
        import numpy as np; n_=len(o.data.vertices); a=np.empty(n_*3,'f4'); o.data.vertices.foreach_get('co',a); a=a.reshape(-1,3); u,v=a[:,0]/SC,-a[:,1]/SC; x,q=(u-v)/C.Q2,(u+v)/C.Q2; s=np.clip((1250-q)/1900,0,1); b=np.clip((-1750-q)/1700,0,1)
        a[:,2]+=(430*s*s*(3-2*s)*(1-.34*np.minimum(1,abs(x)/1500)**2)+b*b*(520+190*np.sin(x/420+1.1)+120*np.sin(x/170)))*SC; o.data.vertices.foreach_set('co',a.ravel()); o.data.update()
print('built'""")
r("e.location=(u*SC,-v*SC,0)","e.location=(u*SC,-v*SC,lift(Vector((u*SC,-v*SC,0))))")
r("for _ in range(560 if SUR is None else 0):","for _ in range(2600):"); r("R.uniform(-1800,C.E.GATE[1]-40)","-1180-R.random()**1.6*1150"); r("x,y=R.uniform(-1400,1400)","x,y=R.uniform(-1900,1900)"); r("*R.uniform(1185,1400)","*R.uniform(1185,1900)"); r("for _ in range(170 if SUR is None else 0):","for _ in range(700):")
r("def depths(X,Y):","def rise(X,Y):\n    x,q=X,Y/C.K; s=np.clip((1250-q)/1900,0,1); b=np.clip((-1750-q)/1700,0,1); return 430*s*s*(3-2*s)*(1-.34*np.minimum(1,abs(x)/1500)**2)+b*b*(520+190*np.sin(x/420+1.1)+120*np.sin(x/170))\ndef depths(X,Y):")
r("sheet('zemin',X,Y,Z if SUR is None else Z*0,m)","sheet('zemin',X,Y,Z+rise(X,Y),m)")
i=t.index("# ---- light and camera"); j=t.index("S.render.engine='CYCLES'")
t=t[:i]+'''# ---- a low evening sun from the left, the eye over the water
from isik import sahne; sahne(S,.55); r2=1/math.sqrt(2); right,view=Vector((r2,r2,0)),Vector((r2,-r2,0))
sun=bpy.data.objects['sun']; sun.data.energy=5.6; sun.data.angle=math.radians(1.2); sun.data.color=(1,.70,.42); el=math.radians(17); to=(-right*.86+view*.50).normalized()*math.cos(el)+Vector((0,0,math.sin(el))); sun.rotation_euler=to.to_track_quat('Z','Y').to_euler()
bg=S.world.node_tree.nodes['Background']; bg.inputs[0].default_value=(.50,.62,.92,1); bg.inputs[1].default_value=.55
at=lambda x,q,z:right*x*SC+view*q*SC+Vector((0,0,z*SC))
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.location=at(-40,3020,560); aim=at(0,-160,float(A.get('aim',165))); cam.rotation_euler=(cam.location-aim).to_track_quat('Z','Y').to_euler(); cam.data.clip_end=3000; cam.data.sensor_fit='VERTICAL'; cam.data.angle=math.radians(float(A.get('fov',57)))
S.render.resolution_x,S.render.resolution_y=round(1200*scale),round(2664*scale); S.render.resolution_percentage=100; S.render.film_transparent=True
'''+t[j:]
r("S.render.image_settings.color_mode='RGBA' if SUR is not None else 'RGB'","S.render.image_settings.color_mode='RGBA'")
i=t.index("if PASS:"); t=t[:i]+'''if 'derin' in sys.argv:
    m=bpy.data.materials.new('uzak'); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); c=N.new('ShaderNodeCameraData'); d=N.new('ShaderNodeMath'); d.operation='DIVIDE'; d.inputs[1].default_value=900; L.new(c.outputs['View Distance'],d.inputs[0]); L.new(d.outputs[0],e.inputs[0]); L.new(e.outputs[0],o.inputs[0])
    S.view_layers[0].material_override=m; S.view_settings.view_transform='Raw'; S.view_settings.look='None'; S.view_settings.exposure=0; S.cycles.samples=4; S.cycles.use_denoising=False; S.render.dither_intensity=0; S.render.image_settings.color_depth='16'
bpy.ops.render.render(write_still=True); print('rendered',round(time.time()-t0,1))
'''
open('v40/_kapak.py','w').write(t)
P='kisla:0,medrese:1,cami:2,bedesten:3,hamam:4,tophane:5,kervansaray:6,ambar:7,kahvehane:8,cinihane:9,medrese:10,hamam:11,bedesten:12,kisla:13,baruthane:14,cami:15,ambar:16,hamam:17'
have=__import__('re').findall(r"^def (\w+)\(K,tree",open('v40/binalar.py').read(),__import__('re').M); print(have)
P=','.join(p for p in P.split(',') if p.split(':')[0] in have)
sys.argv=['v40/_kapak.py','6',sys.argv[1],'sev=13','win=-1900,-2400,1900,2100',f'bina=divan:D,{P},tersane:L0,iskele:L1,surlar:G','kapak']+sys.argv[2:]
sys.path[:0]=['v40']; exec(compile(open('v40/_kapak.py').read(),'v40/_kapak.py','exec'),{'__name__':'__main__','__file__':os.path.abspath('v40/_kapak.py')})
