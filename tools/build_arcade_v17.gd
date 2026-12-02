extends "res://tools/build_venues_v14.gd"
func own(n,o):
    for c in n.get_children():
        c.owner=o
        if not c.scene_file_path.is_empty():continue
        own(c,o)
func own_map(n,o):own(n,o)
func glow(color,energy=.65):
    var m=StandardMaterial3D.new();m.albedo_color=Color(color);m.emission_enabled=true;m.emission=Color(color);m.emission_energy_multiplier=energy;m.roughness=.3;return m
func collider(parent,pos,size):
    var body=StaticBody3D.new();parent.add_child(body);body.position=pos
    var cs=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=size;cs.shape=shape;body.add_child(cs);return body
func display(parent,pos,size):
    var mesh=box(parent,"AnimatedDisplay",pos,size,mats.dark,false)
    var shader=Shader.new();shader.code="""shader_type spatial;
void fragment(){
 vec2 uv=UV;vec2 cell=fract(uv*vec2(9.,7.));vec2 row=floor(uv*vec2(9.,7.));
 float alien=step(abs(cell.x-.5),.32)*step(abs(cell.y-.5),.24)*step(2.,row.y)*step(row.y,5.);
 float eye=step(abs(cell.x-.32),.07)+step(abs(cell.x-.68),.07);alien*=1.-clamp(eye*step(abs(cell.y-.52),.09),0.,1.);
 float ship=step(abs(uv.x-(.5+.3*sin(TIME*.4))),.05)*step(abs(uv.y-.10),.022);
 float laser=step(abs(uv.x-(.5+.3*sin(TIME*.4))),.003)*step(abs(uv.y-fract(TIME*.35)),.028);
 vec3 c=vec3(.009,.018,.03)+alien*mix(vec3(.18,.43,.26),vec3(.45,.21,.13),row.y/7.)+ship*vec3(.3,.65,.7)+laser*vec3(.8,.55,.25);
 c*=.92+.08*sin(uv.y*850.);ALBEDO=c;EMISSION=c*.85;ROUGHNESS=.16;
}
""";var m=ShaderMaterial.new();m.shader=shader;mesh.material_override=m
func control(n,kind,pos):
    n.set_meta("arcade_kind",kind)
    var button=marker(n,"Control",pos);box(n,"ServiceControl",pos+Vector3(0,-.35,-.10),Vector3(.85,.7,.55),mats.metal)
    sphere(n,"StatusLamp",pos+Vector3(0,.06,.18),Vector3(.13,.08,.13),mats.cyan)
    text_sign(n,"启动",pos+Vector3(0,.34,.11),24)
    return button
func model(kind):
    var n=node(kind);var visual=load("res://assets/models/"+kind+"_v17.glb").instantiate();n.add_child(visual);return n
func build_modules():
    var n=model("arcade_cabinet")
    collider(n,Vector3(0,2.5,0),Vector3(5,5,4.8));collider(n,Vector3(0,7,-.5),Vector3(5,4.8,3.3))
    box(n,"RearServicePanel",Vector3(0,5.3,-2.12),Vector3(3.6,3.9,.05),mats.metal,false)
    for row in 12:box(n,"CoolingVent",Vector3(0,5+row*.16,-2.157),Vector3(2.7,.065,.02),mats.dark,false)
    for x in [-1.6,1.6]:
        for y in [3.5,7.1]:sphere(n,"PanelScrew",Vector3(x,y,-2.16),Vector3(.045,.045,.025),mats.cream)
    box(n,"ServicePlate",Vector3(0,4.2,-2.16),Vector3(.65,.36,.015),mats.cream,false)
    display(n,Vector3(0,7,.23),Vector3(4.25,2.9,.015));text_sign(n,"宇 宙 激 战",Vector3(0,9.25,1.91),55)
    save_module("arcade_cabinet_v17",n)
    n=model("claw_machine");collider(n,Vector3(0,1.6,0),Vector3(5.8,3.2,5.8))
    for x in [-2.85,2.85]:collider(n,Vector3(x,5.7,0),Vector3(.15,5,5.8))
    collider(n,Vector3(0,5.7,-2.85),Vector3(5.8,5,.15));collider(n,Vector3(0,8.8,0),Vector3(6.1,.65,6.1))
    control(n,"claw",Vector3(2.4,.95,3.4));marker(n,"Emitter",Vector3(0,1.1,3.85));text_sign(n,"巨 型 扭 蛋",Vector3(0,8.8,3.10),58)
    save_module("claw_machine_v17",n)
    n=model("air_hockey");collider(n,Vector3(0,3.3,0),Vector3(10.5,.48,5.6))
    for x in [-4,4]:
        for z in [-1.8,1.8]:collider(n,Vector3(x,1.65,z),Vector3(.6,3.3,.6))
    for z in [-2.6,2.6]:collider(n,Vector3(0,3.65,z),Vector3(10.6,.3,.20))
    control(n,"hockey",Vector3(5.65,.95,1.6));marker(n,"Emitter",Vector3(-4.45,3.72,0));text_sign(n,"极 速 对 决",Vector3(0,2.9,2.84),45)
    save_module("air_hockey_v17",n)
    n=model("dance_machine");collider(n,Vector3(0,.44,1.8),Vector3(8,.88,6));collider(n,Vector3(0,4,-2.2),Vector3(7,8,2))
    control(n,"dance",Vector3(4.6,.95,3.4));display(n,Vector3(0,6,-.995),Vector3(4.35,3,.015));text_sign(n,"节 奏 风 暴",Vector3(0,8.25,-.81),58)
    for x in [-2.,2.]:
        var tile=box(n,"PulseTile",Vector3(x,.905,1.8),Vector3(3.4,.03,4.8),mats.cyan,false);tile.set_meta("dance_tile",true)
    save_module("dance_machine_v17",n)
    n=model("prize_rack");collider(n,Vector3(0,4,0),Vector3(4.55,8,1.8));save_module("prize_rack_v17",n)
