# The camp of an army that holds the town, same sun as the buildings: b3/bin/python v40/ordugah.py <out dir> [spp] [names]
# otag (the commander's tent), cadir (soldiers' tent), kazan (cauldron on the fire), top (a gun on its carriage with shot), sandik (barrels, sacks, stacked spears)
import bpy,sys,os,math,random
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; import kent as C, binalar as B, sur; from binalar import pipe; from isik import sahne
out=sys.argv[1]; spp=int(sys.argv[2]) if len(sys.argv)>2 else 40; os.makedirs(out,exist_ok=True)
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'; TEX={k:D+k+'.png' for k in('tas','moloz','siva','ahsap','kayrak','toprak')}
R_=(1.15,.16,.12); CREAM=(1.35,1.22,.98); WOOD=(1.2,.82,.5); GOLD=(1,1,1); ROPE=(.8,.66,.45)
def cone(K,prof,n,colours,k=3):
    """Cloth sewn from strips: the colours go round in turn; every strip sags a little."""
    for (r0,z0),(r1,z1) in zip(prof,prof[1:]):
        for i in range(n):
            for j in range(k):
                a,b=-2*math.pi*(i+j/k)/n,-2*math.pi*(i+(j+1)/k)/n; s=lambda t:1-.045*math.sin(math.pi*t); ra,rb=s(j/k),s((j+1)/k); q=[(r0*ra*math.cos(a),r0*ra*math.sin(a),z0),(r0*rb*math.cos(b),r0*rb*math.sin(b),z0),(r1*rb*math.cos(b),r1*rb*math.sin(b),z1),(r1*ra*math.cos(a),r1*ra*math.sin(a),z1)]
                K.f('bez',q if r1>1e-3 else q[:3],None,colours[i%len(colours)])
def ropes(K,r,z,R,n): [ (pipe(K,'bez',(r*math.cos(a),r*math.sin(a),z),(R*math.cos(a),R*math.sin(a),0),.28,ROPE,None,4),pipe(K,'ahsap',(R*math.cos(a),R*math.sin(a),0),(R*1.02*math.cos(a),R*1.02*math.sin(a),4),.7,WOOD,None,5)) for a in[2*math.pi*(i+.5)/n for i in range(n)]]
def door(K,r,h,w,a=0):                                             # the flap held open, dark inside; it looks to the reader
    for s in(0,): c,n=math.cos(a),math.sin(a); p=lambda u,v,z:(u*c-v*n,u*n+v*c,z); K.f('bez',[p(r,-w,0),p(r,w,0),p(r*.96,w*.7,h*.8),p(r*.95,0,h),p(r*.96,-w*.7,h*.8)],None,(.05,.04,.035)); K.f('bez',[p(r+.3,w,0),p(r+5,w+5,0),p(r*.97,w*.75,h*.86)],None,R_); K.f('bez',[p(r+5,-w-5,0),p(r+.3,-w,0),p(r*.97,-w*.75,h*.86)],None,R_)
def otag(K):
    cone(K,[(35,0),(34,24)],20,[CREAM,R_]); cone(K,[(39,22),(24,38),(10,55),(2,64),(0,65)],20,[R_,CREAM]); cone(K,[(39.4,18.6),(39,22)],20,[GOLD and (1.5,1.05,.35)]); K.lathe('altin',0,0,[(2,64),(2.8,67),(1.,70),(1.8,73),(0,77)],10,GOLD); ropes(K,38,22,54,12); door(K,35.4,21,7,math.pi/2*0); door(K,35.4,21,7,-math.pi/2)
    for y in(-9,9): pipe(K,'ahsap',(52,y,0),(52,y,24),.8,WOOD,None,6)
    K.f('bez',[(36,-10,23),(53,-10,24),(53,10,24),(36,10,23)],None,R_); K.f('bez',[(36,10,22.8),(53,10,23.8),(53,-10,23.8),(36,-10,22.8)],None,R_)
