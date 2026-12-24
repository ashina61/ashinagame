"""Kapağın hareket haritası (scripts/ui/kapak.gdshader): kırmızı = ne kadar yakın, yeşil = rüzgârda kumaş, mavi = su.
python kapak_maske.py <temiz.png (640x1408)> <kapak_maske.webp>"""
import sys, cv2, numpy as np
from PIL import Image
a = cv2.imread(sys.argv[1]); H, W = a.shape[:2]
g = np.full((H, W), cv2.GC_BGD, np.uint8)
g[600:1345, 14:636] = cv2.GC_PR_BGD
men = [[(60, 660), (200, 655), (205, 760), (215, 900), (180, 1300), (50, 1300), (25, 1180), (35, 860)],
       [(240, 605), (375, 620), (365, 740), (430, 790), (470, 1020), (450, 1280), (440, 1345), (220, 1345), (150, 1230), (190, 800)],
       [(460, 655), (570, 650), (600, 780), (630, 1000), (630, 1300), (470, 1310), (450, 1240), (440, 830)]]
reach = np.zeros((H, W), np.uint8)
for m in men:
    p = np.array(m); c = p.mean(0)
    cv2.fillPoly(g, [p], cv2.GC_PR_FGD)
    cv2.fillPoly(reach, [p], 1)
    cv2.fillPoly(g, [(c + (p - c) * .72).astype(int)], cv2.GC_FGD)
cv2.grabCut(a, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
hero = np.isin(g, (1, 3)).astype(np.uint8) * cv2.dilate(reach, np.ones((31, 31)))
hero = cv2.morphologyEx(cv2.morphologyEx(hero, cv2.MORPH_OPEN, np.ones((5, 5))), cv2.MORPH_CLOSE, np.ones((13, 13)))
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
ground = np.interp(y, (0, 440, 560, 780, 1100, H), (.0, .12, .3, .5, .85, 1.)).astype(np.float32)
near = np.maximum(ground, cv2.GaussianBlur(cv2.dilate(hero, np.ones((9, 9))).astype(np.float32), (0, 0), 7))
h = cv2.cvtColor(a, cv2.COLOR_BGR2HSV); red = ((h[..., 0] < 8) | (h[..., 0] > 172)) & (h[..., 1] > 130) & (h[..., 2] > 60)
flags = red & (hero == 0) & (y > 480) & (y < 730) & (((x < 110) & (y > 585)) | (y < 572)) | red & (hero == 0) & (x > 480) & (x < 552) & (y > 595) & (y < 680)
sails = (x > 445) & (x < 620) & (y > 420) & (y < 515) & (h[..., 2] > 120)
cape = np.zeros((H, W), np.uint8); cv2.fillPoly(cape, [np.array([(190, 900), (225, 960), (215, 1120), (235, 1265), (150, 1225), (180, 1050)])], 1)
cloth = cv2.dilate(cv2.morphologyEx(flags.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5))), np.ones((7, 7))).astype(np.float32) * .8 + sails * .3 + cape * .75
cloth = cv2.GaussianBlur(cloth.clip(0, 1), (0, 0), 5)
sea = ((y > 468) & (y < 560) & (hero == 0) & ~flags & ~sails).astype(np.float32) * np.interp(y, (468, 480, 530, 560), (0, 1, 1, 0))
sea = cv2.GaussianBlur(sea.astype(np.float32), (0, 0), 4)
out = (np.dstack([near, cloth, sea]).clip(0, 1) * 255).astype(np.uint8)
E = 132  # kapak_temiz.py pictures the scene this much lower
out = np.concatenate([np.repeat(out[:1], E, 0), out[:H - E]])
Image.fromarray(out).resize((270, 594), Image.LANCZOS).save(sys.argv[2], lossless=True)
