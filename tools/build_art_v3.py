"""Xiaobai living room: supported furniture, cat-scale proportions, climbable wall shelf."""
import bpy, math, pathlib, sys, random
from mathutils import Vector
R=pathlib.Path(__file__).resolve().parents[1]
src=(R/'tools/build_art_v2.py').read_text(encoding='utf-8').split('\nargs=sys.argv')[0]
src=src.replace('v.co+=n*amount','v.co+=n*amount*(.18 if p.y>0 else 1.0)')
src=src.replace("    ymask=mathnode", """    rear_noise=nd.new('ShaderNodeTexNoise'); rear_noise.inputs['Scale'].default_value=5; rear_noise.inputs['Detail'].default_value=3
    mapping=nd.new('ShaderNodeVectorMath'); mapping.operation='MULTIPLY'; mapping.inputs[1].default_value=(3.0,1.0,.75); lk.new(coord.outputs['Object'],mapping.inputs[0]); lk.new(mapping.outputs[0],rear_noise.inputs['Vector'])
    rear_ramp=nd.new('ShaderNodeValToRGB'); rear_ramp.color_ramp.elements[0].color=(.34,.205,.10,1); rear_ramp.color_ramp.elements[1].color=(.50,.33,.17,1); lk.new(rear_noise.outputs['Fac'],rear_ramp.inputs[0])
    rear_mask=nd.new('ShaderNodeClamp'); lk.new(mathnode('MULTIPLY',mathnode('ADD',xyz.outputs['Y'],.03),9),rear_mask.inputs[0])
    rear_mix=nd.new('ShaderNodeMixRGB'); lk.new(rear_mask.outputs[0],rear_mix.inputs[0]); lk.new(mix.outputs[0],rear_mix.inputs[1]); lk.new(rear_ramp.outputs[0],rear_mix.inputs[2]); mix=rear_mix
    ymask=mathnode""")
src=src.replace("    print('CAT_V2_DONE')", "    camera((-1.8,5,1.9),(0,0,.84),55); render('maodie_back'); print('CAT_V3_DONE')")
exec(src)

