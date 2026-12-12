import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from studio import *
states,moves=play(100)
plane=floor()
# Palette order: cyclorama, lower rim, upper rim, wells, tile, blank, dot, tube base, enamel, active pipe
palettes=[
'FFE8C5 D89559 EEB47C 995C3D FFFAE9 F5D6AD DFB588 A4481B FF6533 129F8D',
'FFDFEA B986A6 F9A7C9 BC82B0 FFF8FA F8D2E5 EEB5DA A65292 F873AE 38C9B9',
'161C3F 111432 4B5182 10152B 303E70 283357 485681 B14C4B FF7951 32EFDE',
'EDBE81 7B371F 96512C 572913 EEC48A D79D65 AA7042 5C260C A13C18 17684E',
'DEF0FA 203854 456683 9EBBCD FFFFFF F3F9FF C3D6E4 FFFFFF F03713 067ECA',
'271D27 301B15 CF8934 93582B 412D2A 2A1F1E 835922 B67021 FFB829 19DABD']
palettes=[v.split() for v in palettes]
for pal in palettes:
    bs=mat(pal[0]).node_tree.nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=.82
    bs.inputs['Coat Weight'].default_value=.01
def metal(h,factor):
    p=mat(h).node_tree.nodes.get('Principled BSDF')
    p.inputs['Metallic'].default_value=factor;p.inputs['Roughness'].default_value=.213
for h in ('FFB829','B67021','CF8934','93582B','FFB008'):metal(h,.69)
for h in ('FF7951','32EFDE','19DABD'):
    p=mat(h).node_tree.nodes.get('Principled BSDF')
    p.inputs['Emission Color'].default_value=p.inputs['Base Color'].default_value
    p.inputs['Emission Strength'].default_value=.46
for h in ['EEC48A','D79D65','96512C']:
    tree=mat(h).node_tree
    def node(typ):return tree.nodes.new('ShaderNode'+typ)
    link=tree.links.new
    p=tree.nodes.get('Principled BSDF')
    tex=node('TexCoord');mapping=node('Mapping')
    mapping.inputs['Scale'].default_value=(1,16,6)
    noise=node('TexNoise');noise.inputs['Scale'].default_value=2.3;noise.inputs['Detail'].default_value=3.0
    ramp=node('ValToRGB');c=list(p.inputs['Base Color'].default_value)
    for k,mult in enumerate((.42,1.15)):
        pt=ramp.color_ramp.elements[k];pt.position=.28+k*.40;pt.color=tuple(v*mult for v in c[:3])+(1,)
    link(tex.outputs['Generated'],mapping.inputs['Vector']);link(mapping.outputs['Vector'],noise.inputs['Vector'])
    link(noise.outputs['Fac'],ramp.inputs['Fac']);link(ramp.outputs[0],p.inputs['Base Color'])
def recolor(obj,h):obj.data.materials[0]=mat(h)
boards=[]
for index,pal in enumerate(palettes):
    ob=tray();ob.name=['Classic','Pastel','Night','Wood','Transit','Gold'][index]
    gate(ob,2.05,1.5);gate(ob,1.5,-2.05,True)
    children=[];state=states[index];active=[k for k,d in trace(state,100)]
    for k,ch in enumerate(state):
        o=small(ob,'Slide',(k%4-1.5,1.5-k//4,0));children.append(o)
        tile(o,0,0,ch,k in active)
        if index==4 and ch!='o':
            for pipe in o.children:
                if pipe.type=='CURVE':pipe.data.bevel_depth=.061 if pipe.data.bevel_depth<.14 else .065
            disk(o,(0,0,.543),.082,.031,'203854');disk(o,(0,0,.566),.047,.024,'FFFFFF')
    mapping=dict(zip(palettes[0][1:],pal[1:]))
    for o in ob.children_recursive:
        if o.type not in ('MESH','CURVE'):continue
        color=o.data.materials[0].name
        if color in mapping:recolor(o,mapping[color])
    boards.append((ob,children))
water=flow(boards[-1][0],states[-1],100)
water_obj=next(o for o in boards[-1][0].children if o.type=='CURVE' and o.data.bevel_depth>.1)
recolor(water_obj,'19DABD')
stars=[star(None,r,(0,0,0)) for r in (.53,.73,.53)]
# Floating flecks at the rim, matching the SOPA key colours.
flecks=[ball(None,(0,0,0),(.031,.077,.113,.055)[i%4],['DDA047','FFF0C1','FFB008','19DABD'][i%4]) for i in range(32)]
def pose(t):
    idx=sum(t>=a for a in (33.266,34.266,35.266,36.266,37.266))
    for j,(ob,_) in enumerate(boards):ob.location.z=-24 if idx!=j else 0
    ob,stones=boards[idx];recolor(plane,palettes[idx][0])
    shift_at=(33,34,35,36,37,40.5)[idx]
    step=s5(shift_at-.555,shift_at,t)
    a,d=moves[idx];sgn=1 if d in 'RU' else -1
    for k,q in enumerate(stones):
        if (k//4 if d in 'LR' else k%4)!=a:continue
        axis=0 if d in 'LR' else 1
        origin=k%4-1.5 if axis==0 else 1.5-k//4
        pos=origin+step*sgn
        wrap=abs(origin+sgn)>1.5
        if wrap:
            if abs(pos)>2:pos-=sgn*4
            size(q,1-sin(step*pi)**2)
        q.location[axis]=pos
        q.location.z=sin(step*pi)*.232 + .026*max(0,sin(36*(t-shift_at)))*exp(-17*max(0,t-shift_at))*(t>=shift_at)
    # Hold the last move, follow the water, then pull back to the full solution.
    near=s5(38.82,39.95,t)
    follow=e(40.53,42.23,t)
    away=s5(41.45,42.74,t)
    u=near-away
    turn=2*pi*(t-32.25)
    burst=e(32,32.62,t)
    ob.rotation_euler=(.39+.135*cos(turn*.5)*(1-near)+.31*u,-.08+.234*sin(turn)*(1-near)-.09*u,.085*cos(turn*.5)+.055+.55*(1-burst)-.16*near)
    ob.location=(2.30*burst,.12,.95+.5*u)
    target=ob.location+ob.rotation_euler.to_matrix()@Vector((-1.15+2.67*follow,-.59+1.12*e(41.04,41.45,t)-1.9*e(41.67,42.22,t),.51))
    cam.location=(target.x*u,target.y*u,20)
    cam.data.ortho_scale=lerp(2.2,10.48,burst)+.18*sin(turn)*(1-near)-6.27*u
    cam.data.dof.use_dof=u>.015
    cam.data.dof.focus_distance=20-target.z
    cam.data.dof.aperture_fstop=1.24+12*(1-u)
    water(.0001 if t<40.50 else .407+.593*e(40.50,42.22,t))
    for j,o in enumerate(stars):
        start=42.18+j*.14
        size(o,pop(t-start))
        o.location=(-2.33+(j-1)*1.13,.53-.24*abs(j-1)+.09*sin(6*t+j),.24)
        o.rotation_euler=(.15*sin(t*4+j),3.7*(1-e(start,start+.35,t)),.19*(1-j))
    for j,o in enumerate(flecks):
        f=clamp((t-42.20-.047*(j%7))/1.85)
        theta=2*pi*(j*.618)
        r=(1-(1-f)**3)*(1.55+(j%8)*.45)
        o.location=(-2.26+cos(theta)*r,.5+sin(theta)*r+1.23*f-2*f*f,1.53+sin(theta)*f)
        size(o,sin(f*pi))
render(32,44,pose)
