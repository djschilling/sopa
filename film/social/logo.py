import sys,runpy
from pathlib import Path
here=Path(__file__).resolve().parent
src=here.parent/'release'
sys.path.insert(0,str(src))
import studio as st
from studio import *
def badge(a,z,pose):
    pose(47.8)
    keep=set()
    for obj in pose.__globals__['blocks']:
        keep.update([obj,*obj.children_recursive])
    for ob in s.objects:
        if ob.type not in ('LIGHT','CAMERA') and ob not in keep:ob.hide_render=True
    cam.location=(-2.33,.81,20)
    cam.data.ortho_scale=4.52
    s.render.resolution_x=1080;s.render.resolution_y=410
    s.render.film_transparent=True
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGBA'
    s.cycles.samples=20
    s.render.filepath=str(here/'build/mark.png')
    b.ops.render.render(write_still=True)
st.render=badge
runpy.run_path(str(src/'end.py'))
