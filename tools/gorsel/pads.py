from PIL import Image,ImageFilter
import numpy as np
from scipy import ndimage as nd
def pad(f,cx,cy,rx,ry,out):
    im=Image.open(f).convert('RGB'); a=np.asarray(im).astype(float); y,x=np.mgrid[0:a.shape[0],0:a.shape[1]]
    rng=np.random.default_rng(4); n=nd.gaussian_filter(rng.normal(size=x.shape),9); n/=n.std()
    r=np.hypot((x-cx)/rx,(y-cy)/ry)+n*.012
    m=(r<1)[...,None]; s=np.where(m,a,[255,0,255]).astype('uint8')
    c=Image.fromarray(s).crop((int(cx-rx*1.06),int(cy-ry*1.08),int(cx+rx*1.06),int(cy+ry*1.08))).resize((594,300),Image.LANCZOS)
    o=Image.new('RGB',(640,640),(255,0,255)); o.paste(c,(23,326)); o.save(out)

import glob,os,json
pad('c/avlu.png',406,285,300,178,'c/ref_pad.png'); pad('c/kumavlu.png',350,296,296,148,'c/ref_kumpad.png')
for f in ('c/ref_pad.png','c/ref_kumpad.png'): Image.open(f).resize((576,576),Image.LANCZOS).save(f)
os.makedirs('c/r4',exist_ok=True)
for f in glob.glob('c/ref/*.png'):
    if '/z_' not in f: Image.open(f).resize((400,400),Image.LANCZOS).save(f.replace('c/ref/','c/r4/'))
P=open('p.txt').read()
D={'ambar':'a timber-framed granary warehouse with a wide terracotta roof, no domes, stacked sacks and a cart',
'medrese':'a school around an open inner garden court with a pool, arcades, terracotta roofs and one lead dome over the classroom',
'kahvehane':'a coffee house with a lead dome, striped awnings, small tables with stools and a big copper coffee urn',
'palace':'a garden palace pavilion with a wide octagonal terracotta roof on slim columns, a pool and rose beds, no domes',
'hamam':'a bath house of striped pink and cream stone with two large lead domes with small glass bulls-eyes',
'kervansaray':'a two-storey caravanserai with an arcaded court, terracotta roofs, a tall gate, camels resting by the gate, no domes',
'cami':'a small mosque with one main lead dome, half domes and a single slender white minaret, a few cypresses',
'neccarhane':'an open carpenter workshop with a terracotta roof on timber posts, planks, saw horses and a log cart, no domes',
'baltaci_ocagi':'an open woodcutters shed with a terracotta roof on timber posts, stacked logs, a chopping block with an axe and a log cart, no domes',
'mimar_odasi':'an architect office with one lead dome, scaffolding, a big blank drawing board, plan scrolls and an armillary sphere',
'tascibasi':'a stonemason yard with a small terracotta roofed workshop, white marble blocks, a carved stone relief and a wooden lifting crane, no domes',
'kahve_degirmeni':'a wooden windmill with four canvas sails on a stone base with a terracotta roofed store, sacks of coffee beans, no domes',
'cinihane':'a tile workshop with one lead dome, a round brick kiln with glowing fire, racks of blue and white pottery and tiles',
'baruthane':'a gunpowder mill with terracotta roofs, a big wooden water wheel, a brick chimney and barrels, no domes',
'tophane':'a cannon foundry with terracotta roofs, a glowing furnace arch, a brick chimney and two bronze cannons in front, no domes',
'fisekhane':'an ammunition workshop with a small lead dome, a glowing forge, crates and stacks of cannonballs',
'hafiyehane':'a tall dark timber spy house with a jutting upper floor, lattice windows, a small lookout turret, terracotta roofs, ivy, no domes',
'sancakbeyi_konagi':'an elegant governor mansion with a jutting timber upper floor, terracotta roof, white columns, a small fountain, no domes',
'antrepo':'a trade depot with terracotta roofs, wide arches, crates, barrels, coiled rope and a loading crane, no domes',
'nakkashane':'a miniature painter studio with one lead dome, turquoise tile panels, an open arch with a painting desk, paint pots and shelves of books',
'kilerhane':'a raised timber larder on posts with terracotta roofs, a ladder, grain sheaves, sacks and hanging onions, no domes',
'haritahane':'a map maker house with a flat roof terrace carrying a large brass astrolabe, one small lead dome, terracotta roof, map scrolls',
'karaborsa':'a shady crooked timber house with a patched terracotta roof, dark purple awnings, crates and a hanging lantern, no domes',
'vakif_dairesi':'a charity office with a lead dome, an arcaded porch, a public water fountain in the wall and a soup kitchen cauldron',
'divan':'a grand council palace with a large central lead dome, two smaller domes, turquoise tile panels, striped awnings, a slim tower with a pointed lead roof and a fountain',
'tersane':'a shipyard with an open timber hall with a terracotta roof, a wooden ship hull under construction, planks and a crane, no domes',
'iskele':'a harbour office with terracotta roofs, a wooden crane, crates, barrels, nets and coiled rope, no domes',
'korsan_kalesi':'a small pirate fortress with a round stone watch tower with a pointed terracotta roof, a palisade, a tent and treasure chests, no domes'}
coast=('tersane','iskele')
L=("Soft hand-painted storybook style with muted natural colours, cream stone, warm terracotta tiles, blue-grey lead domes, daylight")
def prompt(n,t): return (P%t).replace(L,L.replace(' blue-grey lead domes,','') if 'no domes' in t else L).replace('with its grassy rim','with its sandy rim' if n in coast else 'with its grassy rim')
J=[dict(out=f"c/p_{n}.png",w=576,h=576,seed=5,prompt=prompt(n,t),refs=["c/ref_kumpad.png" if n in coast else "c/ref_pad.png",f"c/r4/{n}.png"]) for n,t in D.items()]
J.append(dict(out="c/p_surlar.png",w=576,h=576,seed=5,prompt="Repaint this city gate in a soft hand-painted storybook style: a crenellated cream stone gatehouse with two round towers with pointed terracotta roofs, turquoise tile panel over the arch, wooden doors, torches. Seen from a high isometric three-quarter angle, looking down on the roofs. Muted natural colours, daylight from the upper left. It stands directly on a perfectly uniform flat magenta #FF00FF background with only small bushes and grass tufts at the foot of the walls, no ground, no cast shadow. No people, no text.",refs=["c/r4/surlar.png"]))
json.dump(J,open('jg.json','w')); print(len(J))
o=Image.new('RGB',(576,576));o.paste(Image.open('c/ref_kumpad.png'));o.save('cmp2.png')
