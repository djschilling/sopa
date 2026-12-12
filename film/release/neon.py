from timing import *
from pathlib import Path
from PIL import Image,ImageChops,ImageFilter,ImageDraw,ImageFont
import numpy as np
from concurrent.futures import ProcessPoolExecutor
import os
ROOT=Path(__file__).resolve().parent
os.chdir(ROOT)
W,H=3840,2160
rows=(ROOT.parents[1]/'ios/SOPA/levels/100.lv').read_text().splitlines()[5:9]
def sprite(name):
    im=Image.open('assets/'+name+'.png').convert('RGBA')
    out=Image.new('RGB',im.size)
    out.paste(im,mask=im.getchannel(3))
    return out
tex={k:sprite(k) for k in 'acgeiu'}
border=sprite('borders').resize((826,826),Image.Resampling.BICUBIC)
entrance=sprite('bordersStart').transpose(Image.Transpose.FLIP_LEFT_RIGHT)
exitgate=sprite('bordersFinish').transpose(Image.Transpose.ROTATE_90)
yy,xx=np.mgrid[0:270,0:480].astype('f')
r=np.exp(-((xx-331)**2+(yy-121)**2)/24800)
bg=Image.fromarray(np.uint8(np.stack((2+r*4,4+12*r,10+19*r),axis=2))).resize((W,H))
def ink(pic,k):
    return pic if k>=1 else pic.point(lambda v:v*k)
def layer(t):
    sheet=Image.new('RGB',(960,960))
    tiles=Image.new('RGB',(800,800))
    for j,row in enumerate(rows):
        for i,k in enumerate(row[1:5]):
            if k=='o':continue
            u=.125+.058*(3-i+j)
            light=ease(u,u+.11,t)
            pos=i*200+(round(move(t)*200) if j==2 else 0)
            tiles.paste(ink(tex[k],light),(pos,j*200))
    sheet.paste(tiles,(80,80))
    board=Image.new('RGB',sheet.size)
    board.paste(ink(border,ease(.08,.27,t)),(67,67))
    gates=Image.new("RGB",sheet.size)
    gates.paste(ink(entrance,ease(0,.1,t)),(690,80))
    gates.paste(ink(exitgate,ease(.38,.52,t)),(680,690))
    return ImageChops.screen(sheet,ImageChops.screen(board,gates))
def project(sheet,t):
    w,x,y=old(t)
    z=w*200/W
    return sheet.transform((W,H),Image.Transform.AFFINE,(z,0,480+x*200-z*W/2,0,z,480-y*200-z*H/2),Image.Resampling.BICUBIC)
def typography(t,pic):
    def write(txt,y,size,weight,a,clr):
        if a<=0:return
        font=ImageFont.truetype('/System/Library/Fonts/SFNS.ttf',2*size)
        font.set_variation_by_name(weight)
        box=font.getbbox(txt)
        x=int(990-(box[2]+box[0])/2-188*ease(1.48,1.94,t))
        y=int(2*y-(box[3]+box[1])/2+80*(1-a))
        ImageDraw.Draw(pic).text((x,y),txt,font=font,fill=tuple(round(c*a) for c in clr))
    fade=1-ease(1.52,1.89,t)
    write('2014',482,244,'Bold',fade*ease(.08,.37,t),(249,252,255))
    write('It started with a puzzle.',657,55,'Medium',fade*ease(.29,.54,t),(174,219,232))
def render(i):
    t=i/FPS
    # Sub-frame samples on the push-in to soften fast-moving highlights.
    if 97<=i<=146:
        pic=project(layer(t-.005),t-.005)
        for n,delta in enumerate([0,.005]):
            pic=Image.blend(pic,project(layer(t+delta),t+delta),1/(n+2))
    else:pic=project(layer(t),t)
    mini=pic.resize((480,270),Image.Resampling.BILINEAR)
    bloom=ImageChops.add(ink(mini.filter(ImageFilter.GaussianBlur(4)),.43),ink(mini.filter(ImageFilter.GaussianBlur(18)),.39))
    pic=ImageChops.screen(pic,ImageChops.add(bg,bloom.resize((W,H))))
    typography(t,pic)
    pic.save('build/old/%03d.png'%i,compress_level=2)
    return i
if __name__=='__main__':
    with ProcessPoolExecutor(3) as pool:
        for i in pool.map(render,range(0,164,2)):
            if not i%20: print(i,flush=True)
