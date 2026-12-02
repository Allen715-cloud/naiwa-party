"""Continuous feline sculpt, photo-projected guardian relief, furnished 40x52m arena.
Uses source photographs as UV inputs inside Blender; no image/UI is passed off as a Meshy mesh.
"""
import bpy, math, random, pathlib, json, sys
from mathutils import Vector
from mathutils.noise import noise_vector
R=pathlib.Path(__file__).resolve().parents[1]
# Reuse only the low-level modeling helpers, never run the v1 scene generator.
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
random.seed(21)
def activate(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
def apply(o):
    activate(o); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def smooth(o):
    for f in o.data.polygons:f.use_smooth=True
def merged(objects,name,voxel=.014):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]; bpy.ops.object.join(); o=objects[0]; o.name=name
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    mod=o.modifiers.new('Continuous sculpt / voxel union','REMESH'); mod.mode='VOXEL'; mod.voxel_size=voxel; mod.use_smooth_shade=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod=o.modifiers.new('Sculpt relaxation','SMOOTH'); mod.factor=.8; mod.iterations=5; bpy.ops.object.modifier_apply(modifier=mod.name)
    smooth(o); return o
def pbr(name,folder,rough=.6):
    m=mat(name,(.8,.8,.8),rough); nd=m.node_tree.nodes; lk=m.node_tree.links; bs=nd.get('Principled BSDF')
    for filename,slot in [('color','Base Color'),('rough','Roughness'),('normal','Normal')]:
        path=R/'assets/textures'/folder/(filename+'.jpg')
        if not path.exists():continue
        t=nd.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(str(path),check_existing=True)
        if filename!='color':t.image.colorspace_settings.name='Non-Color'
        if filename=='normal':
            normal=nd.new('ShaderNodeNormalMap'); normal.inputs['Strength'].default_value=.4; lk.new(t.outputs['Color'],normal.inputs['Color']); lk.new(normal.outputs[0],bs.inputs[slot])
        else:lk.new(t.outputs[0],bs.inputs[slot])
    return m

