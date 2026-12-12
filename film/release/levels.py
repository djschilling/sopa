import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from studio import *
floor('FFE3B5')
grid=group("Campagne",(0,0,.5),(0,0,0))
keys=[]
def clone(o,parent,x,y,z):
    a=o.copy();a.data=o.data;s.collection.objects.link(a)
    a.parent=parent;a.location=(x,y,z)
    return a
template=block(None,(0,0,-12),.948,.31,'FFFAED',.16,.045)
for mod in template.modifiers:
    if mod.type=='BEVEL':mod.segments=3
spark=star(None,.111,(0,0,-13))
spark.modifiers[0].segments=3
for i in range(100):
    x=i%10-4.5;y=4.5-i//10
    key=small(grid,'Level %03d'%(i+1),(x,y,0))
    k=clone(template,key,0,0,0)
    if i in (0,99):
        k.material_slots[0].link='OBJECT';k.material_slots[0].material=mat('67E1C4' if i==0 else 'F78B5C')
    num=label(key,str(i+1),(0,.105,.169),.295,.009)
    num.data.resolution_u=9;num.data.bevel_resolution=3
    groupstar=small(key,"3 Stars",(0,-.214,.197))
    for j in range(3):clone(spark,groupstar,.242*(j-1),0,0)
    keys.append((key,groupstar))
hero=star(None,.7,(0,0,4))
for ob in s.objects:
    if ob.type=='LIGHT':ob.location*=2.6;ob.data.size*=2.6;ob.data.energy*=6.76
def pose(t):
    intro=e(10.95,11.57,t)
    traverse=s5(11.47,14.42,t)
    overview=s5(12.32,14.72,t)
    exit=s5(16.39,17.91,t)
    end=e(17.57,18.03,t)
    grid.rotation_euler=(.42+.69*e(11.41,12.58,t)-1.04*overview+.4*exit,-.13+.28*traverse-.17*exit,.16-.41*traverse+.22*overview-.11*exit)
    grid.location=(0,0,1.3+3.45*(1-overview))
    follow=Vector((-4.5+4.5*traverse,4.5-4.5*traverse,.16))
    pos=grid.location+grid.rotation_euler.to_matrix()@follow
    final=grid.location+grid.rotation_euler.to_matrix()@Vector((4.5,-4.5,.16))
    cam.location=(lerp(pos.x-5.05*overview,final.x,exit),lerp(pos.y,final.y,exit),27)
    cam.data.ortho_scale=lerp(2.42+3.88*traverse+16.55*overview+.32*sin(2*t),1.85,exit)
    for i,(ob,rating) in enumerate(keys):
        delay=11.35+(i//10+i%10)*.159
        a=e(delay,delay+.36,t)
        ob.location.z=.15*sin(3.2*t+.53*(i//10+i%10))*(1-overview)+.32*sin(pi*a)
        size(rating,pop(t-delay,.32))
        rating.rotation_euler.y=1.5*(1-a)
        if i==99:ob.rotation_euler.y=-1.49*end
    cam.data.dof.use_dof=t<14.15 or t>16.68
    cam.data.dof.focus_distance=27-lerp(lerp(10,pos.z,intro),final.z,exit)
    cam.data.dof.aperture_fstop=1.65+14*overview*(1-exit)
    size(hero,5.3*(1-intro))
    hero.location=(cam.location.x,cam.location.y-.11*intro,10)
    hero.rotation_euler=(.08,.22+intro*1.1,-1.07+intro*1.1)
render(11,18,pose)
