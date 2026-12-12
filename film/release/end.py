from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from devices import *
setting('FFE8C5')
iphone,_=device('imenu',1.984)
droid,_=device('learn',2.165)
blocks=[]
for i,(ch,h,a) in enumerate(zip('SOPA',['FF7545','FFCB36','46D7BA','C1A1FF'],[.15,-.055,.06,-.12])):
    root=group(ch,(0,0,0),(.24,.09*(-1)**i,a))
    block(root,(0,0,0),.985,.39,h,.198,.064)
    label(root,ch,(0,0,.197),.53,.018)
    blocks.append(root)
deco=[]
for j,(x,y,r,h) in enumerate([(-4.32,2.15,.122,'46D7BA'),(-1.61,2.24,.093,'FF7545'),(-.33,-2.04,.118,'FFC337'),(-4.58,-1.74,.083,'AC80F9'),(4.79,2.37,.125,'FF7545'),(1.38,-2.59,.097,'46D7BA')]):
    deco.append((ball(None,(x,y,.15),r,h),x,y))
for j,(x,y,k) in enumerate([(-5.41,-.92,'u'),(-2.87,3.3,'c'),(5.33,-2.91,'g')]):
    obj=group("Corner",(x,y,0),(.32,.23,.55));tile(obj,0,0,k,j==0);deco.append((obj,x,y))
def pose(t):
    cam.data.ortho_scale=11.11-.46*s5(44.26,47.62,t)
    settle=1-e(46.43,47.59,t)
    for j,p in enumerate((droid,iphone)):
        a=s5(44.02+.122*j,45.10+.122*j,t)
        p.location=(3.52-2.19*j+6*(1-a),(-.155+.29*j)+.043*sin(t*2+j)*settle+1.2*(1-a),.28+j*.69)
        p.rotation_euler=(.08+.38*(1-a),-.19+.34*j+.023*sin(t*2+j)*settle+.75*(1-a),-.1+.193*j-.4*(1-a))
    for i,k in enumerate(blocks):
        tt=t-43.98-.0833*i
        f=e(0,.52,tt)
        size(k,pop(tt,.58))
        k.location=(-2.33+(i-1.5)*1.06,.76+.165*(i%2)+.55*(1-f),.14+1.48*(1-f))
        k.rotation_euler=(.21+1.32*(1-f),.109*(-1)**i+.5*(1-f),[.15,-.055,.06,-.12][i]+1.8*(1-f))
    for i,(ob,x,y) in enumerate(deco):
        ob.location.x=x+.09*cos(t*2.7+i)*settle
        ob.location.y=y+.12*sin(t*2.6+i)*settle
        ob.rotation_euler.z=.52+.23*sin(t*2+i)*settle
        size(ob,pop(t-44.29-i*.075,.53))
render(44,48,pose)
