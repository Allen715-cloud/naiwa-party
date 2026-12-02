"""Retain the V18 sculpt design, but give articulating parts separate topology.
The first-person asset is extracted from this exported mesh, never remodelled.
"""
import bpy, bmesh, math, json, random
from pathlib import Path
from mathutils import Vector
from mathutils.kdtree import KDTree
R=Path(__file__).resolve().parents[1]
source=(R/'tools/actors_v18.py').read_text(encoding='utf-8')
exec(source.split('def frog():')[0])
base_union=union

def assemble(parts,name,voxel):
    if name!='CatSculpt':return base_union(parts,name,voxel)
    groups={'Torso':[],'Tail':[],'ArmL':[],'ArmR':[],'LegL':[],'LegR':[]}
    for o in parts:
        center=sum((o.matrix_world@Vector(c) for c in o.bound_box),Vector())/8
        side='L' if center.x<0 else 'R'
        key='Torso'
        if o.name.startswith(('Front leg','Front paw','Soft toe')):key='Arm'+side
        elif o.name.startswith(('Seated thigh','Rear foot')):key='Leg'+side
        elif o.name.startswith('Curved resting tail'):key='Tail'
        groups[key].append(o)
    components=[]
    for name,objects in groups.items():
        o=base_union(objects,name,voxel)
        if name.startswith('Leg'):
            # Bury the upper thigh inside the pelvis so the independent hip
            # retains a continuous outer contour when it rotates.
            for v in o.data.vertices:
                blend=ss(.25,.55,v.co.z)
                v.co.x-=math.copysign(.08*blend,v.co.x)
        g=o.vertex_groups.new(name='Region'+name);g.add(list(range(len(o.data.vertices))),1,'REPLACE')
        components.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in components:o.select_set(True)
    bpy.context.view_layer.objects.active=components[0];bpy.ops.object.join()
    o=bpy.context.object;o.name='CatSculpt';return o
union=assemble

def regions(body):
    result=[]
    for v in body.data.vertices:
        region=max(((g.weight,body.vertex_groups[g.group].name[6:]) for g in v.groups if body.vertex_groups[g.group].name.startswith('Region')),default=(1,'Torso'))[1]
        result.append(region)
    return result

def mouth(body):
    # Keep an exact copy of the neutral muzzle surface; reveal a real recessed
    # cavity rather than placing a coloured ball in front of the chin.
    patch=body.copy();patch.data=body.data.copy();bpy.context.collection.objects.link(patch);patch.name='OpenCatMuzzle'
    bm=bmesh.new();bm.from_mesh(patch.data)
    remove=[]
    for f in bm.faces:
        p=f.calc_center_median()
        if p.y>-.30 or (p.x/.105)**2+((p.z-1.245)/.083)**2>1.35:remove.append(f)
    bmesh.ops.delete(bm,geom=remove,context='FACES');bm.to_mesh(patch.data);bm.free()
    dark=mat('Cat mouth mucosa',(.026,.006,.009),.7)
    cutter=ball('Jaw cavity cutter',(0,-.404,1.248),(.080,.073,.054),dark)
    # Boolean only the torso solid. Intersecting independent arm/tail solids
    # must never be submitted together to a volumetric Boolean solver.
    torso=body.copy();torso.data=body.data.copy();bpy.context.collection.objects.link(torso)
    original_labels=regions(body)
    for obj,keep_torso in [(torso,True),(body,False)]:
        bm=bmesh.new();bm.from_mesh(obj.data);bm.verts.ensure_lookup_table()
        remove=[v for v in bm.verts if (original_labels[v.index]=='Torso')!=keep_torso]
        bmesh.ops.delete(bm,geom=remove,context='VERTS');bm.to_mesh(obj.data);bm.free()
    torso.data.materials.append(dark)
    active(torso);mod=torso.modifiers.new('Recessed feline mouth','BOOLEAN');mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=cutter
    bpy.ops.object.modifier_apply(modifier=mod.name);bpy.data.objects.remove(cutter,do_unlink=True)
    assert len(torso.data.vertices)>20000,'Mouth Boolean removed the torso'
    active(body);torso.select_set(True);bpy.ops.object.join()
    tongue=mat('Cat tongue',(.27,.07,.09),.69)
    ball('LaughCatTongue',(0,-.397,1.215),(.030,.024,.010),tongue)
    ivory=mat('Cat enamel',(.76,.70,.56),.42)
    for s in [-1,1]:
        ball('LaughCatTooth',(s*.045,-.446,1.275),(.008,.010,.014),ivory)
    # Jaw movement belongs to the face mesh; the rest of the silhouette stays
    # intact. Fur and cavity receive the same displacement.
    for o in [body]+[n for n in bpy.context.scene.objects if n.name.startswith(('FineFur','LaughCat'))]:
        if o.type!='MESH':continue
        active(o);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        o.shape_key_add(name='Basis');key=o.shape_key_add(name='CatExpression')
        for v in key.data:
            x,y,z=v.co
            jaw=ss(-.25,-.38,y)*(1-ss(.075,.14,abs(x)))*(1-ss(1.235,1.288,z))*ss(1.12,1.20,z)
            v.co.z-=.049*jaw;v.co.y+=.006*jaw
            eye=math.exp(-((abs(x)-.155)/.068)**4)*math.exp(-((z-1.477)/.060)**4)*ss(-.26,-.36,y)
            v.co.z-=(z-1.477)*.42*eye
    # The neutral mouth line travels with the neutral patch and disappears
    # when the jaw opens, avoiding a closed smile across the open cavity.
    for o in list(bpy.context.scene.objects):
        if o.name.startswith('Mouth'):o.name='OpenCatMouthLine'

