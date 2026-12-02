"""Fresh reference sculpts. Blender Z-up, front -Y; skinned, game-ready glTF."""
import bpy,bmesh,math,random,json
from pathlib import Path
from mathutils import Vector
from mathutils.noise import noise_vector
import numpy as np
R=Path(__file__).resolve().parents[1]
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
random.seed(1809)
def active(o):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def ss(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def union(parts,name,voxel=.008):
 bpy.ops.object.select_all(action='DESELECT')
 for o in parts:o.select_set(True)
 bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.convert(target='MESH');bpy.ops.object.join();o=bpy.context.object;o.name=name
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 mod=o.modifiers.new('Continuous sculpt surface','REMESH');mod.mode='VOXEL';mod.voxel_size=voxel;bpy.ops.object.modifier_apply(modifier=mod.name)
 mod=o.modifiers.new('Anatomical relaxation','SMOOTH');mod.factor=.7;mod.iterations=10;bpy.ops.object.modifier_apply(modifier=mod.name)
 for p in o.data.polygons:p.use_smooth=True
 return o
def tube(name,points,radii,material):
 pts=[Vector(p) for p in points];vs=[];fs=[];n=40
 for i,p in enumerate(pts):
  tangent=(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized();u=tangent.cross(Vector((0,1,.01))).normalized();v=tangent.cross(u).normalized()
  for j in range(n):
   a=j*math.tau/n;vs.append(p+radii[i]*(u*math.cos(a)+v*math.sin(a)))
 for i in range(len(pts)-1):
  for j in range(n):a=i*n+j;b=i*n+(j+1)%n;fs.append((a,b,b+n,a+n))
 fs.extend([tuple(reversed(range(n))),tuple((len(pts)-1)*n+j for j in range(n))])
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs);mesh.update();o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
 if material:mesh.materials.append(material)
 sub=o.modifiers.new('Subdivided contour','SUBSURF');sub.levels=2;active(o);bpy.ops.object.modifier_apply(modifier=sub.name)
 return o
def profile_mesh(profile):
 def sample(z):
  z=max(profile[0][0],min(profile[-1][0],z));k=next((i for i in range(len(profile)-1) if profile[i][0]<=z<=profile[i+1][0]),len(profile)-2)
  p0,p1,p2,p3=profile[max(0,k-1)],profile[k],profile[k+1],profile[min(k+2,len(profile)-1)];t=(z-p1[0])/(p2[0]-p1[0]);out=[]
  for j in range(1,4):
   m1=(p2[j]-p0[j])/(p2[0]-p0[0])*(p2[0]-p1[0]);m2=(p3[j]-p1[j])/(p3[0]-p1[0])*(p2[0]-p1[0]);out.append((2*t**3-3*t*t+1)*p1[j]+(t**3-2*t*t+t)*m1+(-2*t**3+3*t*t)*p2[j]+(t**3-t*t)*m2)
  return out
 vs=[];fs=[];n=128;rows=150
 for j in range(rows+1):
  z=profile[0][0]+(profile[-1][0]-profile[0][0])*j/rows;rx,ry,cy=sample(z)
  for i in range(n):a=i*math.tau/n;vs.append((rx*math.cos(a),cy+ry*math.sin(a),z))
 for j in range(rows):
  for i in range(n):a=j*n+i;b=j*n+(i+1)%n;fs.append((a,b,b+n,a+n))
 fs.extend([tuple(reversed(range(n))),tuple(rows*n+i for i in range(n))]);me=bpy.data.meshes.new('Reference torso');me.from_pydata(vs,[],fs);me.update();o=bpy.data.objects.new('Sculpt torso',me);bpy.context.collection.objects.link(o);return o,sample
def vertex_material(name,rough):
 m=mat(name,(1,1,1),rough);n=m.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='SkinColour';m.node_tree.links.new(n.outputs['Color'],m.node_tree.nodes.get('Principled BSDF').inputs['Base Color']);return m
def colorize(o,fn,material):
 o.data.materials.clear();o.data.materials.append(material);col=o.data.color_attributes.get('SkinColour') or o.data.color_attributes.new(name='SkinColour',type='FLOAT_COLOR',domain='POINT')
 for v in o.data.vertices:col.data[v.index].color=(*fn(o.matrix_world@v.co),1)
def rig_objects(body,chains,frog,sample=None):
 meshes=[o for o in bpy.context.scene.objects if o.type in ['MESH','CURVE']]
 for o in meshes:
  active(o)
  if o.type!='MESH':bpy.ops.object.convert(target='MESH')
  bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
 data=bpy.data.armatures.new('Reference anatomy');rig=bpy.data.objects.new('ActorRig',data);bpy.context.collection.objects.link(rig);active(rig);bpy.ops.object.mode_set(mode='EDIT')
 root=data.edit_bones.new('Root');root.head=(0,0,0);root.tail=(0,0,.7)
 spine=data.edit_bones.new('Spine');spine.head=(0,0,1.12);spine.tail=(0,0,1.8);spine.parent=root
 for side,pts in chains.items():
  parent=spine if frog else root
  for label,a,b in zip(['Upper','Fore','Hand'],pts,pts[1:]):bone=data.edit_bones.new(label+side);bone.head=a;bone.tail=b;bone.parent=parent;parent=bone
 if frog:
  for side,s in [('L',-1),('R',1)]:bone=data.edit_bones.new('Leg'+side);bone.head=(s*.32,0,.72);bone.tail=(s*.48,-.02,.12);bone.parent=root
 bpy.ops.object.mode_set(mode='OBJECT')
 for o in meshes:
  groups={b.name:o.vertex_groups.new(name=b.name) for b in data.bones}
  for v in o.data.vertices:
   x,y,z=v.co;side='L' if x<0 else 'R';pts=chains[side];arm=0
   if frog:
    rx,ry,cy=sample(z);edge=rx*math.sqrt(max(0,1-((y-cy)/max(.01,ry))**2))
    arm=ss(.006,.105,abs(x)-edge)*(1-ss(1.55,1.83,z))*ss(.68,.80,z)
    arm*=ss(.04,.25,(Vector((x,y,z))-Vector(pts[0])).length)
    if .78<z<1.44:arm*=ss(.40,.63,abs(x))
    if abs(x)>.62 and .66<z<1.02:arm=1
    weights={'Root':1-ss(1.03,1.55,z),'Spine':ss(1.03,1.55,z)}
   else:
    arm=ss(-.10,-.24,y)*(1-ss(.84,1.05,z))*ss(.09,.18,abs(x))
    if z>1.1 or y>-.14:arm=0
    weights={'Root':1}
   weights={key:value*(1-arm) for key,value in weights.items()}
   fore=ss(pts[1][2]+.12,pts[1][2]-.13,z);hand=ss(pts[2][2]+.065,pts[2][2]-.035,z)
   weights['Upper'+side]=arm*(1-fore);weights['Fore'+side]=arm*fore*(1-hand);weights['Hand'+side]=arm*fore*hand
   if frog and z<.82 and abs(x)<.63:
    leg=(1-ss(.60,.83,z))*ss(.1,.23,abs(x));weights={k:w*(1-leg) for k,w in weights.items()};weights['Leg'+side]=leg
   if o.name.startswith(('Open','Rest','Laugh','Closed')):weights={'Spine':1} if frog else {'Root':1}
   for k,w in weights.items():
    if w>1e-6:groups[k].add([v.index],w,'REPLACE')
  mod=o.modifiers.new('Anatomical skin','ARMATURE');mod.object=rig;mod.use_deform_preserve_volume=True;o.parent=rig
 # Smooth shoulder and hip influences along the connected surface.
 n=len(body.data.vertices);g=len(body.vertex_groups);w=np.zeros((n,g))
 for v in body.data.vertices:
  for e in v.groups:w[v.index,e.group]=e.weight
 edges=np.array([tuple(e.vertices) for e in body.data.edges]);a,b=edges[:,0],edges[:,1];degree=np.bincount(np.concatenate([a,b]),minlength=n).clip(1)
 for i in range(36):
  sums=np.zeros_like(w);np.add.at(sums,a,w[b]);np.add.at(sums,b,w[a]);w=.5*w+.5*sums/degree[:,None]
 w/=w.sum(axis=1)[:,None]
 for vg in body.vertex_groups:vg.remove(list(range(n)))
 for i,row in enumerate(w):
  for j,value in enumerate(row):
   if value>1e-6:body.vertex_groups[j].add([i],float(value),'REPLACE')
 return rig
def validate(body,name):
 bm=bmesh.new();bm.from_mesh(body.data);pending=set(bm.verts);parts=[]
 while pending:
  queue=[pending.pop()];count=0
  while queue:
   v=queue.pop();count+=1
   for e in v.link_edges:
    p=e.other_vert(v)
    if p in pending:pending.remove(p);queue.append(p)
  parts.append(count)
 result={'vertices':len(body.data.vertices),'components':sorted(parts,reverse=True),'boundary_edges':sum(e.is_boundary for e in bm.edges),'height':body.dimensions.z,'width':body.dimensions.x,'depth':body.dimensions.y};bm.free()
 (R/'tests'/f'{name}_mesh_v22.json').write_text(json.dumps(result,indent=2));print('SCULPT_TOPOLOGY',name,result,flush=True)
 assert len(parts)==1 and result['boundary_edges']==0,result
def save_actor(name):
 bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source'/f'{name}_v22.blend'))
 bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{name}.glb'),export_format='GLB',export_apply=False)
 print('ACTOR_V22_SAVED',name,flush=True)
def frog():
 clear();skin=vertex_material('V22 continuous soft golden skin',.58);gold=mat('Golden facial skin',(.76,.53,.14),.6);dark=mat('Dark olive fingertips',(.065,.054,.032),.6);black=mat('Pupil cornea',(.002,.004,.002),.10);iris=mat('Soft jade iris',(.19,.34,.13),.27);mouth=mat('Warm mouth mucosa',(.035,.007,.006),.37);ivory=mat('Ivory enamel',(.79,.74,.59),.30)
 body,sample=profile_mesh([(.54,.018,.025,.025),(.64,.285,.285,-.005),(.79,.48,.46,-.05),(.96,.552,.535,-.075),(1.105,.56,.55,-.075),(1.265,.53,.51,-.040),(1.44,.44,.400,.003),(1.60,.350,.272,.008),(1.76,.263,.216,-.006),(1.94,.241,.211,-.012),(2.07,.216,.184,-.01),(2.168,.124,.116,-.003),(2.208,.003,.003,0)])
 # The reference muzzle grows out of the face, not an added lip or round head mass.
 # Front-only longitudinal profile: forehead -> projecting mouth -> recessed chin.
 muzzle_profile=[(1.68,0),(1.76,.004),(1.82,.037),(1.88,.074),(1.928,.090),(1.96,.085),(2.015,.055),(2.075,.026),(2.14,.007),(2.208,0)]
 def muzzle_depth(z):
  if z<=muzzle_profile[0][0] or z>=muzzle_profile[-1][0]:return 0.0
  k=next(i for i in range(len(muzzle_profile)-1) if muzzle_profile[i][0]<=z<=muzzle_profile[i+1][0])
  p0,p1,p2,p3=[muzzle_profile[max(0,min(len(muzzle_profile)-1,j))] for j in [k-1,k,k+1,k+2]]
  t=(z-p1[0])/(p2[0]-p1[0]);m1=(p2[1]-p0[1])/(p2[0]-p0[0])*(p2[0]-p1[0]);m2=(p3[1]-p1[1])/(p3[0]-p1[0])*(p2[0]-p1[0])
  return max(0,(2*t**3-3*t*t+1)*p1[1]+(t**3-2*t*t+t)*m1+(-2*t**3+3*t*t)*p2[1]+(t**3-t*t)*m2)
 for vertex in body.data.vertices:
  x,y,z=vertex.co;rx,ry,cy=sample(z)
  vertex.co.y-=muzzle_depth(z)*max(0,min(1,(cy-y)/max(ry,.001)))**1.4
 parts=[body];chains={}
 for s,side in [(-1,'L'),(1,'R')]:
  shoulder=(s*.32,0,1.54);elbow=(s*.735,-.065,1.25);wrist=(s*.73,-.20,.94);tip=(s*.73,-.24,.80);chains[side]=[shoulder,elbow,wrist,tip]
  parts.append(tube('Arm volume',[(s*.13,.025,1.54),shoulder,(s*.59,-.025,1.40),elbow,(s*.755,-.12,1.09),wrist], [.215,.19,.15,.128,.112,.080],gold))
  parts.append(ball('Palm',(s*.73,-.21,.90),(.102,.057,.112),gold))
  for i in range(4):parts.append(tube('Finger',[(s*.73+(i-1.5)*.057,-.22,.883),(s*.73+(i-1.5)*.059,-.237,.800),(s*.73+(i-1.5)*.057,-.257,.723+abs(i-1.5)*.026)],[.027,.023,.015],gold))
  parts.append(tube('Thumb',[(s*.65,-.22,.932),(s*.615,-.235,.888),(s*.618,-.266,.837)],[.035,.027,.020],gold))
  parts.append(tube('Thigh calf ankle',[(s*.26,.07,.84),(s*.34,.035,.68),(s*.39,.02,.48),(s*.455,.015,.29),(s*.49,-.015,.10)],[.17,.21,.16,.10,.072],gold))
  parts.append(ball('Foot',(s*.52,-.12,.077),(.17,.24,.073),gold))
  for i in range(4):parts.append(ball('Toe',(s*.52+(i-1.5)*.077,-.30,.062),(.049,.088,.051),gold))
 body=union(parts,'Body',.008)
 mod=body.modifiers.new('Game topology reduction','DECIMATE');mod.ratio=.40;active(body);bpy.ops.object.modifier_apply(modifier=mod.name)
 def front_surface(x,z):
  rx,ry,cy=sample(z)
  front=math.sqrt(max(.001,1-(x/rx)**2))
  return cy-ry*front-muzzle_depth(z)*front**1.4
 # A broad smiling upper edge and a tapered dropped jaw, traced from the concept.
 def bezier(a,b,c,d,t):return (1-t)**3*Vector(a)+3*(1-t)**2*t*Vector(b)+3*(1-t)*t*t*Vector(c)+t**3*Vector(d)
 contour=[]
 curves=[((-.179,1.952),(-.09,1.918),(.09,1.918),(.179,1.952)),((.179,1.952),(.173,1.805),(.092,1.677),(0,1.677)),((0,1.677),(-.092,1.677),(-.173,1.805),(-.179,1.952))]
 for curve in curves:
  for i in range(40):contour.append(bezier(*curve,i/40))
 centre=Vector((0,1.820));count=len(contour);rows=24;back_vertices=[];back_faces=[]
 for row in range(rows+1):
  t=max(.0001,row/rows)
  for edge in contour:
   x,z=centre.lerp(edge,t);y=front_surface(x,z)+.125*(1-t*t)
   back_vertices.append((x,y,z))
 for row in range(rows):
  for j in range(count):
   a=row*count+j;b=row*count+(j+1)%count;back_faces.append((a,b,b+count,a+count))
 # Make a watertight cutter extending forward from the oral bowl.
 cutter_vertices=list(back_vertices)+[(p.x,-.65,p.y) for p in contour]
 cutter_faces=list(back_faces);front_start=len(back_vertices)
 cutter_faces.append(tuple(reversed(range(count))))
 cutter_faces.append(tuple(front_start+j for j in range(count)))
 for j in range(count):
  a=rows*count+j;b=rows*count+(j+1)%count;c=front_start+j;d=front_start+(j+1)%count;cutter_faces.append((a,c,d,b))
 me=bpy.data.meshes.new('Concept smile cutter');me.from_pydata(cutter_vertices,[],cutter_faces);me.update();cutter=bpy.data.objects.new('Smile cavity cutter',me);bpy.context.collection.objects.link(cutter)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
 active(body);mod=body.modifiers.new('Tapered laugh cavity','BOOLEAN');mod.operation='DIFFERENCE';mod.object=cutter;bpy.ops.object.modifier_apply(modifier=mod.name);bpy.data.objects.remove(cutter,do_unlink=True)

 def pigment(p):
  x,y,z=p;belly=(1-ss(.91,1.1,(x/.51)**2+((z-1.14)/.44)**2))*ss(-.08,-.23,y)
  glove=(1-ss(.985,1.040,z))*ss(.60,.665,abs(x))*ss(.60,.67,z);foot=1-ss(.11,.205,z);variation=noise_vector(Vector(p)*22).x*.012
  c=Vector((.75+variation,.485+variation,.108)).lerp(Vector((.75,.595,.46)),belly).lerp(Vector((.067,.053,.029)),max(glove,foot, (1-ss(1.01,1.045,z))*ss(.59,.62,abs(x))*ss(.68,.73,z)));return c
 colorize(body,pigment,skin)
 # Close the entire tapered opening at rest, including its raised smile corners.
 vs=[];fs=[];n=len(contour);rows=28
 for row in range(rows+1):
  t=max(.0001,row/rows)*1.055
  for edge in contour:
   x,z=centre.lerp(edge,t);vs.append((x,front_surface(x,z)-.0025,z))
 for row in range(rows):
  for j in range(n):
   a=row*n+j;b=row*n+(j+1)%n;fs.append((a,b,b+n,a+n))
 me=bpy.data.meshes.new('Neutral closed face surface');me.from_pydata(vs,[],fs);me.update();patch=bpy.data.objects.new('OpenFacePatch',me);bpy.context.collection.objects.link(patch);colorize(patch,pigment,skin)
 for poly in me.polygons:poly.use_smooth=True
 catchlight=mat('Soft corneal catchlight',(.96,.98,1.0),.16)
 lid=mat('Golden eyelid skin',(.73,.48,.12),.65)
 for side in [-1,1]:
  x=side*.126;z=2.052;y=front_surface(x,z)
  step=.001;normal=Vector(((front_surface(x+step,z)-front_surface(x-step,z))/(2*step),-1,(front_surface(x,z+step)-front_surface(x,z-step))/(2*step))).normalized();orientation=Vector((0,-1,0)).rotation_difference(normal);eye_origin=Vector((x,y,z))
  cutter=ball('Eye socket',eye_origin+normal*.002,(.059,.040,.067),None);cutter.rotation_mode='QUATERNION';cutter.rotation_quaternion=orientation;active(body);mod=body.modifiers.new('Inset eye socket','BOOLEAN');mod.operation='DIFFERENCE';mod.object=cutter;bpy.ops.object.modifier_apply(modifier=mod.name);bpy.data.objects.remove(cutter,do_unlink=True)
  eye=ball('OpenEye',eye_origin-normal*.014,(.056,.028,.063),iris);eye.rotation_mode='QUATERNION';eye.rotation_quaternion=orientation
  # Keep the eyes embedded but aim both pupils toward the character's forward axis.
  forward=Vector((0,-1,0));tangent=forward-normal*forward.dot(normal)
  gaze=Vector((0,-1,0)).rotation_difference(normal.lerp(forward,.55).normalized())
  pupil_origin=eye_origin+normal*.016+tangent*.017
  pupil=ball('OpenPupil',pupil_origin,(.034,.011,.041),black);pupil.rotation_mode='QUATERNION';pupil.rotation_quaternion=gaze
  # Restrained paired studio reflections; Open prefix follows the eyelid animation.
  for label,dx,dz,radius in [('Key',-.010,.014,.0065),('Fill',.011,-.012,.0026)]:
   depth=-.011*math.sqrt(max(.01,1-(dx/.034)**2-(dz/.041)**2))-.001
   glint=ball('OpenCatchlight'+label,pupil_origin+gaze@Vector((dx,depth,dz)),(radius,.0018,radius*1.12),catchlight);glint.rotation_mode='QUATERNION';glint.rotation_quaternion=gaze
  for upper in [True,False]:
   pts=[]
   for i in range(33):
    a=(i/32*math.pi)*(1 if upper else -1);xx=x+.058*math.cos(a);zz=z+.066*math.sin(a)
    pts.append((xx,front_surface(xx,zz)-.003,zz))
   line('OpenLid',pts,.005,lid)
  vs=[];fs=[]
  for row in range(13):
   radius=max(.0001,row/12)
   for j in range(48):
    a=j*math.tau/48;xx=x+.063*radius*math.cos(a);zz=z+.071*radius*math.sin(a);vs.append((xx,front_surface(xx,zz)-.002,zz))
  for row in range(12):
   for j in range(48):
    a=row*48+j;b=row*48+(j+1)%48;fs.append((a,a+48,b+48,b))
  me=bpy.data.meshes.new('Resting closed eyelid surface');me.from_pydata(vs,[],fs);me.update();o=bpy.data.objects.new('ClosedSocket',me);bpy.context.collection.objects.link(o);colorize(o,pigment,skin)
  for poly in me.polygons:poly.use_smooth=True
  pts=[]
  for i in range(25):
   t=i/24;xx=x+(.058*(2*t-1));zz=2.027+.026*math.sin(t*math.pi);pts.append((xx,front_surface(xx,zz)-.008,zz))
  line('ClosedEye',pts,.0055,black)
 # The neutral concept has only a thin mouth crease: no raised lip objects.
 rest=[]
 for i in range(41):
  x=(i/40-.5)*.246;z=1.934+.008*(abs(x)/.123)**2;rest.append((x,front_surface(x,z)-.0028,z))
 line('RestMouth',rest,.0026,mouth)
 me=bpy.data.meshes.new('Tapered oral palate');me.from_pydata([(x,y-.003,z) for x,y,z in back_vertices],[],back_faces);me.update();cavity=bpy.data.objects.new('LaughCavity',me);bpy.context.collection.objects.link(cavity);me.materials.append(mouth)
 for p in me.polygons:p.use_smooth=True
 tongue=mat('Tongue soft rose',(.24,.055,.049),.56);ball('LaughTongue',(0,front_surface(0,1.717)+.035,1.710),(.061,.026,.018),tongue)
 # Short separate crowns below the upper smile, rather than a large white plate.
 for i in range(9):
  x=(i-4)*.032;top=1.9265+.0255*(abs(x)/.179)**2;z=top-.012
  cube('LaughUpperTooth',(x,front_surface(x,top)+.014,z),(.029,.026,.025),ivory,.005)
 lower_contour=[p for p in contour if p.y<1.77]
 for i in range(6):
  x=(i-2.5)*.025;edge=min(lower_contour,key=lambda p:abs(p.x-x));z=edge.y+.008
  cube('LaughLowerTooth',(x,front_surface(x,edge.y)+.021,z),(.021,.020,.014),ivory,.003)
 # A smile is wider at the upper corners and narrows toward the jaw, not a round hole.
 def smile_delta(p):
  x,y,z=p;window=ss(1.63,1.72,z)*(1-ss(1.91,1.96,z))*ss(.02,-.10,y)*(1-ss(.15,.23,abs(x)))
  return Vector((0,-.004*window,-.009*(1-ss(1.71,1.89,z))*window))
 colorize(body,pigment,skin)
 body.shape_key_add(name='Basis');smile=body.shape_key_add(name='BellyLaugh')
 for v in smile.data:v.co+=smile_delta(v.co)
 for o in list(bpy.context.scene.objects):
  if o.type=='MESH' and o.name.startswith('Laugh'):
   for v in o.data.vertices:
    world=o.matrix_world@v.co;v.co=o.matrix_world.inverted()@(world+smile_delta(world))
  elif o.type=='CURVE' and o.name.startswith('Laugh'):
   for spline in o.data.splines:
    for p in spline.points:
     q=Vector(p.co[:3]);q+=smile_delta(q);p.co=(*q,p.co.w)
 rig_objects(body,chains,True,sample);validate(body,'naifrog');save_actor('naifrog')
def cat():
 clear();fur=vertex_material('V22 short tabby fur',.9);cream=mat('Ivory whisker',(.64,.57,.43),.8);nose=mat('Nose leather',(.24,.10,.065),.43);parts=[]
 def mass(n,p,s):o=ball(n,p,s,fur);parts.append(o);return o
 mass('Rounded seated pelvis',(0,.17,.42),(.43,.385,.42));mass('Rib cage',(0,.025,.84),(.345,.30,.47));mass('Scapula',(0,-.045,1.10),(.32,.275,.29));mass('Short neck',(0,-.055,1.245),(.265,.25,.25))
 mass('Broad feline skull',(0,-.11,1.463),(.367,.287,.268));mass('Chin',(0,-.315,1.245),(.19,.126,.09))
 chains={}
 for s,side in [(-1,'L'),(1,'R')]:
  mass('Cheek',(s*.22,-.20,1.365),(.177,.18,.176));mass('Whisker muzzle',(s*.075,-.366,1.294),(.105,.089,.077));mass('Brow',(s*.148,-.316,1.516),(.119,.047,.047))
  ear=mass('Folded ear',(s*.316,-.075,1.615),(.126,.137,.069));ear.rotation_euler.y=s*.48
  mass('Seated thigh',(s*.32,.14,.30),(.17,.26,.28));mass('Rear foot',(s*.35,-.03,.092),(.132,.23,.088))
  sh=(s*.245,-.09,1.025);el=(s*.25,-.29,.57);wr=(s*.247,-.385,.175);tip=(s*.247,-.52,.12);chains[side]=[sh,el,wr,tip]
  parts.append(tube('Front leg',[sh,(s*.245,-.23,.82),el,(s*.249,-.34,.36),wr],[.136,.128,.103,.086,.088],fur));mass('Front paw',(s*.248,-.421,.116),(.118,.16,.102))
  for i in range(4):mass('Soft toe',(s*.248+(i-1.5)*.048,-.52,.098),(.039,.070,.062))
 parts.append(tube('Curved resting tail',[(0,.43,.24),(.26,.52,.16),(.49,.36,.115),(.50,.04,.12),(.38,-.30,.135),(.16,-.52,.15),(-.11,-.52,.16)],[.085,.083,.080,.076,.072,.061,.026],fur))
 body=union(parts,'CatSculpt',.007)
 mod=body.modifiers.new('Game topology reduction','DECIMATE');mod.ratio=.28;active(body);bpy.ops.object.modifier_apply(modifier=mod.name)
 print('CAT_SCULPT_READY',len(body.data.vertices),flush=True)
 for v in body.data.vertices:
  p=v.co;face=p.y<-.27 and p.z>1.19;amount=(noise_vector(p*85).x*.0008+math.sin(p.z*210+p.x*54)*.0007)*(.25 if face else 1);v.co+=v.normal*amount
 def pigment(p):
  x,y,z=p;n=noise_vector(Vector(p)*11).x
  wave=math.sin(x*38+2.4*math.sin(z*8)+y*6+n*.9)
  if y<-.22 and z<1.0:wave=math.sin(z*35+x*4+n*1.5)
  stripe=ss(.44,.90,wave)*(.5+.5*ss(-.4,.5,n))
  c=Vector((.49,.295,.125)).lerp(Vector((.24,.122,.045)),stripe*.38)
  chest=ss(-.12,-.30,y)*(1-ss(.19,.30,abs(x)))*ss(.43,.75,z)*(1-ss(1.10,1.22,z));c=c.lerp(Vector((.65,.51,.32)),chest*.6)
  return c
 colorize(body,pigment,fur)
 # Bake colour plus the supplied face reference onto the newly built mesh.
 print('CAT_UNWRAP_START',flush=True)
 active(body);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=1.1,island_margin=.009);bpy.ops.object.mode_set(mode='OBJECT');body.data.uv_layers.active.name='BakeUV'
 print('CAT_UNWRAP_DONE',flush=True)
 uv=body.data.uv_layers.new(name='PhotoUV')
 for li,loop in enumerate(body.data.loops):
  p=body.data.vertices[loop.vertex_index].co;uv.data[li].uv=((95+(p.x/.8+.5)*320)/517,1-(4+(1.735-p.z)/.61*280)/645)
 body.data.uv_layers.active=body.data.uv_layers['BakeUV'];nd=fur.node_tree.nodes;lk=fur.node_tree.links
 attr=nd.get('Color Attribute') or next(n for n in nd if n.type=='VERTEX_COLOR');tex=nd.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(R/'assets/reference/cat_reference.png'));uvn=nd.new('ShaderNodeUVMap');uvn.uv_map='PhotoUV';lk.new(uvn.outputs[0],tex.inputs[0])
 mask=body.data.color_attributes.new(name='FaceMask',type='FLOAT_COLOR',domain='POINT')
 for v in body.data.vertices:
  x,y,z=v.co;value=ss(-.20,-.32,y)*ss(1.12,1.27,z)*(1-ss(.31,.375,abs(x)));mask.data[v.index].color=(value,value,value,1)
 maskn=nd.new('ShaderNodeVertexColor');maskn.layer_name='FaceMask';blend=nd.new('ShaderNodeMixRGB');lk.new(maskn.outputs[0],blend.inputs[0]);lk.new(attr.outputs[0],blend.inputs[1]);lk.new(tex.outputs[0],blend.inputs[2]);em=nd.new('ShaderNodeEmission');lk.new(blend.outputs[0],em.inputs[0]);lk.new(em.outputs[0],nd.get('Material Output').inputs[0])
 image=bpy.data.images.new('Maodie V22 albedo',width=2048,height=2048);target=nd.new('ShaderNodeTexImage');target.image=image;nd.active=target;bpy.context.scene.render.engine='CYCLES';bpy.context.scene.cycles.samples=1;active(body);bpy.ops.object.bake(type='EMIT',margin=12)
 image.filepath_raw=str(R/'assets/textures/maodie_v22.png');image.file_format='PNG';image.save();baked=mat('V22 baked tabby fur',(.5,.3,.15),.9);tex=baked.node_tree.nodes.new('ShaderNodeTexImage');tex.image=image;baked.node_tree.links.new(tex.outputs[0],baked.node_tree.nodes.get('Principled BSDF').inputs['Base Color']);body.data.materials.clear();body.data.materials.append(baked)
 # Hair follows the coat; there are no raised stripe rings on the back.
 vs=[];fs=[];colors=[];eligible=[v for v in body.data.vertices if not(v.co.y<-.24 and v.co.z>1.19)]
 for i in range(14000):
  v=random.choice(eligible);p=v.co;n=v.normal.normalized();t=n.cross(Vector((0,1,.1))).normalized();h=random.uniform(.006,.015);w=.0007;k=len(vs);vs.extend([p-t*w,p+t*w,p+n*h+Vector((0,0,-h*.65))]);fs.append((k,k+1,k+2))
 me=bpy.data.meshes.new('Fine directional coat');me.from_pydata(vs,[],fs);me.update();hair=bpy.data.objects.new('FineFur',me);bpy.context.collection.objects.link(hair);colorize(hair,pigment,vertex_material('V22 fine fur strands',.95))
 for s in [-1,1]:
  for j in range(7):line('Whisker',[(s*.115,-.450,1.295-j*.008),(s*.31,-.48,1.30-j*.017),(s*(.53+j*.009),-.38,1.36-j*.030)],.00085,cream)
  for j in range(3):line('Brow whisker',[(s*.17,-.28,1.64),(s*(.22+j*.018),-.30,1.76),(s*(.27+j*.02),-.26,1.82+j*.015)],.00065,cream)
 ball('Nose',(0,-.457,1.32),(.032,.012,.016),nose);line('Philtrum',[(0,-.463,1.311),(0,-.459,1.281)],.0018,nose)
 for s in [-1,1]:line('Mouth',[(0,-.459,1.281),(s*.066,-.442,1.266)],.0016,nose)
 rig_objects(body,chains,False);validate(body,'maodie');save_actor('maodie')
if __name__=='__main__':
 import sys
 if '--cat' not in sys.argv:frog()
 if '--frog' not in sys.argv:cat()
