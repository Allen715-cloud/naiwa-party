"""V29 editable map assembly. Metres of authored game space; 4 units = 1 real metre.
All furniture remains a separately replaceable module. No generated scene monolith.
"""
import json, math, random
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
random.seed(2912)
maps={}; m=None
def new(key,theme,height=12):
    global m
    m=dict(theme=theme,height=height,modules=[],boxes=[],lights=[],routes=[],special=[],shots=[])
    maps[key]=m
def item(key,x,z,y=0,angle=0,scale=1,name=None,**extra):
    d=dict(key=key,pos=[x,y,z],angle=angle,scale=scale,name=name or key,**extra);m['modules'].append(d);return d
def box(name,p,s,mat='plaster',solid=True,angle=0):
    m['boxes'].append(dict(name=name,pos=p,size=s,mat=mat,solid=solid,angle=angle))
def light(p,color='ffd5a3',energy=1.7,range=12):m['lights'].append(dict(pos=p,color=color,energy=energy,range=range))
def route(points,kind='delivery'):m['routes'].append(dict(kind=kind,points=points))
def shot(name,p,at):m['shots'].append(dict(name=name,pos=p,at=at))
def local(x,z,angle,a,b):
    q=math.radians(angle);return x+a*math.cos(q)+b*math.sin(q),z-a*math.sin(q)+b*math.cos(q)
def cluster_table(x,z,angle=0,chairs=True):
    item('dining_table',x,z,angle=angle);item('table_setting',x,z,y=3,angle=angle)
    for a,b,rot in [(-1.5,2.5,180),(1.35,2.65,190),(-1.1,-2.55,0)]:
        xx,zz=local(x,z,angle,a,b);item('chair' if chairs else 'stool',xx,zz,angle=angle+rot)
    xx,zz=local(x,z,angle,-3.6,1.7);item('step_stool',xx,zz,angle=angle+8)
def destination_stack(x,z,angle=0):
    # Every rise is <= 1.15, and the receiver rests on a real counter.
    points=[]
    for key,a,b,top in [('crate',-2.9,2.9,.95),('crate_double',-2.8,.8,1.9),('crate_triple',-.6,.8,2.85),('low_cabinet',2.0,-1.7,3.5)]:
        xx,zz=local(x,z,angle,a,b);item(key,xx,zz,angle=angle);points.append([xx,top,zz])
    ex,ez=local(x,z,angle,.7,-.7);points.insert(3,[ex,3.5,ez])
    route(points)
def frog_badge(x,y,z,scale=1,angle=0):m['special'].append(dict(kind='frog_badge',pos=[x,y,z],scale=scale,angle=angle))

new('xiaobai_living_room','home',12)
item('sofa',-12,-10,angle=90);item('sofa',-4,-18,angle=0)
item('coffee_table',-6,-9,angle=12);item('book_stack',-7,-8,y=1.55,angle=12)
item('step_stool',-10,-6);item('stool',-11,-8)
cluster_table(7,11,-12)
item('tv',16,-10,angle=-90);item('low_cabinet',16,-3,angle=-90)
# A continuous wall-side route to the top of the television.
route([[13.1, .95,4.0],[14.6,1.9,2.8],[16,2.85,1.0],[16,3.5,-.8],[14.1,4.55,-3.8],[16.3,5.65,-4.8],[14.1,6.75,-6.5],[15.8,7.35,-7.5]],'climb')
item('crate',13.1,4);item('crate_double',14.6,2.8);item('crate_triple',16,1)
for i in range(3):
    xx=14.1 if i%2==0 else 16.3
    zz=[-3.8,-4.8,-6.5][i]
    box('Wall shelf', [xx,4.43+i*1.1,zz],[1.8,.24,1.6],'wood')
    box('Shelf bracket',[xx,4.1+i*1.1,zz-.72],[1.5,.65,.10],'iron')
