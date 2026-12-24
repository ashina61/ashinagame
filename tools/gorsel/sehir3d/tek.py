# Buildings alone, as the game's pictures: transparent, same sun and same view as the town.
# b3/bin/python v40/tek.py <look 1-10> <out dir> [spp=16] ids...
import bpy,sys,os,math,random,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; import kent as C, binalar as B
l=(int(sys.argv[1])+1)/2; out=sys.argv[2]; os.makedirs(out,exist_ok=True); A=dict(a.split('=') for a in sys.argv[3:] if '=' in a); ids=[a for a in sys.argv[3:] if '=' not in a] or list(B.ALL)
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'; TEX={k:D+k+'.png' for k in('kiremit','tas','moloz','siva','ahsap','arnavut','kayrak','toprak','kursun','bahce','saz','pedavra','cini')}; TEX['mermer']=TEX['tas']; TEX['cim']=D+'cimen.png'
def one(id_):
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=Kit(TEX); T=[]; quay='liman' in A and id_ not in B.SEA; c45=.70710678
    if quay: B.turned(K,-math.pi/4)
    B.ALL[id_](K,lambda k,u,v,s,z=0:T.append((k,(u+v)*c45,(v-u)*c45,s,z) if quay else (k,u,v,s,z)),l); K.build(); R=random.Random(1); proto={}
    for kd,u,v,s,z in T:
        if kd not in proto: k=leaves(kd,5); k.mats=K.mats; k.tex=K.tex; c=bpy.data.collections.new(kd); k.build(kd,c); proto[kd]=c
        e=bpy.data.objects.new('t',None); e.instance_type='COLLECTION'; e.instance_collection=proto[kd]; e.location=(u*SC,-v*SC,z*SC); e.scale=(s,)*3; e.rotation_euler=(0,0,R.uniform(0,6.28)); S.collection.objects.link(e)
    tall=id_ in('tersane','iskele'); q=11.4; r2=1/math.sqrt(2); W=lambda s,o,z:((s+o)*r2,(o-s)*r2,z)     # s = towards the viewer; the quay ends at 142, the sea lies .9 lower
    for i,(s0,s1,z) in enumerate(((-60,q,0),(q,70,-.9)) if tall else ((-60,60,0),)):
        m=bpy.data.meshes.new('g'); m.from_pydata([W(s0,-60,z),W(s1,-60,z),W(s1,60,z),W(s0,60,z)],[],[(0,1,2,3)]); g=bpy.data.objects.new('g',m); g.is_shadow_catcher=True; S.collection.objects.link(g)
    sahne(S,float(A.get('exp',.35))); S.render.film_transparent=True; big=id_=='divan'; w=375*1.8 if big else 375.; px=int(A.get('px',512))*(2 if big else 1)
    e=math.asin(C.K); view=Vector((1,-1,0)).normalized(); d=view*math.cos(e)+Vector((0,0,math.sin(e))); cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=w*SC; up=Vector((0,0,1))-d*d.z; up.normalize(); cam.location=d*300+up*w*SC*(116/512); cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=2000
    cam.data.sensor_fit='HORIZONTAL'; S.render.resolution_x=px; S.render.resolution_y=px*664//512 if tall else px; cam.location-=up*(w*SC*(76/512) if tall else 0); S.render.engine='CYCLES'; S.cycles.samples=int(A.get('spp',16)); S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.render.threads_mode='FIXED'; S.render.threads=int(A.get('thr',4)); S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{id_}.png'); t=time.time(); bpy.ops.render.render(write_still=True); print('oldu',id_,round(time.time()-t,1),flush=True)
from isik import sahne
ids=[i for i in ids if not os.path.exists(f"{out}/{i}.png")]
for i in ids:
    try: one(i)
    except Exception as e: import traceback; print('HATA',i,traceback.format_exc()[-400:],flush=True)
