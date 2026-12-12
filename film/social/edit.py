"""Social edits. Times refer to the unlettered SOPA scene rigs, in seconds."""
from pathlib import Path
import math,sys,os
from functools import lru_cache
from concurrent.futures import ProcessPoolExecutor
from PIL import Image,ImageFont,ImageDraw,ImageFilter
import subprocess as sp
from math import sin,cos,pi
here=Path(__file__).resolve().parent
src=here.parent/'release'
out=here.parent/'SOPA-Social'
work=here/'build'
os.chdir(here)
names={
 'reel':'01-SOPA-Reels-TikTok-Shorts-24s',
 'story':'02-SOPA-Stories-Status-15s',
 'feed':'03-SOPA-Instagram-Facebook-Feed-20s',
 'square':'04-SOPA-X-Threads-Bluesky-12s',
 'origin':'05-SOPA-LinkedIn-YouTube-26s'}
edits={
 'reel':[(6,10),(13,16),(18,20),(26,31),(32,38),(44,48)],
 'story':[(32,43),(44,48)],
 'feed':[(6,10),(13,16),(18,20),(25,32),(44,48)],
 'square':[(6,10),(13,15),(18,20),(44,48)],
 'origin':[(0,16),(38,48)]}
sizes={'reel':(1080,1920),'story':(1080,1920),'feed':(1080,1350),'square':(1080,1080),'origin':(1920,1080)}
gates={'reel':(180,0,1260,1920),'story':(180,0,1260,1920),'feed':(120,180,1320,1680),'square':(10,216,1430,1636)}
fontbase=here.parents[1]/'android/app/src/main/res/font'
ink='#38203f';mint='#027568';white='#fff9ed';gold='#ffc330'
cols=['#ff7141','#fd9acc','#373963','#a9622e','#168ee4','#ffb900']
def ease(a,b,x):
    r=min(1.,max(0.,(x-a)/(b-a)))
    return r*r*(3-2*r)
@lru_cache(None)
def font(pt,bold):
    return ImageFont.truetype(str(fontbase/f'nunito_{bold}.ttf'),pt)
@lru_cache(40)
def logo(width):
    raw=Image.open(work/'mark.png').convert('RGBA')
    raw=raw.crop(raw.getbbox())
    raw=raw.resize((width,round(width*raw.height/raw.width)),Image.Resampling.LANCZOS)
    shadow=Image.new("RGBA",(raw.width+42,raw.height+42),(54,17,28,0))
    shadow.paste((54,17,28,74),(21,28,21+raw.width,28+raw.height),raw.getchannel('A'))
    shadow=shadow.filter(ImageFilter.GaussianBlur(8))
    shadow.alpha_composite(raw,(21,21))
    return shadow
def mark(pic,x,y,w):
    m=logo(w);pic.paste(m,(round(x-m.width/2),round(y-m.height/2)),m)
def txt(pic,text,x,y,pt,col,width,alpha=1,bold=1000):
    if alpha<.007:return
    f=font(pt,bold)
    if f.getlength(text)>width:f=font(int(pt*width/f.getlength(text)),bold)
    l,u,r,b=f.getbbox(text)
    loc=(round(x-(l+r)*.5),round(y-(u+b)*.5+25*(1-alpha)**2))
    ImageDraw.Draw(pic,'RGBA').text(loc,text,font=f,fill=tuple(bytes.fromhex(col[1:]))+(round(255*alpha),))
def strip(pic,token,t,cover=False):
    x=698
    def line(msg,y,pt,c,a=-1,z=99,w=844,weight=1000):
        opacity=1 if cover else ease(a,a+.134,t)*(1-ease(z-.126,z,t))
        txt(pic,msg,x,y,pt,c,w,opacity,weight)
    def pair(top,bottom,a,b,c=ink,d=mint,p=103,q=103,y=338):
        line(top,y,p,c,a,b)
        line(bottom,y+116,q,d,a+.046,b)
    if t<10:
        if token=='feed':pair('Can you solve it','in one move?',0,7.52)
        elif token=='square':pair('Two gates.','One move.',0,7.52,p=113,q=119)
        else:pair('Which row','would you slide?',0,7.52,p=112,q=102)
        pair('Slide left.', 'Connect the pipes.',7.52,9.37,p=113,q=83)
        line('Three stars!',323,98,ink,9.37,10.18)
    elif t<16:
        pair('100 levels.','300 stars.',13.72,16.08,ink,'#a13e0c',110,106,329)
    elif t<20:
        pair('A new puzzle.', 'Every day.',17.99,20.07,ink,mint,101,114)
    elif t<32:
        line('SOPA Blitz',374,124,white,25.0,27.67)
        line('20 seconds',486,85,gold,25.84,27.67)
        pair('Solve puzzles.', 'Earn time.',27.67,29.52,white,gold,93,105,334)
        pair('Perfect combo', '×2',29.52,30.75,white,gold,92,136,319)
        if token=='feed':pair('45 points', '×3 combo',30.75,32.15,white,gold,106,109,325)
    elif t<44:
        j=sum(t>=a for a in (33.266,34.266,35.266,36.266,37.266))
        c=[ink,'#602858',white,'#55260f','#0f304e','#ffe391'][j]
        d=[mint,'#a23067','#62f2db','#85340f','#005ba8',gold][j]
        if t<38.10:
            line('Level 100' if token=='story' else 'Six designs.',293,78,c,31.5,38.10)
            line(['Classic','Pastel','Night','Wood','Transit','Gold'][j],409,118,d,31.6,38.10)
            r=ease(37.99,38.10,t)
            draw=ImageDraw.Draw(pic)
            for k,h in enumerate(cols):
                h1=(22 if k==j else 14)*(1-r);xx=x+(k-2.5)*64
                if k==j:draw.ellipse((xx-h1-6,504-h1-6,xx+h1+6,504+h1+6),outline=c,width=3)
                draw.ellipse((xx-h1,504-h1,xx+h1,504+h1),fill=h)
        elif t<40.55:
            pair('One move left.', 'Can you see it?',38.10,40.55,gold,white,95,85,301)
        elif t>42.23:line('Connected!',278,102,white,42.23,44.08)
    else:
        line('Play the daily puzzle',1405,57,ink,44.83,49,w=744,weight=900)
        line('sopaapp.com',1497,92,mint,45.0,49,w=741)
    if (t<9.31 or 13.94<t<20 or 32<=t<38) and not cover:
        scale=1
        if t<10:scale=1-ease(9.13,9.31,t)
        if 13<t<16:scale=ease(14.03,14.33,t)
        if t>37.8:scale=1-ease(37.8,38,t)
        if scale>.06:mark(pic,699,1488,round(244*scale))