def rig_objects(body,chains,frog,sample=None):
    mouth(body)
    meshes=[o for o in bpy.context.scene.objects if o.type in ['MESH','CURVE']]
    for o in meshes:
        active(o)
        if o.type=='CURVE':bpy.ops.object.convert(target='MESH')
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    labels=regions(body)
    tree=KDTree(len(body.data.vertices))
    for v in body.data.vertices:tree.insert(v.co,v.index)
    tree.balance()
    data=bpy.data.armatures.new('Independent cat anatomy V28');rig=bpy.data.objects.new('ActorRig',data);bpy.context.collection.objects.link(rig)
    active(rig);bpy.ops.object.mode_set(mode='EDIT')
    def bone(name,a,b,parent='Root'):
        q=data.edit_bones.new(name);q.head=a;q.tail=b
        if parent:q.parent=data.edit_bones[parent]
        return q
    bone('Root',(0,0,0),(0,0,.7),None);bone('Spine',(0,0,1.0),(0,0,1.8))
    for side,pts in chains.items():
        parent='Root'
        for label,a,b in zip(['Upper','Fore','Hand'],pts,pts[1:]):bone(label+side,a,b,parent);parent=label+side
        s=-1 if side=='L' else 1
        bone('Leg'+side,(s*.32,.14,.43),(s*.35,-.03,.092))
    bone('Tail',(0,.43,.24),(.26,.52,.16))
    bpy.ops.object.mode_set(mode='OBJECT')
    counts={}
    for o in meshes:
        labels_o=labels if o==body else [labels[tree.find(v.co)[1]] if o.name=='FineFur' else 'Torso' for v in o.data.vertices]
        skin_points=[v.co.copy() for v in o.data.vertices]
        if o.name=='FineFur':
            for face in o.data.polygons:
                # A strand is one primitive: all corners must share its root
                # weights, even near overlapping arm/torso/tail surfaces.
                root=(o.data.vertices[face.vertices[0]].co+o.data.vertices[face.vertices[1]].co)*.5
                label=labels[tree.find(root)[1]]
                for index in face.vertices:labels_o[index]=label;skin_points[index]=root
        o.vertex_groups.clear();groups={b.name:o.vertex_groups.new(name=b.name) for b in data.bones}
        for v,key in zip(o.data.vertices,labels_o):
            weights={'Root':1.0}
            if key.startswith('Arm'):
                side=key[-1];z=skin_points[v.index].z
                fore=ss(.68,.46,z);hand=ss(.23,.14,z)
                weights={'Upper'+side:1-fore,'Fore'+side:fore*(1-hand),'Hand'+side:fore*hand}
            elif key.startswith('Leg'):weights={key:1.0}
            elif key=='Tail':weights={'Tail':1.0}
            for k,w in weights.items():
                if w>1e-6:groups[k].add([v.index],w,'REPLACE')
            if o==body:counts[key]=counts.get(key,0)+1
        mod=o.modifiers.new('Independent anatomical skin','ARMATURE');mod.object=rig;mod.use_deform_preserve_volume=True;o.parent=rig
    (R/'tests/cat_regions_v28.json').write_text(json.dumps(counts,indent=2),encoding='utf-8')
    return rig

def validate(body,name):
    # Six independent closed components are deliberate. No surface can connect
    # the tail to a paw. The mouth opening is the sole intentional cavity.
    print('CAT_V28_TOPOLOGY',len(body.data.vertices),regions(body).count('Tail'),flush=True)

def save_actor(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/maodie_v28.blend'))
    bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/maodie.glb'),export_format='GLB',export_apply=False)
    print('CAT_V28_SAVED',flush=True)

code=source.split('def cat():')[1].split("if __name__")[0]
code='def cat():'+code
code=code.replace("mod.ratio=.28","mod.ratio=.45")
code=code.replace("'Maodie V18 albedo'","'Maodie V28 albedo'").replace("maodie_v18.png","maodie_v28.png").replace("V18 baked tabby fur","V28 baked tabby fur")
# Break the large regular rings with layered, softly interrupted coat markings.
code=code.replace('x*38+2.4*math.sin(z*8)+y*6+n*.9','x*31+2.1*math.sin(z*7+y*4)+y*8+noise_vector(Vector(p)*17).x*2.4')
code=code.replace('stripe*.38','stripe*(.80 if y<-.20 and z<1.12 and abs(x)>.13 else .38)')
code=code.replace('(.118,.16,.102)','(.112,.145,.085)').replace('-.52,.098','-.535,.098').replace('(.039,.070,.062)','(.038,.068,.055)')
code=code.replace(' for v in body.data.vertices:\n  p=v.co;face', ' normals=[v.normal.copy() for v in body.data.vertices]\n for v in body.data.vertices:\n  p=v.co;face').replace('v.co+=v.normal*amount','v.co+=normals[v.index]*amount')
exec(code)
cat()
