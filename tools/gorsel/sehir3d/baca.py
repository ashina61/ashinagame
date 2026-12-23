# Where the smoke leaves: chimney tops of the 3D buildings in the game's units (for scripts/city_air.gd SMOKY)
import sys,math,os; os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
import binalar as B, kent as C
for id_,pts in dict(tophane=[(-14,-40,82)],cinihane=[(44,-40,62)],hamam=None,vakif_dairesi=[(-3,-46,68)],kahve_degirmeni=[(-46,-40,84)]).items():
    e,h=B.extent(id_,1); s=min(1.42,max(1.,(B.SIDE-6)/e)); print(id_,round(s,2),pts and [tuple(round(q) for q in (lambda a:(a[0],a[1]-p[2]*s*1.06*1.08*math.cos(math.asin(C.K))))(C.scr(p[0]*s,p[1]*s))) for p in pts])
