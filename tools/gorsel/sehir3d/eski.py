# The walled Ottoman town (0.32): one source for data/city_layout.json and for the composed ground.
# World units, centre (0,0). The camera stays inside W x H; the picture is a little wider (ART) so that no edge shows.
import json,random,sys,math
W,H=1800,2923
PX,PW,PH=1.25,2480,3872          # texels per unit, size of the picture
ART=(PW/PX,PH/PX)
LAND={'19':(-620,-775),'12':(-290,-800),'21':(345,-795),'02':(655,-752),'18':(-700,-550),'10':(-400,-578),'09':(-105,-578),
 '16':(380,-570),'05':(695,-532),'17':(-530,-350),'13':(525,-330),'07':(-690,-150),'15':(-480,70),'11':(505,50),
 '03':(-660,290),'06':(-330,310),'14':(240,328),'20':(570,298)}
COAST={'23':(-450,742),'24':(0,742),'04':(450,742)}
DIVAN=(0,-150); GATE=(0,-930); PIRATE=(520,1010)
GARDENS=[(-640,480,120,40),(655,478,110,40),(690,-150,105,46),(-250,505,80,26)]   # orchards and vegetable beds
def coast(x): return 772+10*math.sin(x*.012+1)+7*math.sin(x*.031)+92*(1/(1+math.exp((710-abs(x))/26)))-26*math.exp(-((abs(x)-225)/70)**2)
def curve(*p,n=10):
    q=[p[0]]+list(p)+[p[-1]]; o=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1:i+3]
        for k in range(n):
            t=k/n; o.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0,1)))
    return o+[p[-1]]
# One winding avenue from the land gate to the Divan and on to the sea gate; from it streets
# wander off to the quarters. A street always runs in FRONT of its plots.
MAIN=[curve((170,-1560),(120,-1461),(60,-1300),(-40,-1150),(-20,-1030),(0,-930),(36,-856),(112,-756),(122,-650),(62,-520),(6,-460),(0,-405)),
 curve((0,108),(38,190),(50,290),(38,385),(-12,480),(0,590),(0,640))]
RING=curve((0,-405),(-190,-388),(-290,-300),(-300,-140),(-262,10),(-150,92),(0,108),(140,90),(262,10),(292,-140),(287,-290),(190,-385),(0,-405))
LANES=[curve(*p) for p in [
 [(106,-744),(-60,-704),(-180,-712),(-290,-722),(-460,-700),(-620,-696),(-810,-650)],[(118,-730),(230,-722),(345,-716),(500,-690),(655,-674),(806,-640)],
 [(52,-506),(-105,-500),(-250,-512),(-400,-502),(-560,-480),(-700,-474),(-818,-486)],[(52,-506),(200,-486),(380,-494),(540,-470),(695,-456),(816,-470)],
 [(-296,-270),(-420,-268),(-530,-274),(-680,-292),(-822,-330)],[(288,-280),(400,-262),(525,-254),(670,-250),(824,-280)],
 [(-296,-70),(-420,-50),(-560,-62),(-690,-74),(-806,-60)],[(288,-70),(420,-88),(560,-66),(700,-72),(812,-50)],
 [(-160,90),(-300,142),(-480,146),(-620,162),(-812,140)],[(160,86),(330,132),(505,126),(660,112),(818,90)],
 [(44,350),(-100,388),(-330,386),(-500,384),(-660,366),(-812,330)],[(40,370),(130,406),(240,404),(420,392),(570,374),(812,330)],
 [(-545,-694),(-556,-590),(-575,-480)],[(505,-690),(534,-590),(540,-470)],
 [(-690,-474),(-706,-390),(-680,-292)],[(690,-456),(706,-350),(670,-250)],
 [(-400,-268),(-376,-160),(-400,-52)],[(400,-262),(384,-170),(420,-88)],
 [(-620,-68),(-640,50),(-620,160)],[(640,-68),(664,30),(650,112)],
 [(-480,146),(-500,260),(-490,384)],[(400,130),(392,260),(415,392)],
 [(-400,386),(-430,470),(-300,548),(-120,560),(0,552)],[(560,376),(520,480),(300,546),(120,560),(0,552)]]]
QUAY=curve((-1000,650),(-700,644),(-300,640),(0,638),(300,642),(700,646),(1000,652))
WALL_N=[curve((-60,-930),(-240,-952),(-520,-940),(-744,-872),(-840,-736)),curve((60,-930),(250,-944),(500,-950),(730,-880),(836,-750))]
WALL_E=[curve((-840,-736),(-852,-420),(-832,-60),(-846,240),(-788,470)),curve((836,-750),(848,-440),(852,-60),(836,250),(792,474))]
WALL_S=[curve((-788,470),(-600,566),(-300,592),(-64,596)),curve((792,474),(600,570),(290,590),(64,596))]
def west(y):  # inner face of the town wall at this height: how far out a house may stand
    q=[p for w in (WALL_N[0],WALL_E[0],WALL_S[0]) for p in w]; return min((abs(p[1]-y),abs(p[0])) for p in q if abs(p[0])>500 or y<-900 or y>560)[1]