def cat():
    clear()
    orange=mat('Golden tabby / fur',(.58,.36,.16),.94)
    parts=[]
    def mass(name,loc,scale):
        o=ball(name,loc,scale,orange); parts.append(o); return o
    # Real seated cat proportions: broad haunches, vertical forelegs, a short neck.
    mass('ribcage',(0,.02,.78),(.325,.295,.46))
    mass('haunches',(0,.19,.4),(.35,.35,.40))
    mass('shoulders',(0,-.04,1.04),(.31,.25,.28))
    mass('neck',(0,-.03,1.18),(.24,.24,.26))
    mass('cranium',(0,-.09,1.39),(.335,.25,.255))
    mass('chin',(0,-.245,1.20),(.18,.16,.11))
    for side in [-1,1]:
        mass('cheek',(side*.19,-.17,1.30),(.155,.16,.17))
        mass('muzzle',(side*.066,-.315,1.245),(.105,.083,.072))
        mass('brow',(side*.125,-.255,1.451),(.10,.040,.035))
        mass('folded ear',(side*.285,-.052,1.50),(.11,.115,.075)).rotation_euler[1]=side*.4
        mass('foreleg',(side*.188,-.18,.43),(.105,.13,.39))
        mass('front paw',(side*.19,-.265,.102),(.125,.178,.102))
        mass('rear leg',(side*.267,.18,.24),(.155,.24,.24))
        mass('rear paw',(side*.31,.035,.086),(.13,.23,.086))
    body=merged(parts,'CatSculpt',.0105)
    # Subtle directional fur clumps sculpted into a continuous silhouette.
    for v in body.data.vertices:
        p=v.co; n=v.normal
        amount=(math.sin(p.z*155+noise_vector(p*31).x*4)*.0015+noise_vector(p*63).y*.0018)
        if p.y<-.26 and p.z>1.15:amount*=.25
        v.co+=n*amount
    activate(body); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.012); bpy.ops.object.mode_set(mode='OBJECT')
    body.data.uv_layers.active.name='BakeUV'
    photo_uv=body.data.uv_layers.new(name='PhotoUV')
    for poly in body.data.polygons:
        for li in poly.loop_indices:
            co=body.data.vertices[body.data.loops[li].vertex_index].co
            # Cat source photo: x 65..460, y 4..284 spans the reconstructed head.
            u=(95+(co.x/.75+.5)*320)/517
            v=1-(4+(1.66-co.z)/.61*280)/645
            photo_uv.data[li].uv=(u,v)
    body.data.uv_layers.active=body.data.uv_layers['BakeUV']
    m=orange; nd=m.node_tree.nodes; lk=m.node_tree.links; bs=nd.get('Principled BSDF'); output=nd.get('Material Output')
    coord=nd.new('ShaderNodeTexCoord'); xyz=nd.new('ShaderNodeSeparateXYZ'); lk.new(coord.outputs['Object'],xyz.inputs[0])
    noise=nd.new('ShaderNodeTexNoise'); noise.inputs['Scale'].default_value=12; noise.inputs['Detail'].default_value=4; lk.new(coord.outputs['Object'],noise.inputs['Vector'])
    wave=nd.new('ShaderNodeTexWave'); wave.bands_direction='Z'; wave.inputs['Scale'].default_value=2.2; wave.inputs['Distortion'].default_value=4; wave.inputs['Detail Scale'].default_value=.7; lk.new(coord.outputs['Object'],wave.inputs['Vector'])
    ramp=nd.new('ShaderNodeValToRGB'); ramp.color_ramp.elements[0].position=.28; ramp.color_ramp.elements[0].color=(.48,.315,.16,1); ramp.color_ramp.elements[1].position=.86; ramp.color_ramp.elements[1].color=(.35,.205,.092,1); lk.new(wave.outputs['Color'],ramp.inputs[0])
    mix=nd.new('ShaderNodeMixRGB'); mix.blend_type='MULTIPLY'; mix.inputs[0].default_value=.20; lk.new(ramp.outputs[0],mix.inputs[1]); lk.new(noise.outputs['Fac'],mix.inputs[2])
    uv=nd.new('ShaderNodeUVMap'); uv.uv_map='PhotoUV'; photo=nd.new('ShaderNodeTexImage'); photo.image=bpy.data.images.load(str(R/'assets/reference/cat_reference.png')); lk.new(uv.outputs[0],photo.inputs['Vector'])
    def mathnode(op,a,b):
        n=nd.new('ShaderNodeMath'); n.operation=op
        if isinstance(a,(int,float)):n.inputs[0].default_value=a
        else:lk.new(a,n.inputs[0])
        if isinstance(b,(int,float)):n.inputs[1].default_value=b
        else:lk.new(b,n.inputs[1])
        return n.outputs[0]
    ymask=mathnode('MULTIPLY',mathnode('SUBTRACT',-.20,xyz.outputs['Y']),24)
    zmask=mathnode('MULTIPLY',mathnode('SUBTRACT',xyz.outputs['Z'],1.1),15)
    xmask=mathnode('MULTIPLY',mathnode('SUBTRACT',.36,mathnode('ABSOLUTE',xyz.outputs['X'],0)),25)
    mask=mathnode('MINIMUM',mathnode('MINIMUM',ymask,zmask),xmask); clamp=nd.new('ShaderNodeClamp'); lk.new(mask,clamp.inputs[0])
    chestmask=mathnode('MULTIPLY',mathnode('SUBTRACT',-.13,xyz.outputs['Y']),8)
    chestmask=mathnode('MINIMUM',chestmask,mathnode('MULTIPLY',mathnode('SUBTRACT',.24,mathnode('ABSOLUTE',xyz.outputs['X'],0)),8))
    chestmask=mathnode('MINIMUM',chestmask,mathnode('MULTIPLY',mathnode('SUBTRACT',xyz.outputs['Z'],.55),5))
    chestclamp=nd.new('ShaderNodeClamp'); lk.new(chestmask,chestclamp.inputs[0])
    chest=nd.new('ShaderNodeMixRGB'); lk.new(chestclamp.outputs[0],chest.inputs[0]); lk.new(mix.outputs[0],chest.inputs[1]); chest.inputs[2].default_value=(.64,.50,.31,1)
    blend=nd.new('ShaderNodeMixRGB'); lk.new(clamp.outputs[0],blend.inputs[0]); lk.new(chest.outputs[0],blend.inputs[1]); lk.new(photo.outputs[0],blend.inputs[2])
    # Bake procedural fur and projected facial color to portable glTF textures.
    emission=nd.new('ShaderNodeEmission'); lk.new(blend.outputs[0],emission.inputs['Color']); lk.new(emission.outputs[0],output.inputs['Surface'])
    image=bpy.data.images.new('Maodie fur albedo 2K',width=2048,height=2048)
    target=nd.new('ShaderNodeTexImage'); target.image=image; nd.active=target
    bpy.context.scene.render.engine='CYCLES'; bpy.context.scene.cycles.samples=1
    activate(body); bpy.ops.object.bake(type='EMIT',margin=8)
    image.filepath_raw=str(R/'assets/textures/maodie_fur.png'); image.file_format='PNG'; image.save()
    baked=mat('Maodie / baked fur',(.8,.8,.8),.96); n=baked.node_tree.nodes; l=baked.node_tree.links; t=n.new('ShaderNodeTexImage'); t.image=image; l.new(t.outputs[0],n.get('Principled BSDF').inputs['Base Color']); body.data.materials.clear(); body.data.materials.append(baked)
    # Warm translucent iris rims, restrained pupils and a small wet nose.
    iris=mat('Olive amber iris',(.18,.16,.075),.3); pupil=mat('Eye cornea',(.009,.014,.009),.11); nose=mat('Rose brown nose',(.23,.105,.075),.38); cream=mat('Whiskers',(.72,.66,.51),.85)
    for side in [-1,1]:
        # Keep photographed almond-shaped eyelids; projecting spheres produced toy eyes.
        for j in range(5):
            line('Whisker',[(side*.11,-.386,1.235-j*.009),(side*.27,-.41,1.23-j*.018),(side*(.43+j*.018),-.32,1.27-j*.027)],.0011,cream)
    n=ball('Nose',(0,-.393,1.258),(.030,.012,.014),nose)
    line('Philtrum',[(0,-.4,1.253),(0,-.4,1.224)],.002,nose)
    for side in [-1,1]:line('Mouth',[(0,-.4,1.224),(side*.07,-.39,1.216)],.0018,nose)
    tail=line('Tail',[(0,.36,.22),(.30,.48,.10),(.49,.20,.10),(.43,-.17,.10),(.23,-.42,.12),(-.04,-.44,.14)],.065,orange)
    activate(tail); bpy.ops.object.convert(target='MESH'); tail=bpy.context.object
    # Tail uses a simple fur colored material so export does not depend on bake-only nodes.
    tail.data.materials.clear(); tail.data.materials.append(mat('Tail fur',(.40,.235,.09),.95))
    ball('Tail tip',(-.04,-.44,.14),(.065,.065,.065),tail.data.materials[0])
    # Fine tapered strands, merged into one draw call instead of toy-like raised stripes.
    verts=[]; faces=[]
    eligible=[v for v in body.data.vertices if not (v.co.y<-.24 and v.co.z>1.13)]
    for i in range(4500):
        v=random.choice(eligible); p=v.co; n=v.normal.normalized(); tangent=n.cross(Vector((0,1,.1))).normalized(); h=random.uniform(.008,.019); w=.0008
        k=len(verts); verts.extend([p-tangent*w,p+tangent*w,p+n*h+Vector((0,0,-h*.6))]); faces.append((k,k+1,k+2))
    mesh=bpy.data.meshes.new('Fur filaments'); mesh.from_pydata(verts,[],faces); o=bpy.data.objects.new('FineFur',mesh); bpy.context.collection.objects.link(o); o.data.materials.append(mat('Fine golden hair',(.40,.255,.12),1))
    # Store unrigged sculpt source and export the game mesh.
    export('maodie')
    # Offline fracture groups: the actual textured mesh, not generic cubes.
    originals=list(bpy.context.scene.objects)
    chunks=[]
    for obj in originals:
        if obj.type=='CURVE':activate(obj); bpy.ops.object.convert(target='MESH'); obj=bpy.context.object
        if obj.type!='MESH':continue
        apply(obj); me=obj.data; buckets={}
        me.calc_loop_triangles()
        for tri in me.loop_triangles:
            center=sum((me.vertices[i].co for i in tri.vertices),Vector())/3
            key=tuple(math.floor(v*4) for v in center)+(tri.material_index,)
            buckets.setdefault(key,[]).append(tri)
        for key,tris in buckets.items():
            vs=[]; fs=[]; uvs=[]; center=Vector((key[0]/4+.125,key[1]/4+.125,key[2]/4+.125))
            for tri in tris:
                k=len(vs); vs.extend([me.vertices[i].co-center for i in tri.vertices]); fs.append((k,k+1,k+2))
                if me.uv_layers.active:uvs.extend([me.uv_layers.active.data[i].uv.copy() for i in tri.loops])
            cm=bpy.data.meshes.new('Fracture'); cm.from_pydata(vs,[],fs); cm.update(); co=bpy.data.objects.new('Fragment',cm); bpy.context.collection.objects.link(co); co.location=center
            if obj.data.materials:cm.materials.append(obj.data.materials[min(key[3],len(obj.data.materials)-1)])
            if uvs:
                layer=cm.uv_layers.new()
                for i,uv in enumerate(uvs):layer.data[i].uv=uv
            smooth(co)
            if obj.name=='CatSculpt':
                shell=co.modifiers.new('Fragment thickness','SOLIDIFY'); shell.thickness=.035; shell.offset=-1; shell.use_rim=True
            chunks.append(co)
        bpy.data.objects.remove(obj,do_unlink=True)
    bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/maodie_fragments.glb'),export_format='GLB',export_apply=True)
    # Reload the preserved sculpt for its menu render.
    bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/maodie.blend'))
    lighting(); bpy.context.scene.cycles.samples=32
    area('Key',(2,-3,4),(1,.84,.66),240,3,(0,0,1)); area('Rim',(-2,2,3),(.6,.73,1),350,2,(0,0,1))
    camera((1.2,-5.3,1.90),(0,-.02,.85),55); cube('Floor',(0,0,-.08),(200,200,.1),mat('Backdrop',(.04,.06,.055)))
    render('maodie')
    print('CAT_V2_DONE')