def cadir(K): cone(K,[(19,0),(18,9)],12,[CREAM]); cone(K,[(20.4,8),(12,20),(1.4,34),(0,35)],12,[CREAM,CREAM,R_]); K.lathe('altin',0,0,[(1.3,34),(1.8,36),(0,39)],8,GOLD); ropes(K,20,8.6,29,8); door(K,19.2,10.5,4.4); door(K,19.2,10.5,4.4,-math.pi/2)
def kazan(K):
    for i in range(3): a=i*2.094+.5; pipe(K,'ahsap',(11*math.cos(a),11*math.sin(a),0),(0,0,30),.9,WOOD,None,6)
    pipe(K,'demir',(0,0,30),(0,0,16),.4,(4,4,4),None,5); K.lathe('bakir',0,0,[(3,6.5),(7,8.5),(8,12.5),(6.9,16),(7.6,16.8),(6.7,16.6),(0,15.6)],16,(1.1,.8,.6))
    [pipe(K,'ahsap',(8*math.cos(a),8*math.sin(a),.8),(1,1,2.8),1.3,(.5,.32,.22),None,6) for a in(.2,1.4,2.7,3.9,5.1)]; [K.lathe('moloz',9.6*math.cos(a),9.6*math.sin(a),[(2.3,0),(1.9,2.),(0,2.6)],7,(.9,.85,.8)) for a in[i*.63 for i in range(10)]]; K.lathe('bez',0,0,[(5,1.2),(3.4,3.6),(0,5.4)],8,(3.4,1.2,.2))
def top(K): sur.cannon(K,0,0,0,(.94,.34),1.7)
def sandik(K):
    r=random.Random(3)
    for x,y in((-16,-6),(-15,7),(-6,-13)): K.lathe('ahsap',x,y,[(4.6,0),(5.7,6),(4.7,12),(0,12)],14,(1.35,.92,.56)); K.lathe('demir',x,y,[(5.35,3),(5.5,4)],14,(3,3,3)); K.lathe('demir',x,y,[(5.5,8),(5.35,9)],14,(3,3,3))
    for x,y,z in((3,-9,0),(6,2,0),(4,-4,6)): K.lathe('bez',x,y,[(4.6,z),(5.6,z+3),(3.6,z+7),(1.2,z+8),(1.9,z+9.6),(0,z+9.4)],10,(1.2,1.0,.68))
    for i in range(6): a=i*1.047; pipe(K,'bez',(22+5*math.cos(a),8+5*math.sin(a),0),(22-1.6*math.cos(a),8-1.6*math.sin(a),42),.55,WOOD,None,5); pipe(K,'demir',(22-1.6*math.cos(a),8-1.6*math.sin(a),42),(22-2.4*math.cos(a),8-2.4*math.sin(a),48),1.1,(8,8,8),.1,6)
W=dict(otag=150,cadir=80,kazan=48,top=76,sandik=76)
def one(name):
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=Kit(TEX); globals()[name](K); K.build(); w=float(W[name]); m=bpy.data.meshes.new('g'); q=w*.46; m.from_pydata([(-q*SC,-q*SC,0),(q*SC,-q*SC,0),(q*SC,q*SC,0),(-q*SC,q*SC,0)],[],[(0,1,2,3)]); g=bpy.data.objects.new('g',m); g.is_shadow_catcher=True; S.collection.objects.link(g)
    sahne(S,.35); S.render.film_transparent=True; e=math.asin(C.K); view=Vector((1,-1,0)).normalized(); d=view*math.cos(e)+Vector((0,0,math.sin(e))); cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=w*SC; up=Vector((0,0,1))-d*d.z; up.normalize(); cam.location=d*300+up*w*SC*.2266; cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=2000
    S.render.resolution_x=S.render.resolution_y=512 if w>100 else 288; S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.render.threads_mode='FIXED'; S.render.threads=4; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{name}.png'); bpy.ops.render.render(write_still=True)
for n in sys.argv[3:] or W: one(n)
