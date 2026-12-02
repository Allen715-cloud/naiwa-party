"""Continuous skinned frog and non-destructive feline arm rig; repaired rifle guard."""
import bpy, bmesh, math, pathlib
from mathutils import Vector
R=pathlib.Path(__file__).resolve().parents[1]
src=(R/'tools/build_naifrog_v10.py').read_text(encoding='utf-8')
exec(src.split('for s in [-1,1]:')[0])
# Voxel union requires a closed volume, including the tiny top/bottom of the lathe.
body_source=bpy.data.objects['Body'];bm=bmesh.new();bm.from_mesh(body_source.data)
bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(body_source.data);bm.free()
def smoothstep(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def segment_mass(name,a,b,r):
 obj=ball(name,(Vector(a)+Vector(b))/2,(r,r,(Vector(b)-Vector(a)).length/2+r*.65),yellow)
 obj.rotation_euler=(Vector(b)-Vector(a)).to_track_quat('Z','Y').to_euler();return obj
def make_rig(meshes,chains,kind):
 data=bpy.data.armatures.new('ActorSkeleton');rig=bpy.data.objects.new('ActorRig',data);bpy.context.collection.objects.link(rig)
 bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 root=data.edit_bones.new('Root');root.head=(0,0,0);root.tail=(0,0,1)
 for side,pts in chains.items():
  parent=root
  for label,a,b in zip(['Upper','Fore','Hand'],pts,pts[1:]):
   bone=data.edit_bones.new(label+side);bone.head=a;bone.tail=b;bone.parent=parent;parent=bone
 if kind=='frog':
  for side in ['L','R']:
   s=-1 if side=='L' else 1;bone=data.edit_bones.new('Leg'+side);bone.head=(s*.32,.02,.72);bone.tail=(s*.465,.04,.16);bone.parent=root
 bpy.ops.object.mode_set(mode='OBJECT')
 for obj in meshes:
  if obj.type!='MESH':continue
  groups={b.name:obj.vertex_groups.new(name=b.name) for b in data.bones}
  for v in obj.data.vertices:
   pos=obj.matrix_world@v.co;x,y,z=pos;side='L' if x<0 else 'R';pts=chains[side]
   if kind=='frog':
    if .51<z<2.005:
     rx,ry,cy=sample(z);body_edge=rx*math.sqrt(max(0,1-((y-cy)/ry)**2))
    else:body_edge=.58
    arm=smoothstep(.005,.045,abs(x)-body_edge)*(1-smoothstep(1.43,1.58,z))*smoothstep(.65,.73,z)
   else:
    arm=(1-smoothstep(.72,.88,z)) if obj.name.startswith('AnimatedForeleg') else 0
   weights={'Root':1-arm}
   elbow=pts[1][2];wrist=pts[2][2]
   fore=smoothstep(elbow+.10,elbow-.10,z);hand=smoothstep(wrist+.065,wrist-.025,z)
   weights['Upper'+side]=arm*(1-fore);weights['Fore'+side]=arm*fore*(1-hand);weights['Hand'+side]=arm*fore*hand
   if kind=='frog' and z<.80:
    leg=(1-smoothstep(.61,.80,z))*smoothstep(.10,.25,abs(x))
    weights={key:value*(1-leg) for key,value in weights.items()};weights['Leg'+side]=leg
   for key,w in weights.items():
    if w>.00001:groups[key].add([v.index],w,'REPLACE')
  mod=obj.modifiers.new('Continuous skin deformation','ARMATURE');mod.object=rig;obj.parent=rig
 return rig
chains={}
for s,side in [(-1,'L'),(1,'R')]:
 shoulder=(s*.345,0,1.44);elbow=(s*.71,-.045,1.19);wrist=(s*.70,-.10,.90);fingers=(s*.70,-.12,.77)
 chains[side]=[shoulder,elbow,wrist,fingers]
 segment_mass('Upper skin',shoulder,elbow,.145);segment_mass('Forearm skin',elbow,wrist,.113)
 ball('Elbow skin',elbow,(.125,.127,.133),yellow);ball('Hand skin',wrist,(.106,.065,.12),yellow)
 for i in range(4):segment_mass('Finger skin',(s*.70+(i-1.5)*.047,-.105,.862),(s*.70+(i-1.5)*.047,-.12,.755+abs(i-1.5)*.017),.022)
 segment_mass('Thumb skin',(s*.626,-.10,.92),(s*.596,-.12,.835),.032)
 leg=tapered('Leg skin',[(s*.46,.03,.10),(s*.465,.05,.17),(s*.43,.055,.30),(s*.40,.065,.47),(s*.33,.025,.65),(s*.29,.025,.79)],[(.05,.065),(.073,.09),(.105,.11),(.165,.15),(.21,.19),(.12,.11)],yellow)
 bpy.context.view_layer.objects.active=leg;bpy.ops.object.modifier_apply(modifier='Anatomical smoothing')
 ball('Foot skin',(s*.50,-.11,.072),(.20,.245,.068),yellow)
 for i in range(3):ball('Toe skin',(s*.50+(i-1)*.093,-.28,.056),(.064,.10,.046),yellow)
# Fuse shoulders/elbows/hips rather than layering ellipsoids at runtime.
bpy.ops.object.select_all(action='DESELECT')
parts=[o for o in bpy.context.scene.objects if o.type=='MESH']
for obj in parts:obj.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();body=bpy.context.object;body.name='Body'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
remesh=body.modifiers.new('Continuous anatomical surface','REMESH');remesh.mode='VOXEL';remesh.voxel_size=.010
bpy.ops.object.modifier_apply(modifier=remesh.name)
sm=body.modifiers.new('Blend shoulders hips and fingers','SMOOTH');sm.factor=.65;sm.iterations=6;bpy.ops.object.modifier_apply(modifier=sm.name)
# Recess the mouth into the actual head. A fitted skin patch closes it at rest.
cutter=ball('Mouth cutter',(0,-.235,1.663),(.175,.155,.174),None)
bpy.context.view_layer.objects.active=body;mod=body.modifiers.new('Mouth cavity','BOOLEAN');mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=cutter
bpy.ops.object.modifier_apply(modifier=mod.name);bpy.data.objects.remove(cutter,do_unlink=True)
body.data.materials.clear();body.data.materials.append(skin)
for attr in list(body.data.color_attributes):body.data.color_attributes.remove(attr)
col=body.data.color_attributes.new(name='SkinColour',type='FLOAT_COLOR',domain='POINT')
for v in body.data.vertices:
 x,y,z=v.co;edge=(x/.50)**2+((z-1.065)/.36)**2
 belly=1-smoothstep(.96,1.03,edge) if y<-.15 else 0
 hand=(1-smoothstep(.91,1.00,z))*smoothstep(.56,.63,abs(x))*smoothstep(.64,.73,z)
 foot=1-smoothstep(.10,.17,z);olive_weight=max(hand,foot)
 base=Vector((.94,.61,.055)).lerp(Vector((.94,.78,.48)),belly).lerp(Vector((.18,.17,.075)),olive_weight)
 col.data[v.index].color=(*base,1)
for poly in body.data.polygons:poly.use_smooth=True
yellow.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(.94,.61,.055,1)
vs=[];fs=[];N=80;J=24
for j in range(J+1):
 t=max(.0001,j/J)
 for i in range(N):
  a=i*math.tau/N;x=.194*t*math.cos(a);z=1.663+.194*t*math.sin(a);rx,ry,cy=sample(z)
  vs.append((x,cy-ry*math.sqrt(max(.001,1-(x/rx)**2))-.003,z))
for j in range(J):
 for i in range(N):a=j*N+i;b=j*N+(i+1)%N;fs.append((a,a+N,b+N,b))
me=bpy.data.meshes.new('Fitted closed mouth skin');me.from_pydata(vs,[],fs);me.update();patch=bpy.data.objects.new('OpenFacePatch',me);bpy.context.collection.objects.link(patch);me.materials.append(yellow)
for p in me.polygons:p.use_smooth=True
for s in [-1,1]:
 eye=ball('OpenEye',(s*.21,-.154,1.834),(.072,.031,.078),green);eye.rotation_euler.z=s*.38
 pupil=ball('OpenPupil',(s*.218,-.180,1.835),(.047,.015,.055),black);pupil.rotation_euler.z=s*.38
 ball('OpenGlint',(s*.209,-.196,1.857),(.009,.005,.012),tooth)
 line('ClosedEye',[(s*.135,-.185,1.827),(s*.203,-.197,1.855),(s*.263,-.128,1.813)],.014,black)
line('RestMouth',[(-.14,-.191,1.70),(0,-.223,1.689),(.14,-.191,1.70)],.007,mouthmat)
ball('LaughCavity',(0,-.127,1.655),(.166,.075,.163),mouthmat)
ball('LaughTongue',(0,-.19,1.544),(.080,.027,.027),mat('Tongue',(.34,.08,.07),.88))
for i in range(7):
 x=(i-3)*.039;cube('LaughTooth',(x,-.211+abs(x)*.28,1.787-abs(x)*.22),(.039,.041,.045),tooth,.009)
bpy.ops.object.select_all(action='DESELECT')
# Convert face curves before assigning the root skin; all components share one skeleton.
for obj in bpy.context.scene.objects:obj.select_set(True)
bpy.context.view_layer.objects.active=body;bpy.ops.object.convert(target='MESH')
rig=make_rig(list(bpy.context.scene.objects),chains,'frog')
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/naifrog.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/naifrog.glb'),export_format='GLB',export_apply=False)
print('FROG_RIG_OK',len(body.data.vertices))
# Retain reference skin and geometry for visual death pieces, without live skeletons.
for obj in list(bpy.context.scene.objects):
 if obj.type=='ARMATURE' or obj.name.startswith(('Closed','Laugh')):bpy.data.objects.remove(obj,do_unlink=True)
for obj in list(bpy.context.scene.objects):
 if obj.type!='MESH':continue
 obj.modifiers.clear()
 if len(obj.data.polygons)<250:continue
 buckets={}
 for poly in obj.data.polygons:
  c=poly.center;key=(math.floor(c.x*4),math.floor(c.y*4),math.floor(c.z*4));buckets.setdefault(key,[]).append(poly)
 for polys in buckets.values():
  used=sorted({v for p in polys for v in p.vertices});ids={v:i for i,v in enumerate(used)};me=bpy.data.meshes.new('Shard')
  me.from_pydata([obj.data.vertices[v].co for v in used],[],[tuple(ids[v] for v in p.vertices) for p in polys]);me.update()
  shard=bpy.data.objects.new('FrogShard',me);bpy.context.collection.objects.link(shard);shard.matrix_world=obj.matrix_world.copy()
  for m in obj.data.materials:me.materials.append(m)
  if obj.data.color_attributes.get('SkinColour'):
   c=me.color_attributes.new(name='SkinColour',type='FLOAT_COLOR',domain='POINT')
   for old,new in ids.items():c.data[new].color=obj.data.color_attributes['SkinColour'].data[old].color
  for p in me.polygons:p.use_smooth=True
 bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/naifrog_fragments.glb'),export_format='GLB',export_apply=True)
# Preserve the approved cat's geometry, UVs and textures; only add arm deformation weights.
clear();bpy.ops.import_scene.gltf(filepath=str(R/'art_source/v10_backup/maodie.glb'))
for o in list(bpy.data.objects):
 if o.type!='MESH':continue
 bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);o.select_set(False)
