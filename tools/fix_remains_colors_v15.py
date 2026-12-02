"""Blender join emits a white primary color plus the imported skin as COLOR_1.
Choose the skin only for vertex-colored materials; keep flat colors and UV textures.
"""
from pathlib import Path
import struct,json
R=Path(__file__).resolve().parents[1]
for actor in ['maodie','naifrog']:
    path=R/'assets/models'/f'{actor}_remains.glb';data=path.read_bytes()
    size=struct.unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+size]);tail=data[20+size:]
    for mesh in doc['meshes']:
        for part in mesh['primitives']:
            attrs=part['attributes'];pbr=doc['materials'][part['material']].get('pbrMetallicRoughness',{})
            if 'COLOR_1' in attrs and 'baseColorTexture' not in pbr and pbr.get('baseColorFactor',[1,1,1,1])==[1,1,1,1]:attrs['COLOR_0']=attrs['COLOR_1']
            for key in list(attrs):
                if key.startswith('COLOR_') and key!='COLOR_0':del attrs[key]
    body=json.dumps(doc,separators=(',',':')).encode();body+=b' '*((-len(body))%4)
    path.write_bytes(struct.pack('<III',0x46546c67,2,20+len(body)+len(tail))+struct.pack('<II',len(body),0x4e4f534a)+body+tail)
    print('REMAINS_COLORS',actor)
