"""V10 reference silhouette, surface-coloured abdomen and articulated limbs."""
import bpy, math, pathlib
from mathutils import Vector
R=pathlib.Path(__file__).resolve().parents[1]
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
clear()
yellow=mat('Golden yellow skin',(.96,.66,.085),.64)
olive=mat('Olive hands and feet',(.20,.18,.082),.78)
green=mat('Green iris',(.17,.57,.075),.36)
black=mat('Black pupils',(.003,.006,.002),.22)
mouthmat=mat('Mouth interior',(.038,.007,.005),.86)
tooth=mat('Warm ivory teeth',(.96,.91,.76),.5)
skin=mat('Continuous yellow and cream skin',(1,1,1),.68)
attr=skin.node_tree.nodes.new('ShaderNodeVertexColor');attr.layer_name='SkinColour'
skin.node_tree.links.new(attr.outputs['Color'],skin.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
# z, half width, front/back radius, centre offset. The head flows into the shoulders.
profile=[(.51,.025,.06,.03),(.57,.25,.23,.025),(.70,.44,.34,.00),(.87,.565,.405,-.025),(1.06,.585,.425,-.045),(1.24,.535,.365,-.015),(1.42,.405,.27,.012),(1.58,.287,.224,.025),(1.77,.259,.22,.012),(1.91,.216,.181,.00),(1.98,.12,.11,0),(2.005,.003,.003,0)]
def sample(z):
 k=next((i for i in range(len(profile)-1) if profile[i][0]<=z<=profile[i+1][0]),len(profile)-2)
 p0=profile[max(0,k-1)];p1=profile[k];p2=profile[k+1];p3=profile[min(len(profile)-1,k+2)]
 t=(z-p1[0])/(p2[0]-p1[0]);out=[]
 for j in range(1,4):
  m1=(p2[j]-p0[j])/(p2[0]-p0[0])*(p2[0]-p1[0]);m2=(p3[j]-p1[j])/(p3[0]-p1[0])*(p2[0]-p1[0])
  out.append((2*t**3-3*t*t+1)*p1[j]+(t**3-2*t*t+t)*m1+(-2*t**3+3*t*t)*p2[j]+(t**3-t*t)*m2)
 return out
vs=[];fs=[];N=128;J=112
for j in range(J+1):
 z=.51+(2.005-.51)*j/J;rx,ry,cy=sample(z)
 for i in range(N):
  a=math.tau*i/N;vs.append((rx*math.cos(a),cy+ry*math.sin(a),z))
for j in range(J):
 for i in range(N):a=j*N+i;b=j*N+(i+1)%N;fs.append((a,b,b+N,a+N))
me=bpy.data.meshes.new('Continuous pear skin');me.from_pydata(vs,[],fs);me.update()
o=bpy.data.objects.new('Body',me);bpy.context.collection.objects.link(o);me.materials.append(skin)
col=me.color_attributes.new(name='SkinColour',type='FLOAT_COLOR',domain='POINT')
for i,(x,y,z) in enumerate(vs):
 # Cream oval is pigment on the body, without an extra shell or belly rim.
 edge=(x/.505)**2+((z-1.055)/.38)**2
 blend=max(0,min(1,(1.04-edge)/.08)) if y<-.15 else 0
 a=(.96,.66,.085);b=(.94,.80,.51)
 col.data[i].color=(*(a[k]*(1-blend)+b[k]*blend for k in range(3)),1)
for p in me.polygons:p.use_smooth=True
def tapered(name,points,radii,material):
 verts=[];faces=[];n=32
 for i,p in enumerate(points):
  for j in range(n):
   a=j*math.tau/n;verts.append((p[0]+radii[i][0]*math.cos(a),p[1]+radii[i][1]*math.sin(a),p[2]))
 for i in range(len(points)-1):
  for j in range(n):a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n))
 faces.extend([tuple(reversed(range(n))),tuple((len(points)-1)*n+j for j in range(n))])
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();obj=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(obj);me.materials.append(material)
 for f in me.polygons:f.use_smooth=True
 sub=obj.modifiers.new('Anatomical smoothing','SUBSURF');sub.levels=2
 return obj
