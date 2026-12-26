# The alliance's külliye in the middle of its island: a walled court at three ages, and the four houses that rise in it.
# b3/bin/python v40/kulliye.py <out dir> [px=1.6] [spp=24] [thr=2] ids...   avlu_<1..3>, <kosk|medrese|kisla|kervansaray>_<1..3>
# Every picture has the same frame, so the game lays them over one another; the walls of the court hide what is behind them.
import sys,os,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from maket import *
_a,sys.argv=sys.argv,[sys.argv[0],'x']; import ordugah as O; sys.argv=_a
W_=128; PLACE=dict(medrese=(-60,-60),kosk=(62,-60),kisla=(-60,62),kervansaray=(60,60))
def sides(m,s):
    """The four walls with the gate to the viewer's left, and what stands at their corners."""
    K=m.put(); w=W_
    if s==1:
        R=random.Random(4); n=34
        for i in range(n+1):
            q=-w+2*w*i/n
            for a,b in((q,-w),(-w,q),(w,q),(q,w)):
                if b==w and abs(a)<20: continue
                h=R.uniform(15,19); K.lathe('ahsap',a,b,[(2.6,0),(2.4,h),(0,h+4)],6,(1.25*R.uniform(.85,1.1),.95,.68))
        for x in(-20,20): pipe(K,'ahsap',(x,w,0),(x,w,34),2.4,(1.3,1,.7)); B.banner(K,x,w,30,20,(1.2,.35,.3))
        pipe(K,'ahsap',(-24,w,31),(24,w,31),2.,(1.3,1,.7)); return
    h=16 if s==2 else 24; t=(1.06,1.02,.94) if s==2 else (1.14,1.1,1.02); mt='moloz' if s==2 else 'tas'
    for a,b,c,d in((-w,-w,w,-w+8),(-w,-w,-w+8,w),(w-8,-w,w,w),(-w,w-8,-22,w),(22,w-8,w,w)): K.box(mt,a,b,c,d,0,h,t,60); B.merlons(K,a,b,c,d,h,k=6,s=7)
    H=30 if s==2 else 46                                                                   # the gate
    for x0,x1 in((-26,-12),(12,26)): K.box('tas',x0,w-14,x1,w+6,0,H,(1.14,1.09,1.),70)
    K.box('tas',-26,w-14,26,w+6,H-10,H,(1.18,1.13,1.04),70); B.cornice(K,-26,w-14,26,w+6,H,1.6); K.hip('kiremit',-27,w-15,27,w+7,H+1,8 if s==2 else 13,4)
    for i,(u,v) in enumerate(((-w+4,-w+4),(w-4,-w+4),(-w+4,w-4),(w-4,w-4))):
        r,hh=(12,28) if s==2 else (16,48); K=m.put(); K.lathe(mt,u,v,[(r+2,0),(r,6),(r,hh),(r+2,hh+2),(r+2,hh+6),(0,hh+6)],18,t,rep=3,sc=50); [K.box('tas',u+r*math.cos(q)-1.7,v+r*math.sin(q)-1.7,u+r*math.cos(q)+1.7,v+r*math.sin(q)+1.7,hh+6,hh+11,(1.18,1.13,1.04),30) for q in [2*pi*j/9 for j in range(9)]]
        if s==3: B.banner(m.put(u,v),0,0,hh+6,34,(1.2,.35,.3))
def centre(m,s):
    if s==1: O.otag(m.put(0,0,1.25)); return
    K=m.put()
    if s==2: B.fountain(K,0,0,1.6,2.1); return
    K.lathe('tas',0,0,[(27,1.6),(27,5),(24,5),(24,9),(0,9)],8,(1.18,1.13,1.04)); [K.lathe('tas',20*math.cos(c),20*math.sin(c),[(2,9),(1.7,30),(2.6,32)],8,(1.2,1.16,1.08)) for c in [2*pi*j/8+.39 for j in range(8)]]; K.lathe('tas',0,0,[(24,32),(24,36),(0,36)],8,(1.2,1.15,1.06)); K.lathe('kiremit',0,0,[(30,36),(30,37),(0,56)],8,rep=6); K.lathe('altin',0,0,[(1.2,55),(2,58),(0,64)],8)
