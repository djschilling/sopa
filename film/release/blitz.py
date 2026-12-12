from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from devices import *
setting('271B4D')
phone,tx=device('blitz',2.11)
counter=[text3(None,str(j),(0,0,1.3),2.74,'FFB421',.11) for j in (3,2,1)]
def bolt():
    shape=[(-.36,.98),(.50,.98),(.05,.17),(.57,.17),(-.42,-1.03),(-.093,-.15),(-.61,-.15)]
    shape.reverse()
    mesh=b.data.meshes.new("Blitz")
    vs=[(x,y,z) for z in (-.11,.11) for x,y in shape];n=len(shape)
    faces=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    mesh.from_pydata(vs,[],faces);mesh.update()
    o=b.data.objects.new('Bolt',mesh);s.collection.objects.link(o)
    return bevel(add(o,(0,0,0),'FFBC0C'),.058)
bolts=[bolt() for _ in range(6)]
capsules=[]
for j in range(27):
    o=rect(None,(0,0,0),.087+.021*(j%3),.65+(j%5)*.24,.056,.04,.019,['513487','623CA3','482C70'][j%3])
    o.rotation_euler.z=-.49
    capsules.append(o)
def pose(t):
    intro=s5(25.71,26.50,t)
    finish=s5(31.54,32.09,t)
    cam.data.ortho_scale=9.76+.72*intro-.13*sin(4*t)-7.62*finish
    for j,digit in enumerate(counter):
        tt=t-25-j/3
        size(digit,(.53+.47*e(0,.15,tt))*(1-e(.21,.335,tt)) if tt>=0 else 0)
        digit.rotation_euler=(.13,.6-.84*e(0,.25,tt),.13-.28*e(0,.33,tt))
    phone.location=(2.25+6.55*(1-intro)-2.25*finish,.10*sin(3*t),.6)
    phone.rotation_euler=(.045+.08*cos(4*t),.17*sin(2.6*t)-.68*(1-intro),.052*sin(t*3)+.36*(1-intro)-.55*finish)
    times=[26.26,27.28,27.50,27.84,28.76,29.03,29.37,30,30.74,31.12,31.85]
    source=[32,90,103,143,190,207,230,282,312,328,357]
    frame=32
    for j in range(len(times)-1):
        if t>=times[j]:frame=round(lerp(source[j],source[j+1],clamp((t-times[j])/(times[j+1]-times[j]))))
    if t>=26.26:tx.image=b.data.images.load(str(base/f'build/blitz/{frame:03d}.jpg'),check_existing=True)
    for i,k in enumerate(bolts):
        x,y,r=[(-3.62,1.79,.396),(3.86,-1.18,.54),(-4.42,-1.78,.53),(3.97,1.78,.29),(-.42,2.31,.24),(-1.06,-2.42,.28)][i]
        k.location=(x+(i%2*2-1)*intro*.59,.15*sin(t*4+i)+y,.28)
        k.rotation_euler=(.15*sin(t*3+i),.42*sin(t*4+i),(-.38+.58*(i%2))+.1*sin(t*6))
        size(k,r*(1+.1*cos(t*pi*8))*(1-finish))
    for j,o in enumerate(capsules):
        x=(j%9-4)*1.58
        y=((t*(4.3+.3*(j%3))+j*6.4)%10)-5
        o.location=(x+y*.52,y,-.7)
render(25,32,pose)
