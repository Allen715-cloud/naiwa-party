extends SceneTree
func _initialize():run.call_deferred()
func sample(rig,visual):
    rig.skeleton.force_update_all_bone_transforms()
    var ratios=[];var angles={}
    for node in visual.find_children("*","MeshInstance3D",true,false):
        if not node.skin:continue
        var basis_cache=[]
        for bind in node.skin.get_bind_count():
            var bone=rig.skeleton.find_bone(node.skin.get_bind_name(bind))
            basis_cache.append((rig.skeleton.get_bone_global_pose(bone)*node.skin.get_bind_pose(bind)).basis)
        for s in node.mesh.get_surface_count():
            var a=node.mesh.surface_get_arrays(s)
            if a[Mesh.ARRAY_BONES]==null:continue
            var stride=a[Mesh.ARRAY_BONES].size()/a[0].size()
            for v in a[0].size():
                var fw=0.;var hw=0.;var combined=Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
                for k in stride:
                    var ix=v*stride+k;var bind=a[Mesh.ARRAY_BONES][ix];var weight=a[Mesh.ARRAY_WEIGHTS][ix];var name=node.skin.get_bind_name(bind)
                    if name=="ForeR":fw+=weight
                    if name=="HandR":hw+=weight
                    var contribution=basis_cache[bind]
                    combined.x+=contribution.x*weight;combined.y+=contribution.y*weight;combined.z+=contribution.z*weight
                if fw>.15 and hw>.15:ratios.append(combined.determinant())
    ratios.sort()
    var sum=0.
    for v in ratios:sum+=v
    return {"min_volume_ratio":ratios[0],"mean_volume_ratio":sum/ratios.size(),"samples":ratios.size()}
func run():
    var cat="--cat-audit" in OS.get_cmdline_user_args()
    if cat and "--source" not in OS.get_cmdline_user_args():assert(ProjectSettings.load_resource_pack("<WORKSPACE_DIR>/咪哈游_Play/咪哈游.pck",true))
    var game=load("res://main.tscn").instantiate();root.add_child(game);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.world.hide();game.ui.hide()
    var p=game.Player.new();p.pid=1;p.character_id="maodie" if cat else "naifrog";game.players[1]=p;game.add_child(p);p.grounded=true
    var report={}
    for t in [-1.,.04,.10,.14,.20,.27,.34]:
        p.attack_left=.38-t if t>=0 else 0;p.animate(0,true,false,3,false,0)
        report[str(t)]={"first":sample(p.feedback,p.feedback.rig),"third":sample(p.laugh_pose,p.visual)}
    var tag="after" if "--after" in OS.get_cmdline_user_args() else "before"
    if cat:tag="cat_fixed"
    FileAccess.open("res://tests/wrist_"+tag+"_v28.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("WRIST_VOLUME ",tag," ",report);game.free();await create_timer(.2).timeout;quit()
