extends SceneTree
## Cut the official skinned surfaces at the shoulders. Geometry, normals, UVs
## and materials are copied verbatim; there is no separate primitive hand model.
func _initialize():run.call_deferred()
func own(n,r):
    for c in n.get_children():c.owner=r;own(c,r)
func in_arm(p:Vector3,sk:Skeleton3D,frog:bool)->bool:
    var side="R" if p.x>0 else "L"
    if p.y>(1.38 if frog else .87):return false
    var upper=sk.get_bone_global_rest(sk.find_bone("Upper"+side)).origin
    var fore=sk.get_bone_global_rest(sk.find_bone("Fore"+side)).origin
    var hand=sk.get_bone_global_rest(sk.find_bone("Hand"+side)).origin
    var tip=hand+sk.get_bone_global_rest(sk.find_bone("Hand"+side)).basis.y*.19
    for pair in [[upper,fore,.20 if frog else .16],[fore,hand,.21 if frog else .15],[hand,tip,.18 if frog else .18]]:
        if Geometry3D.get_closest_point_to_segment(p,pair[0],pair[1]).distance_to(p)<pair[2]:return true
    return false

func close_cuts(a:Array):
    # Close extraction boundaries, welding UV seam vertices only for edge lookup.
    # This adds caps; none of the official outside-surface vertices are remade.
    var canonical={};var ids=[]
    for v in a[0]:
        var key=Vector3i(round(v.x*100000),round(v.y*100000),round(v.z*100000))
        if not canonical.has(key):canonical[key]=canonical.size()
        ids.append(canonical[key])
    var edges={};var indices=a[Mesh.ARRAY_INDEX]
    for i in range(0,indices.size(),3):
        for j in 3:
            var x=indices[i+j];var y=indices[i+(j+1)%3];var key=Vector2i(mini(ids[x],ids[y]),maxi(ids[x],ids[y]))
            if edges.has(key):edges[key]=null
            else:edges[key]=Vector2i(x,y)
    var outgoing={}
    for e in edges.values():
        if e!=null:outgoing[ids[e.x]]=e
    var original_size=a[0].size()
    while not outgoing.is_empty():
        var loop=[];var key=outgoing.keys()[0]
        while outgoing.has(key):
            var edge=outgoing[key];outgoing.erase(key);loop.append(edge);key=ids[edge.y]
        if loop.size()<3:continue
        var center=a[0].size()
        for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
            if a[slot]==null:continue
            var value=a[slot][loop[0].x]*0.0
            for edge in loop:value+=a[slot][edge.x]/float(loop.size())
            if slot==Mesh.ARRAY_NORMAL:value=value.normalized()
            a[slot].append(value)
        if a[Mesh.ARRAY_TANGENT]!=null:
            for k in 4:a[Mesh.ARRAY_TANGENT].append(a[Mesh.ARRAY_TANGENT][loop[0].x*4+k])
        var stride=a[Mesh.ARRAY_BONES].size()/original_size if center==original_size else a[Mesh.ARRAY_BONES].size()/center
        for slot in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
            for k in stride:a[slot].append(a[slot][loop[0].x*stride+k])
        for edge in loop:a[Mesh.ARRAY_INDEX].append_array(PackedInt32Array([edge.y,edge.x,center]))
func run():
    for actor in ["naifrog"]:
        var source=load("res://assets/models/"+actor+".glb").instantiate();root.add_child(source)
        var output=Node3D.new();output.name="OfficialViewArms";root.add_child(output)
        var original=source.find_children("*","Skeleton3D",true,false)[0]
        var skeleton=Skeleton3D.new();skeleton.name="Skeleton3D";output.add_child(skeleton)
        for i in original.get_bone_count():
            skeleton.add_bone(original.get_bone_name(i));skeleton.set_bone_parent(i,original.get_bone_parent(i));skeleton.set_bone_rest(i,original.get_bone_rest(i))
        var count=0
        for m in source.find_children("*","MeshInstance3D",true,false):
            if not m.skin:continue
            var mesh=ArrayMesh.new()
            for s in m.mesh.get_surface_count():
                var a=m.mesh.surface_get_arrays(s)
                if a[Mesh.ARRAY_BONES]==null:continue
                var influence=a[Mesh.ARRAY_BONES].size()/a[0].size();var keep={}
                for v in a[0].size():
                    var w=0.0
                    for k in influence:
                        var index=v*influence+k;var name=str(m.skin.get_bind_name(a[Mesh.ARRAY_BONES][index]))
                        if name.begins_with("Upper") or name.begins_with("Fore") or name.begins_with("Hand"):w+=a[Mesh.ARRAY_WEIGHTS][index]
                    # Include the soft inner-elbow blend, cutting only above the
                    # visible upper arm instead of punching holes through it.
                    if w>.008 and in_arm(a[0][v],original,actor=="naifrog"):keep[v]=true
                var indices=PackedInt32Array();var selected={}
                var old=a[Mesh.ARRAY_INDEX]
                if old==null or old.is_empty():old=PackedInt32Array(range(a[0].size()))
                for face in range(0,old.size(),3):
                    if keep.has(old[face]) and keep.has(old[face+1]) and keep.has(old[face+2]):
                        for k in 3:
                            var v=old[face+k]
                            if not selected.has(v):selected[v]=selected.size()
                            indices.append(selected[v])
                if indices.is_empty():continue
                var b=[];b.resize(Mesh.ARRAY_MAX)
                for slot in Mesh.ARRAY_INDEX:
                    if a[slot]==null or a[slot].is_empty():continue
                    b[slot]=a[slot].slice(0,0)
                    var stride=a[slot].size()/a[0].size()
                    for v in selected:
                        for k in stride:b[slot].append(a[slot][v*stride+k])
                # Keep the removed torso from pulling on the cut shoulder edge.
                for v in selected.size():
                    var total=0.0
                    for k in influence:
                        var index=v*influence+k;var name=str(m.skin.get_bind_name(b[Mesh.ARRAY_BONES][index]))
                        if not (name.begins_with("Upper") or name.begins_with("Fore") or name.begins_with("Hand")):b[Mesh.ARRAY_WEIGHTS][index]=0.0
                        total+=b[Mesh.ARRAY_WEIGHTS][index]
                    for k in influence:b[Mesh.ARRAY_WEIGHTS][v*influence+k]/=total
                b[Mesh.ARRAY_INDEX]=indices
                if str(m.name)!="FineFur":close_cuts(b)
                mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,b)
                mesh.surface_set_material(mesh.get_surface_count()-1,m.get_active_material(s));count+=indices.size()/3
            if mesh.get_surface_count()==0:continue
            var arm=MeshInstance3D.new();arm.name=m.name;arm.mesh=mesh;arm.skin=m.skin;arm.skeleton=NodePath("..");arm.transform=m.transform
            arm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;skeleton.add_child(arm)
            arm.set_meta("official_source_mesh",str(m.name));arm.extra_cull_margin=3.0
        output.set_meta("official_source","res://assets/models/"+actor+".glb");output.set_meta("triangle_count",count)
        own(output,output);var pack=PackedScene.new();assert(pack.pack(output)==OK)
        assert(ResourceSaver.save(pack,"res://assets/models/"+actor+"_viewarms_v25.scn")==OK)
        print("OFFICIAL_ARMS ",actor," ",count," triangles");output.free();source.free()
    quit()
