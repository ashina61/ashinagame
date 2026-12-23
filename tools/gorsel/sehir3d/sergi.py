import sys,os
from PIL import Image,ImageDraw
d,out,s,cols=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]); ids=sys.argv[5:] or sorted(f[:-4] for f in os.listdir(d) if f.endswith('.png'))
r=(len(ids)+cols-1)//cols; o=Image.new('RGB',(cols*s,r*s),(176,158,122)); g=ImageDraw.Draw(o)
for i,n in enumerate(ids): im=Image.open(f'{d}/{n}.png').convert('RGBA').resize((s,s),Image.LANCZOS); x,y=i%cols*s,i//cols*s; o.paste(im,(x,y),im); g.text((x+5,y+4),n,fill=(40,20,10))
o.save(out)
