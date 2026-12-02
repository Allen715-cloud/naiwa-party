extends SceneTree
func _initialize():run.call_deferred()
func run():
    if "--source" not in OS.get_cmdline_user_args():assert(ProjectSettings.load_resource_pack("<WORKSPACE_DIR>/咪哈游_Play/咪哈游.pck",true))
    var body=load("res://assets/models/maodie.glb").instantiate()
    var first=load("res://assets/models/maodie_right_viewarm_v26.scn").instantiate()
    root.add_child(body);root.add_child(first)
    var checked=0;var triangles=0
    for node in first.find_children("*","MeshInstance3D",true,false):
        var original=body.find_child(str(node.name),true,false)
        assert(original!=null)
        for s in node.mesh.get_surface_count():
            var a=node.mesh.surface_get_arrays(s);var found=false
            for t in original.mesh.get_surface_count():
                var b=original.mesh.surface_get_arrays(t)
                if a[Mesh.ARRAY_VERTEX]!=b[Mesh.ARRAY_VERTEX]:continue
                assert(a[Mesh.ARRAY_BONES]==b[Mesh.ARRAY_BONES])
                for channel in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_WEIGHTS]:
                    assert(a[channel].size()==b[channel].size())
                    var max_error=0.0
                    for i in a[channel].size():
                        var error=absf(a[channel][i]-b[channel][i]) if channel==Mesh.ARRAY_WEIGHTS else a[channel][i].distance_to(b[channel][i])
                        max_error=maxf(max_error,error)
                    # Repacking uses Godot's octahedral normal / half UV
                    # encoders again. Allow encoding precision, not edits.
                    print("ARM_ENCODING_ERROR ",channel," ",max_error)
                    assert(max_error<.001,"First/third geometry differs")
                var am=node.get_active_material(s);var bm=original.get_active_material(t)
                assert(am.albedo_texture==bm.albedo_texture and is_equal_approx(am.roughness,bm.roughness),"Fur materials differ")
                found=true;checked+=1
            assert(found,"First-person surface is not an exact subset")
            var stride=a[Mesh.ARRAY_BONES].size()/a[0].size()
            for v in a[Mesh.ARRAY_INDEX]:
                assert(a[0][v].x>0)
                var arm=0.0
                for k in stride:
                    var i=v*stride+k
                    if node.skin.get_bind_name(a[Mesh.ARRAY_BONES][i]) in ["UpperR","ForeR","HandR"]:arm+=a[Mesh.ARRAY_WEIGHTS][i]
                assert(arm>.999,"Non-arm geometry in first person")
            triangles+=a[Mesh.ARRAY_INDEX].size()/3
    assert(checked>=3 and triangles>3000)
    print("CAT_V28_EXACT_ARM_CONTRACT_OK surfaces=",checked," triangles=",triangles)
    body.free();first.free();quit()
