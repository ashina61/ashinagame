import numpy as np
from PIL import Image
from scipy import ndimage as nd
a=np.asarray(Image.open('c/zemin1.png').convert('RGB')).astype(float)/255
H,W=a.shape[:2]
d=nd.percentile_filter(a.min(2)[::4,::4],3,size=30); d=nd.gaussian_filter(d,22); d=nd.zoom(d,(H/d.shape[0],W/d.shape[1]),order=1)[:H,:W]
floor=.06; v=np.clip(d-floor,0,.4)[...,None]*.85
o=(a-v)/(1-v*1.15)
l=o.mean(2,keepdims=True); o=l+(o-l)*1.22
o=np.clip(o,0,1); o=o+.10*np.sin((o-.5)*np.pi*2)/np.pi*-1*-1*0+ .08*(o-.5)*(1-abs(2*o-1))
Image.fromarray((np.clip(o,0,1)*255).astype('uint8')).save('c/zbase.png')
b=Image.open('c/zbase.png').resize((2720,1536),Image.LANCZOS); b.save('c/zbase2.png')
import json
g="Sharpen this piece of a mobile strategy game background into crisp high resolution. Keep every road, lawn, tree, rock, bridge, pier, shore and colour exactly where it is. Add fine hand-painted detail: grass texture with a few tiny flowers, neat paving stones on the roads, leaves on the trees, clean cliff rocks, small ripples in the water. Clear even daylight, no haze, no sun rays, no buildings, no people, no text."
J=[]
for y in (0,640):
    for x in (0,848,1696):
        b.crop((x,y,x+1024,y+896)).save(f'c/ref/z_{x}_{y}.png'); J.append(dict(out=f'c/z_{x}_{y}.png',w=1024,h=896,seed=5,prompt=g,refs=[f'c/ref/z_{x}_{y}.png']))
import glob,os
p="Redraw this same building as a sharp, high-resolution mobile strategy game asset: exactly the same design, props, colours and terracotta red roofs, seen from the same angle, crisp clean details, richly painted, clear even daylight. The background stays one perfectly uniform flat magenta #FF00FF colour with no gradient, no glow and no cast shadow. No text, no people."
B=[dict(out='c/'+os.path.basename(f),w=576,h=576,seed=5,prompt=p,refs=[f]) for f in sorted(glob.glob('c/ref/*.png')) if '/z_' not in f]
json.dump(J[:1]+B+J[1:],open('jb.json','w')); print(len(J),len(B))
