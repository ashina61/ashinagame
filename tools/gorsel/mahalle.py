# The neighbourhood's own houses and small monuments, four on a sheet. python mahalle.py out.json
import json,sys
B=("Traditional Ottoman Turkish houses of Safranbolu and old Istanbul: smooth lime plastered walls, an upper storey that juts out on wooden brackets (cumba bay windows), rows of tall narrow wooden windows with lattice shutters, a low hipped terracotta roof with very wide flat eaves. Plain plaster without any diagonal beams, never half-timbered, never gabled.")
S=dict(
ev1=("four different small modest two-storey houses: one white, one pale ochre, one white with a grape arbour, one pale rose",B),
ev2=("four different small modest houses: a one-storey white house with a tiny garden wall, a two-storey cream house with a wooden balcony, a two-storey pale blue house, a small white house with a chimney and stone ground floor",B),
kon1=("four different grand three-storey mansions (konak): one dark red, one white with dark brown window frames, one sky blue, one yellow ochre, each with large protruding bay windows",B),
kon2=("four different grand mansions (konak): one pistachio green, one rose pink, one white with a carved wooden balcony, one walnut brown clad in wooden planks, each with large protruding bay windows",B),
anit1=("four different small Ottoman monuments: a tiny neighbourhood mosque with one lead dome and one slender pencil minaret; a square white marble street fountain house (cesme) with wide eaves and blue tiles; an octagonal domed stone tomb (turbe); a round marble kiosk (sebil) with bronze grilles and a small lead dome","Classical Ottoman architecture of cream cut stone with grey lead domes."),
anit2=("four different small things of an Ottoman street: a market stall with a red and white striped awning and fruit; a round stone well with a small tiled roof; a wooden garden pavilion with a vine and red cushioned benches; a marble basin with a fountain among red tulips","Old Ottoman Istanbul."))
P=("Flat uniform solid magenta #FF00FF background, no ground, no shadow, no people, no letters. A sheet of exactly four separate isometric game sprites two by two, one in each quarter, with wide empty magenta gaps between them: {}. {} "
 "All at the same scale and the same 2:1 isometric angle from above. Hand-painted mobile strategy game art, soft painterly shading, rich colours, crisp detail.")
json.dump([dict(out=f's/h/{n}.png',w=512,h=512,seed=31,prompt=P.format(a,b)) for n,(a,b) in S.items()],open(sys.argv[1],'w'))