box('Shelf upright',[13.3,3.6,-5.52],[.12,7.2,.12],'wood')
box('Shelf upright',[17.1,3.6,-5.52],[.12,7.2,.12],'wood')
item('bookcase',-17,5,angle=90,name='PaperParkour')
points=[]
for i in range(8):
    x,z=local(-17,5,90,-1.70 if i%2==0 else 1.70,0)
    points.append([x,.60+i*1.18,z])
route(points,'paper')
m['special'].append(dict(kind='marker',name='PaperSpawn',pos=points[-1]))
item('fridge',17,18,angle=-90,scale=1.35,name='Refrigerator')
m['special'].append(dict(kind='marker',name='FridgeAnchor',pos=[17,0,18],angle=-90,scale=1.35))
m['special'].append(dict(kind='marker',name='TVSwitch',pos=[13.9,1.4,-9]))
destination_stack(-16,17,90);item('planter',-15,-19,angle=35)
table_delivery=[]
for a,b,y in [(-3.6,1.7,.95),(-1.5,2.5,1.8),(-1.5,1.1,3.0),(0,0,3.0)]:
    xx,zz=local(7,11,-12,a,b);table_delivery.append([xx,y,zz])
route(table_delivery)
item('bench',-5,16,angle=22);item('book_stack',-7,15);item('stool',-6,13)
item('crate',2,1,angle=12);item('crate_double',-.2,-1,angle=-8)
item('divider',3,-2,angle=-18);item('planter',8,-17,angle=0)
box('Living rug',[-7,.018,-10],[13,.036,10],'cloth',False)
item('cushion',-6,-3,angle=15);item('book_stack',-4,-2,angle=-15)
# Kitchen threshold and wall return break the long diagonal without closing the loop.
box('Kitchen return',[13.5,4.3,7.2],[5.8,8.6,.28],'plaster')
box('Door lintel',[8.5,7.7,7.2],[4.2,1.8,.28],'cream')
item('coffee_table',2,4,angle=18);item('book_stack',1.3,4,y=1.55,angle=18)
for x,z in [(-10,-10),(9,-9),(-6,13),(12,16)]:light([x,10.8,z],'ffe4c0',1.55,15)
shot('overview',[28,29,33],[0,2,0]);shot('cat_scale',[3,1.6,16],[7,2.3,10]);shot('paper_shelves',[-10,5,9],[-17,5,5])

new('cat_night_market','market',14)
def stall(x,z,a,variant):
    # Rear prep and cooking line, open staff aisle, front serving counter.
    item('booth_canopy',x,z,angle=a,name='Stall_%d'%variant)
    for key,u,v,top in [('prep_counter',-3.0,-1.1,3.5),('grill',3,-1.1,3.455),('serving_counter',.2,3.15,3.25)]:
        xx,zz=local(x,z,a,u,v);item(key,xx,zz,angle=a,name='%s_%d'%(key,variant))
        if key=='prep_counter':item('prep_board',xx,zz,y=top,angle=a, support_top=top,zone='prep')
        elif key=='grill':item('food_'+str(variant),xx,zz,y=top,angle=a,support_top=top,zone='cook',variant=variant)
        else:
            item('food_'+str(variant),xx,zz,y=top,angle=a,support_top=top,zone='serve',variant=variant)
            px,pz=local(xx,zz,a,1.65,0);item('pot',px,pz,y=top,angle=a,support_top=top,zone='serve')
    xx,zz=local(x,z,a,-4.8,2.9);item('crate',xx,zz,angle=a)
    xx,zz=local(x,z,a,4.75,2.9);item('waste_bin',xx,zz)
    xx,zz=local(x,z,a,0,0);light([xx,5.95,zz],'ffcc94',2.2,10)
