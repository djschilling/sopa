from pathlib import Path
import sys,os
base=Path(__file__).resolve().parent
sys.path.insert(0,str(base))
from timing import *

import bpy as b, math as m
from mathutils import Vector
out=base.parent
repo=out.parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.device='CPU'
s.cycles.use_denoising=True
s.render.resolution_x=3840
s.render.resolution_y=2160
s.view_settings.view_transform='Khronos PBR Neutral'
s.world=b.data.worlds.new("Cream")
s.world.color=(.435,.416,.412)
M={}
def mat(h):
    if h not in M:
        a=M[h]=b.data.materials.new(h)
        bs=a.node_tree.nodes.get('Principled BSDF')
        bs.inputs['Base Color'].default_value=[(v/255)**2.2 for v in bytes.fromhex(h)]+[1]
        bs.inputs['Roughness'].default_value=.27 if h in ('FF6533','129F8D','8146DD') else .38
        bs.inputs['Coat Weight'].default_value=.21
    return M[h]
def add(o,loc,h=None,parent=None,rot=(0,0,0)):
    o.parent=parent
    o.location=loc
    o.rotation_euler=rot
    if h:o.data.materials.append(mat(h))
    return o
def group(name,loc,rot):
    o=b.data.objects.new(name,None)
    s.collection.objects.link(o)
    return add(o,loc,rot=rot)
def bevel(o,r):
    a=o.modifiers.new('Soft edges','BEVEL')
    a.width=r
    a.segments=9
    a.harden_normals=True
    o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o
def block(root,loc,side,depth,h,r,edge):
    vs=[]
    for z in (-depth/2,depth/2):
        for i in range(4):
            t=i*m.pi/2
            x,y=[(1,1),(-1,1),(-1,-1),(1,-1)][i]
            for j in range(13):
                a=t+j*m.pi/24
                vs.append((x*(side/2-r)+r*m.cos(a),y*(side/2-r)+r*m.sin(a),z))
    n=len(vs)//2
    faces=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    mesh=b.data.meshes.new("Baukasten")
    mesh.from_pydata(vs,[],faces)
    mesh.update()
    o=b.data.objects.new("Block",mesh)
    s.collection.objects.link(o)
    for face in mesh.polygons[2:]:face.use_smooth=True
    return bevel(add(o,loc,h,root),edge)
def disk(root,loc,r,d,h):
    b.ops.mesh.primitive_cylinder_add(vertices=96,radius=r,depth=d)
    return bevel(add(b.context.object,loc,h,root),min(d*.32,.035))
def ball(root,loc,r,h):
    b.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=r)
    b.ops.object.shade_smooth()
    return add(b.context.object,loc,h,root)
def line(root,pts,r,h):
    c=b.data.curves.new("Channel","CURVE")
    c.dimensions='3D'
    c.bevel_depth=r
    c.bevel_resolution=16
    c.use_fill_caps=True
    sp=c.splines.new('POLY')
    sp.points.add(len(pts)-1)
    for pt,co in zip(sp.points,pts):pt.co=(*co,1)
    o=b.data.objects.new("Rohr",c)
    s.collection.objects.link(o)
    return add(o,(0,0,0),h,root)
font=b.data.fonts.load(str(repo/'android/app/src/main/res/font/nunito_1000.ttf'))
def label(root,word,loc,height,depth):
    b.ops.object.text_add()
    o=b.context.object
    c=o.data
    c.body=word
    c.font=font
    c.align_x='CENTER'
    c.align_y='CENTER'
    c.resolution_u=18
    c.extrude=depth
    c.bevel_depth=depth*.35
    c.bevel_resolution=4
    b.context.view_layer.update()
    c.size=height/o.dimensions.y
    return add(o,loc,'39223F',root)
def tile(root,x,y,k,live=False):
    block(root,(x,y,.29),.984,.32,'FFFAE9' if k!='o' else 'F5D6AD',.136,.045)
    if k=='o':
        disk(root,(x,y,.449),.054,.007,'DFB588')
        return
    if k=='i': path=[(0,-.496),(0,.496)]
    elif k=='a':path=[(-.496,0),(.496,0)]
    else:
        dx=1 if k in 'ue' else -1
        dy=1 if k in 'eg' else -1
        path=[(0,.496)]+[(.18-.18*m.cos(i*m.pi/64),.18-.18*m.sin(i*m.pi/64)) for i in range(33)]+[(.496,0)]
        path=[(dx*xx,dy*yy) for xx,yy in path]
    for z,r,h in ((.398,.158,'A4481B' if not live else '00594D'),(.444,.127,'FF6533' if not live else '129F8D')):
        # Keep the darker backing slightly shorter, avoiding coincident end caps.
        shrink=.993 if r>.14 else 1
        line(root,[(x+px*shrink,y+py*shrink,z) for px,py in path],r,h)
