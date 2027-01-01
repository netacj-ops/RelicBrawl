# The Conquest tower (view/tower_screen.gd): python tower_art.py <the tower, 768 x 2544, its sky cut out> <the heads' folder>, from the repo's root.
# Half size, its ground going on to both sides; its edges for the light; the hanging banner from the menu's ribbon; a torch.
import sys
import numpy as np
from PIL import Image
R=''
im=Image.open(sys.argv[1]).convert('RGBA').crop((0,0,768,2544))
q=np.array(im).astype(float);H=1272;E=48
al=q[...,3:]/255;q=np.concatenate([q[...,:3]*al,al],2).reshape(H,2,384,2,4).mean((1,3))   # two px a dot, nothing of the clear ground's colour
on=q[...,3]>0.5;a=np.where(on[...,None],q[...,:3]/np.maximum(q[...,3:],1e-3),0)
on[1206:]=True   # the ground
def side(near,far,dim):   # its ground goes on outward: first mirrored at the edge, then from further in
    k=np.clip(np.arange(E)/16,0,1)[None,:,None]
    return (near*(1-k)*0.6+far*k)*(1-dim*np.clip(np.arange(E)/20,0,1))[None,:,None]
L=side(a[:,:E],a[:,44:44+E],0.55)[:,::-1];Rr=side(a[:,::-1][:,:E],a[:,-E-44:-44][:,::-1],0.8)
top=1206+(np.arange(E)*0.35+2*np.sin(np.arange(E)*0.5)).astype(int)   # it falls away to the sides
g=np.arange(H)[:,None]>=top[None]
full=np.concatenate([np.concatenate([L,a,Rr],1),np.concatenate([g[:,::-1],on,g],1)[...,None]*255],2).clip(0,255).astype('uint8')
# its outer edges alone, for the light that falls on them: three dots deep, what is under the ground row left out
m=full[...,3]>0;edge=np.zeros((H,480));sh=m.copy()
for d,w in enumerate((1.0,0.55,0.25)):
    inner=sh&np.roll(sh,1,1)&np.roll(sh,-1,1)&np.roll(sh,1,0);edge[sh&~inner]=w;sh=inner
edge[1200:]=0
e=np.zeros((H,480,4),'uint8');e[...,:3]=(full[...,:3].astype(float)*1.5+46).clip(0,255);e[...,3]=edge*255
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
# a siege tower far off, 26 x 42 dots: planks, a hanging bridge, holes the fire shows through, wheels
P=np.zeros((42,26,4),'uint8')
def box(x0,y0,x1,y1,c): P[y0:y1,x0:x1]=[*bytes.fromhex(c),255]
for y in range(4,37):
    w=7+int((y-4)*0.16);box(13-w,y,13+w,y+1,'17110f' if y%4 else '261a14')
for x in (6,10,16,20): box(x,6,x+1,37,'0e0a09')
box(4,2,8,5,'17110f');box(11,1,15,5,'17110f');box(18,2,22,5,'17110f')   # its broken head
box(0,9,7,11,'1d1512');box(1,7,3,9,'1d1512')
for x,y in ((8,10),(15,13),(11,20),(17,24),(8,28)): box(x,y,x+3,y+3,'8a3a14');box(x+1,y+1,x+2,y+3,'e08a34')
box(1,35,25,37,'120d0b')
for x in (5,20):
    for dy in range(-3,4):
        for dx in range(-3,4):
            if dx*dx+dy*dy<=10: P[min(38+dy,41),x+dx]=[*bytes.fromhex('0f0b0a' if dx*dx+dy*dy>2 else '2c1f18'),255]
Image.fromarray(P).save(R+'art/ui/tower/siege.png')
# the stone heads in the arches, 40 x 44 dots each, feet on the last row: whole, broken, and what glows in them; 2nd argument: their folder
import os
WHO=['ronin','knight','huscarl','shinobi','medjay','chief','celtic_champion','pirate','immortal','impi','han_vanguard','monk','jaguar','legionary']   # TowerScreen.WHO
o=Image.new('RGBA',(40*14,44*3))
for i,w in enumerate(WHO):
    for r,kind in enumerate(('','_broken','_glow')):
        for name in (w,{'impi':'iklwa'}.get(w,w)):
            f=f'{sys.argv[2]}/{name}{kind}.png'
            if os.path.exists(f): break
        else: print('no',f);continue
        c=Image.open(f).convert('RGBA');c=c.resize((c.width//2,c.height//2),Image.BOX)   # two view px a dot
        assert c.width<=40 and c.height<=44,(f,c.size)
        o.paste(c,(i*40+20-c.width//2,r*44+44-c.height))
o.save('art/ui/tower/heads.png',optimize=True)