for args in [(-15,-13,90,0),(-15,3,90,1),(14,-12,-90,2),(14,4,-90,3),(-10,17,0,4),(10,17,0,5)]:stall(*args)
for args in [(-3,-14,12),(3.5,-5,-15),(-3.6,4,21),(1,13,-8)]:cluster_table(*args,chairs=False)
item('umbrella',-.4,-3,angle=15);item('umbrella',-2.2,8,angle=3)
item('tea_cooler',17,-22,angle=-90,scale=1.25)
destination_stack(-12,-22.5,0);destination_stack(12,-22.5,0)
for z in [-18,-7,5,18]:
    m['special'].append(dict(kind='festoon',a=[-19,9,z-2],b=[19,9,z+2]))
    light([0,7,z],'ffdfb0',1.0,14)
for x,z,a in [(-19.5,-13,90),(-19.5,3,90),(19.5,-12,-90),(19.5,4,-90)]:
    box('Service shutter',[x,4.1,z],[.13,3.5,4.2],'weathered_metal')
    item('pipe',x+(.35 if x<0 else -.35),z+4)
for x,z,a in [(-10,-2,90),(9,7,90),(-4,18,0)]:item('drain',x,z,angle=a)
shot('overview',[27,31,33],[0,2,0]);shot('chase_lane',[0,1.7,21],[1,3,-4]);shot('food_workflow',[-9,7,-12],[-15,3,-13]);shot('table_scale',[3,1.6,0],[3.5,2.5,-5])

new('night_cafe','cafe',12)
# Islands turn perpendicular to one another, with partitions defining shortcuts.
for x,z,a in [(-11,-15,0),(-5.5,-15,0),(5.5,-17,180),(11,-17,180),(-13,-3,90),(-13,3,90),(-3,-3,0),(2.5,-3,0),(11,3,-90),(11,9,-90),(-8,14,180),(-2.5,14,180)]:
    item('computer_desk',x,z,angle=a)
    xx,zz=local(x,z,a,0,3.15);item('office_chair',xx,zz,angle=a+180+random.uniform(-15,15))
    xx,zz=local(x,z,a,-3.25,2.7);item('step_stool',xx,zz,angle=a)
for x,z,a in [(-8.2,-18,0),(8.2,-13.8,0),(-16,0,90),(-.3,-6,0),(14.2,6,90),(-5.2,17.1,0)]:item('divider',x,z,angle=a)
item('serving_counter',13,17,angle=12);item('tea_cooler',17,19,angle=-90,scale=1.2)
item('sofa',-15,19,angle=0);item('coffee_table',-13,15,angle=20)
item('locker',18,-14,angle=-90);item('locker',18,-9,angle=-90)
destination_stack(14,-21,180);destination_stack(-17,-8,90)
for x,z in [(-8,-15),(8,-15),(-8,0),(8,5),(-8,17),(12,18)]:light([x,10.4,z],'dfe8e1',1.3,13)
for x in [-15,-5,5,15]:box('Ceiling conduit',[x,11.5,0],[.10,.1,49],'iron',False)
box('Reception return',[5.5,2.5,18.5],[.22,5,7],'wood')
for x,z in [(-18,-18),(17,15)]:item('waste_bin',x,z)
shot('overview',[27,29,32],[0,2,0]);shot('computer_scale',[-6,1.65,-9],[-8,3.5,-15]);shot('crossing',[4,1.7,16],[-2,3,-3])

new('frog_bathhouse','bath',14)
for i,(x,z,w,d) in enumerate([(-10,-12,12,9),(10,-3,12,10),(-7,9,11,10)]):
    m['special'].append(dict(kind='pool',pos=[x,0,z],size=[w,d]))
    frog_badge(x,5.8,-25.65,1.0)
    # Wide stone coping and short access bench; perimeter remains walkable.
    item('bench',x,z+d/2+2.7,angle=0)
    item('step_stool',x-3.5,z+d/2+2.6)
for x,z,a in [(0,-17,90),(-1,-2,90),(0,14,90),(12,11,0)]:
    box('Privacy wall',[x,2.55,z],[6.5,5.1,.24],'tile',True,a)
    item('bench',x+1.2,z-2.0,angle=a)
for z in [-16,-11,-6]:item('locker',18,z,angle=-90)
for z in [-10,-4,2,8]:
    item('shower_column',-19.3,z,angle=90)
    item('drain',-17.6,z,angle=90)