b.ops.mesh.primitive_plane_add(size=200)
add(b.context.object,(0,0,-.8),'FFE8C5')
board=group('Level 100',(2.21,.095,.22),(.39,-.16,-.21))
block(board,(0,0,-.054),4.31,.37,'D89559',.32,.08)
block(board,(0,0,.063),4.32,.195,'EEB47C',.32,.055)
block(board,(0,0,.159),4.095,.055,'995C3D',.17,.02)
rows=(repo/'ios/SOPA/levels/100.lv').read_text().splitlines()[5:9]
tiles={}
for j,row in enumerate(rows):
    for i,k in enumerate(row[1:5]):
        pivot=tiles[i,j]=group("Tile_%d_%d"%(i,j),(i-1.5,1.5-j,0),(0,0,0))
        pivot.parent=board
        tile(pivot,0,0,k,j==0 and i==3)
for x,y,h in [(2.05,1.5,'007E70'),(1.5,-2.05,'8146DD')]:
    disk(board,(x,y,.525),.271,.21,'FFF9ED')
    disk(board,(x,y,.635),.225,.07,h)
    if x==1.5:
        disk(board,(x,y,.673),.121,.02,'FFFBFA')
        disk(board,(x,y,.689),.065,.024,h)
    else:
        pts=[(x+.051,y-.092,.682),(x-.054,y,.682),(x+.051,y+.092,.682)]
        line(board,pts,.028,'FFFBEF')
        for q in pts:ball(board,q,.028,'FFFBEF')
disk(board,(1.02,1.5,.51),.098,.124,'00594D')
disk(board,(1.02,1.5,.575),.072,.022,'58E1BF')
for i,(ch,h,a) in enumerate(zip('SOPA',['FF7545','FFCB36','46D7BA','C1A1FF'],[.15,-.055,.06,-.12])):
    root=group(ch,(-2.39+(i-1.5)*.995,.35+(i%2)*.16,.11+(.1 if i==1 else 0)),(.24,.09*(-1)**i,a))
    block(root,(0,0,0),.95,.36,h,.198,.064)
    label(root,ch,(0,0,.182),.51,.018)
year=label(None,'2026',(-2.39,-.63,.02),.39,.005)
for x,y,z,r,h in [(-3.9,1.62,-.09,.135,'46D7BA'),(-1.3,1.49,.12,.079,'FF7545'),(-.64,-1.47,-.15,.106,'FFC337'),(-3.36,-1.62,-.39,.082,'AC80F9'),(4.54,1.95,-.32,.114,'FF7545'),(.19,-2.32,-.1,.07,'46D7BA')]:
    ball(None,(x,y,z),r,h)
for loc,rot,k,live in [((-4.88,-1.71,.19),(.15,.55,.42),'u',True),((-2.38,2.77,.16),(-.21,.38,-.50),'c',False),((4.99,-2.76,.15),(.39,-.34,-.48),'c',False)]:
    tile(group('Rand',loc,rot),0,0,k,live)
b.ops.object.camera_add(location=(0,0,20))
cam=s.camera=b.context.object
cam.data.type='ORTHO'
cam.data.ortho_scale=10.4
def light(pos,size,watts,color):
    b.ops.object.light_add(type='AREA',location=pos)
    a=b.context.object
    a.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
    a.data.shape='DISK'
    a.data.size=size
    a.data.energy=watts
    a.data.color=color
light((-4,5,8),6,945,(1,.94,.88))
light((6,2,6),4,480,(1,.97,.94))
light((-1,-5,4),5,215,(.83,.9,1))
s.render.use_persistent_data=True
s.cycles.max_bounces=4
s.cycles.diffuse_bounces=2
s.cycles.glossy_bounces=2
s.cycles.use_adaptive_sampling=False
s.cycles.seed=19
s.render.fps=FPS
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGB'
s.render.image_settings.compression=8
s.render.resolution_percentage=int(os.getenv("RES","100"))
s.cycles.samples=int(os.getenv("SPP","7"))
if os.getenv('GPU','1')=='1':
    p=b.context.preferences.addons['cycles'].preferences
    p.compute_device_type='METAL'
    p.get_devices()
    for device in p.devices:device.use=device.type=='METAL'
    s.cycles.device='GPU'
    s.cycles.denoising_use_gpu=True
    s.cycles.denoising_prefilter='FAST'
    s.cycles.denoising_quality='BALANCED'
