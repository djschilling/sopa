from pathlib import Path
import sys,os
base=Path(__file__).resolve().parent
sys.path.insert(0,str(base))
from motion import *

import bpy as b, math as m
from mathutils import Vector
out=base.parent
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
s.cycles.max_bounces=3
s.cycles.diffuse_bounces=2
s.cycles.glossy_bounces=1
s.cycles.use_adaptive_sampling=False
s.cycles.seed=19
s.render.use_persistent_data=True
s.cycles.use_auto_tile=False
s.render.fps=fps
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
s.render.image_settings.file_format='JPEG'
s.render.image_settings.quality=100
s.render.resolution_percentage=int(os.getenv("RES","100"))
s.cycles.samples=int(os.getenv('SPP','5'))
def floor(h='FFE8C5'):
    b.ops.mesh.primitive_plane_add(size=200)
    return add(b.context.object,(0,0,-.8),h)
def tray():
    o=group('SOPA',(0,0,0),(0,0,0))
    block(o,(0,0,-.054),4.31,.37,'D89559',.32,.08)
    block(o,(0,0,.063),4.32,.195,'EEB47C',.32,.055)
    block(o,(0,0,.159),4.095,.055,'995C3D',.17,.02)
    return o
def gate(root,x,y,finish=False):
    h='8146DD' if finish else '007E70'
    disk(root,(x,y,.525),.271,.21,'FFF9ED')
    disk(root,(x,y,.635),.225,.07,h)
    if finish:
        disk(root,(x,y,.673),.121,.02,'FFFBFA')
        disk(root,(x,y,.689),.065,.024,h)
    else:
        dir=1 if x>0 else -1
        pts=[(x+.051*dir,y-.092,.682),(x-.054*dir,y,.682),(x+.051*dir,y+.092,.682)]
        line(root,pts,.028,'FFFBEF')
        for q in pts: ball(root,q,.028,'FFFBEF')
def small(root,n,xyz):
    a=group(n,xyz,(0,0,0));a.parent=root
    return a
def size(o,v):o.scale=(max(.00001,v),)*3
def star(root,r,loc):
    pts=[]
    for j in range(10):
        a=j*pi/5+pi/2;rad=r*(1 if not j%2 else .56)
        pts.append((rad*cos(a),rad*sin(a)))
    mesh=b.data.meshes.new("Stern")
    vs=[(x,y,z*r) for z in (-.20,.20) for x,y in pts]
    faces=[tuple(range(9,-1,-1)),tuple(range(10,20))]+[(j,(j+1)%10,(j+1)%10+10,j+10) for j in range(10)]
    mesh.from_pydata(vs,[],faces);mesh.update()
    o=b.data.objects.new("Stern",mesh);s.collection.objects.link(o)
    return bevel(add(o,loc,'FFB008',root),r*.095)
def flow(root,state,n):
    ps=[]
    for k,d in trace(state,n):
        shape=state[k]
        i,j=k%4,k//4
        if shape=='a':path=[(-.5,0),(.5,0)]
        elif shape=='i':path=[(0,-.5),(0,.5)]
        else:
            dx=1 if shape in 'ue' else -1
            dy=1 if shape in 'eg' else -1
            path=[(0,.5)]+[(.18-.18*cos(l*pi/64),.18-.18*sin(l*pi/64)) for l in range(33)]+[(.5,0)]
            path=[(dx*x,dy*y) for x,y in path]
        tx,ty=[(.5,0),(0,-.5),(-.5,0),(0,.5)][d]
        if path[0]!=(tx,ty):path.reverse()
        assert path[0]==(tx,ty)
        path=[(x+i-1.5,y+1.5-j,.47) for x,y in path]
        if ps: assert (Vector(ps[-1])-Vector(path[0])).length<.001
        ps+=path[1:] if ps else path
    obj=line(root,ps,.134,'049E8E')
    obj.data.bevel_factor_mapping_end='SPLINE'
    bead=ball(root,ps[0],.139,'45EBD2')
    leng=[0.]
    for p,q in zip(ps,ps[1:]):leng.append(leng[-1]+(Vector(q)-Vector(p)).length)
    def advance(x):
        x=clamp(x);obj.data.bevel_factor_end=max(.00001,x)
        z=x*leng[-1]
        l=next((k for k in range(len(ps)-1) if z<=leng[k+1]),len(ps)-2)
        bead.location=Vector(ps[l]).lerp(Vector(ps[l+1]),(z-leng[l])/(leng[l+1]-leng[l]))
        size(bead,min(1,x*25,(1-x)*25))
    return advance
def render(start,stop,pose):
    folder=base/'build'/os.getenv('DEST','cg');folder.mkdir(exist_ok=True,parents=True)
    frames=map(int,os.environ['FRAMES'].strip(',').split(',')) if os.getenv('FRAMES') else range(int(start*fps),int(stop*fps))
    for f in frames:
        dest=folder/f'{f:04d}.jpg'
        if dest.exists() and not os.getenv('FORCE'):continue
        pose(f/fps)
        s.render.filepath=str(dest)
        b.ops.render.render(write_still=True)
