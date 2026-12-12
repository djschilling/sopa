from studio import *
assets=base/'assets'
def rect(parent,loc,w,h,z,r,bevel_size,color):
    o=block(parent,loc,min(w,h),z,color,r,bevel_size)
    for vertex in o.data.vertices:
        vx,vy,_=vertex.co
        vertex.co.x+=copysign((w-min(w,h))*.5,vx)
        vertex.co.y+=copysign((h-min(w,h))*.5,vy)
    o.data.update()
    return o
def screen(parent,name,w,h,r):
    a=b.data.materials.new(name)
    tree=a.node_tree
    tree.nodes.clear()
    link=tree.links.new
    output=tree.nodes.new('ShaderNodeOutputMaterial')
    tx=tree.nodes.new('ShaderNodeTexImage')
    src=assets/(name+'.png') if name!='blitz' else base/'build/blitz/032.jpg'
    tx.image=b.data.images.load(str(src))
    tx.extension='EXTEND'
    tx.interpolation='Cubic' if name in ('idaily','iwin') else 'Linear'
    em=tree.nodes.new('ShaderNodeEmission')
    em.inputs['Strength'].default_value=1.034
    link(tx.outputs[0],em.inputs[0]);link(em.outputs[0],output.inputs['Surface'])
    vs=[]
    for i,(x,y) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
        for j in range(17):
            theta=(i+j/16)*pi/2
            vs.append((x*(w/2-r)+cos(theta)*r,y*(h/2-r)+sin(theta)*r,0))
    mesh=b.data.meshes.new("Display")
    mesh.from_pydata(vs,[],[list(range(len(vs)))]);mesh.update()
    uv=mesh.uv_layers.new()
    for i,(x,y,_) in enumerate(vs):uv.data[i].uv=(.5+x/w,.5+y/h)
    o=b.data.objects.new(name,mesh);s.collection.objects.link(o)
    add(o,(0,0,.115),parent=parent);o.data.materials.append(a)
    return tx
def device(name,w=2):
    parent=group(name,(0,0,0),(0,0,0))
    web=name=='browser'
    ios=name.startswith('i') or name=='blitz'
    h=w*(1262/1875 if web else (2.17 if ios else 1920/1080))
    r=.142 if web else .263 if ios else .206
    rim='68617C' if ios else '877D77'
    p=mat(rim).node_tree.nodes.get('Principled BSDF')
    p.inputs['Metallic'].default_value=.83;p.inputs['Roughness'].default_value=.205
    rect(parent,(0,0,-.008),w+.168,h+.168,.209,r+.087,.034,rim)
    rect(parent,(0,0,.074),w+.111,h+.111,.072,r+.055,.017,'100D19')
    tx=screen(parent,name,w,h,r)
    if not web:
        for i,y in enumerate((.71,.19,-.27)):
            sign=1 if i==0 else -1
            rect(parent,(sign*(w/2+.084),y,-.006),.03,.51 if i==0 else .30,.074,.013,.008,rim)
        if ios and name in ('idaily','iwin'):rect(parent,(0,h/2-.155,.12),.552,.14,.012,.068,.004,'09080A')
        elif not ios:disk(parent,(0,h/2-.066,.12),.034,.009,'09080A')
    return parent,tx
def text3(root,txt,xyz,height,col,depth=.009):
    a=label(root,txt,xyz,height,depth)
    a.data.materials[0]=mat(col)
    return a
def setting(h):
    fl=floor(h)
    bs=mat(h).node_tree.nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=.9;bs.inputs['Coat Weight'].default_value=.0
    return fl
