# Puts the 3D town into the game: city_layout.json, the pictures of the ground and the buildings.
# v/bin/python v40/oyuna.py plan|zemin|bina <game folder>
import sys,os,json,math,numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from PIL import Image; from scipy import ndimage as nd; from scipy.optimize import linear_sum_assignment
import kent as C; what,G=sys.argv[1],sys.argv[2]; J=json.load(open('r/kent.json')); LV={int(k):{int(i):l for i,l in v.items()} for k,v in J['lv'].items()}
S=lambda u,v:C.scr(*C.warp(u,v))
def patrols():
    """Where the janissaries walk: [from level, feet..] on the finished wall, between the towers; a single point is a sentry on a tower."""
    o=[]
    for c in J['wall']:
        p=[(x*.995,y*.995-54*.8146) for x,y in c['p']]; lv=LV[c['kb']][c['id']]; D_=[0]
        for a,b in zip(p,p[1:]): D_.append(D_[-1]+math.dist(a,b))
        def at(d):
            k=max(i for i in range(len(p)) if D_[i]<=d+1e-6); k=min(k,len(p)-2); f=(d-D_[k])/(D_[k+1]-D_[k]); return [round(p[k][e]+(p[k+1][e]-p[k][e])*f,1) for e in(0,1)]
        for a,b in((36,D_[-1]/2-24),(D_[-1]/2+24,D_[-1]-36)):
            if b-a>40: o.append([lv,*[at(a+(b-a)*i/4) for i in range(5)]])
    return o
def plan():
    path=G+'/data/city_layout.json'; d=json.load(open(path)); r=lambda q:[round(q[0],1),round(q[1],1)]
    old=[q for q in d['plots'] if q['kind']=='land' and q['id']!='slot_01']; A=np.array([q['pos'] for q in old],float); A=np.c_[A[:,0]*1.02,(A[:,1]+150)*1.02-150] if abs(A[:,0]).max()<700 else A; Bp=np.array([(q['x'],q['y']) for q in J['parcels']],float)
    i,j=linear_sum_assignment(((A[:,None]-Bp[None])**2).sum(-1)); pos={old[a]['id']:[int(Bp[b][0]),int(Bp[b][1])] for a,b in zip(i,j)}
    co=sorted((q['x'],q['y']) for q in J['coast']); pos.update(slot_01=J['divan'],slot_08=[0,round(C.E.GATE[1])],slot_22=list(C.E.PIRATE),slot_23=list(co[0]),slot_24=list(co[1]),slot_04=list(co[2]))
    for q in d['plots']: q['pos']=pos[q['id']]
    d['version']=6; d['ground']='res://assets/map/city_ground_1.webp'; d['ground_stages']=[{"level":l,"art":f"res://assets/map/city_ground_{n+1}.webp"} for n,l in enumerate((1,5,9,13,17,21))]; d['size']=[C.E.ART[0],C.E.ART[1]]; d['ground_size']=[round(C.E.ART[0]*C.E.PX),round(C.E.ART[1]*C.E.PX)]
    # where people walk: along the lanes, close to the house fronts behind them, where no roof hides their feet
    D=J['square']; st=[]; o=13
    for i in C.RANGE:
        x=C.at(i)-C.ST_/2-o
        for q in(0,1):
            run=[]
            for t in np.arange(-2600,2600,41.):
                u,v=(x,t) if q else (t,x); s=S(u,v); inD=D[0]-30<u<D[2]+30 and D[1]-30<v<D[3]+30
                if C.depth(*s)>70 and not inD: run.append(r(s))
                else:
                    if len(run)>7: st.append(run)
                    run=[]
            if len(run)>7: st.append(run)
    q=C.E.QUAYY; w=[r(S(*p)) for p in((D[0]+30,D[3]-40),(D[2]-40,D[3]-40),(D[2]-40,D[1]+30))]; st+=[w,[[-900,848],[-450,850],[0,848],[450,850],[900,848]],[[-930,q-9],[-440,q-9],[-150,q-9]],[[150,q-9],[440,q-9],[930,q-9]],[r(p) for p in C.E.MAIN[0] if p[1]<C.E.GATE[1]-20][::3],[[0,700],[0,790],[-30,845]]]
    T=[]; 
    for c in J['wall']:
        p=c['p'][0]
        if abs(p[0])>90 or p[1]>0: T.append([p[0],round(p[1]-66,1),min(c['kb'],5)])
    d['life']=dict(streets=st,piers=[[-430,q+44],[430,q+44],[735,q+52]],sea_lane=[[-1420,1440],[1420,1440]],towers=T,patrols=patrols())
    g=[]
    for h in J['houses']:
        if C.under_wall(h['u'],h['v']): continue
        x,y=S(h['u'],h['v']); g.append(["ev",round(x),round(y),LV[h['ks']][h['b']] if h['ks'] else 1])
    for y_ in J['yards']:
        a,b,c,e=y_['r']; x,y=S((a+c)/2,(b+e)/2); g.append(["mescit" if 'mosque' in y_ else "bahce",round(x),round(y),LV[y_['ks']][y_['b']]])
    for h in J['harbour']: g.append(["dukkan",h['x'],h['y'],LV[h['ks']][h['id']]])
    g.sort(key=lambda q:q[3]); d['growth']=g; K=lambda o:json.dumps(o,ensure_ascii=False); o=['{']; ks=list(d)
    for n,k in enumerate(ks):
        v=d[k]; e=',' if n<len(ks)-1 else ''
        if k=='growth': o.append(' %s: [\n  %s\n ]%s'%(K(k),',\n  '.join(', '.join(map(K,v[i:i+8])) for i in range(0,len(v),8)),e))
        elif k in('plots','ground_stages'): o.append(' %s: [\n  %s\n ]%s'%(K(k),',\n  '.join(map(K,v)),e))
        elif k=='life': o.append(' "life": {\n  %s\n }%s'%(',\n  '.join('%s: %s'%(K(a),('[\n   '+',\n   '.join(map(K,b))+'\n  ]') if a=='streets' else K(b)) for a,b in v.items()),e))
        else: o.append(' %s: %s%s'%(K(k),K(v),e))
    open(path,'w').write('\n'.join(o)+'\n}\n'); print('streets',len(st),'growth',len(g),{q['id']:q['pos'] for q in d['plots']})
