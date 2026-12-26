# The land of an island: heights, painted ground, roads, fields and where trees and farms stand.
# v/bin/python v40/arazi.py <good> [small variant a|b]  ->  r/ada/<name>.npz, r/ada/<name>.png
# x runs to the right of the screen, q away from it to the viewer (screen y = q*K - z*CE); the sea lies at z=0.
import os,sys,json,math,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..')
from PIL import Image,ImageDraw
from scipy import ndimage as nd
K=.58; CE=math.sqrt(1-K*K); DK=os.environ.get('DOKU','s/doku1'); f32=np.float32
good=sys.argv[1]; small=sys.argv[2] if len(sys.argv)>2 else ''; name=good+('_'+small if small else ''); os.makedirs('r/ada',exist_ok=True)
SEED=dict(mermer=3,kahve=11,cini=23,guherchile=37)[good]+(dict(a=100,b=200,t=300,h=404,k=500)[small] if small else 0)
W=json.load(open('/home/user/ashinagame/data/world.json')); R=np.random.default_rng(SEED)
if small: HX,HQ,ST=430,560,3.; PL=[]
else: HX,HQ,ST=1100,2420,4.
nx,ny=int(2*HX/ST)+1,int(2*HQ/ST)+1; X,Q=np.meshgrid(np.linspace(-HX,HX,nx),np.linspace(-HQ,HQ,ny)); X=X.astype(f32); Q=Q.astype(f32)
def noise(s,seed,shape=None):
    a=nd.gaussian_filter(np.random.default_rng(seed+SEED*50).standard_normal((ny,nx)).astype(f32),s/ST,mode='wrap'); return a/a.std()
sm=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
# ---- places: (x, y on the screen, height, kind)
if not small:
    places=[(*s['pos'],20+6*math.sin(i*2.1),'sehir') for i,s in enumerate(W['spot_layout'])]+[(*W['site_positions']['kereste'],58,'yer'),(*W['site_positions']['special'],72,'yer'),(*W['monument_pos'],64,'abide'),(*W['camp_pos'],52,'kamp')]
    AX,AQ=556,1010/K
    # a superellipse with bays and capes, and every town safely inside
    e=(np.abs(X)/AX)**2.7+(np.abs(Q+0)/AQ)**2.7; e=e**(1/2.7); body=(1-e)*AX+noise(95,1)*27+noise(230,12)*20+noise(34,2)*8
else:
    places=dict(a=[(98,62,16,'sehir'),(-102,14,22,'yer')],b=[(-112,6,18,'sehir'),(116,-6,24,'yer')],t=[(0,-14,64,'taht')],h=[(0,-6,34,'hisar')],k=[(0,0,30,'karakol')])[small]; AX={'t':292,'h':196,'k':136}.get(small,276); AQ=AX/K*(.62 if small in 'ab' else .74)
    th=np.arctan2(Q/AQ,X/AX); r=np.hypot(X/AX,Q/AQ); body=(1-r)*AX+noise(70,1)*22+noise(22,2)*6
    if small=='b': c=np.hypot(X-6,(Q-345)*.9); body=np.minimum(body,c-150)            # a bay opens to the viewer
PLQ=[(x,(y+h*CE)/K,h,k) for x,y,h,k in places]
for x,q,h,k in PLQ:
    if k=='sehir' or small: body=np.maximum(body,(150 if not small else 108 if small in 'ab' else dict(t=196,h=140,k=92)[small])-np.hypot(X-x,(Q-q)*(.72 if not small else .9)))
