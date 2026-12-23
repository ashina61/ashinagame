# contact: seated buildings on a flat lawn/earth, for judging.  python bak.py <level> ids...
import sys; from PIL import Image
ids=sys.argv[2:]; C=6; k=.62; w=int(512*k); o=Image.new('RGBA',(C*(w-40),((len(ids)-1)//C+1)*(int(664*k)-60)),(203,170,112,255))
for i,n in enumerate(ids):
    a=Image.open(f'c/st/{n}_lvl{sys.argv[1]}.png'); a=a.resize((w,int(a.height*k)),Image.LANCZOS); o.alpha_composite(a,(max(0,i%C*(w-40)-20),i//C*(int(664*k)-60)))
o.convert('RGB').save('cmp.png')
