"""Re-stage the same physical asset rigs in a taller camera gate."""
import sys,os,runpy
from pathlib import Path
here=Path(__file__).resolve().parent
src=here.parent/'release'
sys.path.insert(0,str(src))
import studio as st
from studio import *
s.render.resolution_x=1440
s.render.resolution_y=1920
s.render.resolution_percentage=int(os.getenv("RES","100"))
s.cycles.samples=int(os.getenv("SPP","6"))
preview=s.render.resolution_percentage<100
name=sys.argv[-1]
ranges={'opening':(6,10),'levels':(13,16),'daily':(18,20),'blitz':(25,32),'styles':(32,44),'end':(44,48)}
tests={'opening':[180,219,239,283,298],'levels':[390,414,440,478],'daily':[540,550,577,599],
       'blitz':[756,781,793,801,895,951,958],'styles':[960,979,1002,1054,1080,1106,1132,1176,1200,1220,1255,1298,1319],
       'end':[1329,1342,1364,1439]}
def hide(ob):
    for o in [ob,*ob.children_recursive]:o.hide_render=True
def floating(hue):
    shapes=[]
    for j,(x,y,r,k) in enumerate([(-2.87,4.52,.68,'c'),(2.74,-4.41,.84,'u'),(3.15,3.54,.46,'i'),(-2.59,-4.88,.5,'g')]):
        a=group('Edge',(x,y,.26),(.31,-.27,.44*j))
        tile(a,0,0,k,j in (1,2))
        shapes.append((a,x,y,r))
    for j,(x,y,c) in enumerate([(-2.31,3.63,'FF7545'),(-1.22,4.45,'FFC337'),(2.16,4.29,'46D7BA'),(1.42,-4.17,'AC80F9'),(-2.33,-3.85,'46D7BA'),(-.88,-4.61,'FF7545')]):
        a=ball(None,(x,y,.3),.084+.016*(j%3),c)
        shapes.append((a,x,y,1))
    return shapes
def frame(start,stop,pose):
    g=pose.__globals__
    extras=[]
    if name=='opening':
        hide(g['board']);hide(g['logo'])
    if name in ('opening','end'):extras=floating(None)
    if name=='daily':
        for k in ('ios','android','browser','winner'):hide(g[k])
    if name=='end':
        for ob,_,_ in g['deco']:hide(ob)
    a,z=ranges[name]
    seq=tests[name] if preview else range(a*30,z*30)
    if os.getenv('ONLY'):seq=map(int,os.getenv('ONLY').split(','))
    for i in seq:
        file=here/'build'/('test' if preview else 'cg')/f'{i:04d}.jpg'
        if file.exists() and not os.getenv('FORCE'):continue
        t=i/30
        pose(t)
        cam.location=(.115,.0,20)
        cam.data.ortho_scale=10.72
        for j,(o,x,y,r) in enumerate(extras):
            o.location.x=x+.09*sin(t*2.7+j);o.location.y=y+.083*cos(t*2.4+j)
            o.rotation_euler.z=j*1.41+.38*sin(t*1.6+j)
            size(o,r)
        if name=='opening':
            ob=g['demo']
            ob.location=(.0,-.17,.23)
            cam.data.ortho_scale=10.96-.82*e(6,8.05,t)+.7*e(8.13,9.98,t)
            for j,o in enumerate(g['stars']):
                o.location=((j-1)*.84,2.77-.17*abs(j-1),.59)
                size(o,.68*pop(t-9.38-j*.16))
        elif name=='levels':
            u=s5(13,14.61,t)
            grid=g['grid']
            grid.rotation_euler=(.88-.77*u,-.19+.23*u,.17-.23*u+.026*sin(2*t))
            cam.location=(.23-.95*(1-u),.48+.85*(1-u),27)
            cam.data.ortho_scale=13.45+11.15*u-.61*e(14.61,16,t)
            cam.data.dof.use_dof=t<14.15
            cam.data.dof.focus_distance=27-grid.location.z
        elif name=='daily':
            k=g['cal']; k.location=(0,-.16+.1*sin(t*4),.52)
            cam.data.ortho_scale=9.76-.62*e(18.5,20,t)
            k.rotation_euler.y=1.28*(1-s5(17.91,18.48,t))-.16+.12*cos(3.35*t)
            for j,o in enumerate(g['props']):
                o.location=((-1 if j%2==0 else 1)*(1.96+.16*(j%3)),(-1 if j%3==0 else 1)*(2.14+j*.52+.12*sin(3*t+j)),.53)
        elif name=='blitz':
            cam.data.ortho_scale=10.26-.65*e(26,30.77,t)+.72*e(31.52,32,t)
            intro=s5(25.75,26.39,t)
            phone=g['phone']
            phone.location=(.04*sin(3*t)+6*(1-intro),-.28+.055*cos(t*3),.65)
            phone.rotation_euler.z=.066*sin(t*3)+.36*(1-intro)
            for j,o in enumerate(g['bolts']):
                x,y=[(-2.15,2.03),(2.12,-1.7),(-2.17,-2.14),(2.1,2.06),(-1.47,4.36),(1.2,-4.44)][j]
                o.location=(x,y+.17*sin(t*4+j),.5)
            for j,o in enumerate(g['capsules']):o.location.y*=1.24
        elif name=='styles':
            idx=sum(t>=a for a in (33.266,34.266,35.266,36.266,37.266))
            ob=g['boards'][idx][0]
            ob.location=(0,-.16,.84)
            u=s5(38.97,39.96,t)-s5(41.45,42.57,t)
            f=e(40.53,42.21,t)
            ob.rotation_euler.z=.122*cos((t-32)*pi)+.08*(1-e(32,32.45,t))-.04*u
            cam.location=(.116+u*(-.09+.18*f),-.085*u,20)
            cam.data.ortho_scale=11.19+.28*cos((t-32)*pi)-1.10*u-.1*e(37.3,39,t)
            cam.data.dof.focus_distance=19.16
            cam.data.dof.aperture_fstop=3.0+10*(1-u)
            for j,o in enumerate(g['stars']):
                o.location=((j-1)*.87,2.81-.16*abs(j-1),.78)
                size(o,.7*pop(t-42.18-j*.14))
            for j,o in enumerate(g['flecks']):
                o.location.x+=2.26;o.location.y+=2.25
        elif name=='end':
            cam.data.ortho_scale=11.46-.51*s5(44.33,47.51,t)
            for j,p in enumerate((g['droid'],g['iphone'])):
                f=s5(44.04+j*.083,45.02+.083*j,t)
                p.location=((1-2*j)*(1.018+4.4*(1-f)),.08+.051*sin(3*t+j)*(1-e(46,47.47,t))-.17*(1-2*j)-.93*(1-f),.28+j*.69)
                p.rotation_euler.z=(-.108+.205*j)*(1+2.55*(1-f))
                size(p,.953)
            for j,k in enumerate(g['blocks']):
                k.location.x+=2.33;k.location.y+=2.155
        s.render.filepath=str(file)
        b.ops.render.render(write_still=True)
st.render=frame
runpy.run_path(str(src/(name+'.py')))
