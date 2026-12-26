# The ground of the 3D town as one flat picture (u,v): streets, yards, squares, grass, shore. -> r/zemin<n>.png
import os,sys,json,math,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from PIL import Image,ImageDraw
from scipy import ndimage as nd
import kent as C
DK=os.environ.get('DOKU','s/doku'); LO,HI,PX=-3100,3100,6400; k=PX/(HI-LO); f32=np.float32
# With CEVRE set the roads go on into the country round the town: that ground is for the outskirts of a raid (cevre.sh).
FAR=bool(os.environ.get('CEVRE')); _a,_b,_c=C.E.MAIN[0][0],C.E.QUAY[0],C.E.QUAY[-1]
FAR_N=[(_a[0]+150,_a[1]-420),(_a[0]+95,_a[1]-260),(_a[0]+30,_a[1]-100)] if FAR else []
FAR_W=[(_b[0]-620,_b[1]-120),(_b[0]-380,_b[1]-64),(_b[0]-170,_b[1]-14)] if FAR else []
FAR_E=[(_c[0]+170,_c[1]-10),(_c[0]+380,_c[1]-50),(_c[0]+620,_c[1]-130)] if FAR else []
def P(p): p=C.warp(*p); return ((p[0]-LO)*k,(p[1]-LO)*k)
def tex(n,size):
    t=np.asarray(Image.open(DK+f'/{n}.png').convert('RGB').resize((round(size*k),)*2,Image.LANCZOS)).astype(f32); h=t.shape[0]
    t=np.vstack([np.hstack([t,t[:,::-1]]),np.hstack([t[::-1],t[::-1,::-1]])]); r=PX//t.shape[0]+1; return np.tile(t,(r,r,1))[:PX,:PX]
def noise(s,seed):
    n=PX//10; a=nd.gaussian_filter(np.random.default_rng(seed).standard_normal((n,n)).astype(f32),s/10*k); a/=a.std(); return np.asarray(Image.fromarray(a).resize((PX,PX),Image.BICUBIC))
def mask(fn,soft=1.5,rough=0,seed=1):
    im=Image.new('L',(PX,PX)); fn(ImageDraw.Draw(im)); a=np.asarray(im).astype(f32)/255; a=nd.gaussian_filter(a,max(.8,soft*k))
    if rough: a=np.clip((a-.5+noise(9,seed)*rough*np.clip(a*(1-a)*8,0,1))*4+.5,0,1)      # only the edge is ragged
    return a[...,None]
