# One length of the harbour chain on its raft of logs: b3/bin/python v40/zincir.py ; v/bin/python v40/zincir.py <game folder>
# -> assets/map/zincir.webp : 72 units of it, laid end to end across the bay by scripts/city_chain.gd
import sys,os,math
if len(sys.argv)>1 and os.path.isdir(sys.argv[1]):
    from PIL import Image
    os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); im=Image.open('r/zincir/zincir.png'); w=im.size[0]; k=w/375; y=w*186/256; q=im.crop((round(w/2-37*k),round(y-26*k),round(w/2+37*k),round(y+20*k))); q.save(sys.argv[1]+'/assets/map/zincir.webp',quality=92,method=6); print(q.size); sys.exit()
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE]; os.chdir(HERE+'/..'); os.environ.setdefault('DOKU','s/doku1')
import binalar as B
from binalar import pipe
def raft(K,tree,l=1):
    B.turned(K,-math.pi/4)
    for i,x in enumerate((-9.6,-3.2,3.2,9.6)): q=(1.0,.86,1.1,.92)[i]; pipe(K,'ahsap',(x,-15+i%2*2,1.2),(x+.4,14-i%3*2,1.2),3.3,(1.0*q,.82*q,.64*q),3.0,12)
    for y in(-8,8): pipe(K,'ahsap',(-14,y,4.6),(14,y,4.6),1.5,(.9,.7,.52),1.4,8); [pipe(K,'demir',(x,y-1.8,4.4),(x,y+1.8,4.4),1.9,(1,1,1),None,8) for x in(-9.6,0,9.6)]
    z=lambda x: 6.6 if abs(x)<11 else 6.6-6.2*((abs(x)-11)/25)**.62
    n=17
    for i in range(n):
        x0=-36+72*i/n; x1=x0+72/n; m=(x0+x1)/2; a,b=z(x0),z(x1); flat=i%2==0; N=10; P=[]
        for j in range(N): t=2*math.pi*j/N; s=math.cos(t)*.5; o=math.sin(t)*1.75; P.append((m+(x1-x0)*1.32*s,o if flat else 0.,(a+b)/2+(b-a)*1.32*s+(0 if flat else o)))
        for j in range(N): pipe(K,'demir',P[j],P[(j+1)%N],.72,(1.5,1.35,1.2),None,6)
B.ALL['zincir']=raft
sys.argv=['tek.py','1','r/zincir','spp=24','px=700','thr=2','zincir']; exec(open('v40/tek.py').read())
