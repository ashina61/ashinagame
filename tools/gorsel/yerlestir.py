# Puts the three stages in place: humble lvl1, the middle picture as lvl6, grand lvl13.
import glob,os,shutil,re,json
B='../../assets/buildings/'; n1=[];n13=[];m=[]
for o in sorted(glob.glob('orig/*_lvl1.png')):
    i=os.path.basename(o)[:-9]; a=f'c/st/{i}_lvl1.png'; b=f'c/st/{i}_lvl6.png'; g=f'c/st/{i}_lvl13.png'
    if os.path.exists(a): shutil.copy(a,B+i+'_lvl1.png'); shutil.copy(b if os.path.exists(b) else o,B+i+'_lvl6.png'); n1.append(i)
    else: m.append(i+'_1')
    if os.path.exists(g): shutil.copy(g,B+i+'_lvl13.png'); n13.append(i)
    else: m.append(i+'_13')
print(len(n1),len(n13),'eksik',m)