for z in [-6,0]:item('linen_rack',-17,z,angle=90)
item('low_cabinet',15,17,angle=-90);item('linen_rack',17,11,angle=-90)
destination_stack(-15,18,90);destination_stack(13,-21,180)
item('pipe',-18,-21);item('pipe',-16.8,-21)
box('Equipment enclosure',[-17,3.1,-22],[5.8,6.2,3.0],'steel')
for x,z in [(-10,-13),(11,-5),(-8,9),(12,16)]:light([x,11.5,z],'e5f2de',1.45,15)
box('Spa wet wall',[-19.71,2.6,0],[.12,5.2,51],'tile',False)
box('Spa wet wall',[19.71,2.6,0],[.12,5.2,51],'tile',False)
for z in [-25.71,25.71]:box('Spa wet wall',[0,2.6,z],[39.4,5.2,.12],'tile',False)
shot('overview',[28,32,34],[0,2,0]);shot('pool_scale',[-1,1.6,18],[-7,2.0,9]);shot('wet_route',[6,2,-12],[12,1,-3])

new('naifrog_park','park',22)
item('wheel',-10,-12,scale=1.7,angle=0)
item('carousel',10,10,scale=1.5,angle=0)
item('slide',10,-12,scale=1.2,angle=0)
item('ticket_booth',-14,16,angle=10);item('ticket_booth',-8,16,angle=-10)
frog_badge(-14,4.4,18.05,.85,10)
item('bench',-8,2,angle=20);item('bench',0,7,angle=-50)
for x,z,a in [(-15,6,90),(0,-4,25),(3,18,90),(17,-3,90),(-3,-24,-15)]:item('planter',x,z,angle=a)
# Boarding furniture reaches the lowest wheel cabin without teleportation.
item('crate',-12,-8);item('crate_double',-10,-8);item('bench',-8,-7)
destination_stack(0,-20,0);destination_stack(15,3,-90)
for x,z in [(-17,15),(0,15),(17,15),(-17,-5),(17,-18)]:
    box('Lamp post',[x,4,z],[.13,8,.13],'iron');light([x,8,z],'ffe5b8',1.3,13)
for x,z,a in [(2,1,25),(-7,10,-15)]:cluster_table(x,z,a)
for x,z in [(-17,-23),(16,20),(-17,0),(17,6)]:
    item('planter',x,z,angle=90)
    m['special'].append(dict(kind='tree',pos=[x,2.35,z],scale=.75))
for z in [-22,-6,10,23]:
    box('Park border',[-19.65,1.0,z],[.12,2,4],'teal',False)
shot('overview',[30,29,35],[0,4,0]);shot('wheel_scale',[-3,1.7,-3],[-10,7,-12]);shot('rides',[5,1.7,21],[10,4,10])

new('arcade','arcade',16)
for x,z,a in [(-15,-17,25),(-9,-18,0),(10,-17,-18),(15,-12,-90),(-16,0,90),(-15,7,80),(13,14,180),(7,16,180)]:
    item('cabinet',x,z,angle=a)
    xx,zz=local(x,z,a,0,3.7);item('stool',xx,zz,angle=a)
    xx,zz=local(x,z,a,-1.7,3.5);item('step_stool',xx,zz,angle=a)
item('claw',-5,-7,angle=18);item('claw',14,0,angle=-90)
item('hockey',-4,6,angle=14,name='LaunchTable');item('hockey',6,-8,angle=-12)
item('dance',-11,17,angle=15);item('prize',17,20,angle=-90);item('prize',17,-21,angle=-90)
item('serving_counter',1,18,angle=-12);item('tea_cooler',-18,20,angle=90)
# Two launchers on the air hockey surface, with player-controlled aim.
for a in [-3,3]:
    x,z=local(-4,6,14,a,0);item('launch',x,z,y=3.80,angle=14)
