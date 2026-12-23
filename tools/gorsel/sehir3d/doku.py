# Brings the painted textures to one palette: s/doku -> s/doku1
import numpy as np,os
from PIL import Image
AIM=dict(ahsap=(92,68,48),arnavut=(158,146,122),bahce=(72,84,46),cimen=(104,104,56),kayrak=(186,172,142),kiremit=(158,96,62),kursun=(118,130,142),moloz=(158,146,122),siva=(218,204,174),tas=(204,188,154),toprak=(150,124,92))
SAT=dict(kursun=.35,kiremit=.85,siva=.7,bahce=.7); CON=dict(tas=1.25,siva=1.35)
os.makedirs('s/doku1',exist_ok=True)
for n,c in AIM.items():
    a=np.asarray(Image.open(f's/doku/{n}.png').convert('RGB')).astype(float); g=a.mean(2,keepdims=True)
    if n=='kiremit': w=(a.min(2)>170)[...,None]; a=np.where(w,a*np.array([.78,.62,.48]),a); g=a.mean(2,keepdims=True)
    a=g+(a-g)*SAT.get(n,.8); m=a.mean((0,1)); a=m+(a-m)*CON.get(n,1.0); a*=np.array(c)/m; Image.fromarray(a.clip(0,255).astype('uint8')).save(f's/doku1/{n}.png')
