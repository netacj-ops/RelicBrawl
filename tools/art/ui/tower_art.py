# The Conquest tower (view/tower_screen.gd): python tower_art.py <the tower, 768 x 2544, its sky cut out> <the heads' folder> <the ground beside its foot>, from the repo's root.
# Half size, its ground going on to both sides; its edges for the light; the hanging banner from the menu's ribbon; a torch.
import sys
import numpy as np
from PIL import Image
R=''
im=Image.open(sys.argv[1]).convert('RGBA').crop((0,0,768,2544))
q=np.array(im).astype(float);H=1272;E=48
al=q[...,3:]/255;q=np.concatenate([q[...,:3]*al,al],2).reshape(H,2,384,2,4).mean((1,3))   # two px a dot, nothing of the clear ground's colour
on=q[...,3]>0.5;a=np.where(on[...,None],q[...,:3]/np.maximum(q[...,3:],1e-3),0)
for _ in range(2):   # the old red sky on its outermost dots: they take the stone's tone beside them
    rim=on[:1206]&~(np.roll(on,1,1)&np.roll(on,-1,1))[:1206]
    for y,x in zip(*np.nonzero(rim)):
        step=1 if x+4<384 and on[y,x+3] and not on[y,x-1] else -1
        b=a[y,np.clip(x+3*step,0,383)];c=a[y,x]
        if (c[0]-c[2])-(b[0]-b[2])>7: a[y,x]=b*min(1.0,c.mean()/max(b.mean(),1))
full=np.zeros((H,480,4));full[:,E:-E]=np.dstack([a,on*255])
if len(sys.argv)>3:   # the ground at both sides of its foot, 960 x 180, from row 2364 on
    w=np.array(Image.open(sys.argv[3]).convert('RGBA')).astype(float);al=w[...,3:]/255;w=np.concatenate([w[...,:3]*al,al],2).reshape(90,2,480,2,4).mean((1,3))
    f=full[1182:1272]
    free=(f[...,3]==0)&(w[...,3]>0.5);f[free]=np.dstack([w[...,:3]/np.maximum(w[...,3:],1e-3),w[...,3]*0+255])[free]
    # no step where they meet: left the painting goes on mirrored and runs out; right a beam is cut off there, so right of it the new ground comes in
    k=np.clip(np.arange(E)/20,0,1)[None,:,None];k=k*k*(3-2*k)
    o=f[:,47::-1];m=f[:,48:96];both=(o[...,3]>0)&(m[...,3]>0);o[both]=(m*(1-k)+o*k)[both]
    yy,xx=np.mgrid[0:90,400:432];k=np.clip((xx-(435-(yy-20)*0.343))/3,0,1)[...,None]*(yy>19)[...,None]
    o=f[:,400:432];m=f[:,463:431:-1];both=(o[...,3]>0)&(m[...,3]>0);o[both]=(o*(1-k)+m*k)[both]
full=full.clip(0,255).astype('uint8')
# its outer edges alone, for the light that falls on them: three dots deep, what is under the ground row left out
m=full[...,3]>0;edge=np.zeros((H,480));sh=m.copy()
for d,w in enumerate((1.0,0.55,0.25)):
    inner=sh&np.roll(sh,1,1)&np.roll(sh,-1,1)&np.roll(sh,1,0);edge[sh&~inner]=w;sh=inner