# Separate the lower forelegs from the seated abdomen while retaining the approved face.
catbody=bpy.data.objects['CatSculpt'];source=catbody.copy();source.data=catbody.data.copy();source.name='UVTransferSource';bpy.context.collection.objects.link(source)
inner=mat('Inner shoulder fur',(.48,.33,.20),.96);catbody.data.materials.append(inner);inner_index=len(catbody.data.materials)-1
chains={side:[(s*.26,-.08,.86),(s*.28,-.32,.51),(s*.28,-.385,.175),(s*.28,-.48,.11)] for s,side in [(-1,'L'),(1,'R')]}
for s,side in [(-1,'L'),(1,'R')]:
 cut=cube('Separate foreleg',(s*.2075,-.36,.325),(.285,.62,.75),None,0)
 bpy.context.view_layer.objects.active=catbody;mod=catbody.modifiers.new('Foreleg clearance','BOOLEAN');mod.operation='DIFFERENCE';mod.object=cut
 bpy.ops.object.modifier_apply(modifier=mod.name);bpy.data.objects.remove(cut,do_unlink=True)
 for poly in catbody.data.polygons:
  if max(abs(v) for v in poly.normal)>.9999 and poly.center.z<.705:poly.material_index=inner_index
 before=set(bpy.context.scene.objects);pts=chains[side]
 segment_mass('Cat upper',pts[0],pts[1],.11);segment_mass('Cat fore',pts[1],pts[2],.092)
 ball('Cat paw',(s*.28,-.40,.125),(.115,.16,.093),None)
 bpy.ops.object.select_all(action='DESELECT');limbs=list(set(bpy.context.scene.objects)-before)
 for obj in limbs:obj.select_set(True)
 bpy.context.view_layer.objects.active=limbs[0];bpy.ops.object.join();limb=bpy.context.object;limb.name='AnimatedForeleg'+side;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 remesh=limb.modifiers.new('Continuous foreleg','REMESH');remesh.mode='VOXEL';remesh.voxel_size=.009;bpy.ops.object.modifier_apply(modifier=remesh.name)
 sm=limb.modifiers.new('Smooth foreleg','SMOOTH');sm.factor=.6;sm.iterations=4;bpy.ops.object.modifier_apply(modifier=sm.name)
 limb.data.materials.clear()
 for m in source.data.materials:limb.data.materials.append(m)
 for uv in source.data.uv_layers:limb.data.uv_layers.new(name=uv.name)
 transfer=limb.modifiers.new('Preserve tabby fur colours','DATA_TRANSFER');transfer.object=source;transfer.use_loop_data=True;transfer.data_types_loops={'UV'};transfer.loop_mapping='POLYINTERP_NEAREST';bpy.ops.object.modifier_apply(modifier=transfer.name)
 for poly in limb.data.polygons:poly.use_smooth=True
