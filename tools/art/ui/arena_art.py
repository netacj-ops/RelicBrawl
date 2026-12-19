"""Bakes the arena style's pieces for the menus (the owner: "more colisium sand greek rome theme"; "It looks good").
Everything is drawn by this script, at the game's 960 x 540 pixel size, into art/ui/arena/. Run from the repo root:
    python tools/art/ui/arena_art.py
The style's rules are in docs/ui_arena_style.md. Self-check: every piece is written and has the size the screens expect.
"""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
OUT='art/ui/arena/'; V='B'
# dusk stone (the owner: "the characters selection and stuff should be put in darker colours"): deep and a little
# plum, like the causeway at dusk; the bronze, gold and crimson stay as they were, so they carry the light
T=dict(stone=(62,48,50),dark=(30,23,28),trim=(190,134,58),trim_d=(84,54,24),hi=(98,78,72),niche=(22,14,16))
CREAM=(239,230,214); GOLD=(236,196,110)
HEADBOX={'huscarl':(715,45,150),'hoplite':(1320,25,150),'shinobi':(85,365,150),'horse_archer':(390,360,150),'jaguar':(700,345,150),'medjay':(1000,365,150),'immortal':(1310,365,150),'celtic_champion':(80,680,150),'iklwa':(390,700,150)}
TILE,GAP,COLS=64,6,8; TOP=66; LEFT=(960-(COLS*(TILE+GAP)-GAP)-GAP-TILE)//2
def bold(n):
    f=ImageFont.truetype('art/ui/fonts/cinzel/Cinzel.ttf',n); f.set_variation_by_name('Bold'); return f