def wide(f):
    if f<24:f=14+round(f*10/24)
    if f<150 or f>=1260:
        return Image.open(src/'build/edit'/f'{f:04d}.jpg').resize((1920,1080),Image.Resampling.LANCZOS)
    pic=Image.open(src/'build/cg'/f'{f:04d}.jpg').resize((1920,1080),Image.Resampling.LANCZOS)
    t=f/30
    def put(msg,x,y,pt,c,a,z,width=790):
        txt(pic,msg,x,y,pt,c,width,ease(a,a+.17,t)*(1-ease(z-.128,z,t)))
    if 5<=t<11:
        put('I built SOPA',490,413,126,ink,5.55,7.66)
        put('for Android.',490,568,126,mint,5.66,7.71)
        put('Then I put it',492,409,119,ink,7.71,9.39)
        put('aside for years.',492,567,110,mint,7.80,9.44)
    elif 11<=t<16:
        put('Rebuilt with AI.',468,446,101,ink,13.89,16.12,773)
        put('iOS and Android.',468,594,100,mint,13.98,16.13,779)

    elif 38<=t<44:
        put('Level 100',419,421,111,gold,38,39.47,713)
        put('is still the same.',419,557,89,white,38.04,39.48,710)

    return pic
def timeline(token):
    return [f for a,b in edits[token] for f in range(30*a,30*b)]
def wipe(pic,f,token):
    # The leading and trailing edges belong to the same wipe across both shots.
    w,h=pic.size
    for (a,b),(c,d) in zip(edits[token],edits[token][1:]):
        if c not in (25,26,32,44,38):continue
        rel=f-30*(c if f>=30*c else b)
        if abs(rel)>6:continue
        colors=('#ffba29','#6141ac','#271b4d') if c in (25,26) else ('#f39c25','#ffcf4c','#ffe8c5')
        draw=ImageDraw.Draw(pic)
        for j,col in enumerate(colors):
            def points(z):
                edge=(-.45+1.9*ease(-5.6,0,z))*w
                return [(round(edge+xx*w),round(yy*h)) for xx,yy in ((.15,0),(-.04,.46),(.095,.46),(-.19,1))]
            draw.polygon(points(rel+1.65-j*.72)+points(rel-5.67-j*.68)[::-1],fill=col)
    return pic
def compose(job):
    token,f,proof=job
    if token=='origin':pic=wide(f)
    else:
        pic=Image.open(work/('test' if proof else 'cg')/f'{f:04d}.jpg').convert('RGB')
        if proof:pic=pic.resize((1440,1920))
        assert pic.size==(1440,1920)
        strip(pic,token,f/30)
        pic=pic.crop(gates[token]).resize(sizes[token],Image.Resampling.LANCZOS)
    wipe(pic,f,token)
    if proof:
        pic.thumbnail((360,420))
        pic.save(work/f'proof/{token}-{f:04d}.jpg',quality=95)
    else:
        dst=work/token/f'{offsets[token][f]:04d}.jpg'
        pic.save(dst,quality=98,subsampling=0)
offsets={tok:{f:k for k,f in enumerate(timeline(tok))} for tok in edits}
if __name__=='__main__':
    args=sys.argv[1:]
    proof=args[0]=='test'
    if proof:(work/'proof').mkdir(exist_ok=True)
    for token in (args[1:] if proof else args):
        (work/token).mkdir(exist_ok=True)
        frames=timeline(token)
        if proof:
            frames=[f for f in frames if ((token=='origin' and f in (22,183,251,439,1162,1299,1400)) or (token!='origin' and (work/'test'/f'{f:04d}.jpg').exists()))]
        with ProcessPoolExecutor(5) as pool:
            list(pool.map(compose,((token,f,proof) for f in frames),chunksize=4))
        print(token,len(frames),flush=True)