roots=[ob for ob in s.objects if ob.parent==None and ob.type=='EMPTY']
names=[next(ob for ob in roots if ob.name==ch) for ch in 'SOPA']
props=[ob for ob in s.objects if (ob.name.startswith('Rand') or ob.name.startswith('Sphere')) and ob.parent==None]
orig={o:(o.location.copy(),o.rotation_euler.copy()) for o in names+props+[year]}
# Lift the floor clearance for the inclined board; keep the shot centred on the elbow.
def pose(t):
    u=pull(t)
    h=ease(2.53,3.33,t)
    v=ease(3.21,4.57,t)
    k=move(t)
    board.rotation_euler=(.96*h-.57*v,-.31*h+.15*v,-.31*h+.10*v+.025*(t-4.45)*v)
    board.location=(2.21,.095,.22+1.12*(h-v))
    for (i,j),q in tiles.items():
        # The blank cell wraps while outside the macro framing.
        q.location.x=i-1.5+(k-(4 if i==3 and k>.5 else 0) if j==2 else 0)
        q.location.z=0
        if j==2:
            q.location.z=.108*ease(2.62,2.96,t)*(1-ease(3.16,3.3,t))+.027*sin(38*(t-3.30))*exp(-17*max(t-3.30,0))*(t>3.30)
    for i,ob in enumerate(names):
        start=3.63+.084*i
        f=ease(start,start+.31,t)
        bounce=max(0,t-start-.31)
        w=sin(bounce*25)*exp(-9*bounce)
        ob.location=orig[ob][0]+Vector((-.38*(1-f),-(1-f)*.55+.10*w,.75*(1-f)+.08*w))
        ob.rotation_euler=orig[ob][1].copy()
        ob.rotation_euler.x+=.85*(1-f)
        ob.rotation_euler.z+=(i-1.5)*(.46*(1-f)-.04*w)
        ob.scale=(max(.0001,f+.16*w),)*3
    year.scale=(max(.0001,ease(4.14,4.42,t)),)*3
    year.location.y=orig[year][0].y-.13*(1-ease(4.14,4.42,t))
    for i,o in enumerate(props):
        sc=ease(3.64+i*.024,4.28+i*.025,t)
        o.scale=(max(.0001,sc),)*3
        o.location=orig[o][0].copy()
        o.location.y+=.11*sin(t*3+i*1.6)+.19*(1-sc)
        o.location.x+=.07*cos(t*2+i)
        o.rotation_euler.z=orig[o][1].z+.3*sin(t*2+i)
    w,x,y=old(t)
    focus=Vector((x+.73*(k-.35)*h,y,.52+tiles[1,2].location.z))
    target=board.location+board.rotation_euler.to_matrix()@focus
    cam.location=(lerp(target.x,0,u),lerp(target.y,0,u),20)
    cam.data.ortho_scale=lerp(w+.52*h,10.43-.39*(t-4.14),u)
    cam.data.dof.use_dof=t<3.79
    cam.data.dof.focus_distance=20-target.z
    cam.data.dof.aperture_fstop=1.6+10*u
def save_animation():
    s.frame_start,s.frame_end=133,299
    s.render.filepath="//renders/SOPA-"
    for t,name in [(133,'Übergang'),(153,'Kameraneigung'),(198,'Einrasten'),(236,'S'),(241,'O'),(246,'P'),(251,'A'),(265,'2026')]:
        s.timeline_markers.new(name,frame=t)
    for n in range(s.frame_start,s.frame_end+1):
        pose(n/FPS)
        for obj in [board, cam, year, *names, *props, *(tiles[i,2] for i in range(4))]:
            for prop in ['location','rotation_euler','scale']:
                obj.keyframe_insert(data_path=prop,frame=n)
        cam.data.keyframe_insert(data_path='ortho_scale',frame=n)
    s.frame_set(283)
    for area in b.context.screen.areas:
        if area.type=='VIEW_3D':
            view=area.spaces.active
            view.region_3d.view_perspective='CAMERA'
            view.overlay.show_overlays=False
            view.shading.color_type='MATERIAL'
            view.shading.light='STUDIO'
            view.shading.show_cavity=True
    for a in M.values():
        a.diffuse_color=a.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value
    b.ops.file.pack_all()
    b.ops.wm.save_as_mainfile(filepath=str(base.parent/'SOPA-Final-Intro.blend'),compress=True)

if os.getenv('BAKE'):
    save_animation()
else:
    dest=base/'build'/os.getenv("DEST","new")
    dest.mkdir(exist_ok=True,parents=True)
    frames=list(map(int,os.environ['FRAMES'].split(','))) if 'FRAMES' in os.environ else range(136,300,2)
    for frame in frames:
        path=dest/f'{frame:03d}.png'
        if path.exists() and not os.getenv('FORCE'):continue
        pose(frame/FPS)
        s.render.filepath=str(path)
        b.ops.render.render(write_still=True)