body=lambda n: ImageFont.truetype('art/ui/fonts/alegreya/Alegreya.ttf',n)
rng=np.random.default_rng(7)
def stone(w,h,base,rough=1.0,cracks=0):
    """A slab: blotchy, grainy, posterised so it stays pixel art; bevelled; a few hairline cracks."""
    big=np.asarray(Image.fromarray((rng.random((max(2,h//14),max(2,w//14)))*255).astype(np.uint8)).resize((w,h),Image.BICUBIC)).astype(float)/255-0.5
    cracks=0  # hairline cracks read as noise at this size (design review 1)
    speck=np.asarray(Image.fromarray((rng.random((max(2,h//3),max(2,w//3)))<0.22).astype(np.uint8)*255).resize((w,h),Image.NEAREST))>0  # grain in small clusters, not on every pixel
    g=big*7*rough+np.where(speck,(rng.random((h,w))-0.5)*14*rough,0)
    g=np.round(g/5)*5
    a=np.clip(np.array(base)[None,None,:]+g[...,None],0,255)
    for _ in range(cracks):
        x,y=rng.integers(4,w-4),rng.integers(0,h//3)
        for _ in range(rng.integers(14,34)):
            if 1<=x<w-1 and 1<=y<h-1: a[y,x]=a[y,x]*0.55; a[y,x+1]=np.clip(a[y,x+1]+16,0,255)
            y+=1; x+=rng.integers(-1,2)
    a[0,:]=np.clip(a[0,:]+34,0,255); a[:,0]=np.clip(a[:,0]+22,0,255); a[-2:,:]*=0.62; a[:,-2:]*=0.72
    return Image.fromarray(a.astype(np.uint8))
def meander(w,col,bgc):
    """A Greek key strip, 7 px tall."""
    U=["XXXXX.","X...X.","X.X.X.","X.XXX.","X....."]
    im=Image.new('RGB',(w,7),bgc); p=im.load()
    for x in range(w):
        p[x,0]=col; p[x,6]=col if False else p[x,6]
        for y in range(5):
            if U[y][x%6]=='X': p[x,y+1]=col
    for x in range(w): p[x,6]=col
    return im
def carve(d,xy,t,f,ink,light,anchor='mm'):
    d.fontmode='1'  # hard-edged letters: no half tones beside the pixel art
    x,y=xy; d.text((x+1,y+1),t,font=f,fill=light,anchor=anchor); d.text((x,y),t,font=f,fill=ink,anchor=anchor)
def sky(n):
    r2=np.random.default_rng(3); y=np.linspace(0,1,n)[:,None,None]
    s=(np.array([62,32,60])*(1-y)+np.array([30,16,32])*y)*np.ones((n,n,1))
    m=np.asarray(Image.fromarray((r2.random((6,6))*255).astype(np.uint8)).resize((n,n),Image.BICUBIC))[...,None]/255.0
    return Image.fromarray(np.clip(s*(0.7+0.6*m),0,255).astype(np.uint8))
def statue(n):
    """A fighter not in the game yet: his likeness as an unlit stone relief."""
    x,y,w=HEADBOX[n]; a=np.asarray(Image.open('art/reference/sheet_warriors.png').convert('RGB').crop((x,y,x+w,y+w))).astype(int)
    key=np.abs(a-np.array([146,146,156])).sum(-1)<40
    l=a.mean(-1)/255; l=np.round(l*5)/5
    lo=np.array(T['dark'],float)*(0.9 if V=='A' else 1.25); hi=np.array(T['stone'],float)*(0.78 if V=='A' else 1.9)
    out=lo+(hi-lo)*l[...,None]; out[key]=np.array(T['dark'])*0.55
    return Image.fromarray(np.clip(out,0,255).astype(np.uint8)).resize((TILE,TILE),Image.NEAREST)
def coin(im,cx,cy,text,col,held=False):
    """A minted token: a beaded bronze rim, the player's colour as enamel, his number struck in."""
    d=ImageDraw.Draw(im,'RGBA'); r=15 if held else 11
    if held: d.ellipse((cx-r+3,cy-r+8,cx+r+3,cy+r+8),fill=(0,0,0,120))
    d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=T['trim_d'] if V=='B' else (130,92,40),outline=(22,14,20))
    d.ellipse((cx-r+1,cy-r+1,cx+r-1,cy+r-1),outline=GOLD if held else (214,170,84))
    for k in range(12 if held else 10):
        an=k*2*np.pi/(12 if held else 10); d.point((cx+round((r-2.5)*np.cos(an)),cy+round((r-2.5)*np.sin(an))),fill=(250,226,160))
    q=r-4; d.ellipse((cx-q,cy-q,cx+q,cy+q),fill=col,outline=tuple(int(c*0.5) for c in col))
    d.arc((cx-q+1,cy-q+1,cx+q-1,cy+q-1),200,300,fill=tuple(min(255,c+70) for c in col))
    f=bold(10 if held else 8); d.text((cx+1,cy+1),text,font=f,fill=tuple(int(c*0.4) for c in col),anchor='mm'); d.text((cx,cy),text,font=f,fill=CREAM,anchor='mm')
def bronze_frame(d,x,y,w,h,on):
    c=T['trim'] if on else tuple(int(v*0.5) for v in T['trim']); cd=T['trim_d'] if on else (40,30,34)
    d.rectangle((x-2,y-2,x+w+1,y+h+1),outline=cd); d.rectangle((x-1,y-1,x+w,y+h),outline=c)
    for (px,py) in [(x-2,y-2),(x+w-1,y-2),(x-2,y+h-1),(x+w-1,y+h-1)]: d.rectangle((px,py,px+2,py+2),fill=c,outline=cd)

SAND=(150,118,78); CRIM=(124,28,32)
def masonry(img,course=22,seed=1):
    """Ashlar joints over a slab: the arena's coursed blocks."""
    a=np.asarray(img).astype(float); hh,ww=a.shape[:2]; r3=np.random.default_rng(seed)
    for k,y in enumerate(range(course,hh-3,course)):
        a[y,:]*=0.74; a[y+1,:]=np.clip(a[y+1,:]+12,0,255)
    for k,y in enumerate(range(0,hh,course)):
        for x in range((k%2)*24+int(r3.integers(8,20)),ww-3,48):
            a[y+2:min(hh,y+course),x]*=0.78
    return Image.fromarray(a.astype(np.uint8))
def laurel(d,cx,cy,r,col,dark):
    """A wreath, open at the top."""
    for sgn in (-1,1):
        for k in range(5):
            an=np.pi/2+sgn*(0.3+k*0.5); x=cx+r*np.cos(an); y=cy+r*np.sin(an)
            tx,ty=-np.sin(an)*sgn*-1,np.cos(an)*sgn*-1; ox,oy=np.cos(an),np.sin(an)
            for (ex,ey) in ((x+ox*1.5+tx*2.5,y+oy*1.5+ty*2.5),(x-ox*1.5+tx*2.5,y-oy*1.5+ty*2.5)):
                d.line((x+1,y+1,ex+1,ey+1),fill=dark,width=3); d.line((x,y,ex,ey),fill=col,width=3)
def travertine(w,h,base):
    im_=stone(w,h,base,rough=0.8); a=np.asarray(im_).copy()
    for _ in range(w*h//170):
        x,y=rng.integers(2,w-3),rng.integers(2,h-3); a[y,x:x+rng.integers(1,4)]=(np.array(base)*0.6).astype(np.uint8)
    return Image.fromarray(a)
def marble(a,key):
    """A likeness as a sun-bleached marble relief: five tones of stone, the ground behind it darker."""
    l=np.round(a.mean(-1)/255*5)/5
    out=np.array([44,38,41.])+(np.array([124,115,110.])-np.array([44,38,41.]))*l[...,None]; out[key]=(36,30,33)  # dim: the playable tiles lead
    out+=(np.random.default_rng(5).random(l.shape)[...,None]-0.5)*10
    return Image.fromarray(np.clip(out,0,255).astype(np.uint8))
def relief(n):
    """Not in the game yet, and no bust drawn: his classic sprite's head and shoulders as a relief."""
    x,y,w=HEADBOX[n]; a=np.asarray(Image.open('art/reference/sheet_warriors.png').convert('RGB').crop((x,y,x+w,y+w))).astype(int)
    return marble(a,np.abs(a-np.array([146,146,156])).sum(-1)<40).resize((TILE,TILE),Image.NEAREST)
def relief_of_bust(path):
    """Not in the game yet, his bust drawn: the bust as a relief (the sky behind him is the ground)."""
    a=np.asarray(Image.open(path).convert('RGB').resize((TILE,TILE),Image.LANCZOS)).astype(int)
    sky=(a[...,2]>a[...,1]+6)&(a[...,0]>a[...,1]+6)&(a.mean(-1)<90)  # the plum storm sky
    return marble(np.clip((a-30)*1.5,0,255),sky)
def plaque(im,d,x,y,w,hh,text,f):
    im.paste(stone(w,hh,(120,80,36),rough=0.5),(x,y)); d.rectangle((x,y,x+w-1,y+hh-1),outline=T['trim_d'])
    if hh>14: d.rectangle((x+2,y+2,x+w-3,y+hh-3),outline=(160,114,56))
    carve(d,(x+w//2,y+hh//2),text,f,(250,220,150),(40,24,12))

def rgba(img): return img.convert('RGBA')
def top_plate():
    """The lintel with the title and the roster wall; the tiles are drawn over it by the screen."""
    im=Image.new('RGBA',(960,212),(0,0,0,0)); d=ImageDraw.Draw(im)
    lw=430; lx=(960-lw)//2; im.paste(stone(lw,32,(56,42,45)),(lx,6)); d.rectangle((lx,6,lx+lw-1,37),outline=T['trim_d'])
    im.paste(meander(lw-2,T['trim'],T['dark']),(lx+1,38)); d.rectangle((lx,37,lx+lw-1,45),outline=T['trim_d'])
    carve(d,(480,21),'CHOOSE YOUR FIGHTER',bold(22),(250,220,150),(20,12,12))  # gilt on the dark slab: 9:1
    for cx in (lx-24,lx+lw+24): laurel(d,cx,24,12,(214,170,84),(40,26,14))
    rx=LEFT+COLS*(TILE+GAP); gw=rx+TILE-LEFT; rh=2*TILE+GAP
    im.paste(masonry(stone(gw+20,rh+20,T['dark'],rough=0.6),course=20),(LEFT-10,TOP-10)); d.rectangle((LEFT-10,TOP-10,LEFT+gw+9,TOP+rh+9),outline=T['trim_d'])
    # the sides are left clear (the owner: "The banners and piller look tacky on the side"): a painted side plate drops
    # in as art/ui/arena/side_l.png and side_r.png, 124 x 154 each (FighterSelect.SIDES)
    return im
def gate(CW,CH=290,empty=False):
    """A seat's arena gate, the arch's opening left clear: the screen draws the wash, the sand and the fighter under it."""
    small=CW<150
    if empty:
        im=masonry(stone(CW,CH,(32,25,29),rough=0.7),seed=CW); return rgba(im)
    im=rgba(masonry(stone(CW,CH,T['stone'],cracks=2),seed=CW)); d=ImageDraw.Draw(im); x=0; CY=0
    m_=10 if small else 24; nx,ny,nw=m_,(26 if small else 30),CW-2*m_; nh=CH-(88 if small else 108); rad=nw//2
    m=Image.new('L',(nw,nh),0); md=ImageDraw.Draw(m); md.ellipse((0,0,nw-1,nw-1),fill=255); md.rectangle((0,rad,nw,nh),fill=255)
    pad=9; m2=Image.new('L',(nw+2*pad,nh+pad),0); m2.paste(m,(pad,pad)); ring=ImageChops.subtract(m2.filter(ImageFilter.MaxFilter(2*pad-1)),m2)
    rs=stone(m2.width,m2.height,T['hi'],rough=0.6); rd=ImageDraw.Draw(rs); ccx,ccy=pad+rad,pad+rad; jc=tuple(int(c*0.6) for c in T['hi'])
    for k in range(13):
        an=np.pi+k*np.pi/12; rd.line((ccx+(rad-1)*np.cos(an),ccy+(rad-1)*np.sin(an),ccx+(rad+pad+1)*np.cos(an),ccy+(rad+pad+1)*np.sin(an)),fill=jc)
    for yy_ in range(ccy+18,m2.height,20): rd.line((0,yy_,m2.width,yy_),fill=jc)
    im.paste(rs,(nx-pad,ny-pad),ring)
    # the opening: clear, with a soft dark lip inside the ring
    inner=ImageChops.subtract(m,m.filter(ImageFilter.MinFilter(3))).point(lambda v:255 if v else 0)  # a hard 1 px lip, the frames' weight
    hole=Image.new('RGBA',(nw,nh),(8,5,9,0)); hole.putalpha(inner); a=im.getchannel('A'); a.paste(0,(nx,ny),m); im.putalpha(a); im.alpha_composite(hole,(nx,ny))
    d=ImageDraw.Draw(im)
    for cx_ in (nx-pad-2,nx+nw-3): im.paste(rgba(stone(pad+5,7,T['hi'],rough=0.4)),(cx_,ny+rad)); d.rectangle((cx_,ny+rad,cx_+pad+4,ny+rad+6),outline=jc)
    ks=12 if small else 16; kx=CW//2; ky=ny-pad-3  # the keystone: a bronze wedge, wider at its head
    d.polygon([(kx-ks//2-2,ky),(kx+ks//2+1,ky),(kx+ks//2-2,ky+ks),(kx-ks//2+1,ky+ks)],fill=(120,80,36),outline=T['trim_d']); d.line((kx-ks//2,ky+1,kx+ks//2-1,ky+1),fill=(196,150,84)); d.line((kx-ks//2,ky+2,kx-ks//2+2,ky+ks-2),fill=(150,104,50))
    by=ny+nh+(8 if small else 12); ph=20 if small else 30; px,pw=(5 if small else 14),CW-(10 if small else 28)
    im.paste(rgba(stone(pw,ph,(120,80,36),rough=0.5)),(px,by)); d.rectangle((px,by,px+pw-1,by+ph-1),outline=T['trim_d']); d.rectangle((px+2,by+2,px+pw-3,by+ph-3),outline=(160,114,56))
    mw=(pw//6)*6-1; im.paste(rgba(meander(mw,T['trim'],(52,40,36))),(px+(pw-mw)//2,CH-11))  # whole keys only, centred
    return im
def niche_parts(nw):
    r4=np.random.default_rng(nw); xs=np.linspace(-1,1,nw)[None,:,None]; sh_=18
    sand=np.array(SAND,float)*(0.62+0.38*np.clip(1-np.abs(xs[:,:,0])**2,0,1))[...,None]*np.ones((sh_,1,1))
    sand+=(r4.random((sh_,nw,1))-0.5)*22; sand[2::5,:,:]*=0.86; sand[0,:,:]+=26
    sand=Image.fromarray((np.round(np.clip(sand,0,255)/6)*6).astype(np.uint8))
    sand=sand.resize((nw//2,sh_//2),Image.NEAREST).resize((nw,sh_),Image.NEAREST)  # 2 px grains: the fighters' scale
    gh=130; ys=np.linspace(0,1,gh)[:,None]; g=np.clip(1-((xs[:,:,0]*1.1)**2+((1-ys)*1.25)**2),0,1)**2
    g=np.repeat(np.repeat(g[::2,::2],2,0),2,1)[:gh,:nw]
    bayer=np.repeat(np.repeat(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0,2,0),2,1); bt=np.tile(bayer,(gh//8+1,nw//8+1))[:gh,:nw]
    glows=[]
    for strength in (0.82,0.91,1.0):  # the torch low, steady, high: the dither's edges move, the tones do not blend
        lv=np.floor(g*strength*4+bt)/4
        glow=np.zeros((gh,nw,4),np.uint8); glow[...,:3]=(255,150,60); glow[...,3]=(np.clip(lv,0,1)*0.36*255).astype(np.uint8); glows.append(Image.fromarray(glow,'RGBA'))
    return sand,glows
def disc(r,rim):
    """A coin's rim (bronze, beaded) or its enamel (grey, tinted by the screen)."""
    n=2*r+3; im=Image.new('RGBA',(n,n),(0,0,0,0)); d=ImageDraw.Draw(im); c=r+1
    if rim:
        d.ellipse((c-r,c-r,c+r,c+r),fill=(84,54,24),outline=(22,14,20)); d.ellipse((c-r+1,c-r+1,c+r-1,c+r-1),outline=(214,170,84))
        k_=12 if r>12 else 10
        for k in range(k_): an=k*2*np.pi/k_; d.point((c+round((r-2.5)*np.cos(an)),c+round((r-2.5)*np.sin(an))),fill=(250,226,160))
        q=r-4; d.ellipse((c-q,c-q,c+q,c+q),fill=(0,0,0,0))
    else:
        q=r-4; d.ellipse((c-q,c-q,c+q,c+q),fill=(196,196,196),outline=(98,98,98)); d.arc((c-q+1,c-q+1,c+q-1,c+q-1),200,300,fill=(255,255,255))
    return im
def seal(R_):
    n=2*R_+12; im=Image.new('RGBA',(n,n),(0,0,0,0)); d=ImageDraw.Draw(im); c=n//2
    for k in range(9): an=k*0.7; d.ellipse((c-R_-3+np.cos(an)*2,c-R_-3+np.sin(an)*2,c+R_+3+np.cos(an)*2,c+R_+3+np.sin(an)*2),fill=(150,150,150))
    d.ellipse((c-R_,c-R_,c+R_,c+R_),fill=(208,208,208),outline=(104,104,104)); d.arc((c-R_+1,c-R_+1,c+R_-1,c+R_-1),190,290,fill=(255,255,255)); return im
# The small letters: a 5 x 7 pixel face for everything under 12 px (Cinzel falls apart there). "cpu" are 3 px wide, for a coin.
GLYPHS={
'A':".###.|#...#|#...#|#####|#...#|#...#|#...#",'B':"####.|#...#|#...#|####.|#...#|#...#|####.",'C':".####|#....|#....|#....|#....|#....|.####",
'D':"####.|#...#|#...#|#...#|#...#|#...#|####.",'E':"#####|#....|#....|####.|#....|#....|#####",'F':"#####|#....|#....|####.|#....|#....|#....",
'G':".####|#....|#....|#.###|#...#|#...#|.####",'H':"#...#|#...#|#...#|#####|#...#|#...#|#...#",'I':"#####|..#..|..#..|..#..|..#..|..#..|#####",
'J':"..###|....#|....#|....#|....#|#...#|.###.",'K':"#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#",'L':"#....|#....|#....|#....|#....|#....|#####",
'M':"#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#",'N':"#...#|##..#|#.#.#|#.#.#|#..##|#...#|#...#",'O':".###.|#...#|#...#|#...#|#...#|#...#|.###.",
'P':"####.|#...#|#...#|####.|#....|#....|#....",'Q':".###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#",'R':"####.|#...#|#...#|####.|#.#..|#..#.|#...#",
'S':".####|#....|#....|.###.|....#|....#|####.",'T':"#####|..#..|..#..|..#..|..#..|..#..|..#..",'U':"#...#|#...#|#...#|#...#|#...#|#...#|.###.",
'V':"#...#|#...#|#...#|#...#|#...#|.#.#.|..#..",'W':"#...#|#...#|#...#|#.#.#|#.#.#|##.##|#...#",'X':"#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
'Y':"#...#|#...#|.#.#.|..#..|..#..|..#..|..#..",'Z':"#####|....#|...#.|..#..|.#...|#....|#####",
'0':".###.|#...#|#..##|#.#.#|##..#|#...#|.###.",'1':"..#..|.##..|..#..|..#..|..#..|..#..|.###.",'2':".###.|#...#|....#|...#.|..#..|.#...|#####",
'3':"####.|....#|....#|.###.|....#|....#|####.",'4':"...#.|..##.|.#.#.|#..#.|#####|...#.|...#.",'5':"#####|#....|####.|....#|....#|#...#|.###.",
'6':".###.|#....|#....|####.|#...#|#...#|.###.",'7':"#####|....#|...#.|..#..|..#..|..#..|..#..",'8':".###.|#...#|#...#|.###.|#...#|#...#|.###.",
'9':".###.|#...#|#...#|.####|....#|....#|.###.",'?':".###.|#...#|....#|...#.|..#..|.....|..#..",'!':"..#..|..#..|..#..|..#..|..#..|.....|..#..",
'-':".....|.....|.....|#####|.....|.....|.....",':':".....|..#..|.....|.....|.....|..#..|.....",',':".....|.....|.....|.....|..#..|..#..|.#...",'/':"....#|....#|...#.|..#..|.#...|#....|#....",'.':".....|.....|.....|.....|.....|.....|..#..","'":"..#..|..#..|.....|.....|.....|.....|.....",
' ':".....|.....|.....|.....|.....|.....|.....",
'c':".....|.##..|#....|#....|#....|.##..|.....",'p':".....|##...|#.#..|##...|#....|#....|.....",'u':".....|#.#..|#.#..|#.#..|#.#..|###..|.....",
}
GLYPHS.update({'+':'.....|..#..|..#..|#####|..#..|..#..|.....','%':'##..#|##.#.|...#.|..#..|.#...|.#.##|#..##'})
ORDER="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!-.' cpu:,/+%"
def font_atlas():
    im=Image.new('RGBA',(6*len(ORDER),7),(0,0,0,0)); p=im.load()
    for k,ch in enumerate(ORDER):
        for y,row in enumerate(GLYPHS[ch].split('|')):
            for x,c in enumerate(row):
                if c=='#': p[k*6+x,y]=(255,255,255,255)
    return im
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); made={}
    def save(n,img): img.save(OUT+n+'.png'); made[n]=img.size
    save('top',top_plate())
    save('font_5x7',font_atlas())
    for w in (216,108):
        save(f'gate_{w}',gate(w)); save(f'gate_empty_{w}',gate(w,empty=True)); s_,g_=niche_parts(w-(48 if w>150 else 20)); save(f'sand_{w}',s_); [save(f'glow_{w}_{k}',g) for k,g in enumerate(g_)]
    tl=stone(TILE,TILE,(42,33,36),rough=0.6); dl=ImageDraw.Draw(tl); dl.rectangle((4,4,TILE-5,TILE-5),outline=(26,20,23)); dl.line((5,TILE-5,TILE-5,TILE-5),fill=(60,48,50)); dl.line((TILE-5,5,TILE-5,TILE-5),fill=(60,48,50)); save('tile_locked',tl); save('tile_random',stone(TILE,2*TILE+GAP,(84,30,34),rough=0.7))
    save('plaque_small',stone(TILE,12,(120,80,36),rough=0.5))
    for n in HEADBOX: save('relief_'+n,relief(n))
    for f in sorted(g for g in os.listdir('art/ui/raw/portraits') if not g.endswith('_old.png')):  # the playable fighters' tiles, cut once from the 420 px raws
        if f.endswith('.png'): save('relief_'+f[:-4],relief_of_bust('art/ui/raw/portraits/'+f))
        if f.endswith('.png'): save('tile_'+f[:-4],Image.open('art/ui/raw/portraits/'+f).convert('RGB').resize((TILE,TILE),Image.LANCZOS).quantize(48,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGB'))
    for r in (8,11,15): save(f'coin_rim_{r}',disc(r,True)); save(f'coin_face_{r}',disc(r,False))
    # the theme's 9-slice boxes (art/ui/tempest_theme.tres, Tempest.box): 24 px, margins 6; the panel 48 px, margins 8
    def box(n,face,edge,inner=None,rough=0.0):  # flat faces: a stretched centre would smear any grain
        b=stone(n,n,face,rough=rough); d=ImageDraw.Draw(b); d.rectangle((0,0,n-1,n-1),outline=(18,12,12)); d.rectangle((1,1,n-2,n-2),outline=edge)
        if inner: d.rectangle((2,2,n-3,n-3),outline=inner)
        return b
    save('box_button',box(24,(46,36,39),T['trim_d']))                       # dark stone, dark bronze edge
    save('box_button_hover',box(24,(120,80,36),GOLD,(150,104,50)))          # a bronze plaque in a gold outline
    save('box_button_pressed',box(24,(100,66,30),GOLD,(84,54,24)))          # the same, struck darker
    save('box_field',box(24,T['dark'],T['trim_d']))               # the dark wall: lists, grids, text fields
    save('box_panel',box(48,T['stone'],T['trim'],rough=0.7))                # a sandstone slab in a bright bronze line
    save('box_panel_off',box(48,(38,30,33),T['trim_d'],rough=0.5))          # an inactive or empty panel
    assert made['top']==(960,212) and made['gate_216']==(216,290) and made['gate_108']==(108,290) and made['sand_216']==(168,18) and made['sand_108']==(88,18), made
    print('written',len(made),'pieces')