for s in [-1,1]:
 # Smaller eyes seated on the sides of the head, slightly angled outward.
 eye=ball('OpenEye',(s*.212,-.155,1.834),(.077,.033,.081),green);eye.rotation_euler.z=s*.38
 pupil=ball('OpenPupil',(s*.219,-.180,1.835),(.047,.016,.056),black);pupil.rotation_euler.z=s*.38
 ball('OpenGlint',(s*.208,-.196,1.857),(.011,.006,.014),tooth)
 line('ClosedEye',[(s*.148,-.184,1.837),(s*.207,-.194,1.86),(s*.264,-.13,1.825)],.011,black)
 # Splayed, tapered legs, with visible ankle transition rather than ball-shaped knees.
 leg=tapered('LegL' if s<0 else 'LegR',[(s*.46,.03,.10),(s*.465,.05,.17),(s*.43,.055,.30),(s*.40,.065,.47),(s*.33,.025,.65),(s*.29,.025,.79)],[(.05,.065),(.073,.09),(.105,.11),(.165,.15),(.21,.19),(.12,.11)],yellow)
 feet=[ball('Foot',(s*.49,-.095,.075),(.19,.245,.068),olive)]
 for j in range(3):
  feet.append(ball('Toe',(s*.49+(j-1)*.093,-.272,.060),(.062,.103,.049),olive))
 bpy.ops.object.select_all(action='DESELECT')
 for f in feet:f.select_set(True)
 bpy.context.view_layer.objects.active=feet[0];bpy.ops.object.join();foot=feet[0]
 remesh=foot.modifiers.new('Unified webbed foot','REMESH');remesh.mode='VOXEL';remesh.voxel_size=.011
 bpy.ops.object.modifier_apply(modifier=remesh.name)
 smooth=foot.modifiers.new('Soft webbing','SMOOTH');smooth.factor=.6;smooth.iterations=3;bpy.ops.object.modifier_apply(modifier=smooth.name)
 for poly in foot.data.polygons:poly.use_smooth=True
 pivot=Vector((s*.31,.025,.70))
 for v in leg.data.vertices:v.co-=pivot
 leg.location=pivot;foot.parent=leg;foot.location-=pivot
line('RestMouth',[(-.14,-.192,1.691),(-.07,-.217,1.685),(0,-.225,1.682),(.07,-.217,1.685),(.14,-.192,1.691)],.007,mouthmat)
line('RestMouthLip',[(-.125,-.195,1.674),(0,-.224,1.668),(.125,-.195,1.674)],.009,yellow)
ball('LaughMouth',(0,-.234,1.659),(.181,.042,.171),mouthmat)
ball('LaughTongue',(0,-.273,1.552),(.083,.015,.026),mat('Tongue',(.35,.09,.08),.86))
for i in range(7):
 x=(i-3)*.043;cube('LaughTooth',(x,-.273+abs(x)*.14,1.763-abs(x)*.24),(.042,.022,.038),tooth,.007)
for side in ['L','R']:
 s=-1 if side=='L' else 1
 # Rounded tapered sections overlap at the elbow; their axes are posed in Godot.
 for name,radii in [('Upper',[(.08,.08),(.132,.132),(.152,.15),(.154,.149),(.140,.135),(.124,.12),(.10,.10)]),('Fore',[(.105,.10),(.124,.12),(.12,.117),(.10,.10),(.088,.085),(.07,.07),(.045,.045)])]:
  tapered(name+side,[(0,0,-.5+i/6) for i in range(7)],radii,yellow)
 hand=bpy.data.objects.new('Hand'+side,None);bpy.context.collection.objects.link(hand)
 objects=[ball('Palm',(0,0,0),(.084,.047,.102),olive)]
 for i in range(4):
  x=(i-1.5)*.038
  objects.append(ball('Finger',(x,-.004,-.097+abs(i-1.5)*.01),(.025,.035,.069),olive))
 objects.append(ball('Thumb',(-.074 if side=='L' else .074,-.012,-.022),(.032,.034,.068),olive))
 for obj in objects:obj.parent=hand
 shoulder=Vector((s*.37,0,1.425));elbow=Vector((s*.59,-.075,1.15));wrist=Vector((s*.54,-.20,.875))
 for part,a,b in [('Upper',shoulder,elbow),('Fore',elbow,wrist)]:
  obj=bpy.data.objects[part+side];obj.location=(a+b)/2;obj.scale.z=(a-b).length+.10;obj.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
 hand.location=wrist
export('naifrog')
# Fragment meshes retain vertex pigment as well as their original materials.
for obj in list(bpy.data.objects):
 if obj.name.startswith(('Closed','Laugh')):bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.convert(target='MESH')
for obj in list(bpy.context.scene.objects):
 if obj.type!='MESH' or len(obj.data.polygons)<250:continue
 buckets={}
 for poly in obj.data.polygons:
  c=poly.center;key=(math.floor(c.x*5),math.floor(c.y*5),math.floor(c.z*5));buckets.setdefault(key,[]).append(poly)
 for polys in buckets.values():
  used=sorted({v for p in polys for v in p.vertices});ids={v:i for i,v in enumerate(used)}
  me=bpy.data.meshes.new('Shard');me.from_pydata([obj.data.vertices[v].co for v in used],[],[tuple(ids[v] for v in p.vertices) for p in polys]);me.update()
  shard=bpy.data.objects.new('FrogShard',me);bpy.context.collection.objects.link(shard);shard.matrix_world=obj.matrix_world.copy()
  for material in obj.data.materials:me.materials.append(material)
  if obj.data.color_attributes.get('SkinColour'):
   c=me.color_attributes.new(name='SkinColour',type='FLOAT_COLOR',domain='POINT')
   for old,new in ids.items():c.data[new].color=obj.data.color_attributes['SkinColour'].data[old].color
  for p in me.polygons:p.use_smooth=True
 bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/naifrog_fragments.glb'),export_format='GLB',export_apply=True)
print('NAIFROG_V10_OK')