def room_v3():
    clear()
    wood=pbr('Walnut PBR','wood_floor') if (R/'assets/textures/wood_floor').exists() else mat('Walnut lacquer',(.17,.085,.044),.43)
    wall=pbr('Plaster','grey_plaster'); tiles=pbr('Tile','floor_tiles_06'); fabric=pbr('Fabric','fabric_pattern_05')
    brass=mat('Brass',(.42,.29,.13),.4,.55); paper=mat('Paper',(.84,.79,.66),.93); red=mat('Rug red',(.23,.07,.047),.98); dark=mat('Dark wood',(.045,.035,.024),.65)
    blue=mat('Porcelain',(.055,.16,.20),.25); green=mat('Leaves',(.035,.10,.026),.9)
    cube('Foundation-col',(0,0,-.22),(40,52,.44),dark)
    floor=cube('Tile floor',(0,0,-.01),(40,52,.04),tiles,0)
    for uv in floor.data.uv_layers.active.data:uv.uv*=12
    for x in [-20,20]:cube('SideWall-col',(x,0,5.2),(.4,52,10.4),wall)
    for y in [-26,26]:cube('EndWall-col',(0,y,5.2),(40,.4,10.4),wall)
    cube('Ceiling-col',(0,0,10.5),(40,52,.2),paper)
    for x in [-19.75,19.75]:
        cube('Skirting',(x,0,.3),(.12,52,.6),wood)
        cube('Cornice',(x,0,10.1),(.25,52,.3),wood)
    for y in [-25.75,25.75]:cube('Skirting',(0,y,.3),(40,.12,.6),wood)
    for y in [-19,-7,7,20]:
        cyl('Pendant',(0,y,9.65),1.3,.2,brass); ball('Shade',(0,y,9.45),(1.1,1.1,.25),paper)
    # Build each piece in local coordinates and move its whole assembly once.
    def place(before,x,y,angle=0):
        for o in set(bpy.context.scene.objects)-before:
            o.matrix_world=__import__('mathutils').Matrix.Translation((x,y,0)) @ __import__('mathutils').Matrix.Rotation(angle,4,'Z') @ o.matrix_world
    def sofa(x,y,angle,width=10):
        before=set(bpy.context.scene.objects)
        for xx in [-width/2+.5,width/2-.5]:
            for yy in [-1,1]:cube('Sofa foot-col',(xx,yy,.25),(.4,.4,.5),wood)
        cube('Sofa base-col',(0,0,.9),(width,3,1.1),wood,.16)
        cube('Sofa back-col',(0,1.35,2.65),(width,.55,3),fabric,.20)
        for xx in [-width/2+.3,width/2-.3]:cube('Sofa arm-col',(xx,0,1.95),(.6,3.1,1.7),wood,.14)
        for i in range(4):
            xx=(i-1.5)*(width-.95)/4
            cube('Seat cushion-col',(xx,-.18,1.6),((width-1.2)/4,2.55,.5),fabric,.18)
            cube('Back cushion',(xx,1.0,2.75),((width-1.2)/4,.4,1.5),fabric,.18)
        place(before,x,y,angle)
    def table(x,y,w=5,d=3):
        for xx in [-w/2+.35,w/2-.35]:
            for yy in [-d/2+.35,d/2-.35]:cube('Coffee leg-col',(x+xx,y+yy,1.05),(.22,.22,2.1),wood)
        cube('Coffee top-col',(x,y,2.14),(w,d,.2),wood,.1)
        cube('Tea tray',(x,y,2.30),(1.5,1,.12),wood)
        ball('Teapot',(x,y,2.56),(.23,.22,.20),blue)
        cyl('Teapot lid',(x,y,2.77),.17,.04,brass)
        for dx in [-.48,.48]:cyl('Cup',(x+dx,y-.2,2.45),.13,.20,paper)
    sofa(-17,0,math.pi/2,11); table(-11,0,5,7)
    sofa(9,12,math.pi/2,10); table(13.6,12,3,6)
    cube('Rug',(-10,0,.04),(14,15,.06),red,.01)
    cube('Rug TV',(12,12,.04),(13,15,.06),red,.01)
    # TV console with every vase fully supported by the countertop.
    before=set(bpy.context.scene.objects)
    cube('Console-col',(0,0,1.35),(10,2.5,2.7),wood,.12)
    for xx in [-3.3,0,3.3]:cube('Cabinet front',(xx,-1.28,1.4),(3.15,.10,2.35),wood)
    cube('CRT-col',(0,0,4.1),(4,1.9,2.7),dark,.20)
    cube('CRT glass',(0,-.97,4.1),(3.25,.08,2.0),mat('Screen',(.055,.09,.075),.25),.12)
    for x in [-3.55,3.55]:
        cyl('Vase foot',(x,0,2.77),.35,.14,blue)
        ball('Vase body',(x,0,3.34),(.53,.53,.54),blue)
        cyl('Vase neck',(x,0,3.98),.20,.35,blue)
        for j in range(4):
            line('Flower stem',[(x,0,4),(x+(j-1.5)*.2,0,4.8)],.015,green)
            ball('Flower',(x+(j-1.5)*.2,0,4.85),(.11,.1,.1),paper)
    place(before,18.35,12,-math.pi/2)
    # Display shelf: back against east wall, open staggered shelves form a real jumping route.
    before=set(bpy.context.scene.objects)
    for xx in [-4.1,4.1]:cube('Shelf support-col',(xx,.65,3.6),(.2,.28,7.2),wood)
    cube('Shelf base-col',(0,.10,.18),(8.5,2.3,.36),wood)
    ring('Moon shelf',(0,.78,4),3.9,.12,wood,True)
    for i in range(5):
        xx=-3.2+i*1.6; height=.8+i*1.05
        cube('Climb shelf %d-col'%i,(xx,-.3,height-.09),(1.55,2.4,.18),wood,.035)
        cube('Shelf divider',(xx+.73,.56,height+.35),(.08,.45,.7),wood)
        cube('Wall bracket',(xx,.77,height-.2),(.14,.62,.4),wood,.015)
    # Books on the low rear support; no props obstruct the jumping platforms.
    for i in range(9):cube('Book',(.1+i*.3,.55,.735),(.21,.45,.75),[paper,red,blue][i%3],.01)
    place(before,18.7,-4,-math.pi/2)
    for x,y in [(-17,21),(-17,-21),(17,-21)]:
        cyl('Planter-col',(x,y,.65),.8,1.3,blue)
        for i in range(8):
            a=i*math.tau/8; top=(x+math.cos(a)*.85,y+math.sin(a)*.85,2.3+random.random()*.5)
            line('Plant stem',[(x,y,1),top],.025,green); ball('Leaf',top,(.2,.45,.06),green)
    for y in [-13,10]:
        cube('WindowFrame',(-19.7,y,6.1),(.16,7,5),wood)
        cube('Window',(-19.59,y,6.1),(.05,6.6,4.6),mat('Window blue',(.13,.24,.27),.45))
        for offset in [-2,0,2]:cube('Window bar',(-19.53,y+offset,6.1),(.08,.08,4.6),brass)
        for side in [-1,1]:
            for j in range(4):cyl('Curtain',(-19.3,y+side*(3.6+j*.16),5.6),.17,6.0,red)
    # Two room dividers beside seating areas, leaving a clear central lane.
    for x,y in [(-6,9),(6,-8)]:
        for dx in [-1.5,1.5]:cube('Divider post-col',(x+dx,y,2.15),(.14,.35,4.3),wood)
        cube('Divider lower-col',(x,y,1.35),(3,.2,2.7),wood)
        for dx in [-1,-.5,0,.5,1]:cube('Divider lattice',(x+dx,y,3.5),(.04,.12,1.5),brass,.005)
    export('millennium_room')
    lighting(); bpy.context.scene.cycles.samples=24
    for y in [-19,-7,7,20]:area('Ceiling light',(0,y,9),(1,.83,.65),2100,5,(0,y,0))
    area('Window fill',(-17,8,6),(.65,.76,1),2000,8,(0,0,1))
    for name,pos,target in [('room',(16,-23,7),(-4,7,2)),('redlight',(0,-22,1.5),(0,22,2.5)),('bomb',(-4,-17,3),(12,6,2)),('rifle',(-14,21,3),(6,-10,2)),('shelf',(11,-10,6),(18.5,-4,3.5))]:
        camera(pos,target,24); render(name)
    paper_v3()
    print('ROOM_V3_DONE')

