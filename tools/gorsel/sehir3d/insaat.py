# Every building half built: its own walls cut off at a ragged height, thick and open at the top, with scaffolding, crane and stone.
# All of them: bash v40/insaat.sh; into the game: v/bin/python v40/insaat_oyuna.py <game folder>
# b3/bin/python v40/insaat.py <out dir> <spp> [px=640] [liman=1] [thr=1] id:look:stage ...      stage: a (knee-high walls), b (nearly to the eaves)
import bpy,sys,os,math,random,time
argv=sys.argv; sys.argv=argv[:3]; os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from kit import *; import kent as C, binalar as B, santiye as Y
A=dict(a.split('=') for a in argv[3:] if '=' in a); jobs=[a.split(':') for a in argv[3:] if ':' in a]; out=argv[1]; spp=int(argv[2]); quay='liman' in A; c45=.70710678
D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku')+'/'; TEX={k:D+k+'.png' for k in('kiremit','tas','moloz','siva','ahsap','arnavut','kayrak','toprak','kursun','bahce','saz','pedavra','cini')}; TEX['mermer']=TEX['tas']; TEX['cim']=D+'cimen.png'
WALLS=('tas','moloz','siva','mermer','ahsap','cam','cini')
def clip(P,n,d):
    """The part of a polygon with n.p<=d. A corner is (x,y,z,u,v,tint)."""
    R=[]; g=lambda p:n[0]*p[0]+n[1]*p[1]+n[2]*p[2]-d
    for a,b in zip(P,P[1:]+P[:1]):
        x,y=g(a),g(b)
        if x<=1e-6: R.append(a)
        if (x<-1e-6 and y>1e-6) or (x>1e-6 and y<-1e-6): t=x/(x-y); R.append(tuple(a[k]+(b[k]-a[k])*t for k in range(5))+(a[5],))
    return R if len(R)>2 else []
def normal(P):
    n=Vector((0,0,0))
    for a,b in zip(P,P[1:]+P[:1]): n+=Vector(a[:3]).cross(Vector(b[:3]))
    return n
def height(K,share):
    """The height below which this share of all upright wall lies."""
    H=[]
    for m,M in K.m.items():
        if m not in WALLS: continue
        for f in M.f:
            P=[M.v[i] for i in f]; n=normal(P); a=n.length/2
            if a>1e-6 and abs(n.z)<.2*n.length: z0,z1=min(p[2] for p in P),max(p[2] for p in P); H+=[(z0+(z1-z0)*(k+.5)/4,a/4) for k in range(4)]
    H.sort(); s=sum(a for _,a in H)*share
    for z,a in H:
        s-=a
        if s<=0: return z
    return 3.
