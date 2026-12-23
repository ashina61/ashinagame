# trial tile: present ground + growth sprites, for repainting as one picture
import json,numpy as np; from PIL import Image
R='/home/user/ashinagame/'; d=json.load(open(R+'data/city_layout.json')); S=1792/1320
g=Image.open(R+'assets/map/city_ground_2.webp').convert('RGBA'); H=Image.open(R+'assets/map/halk/evler.webp').convert('RGBA'); T=Image.open(R+'assets/map/halk/susler.webp').convert('RGBA')
TR=[[8,56],[6,44],[8,62],[10,40],[7,50],[9,50]]; Y=[[0,34],[1,44],[2,40]]
for k,x,y,l,o in d['growth']:
    if l>9: continue
    if k=='ev': c=(176,168); p=6+o%6; n=6; w=92; A=H
    elif k=='agac': c=(144,150); p,w=TR[o%6]; n=7; A=T
    else: c=(144,150); p,w=Y[o%3]; n=7; A=T
    s=A.crop((p%n*c[0],p//n*c[1],p%n*c[0]+c[0],p//n*c[1]+c[1])); f=w*S/c[0]; s=s.resize((round(c[0]*f),round(c[1]*f)),Image.LANCZOS)
    g.alpha_composite(s,(round((x+660)*S-s.width/2),round((y+1461.5)*S-s.height+8*f)))
g=g.convert('RGB'); g.crop((560,1300,1264,2004)).save('c/t/dene.png')
json.dump([dict(out='s/dene.png',w=704,h=704,seed=4,refs=['c/t/dene.png'],prompt="Repaint this scene as one finished, cohesive hand-painted background of an isometric mobile city building game. Keep the exact layout: every house, tree, well, market stall, cobbled street and lawn stays in exactly the same place and size, and the large empty oval of bare earth stays empty. Everything is painted by the same hand with the same soft brush: the houses, trees and wells sit naturally in the grass with soft contact shadows, tufts of grass and flowers growing against their walls, little trodden paths to the doors, no hard cut-out edges. Crisp painterly detail, natural colours, warm soft daylight from the upper left. No people, no text.")],open('dene.json','w'))
