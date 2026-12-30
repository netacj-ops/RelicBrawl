import sys
from PIL import Image,ImageDraw
import numpy as np
d=sys.argv[1]+'/'
c=[('sw_harlech_0',40,380,960,540),('sw_harlech_1',40,380,960,540),('full_full_harlech',30,440,1258,640),('full_full_citadel',30,200,800,400),('full_full_causeway',30,400,1258,560),('full_full_hohenwerfen',30,350,1258,560),('full_full_quay',30,450,1258,689),('full_full_malbork',30,400,1258,600)]
t=[]
for n,*b in c:
    i=Image.open(d+n+'.png').convert('RGB').crop(b); i=i.point(lambda v:min(255,int((v/255)**.6*255*1.15))); i=i.resize((1400,i.height*1400//i.width),0); ImageDraw.Draw(i).text((5,5),n,fill=(255,0,255)); t.append(i)
s=Image.new('RGB',(1400,sum(i.height for i in t))); y=0
for i in t: s.paste(i,(0,y)); y+=i.height
s.save(d+'sheets/zoom.png')
# rows where a level step runs across most of the width
import glob,os
for p in sorted(glob.glob(d+'full_full_*.png'))+[d+'sw_harlech_0.png',d+'sw_harlech_1.png',d+'sw_causeway_1.png']:
    a=np.asarray(Image.open(p).convert('L')).astype(float); w=a.shape[1]; a=a[:, int(w*.04):int(w*.96)]
    g=np.diff(a,axis=0); s_=np.maximum((g>2).mean(1),(g<-2).mean(1)); r=np.argsort(-s_)[:5]
    print(os.path.basename(p)[:-4],[(int(k),round(float(s_[k]),2),round(float(g[k].mean()),1)) for k in r])
