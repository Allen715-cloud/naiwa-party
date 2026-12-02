"""V6: two climbable cabinet routes, roof connections and exposed gaps."""
import pathlib, math
R=pathlib.Path(__file__).resolve().parents[1]
v5=(R/'tools/build_art_v5.py').read_text(encoding='utf-8')
exec(v5.rsplit('\nexec(src)\n',1)[0])
room_source=src
fridge_source='def fridge_parts():'+v5.split('\ndef fridge_parts():',1)[1].split('\nroom_v3()',1)[0]
extra="""
    # Tall domestic storage units, all supported by the floor, preserve existing low routes.
    def cabinet(x,z,top,w,d,name,side=False):
        y=-z
        cube(name+'-col',(x,y,top/2),(w,d,top),wood,.08)
        for dx in [-w*.35,w*.35]:
            for dy in [-d*.35,d*.35]:cube(name+' foot',(x+dx,y+dy,.09),(.2,.2,.18),dark)
        # Framed doors and rails make tall units read as furniture rather than monoliths.
        for level in range(max(1,int(top/1.5))):
            h=(level+.5)*top/max(1,int(top/1.5))
            if side:
                cube(name+' inset',(x+w/2+.015,y,h),(.035,d-.3,top/max(1,int(top/1.5))-.17),dark,.035)
                cube(name+' pull',(x+w/2+.07,y,h),(.09,.3,.055),brass,.02)
            else:
                for dx in [-w*.23,w*.23]:
                    cube(name+' inset',(x+dx,y-d/2-.015,h),(w*.43,.035,top/max(1,int(top/1.5))-.17),dark,.035)
                    cube(name+' pull',(x+dx,y-d/2-.07,h),(.25,.09,.055),brass,.02)
        cube(name+' crown',(x,y,top-.04),(w+.06,d+.06,.08),wood,.035)
    # West: sofa arm -> rising storage units -> wardrobe roof.
    for i,(z,h) in enumerate([(-7.4,3.3),(-9.5,4.4),(-11.6,5.5),(-13.7,6.6)]):
        cabinet(-17,z,h,2.4,1.65,'West display '+str(i),True)
    cabinet(-17.4,-16,7.35,3.3,2.7,'West wardrobe',True)
    cabinet(-16.5,-19.1,7.1,2.6,2.5,'West return cabinet',True)
    # East: existing TV roof -> wall cabinet -> wardrobe roof. No route reaches the paper shelf.
    cabinet(18,-14.8,6.5,2.7,1.65,'TV upper cabinet',True)
    cabinet(18,-17,7.35,3.1,2.5,'East wardrobe',True)
    cabinet(17.0,-19.8,7.1,2.7,2.3,'East return cabinet',True)
    for x in [-13,-9.7,-6.4,-3.1,3.1,6.4,9.7,13]:
        cabinet(x,-21,7.1,2.3,1.9,'Rear display '+str(x))
    # A small central landing keeps the upper crossing possible without making it a broad bridge.
    cube('Center wall landing-col',(0,21,7.0),(1.2,1.6,.2),wood,.035)
    cube('Center landing bracket',(0,23.3,6.78),(.17,4.6,.22),brass,.02)
    cube('Center bracket plate',(0,25.8,6.6),(.5,.1,1.2),brass)
    # Cover is offset from landing zones; traversing between cabinets exposes the player.
    for x,z,h in [(-18.5,-16.6,7.35),(19,-17.7,7.35),(-9.7,-21.5,7.1),(9.7,-21.5,7.1)]:
        cube('Roof storage chest-col',(x,-z,h+.5),(1.0,.9,1.0),wood,.07)
        cube('Roof chest strap',(x,-z,h+1.01),(.12,.91,.03),brass,.01)
"""
room_source=room_source.replace("[(-17,21),(-17,-21),(17,-21)]","[(-9,-8),(-17,-21),(17,-21)]")
room_source=room_source.replace("    export('millennium_room')",extra+"\n    export('millennium_room')")
exec(room_source)
exec(fridge_source)
room_v3()
print('ART_V6_OK')
