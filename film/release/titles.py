from motion import *
from PIL import Image,ImageDraw,ImageFont,ImageChops
from functools import lru_cache
import os,sys
from concurrent.futures import ProcessPoolExecutor
folder=DIR/'build/cg'
finish=DIR/'build/edit'
finish.mkdir(parents=True,exist_ok=True)
fontdir=repo/'android/app/src/main/res/font'
ink='#38203f'
green='#00776a'
white='#fff9ed'
honey='#ffbf22'
@lru_cache(None)
def font(pt,bold):
    return ImageFont.truetype(str(fontdir/f'nunito_{bold}.ttf'),pt)
def fadecol(frame,color,v):
    return Image.blend(frame,Image.new('RGB',frame.size,color),v)
def compose(n,proof=False):
    t=n/fps
    dst=finish/f'{n:04d}.jpg'
    if proof:
        pic=Image.open(DIR/'build'/'qa'/f'{n:04d}.jpg').convert('RGB').resize((1920,1080))
    elif n<150:
        pic=Image.open(DIR/'build/final'/f'{n*2:03d}.png').convert('RGB')
    else:
        pic=Image.open(folder/f'{n:04d}.jpg').convert('RGB')
    if not proof and pic.size!=(3840,2160):raise RuntimeError('Unexpected frame dimensions: %s, %s'%(n,pic.size))
    factor=pic.width//1920
    draw=ImageDraw.Draw(pic,'RGBA')
    def put(msg,x,y,pt,col,a,b,bold=1000,width=812,delay=.0,travel=44,fade=.21):
        u=s5(a+delay,a+delay+fade,t);v=s5(b-fade*.84,b,t)
        alpha=max(0,u-v)
        if alpha<=0:return
        x*=factor;y*=factor;pt*=factor;width*=factor;travel*=factor
        f=font(pt,bold)
        if f.getlength(msg)>width:f=font(int(pt*width/f.getlength(msg)),bold)
        L,T,R,B=f.getbbox(msg)
        rgb=tuple(bytes.fromhex(col[1:]))
        loc=(round(x-(L+R)/2),round(y-(B+T)/2+travel*((1-u)**2-v**2)))
        if alpha>.998:draw.text(loc,msg,font=f,fill=rgb)
        else:
            layer=Image.new('L',(R-L+12,B-T+12))
            ImageDraw.Draw(layer).text((6-L,6-T),msg,font=f,fill=round(255*alpha))
            xy=(loc[0]+L-6,loc[1]+T-6)
            pic.paste(rgb,(*xy,xy[0]+layer.width,xy[1]+layer.height),layer)
    def title(msg,y,pt,col,a,b,x=507,**kw):
        put(msg,x,y,pt,col,a,b,**kw)
    if 5<=t<11:
        title('Two gates.',416,146,ink,5.46,7.13)
        title('One path.',584,146,green,5.72,7.21)
        title('Slide a row',403,125,ink,7.21,9.43)
        title('or column.',546,125,ink,7.31,9.49)
        title('Connect every pipe.',710,70,green,7.96,9.56,bold=900)
    if 11<=t<18:
        title('100 levels.',376,152,ink,14.04,16.71,x=474,width=760)
        title('300 stars.',552,152,'#ac400c',14.18,16.75,x=474,width=770)
        title('Can you earn them all?',735,65,ink,14.5,16.79,x=474,bold=900)
    if 18<=t<25:
        title('A new puzzle.',443,125,ink,18.28,20.23,x=505)
        title('Every day.',608,135,green,18.48,20.31,x=505)
        title('One puzzle for everyone.',970,78,ink,20.71,23.13,x=960,width=1450)
        title('Share your',526,114,ink,23.21,24.81)
        title('result.',679,136,green,23.33,24.85)
    if 25<=t<32:
        title('SOPA Blitz',396,128,white,25.89,27.72,x=609)
        title('20 seconds',562,116,honey,26.06,27.77,x=573)
        title('on the clock.',685,90,white,26.17,27.8,x=573,bold=900)
        title('Solve puzzles.',403,109,white,27.79,29.52,x=591)
        title('Earn time.',567,136,honey,27.95,29.57,x=591)
        title('+5s',738,100,'#69f4c7',28.71,29.57,x=573,fade=.12)
        title('Perfect combo',387,102,white,29.58,30.78,x=573)
        title('×2',606,222,honey,29.61,30.78,x=573,fade=.105)
        title('45 pts  ·  ×3',598,130,honey,30.77,31.65,x=573,fade=.102)
        title('New high score!',387,96,white,30.77,31.65,x=573,fade=.12)
    if 32<=t<44:
        times=[32,33.266,34.266,35.266,36.266,37.266,38.31]
        j=min(5,sum(t>=x for x in times[1:]))
        c=[ink,'#652e60',white,'#55260f','#0f304e','#ffe391'][j]
        a=[green,'#a23067','#56efd6','#85340f','#005ba8','#ffbf39'][j]
        title('Six designs.',397,119,c,32.49,38.22,x=513)
        title(['Classic','Pastel','Night','Wood','Transit','Gold'][j],583,149,a,times[j]+(.48 if not j else 0),times[j+1],x=513,fade=.135,travel=23)
        f=e(32.55,32.83,t)*(1-e(38.01,38.29,t))
        for i,h in enumerate(['#ff7141','#fd9acc','#373963','#a9622e','#168ee4','#ffb900']):
            x,y=(513+(i-2.5)*82)*factor,753*factor
            r=(28 if i==j else 19)*f*factor
            if r>0:
                if i==j:draw.ellipse((x-r-7*factor,y-r-7*factor,x+r+7*factor,y+r+7*factor),outline=c,width=4*factor)
                draw.ellipse((x-r,y-r,x+r,y+r),h)
        title('Level 100',468,94,'#fcbe46',38.28,39.31,x=429,width=655,fade=.15)
        title('One move left.',615,96,white,38.37,39.38,x=429,width=715,fade=.14)
        title('Connected!',674,116,white,42.50,43.89,x=531)
    if 44<=t:
        title('Two gates. One path.',626,72,ink,44.86,49,x=543,bold=900,width=810)
        title('sopaapp.com',803,104,green,45.12,49,x=543)
    # A two-colour lightning edge turns the calendar mint into Blitz purple.
    def ribbon(start,stop,lag,col,dx,zig=0):
        if not start<t<stop+lag:return
        x=-700+s5(start,stop,t)*3320
        y=-700+s5(start+lag,stop+lag,t)*3320
        def edge(at):
            return [(round(factor*(at+k*dx+off*zig)),round(1080*factor*k)) for k,off in ((0,0),(.46,0),(.46,1),(1,1))]
        draw.polygon(edge(y)+edge(x)[::-1],fill=col)
    if 24.64<t<25.32:
        ribbon(24.64,25.03,.144,'#fdb52c',-460,185)
        ribbon(24.69,25.08,.129,'#5a379d',-460,185)
        ribbon(24.715,25.108,.116,'#271b4d',-460,185)

    if 31.83<t<32.12:
        f=1-abs(t-32)/(.17 if t<32 else .12)
        pic=fadecol(pic,'#ffecbc',f*f*.51)
    if 43.62<t<44.50:
        ribbon(43.68,44.08,.199,'#fba11e',380)
        ribbon(43.76,44.16,.19,'#ffcc51',380)
        ribbon(43.87,44.30,.16,'#ffe9c2',380)
    if proof:
        pic.thumbnail((672,378))
        pic.save(DIR/'build'/'proof'/f'{n:04d}.jpg',quality=95)
        return n
    pic.save(dst,quality=99,subsampling=0)
    return n
if __name__=='__main__':
    if sys.argv[1:]==['proof']:
        (DIR/'build'/'proof').mkdir(exist_ok=True)
        for f in (DIR/'build'/'qa').glob('[0-9][0-9][0-9][0-9].jpg'):compose(int(f.stem),True)
        sys.exit()
    todo=[int(x) for x in sys.argv[1:]] or range(1440)
    with ProcessPoolExecutor(5) as pool:
        for i in pool.map(compose,todo,chunksize=5):
            if i%150==0:print(i,flush=True)