def props():
    """Where houses and street things may stand: never on a plot, a roof line or a street.
    Houses line the streets, shoulder to shoulder with small gaps; trees and wells fill the yards behind."""
    R=random.Random(7); pts=[]; roads=[(p,17 if r not in MAIN else 24) for r in MAIN+LANES+[RING] for p in r[::2]]
    roads+=[((0,y),26) for y in [*range(-405,-265,12),*range(-30,112,12)]]          # the two streets to the Divan's door
    def free(x,y,w,garden=True):
        if y>540 or y<-868+max(0,abs(x)-560)*.75 or abs(x)>west(y-10)-26-w/2: return False
        if ((x)/(234+w/2))**2+((y+150)/(134+w*.3))**2<1: return False
        if garden and any(((x-a)/(rx+w*.4))**2+((y-b)/(ry+w*.3))**2<1 for a,b,rx,ry in GARDENS): return False
        for c in LAND.values():
            if ((x-c[0])/(116+w*.5))**2+((y-w*.22-c[1])/(60+w*.33))**2<1: return False
        for (a,b),r in roads:
            if abs(x-a)<r+w*.42 and -r*.6-w*.42<b-y<r*.6+2: return False
        return True
    def put(kind,x,y,w,gap,sq=1.35):
        if free(x,y,w) and all(math.hypot(x-a,(y-b)*sq)>(gap+g)/2 for a,b,_,g in pts): pts.append((x,y,kind,gap)); return True
    for r in LANES+[RING]+MAIN:
        side=r[::2]
        for (x,y) in side:
            for up in (-22,62): put('ev',x+R.uniform(-4,4),y+up+R.uniform(-3,5),78,84,1.25)
    def fill(kind,w,gap,n,tries=40000):
        k=0
        for _ in range(tries):
            if k>=n: break
            if put(kind,R.uniform(-830,830),R.uniform(-860,545),w,gap): k+=1
    fill('sus',36,64,40); fill('agac',34,42,110)
    return pts
def layout(path):
    d=json.load(open(path)); r=lambda p:[round(p[0],1),round(p[1],1)]; pos={**LAND,**COAST,'01':DIVAN,'08':GATE,'22':PIRATE}
    for p in d['plots']: p['pos']=list(pos[p['id'][5:]]); p.pop('art_pos',None)
    L=d['life']; L['streets']=[[r(q) for q in s[::3]+[s[-1]]] for s in MAIN+[RING,[p for p in QUAY if abs(p[0])<880]]+LANES]
    L['piers']=[[-225,862],[225,862],[-650,900]]; L['towers']=[r(p) for q in WALL_N+WALL_E+WALL_S for p in q[10::20]]; L['sea_lane']=[[-1050,1190],[1050,1190]]
    d.pop('ground_scale',None); d['size']=[round(v,1) for v in ART]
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

# ---- 0.34: the town is wider than the screen; the same outline, stretched
if __name__!='__main__':
    def _t(p): return (p[0]*1.34,(p[1]+150)*1.24-150)
    WALL_N,WALL_E,WALL_S=[[[_t(p) for p in w] for w in q] for q in(WALL_N,WALL_E,WALL_S)]
    MAIN=[[_t(p) for p in MAIN[0]]]; MAIN[0]=[(p[0],p[1]) for p in MAIN[0]]
    DROP=_t((0,596))[1]-596; SEA_ROAD=824
    _c=coast; coast=lambda x:_c(x/1.34)+DROP
    QUAY=[(p[0]*1.45,p[1]+DROP) for p in QUAY]; COAST={k:(x*1.34,y+DROP) for k,(x,y) in COAST.items()}; GATE=_t(GATE); PIRATE=(PIRATE[0]*1.25,PIRATE[1]+DROP)
    W,H=2560,3280; ART=(2760,3408); PX=1.2
    # harbour: a straight stone quay 82 below the harbour sites, beaches on both sides
    QUAYY=742+DROP+66; HARB=960
    def quay(x): return 1/(1+math.exp((abs(x)-HARB)/9))
    def coast(x): q=quay(x); return QUAYY*q+(1-q)*(QUAYY+64+12*math.sin(x*.012+1)+8*math.sin(x*.031))
    # The wall comes down to the water on both sides, so that the harbour lies inside it (0.57); TOWN_S is where the houses end.
    TOWN_S=WALL_S; WALL_S=[curve(*[(s*x,y) for x,y in((abs(WALL_E[i][-1][0]),WALL_E[i][-1][1]),(1084,716),(1094,SEA_ROAD),(1096,925),(1090,1024))],n=5) for i,s in((0,-1),(1,1))]
    PIRATE=(610,1300); ISLE=145; ART=(2760,3120); PX=1.31; TOP,BOTTOM=-1430,1500
    def isle(x,y,K=.58):
        """Below 1 on the corsairs' island."""
        dx,dy=x-PIRATE[0],(y-PIRATE[1])/K; a=math.atan2(dy,dx); return math.hypot(dx,dy)/(ISLE*(1+.07*math.sin(3*a+1)+.05*math.sin(7*a)))
