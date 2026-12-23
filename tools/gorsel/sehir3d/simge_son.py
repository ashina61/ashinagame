# crops, deepens the colours a little and writes the game's pictures
from PIL import Image,ImageEnhance; import sys,os
for n in sys.argv[3:]:
    a=Image.open(f'{sys.argv[1]}/{n}.png').convert('RGBA'); al=a.getchannel('A'); a=a.crop(al.getbbox()); w,h=a.size; m=max(w,h); q=Image.new('RGBA',(m,m)); q.paste(a,((m-w)//2,(m-h)//2)); a=q.resize((256,256),3)
    al=a.getchannel('A'); c=ImageEnhance.Contrast(ImageEnhance.Color(a.convert('RGB')).enhance(1.32)).enhance(1.10); c.putalpha(al); c.save(f'{sys.argv[2]}/{n}.webp',quality=92,method=6)
