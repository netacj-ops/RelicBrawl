# The Conquest tower (view/tower_screen.gd): python tower_art.py <the joined painting, 768 x 2544>, from the repo's root.
# Its sky goes on to both sides, half size; the hanging banner from the menu's ribbon; a torch.
import sys
import numpy as np
from PIL import Image
R=''
im=Image.open(sys.argv[1]).convert('RGB').crop((0,0,768,2544)).resize((384,1272),Image.BOX)
a=np.array(im).astype(float);H=1272;E=48
# the two paintings meet at the ledge: the sky's tone runs over that row without an edge
for cols,edge in((slice(0,40),slice(0,5)),(slice(-40,None),slice(-5,None))):
    m=np.median(a[:,edge],1);d=np.arange(-45,46);k=np.exp(-d**2/(2*16.**2));k/=k.sum()
    q=np.pad(m,((45,45),(0,0)),'edge');far=np.stack([np.convolve(q[:,c],k,'valid') for c in range(3)],1)
    w=np.clip(1.6*(1-abs(np.arange(H)-638)/85),0,1)[:,None,None]
    sky=np.clip(1-(abs(a[:,cols]-m[:,None]).sum(-1)-26)/26,0,1)[...,None]
    a[:,cols]+=(far-m)[:,None]*w*sky
def side(edge,mirror,dim=0.0):  # edge: HxKx3 outermost sky; mirror: columns outward
    m=np.median(edge,1)                      # one tone a row
    k=np.exp(-np.arange(-12,13)**2/50.);k/=k.sum()
    p=np.pad(m,((12,12),(0,0)),'edge');m=np.stack([np.convolve(p[:,c],k,'valid') for c in range(3)],1)
    out=np.repeat(m[:,None],E,1)
    near=np.repeat(edge.mean(1,keepdims=True),E,1)
    w=np.clip(1-np.arange(E)/14,0,1)[None,:,None]      # runs out of the painted sky
    out=out*(1-w)+near*w
    g=np.clip((np.arange(H)-1196)/22,0,1)[:,None,None]   # the ground goes on
    out=out*(1-g)+mirror*(1-dim*np.clip(np.arange(E)/20,0,1))[None,:,None]*g
    return out*(1-0.45*(np.arange(E)/E)**1.3)[None,:,None]
L=side(a[:,:5],a[:,:E][:,:])           # outward = leftwards: index 0 nearest the picture
far=np.clip(np.arange(E)/16,0,1)[None,:,None]   # the dark beam at the edge runs out, it does not stand there twice
Rr=side(a[:,-5:],a[:,::-1][:,:E]*(1-far)*0.6+a[:,-E-44:-44][:,::-1]*far,0.8)
full=np.concatenate([L[:,::-1],a,Rr],1).clip(0,255).astype('uint8')
import os;os.makedirs(R+'art/ui/tower',exist_ok=True)
Image.fromarray(full).save(R+'art/ui/tower/tower.png',optimize=True)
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
# those who wait in the arches above: every fighter as he stands, looking left, 150 x 110 dots each, his ground point at (75, 105)
import json
WHO=['ronin','knight','huscarl','shinobi','medjay','chief','celtic_champion','pirate','immortal','impi','han_vanguard','monk','jaguar','legionary']   # TowerScreen.WAITING
o=Image.new('RGBA',(150*7,220))
for i,w in enumerate(WHO):
    m=json.load(open(f'art/frames/{w}/{w}.json',encoding='utf-8'));n=m['anims'].get('idle_away',m['anims']['idle']);s,x,y,W,H,ax,ay=n['rects'][0];z=m['zoom']
    sh=m['sheets'][s];c=Image.open(f'art/frames/{w}/{sh}').convert('RGBA').crop((x,y,x+W,y+H)).resize((max(1,round(W*z)),max(1,round(H*z))),Image.BOX)
    b=np.array(c);b[...,3]=np.where(b[...,3]>120,255,0);c=Image.fromarray(b)
    t=Image.new('RGBA',(150,110));t.paste(c,(75+round(ax*z),105+round(ay*z)),c);o.paste(t.transpose(Image.FLIP_LEFT_RIGHT),(i%7*150,i//7*110))
o.save('art/ui/tower/waiting.png',optimize=True)
