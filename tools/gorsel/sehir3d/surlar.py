# The looks of the town wall (r/yer/sur0..3) and of the moat before it (4 dry, 5 full), cut into tiles for the game: only where there
# is something to see.  v/bin/python v40/surlar.py <game folder> [looks..]  -> assets/map/sur/sur_<n>.webp, data/city_wall.json
import sys,os,json,math,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']; import kent as C
from PIL import Image
G=sys.argv[1]; X0,Y0,PX=-1300,-1280,C.E.PX*1.34; CELL,RIM=240,8; F=CELL+2*RIM; os.makedirs(G+'/assets/map/sur',exist_ok=True); P=G+'/data/city_wall.json'; out=json.load(open(P))['looks'] if len(sys.argv)>2 else {}
for s in map(int,sys.argv[2:] or range(6)):
    a=np.zeros((round(2420*PX),round(2600*PX),4),np.uint8)
    for k,(x0,y0) in enumerate(((-1290,-1270),(-1290,-800),(960,-800),(-1290,600),(960,600))):
        b=np.asarray(Image.open(f'r/yer/sur{s}{k+1}.png').convert('RGBA')).copy(); x,y=round((x0-X0)*PX),round((y0-Y0)*PX)
        if k: f=np.clip((b.shape[1]-1-np.arange(b.shape[1]))/(46*PX),0,1); f=f*f*(3-2*f); q=b[...,3]; b[...,3]=np.where(q<235,q*f[None],q)      # the long shadow fades out where the strip ends
        a[y:y+b.shape[0],x:x+b.shape[1]]=b
    a[a[...,3]<7]=0; h,w=a.shape[:2]; p=np.zeros((h+F,w+F,4),np.uint8); p[RIM:RIM+h,RIM:RIM+w]=a; L=[]
    for y in range(0,h,CELL):
        for x in range(0,w,CELL):
            if a[y:y+CELL,x:x+CELL,3].max()>20: L.append((x,y))
    cols=math.ceil(math.sqrt(len(L))); rows=math.ceil(len(L)/cols); W=np.zeros((rows*F,cols*F,4),np.uint8)
    for i,(x,y) in enumerate(L): r,c=divmod(i,cols); W[r*F:r*F+F,c*F:c*F+F]=p[y:y+F,x:x+F]
    Image.fromarray(W).save(f'{G}/assets/map/sur/sur_{s}.webp',quality=88,method=6); out[str(s)]=dict(cols=cols,at=[[round(X0+x/PX,2),round(Y0+y/PX,2)] for x,y in L]); print(s,len(L),W.shape)
json.dump(dict(cell=CELL,rim=RIM,size=round(CELL/PX,3),looks=out),open(P,'w'),separators=(',',':'))
