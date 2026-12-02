"""V5 living-room appliances, television route and spaced wall parkour."""
import pathlib, math
R=pathlib.Path(__file__).resolve().parents[1]
src=(R/'tools/build_art_v4.py').read_text(encoding='utf-8').split('\nexec(src)')[0]
exec(src)
# src now contains the fully assembled V4 room builder.
a=src.index('    # Display shelf:'); b=src.index('    for x,y in [(-17,21)',a)
shelf="""
    # Wall-mounted display assembly. Gaps are wider than the player's capsule.
    before=set(bpy.context.scene.objects)
    cube('Shelf base-col',(0,.12,.18),(10,1.25,.36),wood)
    for xx in [-4.6,4.8]:cube('Shelf upright-col',(xx,.65,3.4),(.20,.24,6.8),wood)
    ring('Moon shelf',(0,.78,3.9),4.35,.12,wood,True)
    for i,(xx,yy,height) in enumerate([(-3.7,-.6,.85),(-1.6,-2.6,1.9),(.6,-.6,2.95),(2.8,-2.6,4.0),(4.7,-.6,5.05)]):
        cube('Parkour shelf %d-col'%i,(xx,yy,height-.10),(1.25,1.30,.20),wood,.04)
        # Rear cantilevers sit below the landing surface and do not join adjacent pads.
        cube('Shelf steel bracket',(xx,(yy+.8)/2,height-.3),(.10,.8-yy,.20),brass,.01)
        cube('Bracket wall plate',(xx,.85,height-.42),(.25,.10,.8),brass,.02)
    for i in range(8):cube('Book',(-1.0+i*.28,.35,.73),(.22,.42,.7),[paper,red,blue][i%3],.01)
    place(before,18.7,-4,-math.pi/2)
"""
src=src[:a]+shelf+src[b:]
extra="""
    # Stool -> sideboard -> low speaker -> tall speaker -> CRT roof.
    stool(13.3,5.5,1.05,1.8,1.8)
    cube('Stereo cabinet-col',(14.4,7.1,1.05),(2,2,2.1),wood,.09)
    for z in [.6,1.5]:cube('Stereo drawer',(14.4,6.07,z),(1.8,.08,.7),wood)
    for x,y,h in [(16,8.1,3.2),(16.35,10.2,4.35)]:
        cube('Speaker cabinet-col',(x,y,h/2),(1.55,1.65,h),dark,.07)
        cube('Speaker cloth',(x,y-.845,h/2),(1.35,.04,h-.25),fabric,.02)
        for z in [h*.3,h*.72]:
            o=cyl('Speaker driver',(x,y-.88,z),.37,.06,dark); o.rotation_euler.x=math.pi/2
    # Household clutter with stable supports and open floor between furniture groups.
    cube('Shoe cabinet-col',(-5,-19,1.05),(5,2,2.1),wood,.10)
    stool(-8,-18.8,.95,1.8,1.6)
    for x in [-6.3,-5,-3.7]:cube('Shoe drawer',(x,-20.03,1.1),(1.1,.06,1.7),wood)
    cube('Folded blanket-col',(-6.2,-19,2.25),(1.8,1.7,.3),fabric,.12)
    for x in [3,6]:
        cube('Laundry foot-col',(x,-1,.12),(.3,2,.24),wood)
        cube('Laundry upright-col',(x,-1,1.8),(.13,.13,3.6),brass)
    cube('Laundry rail-col',(4.5,-1,3.6),(3.2,.14,.14),brass)
    for x in [3.6,4.3,5.0,5.7]:cube('Hanging towel',(x,-1,2.7),(.52,.045,1.7),fabric,.035)
    cube('Laundry basket-col',(3.4,-3.7,.46),(2.4,1.6,.92),wood,.12)
    # Fridge shell is also placed here so loading covers show the same appliance.
    before=set(bpy.context.scene.objects)
    fridge_parts()
    place(before,18,-17,-math.pi/2)
"""
src=src.replace("    export('millennium_room')",extra+"\n    export('millennium_room')")
exec(src)

def fridge_parts():
    enamel=mat('Aged ivory enamel',(.68,.72,.64),.28,.15); seal=mat('Door seal',(.07,.085,.07),.8)
    inside=mat('Fridge interior',(.78,.8,.72),.45); steel=mat('Chrome handle',(.45,.46,.43),.24,.8)
    # Open-front cabinet, with a genuine cavity and supported contents.
    cube('Fridge back-col',(0,1.22,2.9),(3,.16,5.8),enamel,.09)
    for x in [-1.43,1.43]:cube('Fridge side-col',(x,0,2.9),(.14,2.6,5.8),enamel,.06)
    for z in [.12,4.15,5.72]:cube('Fridge cap-col',(0,0,z),(3,2.6,.16),enamel,.06)
    cube('Freezer door-col',(0,-1.37,4.95),(2.82,.18,1.5),enamel,.08)
    cube('Freezer handle',(1.08,-1.52,4.7),(.10,.16,.7),steel,.04)
    for z in [.8,1.8,2.8,3.6]:cube('Fridge shelf-col',(0,0,z),(2.65,2.3,.10),inside,.02)
    for x,y in [(-.75,.2),(.5,.4)]:
        cyl('Bottle',(x,y,.99),.19,.28,inside); cyl('Bottle neck',(x,y,1.22),.09,.18,enamel)
    for x in [-.8,-.2,.4]:ball('Fruit',(x,.45,1.98),(.18,.18,.13),mat('Fruit '+str(x),(.38,.09,.04),.5))
    cube('Fridge feet',(0,0,.06),(2.6,2.2,.12),seal)

room_v3()
clear(); fridge_parts(); export('fridge')
clear()
enamel=mat('Fridge door ivory',(.68,.72,.64),.28,.15); steel=mat('Fridge handle',(.4,.42,.38),.25,.8)
cube('Fridge door-col',(1.43,0,1.98),(2.86,.18,3.96),enamel,.09)
cube('Fridge handle',(2.6,-.16,2.95),(.10,.18,.9),steel,.05)
for x,z in [(.5,2.8),(1.1,3.2),(1.7,2.95)]:cube('Fridge magnet',(x,-.11,z),(.3,.035,.35),mat('Magnet'+str(x),(.4,.12,.07),.8),.03)
export('fridge_door')
print('ART_V5_OK')