def guardian():
    clear(); jade=mat('Oxidized jade',(.045,.13,.055),.65)
    front=mat('Provided parody image / projected relief',(.8,.8,.8),.75)
    n=front.node_tree.nodes; l=front.node_tree.links; tex=n.new('ShaderNodeTexImage'); tex.image=bpy.data.images.load(str(R/'assets/reference/guardian_reference.png')); bs=n.get('Principled BSDF'); l.new(tex.outputs[0],bs.inputs['Base Color'])
    vs=[]; fs=[]; uv=[]; nx=80; nz=100
    for j in range(nz+1):
        v=j/nz; z=v*4.5
        profile=[(0,.78),(.12,1),(.36,1),(.51,.91),(.62,.72),(.79,.71),(.92,.51),(1,.06)]
        for (va,wa),(vb,wb) in zip(profile,profile[1:]):
            if va<=v<=vb:taper=wa+(wb-wa)*(v-va)/(vb-va); break
        for i in range(nx+1):
            u=i/nx; x=(u-.5)*3.7*taper
            relief=.16+.40*math.exp(-((x/.75)**2+((z-2.4)/.8)**2))+.18*math.exp(-((x/1.4)**2+((z-1.2)/.9)**2))
            vs.append((x,-relief,z)); uv.append((x/3.7+.5,.015+v*.795))
    for j in range(nz):
        for i in range(nx):a=j*(nx+1)+i; fs.append((a,a+1,a+nx+2,a+nx+1))
    mesh=bpy.data.meshes.new('Sculpted image relief'); mesh.from_pydata(vs,[],fs); mesh.update(); o=bpy.data.objects.new('GuardianRelief',mesh); bpy.context.collection.objects.link(o); mesh.materials.append(front)
    uvl=mesh.uv_layers.new()
    for face in mesh.polygons:
        for li in face.loop_indices:uvl.data[li].uv=uv[mesh.loops[li].vertex_index]
    smooth(o); sol=o.modifiers.new('Solid statue backing','SOLIDIFY'); sol.thickness=.25
    ring('Jade halo',(0,.05,3.04),1.46,.13,jade,True)
    cube('Statue pedestal-col',(0,0,-.16),(4.15,1.75,.35),jade,.08)
    ball('Back of statue',(0,.34,1.76),(1.35,.50,1.5),jade)
    export('guardian')
    print('GUARDIAN_DONE')