def cut(K,H,ragged,seed):
    """Takes off everything above H, course by course, and gives the walls a top."""
    old=K.m; K.m={}; G=.95; TH=.42; at=lambda i,j:round((random.Random(seed*7919+(i//2)*131+(j//2)*17).uniform(-1,1)*ragged+random.Random(seed+i*31+j*7).uniform(-.25,.25)*ragged)/.32)*.32
    put=lambda m,P,l:K.m.setdefault(m,Mesh()).face([p[:3] for p in P],[(p[3],p[4]) for p in P],P[0][5],l)
    for m,M in old.items():
        for f in M.f:
            P=[tuple(M.v[i])+tuple(M.uv[i])+(M.t[i],) for i in f]; l=M.l[f[0]]
            if max(p[2] for p in P)<=H-ragged*1.3: put(m,P,l); continue
            if min(p[2] for p in P)>=H+ragged*1.3: continue
            n=normal(P); up=abs(n.z)<.2*n.length and m in WALLS; n.normalize()
            if not up and (m not in WALLS and n.z>.05 or max(p[2] for p in P)>H-ragged*1.3): continue      # no roof yet, and no slab left hanging where it was
            for i in range(math.floor(min(p[0] for p in P)/G+1e-6),math.ceil(max(p[0] for p in P)/G-1e-6) or 1):
                Q=clip(clip(P,(1,0,0),(i+1)*G),(-1,0,0),-i*G)
                if not Q: continue
                for j in range(math.floor(min(p[1] for p in Q)/G+1e-6),max(math.floor(min(p[1] for p in Q)/G+1e-6)+1,math.ceil(max(p[1] for p in Q)/G-1e-6))):
                    h=H+at(i,j); R=clip(clip(Q,(0,1,0),(j+1)*G),(0,-1,0),-j*G); R=R and clip(R,(0,0,1),h)
                    if not R: continue
                    put(m,R,l); t=[p for p in R if abs(p[2]-h)<1e-4]
                    if up and m!='cam' and len(t)>1:
                        a,b=min(t,key=lambda p:p[0]+p[1]*1.01),max(t,key=lambda p:p[0]+p[1]*1.01); o=(-n.x*TH,-n.y*TH); w=.7 if m!='ahsap' else .25; o=(o[0]*w/.7,o[1]*w/.7); c=(1.12,1.08,1.) if m!='ahsap' else (1.5,1.2,.85); mm='moloz' if m!='ahsap' else m
                        q=lambda p,s,z:(p[0]+o[0]*s,p[1]+o[1]*s,z,(p[0]+p[1])*.22+s*.1,z*.22,c)
                        top=[q(a,0,h),q(b,0,h),q(b,1,h),q(a,1,h)]; top=top if normal(top).z>0 else top[::-1]; put(mm,top,l); put(mm,[q(a,1,h),q(b,1,h),q(b,1,max(0,h-3)),q(a,1,max(0,h-3))],l)
                        for e in(a,b): put(mm,[q(e,0,h),q(e,1,h),q(e,1,max(0,h-.9)),q(e,0,max(0,h-.9))],l)
def yard(K,id_,put,a,z):
    """Trodden earth under the site, without a straight edge."""
    R=random.Random(id_); n=90; P=[]; w=[(R.uniform(.004,.03),k,R.uniform(0,6.28)) for k in(3,5,7,11,16,23)]
    for i in range(n): t=-2*math.pi*i/n; c,s_=math.cos(t),math.sin(t); r=(a-7)/max(abs(c),abs(s_))**.8*(.93+sum(q*math.sin(k*t+f) for q,k,f in w)); P.append((r*c,r*s_))
    for h,k,t in((.35+z,1,(.86,.80,.70)),): [K.f('toprak',[(0,0,h),(*P[i],h),(*P[(i+1)%n],h)],[(0,0),(P[i][0]/60,P[i][1]/60),(P[(i+1)%n][0]/60,P[(i+1)%n][1]/60)],t) for i in range(n)]
    if z>1: K.box('tas',-a,-a,a,a,0,z,(1.18,1.15,1.09),60)
def rafters(K,x0,y0,x1,y1,h):
    """The frame of the roof before the tiles."""
    L,D=x1-x0,y1-y0; ax=L>=D; m=max(3,round(max(L,D)/15)); up=min(L,D)*.30; T=(1.5,1.15,.72); p=lambda a,b,z:(x0+L*a,y0+D*b,z) if ax else (x0+L*b,y0+D*a,z); beam=lambda a,b,r:Y.pipe(K,'ahsap',a,b,r,T,None,6)
    beam(p(0,.5,h+up),p(1,.5,h+up),1.5)
    for b in(0,1): beam(p(0,b,h),p(1,b,h),1.6); beam(p(0,b*.5+.25,h+up*.5),p(1,b*.5+.25,h+up*.5),1.)
    for i in range(m+1):
        t=i/m
        for b in(-.05,1.05): beam(p(t,b,h-1.5),p(t,.5,h+up),1.15)
        if i in(0,m): beam(p(t,0,h),p(t,1,h),1.4); beam(p(t,.5,h),p(t,.5,h+up),1.2)
        for b in(0,1): beam(p(t,b,0),p(t,b,h),1.3)
def one(id_,look,stage,path):
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=Kit(TEX); l=(look+1)/2; sea=id_ in B.SEA; turn=quay and not sea
    if turn: B.turned(K,-math.pi/4)
    fixed=id_ in B.FIXED; keep=B.SITE[:]
    if not fixed: B.SITE[:]=[yard]*len(keep)
    B.ALL[id_](K,lambda *a,**k:0,l); B.SITE[:]=keep
    big=id_=='divan'; H=height(K,.34 if stage=='a' else .74); H=max(H,.9 if stage=='a' else 1.6); cut(K,H,.42 if stage=='a' else .55,sum(map(ord,id_))+look)
    if id_=='surlar': B.turned(K,-math.pi/4)      # the gate faces us: so does its scaffolding
    X=[];w=K.warp or (lambda x,y:(x,y)); o=w(0,0); ex=[w(1,0)[k]-o[k] for k in(0,1)]; ey=[w(0,1)[k]-o[k] for k in(0,1)]; det=ex[0]*ey[1]-ex[1]*ey[0]
    for m,M in K.m.items():
        if m in WALLS:
            for v in M.v:
                if v[2]>H*.6: x,y=v[0]/SC-o[0],-v[1]/SC-o[1]; X.append(((x*ey[1]-y*ey[0])/det,(y*ex[0]-x*ex[1])/det))
    xs,ys=sorted(p[0] for p in X),sorted(p[1] for p in X); q=len(xs)//60; x0,x1,y0,y1=xs[q],xs[-1-q],ys[q],ys[-1-q]; h=H/SC
    lv=[z for z in range(16,int(h)+4,17)] or [max(8,h-6)]; top=h+(14 if stage=='b' else 6)
    if stage=='b' and look<5 and id_ in B.SOLO: rafters(K,x0,y0,x1,y1,h+1)
    if not big and not sea:
        Y.run(K,(x0,y1+3),(x1,y1+3),top,lv,28,0,1,7); Y.run(K,(x1+3,y0),(x1+3,y1),top,lv,28,1,0,7); Y.ladder(K,(x0+(x1-x0)*.7,y1+20,0),(x0+(x1-x0)*.7,y1+10,lv[0]+1),4.5)
    Y.crane(K,x0+(x1-x0)*.34,y0+(y1-y0)*.34,h+(52 if stage=='b' else 60)); s=1.9 if big else 1.
    if not sea: Y.timber(K,-64*s,54*s); Y.blocks(K,52*s,-66*s,2,4,3); Y.heap(K,60*s,58*s,9,7,'toprak',(1.35,1.2,.95)); Y.heap(K,-66*s,34*s,6,5,'siva',(1.2,1.18,1.12))
    K.build(); tall=id_ in('tersane','iskele'); q=11.4; r2=1/math.sqrt(2); W=lambda s,o,z:((s+o)*r2,(o-s)*r2,z)
    for s0,s1,z in(((-60,q,0),(q,70,-.9)) if tall else ((-60,60,0),)):
        m=bpy.data.meshes.new('g'); m.from_pydata([W(s0,-60,z),W(s1,-60,z),W(s1,60,z),W(s0,60,z)],[],[(0,1,2,3)]); g=bpy.data.objects.new('g',m); g.is_shadow_catcher=True; S.collection.objects.link(g)
    Y.sahne(S,.35); S.render.film_transparent=True; w=375*1.8 if big else 375.; px=int(A.get('px',640))*(2 if big else 1)
    e=math.asin(C.K); view=Vector((1,-1,0)).normalized(); d=view*math.cos(e)+Vector((0,0,math.sin(e))); cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=w*SC; up=Vector((0,0,1))-d*d.z; up.normalize(); cam.location=d*300+up*w*SC*(116/512); cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); cam.data.clip_end=2000
    cam.data.sensor_fit='HORIZONTAL'; S.render.resolution_x=px; S.render.resolution_y=px*664//512 if tall else px; cam.location-=up*(w*SC*(76/512) if tall else 0); S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.render.threads_mode='FIXED'; S.render.threads=int(A.get('thr',1)); S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'
    S.render.filepath=os.path.abspath(path); t=time.time(); bpy.ops.render.render(write_still=True); print('oldu',id_,look,stage,round(H/SC),round(time.time()-t,1),flush=True)
if __name__=='__main__':
    os.makedirs(out,exist_ok=True)
    for i,k,s in jobs:
        p=f'{out}/{i}_{k}{s}.png'
        if os.path.exists(p): continue
        try: one(i,int(k),s,p)
        except Exception: import traceback; print('HATA',i,k,s,traceback.format_exc()[-600:],flush=True)
