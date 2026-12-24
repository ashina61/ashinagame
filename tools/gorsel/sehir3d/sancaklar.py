# Where cloth banners hang on the 3D buildings (the middle of the cloth and its two edges, in the game's units),
# so that the game can paint the player's arma on them; where their chimneys smoke ("smoke") and where the tops
# of their roof poles are ("poles").  b3/bin/python v40/sancaklar.py <game folder>  -> data/banners.json
import sys,os,json,math
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
import bpy, numpy as np
from kit import *; import kent as C, binalar as B
G=sys.argv[1]; CE=math.cos(math.asin(C.K)); old=B.banner; got=[]
def banner(K,x,y,z,h=26,c=(1,.35,.3)):
    w=K.warp or (lambda a,b:(a,b)); f=getattr(K,'zs',1.) or 1.
    P=[(*C.scr(*w(*p)),q*f+K.zo) for p,q in(((x+.6,y),z+h),((x+11,y),z+h),((x+.6,y),z+h*.35))]
    got.append([(a,b-q*CE) for a,b,q in P]); old(K,x,y,z,h,c)
def spot(K,x,y,z): a=C.scr(*(K.warp or (lambda a,b:(a,b)))(x,y)); return [round(a[0],1),round(a[1]-(z*(K.zs or 1.)+K.zo)*CE,1)]
smoke=[]; poles=[]; stack,mast=B.chimney,B.flagpole
def chimney(K,x,y,z,h,*a,**k): smoke.append(spot(K,x,y,z+h)); stack(K,x,y,z,h,*a,**k)
def flagpole(K,x,y,h,c=B.RED,z=0): poles.append(spot(K,x,y,z+h)); mast(K,x,y,h,c,z)
B.chimney=chimney; B.flagpole=flagpole
OTHER=dict(cinihane=[(44,-40,64),(50,12,55)],hamam=[(66,-39,76)])      # kilns and stacks that are not chimney()
SMOKY=('tophane','cinihane','hamam','vakif_dairesi','kahve_degirmeni','tascibasi')
B.banner=banner; out={'smoke':{},'poles':{}}; seen={}; LOOK=dict(zip((1,2,4,6,8,10,12,14,17,20),(1,1.5,2,2.5,3,3.5,4,4.5,5,5.5)))
def shot(path,l):
    if path not in seen:
        im=bpy.data.images.load(os.path.abspath(path)); w,h=im.size; seen[path]=(np.array(im.pixels[:],np.float32).reshape(h,w,4)[::-1],w,h)
    return seen[path]
def hook(K,id_):
    """Asks for the places of the other stacks while the building is being drawn, under its own scale."""
    if id_ not in OTHER: return
    draw=K.hip; done=[]
    def hip(*a,**k):
        if not done: done.append(1); smoke.extend(spot(K,*p) for p in OTHER[id_])
        return draw(*a,**k)
    K.hip=hip
for id_ in B.ALL:
    for l in LOOK:
        for quay in((False,True) if id_ not in B.SEA and id_ not in('divan','surlar') else (False,)):
            f=f"{G}/assets/buildings/{'liman/' if quay else ''}{id_}_lvl{l}.png"
            if not os.path.exists(f): continue
            got.clear(); smoke.clear(); poles.clear(); K=Kit({}); quay and B.turned(K,-math.pi/4); hook(K,id_); B.ALL[id_](K,lambda *a:None,LOOK[l]); key=f"{id_}{'_l' if quay else ''}_{l}" 
            a,w,h=shot(f,l); k=w/(675. if id_=='divan' else 375.); L=[]
            for A,Q,D in got:
                pts=[(A[0]+(Q[0]-A[0])*s+(D[0]-A[0])*t,A[1]+(Q[1]-A[1])*s+(D[1]-A[1])*t) for s in(.25,.5,.75) for t in(.2,.4,.6,.8)]; red=0
                for x,y in pts:
                    i,j=int(w/2+x*k),int(w*186/256+y*k)
                    if 0<=i<w and 0<=j<h: c=a[j,i]; red+=c[3]>.5 and c[0]>.2 and c[1]<c[0]*.72
                if red>=9: L.append([round(v,1) for p in(A,Q,D) for v in p])
            print(id_,l,'liman' if quay else '',len(got),'hung',len(L),'seen')
            if id_ in SMOKY and smoke: out['smoke'][key]=smoke[:2]
            if id_ in('divan','surlar') and poles: out['poles'][key]=list(poles)
            if L: out[f"{id_}{'_l' if quay else ''}_{l}"]=L
json.dump(out,open(G+'/data/banners.json','w'),separators=(',',':'))
