"""Reproducible Blender sources: modeled cat, furnished arena and cover renders."""
import bpy, math, random, pathlib, json
from mathutils import Vector
R=pathlib.Path(__file__).resolve().parents[1]
random.seed(6)
def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def mat(name,color,rough=.5,metal=0):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF'); p.inputs['Base Color'].default_value=(*color,1); p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal
    return m
def finish(o,name,m):
    o.name=name
    if m:o.data.materials.append(m)
    return o
def cube(name,loc,size,m,bevel=.04):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    finish(o,name,m)
    if bevel:
        mod=o.modifiers.new('soft manufactured edges','BEVEL'); mod.width=bevel; mod.segments=3
        o.modifiers.new('weighted corners','WEIGHTED_NORMAL')
    return o
def ball(name,loc,scale,m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=20,location=loc); o=bpy.context.object; o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    finish(o,name,m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def cyl(name,loc,r,depth,m):
    bpy.ops.mesh.primitive_cylinder_add(vertices=40,radius=r,depth=depth,location=loc); o=bpy.context.object; finish(o,name,m)
    mod=o.modifiers.new('rounded rim','BEVEL'); mod.width=.025; mod.segments=2
    o.modifiers.new('normals','WEIGHTED_NORMAL'); return o
def line(name,pts,r,m):
    c=bpy.data.curves.new(name,'CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=3; c.use_fill_caps=True
    sp=c.splines.new('BEZIER'); sp.bezier_points.add(len(pts)-1)
    for b,p in zip(sp.bezier_points,pts):b.co=p; b.handle_left_type='AUTO'; b.handle_right_type='AUTO'
    o=bpy.data.objects.new(name,c); bpy.context.collection.objects.link(o); c.materials.append(m); return o
def ring(name,center,radius,tube,m,vertical=False):
    pts=[]
    for i in range(65):
        a=i*math.tau/64
        pts.append((center[0]+radius*math.cos(a),center[1] if vertical else center[1]+radius*math.sin(a),center[2]+radius*math.sin(a) if vertical else center[2]))
    return line(name,pts,tube,m)
def export(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source'/f'{name}.blend'))
    bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{name}.glb'),export_format='GLB',export_apply=True)
def lighting():
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=24
    sc.render.resolution_x=1280; sc.render.resolution_y=720; sc.render.resolution_percentage=100
    sc.world.color=(.18,.2,.24)
    sc.view_settings.view_transform='AgX'
def area(name,loc,color,power,size,target):
    bpy.ops.object.light_add(type='AREA',location=loc); o=bpy.context.object; o.name=name; o.data.energy=power; o.data.color=color; o.data.shape='DISK'; o.data.size=size; o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def camera(loc,target,lens=32):
    bpy.ops.object.camera_add(location=loc); c=bpy.context.object; c.rotation_euler=(Vector(target)-c.location).to_track_quat('-Z','Y').to_euler(); c.data.lens=lens; bpy.context.scene.camera=c
def render(name):
    bpy.context.scene.render.filepath=str(R/'assets/covers'/f'{name}.png'); bpy.ops.render.render(write_still=True)
clear()
fur=mat('Honey / warm orange fur',(.58,.29,.085),.85); cream=mat('Cream muzzle',(.87,.72,.46),.9); stripe=mat('Tabby cinnamon',(.26,.105,.035),.8)
dark=mat('Deep glossy pupils',(.012,.018,.016),.13); iris=mat('Amber olive iris',(.28,.33,.12),.28); pink=mat('Nose / ear leather',(.5,.22,.18),.65); white=mat('Ivory whiskers',(.96,.91,.78),.65)
ball('Torso',(0,.025,.7),(.37,.26,.51),fur)
ball('Belly', (0,-.205,.68),(.265,.086,.33),cream)
head=ball('Head',(0,-.025,1.31),(.46,.32,.365),fur)
for side in [-1,1]:
    # Flattened, forward folded ears, not upright fox ears.
    ear=ball('FoldedEar',(.34*side,-.015,1.54),(.18,.19,.11),fur); ear.rotation_euler[1]=side*.45
    ball('EarLeather',(.365*side,-.157,1.535),(.095,.027,.056),pink)
    ball('Cheek',(.21*side,-.218,1.22),(.24,.18,.2),fur)
    ball('EyeSocket',(.195*side,-.302,1.375),(.142,.042,.145),cream)
    ball('Eye',(.195*side,-.339,1.385),(.117,.044,.121),iris)
    ball('Pupil',(.187*side,-.376,1.39),(.080,.025,.095),dark)
    ball('Catchlight',(.187*side-.03,-.396,1.439),(.025,.008,.025),white)
    ball('Muzzle',(.097*side,-.324,1.197),(.14,.112,.095),cream)
    arm=ball('ArmL' if side<0 else 'ArmR',(.31*side,-.01,.63),(.13,.17,.32),fur)
    ball('LegL' if side<0 else 'LegR',(.20*side,.02,.255),(.155,.185,.255),fur)
    ball('Foot',(.2*side,-.1,.12),(.16,.23,.12),cream)
    for j in range(3):
        line('Toe',[(.2*side+(j-1)*.075,-.305,.12),(.2*side+(j-1)*.075,-.275,.18)],.008,stripe)
    for j in range(4):
        line('Whisker',[(.15*side,-.4,1.19-j*.021),(.37*side,-.43,1.22-j*.03),(.64*side,-.37,1.26-j*.052)],.0035,white)
    for j in range(3):
        ball('WhiskerRoot',(.14*side+side*(j%2)*.03,-.42,1.2-j*.027),(.009,.005,.009),stripe)
    for j in range(3):
        line('ArmStripe',[(side*.405,-.07,.46+j*.13),(side*.35,-.175,.48+j*.13),(side*.27,-.177,.46+j*.13)],.021,stripe)
    for j in range(3):
        line('CheekStripe',[(side*.40,-.22,1.22+j*.077),(side*.345,-.325,1.225+j*.075),(side*.3,-.35,1.21+j*.074)],.016,stripe)
ball('Nose',(0,-.44,1.247),(.067,.038,.041),pink)
line('Mouth',[(0,-.435,1.217),(0,-.434,1.175),(-.075,-.423,1.16)],.007,stripe)
line('Mouth',[(0,-.434,1.175),(.075,-.423,1.16)],.007,stripe)
for x in [-.18,-.085,0,.085,.18]:
    line('ForeheadTabby',[(x*.75,-.165,1.633),(x,-.235,1.595),(x*.92,-.286,1.527)],.014 if x else .019,stripe)
tail=line('Tail',[(0,.19,.4),(.12,.48,.43),(.43,.48,.65),(.52,.35,.91),(.48,.21,1.01)],.087,fur)
ball('TailTip',(.48,.21,1.01),(.087,.087,.087),fur)
for i in range(3):ball('TailBand',(.47+i*.014,.42-i*.055,.77+i*.075),(.082,.085,.045),stripe)
export('maodie')
lighting(); area('softbox',(2,-3,4),(1,.78,.5),300,3,(0,0,1)); area('rim',(-2,2,3),(.55,.75,1),450,2,(0,0,1)); camera((2.65,-4.4,2.1),(0,0,.88),65)
back=mat('Portrait backdrop',(.055,.115,.115)); cube('Backdrop',(0,0,-.1),(200,200,.1),back)
render('maodie')
clear()
wood=mat('Walnut lacquer',(.16,.065,.031),.3); gold=mat('Brushed brass',(.58,.33,.1),.28,.65); wall=mat('Warm ivory plaster',(.72,.66,.52),.9); green=mat('Jade upholstery',(.075,.2,.17),.92); red=mat('Oxblood brocade',(.25,.034,.038),.9); tile=mat('Cream polished tile',(.6,.58,.46),.28); grout=mat('Tile grout',(.24,.23,.18),.9); black=mat('CRT charcoal',(.025,.032,.031),.45); glass=mat('TV green glass',(.045,.15,.13),.2,.2); blue=mat('Blue porcelain',(.03,.16,.34),.24); paper=mat('Toilet paper',(.95,.88,.72),.8)
floorwood=mat('Poly Haven / wood_floor',(.35,.22,.1),.5)
nodes=floorwood.node_tree.nodes; links=floorwood.node_tree.links; bs=nodes.get('Principled BSDF')
for file,slot in [('wood_color.jpg','Base Color'),('wood_rough.jpg','Roughness')]:
    t=nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(str(R/'assets/textures'/file)); links.new(t.outputs['Color'],bs.inputs[slot])
    if slot!='Base Color':t.image.colorspace_settings.name='Non-Color'
t=nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(str(R/'assets/textures/wood_normal.jpg')); t.image.colorspace_settings.name='Non-Color'; nm=nodes.new('ShaderNodeNormalMap'); links.new(t.outputs['Color'],nm.inputs['Color']); links.new(nm.outputs['Normal'],bs.inputs['Normal'])
cube('Foundation-col',(0,0,-.25),(27,35,.5),grout)
for x in range(-6,7):
    for y in range(-8,9):cube('MarbleTile',(x*2,y*2,.012),(1.98,1.98,.04),tile,.008)
cube('BackWall-col',(0,17.3,4),(27,.5,8),wall)
cube('FrontWall-col',(0,-17.3,4),(27,.5,8),wall)
for x in [-13.3,13.3]:cube('SideWall-col',(x,0,4),(.5,35,8),wall)
for x in [-13,13]:
    cube('Skirting',(x,0,.25),(.12,34,.5),wood)
    cube('PictureRail',(x,0,5.9),(.15,34,.13),gold)
for y in [-17,17]:
    cube('Skirting',(0,y,.25),(26,.12,.5),wood)
    cube('Cornice',(0,y,7.7),(26,.22,.32),wood)
# Recessed wall paneling and a large, warm-lit television cabinet.
for x in [-9,-5,5,9]:
    cube('Panel', (x,17.0,3.7),(3.2,.11,5.1),wood)
    cube('PanelInset',(x,16.92,3.7),(2.9,.08,4.8),wall)
cube('TVConsole-col',(0,15.5,1.0),(6.4,2.0,1.9),wood,.10)
for x in [-2.1,0,2.1]:
    cube('CabinetDoor',(x,14.475,1),(1.9,.1,1.5),wood)
    cube('CabinetHandle',(x,14.38,1.35),(.4,.07,.055),gold)
cube('CRT-col',(0,15.6,3),(3.7,1.8,2.2),black,.23)
cube('CRTScreen',(0,14.65,3.07),(2.85,.12,1.64),glass,.2)
for j in range(8):cube('SpeakerSlat',(1.62,14.63,2.55+j*.12),(.2,.08,.03),gold,.005)
cyl('TVKnob',(1.62,14.56,3.61),.12,.1,gold).rotation_euler[0]=math.pi/2
for x in [-3.7,3.7]:
    cyl('VaseFoot',(x,15.1,2.07),.33,.15,blue); ball('PorcelainVase',(x,15.1,2.62),(.52,.52,.66),blue); cyl('VaseNeck',(x,15.1,3.24),.23,.5,blue)
    for i in range(5):line('FlowerStem',[(x,15.1,3.3),(x+(i-2)*.21,15.1,4.3)],.025,green); ball('PlumBlossom',(x+(i-2)*.21,15.1,4.3),(.12,.12,.12),pink)
# Sofa and armchairs: real seat, piping, buttons and wooden legs.
def sofa(x,y,width,rotate=False):
    before=set(bpy.context.scene.objects)
    cube('SofaBase-col',(x,y,.67),(width,2.4,1.15),wood,.15)
    cube('SofaBack-col',(x,y+.9,1.85),(width,.55,2.4),green,.22)
    for side in [-1,1]:cube('SofaArm-col',(x+side*(width/2-.22),y,1.4),(.5,2.5,1.5),wood,.18)
    for j in range(int(width/1.5)):
        xx=x-width/2+.95+j*1.5
        cube('SeatCushion',(xx,y-.17,1.3),(1.44,1.9,.43),green,.19)
        cube('BackCushion',(xx,y+.59,2.04),(1.39,.32,1.3),green,.16)
        for z in [1.8,2.2]:ball('TuftButton',(xx,y+.408,z),(.047,.025,.047),gold)
    if rotate:
        for o in set(bpy.context.scene.objects)-before:
            dx=o.location.x-x; dy=o.location.y-y; o.location.x=x-dy; o.location.y=y+dx; o.rotation_euler[2]+=math.pi/2
sofa(-10,2,7,True); sofa(8,-8,4.8)
cube('Rug',(0,1,.065),(13,14,.045),red,.01)
for x in [-6.3,6.3]:cube('RugBorder',(x,1,.092),(.14,13.6,.01),gold,.0)
for y in [-5.7,7.7]:cube('RugBorder',(0,y,.092),(12.7,.14,.01),gold,.0)
for x,y in [(-3,1.5),(3,-2.8)]:
    for xx in [-1.1,1.1]:
        for yy in [-.6,.6]:cube('TableLeg-col',(x+xx,y+yy,.63),(.17,.17,1.25),wood)
    cube('TeaTable-col',(x,y,1.29),(3.1,2.2,.24),wood,.16)
    cube('TableInlay',(x,y,1.425),(2.7,1.8,.035),floorwood,.04)
    cube('TeaTray',(x,y,1.51),(1.4,.85,.13),wood,.04)
    ball('Teapot',(x,y,1.78),(.24,.22,.22),wood); cyl('Lid',(x,y,1.99),.19,.045,wood); ball('LidKnob',(x,y,2.04),(.07,.07,.045),gold)
    line('TeapotSpout',[(x+.15,y,1.8),(x+.39,y,1.88),(x+.47,y,2)],.065,wood)
    ring('TeapotHandle',(x-.23,y,1.82),.19,.04,wood,True)
    for dx in [-.45,.45]:cyl('TeaCup',(x+dx,y-.25,1.67),.12,.16,paper)
# Side circular display shelf, silhouette based on the supplied reference.
sx,sy=10,6
for dx in [-1.8,1.8]:cube('ShelfLeg-col',(sx+dx,sy,1.2),(.23,1.25,2.4),wood)
for z in [.25,1.4,2.45,3.45,4.45,5.5]:cube('ShelfBoard-col',(sx,sy,z),(4.3,1.3,.16),wood)
ring('CircularMoonShelf',(sx,sy+.43,4.1),2.6,.11,wood,True)
ring('InnerMoonShelf',(sx,sy+.43,4.1),2.42,.065,gold,True)
for dx,z,h in [(-1.3,3,.95),(.6,3.95,.95),(-.4,4.95,.95),(1.5,1.95,.95)]:cube('ShelfDivider-col',(sx+dx,sy,z),(.14,1.3,h),wood)
for i in range(7):
    b=cube('Book',(sx-1.5+i*.21,sy-.12,1.8),(.15,.6,.65),[red,green,blue,paper][i%4]); b.rotation_euler[1]=.05*(i%2)
# Upright hollow toilet roll, conspicuous middle shelf.
rollx,rolly,rollz=sx-.7,sy-.10,3.02
ring('CardboardTube',(rollx,rolly,rollz+.33),.18,.055,wood)
for i in range(9):ring('PaperLayers',(rollx,rolly,rollz+.33),.245+i*.017,.011,paper)
cyl('PaperRoll',(rollx,rolly,rollz),.4,.66,paper)
cyl('TubeHole',(rollx,rolly,rollz+.336),.19,.012,wood)
cube('LoosePaper',(rollx+.38,rolly,rollz-.2),(.025,.48,.85),paper,.005)
for x,z in [(sx+1.2,3.65),(sx-1.2,4.7)]:
    ball('DisplayVase',(x,sy,z),(.27,.27,.36),blue); cyl('Neck',(x,sy,z+.35),.13,.25,blue)
# Screens are deliberate cover with peek gaps.
for x,y in [(-5,8),(4,6),(-4,-8),(6,-1)]:
    for dx in [-.9,.9]:cube('ScreenPost-col',(x+dx,y,1.9),(.16,.35,3.8),wood)
    cube('ScreenPanel-col',(x,y,1.8),(1.8,.23,3.0),green)
    for z in [.45,3.2]:cube('ScreenTrim',(x,y-.14,z),(1.8,.05,.07),gold)
    for dx in [-.55,0,.55]:cube('ScreenLattice',(x+dx,y-.15,1.8),(.035,.03,2.7),gold,.005)
# Windows, curtain folds and outside glow.
for y in [-8,6]:
    cube('WindowFrame',(-12.98,y,4.7),(.15,5.6,4),wood)
    cube('WindowGlass',(-12.85,y,4.7),(.05,5.25,3.7),glass)
    for yy in [-2.4,-1.2,0,1.2,2.4]:cube('WindowMullion',(-12.77,y+yy,4.7),(.11,.08,3.7),gold)
    cube('WindowCrossbar',(-12.75,y,4.7),(.12,5.3,.07),gold)
    for side in [-1,1]:
        for j in range(5):cyl('CurtainFold',(-12.5,y+side*(2.7+j*.19),4.45),.19,4.6,red)
# Ceiling lights are suspended in an open ceiling to preserve playable camera visibility.
for y in [-10,1,11]:
    cyl('Pendant',(0,y,7.2),1.35,.18,gold)
    ball('FrostedShade',(0,y,6.98),(1.13,1.13,.28),paper)
    for i in range(8):
        a=i*math.tau/8; line('PendantTassel',[(math.cos(a),y+math.sin(a),6.98),(math.cos(a),y+math.sin(a),6.5)],.026,gold)
export('millennium_room')
lighting(); area('CeilingMain',(0,0,10),(1,.81,.54),2800,12,(0,0,0)); area('WindowBlue',(-11,5,5),(.42,.68,1),1700,6,(0,0,1)); area('RearWarm',(0,13,6),(1,.57,.27),1800,5,(0,0,0))
camera((10,-15,9),(0,3,1.8),25); render('room')
camera((-10,-14,5),(0,12,2),23); render('redlight')
camera((11,-12,6),(0,0,1),25); render('bomb')
camera((-10,12,5),(3,-4,1.4),24); render('rifle')
print('ART_BUILD_COMPLETE')
clear()
riflewood=mat('Oiled rifle walnut',(.19,.085,.036),.44); steel=mat('Worn blued steel',(.067,.079,.083),.3,.85); iron=mat('Bolt polished edges',(.34,.37,.36),.25,.8); rubber=mat('Butt plate',(.035,.033,.025),.8)
stock=cube('Stock',(0,-.35,-.09),(.15,.58,.20),riflewood,.045); stock.rotation_euler[0]=-.1
cube('ButtPlate',(0,-.65,-.11),(.17,.06,.23),rubber,.03)
cube('Grip',(0,-.06,-.07),(.125,.2,.25),riflewood,.045)
cube('Forestock',(0,.27,.02),(.12,.58,.10),riflewood,.032)
receiver=cyl('Receiver',(0,.07,.09),.055,.40,steel); receiver.rotation_euler[0]=math.pi/2
barrel=cyl('Barrel',(0,.66,.11),.026,.95,steel); barrel.rotation_euler[0]=math.pi/2
for y in [.35,.63]:
    band=cyl('BarrelBand',(0,y,.075),.065,.04,iron); band.rotation_euler[0]=math.pi/2
cube('RearSight',(0,.04,.16),(.065,.1,.045),steel,.007)
cube('FrontSight',(0,1.08,.15),(.017,.035,.085),steel,.004)
cube('BoltLever',(.10,-.01,.09),(.17,.028,.028),iron,.009)
ball('BoltKnob',(.20,-.01,.065),(.045,.035,.04),steel)
ring('TriggerGuard',(0,-.075,-.18),.092,.015,steel,False).rotation_euler[1]=math.pi/2
cube('Trigger',(0,-.06,-.17),(.02,.035,.09),iron,.008)
export('rifle')
