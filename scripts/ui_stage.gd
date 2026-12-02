extends SubViewport
## V48 character stage: one character model in its own small 3D world, drawn into the 2D UI
## through get_texture(). Turntable for the menu / select screens; portrait=true frames the head
## once (UPDATE_ONCE) for the little avatars in player lists.
var pivot:Node3D
var model:Node3D
var camera:Camera3D
var character=""
var portrait=false
var spin=.45
var hop=0.0
var t=0.0
var base_height=2.0
const HEIGHT={"maodie":2.64/1.462,"naifrog":3.04/1.370}
const HEAD={"maodie":.80,"naifrog":.84}
const SPAN={"maodie":.27,"naifrog":.2}

func setup(px:Vector2i,is_portrait:bool=false,id:String="maodie"):
    portrait=is_portrait;size=px;transparent_bg=true;own_world_3d=true;msaa_3d=Viewport.MSAA_4X
    render_target_update_mode=SubViewport.UPDATE_ONCE if portrait else SubViewport.UPDATE_ALWAYS
    var env=WorldEnvironment.new();var e=Environment.new()
    e.background_mode=Environment.BG_CLEAR_COLOR;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("fff1e0");e.ambient_light_energy=.38;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.environment=e;add_child(env)
    var key=DirectionalLight3D.new();key.light_color=Color("fff0dc");key.light_energy=1.0;key.rotation_degrees=Vector3(-32,-28,0);add_child(key)
    var fill=DirectionalLight3D.new();fill.light_color=Color("c9d8ff");fill.light_energy=.45;fill.rotation_degrees=Vector3(-10,55,0);add_child(fill)
    # Rim from behind so the silhouette reads against the dark UI.
    var rim=DirectionalLight3D.new();rim.light_color=Color("ffe2a8");rim.light_energy=1.1;rim.rotation_degrees=Vector3(-20,180,0);add_child(rim)
    pivot=Node3D.new();add_child(pivot)
    camera=Camera3D.new();camera.fov=26 if portrait else 28;camera.current=true;add_child(camera)
    set_character(id)

func set_character(id:String):
    if id not in ["maodie","naifrog"]:id="maodie"
    if id==character:return
    character=id
    if is_instance_valid(model):model.free()
    model=load("res://assets/models/"+id+".glb").instantiate();pivot.add_child(model)
    if id=="naifrog":preload("res://scripts/frog_human.gd").still(model)   # V124: out of the T-pose, arms hanging
    # Skinned mesh AABBs don't follow the skeleton, so frame from the known model heights
    # (player.gd BODY height / scale); feet stand at y=0.
    base_height=HEIGHT[id]
    var h=base_height
    if portrait:
        # Head and shoulders.
        var focus=Vector3(0,h*HEAD[id],0)
        camera.position=focus+Vector3(0,h*.03,h*SPAN[id]/tan(deg_to_rad(camera.fov*.5)))
        camera.look_at(focus)
        pivot.rotation.y=-.3
    else:
        var focus=Vector3(0,h*.5,0)
        camera.position=focus+Vector3(0,h*.1,h*.6/tan(deg_to_rad(camera.fov*.5)))
        camera.look_at(focus)
    if portrait:render_target_update_mode=SubViewport.UPDATE_ONCE

func bounce():hop=1.0

func _process(dt):
    if portrait:return
    t+=dt
    pivot.rotation.y=sin(t*spin)*.55
    hop=maxf(0,hop-dt*2.6)
    var k=sin((1.0-hop)*PI) if hop>0 else 0.0
    pivot.position.y=k*base_height*.12
    pivot.scale=Vector3(1+k*.04,1-k*.05+sin(t*2.2)*.008,1+k*.04)
