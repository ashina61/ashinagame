# Building sites under the same sun: b3/bin/python v40/santiye.py <out dir> [spp]
# temel (footings), duvar (walls going up), iskele (scaffolding alone, stands before a finished building); _l: straight along the quay
import bpy,sys,os,math,random
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; import kent as C, binalar as B; from binalar import pipe; from isik import sahne
out=sys.argv[1]; spp=int(sys.argv[2]) if len(sys.argv)>2 else 32; os.makedirs(out,exist_ok=True)
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'; TEX={k:D+k+'.png' for k in('tas','moloz','siva','ahsap','kayrak','toprak')}
POLE=(1.25,.9,.58); PLANK=(1.7,1.28,.8); STONE=(1.06,1.02,.94)
def pole(K,a,b,r=1.1): pipe(K,'ahsap',a,b,r,POLE,None,7)
def timber(K,x,y,n=5,L=34,R=random.Random(3)):
    for lay in range(3):
        for i in range(n-lay): z=lay*3.1; pole(K,(x+R.uniform(-1.5,1.5),y+(i+lay*.5)*3.4,z+1.7),(x+L+R.uniform(-1.5,1.5),y+(i+lay*.5)*3.4,z+1.7),1.65)
def blocks(K,x,y,nx=4,ny=3,nz=3,R=random.Random(5)):
    for k in range(nz):
        for i in range(nx-k):
            for j in range(ny-(k>1)):
                a=x+i*7.4+k*3.4+R.uniform(-.4,.4); b=y+j*6.2+R.uniform(-.4,.4); s=R.uniform(.9,1.1); K.box('moloz',a,b,a+6.6,b+5.6,k*4.6,k*4.6+4.4,tuple(c*s for c in STONE),40)
def heap(K,x,y,r,h,m,t,R=random.Random(7)): K.lathe(m,x,y,[(r,0),(r*.8,h*.42),(r*.42,h*.82),(0,h)],14,t)
def crane(K,x,y,h=78):
    for a in (.3,2.4,4.5): pole(K,(x+13*math.cos(a),y+13*math.sin(a),0),(x,y,h),1.3)
    pole(K,(x-4,y-4,h-6),(x+22,y+16,h+4),1.2); pipe(K,'bez',(x+21,y+15,h+3),(x+21,y+15,22),.35,(.9,.75,.5),None,5); K.box('tas',x+17,y+11.5,x+25,y+18.5,16,22,STONE,40)
def ladder(K,a,b,w=5.,n=11):
    d=(b[0]-a[0],b[1]-a[1]); L=math.hypot(*d) or 1; o=(-d[1]/L*w,d[0]/L*w); q=(a[0]+o[0],a[1]+o[1],a[2]); r=(b[0]+o[0],b[1]+o[1],b[2]); pole(K,a,b,.75); pole(K,q,r,.75)
    for i in range(1,n): t=i/n; P=lambda s,e:tuple(s[k]+(e[k]-s[k])*t for k in range(3)); pole(K,P(a,b),P(q,r),.5)
def run(K,p,q,h,levels,every=26,nx=0,ny=0,deep=8):
    """Two rows of poles from p to q with planks between them; (nx,ny) points outwards."""
    L=math.hypot(q[0]-p[0],q[1]-p[1]); n=max(2,round(L/every)); P=lambda t,o:(p[0]+(q[0]-p[0])*t+nx*o,p[1]+(q[1]-p[1])*t+ny*o)
    for i in range(n+1):
        for o in(0,deep): a=P(i/n,o); pole(K,(*a,0),(*a,h+(7 if o else 2)+(i%2)*3),1.05)
    for z in levels:
        a,b=P(-.03,-.5),P(1.03,deep+1.5); K.box('ahsap',min(a[0],b[0]),min(a[1],b[1]),max(a[0],b[0]),max(a[1],b[1]),z,z+1.5,PLANK,50); a,b=P(-.02,deep),P(1.02,deep); pole(K,(*a,z+8),(*b,z+8),.7)
    for i in range(0,n,2): a,b=P(i/n,deep),P((i+1)/n,deep); pole(K,(*a,0),(*b,h),.7)
def yard(K):
    heap(K,-46,50,11,8,'toprak',(1.35,1.2,.95)); timber(K,8,49); blocks(K,50,-52,2,4,3)