def avlu(m,s):
    K=m.put(); w=W_; R=random.Random(2)
    if s==1: K.lathe('toprak',0,0,[(w*1.34,0),(w*1.2,.7),(0,.9)],40,(1.35,1.18,.92))
    else:
        K.box('arnavut' if s==2 else 'kayrak',-w,-w,w,w,0,1.4,(1.05,1.01,.93) if s==2 else (1.14,1.1,1.02),56)
        for a in(0,1): K.box('kayrak' if s==2 else 'tas',*((-9,-w,9,w) if a else (-w,-9,w,9)),1.4,1.9,(1.2,1.14,1.02),40)
        for u,v in((-14,-104),(14,-104),(-104,-14),(104,14),(104,-14),(-104,14)) if s==3 else ((-14,-100),(100,14)): m.tree('servi',u,v,1.)
    centre(m,s); sides(m,s)
    for u,v in((-150,30),(-146,-90),(60,-150),(150,-60),(148,70),(90,152)): m.tree(R.choice(('servi','cinar','cam_')),u+R.uniform(-6,6),v+R.uniform(-6,6),R.uniform(.8,1.2))
def tents(m,u,v,list_):
    for x,y,k,a in list_: O.cadir(m.put(u+x,v+y,k,a))
def ev(m,id_,s):
    u,v=PLACE[id_]
    if s==1:
        if id_=='medrese': tents(m,u,v,((-10,-6,1.3,0),)); K=m.put(u+22,v+16); K.f('hali' if 0 else 'kumas',[(-16,10,.8),(16,10,.8),(16,-10,.8),(-16,-10,.8)],None,(1.0,.38,.32)); [K.box('ahsap',x,-3,x+5,3,.8,5,WOOD,14) for x in(-11,-2,7)]
        elif id_=='kosk':
            tents(m,u,v,((10,-14,1.2,0),)); K=m.put(u-14,v+12); pipe(K,'ahsap',(0,0,0),(0,0,62),1.8,(1.3,1,.7),1.); lateen(K,0,10,40,44,(1.12,1.06,.92)); [barrel(K,16+i*7,14-i*3) for i in range(3)]
        elif id_=='kisla': tents(m,u,v,((-20,-20,.8,0),(18,-20,.8,0),(-20,16,.8,0),(18,16,.8,0)))
        else: tents(m,u,v,((-20,8,.95,0),(20,-18,.95,0))); K=m.put(u,v); B.cart(K,20,20); [crate(K,-4+i*9,28,7) for i in range(3)]; [sack(K,-26+i*7,34,1.1) for i in range(3)]
        return
    base=dict(medrese='medrese',kosk='haritahane',kisla='kisla',kervansaray='kervansaray')[id_]
    m.b(base,u,v,(.62 if s==2 else .70)*FIT.get(id_,1.),3 if s==2 else 5)
FIT=dict(kosk=1.05)
if __name__=='__main__':
    out=sys.argv[1]; A=dict(a.split('=') for a in sys.argv[2:] if '=' in a); ids=[a for a in sys.argv[2:] if '=' not in a] or [f'{w}_{i}' for i in(1,2,3) for w in('avlu',*PLACE)]; os.makedirs(out,exist_ok=True); D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku1')+'/'
    for id_ in ids:
        try:
            t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; n,s=id_.rsplit('_',1); s=int(s)
            if n!='avlu':                      # the walls only cut out what they hide
                K=kit(D); H=M(K,Wood(K,S)); sides(H,s); n=='medrese' and centre(H,s); K.build('duvar')
                for o in S.collection.all_objects: o.is_holdout=True; o.visible_shadow=False
            K=kit(D); W=Wood(K,S); m=M(K,W); avlu(m,s) if n=='avlu' else ev(m,n,s); K.build()
            g=bpy.data.meshes.new('g'); g.from_pydata([(-60,-60,0),(60,-60,0),(60,60,0),(-60,60,0)],[],[(0,1,2,3)]); o=bpy.data.objects.new('g',g); o.is_shadow_catcher=True; S.collection.objects.link(o)
            sahne(S,.35); camera(S,-215,-250,215,130,float(A.get('px',1.6)),f'{out}/{id_}.png',int(A.get('spp',24)),int(A.get('thr',2)),True); bpy.ops.render.render(write_still=True); print('oldu',id_,round(time.time()-t0,1),flush=True)
        except Exception: import traceback; print('HATA',id_,traceback.format_exc()[-900:],flush=True)
