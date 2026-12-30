"""leaf_strips.py: Malbork's flying leaves, linden in two sizes and oak, dull brown, 12 cells of one turn: art/stages/malbork/{leaves,linden,oak}.png;
and the same leaves, each at another angle, in place of those in weather.png (near) and weather_far.png"""
import numpy as np, os
from scipy import ndimage as nd
from PIL import Image
S=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..','art','stages','')
TONES=np.array([(52,38,28),(78,56,38),(104,76,48),(130,98,62)],float)
own=np.unique(np.asarray(Image.open(S+'malbork/far.png').convert('RGB')).reshape(-1,3),axis=0).astype(float)
snap=lambda c: own[np.abs(own-np.asarray(c,float)[...,None,:]).sum(-1).argmin(-1)]  # the painting's own colours only, so the map's tile keeps to 128
TONES=snap(TONES)
def leaf(kind,u,v):
    """inside?, near the rib? u along the leaf -1..1, v across"""
    if kind=='oak':
        half=.66*np.sqrt(np.clip(1-((u-.12)/.95)**2,0,1))*(.70+.36*np.cos(u*10.5))
    else:  # linden: a heart with a point
        half=.80*np.sqrt(np.clip(1-((u+.18)/.80)**2,0,1))*np.where(u>.1,np.clip(1-(u-.1)*1.05,0,1)**.7,1)
        half=np.where((u<-.82)&(np.abs(v)<.12),0,half)
    stalk=(np.abs(v)<.05)&(u<-.7)&(u>-1.25)
    return (np.abs(v)<half)|stalk, (np.abs(v)<.07)
def strip(kind,size,cells,seed,name):
    c=size+4; k=8; out=np.zeros((c,c*cells,4),np.uint8)
    for f in range(cells):
        a=2*np.pi*f/cells; turn=seed+a+.5*np.sin(a); tip=np.cos(a+seed); side=np.sin(2*a+seed)*.18
        sq=np.sign(tip)*max(abs(tip),.3)
        y,x=(np.mgrid[0:c*k,0:c*k]+.5)/k-c/2
        x,y=x/(size/2.5),y/(size/2.5)
        u=x*np.cos(turn)+y*np.sin(turn); v=(-x*np.sin(turn)+y*np.cos(turn))/sq+side*u*u
        ins,rib=leaf(kind,u,v)
        block=lambda m: m.reshape(c,k,c,k).mean((1,3))
        i=block(ins.astype(float))>.42; r=(block((rib&ins).astype(float))>.34)&i
        lit=block(np.where(ins,v*np.sign(sq)*-1,0).astype(float))
        t=np.where(lit>0,2,1)-(tip<0)
        t=np.where(r,t+1,t).clip(0,3)
        p=np.zeros((c,c,4)); p[i]=np.c_[TONES[t[i]],np.full(i.sum(),255)]
        out[:,f*c:(f+1)*c]=p
    Image.fromarray(out).save(S+'malbork/'+name,optimize=True); return out
o=[strip('linden',8,12,.4,'leaves.png'),strip('linden',11,12,2.1,'linden.png'),strip('oak',16,12,1.2,'oak.png')]
R=np.random.default_rng(4)
def weather(name,kinds,dim):
    a=np.asarray(Image.open(S+'malbork/'+name).convert('RGBA')); lab,n=nd.label(nd.binary_dilation(a[...,3]>0,iterations=2)); to=Image.new('RGBA',a.shape[1::-1])
    for y,x in nd.center_of_mass(a[...,3]>0,lab,range(1,n+1)):
        k=o[R.choice(kinds)]; c=k.shape[0]; f=R.integers(0,12)*c; cell=k[:,f:f+c].copy(); cell[...,:3]=snap(cell[...,:3]*dim)*(cell[...,3:]>0)
        to.alpha_composite(Image.fromarray(cell),(int(np.clip(x-c/2,0,a.shape[1]-c)),int(np.clip(y-c/2,0,a.shape[0]-c))))
    to.save(S+'malbork/'+name,optimize=True); print(name,n)
weather('weather.png',(1,2,2),1.); weather('weather_far.png',(0,0,1),.72)
