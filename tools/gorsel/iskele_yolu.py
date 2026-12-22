# Takes the stray path stub above the middle quay off the four grounds (run once, right after ground.py).
from PIL import Image,ImageFilter
for i in range(1,5):
    f=f'../../assets/map/city_ground_{i}.webp'; a=Image.open(f).convert('RGB'); x,y,w,h=852,2934,90,88
    p=a.crop((x-108,y,x-108+w,y+h)); m=Image.new('L',(w,h),0); m.paste(255,(6,3,w-6,h-2)); a.paste(p,(x,y),m.filter(ImageFilter.GaussianBlur(2))); a.save(f,quality=92,method=6)