fur=bpy.data.objects.get('FineFur')
if fur:
 bm=bmesh.new();bm.from_mesh(fur.data)
 gone=[v for v in bm.verts if .065<abs(v.co.x)<.35 and v.co.y<-.05 and v.co.z<.70]
 bmesh.ops.delete(bm,geom=gone,context='VERTS');bm.to_mesh(fur.data);bm.free()
belly=ball('Seated belly',(0,.03,.405),(.325,.23,.40),None)
bellymat=mat('Warm belly fur',(1,1,1),.95);attribute=bellymat.node_tree.nodes.new('ShaderNodeVertexColor');attribute.layer_name='SkinColour';bellymat.node_tree.links.new(attribute.outputs['Color'],bellymat.node_tree.nodes.get('Principled BSDF').inputs['Base Color']);belly.data.materials.append(bellymat)
colors=belly.data.color_attributes.new(name='SkinColour',type='FLOAT_COLOR',domain='POINT')
for v in belly.data.vertices:
 x,y,z=v.co;stripe=(.5+.5*math.sin(z*45+math.sin(x*31)*.8))**5*.14
 colors.data[v.index].color=(.55-stripe,.38-stripe*.75,.22-stripe*.4,1)
bpy.data.objects.remove(source,do_unlink=True)
make_rig(list(bpy.context.scene.objects),chains,'cat')
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/maodie_animated_v11.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/maodie.glb'),export_format='GLB',export_apply=False)
print('CAT_RIG_OK')
# The old guard used world coordinates inside a curve then rotated around world origin.
# Rebuild it in the vertical centre plane, connected at both ends to the receiver/stock.
clear();bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/rifle_v8.blend'))
for name in ['TriggerGuard','Trigger']:
 obj=bpy.data.objects.get(name)
 if obj:bpy.data.objects.remove(obj,do_unlink=True)
steel=mat('Guard matte blued steel',(.032,.039,.040),.64,.65)
line('TriggerGuard',[(0,-.17,-.105),(0,-.16,-.22),(0,-.11,-.245),(0,.025,-.235),(0,.065,-.18),(0,.06,-.04)],.012,steel)
line('Trigger',[(0,-.06,-.10),(0,-.055,-.165),(0,-.085,-.195)],.009,steel)
cube('GuardRearMount',(0,-.17,-.102),(.047,.045,.025),steel,.005)
cube('GuardFrontMount',(0,.055,-.045),(.047,.055,.024),steel,.005)
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/rifle_v11.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/rifle.glb'),export_format='GLB',export_apply=True)
print('ACTORS_V11_OK')