item('crate',-10,9);item('crate_double',-8.5,7.5);item('crate_triple',-8,5)
destination_stack(-16,-9,90);destination_stack(14,8,-90)
for x,z,c in [(-10,-14,'c4dfe1'),(10,-12,'ffe0bb'),(-10,9,'c6dde1'),(10,12,'ffe1bd'),(0,0,'e3e5d7')]:light([x,13,z],c,1.65,16)
for x in [-17,17]:box('Wall light rail',[x,7,0],[.13,.16,47],'teal',False)
for z in [-23,23]:
    box('Acoustic panel',[0,7.2,z],[12,4,.20],'cloth',False)
    for x in range(-5,6):box('Acoustic rib',[x,7.2,z+.14],[.065,4,.08],'wood',False)
shot('overview',[29,33,34],[0,3,0]);shot('giant_machines',[-1,1.7,18],[-8,4.5,7]);shot('launchers',[-2,6,13],[-4,4,6])

new('climbing_summit','summit',38)
# Three interwoven routes, approximately equal in height, joined every sixth floor.
paths=[]
for lane,xbase in enumerate([-12,0,12]):
    points=[]
    for i in range(29):
        y=.6+i*1.10;z=20-i*1.45;x=xbase+math.sin(i*.85+lane)*1.45
        # Small lateral zig-zags create real gaps without exceeding the jump envelope.
        key='padded_deck';entry=item(key,x,z,y=y,angle=0,name='Lane%dLanding%02d'%(lane,i))
        if i in [6,15,23]:entry['moving']=dict(travel=[.55,0,.12],period=3.6+lane*.15,phase=lane*.7)
        if i in [21,27]:entry['sink']=2
        points.append([x,y,z])
        # Frames connect floors structurally, outside the landing area.
        for dx in [-1.90,1.90]:
            box('Frame upright',[x+dx,y/2,z],[.18,y,.18],'iron')
            box('Foot plate',[x+dx,.04,z],[.60,.08,.60],'steel')
        box('Landing bearer',[x,y-.39,z],[3.94,.14,.34],'steel')
    route(points,'tide');paths.append(points)
for i in [5,11,17,23,28]:
    for gap in range(2):
        p=paths[gap][i];q=paths[gap+1][i]
        for t in [.2,.4,.6,.8]:
            x=p[0]*(1-t)+q[0]*t;z=p[2];y=p[1]
            item('padded_deck',x,z,y=y,name='Transfer')
        box('Transfer bearer',[(p[0]+q[0])/2,p[1]-.39,p[2]],[q[0]-p[0],.14,.34],'steel')
    # Long bar intersects four adjacent pads; physical volume follows rotation.
    m['special'].append(dict(kind='sweeper',pos=[-6 if i%2 else 6,paths[0][i][1],paths[0][i][2]],speed=(1 if i%2 else -1)*(1.7+i*.006)))
for x in [-15,-5,5,15]:
    item('foam_drum',x,23,float_platform=True)
for x in [-19.2,19.2]:
    for y in [5,15,25]:
        box('Climbing wall',[x,y,-2],[.25,9,39],'foam')
        for j in range(16):
            z=-20+j*2.35
            for dy in [-3.5,-1.2,1.2,3.5]:
                box('Climbing hold',[x+(.22 if x<0 else -.22),y+dy,z],[.34,.22,.42],'orange',False)
for x in [-12,0,12]:
    for z in [-17,0,17]:light([x,35,z],'e2e9df',1.9,28)
for i in [0,2]:route(paths[i][:8])
shot('overview',[34,40,43],[0,15,0]);shot('start_scale',[5,1.7,23],[0,12,2]);shot('upper_transfers',[18,29,3],[0,26,-12])

# Independent cover and wall/floor pieces are generated by the Godot assembly script.
path=ROOT/'tools/map_layouts_v29.json';path.write_text(json.dumps(maps,ensure_ascii=False,indent=2),encoding='utf-8')
print('LAYOUTS_V29',len(maps),sum(len(x['modules']) for x in maps.values()),sum(len(x['boxes']) for x in maps.values()))
