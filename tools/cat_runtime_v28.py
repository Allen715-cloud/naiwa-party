from pathlib import Path
R=Path(__file__).resolve().parents[1]
p=R/'scripts/laugh_pose.gd';s=p.read_text(encoding='utf-8')
s=s.replace('var smile_mesh:MeshInstance3D','var smile_mesh:MeshInstance3D\nvar cat_faces=[]\nvar cat_air=0.0\nvar cat_landing=0.0\nvar cat_was_air=false\nvar cat_walk=0.0')
s=s.replace('if n.get_blend_shape_count()>0:smile_mesh=n','if n.get_blend_shape_count()>0:\n            if actor.character_id=="maodie":cat_faces.append(n)\n            else:smile_mesh=n')
start=s.index('    bone_segment("Upper"+side,shoulder,elbow);')
end=s.index('    arm_targets[side]',start)
s=s[:start]+'''    bone_segment("Upper"+side,shoulder,elbow)
    if actor.character_id=="maodie":
        var ub=Basis(Quaternion(upper.basis.y.normalized(),(elbow-shoulder).normalized()))*upper.basis
        var fb=transported_segment("Fore"+side,elbow,wrist,ub,upper.basis)
        var hb=fb*fore.basis.inverse()*hand.basis
        var natural=hb.y.normalized();var desired=finger_dir.normalized()
        var angle=natural.angle_to(desired)
        var direction=natural.slerp(desired,minf(1.0,deg_to_rad(18.0)/maxf(angle,.0001)))
        transported_segment("Hand"+side,wrist,wrist+direction,fb,fore.basis)
    else:
        bone_segment("Fore"+side,elbow,wrist);bone_segment("Hand"+side,wrist,wrist+finger_dir)
'''+s[end:]
insert='''func transported_segment(name:String,origin:Vector3,target:Vector3,parent_pose:Basis,parent_rest:Basis)->Basis:
    var basis=parent_pose*parent_rest.inverse()*rests[name].basis
    basis=Basis(Quaternion(basis.y.normalized(),(target-origin).normalized()))*basis
    skeleton.set_bone_global_pose_override(bones[name],Transform3D(basis,origin),1,true)
    return basis
'''
s=s.replace('func pose(dt):',insert+'func pose(dt):')
s=s.replace('    for n in open_face:n.visible=laugh_blend<.42','''    var expression=laugh_blend
    if actor.character_id=="maodie":
        expression=maxf(laugh_blend*.75,clampf(actor.hiss_time/.15,0,1))
        for n in cat_faces:n.set_blend_shape_value(0,expression)
    for n in open_face:n.visible=expression<.12''')
s=s.replace('for n in laugh_face:n.visible=laugh_blend>=.42','for n in laugh_face:n.visible=expression>=.12')
s=s.replace('    actor.slap_paw.hide();actor.slap_arm.hide()','''    actor.slap_paw.hide();actor.slap_arm.hide()
    if not frog:
        var airborne=not actor.grounded and actor.alive
        if cat_was_air and not airborne:cat_landing=1.0
        cat_was_air=airborne
        cat_air=move_toward(cat_air,1.0 if airborne else 0.0,dt*10)
        cat_landing=move_toward(cat_landing,0.0,dt*5)
        var walking=actor.grounded and Vector2(actor.velocity.x,actor.velocity.z).length()>.7
        cat_walk=move_toward(cat_walk,1.0 if walking else 0.0,dt*8)
        actor.visual.position.y+=.045*cat_walk-.045*cat_landing
        actor.visual.rotation.x-=.065*cat_walk
        actor.visual.scale.y*=1.0-.04*cat_landing
''')
needle='            var laugh_wrist=Vector3('
idx=s.index(needle)
s=s[:idx]+'''            if not frog:
                var stride=sin(actor.step_time*TAU+(0 if side=="L" else PI))
                wrist+=Vector3(0,maxf(0,stride)*.12,stride*(.19 if actor.sprint else .13))*cat_walk*(1-laugh_blend)
                var tucked=hand.origin+Vector3(s*.035,.24,.015 if actor.velocity.y>0 else .09)
                wrist=wrist.lerp(tucked,cat_air*(1-laugh_blend))
                wrist.y-=.025*cat_landing
                pole=Vector3(s*.3,-.6,.12)
'''+s[idx:]
idx=s.index('        if frog:\n            for side in ["L","R"]:')
s=s[:idx]+'''        if not frog:
            for side in ["L","R"]:
                if not bones.has("Leg"+side):continue
                var rest:Transform3D=rests["Leg"+side]
                var stride=sin(actor.step_time*TAU+(PI if side=="L" else 0))
                var angle=stride*.28*cat_walk-.25*cat_air+.13*cat_landing
                var origin=rest.origin+Vector3(0,maxf(0,stride)*.045*cat_walk,0)
                skeleton.set_bone_global_pose_override(bones["Leg"+side],Transform3D(Basis(Vector3.RIGHT,angle)*rest.basis,origin),1,true)
            if bones.has("Tail"):
                var rest:Transform3D=rests["Tail"]
                var angle=sin(actor.step_time*3)*.035+.11*cat_air
                skeleton.set_bone_global_pose_override(bones["Tail"],Transform3D(Basis(Vector3.UP,angle)*rest.basis,rest.origin),1,true)
'''+s[idx:]
s=s.replace('if laughing:actor.feedback.rig.hide();actor.gun.hide()','if laughing:\n        if frog:actor.feedback.rig.hide()\n        actor.gun.hide()')
p.write_text(s,encoding='utf-8')
p=R/'scripts/player.gd';s=p.read_text(encoding='utf-8').replace('hiss_mouth.visible=hiss_time>0','hiss_mouth.visible=false # V28: expression is part of the skinned cat face.')
p.write_text(s,encoding='utf-8')
p=R/'scripts/cat_feedback.gd';s=p.read_text(encoding='utf-8')
s=s.replace('var fur: Node3D','var fur: Node3D\nvar first_fur:Node3D')
s=s.replace('    fur=load("res://assets/models/maodie_bristles.glb").instantiate() if actor.character_id=="maodie" else Node3D.new(); actor.visual.add_child(fur)','''    if actor.character_id=="maodie":
        fur=actor.visual.find_child("BuffFur",true,false)
        first_fur=arms.find_child("BuffFur",true,false)
    if not is_instance_valid(fur):fur=Node3D.new();actor.visual.add_child(fur)
    if is_instance_valid(first_fur):first_fur.hide()''')
s=s.replace('    var punch=sin(t*PI)', '''    if actor.character_id=="maodie" and actor.laugh_left>0:
        wrist=Vector3(.23,-.49+sin(game.elapsed*14)*.015,-.64)
    var punch=sin(t*PI)''')
s=s.replace('    fur.visible=empowered; aura.visible=empowered and (not local or third)','    fur.visible=empowered; aura.visible=empowered and (not local or third)\n    if is_instance_valid(first_fur):first_fur.visible=empowered')
s=s.replace('    fur.scale=Vector3.ONE*(1+sin(actor.step_time*9)*.016)','    # Skinned raised coat follows the same limb bones; no unskinned spikes.')
p.write_text(s,encoding='utf-8')
print('CAT_RUNTIME_V28_UPDATED')