def paper_v3():
    # One continuous hollow roll; concentric rings belong only on its top surface.
    clear(); paper=mat('Toilet paper',(.87,.83,.73),.97); cardboard=mat('Cardboard',(.33,.22,.12),.92)
    verts=[]; faces=[]; n=64
    for radius,z in [(.33,0),(.33,.64),(.16,.64),(.16,0)]:
        for i in range(n):a=i*math.tau/n; verts.append((radius*math.cos(a),radius*math.sin(a),z))
    for band in range(4):
        for i in range(n):j=(i+1)%n; faces.append((band*n+i,band*n+j,((band+1)%4)*n+j,((band+1)%4)*n+i))
    mesh=bpy.data.meshes.new('Hollow paper cylinder'); mesh.from_pydata(verts,[],faces); mesh.update()
    o=bpy.data.objects.new('Paper roll',mesh); bpy.context.collection.objects.link(o); mesh.materials.append(paper); mesh.materials.append(cardboard)
    for i,poly in enumerate(mesh.polygons):poly.material_index=1 if i//n==2 else 0; poly.use_smooth=i//n in [0,2]
    for i in range(5):ring('Paper edge',(0,0,.642),.18+i*.031,.0018,paper)
    cube('Paper end',(.32,0,.27),(.018,.32,.5),paper,.006)
    export('toilet_roll')
    print('PAPER_V3_DONE')

args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['cat','room_v3']
for name in args:globals()[name]()
