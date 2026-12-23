# The four looks of the town wall (sursuz/sur0..3) cut into tiles for the game: only where there is something to see.
# v/bin/python v40/surlar.py <game folder>  -> assets/map/sur/sur_<n>.webp, data/city_wall.json
import sys,os,json,math,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']; import kent as C
from PIL import Image
G=sys.argv[1]; X0,Y0,PX=-1380,-1270,C.E.PX; CELL,RIM=240,8; F=CELL+2*RIM; os.makedirs(G+'/assets/map/sur',exist_ok=True); out={}
for s in range(4):
    if os.path.exists(f'r/sursuz/sur{s}.png'): a=np.asarray(Image.open(f'r/sursuz/sur{s}.png').convert('RGBA')).copy()
    else:
        a=np.zeros((round(2340*PX),round(2760*PX),4),np.uint8)
        for k,(x0,y0) in enumerate(((-1240,-1270),(-1240,-800),(960,-800),(-1240,600),(-240,600))):
            if k==4 and not os.path.exists(f'r/sursuz/sur{s}5.png'): continue      # the harbour gate, over the last strip
            b=np.asarray(Image.open(f'r/sursuz/sur{s}{k+1}.png').convert('RGBA')); x,y=round((x0-X0)*PX),round((y0-Y0)*PX); a[y:y+b.shape[0],x:x+b.shape[1]]=b
    a[a[...,3]<7]=0; h,w=a.shape[:2]; p=np.zeros((h+F,w+F,4),np.uint8); p[RIM:RIM+h,RIM:RIM+w]=a; L=[]
    for y in range(0,h,CELL):
        for x in range(0,w,CELL):
            if a[y:y+CELL,x:x+CELL,3].max()>20: L.append((x,y))
    cols=math.ceil(math.sqrt(len(L))); rows=math.ceil(len(L)/cols); W=np.zeros((rows*F,cols*F,4),np.uint8)
    for i,(x,y) in enumerate(L): r,c=divmod(i,cols); W[r*F:r*F+F,c*F:c*F+F]=p[y:y+F,x:x+F]
    Image.fromarray(W).save(f'{G}/assets/map/sur/sur_{s}.webp',quality=88,method=6); out[str(s)]=dict(cols=cols,at=[[round(X0+x/PX,2),round(Y0+y/PX,2)] for x,y in L]); print(s,len(L),W.shape)
json.dump(dict(cell=CELL,rim=RIM,size=round(CELL/PX,3),looks=out),open(G+'/data/city_wall.json','w'),separators=(',',':'))
