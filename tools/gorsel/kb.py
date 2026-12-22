# Three looks of every building: humble (1), the present one (6), grand (13).
import json
Y="The oval stone courtyard of the reference picture, kept at exactly the same place, size and angle, now with worn uneven stones and patches of earth and grass. In the middle of it stands only "
E=" It is the poor first stage of a building in a mobile strategy game: a single low hut-like structure with one simple terracotta roof, rough stone walls and plain timber, much of the yard left empty around it. Same high isometric three-quarter angle as the courtyard, looking down on the roof. Soft hand-painted storybook style, natural colours, daylight from the upper left. The background stays perfectly uniform flat magenta. No people, no text."
L=dict(divan="a modest timber council house with a small porch, one little lead dome in the middle of its roof, a plain door and one crescent flag on a pole.",
medrese="a tiny one-room school with one small lead dome, a wooden bench, an open book on a reading stand.",
kisla="a small wooden guard barracks with a canvas tent beside it, a weapon rack with sabres and a red pennant.",
ambar="a small wooden barn with double doors, three grain sacks and a barrel.",
kahvehane="a small coffee hut with one striped awning, a low table with two stools and a copper coffee pot on a brazier.",
palace="a simple open timber garden pavilion on four posts, a small round pond and one rose bush.",
hamam="a small stone bath hut with one little lead dome, a smoking chimney, a stack of firewood and a water basin.",
kervansaray="a small roadside inn with a wide arched gate, a hay pile, a water trough and one resting camel.",
cami="a tiny village mosque with one small lead dome and one short slim white minaret.",
neccarhane="a small open carpenter lean-to on timber posts, one saw horse with a plank and a few boards.",
baltaci_ocagi="a small woodcutter lean-to on timber posts, one stack of logs and a chopping block with an axe.",
mimar_odasi="a small timber hut with a drawing table under a canvas awning, plan scrolls and a measuring tripod.",
tascibasi="a small stonemason shed, two white marble blocks and a hammer and chisel.",
kahve_degirmeni="a small round stone mill hut with little canvas sails and two sacks of coffee beans.",
cinihane="a small pottery hut with one round brick kiln and a wooden rack with a few blue and white bowls.",
baruthane="a small stone powder hut with a wooden hand mill and three barrels with iron hoops.",
tophane="a small open smithy with a glowing forge, a brick chimney and one small bronze cannon.",
fisekhane="a small stone workshop with a glowing forge, one crate and a small pile of cannonballs.",
hafiyehane="a small dark timber house with shuttered windows, ivy and one lantern by the door.",
sancakbeyi_konagi="a modest timber town house with a small jutting upper floor and lattice windows, a little garden bed.",
antrepo="a small open storage shed with crates, two barrels and a coil of rope.",
nakkashane="a small timber studio with a painting desk under an awning and paint pots.",
kilerhane="a small timber larder raised on short posts with a ladder and two sacks.",
haritahane="a small stone hut with a map table outside, map scrolls and a brass globe on a stand.",
karaborsa="a crooked patched timber shack with a dark purple cloth awning, two crates and a hanging lantern.",
vakif_dairesi="a small stone charity house with a water fountain in its wall and one soup cauldron over a fire.",
korsan_kalesi="a pirate hideout: a wooden lookout post with a tattered black flag, a tent of old sailcloth and one treasure chest.")
D=eval('dict('+'**{'+open('pads.py').read().split('D={',1)[1].split("}\ncoast")[0]+'})'); D['kisla']='a barracks with arcaded wings around a gate tower and red banners'; D['bedesten']='a covered bazaar with many small domes and striped market awnings'
L['bedesten']="a small open market stall row with two striped awnings, baskets of cloth and spices."
ST=" Seen from the same high isometric three-quarter angle, looking down on the roofs. Soft hand-painted storybook style, muted natural colours, daylight from the upper left, soft shadow only on the yard to the lower right. The background stays perfectly uniform flat magenta. No people, no text."
def high(n): return "Redraw this building as its richest and grandest last stage: %s, now a big magnificent complex with an extra storey, added side wings, larger ornate roofs, turquoise tile panels, gilded finials, red silk banners and flowering gardens. It fills the whole oval yard but nothing reaches outside the oval. Keep the oval yard at exactly the same place and size, paved with polished marble."%D[n]+ST
low=lambda n:dict(out=f"s/{n}_1.png",w=512,h=512,seed=5,prompt=Y+L[n]+E,refs=["c/avlu.png"])
grand=lambda n:dict(out=f"s/{n}_13.png",w=512,h=512,seed=5,prompt=high(n),refs=[f"c/p_{n}.png"])
Q=" Seen from the same high isometric three-quarter angle, looking down. Soft hand-painted storybook game style, natural colours, daylight from the upper left. The background stays perfectly uniform flat magenta. No water, no people, no text."
T=[dict(out=f"s/tersane_{l}.png",w=512,h=512,seed=5,refs=["c/p_tersane.png"],prompt=t+" At the front a long sloping wooden slipway on piles runs straight down and forward out of the yard, far beyond the stone edge, and the ship's hull rests on it, bow pointing at the viewer."+Q) for l,t in {1:"Redraw as a humble small boat yard: one open timber shed with a terracotta roof on a stone quay, a small unfinished rowing boat hull.",6:"Redraw this shipyard on a stone quay with vertical stone quay walls: open timber hall with a terracotta roof, a wooden ship hull under construction, planks and a crane.",13:"Redraw this as a grand imperial shipyard on a stone quay with vertical stone quay walls: two big stone halls with terracotta roofs and lead domes, red crescent banners, cranes, a large galleon hull with gilded trim."}.items()]
I=[dict(out=f"s/iskele_{l}.png",w=512,h=512,seed=5,refs=["c/p_iskele.png"],prompt=t+" At the front a long wooden jetty on tall piles runs straight down and forward out of the yard, far beyond the stone edge, with bollards and lanterns."+Q) for l,t in {1:"Redraw as a humble small landing stage: one small timber fisherman hut with a terracotta roof on a stone quay, nets, two barrels.",6:"Redraw this harbour office on a stone quay with vertical stone quay walls: terracotta roofs, wooden crane, crates, barrels and coiled rope.",13:"Redraw this as a grand customs harbour on a stone quay with vertical stone quay walls: a two-storey stone customs house with a lead dome and turquoise tiles, a slim lighthouse tower, two cranes, rich cargo, red crescent banners."}.items()]
W=[dict(out=f"s/surlar_{l}.png",w=512,h=512,seed=5,refs=["c/p_surlar.png"],prompt=t+Q) for l,t in {1:"Redraw this city gate as a humble first stage: a low wooden palisade gate of sharpened logs with two small timber watch posts and a plain wooden door, exactly the same place and angle.",13:"Redraw this city gate as its grandest stage: taller double towers with pointed lead roofs, gilded finials, carved marble arch with turquoise tiles, big red crescent banners, exactly the same place and angle."}.items()]
if __name__=='__main__':
    F=['divan','kisla','medrese']; R=[n for n in L if n not in F]
    A=[low(n) for n in R]+T+I+W+[grand('kisla'),grand('medrese')]+[grand(n) for n in R]
    json.dump(A,open('kall.json','w')); print(len(A))