def sy_gate(k): return np.ones((1,1,1),f32)
def build(n):
    J=json.load(open('r/kent.json')); g=lambda x,y:C.unwarp(*C.gnd(x,y)); LV={int(k):{int(i):l for i,l in v.items()} for k,v in J['lv'].items()}.get(n,{})
    def rect(d,r,e=0,fill=255):
        m=[i/12 for i in range(12)]; a,b,c,s=r[0]-e,r[1]-e,r[2]+e,r[3]+e; d.polygon([P((a+(c-a)*t,b)) for t in m]+[P((c,b+(s-b)*t)) for t in m]+[P((c-(c-a)*t,s)) for t in m]+[P((a,s-(s-b)*t)) for t in m],fill=fill)
    n1,n2,n3=noise(60,1),noise(170,2),noise(24,3); H=C.ST_/2; sq=lambda u,v:(u-C.P_/2,v-C.P_/2,u+C.P_/2,v+C.P_/2)
    a=tex('cimen',150); a=a*.6+a.mean((0,1))*.4; a=a*(1+.045*n2+.04*n1+.02*n3)[...,None]*np.array([.95,.92,.92],f32); dry=np.clip(noise(110,21)*.35-.2,0,.32)[...,None]; a=a*(1-dry)+np.array([150,130,84],f32)*dry
    earth=tex('toprak',110); earth=(earth*.62+earth.mean(-1,keepdims=True)*np.array([1.06,.99,.86],f32)*.38)*1.02; cob=tex('arnavut',52); flag=tex('kayrak',74); road=cob*np.array([1,.98,.93],f32)
    town=mask(lambda d:d.polygon([P(g(*p)) for p in C.OUT],fill=255),8,.12)
    inner=mask(lambda d:d.polygon([P(g(*p)) for p in C.OUT],fill=255),2)
    # settled blocks wear the grass off; the rest of the walled land is still meadow
    lived=mask(lambda d:[rect(d,c['r'],H) for c in J['cells'] if c['kb']<=n]+[rect(d,J['square'],H)],16,.3,11)
    worn=np.clip((n1*.6+n2*.4+.55)*1.4,0,.92)[...,None]*town*lived; a=a*(1-worn)+earth*worn
    OPEN_=[q for q in J['yards'] if 'open' in q]; free={q['b'] for q in OPEN_}
    fields=[c for c in J['cells'] if c['id'] not in free and c['kb']>n and not c['site'] and c['id']%5 in(0,3)]      # until then: kitchen gardens and stubble
    for q,(tx,tt,s) in enumerate((('bahce',(.95,.95,.8),90),('cimen',(1.22,1.08,.80),150),('toprak',(1.0,.95,.85),130))):
        f=mask(lambda d:[rect(d,(c['r'][0]+22,c['r'][1]+22,c['r'][2]-22,c['r'][3]-22) if c['id']%2 else (c['r'][0]+22,c['r'][1]+22,c['r'][2]-22,c['r'][3]-100)) for c in fields if c['id']%3==q],4,.10,31+q)*inner*.66; a=a*(1-f)+tex(tx,s)*np.array(tt,f32)*f
    y=mask(lambda d:[rect(d,q['r']) for q in J['yards'] if 'mosque' not in q and q['ks']<=n],5,.15,4)*np.clip(.75+n3*.4,0,1)[...,None]*.85; a=a*(1-y)+tex('cimen',150)*np.array([.85,.92,.8],f32)*y
    dirt=mask(lambda d:[rect(d,q['r']) for q in J['lanes'] if q['kp']>n>=q['kb']],6,.13,5)*inner; a=a*(1-dirt*.86)+earth*dirt*.86
    def track(d):                                                # nobody lives there yet: a footpath through the grass
        for q in J['lanes']:
            if q['kb']>n: x0,y0,x1,y1=q['r']; w,h=x1-x0,y1-y0; e=12.5; rect(d,(x0+(e if w<41 else -14),y0+(e if h<41 or w>41 else -14),x1-(e if w<41 else -14),y1-(e if h<41 or w>41 else -14)))
    m=mask(track,5,.16,12)*inner; m=m*np.clip(.62+n1*.2,.25,.8)[...,None]; a=a*(1-m)+earth*m
    ring=lambda f:(lambda d:[d.line([P(g(*p)) for p in w['p']],fill=255,width=round(110*k),joint='curve') for w in J['wall'] if f(w)])
    hold=mask(lambda d:d.polygon([P(g(*p)) for p in C.E.WALL_E[0][-1:]+C.E.WALL_S[0]+C.E.WALL_S[1][::-1]+C.E.WALL_E[1][-1:]+C.E.TOWN_S[1]+C.E.TOWN_S[0][::-1]],fill=255),6)
    m=mask(ring(lambda w:1),6,.3,6)*np.maximum(inner,hold); a=a*(1-m*.8)+earth*m*.8
    m=mask(lambda d:[d.line([P(g(*p)) for p in w],fill=255,width=round(96*k),joint='curve') for w in C.E.TOWN_S+[[(-90,776),(90,776)]]],5,.12,14); q=earth if n<2 else road; a=a*(1-m*.92)+q*m*.92      # the broad street between the houses and the harbour
    pave=mask(lambda d:[rect(d,q['r'],1) for q in J['lanes'] if q['kp']<=n],3,.12,5)*inner; a=a*(1-pave)+road*pave
    def out(d):                                                  # the road from the hills, the quay street, the sea gate
        q=[P(g(*p)) for p in FAR_N+list(C.E.MAIN[0])]; d.line(q,fill=255,width=round(46*k),joint='curve'); q=[P(g(p[0],p[1])) for p in FAR_W+list(C.E.QUAY)+FAR_E]; d.line(q,fill=255,width=round(60*k),joint='curve'); d.line([P(g(0,590+C.E.DROP-40)),P(g(0,690+C.E.DROP))],fill=255,width=round(70*k))
    o=mask(out,4,.14,6); o=o*(1-inner*(sy_gate(k)>0)); a=a*(1-o)+(earth*.6+road*.4)*o
    yard=earth*np.array([1.1,1.07,1.0],f32)
    s=mask(lambda d:[rect(d,sq(p['u'],p['v'])) for p in J['parcels'] if p['kp']>n],2.5,.07,7); a=a*(1-s)+yard*s
    s=mask(lambda d:[rect(d,J['square'])]+[rect(d,sq(p['u'],p['v'])) for p in J['parcels'] if p['kp']<=n],2.5,.05,7); a=a*(1-s)+flag*s
    m=mask(lambda d:[rect(d,q['r'],-3) for q in OPEN_ if q['ks']>n],9,.2,15)*np.clip(.8+n3*.25,.4,1)[...,None]; a=a*(1-m*.9)+yard*m*.9      # where a tower may stand: trodden ground, a floor of slabs once the town is round it
    m=mask(lambda d:[rect(d,q['r'],1) for q in OPEN_ if q['ks']<=n],2.5,.09,16); a=a*(1-m)+(flag*.45+yard*.55)*m
    m=mask(lambda d:[rect(d,q['r']) for q in J['yards'] if 'mosque' in q and q['ks']<=n],2,.05,8); a=a*(1-m)+flag*m
    # which level of the Divan brings each patch
    z=Image.new('L',(PX,PX)); d=ImageDraw.Draw(z)
    for c in J['cells']:
        if c['kb']==n and not c['site']: rect(d,c['r'],H+14,LV.get(c['id'],0))
    for q in J['lanes']:
        if q['kb']==n: rect(d,q['r'],6,LV.get(q['ib'],0))
    for q in J['yards']:
        if q['ks']==n: rect(d,q['r'],6,LV.get(q['b'],0))
    for q in J['lanes']:
        if q['kp']==n: rect(d,q['r'],7,LV.get(q['id'],0))
    for p in J['parcels']:
        if p['kp']==n: rect(d,sq(p['u'],p['v']),5,LV.get(p['id'],0))
    if not FAR: z.save(f'r/zsev{n}.png')
    # harbour: paved from the first day; its sites lie straight along the quay
    har=mask(lambda d:d.polygon([P(g(x,C.E.TOWN_S[0][-1][1]-6)) for x in range(-900,901,40)]+[P(g(x,C.E.QUAYY+6)) for x in range(955,-956,-35)],fill=255),7,.2,9)*(1-town); a=a*(1-har)+(road*.8+earth*.2)*har
    q_=C.P_/2; box=lambda p,e=0:[P(g(p['x']+i*(q_+e),p['y']+j*(q_+e)*C.K)) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]
    cs=mask(lambda d:[d.polygon(box(p),fill=255) for p in J['coast']],2,.04,7); fl=np.asarray(Image.fromarray(flag.clip(0,255).astype('uint8')).rotate(45,Image.BICUBIC,expand=False)).astype(f32); fl=np.where(fl.sum(-1,keepdims=True)<30,flag,fl); a=a*(1-cs)+fl*cs
    yy,xx=np.mgrid[0:PX:4,0:PX:4].astype(f32); u,v=xx/k+LO,yy/k+LO; sx,sy=(u-v)/C.Q2,(u+v)/C.Q2*C.K; X=np.arange(-2000,2001,5)
    co=np.interp(sx.ravel(),X,[C.E.coast(q) for q in X]).reshape(sx.shape); qu=np.interp(sx.ravel(),X,[C.E.quay(q) for q in X]).reshape(sx.shape)
    up=lambda q:np.asarray(Image.fromarray(q.astype(f32)).resize((PX,PX),Image.BILINEAR))
    dd=up(sy-co); qq=up(qu); sand=earth*.3+np.array([206,184,142],f32)*.7
    s=np.clip((dd+(1-qq)*46+n1*6)/20,0,1)[...,None]; a=a*(1-s)+sand*s; wet=np.clip((dd+10)/26,0,1)[...,None]; a=a*(1-wet*.3)
    dx,dy=sx-C.E.PIRATE[0],(sy-C.E.PIRATE[1])/C.K; an=np.arctan2(dy,dx); il=up(np.hypot(dx,dy)/(C.E.ISLE*(1+.07*np.sin(3*an+1)+.05*np.sin(7*an))))
    i1=np.clip((1.02-il)*14,0,1)[...,None]; rock=tex('moloz',60)*np.array([.78,.74,.68],f32); gr=np.clip((.86-il+n1*.05)*9,0,1)[...,None]; inner=earth*.55+tex('cimen',150)*.45; isl=rock*(1-gr)+inner*gr; a=a*(1-i1)+isl*i1
    a=a*(1+.05*n3)[...,None]; im=Image.fromarray(a.clip(0,255).astype('uint8')); im.save(f'r/zemin{n}{"_cevre" if FAR else ""}.png',compress_level=2); np.save(f'r/zemin{n}{"_cevre" if FAR else ""}_k.npy',np.asarray(im.resize((1600,1600),Image.BOX)))
if __name__=='__main__': build(int(sys.argv[1]))
