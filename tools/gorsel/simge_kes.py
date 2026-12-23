import sys
from cutu import *
A='../../assets/ui/'; P=A+'premium/'
S={'s/u_kaynak.png':['wood','marble','kahve','cini','guherchile','gold'],'s/u_menu.png':['icons/gorev','icons/sancak','icons/seferler','icons/raporlar','icons/ada','icons/sehir'],'s/u_yan.png':['icons/odul','icons/takvim','icons/kupa','icons/insa','icons/dunya','iznik_07/muhur']}
out={}
for f,n in S.items(): out.update(sheet(f,n))
import math
w=Image.new('RGB',(6*200,3*200),(20,40,72))
for i,(n,im) in enumerate(out.items()):
    if '--write' in sys.argv: im.save(A+n+'.webp',quality=92,method=6)
    w.paste(im,(i%6*200,i//6*200),im)
w.save('cmp.png')
