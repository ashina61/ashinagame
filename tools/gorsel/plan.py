# The upright Ottoman town: one source for data/city_layout.json and for the
# coloured plan that the image model paints over. World units, centre (0,0).
import json,math,sys
from PIL import Image,ImageDraw,ImageFilter
W,H=1200,2660
LAND={'19':(-275,-742),'12':(0,-752),'21':(275,-742),'18':(-432,-535),'10':(-145,-535),'09':(145,-535),'02':(432,-535),
 '17':(-435,-335),'16':(435,-335),'07':(-435,-135),'05':(435,-135),'15':(-435,65),'13':(435,65),
 '03':(-285,255),'06':(0,255),'11':(285,255),'20':(-150,435),'14':(150,435)}
COAST={'23':(-385,742),'24':(0,742),'04':(385,742)}
DIVAN=(0,-150); GATE=(0,-930); PIRATE=(395,985)
def curve(*p,n=10):
    q=[p[0]]+list(p)+[p[-1]]; o=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1:i+3]
        for k in range(n):
            t=k/n; o.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0,1)))
    return o+[p[-1]]
def both(*p): return [curve(*p),curve(*[(-x,y) for x,y in p])]
# Lanes run in FRONT of the plots (65-70 below their centres) and between the
# columns, never behind a building: a roof may not hide a street.
MAIN=[curve((70,-1340),(35,-1190),(-25,-1070),(0,-930),(-20,-868),(-138,-845),(-140,-720),(-100,-676),(0,-668),(2,-580),(0,-480),(0,-405)),
 curve((0,105),(0,140),(-132,170),(-143,255),(-105,322),(0,328),(2,420),(0,500),(0,610))]
RING=curve((0,-405),(-190,-385),(-287,-290),(-292,-140),(-262,10),(-140,90),(0,108),(140,90),(262,10),(292,-140),(287,-290),(190,-385),(0,-405))
LANES=[curve((-138,-845),(0,-862),(138,-845),(140,-720),(100,-676),(0,-668))]+[curve((0,140),(132,170),(143,255),(105,322),(0,328))]
for p in ([(100,-676),(275,-664),(430,-660),(610,-640)],[(288,-662),(288,-560),(290,-440),(262,-345)],[(290,-464),(432,-462),(610,-474)],[(290,-262),(435,-262),(610,-254)],
 [(284,-62),(435,-62),(610,-70)],[(140,90),(290,138),(435,136),(610,128)],[(105,322),(285,330),(430,326),(610,345)],[(0,500),(150,504),(300,470),(405,420),(425,326)]): LANES+=both(*p)
QUAY=curve((-610,618),(-300,626),(0,622),(300,626),(610,618))
WALL=curve((62,-930),(300,-918),(470,-862),(615,-770))
LOW=curve((62,560),(260,562),(450,545),(615,500))
def road(d,pts,w,c,S,T):
    q=[T(p) for p in pts]; d.line(q,fill=c,width=round(w*S),joint='curve')
    for p in q[::3]+[q[-1]]: r=w*S/2; d.ellipse((p[0]-r,p[1]-r*.8,p[0]+r,p[1]+r*.8),fill=c)
def layout(path):
    d=json.load(open(path)); r=lambda p:[round(p[0],1),round(p[1],1)]; pos={**LAND,**COAST,'01':DIVAN,'08':GATE,'22':PIRATE}
    for p in d['plots']:
        p['pos']=list(pos[p['id'][5:]]); p.pop('art_pos',None)
    d['life']['streets']=[[r(q) for q in s[::3]+[s[-1]]] for s in MAIN+[RING,QUAY]+LANES]
    d['life']['piers']=[[-195,862],[195,862],[-560,880]]; d['life']['sea_lane']=[[-720,1130],[720,1130]]
    J=lambda o:json.dumps(o,ensure_ascii=False); o=['{']
    for k,v in d.items():
        if k in('plots','ground_stages'): o.append(' %s: [\n  %s\n ],'%(J(k),',\n  '.join(map(J,v))))
        elif k=='life': o.append(' "life": {\n  %s\n },'%(',\n  '.join('%s: %s'%(J(a),('[\n   '+',\n   '.join(map(J,b))+'\n  ]') if a=='streets' else J(b)) for a,b in v.items())))
        else: o.append(' %s: %s,'%(J(k),J(v)))
    o[-1]=o[-1].rstrip(','); open(path,'w',encoding='utf8').write('\n'.join(o+['}'])+'\n')
if __name__=='__main__': layout(sys.argv[1])