def room():
    bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/v1_backup/millennium_room.blend'))
    # Increase floor area by 2.25x without inflating seats and tabletop props.
    architectural=('Foundation','BackWall','FrontWall','SideWall','Skirting','PictureRail','Cornice','Rug')
    anchors=[(-10,2),(8,-8),(-3,1.5),(3,-2.8),(10,6),(0,15.5),(-5,8),(4,6),(-4,-8),(6,-1),(-13,-8),(-13,6),(0,-10),(0,1),(0,11)]
    bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        if o.type in ['LIGHT','CAMERA'] or o.name.startswith('MarbleTile'):bpy.data.objects.remove(o,do_unlink=True); continue
        if o.name.startswith(architectural):
            o.location.x*=1.5; o.location.y*=1.5; o.scale.x*=1.5; o.scale.y*=1.5
        else:
            center=sum((o.matrix_world@Vector(p) for p in o.bound_box),Vector())/8
            choices=anchors
            if 'Shelf' in o.name or o.name.startswith(('Book','Cardboard','Paper','TubeHole','Loose','DisplayVase','Neck')):choices=[(10,6)]
            elif o.name.startswith(('TV','CRT','Cabinet','Speaker','Vase','Porcelain','Flower','Plum')):choices=[(0,15.5)]
            elif o.name.startswith(('Window','Curtain')):choices=[(-13,-8),(-13,6)]
            elif o.name.startswith(('Sofa','Seat','BackCushion','Tuft')):choices=[(-10,2),(8,-8)]
            elif o.name.startswith(('Table','Tea','Lid')):choices=[(-3,1.5),(3,-2.8)]
            elif o.name.startswith('Screen'):choices=[(-5,8),(4,6),(-4,-8),(6,-1)]
            elif o.name.startswith(('Pendant','Frosted')):choices=[(0,-10),(0,1),(0,11)]
            ax,ay=min(choices,key=lambda a:(center.x-a[0])**2+(center.y-a[1])**2)
            o.location.x+=ax*.5; o.location.y+=ay*.5
            if choices==[(0,15.5)]:o.location.x+=10
    plaster=pbr('PBR warm plaster','grey_plaster'); fabric=pbr('PBR woven upholstery','fabric_pattern_05'); tiles=pbr('PBR aged stone tile','floor_tiles_06')
    wood=bpy.data.materials.get('Walnut lacquer'); gold=bpy.data.materials.get('Brushed brass'); dark=mat('Dark lacquer',(.045,.028,.017),.38); ivory=mat('Ceiling plaster',(.42,.40,.34),.88)
    for o in bpy.context.scene.objects:
        if o.type!='MESH':continue
        for i,m in enumerate(o.data.materials):
            if m and 'Warm ivory' in m.name:o.data.materials[i]=plaster
            elif m and 'Jade upholstery' in m.name:o.data.materials[i]=fabric
    floor=cube('Tiled floor',(0,0,.006),(40.0,52.0,.025),tiles,0)
    for loop in floor.data.uv_layers.active.data:loop.uv.x*=10; loop.uv.y*=13
    # Real ceiling, coffers, moulding, wall sockets and radiator add scale cues.
    cube('Ceiling-col',(0,0,8.15),(40.5,52.5,.3),ivory)
    for x in [-18.5,18.5]:
        cube('Ceiling cornice',(x,0,7.82),(.5,52,.24),wood)
        for y in [-17,0,17]:
            cube('Pilaster-col',(x,y,3.8),(.7,.85,7.6),wood,.05)
            cube('Pilaster inset',(x+(.37 if x<0 else -.37),y,3.8),(.03,.53,6.5),gold,.01)
    for y in [-24,-12,0,12,24]:cube('Coffered beam',(0,y,7.78),(38,.27,.32),wood)
    for x,y in [(-13,12),(11,-13),(-11,-2),(13,7)]:
        cube('Ottoman-col',(x,y,.65),(2.0,1.5,1.3),wood,.12); cube('Ottoman cushion',(x,y,1.36),(2.05,1.55,.24),fabric,.13)
    for x,y in [(-16,-19),(16,-16),(-15,18)]:
        cyl('Planter-col',(x,y,.65),.65,1.3,dark)
        for i in range(11):
            a=i*math.tau/11; top=(x+math.cos(a)*.9,y+math.sin(a)*.9,2.3+random.random())
            line('Plant stem',[(x,y,1.1),top],.025,mat('PlantGreen',(.06,.13,.055),.9))
            leaf=ball('Leaf',top,(.17,.43,.05),bpy.data.materials['PlantGreen']); leaf.rotation_euler=(.5,a*.2,a)
    # Chinese carved screens with visible panel / lattice construction.
    for x,y in [(-9,-14),(7,13),(-4,5),(12,-5)]:
        for dx in [-1.3,1.3]:cube('New screen post-col',(x+dx,y,1.65),(.15,.4,3.3),wood)
        cube('New screen lower-col',(x,y,1.05),(2.6,.22,2.1),wood)
        for dx in [-1,-.5,0,.5,1]:cube('New screen lattice',(x+dx,y,2.65),(.04,.16,1.0),gold,.006)
        for z in [2.2,2.7,3.2]:cube('New screen lattice',(x,y,z),(2.5,.16,.04),gold,.006)
    # Wall decor, realistic furniture context, distinct long cross-room routes.
    for x in [-9,9]:
        cube('PictureFrame',(x,25.40,4.1),(3.3,.12,2.5),wood)
        cube('PictureMount',(x,25.31,4.1),(3.05,.08,2.25),ivory)
        for j in range(7):
            line('Mountain ink',[(x-1.3,25.24,3.5+j*.07),(x-.45+j*.10,25.24,4.5+j*.04),(x+.9,25.24,3.7+j*.08)],.035,dark)
    export('millennium_room')
    lighting(); bpy.context.scene.cycles.samples=32
    for y in [-19,-7,7,20]:area('Ceiling light',(0,y,7.5),(1,.77,.50),1600,5,(0,y,0))
    area('Window spill',(-17,8,5),(.52,.68,1),1400,8,(0,4,0))
    camera((16,-23,6.3),(0,7,1.8),22); render('room')
    camera((0,-22,2.5),(0,23,2.4),22); render('redlight')
    camera((15,-19,4.5),(-3,5,1.4),23); render('bomb')
    camera((-15,19,4.2),(4,-12,1.4),22); render('rifle')
    print('ROOM_V2_DONE')

args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['cat','guardian','room']
for name in args:globals()[name]()
