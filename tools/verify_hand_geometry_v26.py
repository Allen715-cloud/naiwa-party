import json,struct,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1]
def load(path):
    b=path.read_bytes();n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);return j,b[28+n:]
old,ob=load(R/'art_source/v25_hand_backup/naifrog.glb')
new,nb=load(R/'assets/models/naifrog.glb')
def data(j,b,i):
    a=j['accessors'][i]
    size={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}[a['componentType']]*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    if 'bufferView' in a:
        v=j['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0)
        result=bytearray(b''.join(b[off+k*v.get('byteStride',size):off+k*v.get('byteStride',size)+size] for k in range(a['count'])))
    else:result=bytearray(a['count']*size)
    if 'sparse' in a:
        s=a['sparse'];ind=s['indices'];val=s['values'];iv=j['bufferViews'][ind['bufferView']];vv=j['bufferViews'][val['bufferView']]
        fmt={5121:'B',5123:'H',5125:'I'}[ind['componentType']];stride=struct.calcsize(fmt)
        for k in range(s['count']):
            idx=struct.unpack_from('<'+fmt,b,iv.get('byteOffset',0)+ind.get('byteOffset',0)+k*stride)[0]
            off=vv.get('byteOffset',0)+val.get('byteOffset',0)+k*size;result[idx*size:(idx+1)*size]=b[off:off+size]
    return bytes(result)
assert len(old['meshes'])==len(new['meshes'])
checks=0;changed_colors=0
for om,nm in zip(old['meshes'],new['meshes']):
    assert om['name']==nm['name']
    for op,np in zip(om['primitives'],nm['primitives']):
        for attribute,i in op['attributes'].items():
            same=data(old,ob,i)==data(new,nb,np['attributes'][attribute])
            if attribute.startswith('COLOR'):changed_colors+=not same
            else:assert same,(om['name'],attribute);checks+=1
        assert data(old,ob,op['indices'])==data(new,nb,np['indices']);checks+=1
        for ot,nt in zip(op.get('targets',[]),np.get('targets',[])):
            for attr,i in ot.items():assert data(old,ob,i)==data(new,nb,nt[attr]);checks+=1
assert old['nodes']==new['nodes'],'rig transforms or hierarchy changed'
for os,ns in zip(old['skins'],new['skins']):
    assert os['joints']==ns['joints']
    assert data(old,ob,os['inverseBindMatrices'])==data(new,nb,ns['inverseBindMatrices'])
assert changed_colors==1
print('GEOMETRY_UNCHANGED',checks,'attribute/index/morph buffers; rig unchanged; one colour buffer corrected')
(R/'tests/geometry_v26.json').write_text(json.dumps({'unchanged_buffers':checks,'changed_color_buffers':changed_colors,'rig_unchanged':True},indent=2))
