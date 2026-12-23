# Village stage: every building has a shape of its own and stands without any ground plate. -> koy.json
import json,sys
D=dict(
divan="a village council hall: a wide timber platform with three steps, an open porch of carved wooden columns, a big shallow lead-grey dome on top and a tall pole with a red banner. Two small benches in front",
palace="a small elegant garden pavilion (kiosk): octagonal, white and gold lattice windows, very wide curved blue-green eaves with a golden ball on top, a tiny round marble pool with a fountain in front",
bedesten="an open air village market with NO house: three big striped canvas awnings on poles, red-white, blue-white and yellow-white, over stalls heaped with fruit, spices, carpets and pottery",
medrese="a small village school: one white plastered room under a single large pale blue dome, a pointed arch portico on two columns, a tall stack of big books and a globe on a wooden stand in front",
ambar="a raised wooden granary on six tall thick stilts, plank walls, steep thatched straw roof, a ladder up to the door, piles of grain sacks and barrels underneath",
kisla="an army camp with NO house: two large round red and white striped military tents with pointed tops and golden finials, a rack with spears and round shields, a training dummy, a small campfire",
tersane="a small shipyard with NO house: the wooden rib skeleton of a galley under construction resting on a timber slipway, scaffolding and a wooden crane arm around it, planks and tools",
iskele="a wooden harbour pier with NO house: a sturdy timber jetty on posts running to the lower right, a tall wooden cargo crane at its start, stacked crates, barrels and amphoras, a small moored rowing boat",
surlar="",
kahvehane="an open air coffee garden with NO house: a wooden pergola fully covered with green grapevine, low round tables with cushions and stools under it, one giant shiny copper coffee pot (cezve) steaming on a stone hearth",
hamam="a small bath house: a low round whitewashed building with one big dome dotted with little round glass eyes, white steam rising from the dome, a pile of firewood, towels hanging on a line",
kervansaray="a small caravan stop: a big beige travellers' tent with colourful carpets, two resting camels with packs in front of it, a stone water trough, a palm tree",
hafiyehane="a narrow crooked dark three-storey wooden tower house of black timber with closed shutters, a single glowing violet window, a hanging lantern, a black raven on the steep dark slate roof",
korsan_kalesi="a pirate lookout built from ship wreck wood: half of a broken ship hull standing upright as a shelter, a mast with a ragged black sail and a crow's nest, a treasure chest and a cannon",
baltaci_ocagi="a woodcutters' yard with NO house: a huge pyramid of cut logs, a big tree stump with an axe stuck in it, a sawhorse with a long two-man saw, a small green lean-to of branches",
tascibasi="a stonemasons' yard with NO house: big white marble blocks, a half carved marble column, a tall wooden tripod hoist lifting a block with ropes, chisels and rubble",
kahve_degirmeni="a small windmill: a round white tower with a conical thatched roof and four big cream canvas sails, sacks of coffee beans at its foot",
cinihane="a tile workshop: a big round beehive-shaped brick kiln glowing orange inside, wooden racks full of bright blue and white and turquoise painted tiles and plates drying in the sun",
baruthane="a gunpowder store: a low bunker half buried under a green grass mound with a heavy iron-bound round door, many red powder barrels in front, a big stone mortar",
neccarhane="a carpenters' open workshed: only four posts and a green shingle roof, under it a workbench, a large wagon wheel, planks, a half finished carved door, curly wood shavings",
mimar_odasi="an architects' yard: a large wooden drawing table with a blue plan and compasses under a square cream parasol, beside it a waist-high white model of a domed mosque and wooden scaffolding",
sancakbeyi_konagi="a small provincial governor's mansion: two storeys, bright yellow painted timber, a protruding bay window, hipped dark grey roof, a green banner and a horse-tail standard on tall poles at the door",
cami="a small village mosque: white walls, one lead-grey dome with a golden crescent finial, a three-arched porch, one slim tall white minaret with a grey cone top, a small ablution fountain",
antrepo="a customs yard: a long low open-sided storage shed with an arched blue-grey canvas roof like a covered wagon, full of stacked crates, bales and amphoras, a big weighing scale in front",
tophane="a cannon foundry: a tall square red brick furnace tower with a glowing orange mouth and a smoking chimney, a long shiny bronze cannon on wheels and a stack of cannon balls in front",
nakkashane="a painters' workshop: a small wooden hut painted in bright turquoise with red floral ornaments, a large easel with a colourful miniature painting, giant paint pots in red, blue and yellow",
fisekhane="a fireworks maker's yard: a small round purple tent with golden stars, a wooden rack full of long colourful rockets with sticks, paper lanterns on a string, wooden crates",
kilerhane="a cellar: an earth-covered hill with green grass on top and a round wooden cellar door in a stone frame, huge oil jars, cheese wheels, wine-red barrels and hanging garlic in front",
haritahane="a map makers' tower: a slim round stone tower with an open top platform, a big brass telescope on it, at the foot a huge brown-blue globe in a wooden stand and rolled maps in a basket",
karaborsa="a shady black market: a low patched dark purple and black tent with a dim green lantern, half open crates with glittering goods, a covered cart with a dark cloth",
vakif_dairesi="a charity soup kitchen with NO house: two giant steaming copper cauldrons on stone fires under a wide green and white canopy, a long table with bowls and loaves of bread")
SIZE=dict(cami="",divan="")
def prompt(n): return ("A single game sprite of "+D[n]+". Ottoman empire, 16th century, humble village version, but charming and instantly recognisable by its silhouette. "
 "Hand-painted isometric mobile strategy game art, seen from above at 2:1 isometric angle, soft painterly shading, rich natural colours, warm sunlight from the upper left, crisp clean detail. "
 "Everything forms one compact group, centred, completely inside the picture with a wide empty margin on every side. There is NO ground at all: no floor, no grass, no plate, no platform base, no cast shadow, no smoke, no steam; the objects stand directly on one flat uniform solid magenta #FF00FF background. No people, no text, no letters, no frame.")
if __name__=='__main__':
    ids=sys.argv[2:] or [k for k in D if D[k]]
    json.dump([dict(out=f's/k1/{n}.png',w=512,h=512,seed=21,prompt=prompt(n)) for n in ids],open(sys.argv[1],'w'),ensure_ascii=False)
