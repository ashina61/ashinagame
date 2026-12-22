# The walled Ottoman town (0.32): one source for data/city_layout.json and for the composed ground.
# World units, centre (0,0); the picture is 1320 x 2923 units.
import json,random,sys,math
W,H=1320,2923
LAND={'19':(-425,-745),'12':(-132,-772),'21':(240,-762),'18':(-460,-545),'10':(-168,-562),'09':(168,-548),'02':(458,-560),
 '17':(-466,-346),'16':(470,-356),'07':(-472,-142),'05':(466,-152),'15':(-462,64),'13':(470,58),
 '03':(-405,268),'06':(-118,276),'11':(202,266),'20':(-160,462),'14':(158,466)}
COAST={'23':(-385,742),'24':(0,742),'04':(385,742)}
DIVAN=(0,-150); GATE=(0,-930); PIRATE=(395,985)
def curve(*p,n=10):
    q=[p[0]]+list(p)+[p[-1]]; o=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1:i+3]
        for k in range(n):
            t=k/n; o.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0,1)))
    return o+[p[-1]]
# One winding avenue from the land gate to the Divan and on to the sea gate; lanes run in FRONT of the plots.
MAIN=[curve((85,-1461),(40,-1300),(-30,-1150),(-14,-1030),(0,-930),(14,-870),(52,-780),(44,-690),(4,-590),(2,-490),(0,-405)),
 curve((0,108),(24,180),(54,262),(44,345),(6,420),(0,500),(0,590),(0,640))]
RING=curve((0,-405),(-190,-385),(-287,-290),(-292,-140),(-262,10),(-140,90),(0,108),(140,90),(262,10),(292,-140),(287,-290),(190,-385),(0,-405))
LANES=[curve(*p) for p in [
 [(44,-690),(-130,-698),(-290,-678),(-430,-672),(-588,-650)],[(44,-690),(240,-690),(390,-672),(500,-655),(588,-650)],
 [(2,-484),(-165,-490),(-312,-468),(-460,-470),(-588,-478)],[(2,-484),(168,-476),(312,-470),(458,-486),(588,-476)],
 [(-300,-676),(-316,-580),(-306,-460),(-262,-350)],[(330,-682),(312,-580),(308,-460),(262,-350)],
 [(-286,-280),(-466,-272),(-588,-280)],[(286,-280),(470,-282),(588,-276)],
 [(-284,-66),(-470,-68),(-588,-74)],[(284,-66),(466,-78),(588,-72)],
 [(-150,88),(-300,132),(-462,138),(-588,128)],[(150,88),(300,130),(470,132),(588,124)],
 [(46,338),(-118,350),(-270,344),(-405,342),(-588,328)],[(46,338),(202,340),(380,330),(588,322)],
 [(0,528),(-160,534),(-310,500),(-370,420),(-392,344)],[(0,528),(158,538),(310,505),(372,420),(390,330)],
 [(-588,-650),(-592,-300),(-590,0),(-588,328)],[(588,-650),(592,-300),(590,0),(588,322)]]]
QUAY=curve((-660,634),(-300,640),(0,638),(300,642),(660,632))
WALL_N=[curve((s*60,-930),(s*240,-934),(s*430,-902),(s*560,-842),(s*626,-760)) for s in(-1,1)]
WALL_E=[curve((s*626,-760),(s*634,-400),(s*634,0),(s*630,360),(s*612,500)) for s in(-1,1)]
WALL_S=[curve((s*612,500),(s*480,556),(s*280,582),(s*64,590)) for s in(-1,1)]
def props():
    """Where houses and street things may stand: never on a plot, a roof line or a street."""
    R=random.Random(7); pts=[]; roads=[(p,17 if r not in MAIN else 24) for r in MAIN+LANES+[RING] for p in r[::2]]
    def free(x,y,w):
        if abs(x)>606-w/2 or y>498 or y<-842+max(0,abs(x)-430)*.5: return False
        if (x/ (232+w/2))**2+((y+150)/(132+w*.3))**2<1: return False
        for c in LAND.values():
            if ((x-c[0])/(118+w*.5))**2+((y-w*.22-c[1])/(62+w*.33))**2<1: return False
        for (a,b),r in roads:
            if abs(x-a)<r+w*.42 and -r*.6-w*.42<b-y<r*.6+2: return False
        return True
    def fill(kind,w,gap,n,tries=60000):
        k=0
        for _ in range(tries):
            if k>=n: break
            x,y=R.uniform(-600,600),R.uniform(-850,500)
            if free(x,y,w) and all(math.hypot(x-a,(y-b)*1.35)>(gap+g)/2 for a,b,_,g in pts): pts.append((x,y,kind,gap)); k+=1
    fill('ev',62,74,60); fill('sus',34,46,40); fill('agac',30,36,70)
    return pts
def layout(path):
    d=json.load(open(path)); r=lambda p:[round(p[0],1),round(p[1],1)]; pos={**LAND,**COAST,'01':DIVAN,'08':GATE,'22':PIRATE}
    for p in d['plots']: p['pos']=list(pos[p['id'][5:]]); p.pop('art_pos',None)
    L=d['life']; L['streets']=[[r(q) for q in s[::3]+[s[-1]]] for s in MAIN+[RING,QUAY]+LANES]
    L['piers']=[[-195,862],[195,862],[-560,880]]; L['sea_lane']=[[-800,1190],[800,1190]]
    d['ground_scale']=round(W/1792,5); d['size']=[W,H]
    # houses come first near the Divan, then towards the walls: the town grows outwards
    P=props(); R=random.Random(3); near=lambda p:math.hypot(p[0],(p[1]+150)*.7)+R.uniform(-140,140)
    out=[]
    for kind,first,last in (('ev',2,24),('sus',2,22),('agac',1,14)):
        q=sorted([p for p in P if p[2]==kind],key=near)
        for i,p in enumerate(q): out.append([kind,round(p[0]),round(p[1]),round(first+(last-first)*i/max(1,len(q)-1)),R.randrange(100)])
    d['growth']=sorted(out,key=lambda p:p[2])
    J=lambda o:json.dumps(o,ensure_ascii=False); o=['{']
    for k,v in d.items():
        if k in('plots','ground_stages'): o.append(' %s: [\n  %s\n ],'%(J(k),',\n  '.join(map(J,v))))
        elif k=='growth': o.append(' %s: [\n  %s\n ],'%(J(k),',\n  '.join(', '.join(map(J,v[i:i+8])) for i in range(0,len(v),8))))
        elif k=='life': o.append(' "life": {\n  %s\n },'%(',\n  '.join('%s: %s'%(J(a),('[\n   '+',\n   '.join(map(J,b))+'\n  ]') if a=='streets' else J(b)) for a,b in v.items())))
        else: o.append(' %s: %s,'%(J(k),J(v)))
    o[-1]=o[-1].rstrip(','); open(path,'w',encoding='utf8').write('\n'.join(o+['}'])+'\n')
    print({k:sum(p[2]==k for p in P) for k in('ev','sus','agac')})
if __name__=='__main__': layout(sys.argv[1])
