# An island in 3D. b3/bin/python v40/ada.py <name of r/ada/*.npz> <out.png> [px=1.31] [spp=10] [win=x0,y0,x1,y1] [thr=4]
import sys,os,time
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from arac import *; from isik import sahne; import json,binalar as B,maket
name,out=sys.argv[1:3]; A=dict(a.split('=') for a in sys.argv[3:]); t0=time.time(); D=os.getcwd()+'/'+os.environ.get('DOKU','s/doku1')+'/'
if name.endswith('_h'): import eserler
if name[-2:] in('_t','_h','_k'): import kale                       # before the scene: loading it empties the file
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; K=kit(D); G=np.load(f'r/ada/{name}.npz'); J=json.load(open(f'r/ada/{name}.json')); X,Q,Z=G['X'],G['Q'],G['Z']; small='_' in name
win=[float(v) for v in A['win'].split(',')] if 'win' in A else ([-800,-1330,800,1330] if not small else dict(t=[-345,-320,345,265],h=[-240,-225,240,185],k=[-170,-165,170,130]).get(name[-1],[-330,-250,330,250]))
see=lambda x,q,z=0,m=60:win[0]-m*2<x<win[2]+m*2 and win[1]-m*2<q*C.K-z*CE<win[3]+m*2
row=(Q[:,0]*C.K>win[1]-420)&(Q[:,0]*C.K<win[3]+420); c_=(X[0]>win[0]-420)&(X[0]<win[2]+420); cut=lambda M:M[row][:,c_]
x,q,z=cut(X),cut(Q),cut(Z); sheet(S,'zemin',x,q,z,ground_mat(os.getcwd()+f'/r/ada/{name}.png'),np.stack([(x+J['HX'])/(2*J['HX']),1-(q+J['HQ'])/(2*J['HQ'])],-1))
sheet(S,'deniz',x,q,np.zeros(x.shape),water_mat(1.7),None,water_col(z,x,q))
W=Wood(K,S); land=__import__('kale').Land(J,Z,name) if name[-1] in 'thk' and small else None; free=land.free if land else lambda x,q:True; R=random.Random(3); RT=dict(mermer=(.92,.87,.76),kahve=(.52,.49,.42),cini=(.72,.53,.40),guherchile=(.80,.74,.62))[name.split('_')[0]]; TK=.44 if not small else .5
for x,q,z,kd,s in J['trees']:
    if see(x,q,z) and free(x,q): W.add(kd,*uv(x,q),z-.6,s*TK)
for x,q,z,s in J['stones']:
    if see(x,q,z) and free(x,q):
        K.put(*uv(x,q),max(z,-6),1.); maket.rock(K,0,0,s*1.1,s*R.uniform(1.2,2.),R,RT)
for i,(x,q,z,o) in enumerate(J['farms']):
    R=random.Random(i*7+1)
    if see(x,q,z):
        farm(K,*uv(x,q),z,R,.42,int(o))
        if R.random()<.5: a=uv(x,q); farm(K,a[0]+(0 if o else 17),a[1]+(17 if o else 0),z,R,.36,int(o),1)
if small: maket.on_island(K,W,J,Z,name,land)
if land:                                                            # where the game's own flags, men and guns go: parts of the picture's width, from its middle
    w=win[2]-win[0]; json.dump([[k,round((x-(win[0]+win[2])/2)/w,4),round((y-(win[1]+win[3])/2)/w,4)]+[round(v/w,4) if k=='sancak' else round(v,1) for v in m] for k,x,y,*m in __import__('kale').LIVE],open(f'r/adason/{name}_can.json','w'))
if 'yer=1' in sys.argv: sys.exit()                                   # only the places, no picture
K.build(); print('built',round(time.time()-t0,1),flush=True)
sahne(S,float(A.get('exp',.35))); camera(S,*win,float(A.get('px',1.31)),out,int(A.get('spp',10)),int(A.get('thr',4))); bpy.ops.render.render(write_still=True); print('rendered',name,round(time.time()-t0,1),flush=True)
