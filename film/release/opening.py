import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from studio import *
floor()
board=tray()
gate(board,2.05,1.5);gate(board,1.5,-2.05,True)
for k,ch in enumerate(play(100)[0][1]):tile(board,k%4-1.5,1.5-k//4,ch,k==3)
disk(board,(1.02,1.5,.51),.098,.124,'00594D')
disk(board,(1.02,1.5,.575),.072,.022,'58E1BF')
logo=group('Title',(0,0,0),(0,0,0))
for i,(ch,h,a) in enumerate(zip('SOPA',['FF7545','FFCB36','46D7BA','C1A1FF'],[.15,-.055,.06,-.12])):
    root=small(logo,ch,(-2.39+(i-1.5)*.995,.35+(i%2)*.16,.11+(.1 if i==1 else 0)))
    root.rotation_euler=(.24,.09*(-1)**i,a)
    block(root,(0,0,0),.95,.36,h,.198,.064)
    label(root,ch,(0,0,.182),.51,.018)
label(logo,'2026',(-2.39,-.63,.02),.39,.005)
for x,y,z,r,h in [(-3.9,1.62,-.09,.135,'46D7BA'),(-1.3,1.49,.12,.079,'FF7545'),(-.64,-1.47,-.15,.106,'FFC337'),(-3.36,-1.62,-.39,.082,'AC80F9'),(4.54,1.95,-.32,.114,'FF7545'),(.19,-2.32,-.1,.07,'46D7BA')]:ball(logo,(x,y,z),r,h)
for loc,rot,k,live in [((-4.88,-1.71,.19),(.15,.55,.42),'u',True),((-2.38,2.77,.16),(-.21,.38,-.50),'c',False),((4.99,-2.76,.15),(.39,-.34,-.48),'c',False)]:
    obj=small(logo,'Rand',loc);obj.rotation_euler=rot;tile(obj,0,0,k,live)
# The floating props use the same order and motion as the 60 fps intro.
props=[o for o in s.objects if o.parent==logo and o.name.startswith(('Rand','Sphere'))]
origin={o:(o.location.copy(),o.rotation_euler.copy()) for o in props}
demo=tray()
gate(demo,-2.05,.5);gate(demo,-2.05,-.5,True)
st,_=play(1);tiles=[]
for k,ch in enumerate(st[0]):
    o=small(demo,'Stone',(k%4-1.5,1.5-k//4,0));tiles.append(o)
    tile(o,0,0,ch)
fill=flow(demo,st[1],1)
stars=[star(None,r,(0,0,0)) for r in (.53,.73,.53)]
def pose(t):
    p=s5(5.06,6.04,t)
    for i,o in enumerate(props):
        o.location=origin[o][0].copy()
        o.location.y+=.11*sin(t*3+i*1.6)
        o.location.x+=.07*cos(t*2+i)
        o.rotation_euler.z=origin[o][1].z+.3*sin(t*2+i)
    board.location=(2.21+4.4*p,.095+5.4*p,.22+1.25*p)
    board.rotation_euler=(.39+p*.48,-.16-.7*p,-.19625+.025*(t-5)-.65*p)
    logo.location=(-12*p,1.2*p,0)
    cam.data.ortho_scale=10.0946-.39*(t-5)*(1-p)-2.34*sin(p*pi)-.28*p-.23*e(6.23,7.61,t)+.3*e(8.42,10.36,t)
    a=s5(4.97,6.16,t);h=e(6.14,8.22,t);v=e(8.99,10.61,t)
    demo.location=(2.21+.84*(1-a)-.14*v,-6.8+6.88*a,.22+1.8*(1-a)+.54*v)
    demo.rotation_euler=(.31+.8*(1-a)-.24*h+.57*v,.11+.44*(1-a)-.11*h-.18*v,.16+.83*(1-a)-.16*h-.15*v)
    u=s5(7.39,8.07,t)
    for k in range(4):
        o=tiles[k+4]
        if k==0:
            o.location.x=-1.5-u if u<.5 else 2.5-u
            size(o,1-sin(pi*u)**2)
        else:o.location.x=k-1.5-u
        o.location.z=.123*sin(pi*u)+.033*max(0,sin(39*(t-8.07)))*exp(-17*max(0,t-8.07))*(t>=8.07)
    fill(.62*e(8.12,9.32,t)+.38*clamp((t-8.12)/1.20))
    for j,o in enumerate(stars):
        start=9.38+j*.16
        end=s5(10.39,11.16,t)
        size(o,pop(t-start)+end**2*(15 if j==1 else 0))
        o.location=(-2.33+(j-1)*1.13+2.33*end,.16-.24*abs(j-1)+.09*sin(6*t+j),.24+.4*end)
        o.rotation_euler=(.20*sin(t*4+j),3.7*(1-e(start,start+.35,t)),.19*(1-j)-end*1.1)
render(5,11,pose)
