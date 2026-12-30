import sys,glob,os
import numpy as np
from PIL import Image,ImageDraw
d=sys.argv[1]; o=d+'/sheets/'
L=lambda p:Image.open(p).convert('RGB')
A=lambda p:np.asarray(L(p)).astype(int)
maps=sorted(os.path.basename(p)[10:-4] for p in glob.glob(d+'/full_full_*.png'))
print('size',L(d+f'/full_full_{maps[0]}.png').size)
print('share of pixels changed >6, by horizontal fifths top..bottom')
for m in maps:
    x=np.abs(A(d+f'/simple_simple_{m}_a.png')-A(d+f'/simple_simple_{m}_b.png')).max(2)>6
    print(f'{m:16}',' '.join(f'{100*b.mean():5.1f}' for b in np.array_split(x,5)))
print('dark share (<8) and mean, by fifths')
for m in ('harlech','causeway'):
    for p in [d+f'/switch_sw_{m}_before.png']+[d+f'/sw_{m}_{i}.png' for i in range(6)]+[d+f'/switch_sw_{m}_after.png']:
        a=A(p); print(os.path.basename(p),a.shape[1],a.shape[0],' '.join(f'{100*(b.max(2)<8).mean():.1f}/{b.mean():.0f}' for b in np.array_split(a,5)))
def sheet(ps,name,cols=2,w=1000):
    t=[]
    for p in ps:
        i=L(p); i=i.resize((w,i.height*w//i.width),Image.LANCZOS); ImageDraw.Draw(i).text((8,8),os.path.basename(p),fill=(255,0,255)); t.append(i)
    h=max(i.height for i in t); s=Image.new('RGB',(cols*w,-(-len(t)//cols)*h))
    for k,i in enumerate(t): s.paste(i,(k%cols*w,k//cols*h))
    s.save(o+name+'.png')
f=[d+f'/full_full_{m}.png' for m in maps]
for k in range(0,19,4): sheet(f[k:k+4],f'full_{k//4}')
for m in ('harlech','causeway'): sheet([d+f'/switch_sw_{m}_before.png',d+f'/sw_{m}_0.png',d+f'/sw_{m}_1.png',d+f'/switch_sw_{m}_after.png'],'switch_'+m)
sheet([d+f'/blow_{i}.png' for i in (2,6,11,16,24)],'blow')
for m in ('fleet','causeway','steppe','montsaintmichel','temple'):
    x=np.abs(A(d+f'/simple_simple_{m}_a.png')-A(d+f'/simple_simple_{m}_b.png')).max(2)
    Image.fromarray(np.clip(x*6,0,255).astype('uint8')).save(o+f'diff_{m}.png')
sheet([p for m in ('fleet','causeway','steppe','montsaintmichel','temple') for p in (d+f'/simple_simple_{m}_a.png',o+f'diff_{m}.png')],'moving',2,800)