func arcade():
    room=node("Arcade");root.add_child(room)
    for section in ["Architecture","Furniture","Dressing","Lighting","Gameplay"]:room.add_child(node(section))
    var a=room.get_node("Architecture");var d=room.get_node("Dressing");var g=room.get_node("Gameplay")
    box(a,"VinylFloor",Vector3(0,-.2,0),Vector3(40,.4,52),mats.floor)
    for x in [-20,20]:box(a,"SideWall",Vector3(x,8,0),Vector3(.35,16,52),mats.dark)
    for z in [-26,26]:box(a,"EndWall",Vector3(0,8,z),Vector3(40,16,.35),mats.dark)
    box(a,"AcousticCeiling",Vector3(0,16,0),Vector3(40,.3,52),mats.dark,false)
    for x in [-19.65,19.65]:
        for y in [1.0,11.5]:box(d,"WallLightRibbon",Vector3(x,y,0),Vector3(.08,.06,51),mats.cyan,false)
    for z in [-22,-10,2,14,24]:
        box(d,"CeilingServiceRail",Vector3(0,15.6,z),Vector3(39,.25,.3),mats.metal,false)
        box(d,"WarmStripLight",Vector3(0,15.4,z),Vector3(28,.08,.15),mats.warm,false)
    for z in [-16,-8,0,8,16]:
        place("arcade_cabinet_v17","WallArcade",Vector3(-16.8,0,z),PI/2)
    for z in [-17,-6,5]:place("claw_machine_v17","PrizeMachine",Vector3(15.8,0,z),-PI/2)
    place("arcade_cabinet_v17","IslandArcade",Vector3(3.4,0,-16),0)
    place("arcade_cabinet_v17","IslandArcade",Vector3(3.4,0,-11),PI)
    place("air_hockey_v17","HockeyNorth",Vector3(-5.8,0,-7))
    place("air_hockey_v17","HockeySouth",Vector3(7,0,13))
    place("dance_machine_v17","DanceArena",Vector3(-3.0,0,8),PI)
    for x in [-14,-7,9,15]:place("prize_rack_v17","RedemptionDisplay",Vector3(x,0,-24.8))
    text_sign(d,"电 玩 城",Vector3(0,12,-25.7),145)
    text_sign(d,"礼品兑换",Vector3(-13,10,-25.7),54)
    # Everyday token boxes and stools double as short cat-scale access routes.
    for data in [[Vector3(-11.9,0,-3.3),-1.0],[Vector3(13.1,0,16.7),1.0]]:
        var start:Vector3=data[0];var side:float=data[1];var points=[start+Vector3(side*1.5,0,1.2)]
        for i in 3:
            var pos=start+Vector3(-side*i*1.15,0,(-.5 if i==2 else -i*.55));var height=.9*(i+1)
            var prop=node("StackedTokenCases");room.get_node("Furniture").add_child(prop);prop.position=pos
            for j in i+1:
                box(prop,"ServiceCase",Vector3(0,.45+j*.9,0),Vector3(1.5,.9,1.3),mats.metal)
                box(prop,"CaseEdge",Vector3(0,.82+j*.9,0),Vector3(1.53,.07,1.33),mats.cream,false)
                box(prop,"CarryHandle",Vector3(0,.48+j*.9,.66),Vector3(.4,.08,.04),mats.dark,false)
            points.append(pos+Vector3.UP*height)
        points.append(Vector3(-8.5,3.54,-6.8) if side<0 else Vector3(10.7,3.54,13))
        delivery_route("Hockey"+str(side),points)
    # A separate compact route leads to the dance platform and control-side speaker ledge.
    box(a,"TokenCrate",Vector3(-9,.45,10),Vector3(1.7,.9,1.6),mats.wood)
    box(a,"ServiceSeat",Vector3(-7.4,.9,11),Vector3(1.5,1.8,1.5),mats.metal)
    for z in [-20,1,19]:
        for side in [-1,1]:
            cylinder(d,"SafetyBollard",Vector3(side*10,.65,z),.14,1.3,mats.metal)
            ring(d,"ReflectiveBand",Vector3(side*10,1.05,z),.15,.015,mats.warm)
    marker(g,"RedlightStart",Vector3(0,.08,22))
    for i in 12:marker(g,"BombSpawn"+str(i),Vector3(-8.5 if i%2==0 else 8.7,.08,20-int(i/2)*7.5))
    for t in 2:
        for i in 6:marker(g,"Team%dSpawn%d"%[t,i],Vector3((i-2.5)*1.2,.08,22 if t==0 else -21.5))
    for i in 8:marker(g,"PackageSpawn"+str(i),Vector3(-10.5 if i%2==0 else 9.5,.08,-18+int(i/2)*11.5))
    # Resolve ground spawn overlaps against the final arrangement, preserving guardian space.
    var bounds=[AABB(Vector3(-2.5,0,-24.2),Vector3(5,1.7,2.4))]
    for c in room.find_children("*","CollisionShape3D",true,false):bounds.append(c.global_transform*c.shape.get_debug_mesh().get_aabb())
    var occupied=[]
    for m in g.get_children():
        if not (str(m.name).begins_with("BombSpawn") or str(m.name).begins_with("Team") or str(m.name).begins_with("PackageSpawn")):continue
        var origin=m.position;var found=false
        for r in range(8):
            for dx in range(-r,r+1):
                for dz in range(-r,r+1):
                    var p=origin+Vector3(dx,0,dz)
                    var body=AABB(p+Vector3(-.43,.10,-.43),Vector3(.86,1.6,.86));var clear=absf(p.x)<19 and absf(p.z)<24
                    for b in bounds:
                        if body.intersects(b):clear=false;break
                    for other in occupied:
                        if p.distance_to(other)<1.2:clear=false;break
                    if clear:m.position=p;occupied.append(p);found=true;break
                if found:break
            if found:break
        assert(found,"Arcade spawn blocked")
    var lighting_source=load("res://scenes/maps/night_cafe.tscn").instantiate()
    var env=WorldEnvironment.new();env.name="Environment";env.environment=lighting_source.find_child("Environment",true,false).environment.duplicate();lighting_source.free()
    env.environment.ambient_light_energy=.22;env.environment.ambient_light_color=Color("92a6bc");env.environment.fog_density=.001;env.environment.tonemap_exposure=1.12;room.get_node("Lighting").add_child(env)
    for x in [-12,0,12]:
        for z in [-18,0,18]:
            var lamp=OmniLight3D.new();lamp.name="CeilingLight"+str(x)+str(z);lamp.position=Vector3(x,12,z);lamp.light_color=Color("dfddca");lamp.light_energy=3.3;lamp.omni_range=22;lamp.light_size=.35;lamp.set_meta("quality_shadow",x==0);room.get_node("Lighting").add_child(lamp)
    for x in [-12,12]:
        for z in [-10,8]:
            var light=OmniLight3D.new();light.position=Vector3(x,5,z);light.light_color=Color("65cad5") if x<0 else Color("ea7c97");light.omni_range=9;light.light_energy=1.9;room.get_node("Lighting").add_child(light)
    own_map(room,room);var packed=PackedScene.new();packed.pack(room);ResourceSaver.save(packed,"res://scenes/maps/arcade.tscn");room.free()
func run():
    for key in ["yellow","cream","green","dark","metal","orange","black","red","aqua","white"]:mats[key]=load("res://assets/materials/venue_"+key+".tres")
    mats.wood=load("res://assets/materials/walnut.tres");mats.cyan=glow("64c5cb");mats.warm=glow("ead9b5",.9)
    mats.floor=load("res://assets/materials/tile.tres").duplicate();mats.floor.albedo_color=Color("555967");mats.floor.roughness=.55
    build_modules();arcade();print("ARCADE_V17_OK");quit()
