import bpy,json,pathlib
bpy.ops.wm.open_mainfile(filepath=str(pathlib.Path('HaqiParty/art_source/millennium_room.blend').resolve()))
a=[{'name':o.name,'pos':[round(x,3) for x in o.location],'dim':[round(x,3) for x in o.dimensions],'type':o.type} for o in bpy.context.scene.objects]
pathlib.Path('HaqiParty/tools/room_inventory.json').write_text(json.dumps(a,indent=2))
print('INVENTORY',len(a))
