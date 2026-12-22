# Bakes the page header: embossed cloth with round top corners and a gold rail below.
import numpy as np
from PIL import Image,ImageDraw
P='../../assets/ui/premium/'; W,H=1200,156
c=Image.open(P+'kumas.webp').convert('RGB').resize((W,W*160//740),Image.LANCZOS).crop((0,20,W,20+H))
a=np.asarray(c).astype(float); y=np.linspace(1.18,.86,H)[:,None,None]; c=Image.fromarray((a*y).clip(0,255).astype('uint8'))
r=Image.open(P+'pervaz.webp').convert('RGB').resize((W,16),Image.LANCZOS); c.paste(r,(0,H-16))
m=Image.new('L',(W*2,H*2),0); d=ImageDraw.Draw(m); d.rounded_rectangle((0,0,W*2-1,H*2+200),92,fill=255); c.putalpha(m.resize((W,H),Image.LANCZOS))
c.save(P+'baslik.webp',quality=93,method=6)