PX=C.E.PX; X0,Y0=-C.E.ART[0]/2,-C.E.ART[1]/2; Wt,Ht=round(C.E.ART[0]*PX),round(C.E.ART[1]*PX)
STR=[('ust',-1560,-1230),('1',-1270,-420),('2',-440,330),('3',310,1070),('deniz',1050,1560)]
def whole(kind,n):
    """The strips of one moment as one picture; neighbours melt into each other over their overlap."""
    out=np.zeros((Ht,Wt,3),np.float32)
    for name,a,b in STR:
        f=f'r/son/{name}.png' if name in('ust','deniz') else f'r/sursuz/{kind}{n}{name}.png'
        if kind=='sev' and name in('ust','deniz'): continue
        im=np.asarray(Image.open(f).convert('RGB')).astype(np.float32); y=round((a-Y0)*PX); h=min(im.shape[0],Ht-y); im=im[:h,:Wt]
        if im.shape[1]<Wt: im=np.pad(im,((0,0),(0,Wt-im.shape[1]),(0,0)),'edge')
        if kind=='sev' or y==0: out[y:y+h]=im; continue
        k=round(20*PX)-2; w=np.clip(np.arange(h)/k,0,1)[:,None,None]; out[y:y+h]=out[y:y+h]*(1-w)+im*w
    return out
