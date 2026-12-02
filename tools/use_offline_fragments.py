from pathlib import Path
p=Path(__file__).resolve().parents[1]/'scripts/vfx.gd'
s=p.read_text(encoding='utf-8')
start=s.index('    var meshes=p.visual.find_children')
end=s.index('    var color=Color(1,.42,.07)',start)
s=s[:start]+'''    # Pre-fractured textured triangles, built offline in Blender, avoid death-frame stalls.
    var fragments=load("res://assets/models/maodie_fragments.glb").instantiate()
    add_child(fragments); fragments.global_transform=p.visual.global_transform
    var parts=fragments.find_children("*","MeshInstance3D",true,false)
    for n in parts:
        n.reparent(self,true)
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var dir=(n.position-source).normalized()+Vector3(rng.randf_range(-.45,.45),rng.randf_range(.4,1),rng.randf_range(-.45,.45))
        var velocity=dir.normalized()*rng.randf_range(3,7 if kind=="bomb" else 5)
        particles.append({"node":n,"v":velocity,"spin":Vector3(rng.randf_range(-7,7),rng.randf_range(-7,7),rng.randf_range(-7,7)),"life":3.8,"max":3.8,"bounce":.28})
    fragments.queue_free()
'''+s[end:]
p.write_text(s,encoding='utf-8')
