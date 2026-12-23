# Cuts the renders of arma.py to the 128 px pictures of the game: arma_son.py <render dir> <game dir>
import sys, glob, os
from PIL import Image, ImageEnhance, ImageFilter
src, dst = sys.argv[1:3]
for p in glob.glob(src + "/*.png"):
    a = Image.open(p).convert("RGBA")
    a = a.crop(a.getchannel("A").point(lambda v: 255 * (v > 12)).getbbox())
    s = 118 / max(a.size)
    a = a.resize((round(a.width * s), round(a.height * s)), Image.LANCZOS)
    a = Image.merge("RGBA", (*ImageEnhance.Color(a.convert("RGB")).enhance(1.12).split(), a.getchannel("A"))).filter(ImageFilter.UnsharpMask(1, 60, 1))
    o = Image.new("RGBA", (128, 128))
    # A thin dark edge, as on the painted armas, keeps them apart from the cloth.
    edge = Image.new("L", (128, 128)); at = ((128 - a.width) // 2, (128 - a.height) // 2); edge.paste(a.getchannel("A"), at)
    o.paste((40, 18, 8, 255), (0, 0), edge.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.8)).point(lambda v: int(v * .75)))
    o.alpha_composite(a, at)
    o.save(os.path.join(dst, os.path.basename(p)[:-4] + ".webp"), quality=92, method=6)