def temel(K):
    R=random.Random(1); W=44
    for (x0,y0,x1,y1) in((-W,-W,W,-W+9),(-W,-W+9,-W+9,W-9),(-W,W-9,W,W),(W-9,-W+9,W,W-9),(-4,-W+9,4,W-9)):
        n=max(1,round((x1-x0)/11)); m=max(1,round((y1-y0)/11))
        for i in range(n):
            for j in range(m): s=R.uniform(.88,1.1); h=R.choice((5,9,9,12)); K.box('moloz',x0+(x1-x0)*i/n+.2,y0+(y1-y0)*j/m+.2,x0+(x1-x0)*(i+1)/n-.2,y0+(y1-y0)*(j+1)/m-.2,0,h,tuple(c*s for c in STONE),46)
    K.box('toprak',-W+9,-W+9,W-9,W-9,.4,1.2,(1.1,.98,.8),60); crane(K,-18,-6); yard(K); heap(K,22,12,9,7,'siva',(1.2,1.18,1.12))
def duvar(K):
    R=random.Random(2); W=42; T=7
    def side(a,b,horizontal,top):
        n=8
        for i in range(n):
            t0,t1=a+(b-a)*i/n,a+(b-a)*(i+1)/n; h=top(i); gap=i in(2,5)
            for z0,z1 in(((0,11),(24,h)) if gap and h>24 else ((0,min(h,11)),) if gap else ((0,h),)):
                if horizontal is not None: K.box('tas',t0,horizontal,t1,horizontal+T,z0,z1,STONE,60)
                else: K.box('tas',-W,max(t0,-W+T),-W+T,min(t1,W-T),z0,z1,STONE,60)
    side(-W,W,-W,lambda i:44-(i%3)*4); side(-W,W,None,lambda i:44-(i%2)*5)
    side(-W,W,W-T,lambda i:(20,24,28,34,38,40,36,40)[i])
    for i in range(8):
        t0,t1=-W+W/4*i,-W+W/4*(i+1); h=(40,36,40,34,30,28,24,30)[i]; gap=i in(2,5)
        for z0,z1 in(((0,11),(24,h)) if gap else ((0,h),)): K.box('tas',W-T,max(t0,-W+T),W,min(t1,W-T),z0,z1,STONE,60)
    K.box('ahsap',-W+T,-W+T,W-T,W-T,18,19.5,PLANK,50); crane(K,-14,-10,92); [pole(K,(-W+T,y,38),(W-T,y,38),1.4) for y in range(-28,30,14)]
    run(K,(-W,W+3),(W,W+3),34,(15,30),nx=0,ny=1); run(K,(W+3,-W),(W+3,W),34,(15,30),nx=1,ny=0); ladder(K,(14,W+19,0),(14,W+9,31)); yard(K)
def iskele(K):
    W=60; run(K,(-W,W),(W,W),76,(22,46,70),30,0,1,7); run(K,(W,-W),(W,W),76,(22,46,70),30,1,0,7); ladder(K,(20,W+17,0),(20,W+8,24)); ladder(K,(W+8,-10,23),(W+8,8,47),4.)
def one(name,f,quay):
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=Kit(TEX)
    if quay: B.turned(K,-math.pi/4)
    f(K); K.build(); m=bpy.data.meshes.new('g'); q=75; m.from_pydata([(-q,-q,0),(q,-q,0),(q,q,0),(-q,q,0)],[],[(0,1,2,3)]); g=bpy.data.objects.new('g',m); g.is_shadow_catcher=True; S.collection.objects.link(g)
    sahne(S,.35); S.render.film_transparent=True; w=375.; e=math.asin(C.K); view=Vector((1,-1,0)).normalized(); d=view*math.cos(e)+Vector((0,0,math.sin(e))); cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=w*SC; up=Vector((0,0,1))-d*d.z; up.normalize(); cam.location=d*300+up*w*SC*(116/512); cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=2000
    S.render.resolution_x=S.render.resolution_y=512; S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.render.threads_mode='FIXED'; S.render.threads=2; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=os.path.abspath(f'{out}/{name}.png'); bpy.ops.render.render(write_still=True)
if __name__=='__main__':
  for n,f in dict(temel=temel,duvar=duvar,iskele=iskele).items():
      for q in(0,1):
          if not os.path.exists(f'{out}/{n}{"_l"*q}.png'): one(n+'_l'*q,f,q)