land=body>0; d=(nd.distance_transform_edt(land)-nd.distance_transform_edt(~land))*ST; d=nd.gaussian_filter(d.astype(f32),6/ST)
# ---- heights
u=1. if not small else .8
cl=sm(-.1,.5,noise(120,3)) if not small else sm(-.4,.2,noise(80,3)); cl*=dict(mermer=1,kahve=.75,cini=.6,guherchile=.9)[good]      # cliffs here, a beach there
shore=(1-cl)*(9*sm(0,46,d)+14*sm(40,190,d))+cl*(26*sm(0,13,d)+5*sm(20,150,d))
mid=sm(110,330,d) if not small else sm(40,190,d); n1,n2,n3=noise(150,4),noise(62,5),noise(22,6)
ridge=(1-np.abs(np.tanh(n1*.9)))**1.6; ridge2=1-np.abs(np.tanh(n2*.9))
top=dict(mermer=150,kahve=135,cini=95,guherchile=120)[good]*(1 if not small else .95)
Z=shore+mid*(34+top*ridge*(.55+.45*ridge2)+10*n2+3*n3)
if small and small in 'hkt': cl=np.maximum(cl,.75); Z=(1-cl)*(9*sm(0,46,d)+14*sm(40,190,d))+cl*(26*sm(0,13,d)+5*sm(20,150,d))+mid*(14+6*n2+2*n3)
elif small: Z=shore+mid*(12+top*np.exp(-(((X+(10 if small=='a' else 0))/170)**2+((Q+170)/110)**2))*1.25*(.7+.4*ridge2)+6*n2+2*n3)
cap=np.full(Z.shape,1e4,f32); flat=np.zeros(Z.shape,f32); zt=np.zeros(Z.shape,f32); near=np.full(Z.shape,1e4,f32)
for x,q,h,k in PLQ:
    r0=(112 if k in('sehir','yer') else 92) if not small else dict(t=170,h=112,k=66).get(small,92); dd=np.hypot(X-x,Q-q); side=np.hypot(X-x,(Q-q))
    cap=np.minimum(cap,h+np.maximum(0,dd-r0-25)*.85); fr=(np.abs(X-x)<150)&(Q>q); cap=np.where(fr,np.minimum(cap,h+np.maximum(0,(Q-q)*K-r0*K-6)/CE*.8),cap)
    w=1-sm(r0,r0+(75 if not small else 45),dd); zt=np.where(w>flat,h,zt); flat=np.maximum(flat,w); near=np.minimum(near,dd-r0)
Z=np.where(Z>cap,cap+(Z-cap)*.06,Z); Z=Z*(1-flat)+zt*flat
# ---- roads: one round the shore from town to town, and tracks to the middle
roads=[]
def bez(a,b,bend=0,n=26):
    m=((a[0]+b[0])/2+bend*(b[1]-a[1]),(a[1]+b[1])/2-bend*(b[0]-a[0])); return [((1-t)**2*a[0]+2*t*(1-t)*m[0]+t*t*b[0],(1-t)**2*a[1]+2*t*(1-t)*m[1]+t*t*b[1]) for t in [i/n for i in range(n+1)]]
if not small:
    t=[(p[0],p[1]) for p in PLQ]; 
    for i in range(16): roads.append((bez(t[i],t[(i+1)%16],(.10 if i%2 else -.07)*(.5 if i in(7,15) else 1)),15))
    kor,ozel,abi,kam=t[16:20]
    for a,b,c in((kor,ozel,.09),(ozel,abi,-.08),(kor,kam,-.07),(ozel,t[2],.1),(ozel,t[13],-.1),(kor,t[4],-.08),(kor,t[11],.1),(kam,t[6],.08),(kam,t[9],-.07),(abi,t[1],-.1),(abi,t[14],.08)): roads.append((bez(a,b,c),12))
else:
    t=[(p[0],p[1]) for p in PLQ]; piers=[]; len(t)>1 and roads.append((bez(t[0],t[1],.12 if small=='a' else -.10),13))
    sx=t[0][0]+dict(a=26,b=66,t=60,h=34,k=26)[small]; jj=int((sx+HX)/ST); ii=max(i for i in range(ny) if d[i,jj]>0); sq=float(Q[ii,0]); roads.append((bez(t[0],(sx,sq-6),.05),12)); piers=[(sx,sq,46.,0.)]
