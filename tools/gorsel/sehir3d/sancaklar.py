# Where cloth banners hang on the 3D buildings (the middle of the cloth and its two edges, in the game's units),
# so that the game can paint the player's arma on them.  b3/bin/python v40/sancaklar.py <game folder>  -> data/banners.json
import sys,os,json,math
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
import bpy, numpy as np
from kit import *; import kent as C, binalar as B
G=sys.argv[1]; CE=math.cos(math.asin(C.K)); old=B.banner; got=[]
def banner(K,x,y,z,h=26,c=(1,.35,.3)):
    w=K.warp or (lambda a,b:(a,b)); f=getattr(K,'zs',1.) or 1.
    P=[(*C.scr(*w(*p)),q*f) for p,q in(((x+.6,y),z+h),((x+11,y),z+h),((x+.6,y),z+h*.35))]
    got.append([(a,b-q*CE) for a,b,q in P]); old(K,x,y,z,h,c)
B.banner=banner; out={}; seen={}
def shot(path,l):
    if path not in seen:
        im=bpy.data.images.load(os.path.abspath(path)); w,h=im.size; seen[path]=(np.array(im.pixels[:],np.float32).reshape(h,w,4)[::-1],w,h)
    return seen[path]
for id_ in B.ALL:
    for l in(1,6,13):
        for quay in((False,True) if id_ not in B.SEA and id_ not in('divan','surlar') else (False,)):
            f=f"{G}/assets/buildings/{'liman/' if quay else ''}{id_}_lvl{l}.png"
            if not os.path.exists(f): continue
            got.clear(); K=Kit({}); quay and B.turned(K,-math.pi/4); B.ALL[id_](K,lambda *a:None,l); a,w,h=shot(f,l); k=w/(675. if id_=='divan' else 375.); L=[]
            for A,Q,D in got:
                pts=[(A[0]+(Q[0]-A[0])*s+(D[0]-A[0])*t,A[1]+(Q[1]-A[1])*s+(D[1]-A[1])*t) for s in(.25,.5,.75) for t in(.2,.4,.6,.8)]; red=0
                for x,y in pts:
                    i,j=int(w/2+x*k),int(w*186/256+y*k)
                    if 0<=i<w and 0<=j<h: c=a[j,i]; red+=c[3]>.5 and c[0]>.2 and c[1]<c[0]*.72
                if red>=9: L.append([round(v,1) for p in(A,Q,D) for v in p])
            print(id_,l,'liman' if quay else '',len(got),'hung',len(L),'seen')
            if L: out[f"{id_}{'_l' if quay else ''}_{l}"]=L
json.dump(out,open(G+'/data/banners.json','w'),separators=(',',':'))
