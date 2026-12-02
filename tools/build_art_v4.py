"""V4: accessible sofas and grounded household climbing routes."""
import pathlib, sys
R=pathlib.Path(__file__).resolve().parents[1]
src=(R/'tools/build_art_v3.py').read_text(encoding='utf-8').split('\nargs=sys.argv')[0]
src=src.replace("(0,0,.9),(width,3,1.1)","(0,0,.60),(width,3,.70)")
src=src.replace("(0,1.35,2.65),(width,.55,3)","(0,1.35,2.10),(width,.55,2.5)")
src=src.replace("(xx,0,1.95),(.6,3.1,1.7)","(xx,0,1.50),(.6,3.1,1.4)")
src=src.replace("(xx,-.18,1.6),((width-1.2)/4,2.55,.5)","(xx,-.18,1.0),((width-1.2)/4,2.55,.30)")
src=src.replace("(xx,1.0,2.75),((width-1.2)/4,.4,1.5)","(xx,1.0,2.20),((width-1.2)/4,.4,1.45)")
extra="""
    # Low stools bridge floor -> sofa/table. All route surfaces have real collision.
    def stool(x,y,height=1.0,w=1.7,d=1.6):
        for dx in [-w*.34,w*.34]:
            for dy in [-d*.34,d*.34]:cube('Stool leg-col',(x+dx,y+dy,(height-.18)/2),(.16,.16,height-.18),wood)
        cube('Stool seat-col',(x,y,height-.09),(w,d,.18),wood,.075)
    def carton(x,y,z,w,d,h):
        cardboard=mat('Corrugated cardboard '+str(x)+str(y)+str(z),(.36,.24,.13),.97)
        cube('Moving carton-col',(x,y,z+h/2),(w,d,h),cardboard,.045)
        cube('Packing tape',(x,y,z+h+.007),(.14,d*.97,.015),paper,.003)
        cube('Carton seam',(x,y,z+h+.013),(w*.95,.014,.01),dark,.002)
        for dx in [-w*.5-.005,w*.5+.005]:cube('Carton handle',(x+dx,y,z+h*.65),(.012,.32,.1),dark,.018)
    stool(-14,3.8,1.0,2.1,1.8); stool(11.4,15.4,1.05,2,1.7)
    # Window-side writing desk: chair, desktop, printer cabinet, then wall bookcase.
    cube('Writing desktop-col',(-16.7,-13,2.3),(5.4,3.0,.22),wood,.07)
    for x in [-18.8,-14.6]:cube('Desk pedestal-col',(x,-13,1.1),(.7,2.6,2.2),wood)
    stool(-14.3,-15.4,1.15,2,2)
    cube('Chair back-col',(-14.3,-16.3,2.0),(2,.18,1.7),wood,.08)
    cube('Desk blotter',(-16.7,-13,2.425),(2.6,1.8,.025),green)
    for i in range(4):cube('Desk books',(-18.1,-12.7,2.50+i*.12),(1.0,1.5,.10),[red,blue,paper][i%3],.02)
    cyl('Desk lamp base',(-15,-12.2,2.47),.36,.09,brass)
    line('Desk lamp stem',[(-15,-12.2,2.5),(-15,-12.2,3.2),(-15.25,-12.2,3.45)],.035,brass)
    ball('Desk lamp shade',(-15.25,-12.2,3.45),(.42,.35,.18),green)
    cube('Side cabinet-col',(-18,-16.1,1.7),(3.2,2.5,3.4),wood,.08)
    for z in [.55,1.6,2.7]:
        cube('Drawer front',(-18,-17.38,z),(2.95,.07,.85),wood)
        cube('Drawer pull',(-18,-17.46,z),(.55,.12,.08),brass)
    # Stack is supported, next to the side cabinet; short hops lead to its top.
    carton(-17,-18.2,0,2.4,1.7,1.05)
    carton(-18.1,-18.4,1.05,1.5,1.5,1.05)
    # A low storage island separates the sitting area from the central run, without sealing it.
    cube('Storage bench-col',(-5.5,-2,1.05),(3.3,6.2,2.1),wood,.10)
    for y in [-4,-2,0]:cube('Bench drawer',(-3.82,y,1.1),(.08,1.8,1.6),wood)
    stool(-5.5,-6.1,1.0,2,1.8)
    cube('Folded quilt-col',(-5.5,-.5,2.33),(3.0,2.5,.46),fabric,.18)
    # Nested luggage and cartons create another route at the eastern lounge entrance.
    carton(7.5,-2.8,0,2.5,2.3,.9)
    carton(9.9,-2.8,0,2.2,2.3,1.85)
    cube('Linen chest-col',(12.4,-2.8,1.4),(2.5,2.5,2.8),wood,.12)
    cube('Chest cushion-col',(12.4,-2.8,2.94),(2.35,2.35,.28),fabric,.12)
    # Small dining area in the far left corner, clear of spawns and the finishing lane.
    table(-11,16,5.0,4.0)
    for x,y in [(-14.2,16),(-11,12.9),(-11,19.1)]:
        stool(x,y,1.15,1.8,1.8)
        cube('Dining chair back-col',(x,y+.78,2.0),(1.8,.17,1.9),wood,.07)
    for x in [-12,-11,-10]:cyl('Dining plate',(x,16,2.27),.35,.04,paper)
"""
src=src.replace("    export('millennium_room')",extra+"\n    export('millennium_room')")
exec(src)
room_v3()
print('ROOM_V4_DONE')