rd=Image.new('L',(nx,ny)); dr=ImageDraw.Draw(rd)
for p,w in roads: dr.line([((a+HX)/ST,(b+HQ)/ST) for a,b in p],fill=255,width=max(2,round((w+22)/ST)),joint='curve')
rm=nd.gaussian_filter(np.asarray(rd).astype(f32)/255,10/ST); rm=np.clip(rm*1.3,0,1)*(1-flat); Z=Z*(1-rm)+nd.gaussian_filter(Z,34/ST)*rm
sea=-np.clip(-d,0,1e4); Z=np.where(d>0,np.maximum(Z,.4+0*Z),np.maximum(sea*.30-.4,-70)+2.2*n3*sm(0,30,-d))
Z=nd.gaussian_filter(Z,2.4/ST) if small else nd.gaussian_filter(Z,1.0)
gy,gx=np.gradient(Z,ST); slope=np.hypot(gx,gy); road_d=nd.distance_transform_edt(np.asarray(rd)<1)*ST
# ---- the painted ground
px=1.25 if not small else 2.2; PW,PH=int(2*HX*px),int(2*HQ*px)
up=lambda a:np.asarray(Image.fromarray(a.astype(f32)).resize((PW,PH),Image.BICUBIC))
def tex(n,size):
    t=np.asarray(Image.open(DK+f'/{n}.png').convert('RGB').resize((round(size*px),)*2,Image.LANCZOS)).astype(f32); t=np.vstack([np.hstack([t,t[:,::-1]]),np.hstack([t[::-1],t[::-1,::-1]])]); return np.tile(t,(PH//t.shape[0]+1,PW//t.shape[1]+1,1))[:PH,:PW]
def lay(a,b,m): m=np.clip(m,0,1)[...,None]; return a*(1-m)+b*m
def fine(s,seed): a=nd.gaussian_filter(np.random.default_rng(seed+SEED).standard_normal((PH//2,PW//2)).astype(f32),s*px/2); a/=a.std(); return np.asarray(Image.fromarray(a).resize((PW,PH),Image.BICUBIC))
T=dict(mermer=((.93,.95,.88),(168,150,104),(1.18,1.16,1.10),(150,124,92)),kahve=((.74,.88,.66),(118,122,66),(.80,.78,.72),(138,104,74)),cini=((.90,.92,.80),(160,126,80),(.98,.78,.64),(168,104,68)),guherchile=((1.22,1.10,.86),(190,164,108),(1.05,1.02,.96),(168,146,108)))[good]
f1,f2=fine(5,1),fine(14,2); sl,dU,n1U,n2U=up(slope),up(d),up(n1),up(n2); wob=f1*.5+f2*.7
g=tex('cimen',95); g=(g*.6+g.mean((0,1))*.4)*np.array(T[0],f32); g=g*(1+.05*n1U+.05*n2U+.03*f2)[...,None]
g=lay(g,np.array(T[1],f32)*(1+.05*f1)[...,None],sm(-.3,1.5,n2U*.7+n1U*.4+wob*.25)*.62)
earth=tex('toprak',80)*np.array([1.05,1.0,.94],f32); earth=earth*.45+np.array(T[3],f32)*.55*(1+.04*f1)[...,None]
bed=nd.gaussian_filter(np.random.default_rng(77+SEED).standard_normal((PH//2,PW//2)).astype(f32),(1.6*px,9*px)); bed/=bed.std(); bed=np.asarray(Image.fromarray(bed).resize((PW,PH),Image.BICUBIC))
rock=np.array([158,146,122],f32)*np.array(T[2],f32)*(1+.09*bed+.07*f1+.06*fine(2.2,9))[...,None]
if good=='cini': g=lay(g,earth*np.array([1.04,.96,.92],f32),sm(.35,1.2,up(noise(75,21))+wob*.2)*.8)
if good=='guherchile': g=lay(g,np.array([226,220,204],f32)*(1+.03*f1)[...,None],sm(.9,1.6,up(noise(70,21))*(1-np.clip(slope*0,0,1).max())+wob*.25)*.85)
a=g
# ---- fields: patches of narrow strips on gentle ground
R=np.random.default_rng(SEED+7); fld=np.zeros((ny,nx),bool); trees=[]; farms=[]; rows=[]
zat=lambda x,q:float(Z[int(np.clip(round((q+HQ)/ST),0,ny-1)),int(np.clip(round((x+HX)/ST),0,nx-1))]); at=lambda M,x,q:M[int(np.clip(round((q+HQ)/ST),0,ny-1)),int(np.clip(round((x+HX)/ST),0,nx-1))]
STRIP=dict(mermer=[('bahce',(1.1,1.1,.9)),('cimen',(1.35,1.2,.85)),('toprak',(1.05,1.,.92)),('cimen',(.85,.95,.72))],kahve=[('bahce',(.85,1.05,.75)),('bahce',(.95,1.1,.8)),('cimen',(.8,1.,.65)),('toprak',(.9,.78,.66))],cini=[('toprak',(1.2,.80,.62)),('bahce',(1.1,1.,.8)),('cimen',(1.3,1.12,.75)),('lale',(1.5,.52,.42))],guherchile=[('cimen',(1.7,1.4,.85)),('cimen',(1.55,1.32,.9)),('toprak',(1.2,1.1,.95)),('bahce',(1.2,1.1,.85))])[good]
TX={n:tex('bahce' if n=='lale' else n,46) for n in{s[0] for s in STRIP}}
want=(34 if good!='kahve' else 40) if not small else 5 if small in 'ab' else 0; tries=0; done=0
while done<want and tries<9000:
    tries+=1; x,q=R.uniform(-AX*.9,AX*.9),R.uniform(-AQ*.93,AQ*.93); w,h=R.uniform(64,150)*(1 if not small else .62),R.uniform(74,165)*(1 if not small else .62); an=math.radians(R.choice([45,45,38,52,-45])); c,s=math.cos(an),math.sin(an)
    C=[(x+i*w/2*c-j*h/2*s,q+i*w/2*s+j*h/2*c) for i,j in((-1,-1),(1,-1),(1,1),(-1,1),(0,0),(0,-1),(1,0),(0,1),(-1,0))]
    if any(at(d,*p)<34 or at(near,*p)<4 or at(slope,*p)>(.55 if good!='kahve' else .75) or at(fld,*p) or at(road_d,*p)<9 for p in C): continue
    done+=1; m=Image.new('L',(nx,ny)); ImageDraw.Draw(m).polygon([((p[0]+HX)/ST,(p[1]+HQ)/ST) for p in C[:4]],fill=1); fld|=nd.binary_dilation(np.asarray(m)>0,iterations=3)
    n=int(R.integers(3,6)); e=0.
    for i in range(n):
        e1=e+1/n*(1 if i==n-1 else R.uniform(.8,1.2)); e1=min(1,e1); P=[(x+(i_-.5)*w*c-(j-.5)*h*s,q+(i_-.5)*w*s+(j-.5)*h*c) for i_,j in((e,0),(e1,0),(e1,1),(e,1))]; e=e1
        xs=[(p[0]+HX)*px for p in P]; ys=[(p[1]+HQ)*px for p in P]; x0,x1,y0,y1=int(max(0,min(xs)-4)),int(min(PW,max(xs)+4)),int(max(0,min(ys)-4)),int(min(PH,max(ys)+4)); k=Image.new('L',(x1-x0,y1-y0)); ImageDraw.Draw(k).polygon([(p-x0,r-y0) for p,r in zip(xs,ys)],fill=255); k=nd.gaussian_filter(np.asarray(k).astype(f32)/255,1.6*px); k=np.clip((k-.5+.12*f1[y0:y1,x0:x1])*4+.42,0,1)*.88
        tn,tt=STRIP[int(R.integers(0,len(STRIP)))]; yy,xx=np.mgrid[y0:y1,x0:x1]; fur=.94+.10*np.sin(((xx/px-HX)*c+(yy/px-HQ)*s)*(1.1 if tn!='toprak' else .8)); b=TX[tn][y0:y1,x0:x1]*np.array(tt,f32)*fur[...,None]; a[y0:y1,x0:x1]=lay(a[y0:y1,x0:x1],b,k)
        if tn=='bahce' and good in('kahve','mermer') or R.random()<.18:           # bushes or olives in rows
            sp=(11,12) if good=='kahve' else (21,24)
            for jj in np.arange(8,h-6,sp[0]):
                for ii in np.arange(6,w*(e1)-w*(e1-1/n)-4,sp[1]): lx=(e1-1/n)*w+ii-w/2; ly=jj-h/2; trees.append((x+lx*c-ly*s,q+lx*s+ly*c,'cali' if good=='kahve' else 'zeytin',R.uniform(.9,1.15)))
    for p,r in((C[0],C[1]),(C[1],C[2]),(C[2],C[3]),(C[3],C[0])):                     # hedge
        L=math.hypot(r[0]-p[0],r[1]-p[1])
        for t in np.arange(0,L,R.uniform(9,16)):
            if R.random()<.55: trees.append((p[0]+(r[0]-p[0])*t/L+R.uniform(-2,2),q*0+p[1]+(r[1]-p[1])*t/L+R.uniform(-2,2),'cali',R.uniform(.6,1.3)))
    farms.append((C[5][0]*.8+C[4][0]*.2,C[5][1],float(R.integers(0,2)))) if done%(3 if not small else 2)==0 else 0
# rock on the slopes, sand on the beaches, worn earth in the clearings, the roads
clU=up(cl); a=lay(a,rock,sm(.62,1.05,sl+wob*.10)); a=lay(a,rock*.96,sm(18,4,dU+wob*4)*sm(.35,.7,clU)*(dU>-60))
sand=np.array(dict(mermer=(214,200,168),kahve=(198,178,136),cini=(206,176,136),guherchile=(218,206,178))[good],f32)*(1+.03*f1)[...,None]
a=lay(a,sand,sm(34,16,dU+wob*5)*(1-sm(.3,.6,clU))); a=np.where((dU<2)[...,None],lay(a*.8,sand*.86,np.full(dU.shape,.75)),a)
rl=Image.new('L',(PW,PH)); dr=ImageDraw.Draw(rl)
for p,w in roads: dr.line([((x+HX)*px,(q+HQ)*px) for x,q in p],fill=255,width=round(w*px),joint='curve')
r_=nd.gaussian_filter(np.asarray(rl).astype(f32)/255,2.2*px); r_=np.clip((r_-.5+.13*f1+.1*f2*0)*3+.5,0,1); a=lay(a,earth*np.array([1.16,1.12,1.04],f32),r_*.9)
if 1:
    nr=up(near); base=earth*np.array([1.14,1.10,1.02],f32); a=lay(a,base,sm(-8,-34,nr+wob*9)*(.74+.10*f2)); a=lay(a,base*.86,np.exp(-((nr+20+wob*2)/5)**2)*.35)
a=a*(1+.05*f2)[...,None]; Image.fromarray(a.clip(0,255).astype('uint8')).save(f'r/ada/{name}.png')
# ---- woods, single trees, rocks
R=np.random.default_rng(SEED+9); forest=noise(115,31)*.8+noise(45,32)*.5+(Z-60)/110; lim=dict(mermer=.55,kahve=-.05,cini=.45,guherchile=.95)[good]
mix=dict(mermer=['zeytin','zeytin','servi','cam_','cinar'],kahve=['cinar','cinar','cinar','cali','servi'],cini=['cinar','cinar','servi','zeytin'],guherchile=['cam_','cam_','cam_','zeytin'])[good]; g_=12.5 if not small else 12.
for q in np.arange(-HQ+30,HQ-30,g_):
    for x in np.arange(-HX+30,HX-30,g_):
        x1,q1=x+R.uniform(-5.5,5.5),q+R.uniform(-5.5,5.5)
        if at(d,x1,q1)<20 or at(fld,x1,q1) or at(road_d,x1,q1)<6 or at(near,x1,q1)<R.uniform(-14,10)+(26 if small else 0) or at(slope,x1,q1)>1.25: continue
        f=at(forest,x1,q1)-lim
        if R.random()<(.92 if f>.25 else .5 if f>0 else .10): trees.append((x1,q1,mix[int(R.integers(0,len(mix)))],R.uniform(.75,1.3) if f>0 else R.uniform(.5,1.1)))
        elif R.random()<.16: trees.append((x1,q1,'cali',R.uniform(.5,1.2)))
stones=[]
for _ in range(9000 if not small else 1600):
    x,q=R.uniform(-HX+20,HX-20),R.uniform(-HQ+20,HQ-20); dd=at(d,x,q); c_=at(cl,x,q)
    if (-26<dd<8 and c_>.45 and R.random()<.62) or (-8<dd<4 and R.random()<.05) or (dd>30 and at(slope,x,q)>.6 and R.random()<.22 and not at(fld,x,q)): stones.append((x,q,float(R.uniform(2,7.5)*(1 if dd<10 else .7))))
if not small:
    for p,w in roads:                                                # farmhouses by the wayside
        for i in range(4,len(p)-4,3):
            if R.random()<.42:
                s=R.choice([-1,1]); dx,dq=p[i+1][0]-p[i][0],p[i+1][1]-p[i][1]; L=math.hypot(dx,dq); x,q=p[i][0]-dq/L*s*24,p[i][1]+dx/L*s*24
                if at(near,x,q)>26 and at(d,x,q)>30 and at(slope,x,q)<.4 and not at(fld,x,q): farms.append((x,q,float(R.integers(0,2))))
F=[(x,q,o) for x,q,o in farms if at(d,x,q)>26]; trees=[t for t in trees if at(d,t[0],t[1])>8 and all((t[0]-f[0])**2+(t[1]-f[1])**2>17**2 for f in F)]
np.savez(f'r/ada/{name}.npz',Z=Z.astype(f32),d=d.astype(f32),X=X,Q=Q); json.dump(dict(trees=[(float(x),float(q),zat(x,q),k,float(s)) for x,q,k,s in trees],stones=[(x,q,zat(x,q),s) for x,q,s in stones],farms=[(float(x),float(q),zat(x,q),o) for x,q,o in F],places=PLQ,piers=piers if small else [],HX=HX,HQ=HQ),open(f'r/ada/{name}.json','w'))
print(name,'trees',len(trees),'stones',len(stones),'farms',len(F),'fields',done,'zmax',round(float(Z.max())))
