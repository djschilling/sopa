"""A short, curved light front joins the original neon sprites and the Cycles shot."""
from pathlib import Path
from PIL import Image
import numpy as np
from concurrent.futures import ProcessPoolExecutor
import os,subprocess,sys
from timing import FPS
base=Path(__file__).resolve().parent
os.chdir(base)
build=base/'build'
def frame(i):
    name=f'{i:03d}.png'
    old=build/'old'/name
    new=build/'new'/name
    dst=build/'final'/name
    if dst.is_symlink() or dst.exists():dst.unlink()
    if i<136 or i>163:
        dst.symlink_to(os.path.relpath(old if i<136 else new,dst.parent))
        return
    a=np.asarray(Image.open(old),np.float32)
    b=np.asarray(Image.open(new),np.float32)
    h,w=a.shape[:2]
    # The advance runs from the leading edge of the moving row across the bend.
    y,x=np.ogrid[0:h,0:w]
    x=x.astype('f')/w
    y=y.astype('f')/h
    p=(i-135)/29
    d=(1.74*p-.39-x+.25*(y-.5)-.28*(y-.5)**2)
    fac=np.clip(.5+d/.159,0,1)
    fac=(fac*fac*(3-2*fac))[:,:,None]
    mixed=a*(1-fac)+b*fac
    glow=lambda r:np.exp(-(d/r)**2)[:,:,None]
    light=glow(.027)*np.array([220,250,255],dtype='f')+glow(.12)*np.array([62,134,170],dtype='f')
    hot=glow(.0065)*np.array([95,148,185],dtype='f')
    mixed+=light*(1-mixed/310)+hot
    gate=4*p*(1-p)
    mixed+=gate**6*a*.17
    Image.fromarray(mixed.clip(0,255).astype('uint8')).save(dst,compress_level=1)
if __name__=='__main__':
    with ProcessPoolExecutor(2) as pool:list(pool.map(frame,range(0,5*FPS,2)))
    for i in range(0,5*FPS,2):
        if not (build/'final'/f'{i:03d}.png').is_file():raise RuntimeError('Missing frame %d'%i)