edge[1200:]=0
e=np.zeros((H,480,4),'uint8');e[...,:3]=(full[...,:3].astype(float)*1.5+46).clip(0,255);e[...,3]=edge*255;e[edge==0]=0
import os;os.makedirs(R+'art/ui/tower',exist_ok=True)
Image.fromarray(full).save(R+'art/ui/tower/tower.png',optimize=True)
Image.fromarray(e).save(R+'art/ui/tower/edge.png',optimize=True)
# the banner: the menu ribbon's frayed end hung upright, 18 x 52 dots: [cloth in grey, its gold seams]
c=Image.open(R+'art/ui/menu/cloth_long.png').convert('RGBA');W=c.width
c=c.crop((W-104,0,W,36)).rotate(-90,expand=True).resize((18,52),Image.BOX)
b=np.array(c).astype(float);al=(b[...,3]>110)
gold=(b[...,1]>b[...,0]*0.48)&al
lum=b[...,:3]@np.array([.5,.3,.2]);red=al&~gold
lo,hi=np.percentile(lum[red],[3,97]);g=(0.24+0.58*np.clip((lum-lo)/(hi-lo),0,1))*255
o=np.zeros((52,36,4),'uint8');o[:,:18,:3]=g[...,None];o[:,:18,3]=al*255
o[:,18:,:3]=b[...,:3];o[:,18:,3]=gold*255
Image.fromarray(o).save(R+'art/ui/tower/banner.png')
# a torch in its iron ring, 9 x 20 dots, light from above
P={'.':None,'k':'120c0a','w':'4a3120','l':'6b4a2c','d':'2c1c13','i':'3a3a3e','s':'6e6a66','c':'3a2418','t':'23160f'}
T="""..ccccc..
.tctctct.
.ttttttt.
..ttttt..
..isssi..
..wlwdk..
..wlwdk..
..wlwdk..
.iiiiiii.
.isssisk.
..wlwdkk.
...lwd.ki
...lwd.ki
...lwd.ki
...wwdiik
...wwdk..
...wdd...
....dd...
....dk...
....k....""".split()
t=np.zeros((20,9,4),'uint8')
for y,r in enumerate(T):
    for x,ch in enumerate(r):
        if P.get(ch): t[y,x]=[*bytes.fromhex(P[ch]),255]
Image.fromarray(t).save(R+'art/ui/tower/torch.png')
# the stone heads in the arches, as they are drawn, each in a cell of 96 x 104 view px, its foot's middle at (48, 92); 2nd argument: their folder.
# Rows: whole; broken; what glows, in three layers (red: its lines, the rim a third of them; green, blue: their bleed, wider and wider);
# red: how far from the eyes, green: the widest bleed, blue: the eyes.
import os
from scipy import ndimage as nd
EYES=dict(ronin=(34,34),knight=(40,35),huscarl=(36,29),shinobi=(38,34),medjay=(37,32),chief=(45,36),celtic_champion=(37,31),pirate=(39,32),immortal=(39,35),impi=(34,36),han_vanguard=(37,34),monk=(42,32),jaguar=(45,35),legionary=(39,35))   # in the order of TowerScreen.WHO
W,T=96,104
o=np.zeros((T*4,W*14,4),'uint8')
for i,(w,eye) in enumerate(EYES.items()):
    for name in (w,{'impi':'iklwa'}.get(w,w)):
        if os.path.exists(f'{sys.argv[2]}/{name}.png'): break
    cell=[]
    for kind in ('','_broken','_glow'):
        c=Image.open(f'{sys.argv[2]}/{name}{kind}.png').convert('RGBA');assert c.size==(60,74),(name,c.size)
        b=Image.new('RGBA',(W,T));b.paste(c,(18,18));cell.append(np.array(b))
    o[:T,i*W:i*W+W]=cell[0];o[T:2*T,i*W:i*W+W]=cell[1]
    yy,xx=np.mgrid[0:T,0:W];d=np.hypot(xx-18-eye[0],(yy-18-eye[1])*1.1)
    solid=cell[0][...,3]>0;inner=nd.binary_erosion(nd.binary_fill_holes(solid),iterations=3)&(yy<82)
    line=(cell[2][...,3]/255.)*np.where(inner,0.85,0.3);line=np.where((d<9)&inner&(line>0),1.0,line)
    def soft(v,r): v=nd.gaussian_filter(v,r);return v/max(v.max(),1e-6)
    strong=line**1.3*np.clip(1.25-d/60,0.35,1)
    core=np.clip(line*0.8+0.35*nd.gaussian_filter(line,0.8),0,1)
    o[2*T:3*T,i*W:i*W+W]=np.dstack([core*255,soft(strong,2.2)*255,soft(strong,5.5)*255,np.full((T,W),255)]).astype('uint8')
    eyes=nd.gaussian_filter(((d<9)&inner)*line,1.2)
    o[3*T:,i*W:i*W+W]=np.dstack([np.clip(d/64,0,1)*255,soft(strong,11)*255,eyes/max(eyes.max(),1e-6)*255,np.full((T,W),255)]).astype('uint8')
Image.fromarray(o).save('art/ui/tower/heads.png',optimize=True)