def touched(n):
    """Where the plan changes at this moment; everything else keeps its old look, down to the leaves of the trees."""
    from PIL import ImageDraw
    im=Image.new('L',(Wt//4,Ht//4)); d=ImageDraw.Draw(im); g=lambda x,y:((x-X0)*PX/4,(y-Y0)*PX/4)
    def rect(r,e=0): d.polygon([g(*S(*p)) for p in((r[0]-e,r[1]-e),(r[2]+e,r[1]-e),(r[2]+e,r[3]+e),(r[0]-e,r[3]+e))],fill=255)
    [rect(c['r'],24) for c in J['cells'] if c['kb']==n]; [rect(q['r'],8) for q in J['lanes'] if n in(q['kb'],q['kp'])]; [rect(q['r'],8) for q in J['yards'] if q['ks']==n]
    a=C.P_/2+12; [rect((p['u']-a,p['v']-a,p['u']+a,p['v']+a)) for p in J['parcels'] if p['kp']==n]; d.rectangle([*g(-1180,790),*g(1180,1070)],fill=255)
    a=np.asarray(im)>0; up=a.copy()
    for s in range(4,18,4): up[:-s]|=a[s:]                       # a tree that goes stood taller than its block
    return np.asarray(Image.fromarray(up).resize((Wt,Ht)))
def ground():
    old=whole('dolu',0); save=lambda a,n:Image.fromarray(a.clip(0,255).astype('uint8')).save(f'{G}/assets/map/city_ground_{n}.webp',quality=88,method=5); save(old,0)
    for n in range(1,7):
        new=whole('dolu',n); lv=np.rint(whole('sev',n)[...,0]).astype(np.uint8); a,b=C.SPAN[n]; diff=np.abs(nd.uniform_filter(new,(3,3,1))-nd.uniform_filter(old,(3,3,1))).max(-1)
        lv[(lv>24)]=0; own=np.where((lv>=a)&(lv<=b),lv,0); need=(nd.gaussian_filter((diff>8).astype(np.float32),4)>.3)&(own==0); dark=(new.sum(-1)-old.sum(-1))<-40     # shadows belong to what throws them: look back towards the sun
        got=np.zeros_like(own); T_=touched(n)
        for s in range(3,170,5):
            dx,dy=round(s*.94),round(s*.30); sh=np.zeros_like(own); sh[:Ht-dy,dx:]=own[dy:,:Wt-dx]; m=need&(got==0)&(sh>0); got[m]=sh[m]
        i=nd.distance_transform_edt(own==0,return_distances=True,return_indices=True); far,near=i[0],own[i[1][0],i[1][1]]; res=np.where(own>0,own,np.where(need&(got>0),got,np.where(need&(far<60)&T_,near,np.where(need&T_,a,0))))
        sm=np.zeros(res.shape,np.uint8); best=np.full(res.shape,.0,np.float32)
        for q in [0]+list(range(a,b+1)): s_=nd.gaussian_filter((res==q).astype(np.float32),3); m=s_>best; best[m]=s_[m]; sm[m]=q
        res=np.where(own>0,own,sm); w=nd.gaussian_filter((res>0).astype(np.float32),1.2)[...,None]; new=old*(1-w)+new*w
        res_=res; res=res[::2,::2]; Image.fromarray(res.astype('uint8')).save(f'{G}/assets/map/city_reveal_{n}.png',optimize=True); save(new,n); print(n,'levels',{int(l):int((res==l).sum()) for l in np.unique(res)},'left as it was',int((need&(res_==0)).sum())); old=new
def building(job):
    src,dst=job; a=np.asarray(Image.open(src).convert('RGBA')).astype(np.float32); h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; e=np.minimum(np.minimum(x,w-1-x),np.minimum(y,h-1-y))/(w*.07)
    sh=a[...,3]<200; a[...,3]=np.where(sh,a[...,3]*np.clip(e,0,1),a[...,3]); a[...,3]=np.where(a[...,3]<6,0,a[...,3]); a[a[...,3]==0]=0        # a long shadow fades before the edge of its picture
    Image.fromarray(a.clip(0,255).astype('uint8')).save(dst,optimize=True); return round(float(np.where((a[...,3]>200).any(1))[0].min())/h,3)
def buildings():
    from multiprocessing import Pool
    os.makedirs(G+'/assets/buildings/liman',exist_ok=True); jobs=[]
    for src,dst in(('tek10','{}_lvl{}'),('lim10','liman/{}_lvl{}')):
        for look,l in enumerate((1,2,4,6,8,10,12,14,17,20),1):          # the ten looks and the level each begins at
            d=f'r/{src}/{look}'; jobs+=[(d+'/'+f,f'{G}/assets/buildings/'+dst.format(f[:-4],l)+'.png') for f in (sorted(os.listdir(d)) if os.path.isdir(d) else ()) if f.endswith('.png')]
    with Pool(4) as p: tops=p.map(building,jobs)
    json.dump({d.split('assets/buildings/')[1][:-4]:t for (_,d),t in zip(jobs,tops)},open(G+'/data/roofs.json','w'),separators=(',',':'))      # where each roof begins, from the top of its picture
    print(len(jobs),'pictures')
dict(plan=plan,zemin=ground,bina=buildings)[what]()
