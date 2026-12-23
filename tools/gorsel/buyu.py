# Levels 6 and 13 grow out of the first picture: the same place, larger and richer, always Ottoman.
# -> jobs   python buyu.py <6|13> out.json [ids]
import json,sys
G=dict(
divan=("two storeys, four small domes at the corners, a marble stair, a small square justice tower with a lead cone","one huge dome over four half domes, a tall justice tower with a golden finial, long arcades on both sides, gilded gate, marble fountain"),
palace=("a second pavilion joined to it, a longer pool, gilded eaves","three joined tiled pavilions with golden domes, wide gilded eaves, a long pool with fountains and tulips"),
bedesten=("eight lead domes, awnings on every side, more shops","fifteen lead domes in rows, a tall carved gate, two rows of shops, hanging lamps and carpets"),
medrese=("a large domed classroom at the back, more cells, a bigger telescope","a grand double courtyard, one tall main dome, two rows of small domes, an enormous brass telescope on the main dome"),
ambar=("two floors, five roofs, a high wooden hoist, more sacks","a vast stone granary with seven steep roofs, two tall hoists, mountains of sacks and wheat"),
kisla=("a third wing, a domed gate, more spears, a drum, a bigger golden shield with crossed sabres","a mighty crimson and cream barracks with an enormous golden shield and crossed sabres round a parade court, domed gate tower, rows of cauldrons, war drums, horse-tail standards, cannons"),
tersane=("five arches, a bigger galley, a tall crane","eight arches under long roofs, a great war galley with red sails on the slipway, two tall cranes, cannons"),
iskele=("a longer pier with stone feet, a bigger domed customs house, two cranes, a sail boat","a marble quay pier with a large domed customs house, a stone lighthouse, cranes, heaps of goods, a merchant sailing ship"),
kahvehane=("two storeys with bay windows, a vine terrace, coloured lanterns, a bigger cezve","a splendid two-storey coffee house with a lead dome, balconies all round, a small fountain, many lanterns, an enormous shining cezve in front"),
hamam=("two large and six small glass-eyed domes, a tiled portal, a furnace chimney","an imperial double bath with two huge and ten small glass-eyed white domes, turquoise tile bands, gilded portal, marble pool"),
kervansaray=("higher walls, domed corner rooms, a taller carved portal, more camels","a vast fortress inn with two courtyards, a towering carved portal, many small domes, a little mosque in the middle, a whole caravan of camels"),
hafiyehane=("a fourth storey, a side wing with bay windows, a bigger brass spyglass on the roof","a huge dark walnut mansion with three wings, many latticed bay windows with violet light, a watch kiosk on the roof with a big brass spyglass"),
korsan_kalesi=("a second round tower, more cannons, a small jetty","a fearsome sea fortress of weathered stone with three round bastions, a tall black-sailed mast, many cannons, black sails, heaps of gold"),
baltaci_ocagi=("a second hall, a taller log pyramid, a bigger axe","a great timber guild with three tiled halls, a water wheel saw, mountains of logs and planks, a giant axe"),
tascibasi=("a finished marble portal, more columns, a taller hoist","an imperial marble works with a domed hall, a richly carved gigantic portal, rows of finished columns, a treadwheel crane, a carved fountain"),
kahve_degirmeni=("a bigger wheel, a second floor, a larger brass grinder","a large domed stone mill with two big water wheels, an enormous engraved brass coffee grinder, heaps of coffee sacks"),
cinihane=("three kilns, a bigger tiled hall with two domes, two giant vases","a masterpiece hall covered with blue and turquoise tiles, a tall tiled dome, five glowing kilns, giant painted vases"),
baruthane=("a second round tower, a thicker wall, more red barrels","a powder fortress of cream stone with three thick round domed towers, an enormous red powder keg on top, strong walls, iron gate, long rows of bright red barrels"),
neccarhane=("a second hall, a half-built carriage, a larger carved door","a carved walnut guild hall with a lead dome, inlaid mother-of-pearl gates, a finished royal carriage, giant wheels"),
mimar_odasi=("a bigger domed studio, a taller mosque model, larger compasses","a grand domed academy of architecture, a white mosque model as high as the house, giant brass compasses, blue plans, marble columns"),
sancakbeyi_konagi=("a second wing with bay windows, a double stair, more standards","a magnificent yellow governor's palace with three bay-windowed wings, gilded finials, garden fountain, green banners"),
cami=("a larger dome with half domes, two minarets, a longer porch","an imperial mosque with one huge lead dome over cascading half domes, four tall slender minarets, a courtyard with small domes"),
antrepo=("five barrel vaults, bigger gates, a crane, more crates","a vast cream stone customs depot with eight barrel vaults, domed gate, two cranes, a giant golden scale, mountains of crates and bales"),
tophane=("five domes with chimneys, two furnaces, a second bronze cannon","an imperial foundry with eight domes and tall chimneys, glowing furnaces, a row of giant ornamented bronze cannons"),
nakkashane=("two painted domes, a wider painted facade, more bowls and easels","a dazzling painted palace with three tulip-painted domes, gold and turquoise ornaments everywhere, giant bowls of paint and brushes"),
fisekhane=("two starry domes, bigger rockets, more lanterns","a tall cream stone pavilion with three starry golden-tipped domes, enormous colourful rockets, wheels of fire crackers, garlands of lanterns"),
kilerhane=("a second vault, more jars and barrels","a great stone cellar with three arched doors under a flowering roof garden, a small lead dome, giant glazed jars, barrel racks"),
haritahane=("a taller tower, a side room with a dome, a bigger globe","a great observatory with a high tiled tower, a lead dome, a giant brass armillary sphere and an enormous blue globe"),
karaborsa=("a second vault, more green lanterns, more chests","an old stone vaulted night market with five worn domes and an enormous green lantern, purple curtains, dozens of green lanterns, heaps of glittering treasure"),
surlar=("higher walls, rows of cannons on top, a second pair of towers","a colossal gate with four massive towers, red brick bands, gilded iron door, cannons and many red banners"),
vakif_dairesi=("nine chimneys, a longer arcade, five cauldrons","a grand marble kitchen with twelve tall chimneys and several lead domes, a long arcade, giant copper cauldrons, tables full of bread"))
def prompt(n,l):
    a,b=G[n]; big=l=='13'
    return ("Flat uniform solid magenta #FF00FF background, nothing else around: no ground, no shadow, no smoke, no people, no signboards, no letters. "
     "Redraw this game building "+("as a magnificent imperial version, much larger and higher: " if big else "as it looks after some years, larger and richer: ")+(b if big else a)+". It keeps the same character, main colours, sign of trade, viewing angle and painting style as in the picture. "
     "16th century Ottoman Turkish architecture, never European. Hand-painted isometric mobile strategy game sprite, crisp detail. Compact, centred, wide empty magenta margin on every side.")
if __name__=='__main__':
    l,out=sys.argv[1:3]; ids=sys.argv[3:] or list(G)
    json.dump([dict(out=f's/k{l}/{n}.png',w=512,h=512,seed=31,refs=[f's/o1/{n}.png'],prompt=prompt(n,l)) for n in ids],open(out,'w'))
