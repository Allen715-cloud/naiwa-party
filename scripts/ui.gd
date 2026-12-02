extends CanvasLayer
## V48 UI: chunky "toy sticker" style to match the bright, rounded game art.
## Heavy Noto Sans SC with ink outlines, ink-purple cards, yellow toy buttons with a pressed lip,
## real map shots behind every screen and live 3D characters in the menu and character select.
const Rules = preload("res://scripts/rules.gd")
const Stage = preload("res://scripts/ui_stage.gd")
const BACKDROP = preload("res://assets/shaders/ui_backdrop.gdshader")
const INK = Color("1d1631")
const PANEL = Color(.11,.085,.2,.88)
const CREAM = Color("fff7e8")
const GOLD = Color("ffd23f")
const GOLD_DARK = Color("d8981a")
const PINK = Color("ff5d8f")
const BLUE = Color("3fb6ff")
const MINT = Color("45d49a")
const ORANGE = Color("ff9a3c")
const PURPLE = Color("a77bff")
const RED = Color("ff5f5f")
const MUTED = Color("bdb5d8")
const MODE_COLORS = [Color("ff6b6b"),Color("ff9a3c"),Color("3fb6ff"),Color("a77bff"),Color("2ec4d6"),Color("45d49a"),Color("8fe3ff"),Color("c9f0ff"),Color("7fb2ff"),Color("8a6cff"),Color("ffc24a")]
const AVATAR_COLORS = [Color("ff5d8f"),Color("3fb6ff"),Color("45d49a"),Color("ff9a3c"),Color("a77bff"),Color("2ec4d6")]
const CHARACTERS = {
    "maodie":{"name":"耄 耋","short":"耄耋","tag":"暴躁小橘猫  ·  身高 66 厘米","skills":[
        ["被动","哈气","贴身时有 15% 的机会把对方哈开。"],
        ["E","手纸","只在一张地图里出现。捡到后 20 秒内哈气必中、不会被推开，被淘汰还有机会复活。"]]},
    "naifrog":{"name":"奶 蛙","short":"奶蛙","tag":"爱笑的大青蛙  ·  身高 76 厘米","skills":[
        ["Q","捧腹大笑","大笑最长 12 秒。笑声会传染，离得越近越容易被传染，被传染的人笑 2.5 秒、动不了。"],
        ["注意","会被打断","自己移动或跳跃会打断大笑。"]]}
}
var game
var root: Control
var menu: Control
var lobby: Control
var select: Control
var cover: Control
var results: Control
var hud: Control
var pause_menu: Control
var settings_layer: Control
var scores: Control
var training_layer: Control  # V74 训练营: pick a character and a shared map (cover pictures only, never names)
var training_picks=[]
var pause_note: Label
var pause_leave: Button
var font_body: FontVariation
var font_bold: FontVariation
var font_black: FontVariation
var portraits = {}
var portrait_stages = {}
var settings: ConfigFile
var skill_overlay
var skill_notice: Label
var toast_label: Label
# menu
var name_input: LineEdit
var ip_input: LineEdit
var bots_input: SpinBox
var bots_value: Label
var menu_error: Label
var host_card: Control
var join_card: Control
var menu_stage
var menu_char_name: Label
# lobby
var lobby_info: Label
var lobby_slots = []
var start_button: Button
var lobby_wait: Label
# select
var select_stage
var select_pick = "maodie"
var select_timer: Label
var select_hint: Label
var select_bar: Panel
var select_rows = []
var select_name: Label
var select_tag: Label
var select_skills = []
var select_cards = {}
var lock_button: Button
var select_count: Label
# loading
var cover_backdrop: TextureRect
var cover_round: Label
var cover_mult: Label
var cover_title: Label
var cover_kicker: Label
var cover_bar: Panel
var cover_bar_fill: Panel
var cover_accent: Panel
var cover_briefs = []
var cover_keys: HBoxContainer
var cover_count: Label
var cover_count_sub: Label
# hud
var mode_label: Label
var mode_stripe: Panel
var round_label: Label
var time_label: Label
var time_panel: Panel
var status_label: Label
var feed_box: VBoxContainer
var feed_rows = []
var bottom_label: Label
var score_label: Label
var team_chip: Label
var hud_avatar: TextureRect
var bomb_label: Label
var ice_count: Label  # V55 除除冰 start countdown
# V89 mode 9: health on the left, a red edge when hit, a white-out when the C4 goes off.
var hp_panel: Panel
var hp_value: Label
var hp_fill: Panel
var dark_red: ColorRect
var scope: ColorRect
var dark_flash: ColorRect
var dark_hurt=0.0
var dark_white=0.0
var crosshair: Label
# V108 车车爆: boost / durability bars and the repair progress
var rally_panel: Panel
var rally_bars=[]
var rally_dur: Label
var rally_repair: Panel
var rally_repair_text: Label
var rally_repair_fill: Panel
var seat_card: Panel
var seat_tiles=[]
var rally_last_cp:=0
var rally_cp_at:=-10.0
# results / scores
var results_backdrop: TextureRect
var result_kicker: Label
var result_title: Label
var result_sub: Label
var result_rows = []
var result_next: Label
var scoreboard_rows = []
var round_start_scores = {}

func _ready():
    game=get_parent()
    root=Control.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(root)
    var Fonts=preload("res://scripts/ui_fonts.gd")
    font_body=Fonts.weight(500); font_bold=Fonts.weight(750); font_black=Fonts.weight(900)
    root.theme=make_theme()
    settings=ConfigFile.new()
    # V49: the game was renamed (咪哈游 → 奶蛙派对), which moves user://; fall back to the older settings folders.
    if settings.load("user://settings.cfg")!=OK:
        for old in ["咪哈游","哈气大乱斗 · 小白客厅"]:
            if settings.load(OS.get_user_data_dir().get_base_dir().path_join(old+"/settings.cfg"))==OK:break
    game.selected_character=str(settings.get_value("player","character","maodie"))
    game.step_volume=float(settings.get_value("audio","steps_v5",.8))
    game.hiss_volume=float(settings.get_value("audio","hiss_v5",.9))
    game.mouse_sensitivity=clampf(float(settings.get_value("controls","sensitivity",1.0)),.3,2.0)
    game.view_fov=clampf(float(settings.get_value("display","fov",82)),65,100)
    game.apply_graphics(int(settings.get_value("display","quality",1)))
    # V72: window mode and the last view are only applied to a normal launch (test scripts run their own SceneTree).
    if get_tree().get_script()==null:
        game.apply_window_mode(int(settings.get_value("display","window",0)))
        game.third_person=bool(settings.get_value("display","third_person",false))
    for id in ["maodie","naifrog"]:
        var s=Stage.new(); root.add_child(s); s.setup(Vector2i(256,256),true,id)
        portrait_stages[id]=s; portraits[id]=s.get_texture()
    build_menu(); build_training(); build_lobby(); build_select(); build_cover(); build_hud(); build_results(); build_pause(); build_scores(); build_settings()
    toast_label=label(root,"",Vector2(320,760),Vector2(800,45),24,GOLD,"black",8); toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    skill_overlay=preload("res://scripts/skill_overlay.gd").new(); skill_overlay.game=game; root.add_child(skill_overlay)
    skill_notice=label(skill_overlay,"",Vector2(560,475),Vector2(320,40),22,GOLD,"black",6); skill_notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    show_phase("menu")

# ---------------------------------------------------------------- style kit
func font(kind:String)->Font:
    return font_black if kind=="black" else (font_body if kind=="body" else font_bold)
func box(bg:Color,radius:int=18,border:Color=Color.TRANSPARENT,width:int=0,lip:int=0,shadow:int=0)->StyleBoxFlat:
    var s=StyleBoxFlat.new(); s.bg_color=bg; s.set_corner_radius_all(radius); s.corner_detail=10; s.anti_aliasing=true
    s.border_color=border; s.set_border_width_all(width)
    if lip>0:s.border_width_bottom=lip
    if shadow>0:s.shadow_color=Color(0,0,0,.30); s.shadow_size=shadow; s.shadow_offset=Vector2(0,shadow*.45)
    s.content_margin_left=18; s.content_margin_right=18; s.content_margin_top=8; s.content_margin_bottom=8+lip
    return s
# Kept for older test scripts: a plain rounded box.
func style(color:Color,radius:int=16,border:Color=Color.TRANSPARENT)->StyleBoxFlat:return box(color,radius,border,1 if border.a>0 else 0)
func toy_styles(c:Control,bg:Color,lip_color:Color,fg:Color,radius:int=16,lip:int=6,type:String="Button"):
    var n=box(bg,radius,lip_color,0,lip,6); var h=box(bg.lightened(.13),radius,lip_color,0,lip,6)
    # Pressed: the face drops onto its lip.
    var p=box(bg.darkened(.05),radius,lip_color,0,2,3); p.expand_margin_top=-(lip-2); p.content_margin_top=8+(lip-2); p.content_margin_bottom=10
    var d=box(bg.darkened(.35).lerp(Color("4a4560"),.5),radius,lip_color.darkened(.4),0,lip,0)
    c.add_theme_stylebox_override("normal",n); c.add_theme_stylebox_override("hover",h); c.add_theme_stylebox_override("pressed",p)
    c.add_theme_stylebox_override("hover_pressed",p); c.add_theme_stylebox_override("disabled",d); c.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    for k in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:c.add_theme_color_override(k,fg)
    c.add_theme_color_override("font_disabled_color",fg.lerp(MUTED,.6))
func make_theme()->Theme:
    var t=Theme.new(); t.default_font=font_body; t.default_font_size=20
    t.set_color("font_color","Label",CREAM)
    t.set_font("font","Button",font_black); t.set_font_size("font_size","Button",22)
    t.set_font("font","LineEdit",font_bold)
    t.set_stylebox("normal","LineEdit",box(Color("fffaf0"),14,INK,3))
    t.set_stylebox("focus","LineEdit",box(Color(0,0,0,0),14,GOLD,4))
    t.set_color("font_color","LineEdit",INK); t.set_color("caret_color","LineEdit",INK)
    t.set_color("font_placeholder_color","LineEdit",Color(INK,.45)); t.set_color("selection_color","LineEdit",Color(GOLD,.6))
    t.set_stylebox("slider","HSlider",box(Color(1,1,1,.14),6))
    var area=box(GOLD,6); var lit=box(GOLD.lightened(.2),6)
    for s in [t.get_stylebox("slider","HSlider"),area,lit]:s.content_margin_top=5; s.content_margin_bottom=5
    t.set_stylebox("grabber_area","HSlider",area); t.set_stylebox("grabber_area_highlight","HSlider",lit)
    t.set_icon("grabber","HSlider",knob(GOLD)); t.set_icon("grabber_highlight","HSlider",knob(GOLD.lightened(.25)))
    var b=Button.new(); toy_styles(b,Color("3b3060"),Color("221a3e"),CREAM)
    for k in ["normal","hover","pressed","hover_pressed","disabled","focus"]:t.set_stylebox(k,"Button",b.get_theme_stylebox(k))
    for k in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color"]:t.set_color(k,"Button",b.get_theme_color(k))
    b.free()
    return t
func knob(c:Color)->ImageTexture:
    var img=Image.create(28,28,false,Image.FORMAT_RGBA8)
    for y in 28:
        for x in 28:
            var d=Vector2(x-13.5,y-13.5).length()
            img.set_pixel(x,y,Color(0,0,0,0) if d>13.5 else (INK if d>10 else c))
    return ImageTexture.create_from_image(img)
func layer()->Control:
    var c=Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter=Control.MOUSE_FILTER_IGNORE; root.add_child(c); return c
func panel(parent:Node,pos:Vector2,size:Vector2,col:Color=PANEL,border:Color=Color(1,1,1,.09),radius:int=22)->Panel:
    var p=Panel.new(); p.position=pos; p.size=size; p.add_theme_stylebox_override("panel",box(col,radius,border,2 if border.a>0 else 0,0,12)); p.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(p); return p
func label(parent:Node,text:String,pos:Vector2,size:Vector2,font_size:int=22,color:Color=CREAM,kind:String="bold",outline:int=0)->Label:
    var l=Label.new(); l.text=text; l.position=pos; l.size=size; l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_override("font",font(kind)); l.add_theme_font_size_override("font_size",font_size); l.add_theme_color_override("font_color",color)
    if outline>0:
        l.add_theme_constant_override("outline_size",outline); l.add_theme_color_override("font_outline_color",INK)
        l.add_theme_color_override("font_shadow_color",Color(0,0,0,.4)); l.add_theme_constant_override("shadow_offset_x",0)
        l.add_theme_constant_override("shadow_offset_y",maxi(2,outline/3)); l.add_theme_constant_override("shadow_outline_size",outline)
    parent.add_child(l); return l
func button(parent:Node,text:String,pos:Vector2,size:Vector2,callback:Callable,primary:bool=false,kind:String="")->Button:
    var b=Button.new(); b.text=text; b.position=pos; b.size=size; b.pressed.connect(callback); b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    if kind=="":kind="primary" if primary else "secondary"
    match kind:
        "primary":toy_styles(b,GOLD,GOLD_DARK,INK)
        "danger":toy_styles(b,PINK,Color("b8325e"),CREAM)
        "mint":toy_styles(b,MINT,Color("23966a"),INK)
    b.add_theme_font_size_override("font_size",26 if size.y>=64 else 22)
    parent.add_child(b); return b
func backdrop(parent:Node,key:String,blur:float=0.0,dim:float=0.0,zoom:float=.06)->TextureRect:
    var t=TextureRect.new(); t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.mouse_filter=Control.MOUSE_FILTER_IGNORE; t.texture=load("res://assets/loading/%s.jpg"%key)
    var m=ShaderMaterial.new(); m.shader=BACKDROP; m.set_shader_parameter("blur",blur); m.set_shader_parameter("dim",dim)
    m.set_shader_parameter("zoom_amp",zoom); m.set_shader_parameter("seed",randf()*20); t.material=m
    parent.add_child(t); return t
func map_key(name:String)->String:return game.Maps.FILES[maxi(0,game.Maps.NAMES.find(name))]
func shade(parent:Node,stops:Array,vertical:bool=false,rect:Rect2=Rect2(0,0,1440,900)):
    var g=Gradient.new(); g.offsets=PackedFloat32Array(stops.map(func(s):return s[0])); g.colors=PackedColorArray(stops.map(func(s):return s[1]))
    var tex=GradientTexture2D.new(); tex.gradient=g; tex.width=256; tex.height=256; tex.fill_to=Vector2(0,1) if vertical else Vector2(1,0)
    var t=TextureRect.new(); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.texture=tex; t.position=rect.position; t.size=rect.size; t.mouse_filter=Control.MOUSE_FILTER_IGNORE
    parent.add_child(t); return t
func glow(parent:Node,center:Vector2,radius:float,col:Color)->TextureRect:
    var g=Gradient.new(); g.offsets=PackedFloat32Array([0,1]); g.colors=PackedColorArray([col,Color(col,0)])
    var tex=GradientTexture2D.new(); tex.gradient=g; tex.fill=GradientTexture2D.FILL_RADIAL; tex.fill_from=Vector2(.5,.5); tex.fill_to=Vector2(1,.5); tex.width=256; tex.height=256
    var t=TextureRect.new(); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.texture=tex; t.position=center-Vector2(radius,radius); t.size=Vector2(radius,radius)*2; t.pivot_offset=Vector2(radius,radius); t.mouse_filter=Control.MOUSE_FILTER_IGNORE
    parent.add_child(t); return t
func sticker(parent:Node,text:String,pos:Vector2,bg:Color,fg:Color=INK,degrees:float=-3.0,font_size:int=20)->PanelContainer:
    var p=PanelContainer.new(); p.position=pos; p.rotation_degrees=degrees; p.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var s=box(bg,12,INK,3,0,6); s.content_margin_left=16; s.content_margin_right=16; s.content_margin_top=4; s.content_margin_bottom=6
    p.add_theme_stylebox_override("panel",s)
    var l=Label.new(); l.text=text; l.add_theme_font_override("font",font_black); l.add_theme_font_size_override("font_size",font_size); l.add_theme_color_override("font_color",fg)
    p.add_child(l); parent.add_child(p); return p
func chip(text:String,bg:Color,fg:Color=INK,font_size:int=15)->PanelContainer:
    var p=PanelContainer.new(); p.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var s=box(bg,10); s.content_margin_left=10; s.content_margin_right=10; s.content_margin_top=1; s.content_margin_bottom=3
    p.add_theme_stylebox_override("panel",s)
    var l=Label.new(); l.name="Text"; l.text=text; l.add_theme_font_override("font",font_black); l.add_theme_font_size_override("font_size",font_size); l.add_theme_color_override("font_color",fg)
    p.add_child(l); return p
func keycaps(row:HBoxContainer,pairs:Array):
    for c in row.get_children():c.free()
    for pair in pairs:
        var cap=PanelContainer.new(); cap.mouse_filter=Control.MOUSE_FILTER_IGNORE
        var s=box(CREAM,8,Color("b4a993"),0,4); s.content_margin_left=10; s.content_margin_right=10; s.content_margin_top=2; s.content_margin_bottom=6
        cap.add_theme_stylebox_override("panel",s)
        var k=Label.new(); k.text=pair[0]; k.add_theme_font_override("font",font_black); k.add_theme_font_size_override("font_size",16); k.add_theme_color_override("font_color",INK); cap.add_child(k)
        row.add_child(cap)
        var l=Label.new(); l.text=pair[1]+"  "; l.add_theme_font_override("font",font_bold); l.add_theme_font_size_override("font_size",17); l.add_theme_color_override("font_color",CREAM)
        l.add_theme_constant_override("outline_size",6); l.add_theme_color_override("font_outline_color",INK); row.add_child(l)
func keycap_row(parent:Node,pos:Vector2,pairs:Array)->HBoxContainer:
    var row=HBoxContainer.new(); row.position=pos; row.add_theme_constant_override("separation",8); row.mouse_filter=Control.MOUSE_FILTER_IGNORE
    parent.add_child(row); keycaps(row,pairs); return row
# Round avatar: a character portrait (or a coloured initial) clipped to a circle with a ring.
func avatar(parent:Node,pos:Vector2,diameter:float,ring:Color=Color(1,1,1,.25))->TextureRect:
    var r=int(diameter/2)
    var holder=Control.new(); holder.position=pos; holder.size=Vector2(diameter,diameter); holder.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(holder)
    var clip=Panel.new(); clip.name="Clip"; clip.size=holder.size; clip.mouse_filter=Control.MOUSE_FILTER_IGNORE; clip.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
    clip.add_theme_stylebox_override("panel",box(Color("3a2f62"),r)); holder.add_child(clip)
    var initial=Label.new(); initial.name="Initial"; initial.size=holder.size; initial.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; initial.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    initial.add_theme_font_override("font",font_black); initial.add_theme_font_size_override("font_size",int(diameter*.46)); initial.add_theme_color_override("font_color",INK); clip.add_child(initial)
    var t=TextureRect.new(); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.size=holder.size; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.mouse_filter=Control.MOUSE_FILTER_IGNORE; clip.add_child(t)
    var edge=Panel.new(); edge.name="Ring"; edge.size=holder.size; edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var es=box(Color(0,0,0,0),r,ring,3); edge.add_theme_stylebox_override("panel",es); holder.add_child(edge)
    return t
func set_avatar(t:TextureRect,character:String,nickname:String="",ring:Color=Color(1,1,1,.25)):
    var clip:Panel=t.get_parent(); var r=int(clip.size.x/2)
    t.texture=portraits.get(character) if character!="" else null
    var initial:Label=clip.get_node("Initial"); initial.text=nickname.left(1) if character=="" else ""
    clip.add_theme_stylebox_override("panel",box(AVATAR_COLORS[absi(nickname.hash())%AVATAR_COLORS.size()] if character=="" else Color("3a2f62"),r))
    (clip.get_parent().get_node("Ring") as Panel).add_theme_stylebox_override("panel",box(Color(0,0,0,0),r,ring,3))
func accent(m:int)->Color:return MODE_COLORS[clampi(m,0,MODE_COLORS.size()-1)]

# ---------------------------------------------------------------- menu
func build_menu():
    menu=layer()
    backdrop(menu,"naifrog_park",1.2,.05,.07)
    shade(menu,[[0,Color(INK,.97)],[.34,Color(INK,.82)],[.6,Color(INK,0)]])
    shade(menu,[[.6,Color(INK,0)],[1,Color(INK,.7)]],true)
    label(menu,"奶蛙派对",Vector2(78,40),Vector2(620,180),132,GOLD,"black",20)
    sticker(menu,"多人乱斗  ·  1—12 人联机",Vector2(94,214),PINK,CREAM,-3,20)
    label(menu,"昵称",Vector2(88,290),Vector2(200,28),17,MUTED)
    name_input=LineEdit.new(); name_input.text=settings.get_value("player","name","路过的耄耋"); name_input.max_length=12
    name_input.position=Vector2(86,322); name_input.size=Vector2(320,54); name_input.add_theme_font_size_override("font_size",22); menu.add_child(name_input)
    var items=[["开一局",func():toggle_card(host_card)],["加入房间",func():toggle_card(join_card)],["训练营",func():open_training()],["设置",func():open_settings()],["退出",func():game.get_tree().quit()]]
    for i in items.size():menu_item(items[i][0],Vector2(80,396+i*72),items[i][1])
    # Host card
    host_card=panel(menu,Vector2(470,398),Vector2(410,232)); host_card.mouse_filter=Control.MOUSE_FILTER_STOP
    label(host_card,"陪练机器人",Vector2(28,20),Vector2(220,32),20,GOLD,"black")
    bots_input=SpinBox.new(); bots_input.min_value=0; bots_input.max_value=11; bots_input.value=int(settings.get_value("player","bots",3)); bots_input.hide(); host_card.add_child(bots_input)
    button(host_card,"−",Vector2(28,64),Vector2(64,58),func():bots_input.value-=1;bots_value.text=str(int(bots_input.value)))
    bots_value=label(host_card,str(int(bots_input.value)),Vector2(96,62),Vector2(90,58),36,CREAM,"black",6); bots_value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    button(host_card,"+",Vector2(190,64),Vector2(64,58),func():bots_input.value+=1;bots_value.text=str(int(bots_input.value)))
    var hint=label(host_card,"真人加入时会自动让出位置",Vector2(270,66),Vector2(120,60),14,MUTED); hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    button(host_card,"创建房间  →",Vector2(28,146),Vector2(354,64),func():save_name(); game.host_game(int(bots_input.value)),true)
    host_card.hide()
    # Join card
    join_card=panel(menu,Vector2(470,476),Vector2(410,232)); join_card.mouse_filter=Control.MOUSE_FILTER_STOP
    label(join_card,"房主 IP",Vector2(28,20),Vector2(220,32),20,GOLD,"black")
    ip_input=LineEdit.new(); ip_input.placeholder_text="例如 192.168.1.8"; ip_input.text=settings.get_value("network","ip","127.0.0.1")
    ip_input.position=Vector2(28,64); ip_input.size=Vector2(354,58); ip_input.add_theme_font_size_override("font_size",22); join_card.add_child(ip_input)
    button(join_card,"加入  →",Vector2(28,146),Vector2(354,64),func():save_name(); game.join_game(ip_input.text.strip_edges()),true)
    join_card.hide()
    menu_error=label(menu,"",Vector2(88,768),Vector2(700,50),18,PINK,"black",6)
    keycap_row(menu,Vector2(88,830),[["WASD","移动"],["SHIFT","快跑"],["空格","跳"],["C","蹲"],["左键","击打"],["E","互动"],["V","视角"]])
    # The player's character on a soft spotlight, like it is standing in the park.
    glow(menu,Vector2(1080,520),380,Color(GOLD,.22))
    glow(menu,Vector2(1080,770),190,Color(0,0,0,.55)).scale=Vector2(1,.22)
    menu_stage=Stage.new(); menu.add_child(menu_stage); menu_stage.setup(Vector2i(760,980),false,game.selected_character)
    var view=TextureRect.new(); view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; view.texture=menu_stage.get_texture(); view.position=Vector2(800,90); view.size=Vector2(560,722); view.mouse_filter=Control.MOUSE_FILTER_IGNORE; menu.add_child(view)
    menu_char_name=label(menu,"",Vector2(880,780),Vector2(400,60),40,CREAM,"black",12); menu_char_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var sub=label(menu,"进房间后选择角色",Vector2(880,834),Vector2(400,30),16,MUTED); sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var ver=label(menu,"V126  ·  %d 种游戏  ·  %d 张地图"%[Rules.MODE_NAMES.size(),game.Maps.NAMES.size()],Vector2(1100,24),Vector2(316,26),15,Color(CREAM,.75),"bold",5); ver.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    refresh_character()
func menu_item(text:String,pos:Vector2,callback:Callable)->Button:
    var b=Button.new(); b.text=text; b.position=pos; b.size=Vector2(380,70); b.alignment=HORIZONTAL_ALIGNMENT_LEFT; b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    for k in ["normal","hover","pressed","hover_pressed","focus"]:b.add_theme_stylebox_override(k,StyleBoxEmpty.new())
    b.add_theme_font_override("font",font_black); b.add_theme_font_size_override("font_size",50)
    b.add_theme_color_override("font_color",CREAM); b.add_theme_color_override("font_hover_color",GOLD); b.add_theme_color_override("font_pressed_color",GOLD_DARK); b.add_theme_color_override("font_hover_pressed_color",GOLD)
    b.add_theme_color_override("font_focus_color",CREAM); b.add_theme_constant_override("outline_size",12); b.add_theme_color_override("font_outline_color",INK)
    b.pressed.connect(callback)
    b.mouse_entered.connect(func():b.create_tween().tween_property(b,"position:x",pos.x+16,.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
    b.mouse_exited.connect(func():b.create_tween().tween_property(b,"position:x",pos.x,.12))
    menu.add_child(b); return b
func toggle_card(card:Control):
    var show=not card.visible
    host_card.hide(); join_card.hide()
    if show:
        card.show(); card.modulate.a=0; card.scale=Vector2(.96,.96); card.pivot_offset=Vector2(0,card.size.y/2)
        var tw=card.create_tween().set_parallel(); tw.tween_property(card,"modulate:a",1.0,.12); tw.tween_property(card,"scale",Vector2.ONE,.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        if card==join_card:ip_input.grab_focus()
func save_name():
    settings.set_value("player","character",game.selected_character); settings.set_value("player","name",name_input.text.strip_edges())
    settings.set_value("player","bots",int(bots_input.value)); settings.set_value("network","ip",ip_input.text.strip_edges()); settings.save("user://settings.cfg")
func refresh_character():
    # V49: each visit to the home screen shows a random character, 奶蛙 more often (70%).
    var shown="naifrog" if randf()<.7 else "maodie"
    menu_stage.set_character(shown)
    menu_char_name.text=CHARACTERS.get(shown,CHARACTERS.maodie).name

# ---------------------------------------------------------------- 训练营 (V74)
func build_training():
    ## Alone on a shared map: pick a character, then click a map's cover picture (no names anywhere - map
    ## names stay out of the game). No clock, no bots; Esc → 离开训练营.
    training_layer=layer();training_layer.mouse_filter=Control.MOUSE_FILTER_STOP
    backdrop(training_layer,"naifrog_park",3.2,.5,.04)
    label(training_layer,"训练营",Vector2(80,36),Vector2(500,90),64,CREAM,"black",14)
    label(training_layer,"角色",Vector2(84,184),Vector2(200,30),20,CREAM,"black",6)
    var group=ButtonGroup.new()
    for i in 2:
        var id=["maodie","naifrog"][i]
        var b=Button.new();b.name="Pick_"+id;b.text="  "+CHARACTERS[id].short;b.icon=portraits[id];b.expand_icon=true;b.toggle_mode=true;b.button_group=group
        b.position=Vector2(84+i*236,222);b.size=Vector2(220,72);b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        var on=box(GOLD,16,GOLD_DARK,0,6,6);var off=box(Color("3b3060"),16,Color("221a3e"),0,6,6)
        b.add_theme_stylebox_override("pressed",on);b.add_theme_stylebox_override("hover_pressed",on);b.add_theme_stylebox_override("normal",off);b.add_theme_stylebox_override("hover",box(Color("4a3d78"),16,Color("221a3e"),0,6,6))
        b.add_theme_color_override("font_pressed_color",INK);b.add_theme_color_override("font_hover_pressed_color",INK);b.add_theme_font_size_override("font_size",26)
        b.pressed.connect(func():game.selected_character=id;settings.set_value("player","character",id);settings.save("user://settings.cfg"))
        training_layer.add_child(b);training_picks.append(b)
    label(training_layer,"选一张地图",Vector2(84,322),Vector2(300,30),20,CREAM,"black",6)
    var maps=game.Maps.training_maps()   # V84: shared maps + the 冲冲榜 and 速递 maps, five to a row
    for i in maps.size():
        var map_id:String=maps[i]
        var tile=Button.new();tile.name="MapTile%d"%i;tile.position=Vector2(80+(i%5)*258,362+int(i/5)*190);tile.size=Vector2(244,170);tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        for k in ["normal","pressed","focus"]:tile.add_theme_stylebox_override(k,box(Color(1,1,1,.06),18,Color(1,1,1,.14),3))
        tile.add_theme_stylebox_override("hover",box(Color(GOLD,.2),18,GOLD,5));tile.add_theme_stylebox_override("hover_pressed",box(Color(GOLD,.3),18,GOLD_DARK,5))
        var clip=Panel.new();clip.position=Vector2(8,8);clip.size=tile.size-Vector2(16,16);clip.clip_children=CanvasItem.CLIP_CHILDREN_ONLY;clip.mouse_filter=Control.MOUSE_FILTER_IGNORE
        clip.add_theme_stylebox_override("panel",box(Color.WHITE,12));tile.add_child(clip)
        var pic=TextureRect.new();pic.texture=load("res://assets/loading/%s.jpg"%map_key(map_id));pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
        pic.size=clip.size;pic.mouse_filter=Control.MOUSE_FILTER_IGNORE;clip.add_child(pic)
        # V87: every tile is the cover picture alone - no mode or map name on any of them (the user asked; the 冲冲榜 /
        # 速递 tiles used to carry a mode chip).
        tile.mouse_entered.connect(func():tile.pivot_offset=tile.size/2;tile.create_tween().tween_property(tile,"scale",Vector2.ONE*1.04,.1))
        tile.mouse_exited.connect(func():tile.create_tween().tween_property(tile,"scale",Vector2.ONE,.1))
        tile.pressed.connect(func():save_name();game.start_training(map_id))
        training_layer.add_child(tile)
    button(training_layer,"←  返回主页",Vector2(80,800),Vector2(220,62),func():show_phase("menu"))
    training_layer.hide()
func open_training():
    for b in training_picks:b.button_pressed=b.name=="Pick_"+game.selected_character
    menu.hide();training_layer.show();menu_error.text=""

# ---------------------------------------------------------------- lobby
func build_lobby():
    lobby=layer()
    backdrop(lobby,"naifrog_park",3.2,.42,.04)
    label(lobby,"房间",Vector2(80,36),Vector2(400,90),64,CREAM,"black",14)
    lobby_info=label(lobby,"",Vector2(84,126),Vector2(900,34),19,GOLD,"black",6)
    button(lobby,"复制 IP",Vector2(1220,120),Vector2(140,46),func():DisplayServer.clipboard_set(game.host_address()); toast("已复制房主 IP"))
    # V52: the player list takes the whole width; the room shows nothing about the match's modes.
    var card=panel(lobby,Vector2(80,180),Vector2(1280,566))
    label(card,"玩家",Vector2(28,18),Vector2(300,36),24,GOLD,"black")
    for i in 12:
        var slot=Panel.new(); slot.position=Vector2(24+(i%3)*414,74+int(i/3)*118); slot.size=Vector2(404,84); slot.mouse_filter=Control.MOUSE_FILTER_IGNORE; card.add_child(slot)
        var av=avatar(slot,Vector2(14,13),58)
        var nick=label(slot,"",Vector2(86,12),Vector2(290,32),22,CREAM,"black")
        var tags=HBoxContainer.new(); tags.position=Vector2(86,46); tags.add_theme_constant_override("separation",6); tags.mouse_filter=Control.MOUSE_FILTER_IGNORE; slot.add_child(tags)
        lobby_slots.append({"panel":slot,"avatar":av,"name":nick,"tags":tags})
    button(lobby,"←  返回主页",Vector2(80,784),Vector2(220,62),func():game.leave_game())
    label(lobby,"开始后，所有人先选角色",Vector2(326,800),Vector2(500,30),17,MUTED,"bold",5)
    start_button=button(lobby,"开始游戏  →",Vector2(1010,772),Vector2(350,78),func():game.start_match(),true)
    start_button.add_theme_font_size_override("font_size",30)
    lobby_wait=label(lobby,"",Vector2(950,790),Vector2(410,40),22,CREAM,"black",8); lobby_wait.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
func refresh_lobby():
    var list=game.players.values()
    lobby_info.text="%d / 12 人      房主 IP  %s      端口 %d"%[list.size(),game.host_address(),game.port]
    for i in 12:
        var s=lobby_slots[i]
        if i>=list.size():
            s.panel.add_theme_stylebox_override("panel",box(Color(1,1,1,.035),16,Color(1,1,1,.08),2))
            s.name.text="空位"; s.name.add_theme_color_override("font_color",Color(MUTED,.5)); s.avatar.get_parent().get_parent().hide()
            for c in s.tags.get_children():c.free()
            continue
        var p=list[i]; var me=p.pid==game.local_id()
        s.avatar.get_parent().get_parent().show()
        s.panel.add_theme_stylebox_override("panel",box(Color(1,1,1,.07) if not me else Color(GOLD,.14),16,Color(GOLD,.7) if me else Color(1,1,1,.06),2))
        s.name.text=p.nickname; s.name.add_theme_color_override("font_color",CREAM)
        set_avatar(s.avatar,"",p.nickname,GOLD if p.pid==1 else Color(1,1,1,.25))
        for c in s.tags.get_children():c.free()
        if p.pid==1:s.tags.add_child(chip("房主",GOLD))
        if me:s.tags.add_child(chip("你",PINK,CREAM))
        s.tags.add_child(chip("陪练" if p.bot else "玩家",Color(1,1,1,.16),CREAM))
    start_button.visible=game.is_host()
    lobby_wait.visible=not game.is_host()
    lobby_wait.text="等待房主开始"+".".repeat(int(game.elapsed*2)%4)

# ---------------------------------------------------------------- character select
func build_select():
    select=layer()
    backdrop(select,"naifrog_park",3.6,.62,.03)
    glow(select,Vector2(720,470),420,Color(GOLD,.2))
    var title=label(select,"选择你的角色",Vector2(0,26),Vector2(1440,60),44,CREAM,"black",12); title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    select_timer=label(select,"30",Vector2(0,82),Vector2(1440,80),64,GOLD,"black",14); select_timer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    panel(select,Vector2(560,166),Vector2(320,10),Color(0,0,0,.4),Color(0,0,0,0),5)
    select_bar=panel(select,Vector2(560,166),Vector2(320,10),GOLD,Color(0,0,0,0),5)
    select_hint=label(select,"",Vector2(0,182),Vector2(1440,30),18,MUTED,"bold",5); select_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    # Roster
    var roster=panel(select,Vector2(36,120),Vector2(350,728))
    select_count=label(roster,"玩家",Vector2(24,16),Vector2(300,34),22,GOLD,"black")
    for i in 12:
        var row=Panel.new(); row.position=Vector2(14,62+i*55); row.size=Vector2(322,50); row.mouse_filter=Control.MOUSE_FILTER_IGNORE; roster.add_child(row)
        var av=avatar(row,Vector2(6,4),42)
        var nick=label(row,"",Vector2(58,1),Vector2(170,26),17,CREAM,"black")
        var pick=label(row,"",Vector2(58,24),Vector2(170,22),13,MUTED)
        var state=chip("",Color(1,1,1,.14),CREAM,14); state.position=Vector2(232,12); row.add_child(state)
        select_rows.append({"panel":row,"avatar":av,"name":nick,"pick":pick,"state":state})
    # Stage
    glow(select,Vector2(720,738),200,Color(0,0,0,.6)).scale=Vector2(1,.2)
    select_stage=Stage.new(); select.add_child(select_stage); select_stage.setup(Vector2i(800,960),false,"maodie")
    var view=TextureRect.new(); view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; view.texture=select_stage.get_texture(); view.position=Vector2(470,196); view.size=Vector2(500,600); view.mouse_filter=Control.MOUSE_FILTER_IGNORE; select.add_child(view)
    select_name=label(select,"",Vector2(420,758),Vector2(600,84),62,CREAM,"black",16); select_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    select_tag=label(select,"",Vector2(420,840),Vector2(600,30),19,GOLD,"black",6); select_tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    # Skills
    var info=panel(select,Vector2(1046,120),Vector2(358,454))
    label(info,"技能",Vector2(24,16),Vector2(300,34),22,GOLD,"black")
    for i in 2:
        var key=chip("",PINK,CREAM,16); key.position=Vector2(24,72+i*190); info.add_child(key)
        var nm=label(info,"",Vector2(24,106+i*190),Vector2(310,34),26,CREAM,"black")
        var desc=label(info,"",Vector2(24,144+i*190),Vector2(310,96),16,MUTED,"body"); desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        select_skills.append({"key":key,"name":nm,"desc":desc})
    # Character cards
    var ids=["maodie","naifrog"]
    for i in 2:
        var id=ids[i]
        var card=Button.new(); card.position=Vector2(1046+i*186,592); card.size=Vector2(172,176); card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        card.toggle_mode=true; card.pressed.connect(func():pick_card(id)); select.add_child(card)
        var pic=TextureRect.new(); pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; pic.texture=portraits[id]; pic.position=Vector2(18,8); pic.size=Vector2(136,120); pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; pic.mouse_filter=Control.MOUSE_FILTER_IGNORE; card.add_child(pic)
        var nm=label(card,CHARACTERS[id].short,Vector2(0,126),Vector2(172,36),22,CREAM,"black",6); nm.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        select_cards[id]=card
    lock_button=button(select,"锁定角色",Vector2(1046,784),Vector2(358,72),func():lock_in(),true)
    lock_button.add_theme_font_size_override("font_size",30)
func pick_card(id:String):
    var p=game.local_player()
    if p and p.locked:return
    select_pick=id; select_stage.set_character(id); select_stage.bounce()
    game.choose_character(id,false); show_pick()
func lock_in():
    var p=game.local_player()
    if not p or p.locked:return
    game.choose_character(select_pick,true); select_stage.bounce()
    settings.set_value("player","character",select_pick); settings.save("user://settings.cfg")
func show_pick():
    var c=CHARACTERS[select_pick]
    select_name.text=c.name; select_tag.text=c.tag
    for i in 2:
        var s=select_skills[i]; var k=c.skills[i]
        s.key.get_node("Text").text=k[0]; s.name.text=k[1]; s.desc.text=k[2]
        s.key.add_theme_stylebox_override("panel",chip_box(PINK if k[0] in ["Q","E"] else Color(1,1,1,.18)))
    for id in select_cards:
        var on=id==select_pick; var card:Button=select_cards[id]
        if on:toy_styles(card,Color("5a4596"),GOLD,CREAM,20,6)
        else:toy_styles(card,Color("2d2452"),Color("1a1433"),CREAM,20,6)
        card.set_pressed_no_signal(false)
func chip_box(bg:Color)->StyleBoxFlat:
    var s=box(bg,10); s.content_margin_left=10; s.content_margin_right=10; s.content_margin_top=1; s.content_margin_bottom=3; return s
func refresh_select():
    var p=game.local_player()
    var list=game.players.values()
    var all_locked=list.all(func(x):return x.locked)
    var total=game.READY_TIME if all_locked else game.SELECT_TIME
    select_timer.text=str(int(ceil(maxf(0,game.phase_time))))
    select_timer.add_theme_color_override("font_color",MINT if all_locked else (RED if game.phase_time<=5 else GOLD))
    select_bar.size.x=320*clampf(game.phase_time/total,0,1)
    select_bar.add_theme_stylebox_override("panel",box(MINT if all_locked else GOLD,5))
    select_hint.text="全员就绪，马上进入游戏" if all_locked else ("已锁定，等其他人选好…" if p and p.locked else "选好后点「锁定角色」· 可以和别人选同一个 · 时间到自动锁定")
    var done=0
    for x in list:done+=1 if x.locked else 0
    select_count.text="玩家   %d / %d 已锁定"%[done,list.size()]
    for i in 12:
        var r=select_rows[i]
        r.panel.visible=i<list.size()
        if i>=list.size():continue
        var x=list[i]; var me=x.pid==game.local_id()
        r.panel.add_theme_stylebox_override("panel",box(Color(GOLD,.15) if me else Color(1,1,1,.05),14,Color(GOLD,.75) if me else Color(0,0,0,0),2))
        r.name.text=x.nickname+("（你）" if me else "")
        var shown=select_pick if me and not x.locked else x.character_id
        set_avatar(r.avatar,shown,x.nickname,MINT if x.locked else Color(1,1,1,.25))
        r.pick.text=CHARACTERS[shown].short if x.locked or me else "正在挑选…"
        r.state.get_node("Text").text="已锁定" if x.locked else "选择中"
        r.state.add_theme_stylebox_override("panel",chip_box(MINT if x.locked else Color(1,1,1,.14)))
        r.state.get_node("Text").add_theme_color_override("font_color",INK if x.locked else CREAM)
    var locked=p!=null and p.locked
    if locked!=lock_button.disabled:
        if locked:
            lock_button.add_theme_stylebox_override("disabled",box(MINT,16,Color("23966a"),0,6,6)); lock_button.add_theme_color_override("font_disabled_color",INK)
        else:toy_styles(lock_button,GOLD,GOLD_DARK,INK)
    lock_button.disabled=locked
    lock_button.text="已锁定  ✓" if locked else "锁定角色"
    for id in select_cards:select_cards[id].disabled=locked and id!=select_pick

# ---------------------------------------------------------------- loading
func build_cover():
    cover=layer()
    cover_backdrop=backdrop(cover,"xiaobai_living_room",0,.04,.09)
    shade(cover,[[0,Color(INK,.94)],[.42,Color(INK,.66)],[.75,Color(INK,0)]])
    shade(cover,[[.55,Color(INK,0)],[1,Color(INK,.88)]],true)
    var top=HBoxContainer.new(); top.position=Vector2(76,52); top.add_theme_constant_override("separation",12); top.mouse_filter=Control.MOUSE_FILTER_IGNORE; cover.add_child(top)
    var round_chip=chip("",Color(INK,.8),CREAM,22); top.add_child(round_chip); cover_round=round_chip.get_node("Text")
    var mult_chip=chip("",GOLD,INK,22); top.add_child(mult_chip); cover_mult=mult_chip.get_node("Text")
    cover_kicker=label(cover,"下一个游戏",Vector2(80,262),Vector2(600,32),22,MUTED,"black",6)
    cover_title=label(cover,"",Vector2(72,290),Vector2(1100,140),104,CREAM,"black",18)
    cover_accent=panel(cover,Vector2(82,436),Vector2(150,10),GOLD,Color(0,0,0,0),5)
    for i in 3:
        var n=Panel.new(); n.position=Vector2(80,484+i*66); n.size=Vector2(44,44); n.mouse_filter=Control.MOUSE_FILTER_IGNORE; cover.add_child(n)
        var num=label(n,str(i+1),Vector2(0,-2),Vector2(44,44),24,INK,"black"); num.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; num.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        var text=label(cover,"",Vector2(140,484+i*66),Vector2(1000,46),30,CREAM,"black",10)
        cover_briefs.append({"badge":n,"text":text})
    cover_keys=keycap_row(cover,Vector2(82,700),[])
    cover_count=label(cover,"",Vector2(1080,700),Vector2(300,120),108,CREAM,"black",18); cover_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    cover_count_sub=label(cover,"秒后开始",Vector2(1080,816),Vector2(300,32),22,MUTED,"black",6); cover_count_sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    cover_bar=panel(cover,Vector2(0,886),Vector2(1440,14),Color(0,0,0,.45),Color(0,0,0,0),0)
    cover_bar_fill=panel(cover,Vector2(0,886),Vector2(0,14),GOLD,Color(0,0,0,0),0)
var cover_shown_for=""
func refresh_cover():
    var m=game.mode; var col=accent(m)
    var me=game.local_player();var team=me.team if me else -1
    var key="%d:%d:%s:%d"%[game.round_number,m,game.map_name,team]
    if cover_shown_for!=key:
        # Fresh card for every round: map backdrop (never its name), mode, three rules, keys.
        cover_shown_for=key
        cover_backdrop.texture=load("res://assets/loading/%s.jpg"%map_key(game.map_name))
        (cover_backdrop.material as ShaderMaterial).set_shader_parameter("seed",randf()*20)
        cover_title.text=Rules.MODE_NAMES[m]
        cover_accent.add_theme_stylebox_override("panel",box(col,5))
        for i in 3:
            cover_briefs[i].text.text=Rules.BRIEFS[m][i]
            cover_briefs[i].text.add_theme_color_override("font_color",CREAM)
            cover_briefs[i].badge.add_theme_stylebox_override("panel",box(col,22,INK,3))
        # 速递: the first line tells you your team, its door and its colour.
        if m==5 and team>=0 and game.party.depot.active:
            var tn=Rules.TEAM_NAMES[team]
            cover_briefs[0].text.text="你是%s：跟着地上的%s线，送进 %d 号门的%s货车"%[tn,tn.trim_suffix("队")+"色",game.party.depot.dock_of(team)+1,tn.trim_suffix("队")+"色"]
            cover_briefs[0].text.add_theme_color_override("font_color",Rules.TEAM_COLORS[team])
        keycaps(cover_keys,Rules.KEYS[m])
        cover_bar_fill.add_theme_stylebox_override("panel",box(col,0))
        cover_title.modulate.a=0; cover_title.position.x=40
        var tw=cover_title.create_tween().set_parallel(); tw.tween_property(cover_title,"modulate:a",1.0,.35); tw.tween_property(cover_title,"position:x",72.0,.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    cover_round.text="第 %d / 8 回合"%game.round_number
    cover_mult.text="积分 ×%.2f"%Rules.multiplier(game.round_number)
    cover_count.text=str(int(ceil(maxf(0,game.phase_time))))
    cover_bar_fill.size.x=1440*clampf(1.0-game.phase_time/6.0,0,1)

# ---------------------------------------------------------------- hud
func build_hud():
    hud=layer()
    var mode_card=panel(hud,Vector2(24,22),Vector2(320,92))
    mode_stripe=panel(mode_card,Vector2(14,16),Vector2(10,60),GOLD,Color(0,0,0,0),5)
    mode_label=label(mode_card,"",Vector2(38,8),Vector2(280,46),30,CREAM,"black")
    round_label=label(mode_card,"",Vector2(39,54),Vector2(280,26),15,MUTED)
    time_panel=panel(hud,Vector2(620,18),Vector2(200,86),PANEL,Color(1,1,1,.12),26)
    time_label=label(time_panel,"",Vector2(0,2),Vector2(200,78),52,CREAM,"black",10); time_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; time_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    time_label.pivot_offset=Vector2(100,40)
    var status_panel=panel(hud,Vector2(400,116),Vector2(640,54),Color(INK,.78),Color(1,1,1,.08),18); status_panel.name="ModeStatusPanel"
    status_label=label(hud,"",Vector2(400,118),Vector2(640,50),25,GOLD,"black",8); status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; status_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    feed_box=VBoxContainer.new(); feed_box.name="FeedPanel"; feed_box.position=Vector2(936,22); feed_box.size=Vector2(480,240); feed_box.add_theme_constant_override("separation",6); feed_box.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_child(feed_box)
    for i in 5:
        var row=chip("",Color(INK,.8),CREAM,16); row.size_flags_horizontal=Control.SIZE_SHRINK_END; feed_box.add_child(row); feed_rows.append(row)
    var me=panel(hud,Vector2(24,806),Vector2(540,72))
    hud_avatar=avatar(me,Vector2(10,8),56,GOLD)
    bottom_label=label(me,"",Vector2(80,6),Vector2(300,34),22,CREAM,"black")
    score_label=label(me,"",Vector2(80,38),Vector2(200,28),17,GOLD,"black")
    team_chip=label(me,"",Vector2(380,20),Vector2(140,34),20,CREAM,"black",6); team_chip.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    var state=panel(hud,Vector2(1056,806),Vector2(360,72)); state.name="StatePanel"
    bomb_label=label(hud,"",Vector2(1070,818),Vector2(332,48),27,ORANGE,"black",8); bomb_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; bomb_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ice_count=label(hud,"",Vector2(320,250),Vector2(800,280),200,CREAM,"black",26); ice_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; ice_count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; ice_count.pivot_offset=Vector2(400,140)
    crosshair=label(hud,"·",Vector2(695,412),Vector2(50,60),46,Color.WHITE,"black",6); crosshair.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    # V89 mode 9: health. V105: part of your card at the bottom left, beside the avatar and name.
    hp_panel=panel(me,Vector2(236,0),Vector2(296,72),Color(0,0,0,0),Color(0,0,0,0)); hp_panel.name="HealthPanel"
    label(hp_panel,"HP",Vector2(10,6),Vector2(60,30),20,MUTED,"black")
    hp_value=label(hp_panel,"50",Vector2(170,0),Vector2(116,38),30,CREAM,"black",6); hp_value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    panel(hp_panel,Vector2(10,40),Vector2(276,20),Color(0,0,0,.45),Color(1,1,1,.10),10)
    hp_fill=panel(hp_panel,Vector2(12,42),Vector2(272,16),Color("e8534a"),Color(0,0,0,0),8)
    # V108 车车爆: boost gauge and durability (bottom right, above the state panel) and the repair bar (centre).
    rally_panel=panel(hud,Vector2(1056,686),Vector2(360,112));rally_panel.name="RallyPanel"
    for k in 2:
        label(rally_panel,["加速","耐久"][k],Vector2(14,10+k*50),Vector2(70,32),20,MUTED,"black")
        panel(rally_panel,Vector2(84,16+k*50),Vector2(262,22),Color(0,0,0,.45),Color(1,1,1,.10),11)
        rally_bars.append(panel(rally_panel,Vector2(86,18+k*50),Vector2(258,18),Color("ffb84a") if k==0 else Color("6fd36a"),Color(0,0,0,0),9))
    rally_dur=label(rally_panel,"",Vector2(240,52),Vector2(104,30),17,CREAM,"black",5);rally_dur.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    # V111: wider - it also tells you to repair, counts down when you are off the course, and notes checkpoints
    rally_repair=panel(hud,Vector2(400,184),Vector2(640,66),Color(INK,.82),Color(1,1,1,.10),16);rally_repair.name="RallyRepair"
    rally_repair_text=label(rally_repair,"",Vector2(0,4),Vector2(640,30),20,CREAM,"black",5);rally_repair_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    panel(rally_repair,Vector2(20,40),Vector2(600,16),Color(0,0,0,.45),Color(0,0,0,0),8)
    rally_repair_fill=panel(rally_repair,Vector2(22,42),Vector2(596,12),Color("6fd36a"),Color(0,0,0,0),6)
    # V114: the seat chooser is a card with two big choices (it was one line in the banner).
    # V115 (the user): only the two choices and E 取消 - no title, how-to lines or team chip.
    seat_card=panel(hud,Vector2(420,624),Vector2(600,150),Color(INK,.92),Color(1,1,1,.12),24);seat_card.name="SeatChooser";seat_card.pivot_offset=Vector2(300,150)
    for k in 2:
        var tile=Panel.new();tile.position=Vector2(22+k*284,18);tile.size=Vector2(272,98);tile.mouse_filter=Control.MOUSE_FILTER_IGNORE;seat_card.add_child(tile)
        var cap=Panel.new();cap.position=Vector2(18,14);cap.size=Vector2(56,62);cap.mouse_filter=Control.MOUSE_FILTER_IGNORE;cap.add_theme_stylebox_override("panel",box(CREAM,12,Color("b4a993"),0,6));tile.add_child(cap)
        var num=label(cap,str(k+1),Vector2(0,-3),Vector2(56,56),36,INK,"black");num.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;num.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        var nm=label(tile,["主驾驶","副驾驶"][k],Vector2(90,10),Vector2(176,62),36,CREAM,"black",8);nm.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        seat_tiles.append(tile)
    var cancel=label(seat_card,"E 取消",Vector2(0,120),Vector2(600,24),15,MUTED,"black");cancel.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    seat_card.visible=false
    for name in ["DarkRed","DarkFlash"]:
        var r=ColorRect.new();r.name=name;r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);r.mouse_filter=Control.MOUSE_FILTER_IGNORE;r.visible=false;hud.add_child(r)
        if name=="DarkRed":dark_red=r
        else:dark_flash=r
    # V101: the rifle's scope, under the rest of the HUD
    scope=ColorRect.new();scope.name="Scope";scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);scope.mouse_filter=Control.MOUSE_FILTER_IGNORE;scope.visible=false
    var sm=ShaderMaterial.new();sm.shader=preload("res://assets/materials/scope_overlay.gdshader");scope.material=sm;hud.add_child(scope);hud.move_child(scope,0)
func refresh_hud():
    var col=accent(game.mode)
    mode_label.text="训练营" if game.training else Rules.MODE_NAMES[game.mode]
    mode_stripe.add_theme_stylebox_override("panel",box(MINT if game.training else col,5))
    round_label.text="单人练习   ·   不计时   ·   Esc 离开" if game.training else "第 %d / 8 回合   ·   积分 ×%.2f"%[game.round_number,Rules.multiplier(game.round_number)]
    time_panel.visible=not game.training
    time_label.text="%02d:%02d"%[int(game.time_left)/60,int(game.time_left)%60]
    var hurry=game.time_left<=10 and game.time_left>0
    time_label.add_theme_color_override("font_color",RED if hurry else CREAM)
    time_label.scale=Vector2.ONE*(1.0+(.08*absf(sin(game.elapsed*PI*2)) if hurry else 0.0))
    status_label.text=game.status_text()
    var show_status=game.mode not in [0,4] and not status_label.text.is_empty()
    hud.get_node("ModeStatusPanel").visible=show_status; status_label.visible=show_status
    for i in 5:
        var row=feed_rows[i]; row.visible=i<game.feed.size()
        if row.visible:
            row.get_node("Text").text=game.feed[i]; row.modulate.a=1.0-i*.14
    var p=game.local_player()
    if p:
        bottom_label.text=p.nickname
        score_label.text="随便逛逛" if game.training else "%d 分"%p.score
        set_avatar(hud_avatar,p.character_id,p.nickname,GOLD)
        team_chip.text=Rules.team_name(game.mode,p.team)
        if game.mode==5 and game.party.depot.active and p.team>=0:team_chip.text+=" %d号门"%(game.party.depot.dock_of(p.team)+1)
        team_chip.add_theme_color_override("font_color",Rules.team_color(game.mode,p.team) if p.team>=0 and p.team<4 else CREAM)
        if not p.alive or p.finished:
            bomb_label.text="已淘汰 · 正在进入观战" if game.death_camera_left>0 else "观战：%s"%game.spectated_name()
        elif game.bombs.has(p.pid):bomb_label.text="炸弹  %.1fs"%game.bombs[p.pid]
        elif game.mode==2:bomb_label.text="%d / 5 发   %s"%[p.ammo,"拉栓中…" if p.action_cd>0 else ""]
        elif game.mode==5:
            bomb_label.text="大包裹" if p.carry_kind==2 else ("小包裹" if p.carry_kind==1 else "")
            if p.carry_kind>0 and game.party.depot.active and p.team>=0:bomb_label.text+=" → %d 号门"%(game.party.depot.dock_of(p.team)+1)
        elif game.mode==7:bomb_label.text="雪球  ∞"
        elif game.mode==9:bomb_label.text=game.party.dark.item_name(p.pid)  # V89: what's in hand (ammo stays hidden)
        elif game.mode==10:bomb_label.text=game.party.rally.state_label(p)  # V108: your seat
        else:bomb_label.text=""
        if p.revive_wait>0:bomb_label.text="即将复活"
        bomb_label.add_theme_color_override("font_color",RED if game.bombs.has(p.pid) else (MUTED if not p.alive or p.finished else ORANGE))
        crosshair.visible=p.alive and not p.finished and p.laugh_left<=0 and game.aim_blend<.8
        var through=smoothstep(.66,.80,game.aim_blend) if game.can_aim() else 0.0   # solid by the time the rifle hides (main.scoped)
        scope.visible=through>.001
        if scope.visible:
            var m:ShaderMaterial=scope.material;var size=scope.get_viewport_rect().size
            var dark_now=game.mode==9 and is_instance_valid(game.party) and game.party.dark.darkened
            m.set_shader_parameter("open",through);m.set_shader_parameter("aspect",size.x/maxf(size.y,1.0));m.set_shader_parameter("kick",p.recoil)
            m.set_shader_parameter("reticle",Color(.95,.16,.1) if dark_now else Color(.02,.02,.025))   # lit in the dark
    hud.get_node("StatePanel").visible=not bomb_label.text.is_empty()
    var cd=game.party.ice.countdown_text() if is_instance_valid(game.party) and game.party.ice else ""
    var start=game.party.ice.start_at if is_instance_valid(game.party) and game.party.ice else 0.0
    if cd.is_empty() and is_instance_valid(game.party) and game.party.dark:cd=game.party.dark.countdown_text();start=game.party.dark.dark_at  # V89
    if cd.is_empty() and is_instance_valid(game.party) and game.party.rally:cd=game.party.rally.countdown_text();start=game.party.rally.countdown_start()  # V108
    ice_count.visible=not cd.is_empty();ice_count.text=cd
    if ice_count.visible:
        var go=cd in ["开始！","关灯！","出发！"]
        var frac=fposmod(start-game.elapsed,1.0) if not go else 0.0
        ice_count.scale=Vector2.ONE*(1.0+.35*frac);ice_count.add_theme_color_override("font_color",GOLD if go else CREAM)
    var me=game.local_player()
    hp_panel.visible=game.mode==9 and not game.training and me!=null and me.alive and not me.finished
    # the name gives way to the bar (a long one is clipped), and the team tag is not needed in a free-for-all
    bottom_label.size.x=152 if hp_panel.visible else 300;bottom_label.clip_text=hp_panel.visible;team_chip.visible=not hp_panel.visible
    refresh_rally(me)
    if hp_panel.visible:
        var h=game.party.dark.hp_of(me.pid)
        hp_value.text=str(maxi(0,h));hp_fill.size.x=272.0*clampf(h/50.0,0,1);hp_fill.visible=h>0
        hp_fill.add_theme_stylebox_override("panel",box(Color("e8534a") if h<=15 else (Color("f2b04c") if h<=30 else Color("6fd36a")),8))

func refresh_rally(me):
    ## V108 车车爆: your team's car - boost gauge, durability, and the repair progress while someone fixes it.
    var r=game.party.rally if is_instance_valid(game.party) else null
    var show=game.mode==10 and r!=null and r.active and me!=null and game.phase=="playing"
    var car={}
    if show:
        var t=r.team_for(me.pid)
        if t>=0 and t<r.cars.size():car=r.cars[t]
    rally_panel.visible=not car.is_empty() and not r.car_of(me).is_empty()   # V111: only once you are in the car
    rally_repair.visible=false
    var choosing=not car.is_empty() and r.chooser_open()
    if choosing and not seat_card.visible:
        # pop in
        seat_card.modulate.a=0;seat_card.scale=Vector2(.92,.92)
        var tw=seat_card.create_tween().set_parallel();tw.tween_property(seat_card,"modulate:a",1.0,.12);tw.tween_property(seat_card,"scale",Vector2.ONE,.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    seat_card.visible=choosing
    if choosing:
        var col=Rules.team_color(10,car.team)
        for tile in seat_tiles:tile.add_theme_stylebox_override("panel",box(Color("3b3060"),18,col,3,7,6))
    if car.is_empty():return
    rally_bars[0].size.x=258.0*clampf(car.boost,0,1)
    rally_bars[0].add_theme_stylebox_override("panel",box(Color("ff7a3c") if car.boosting else Color("ffb84a"),9))
    var d=int(car.dur);rally_bars[1].size.x=258.0*clampf(d/20.0,0,1);rally_bars[1].visible=d>0
    rally_bars[1].add_theme_stylebox_override("panel",box(Color("e8534a") if d<=5 else (Color("f2b04c") if d<=10 else Color("6fd36a")),9))
    rally_dur.text="%d / 20"%d
    # V111: the centre banner - repair prompt / progress, off-course countdown, checkpoint passed
    # (V113: no checkpoint notice any more)
    var warn=Color("8a2b22",.9);var calm=Color(INK,.82);var tone=calm;var fill=0.0;var fill_col=Color("6fd36a");var text=""
    if (d<=0 or car.flat>=0) and car.rank==0 and r.stage=="race":
        # V116 (the user): hold the LEFT button; while someone holds it the seconds show again
        fill=car.repair/(3.0 if d>0 else 6.0)
        if car.repair>0:text=("补胎 %.1f / 3 秒" if d>0 else "修车 %.1f / 6 秒")%car.repair
        else:text="长按左键进行补胎" if d>0 else "长按左键进行维修";tone=warn
    elif float(car.lost)>.3 and car.rank==0:
        tone=warn;text="离开赛道了！%d 秒内开回路上，不然送回检查点"%int(ceil(5.0-float(car.lost)));fill=float(car.lost)/5.0;fill_col=Color("f2b04c")
    if text!="":
        rally_repair.visible=true;rally_repair_text.text=text
        rally_repair.add_theme_stylebox_override("panel",box(tone,16))
        rally_repair_fill.size.x=596.0*clampf(fill,0,1);rally_repair_fill.visible=fill>0
        rally_repair_fill.add_theme_stylebox_override("panel",box(fill_col,6))

# ---------------------------------------------------------------- results / scoreboard
func rank_row(parent:Node,pos:Vector2,size:Vector2,big:bool)->Dictionary:
    var row=Panel.new(); row.position=pos; row.size=size; row.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(row)
    var d=size.y-16
    var badge=Panel.new(); badge.position=Vector2(10,(size.y-d*.8)/2); badge.size=Vector2(d*.8,d*.8); badge.mouse_filter=Control.MOUSE_FILTER_IGNORE; row.add_child(badge)
    var rank=label(badge,"",Vector2(0,-2),badge.size,int(d*.36),INK,"black"); rank.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; rank.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var av=avatar(row,Vector2(20+d*.8,8),d)
    var x=32+d*1.8
    var nick=label(row,"",Vector2(x,0),Vector2(size.x-x-200,size.y),26 if big else 20,CREAM,"black"); nick.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var delta=label(row,"",Vector2(size.x-210,0),Vector2(90,size.y),18 if big else 15,MINT,"black"); delta.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; delta.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var score=label(row,"",Vector2(size.x-114,0),Vector2(100,size.y),30 if big else 22,GOLD,"black"); score.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; score.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    return {"panel":row,"badge":badge,"rank":rank,"avatar":av,"name":nick,"delta":delta,"score":score}
func fill_ranks(rows:Array,with_delta:bool):
    var list=game.players.values(); list.sort_custom(func(a,b):return a.score>b.score)
    var place=0; var last=-1
    for i in rows.size():
        var r=rows[i]; r.panel.visible=i<list.size()
        if i>=list.size():continue
        var p=list[i]
        if p.score!=last:place=i+1; last=p.score
        var me=p.pid==game.local_id()
        r.panel.add_theme_stylebox_override("panel",box(Color(GOLD,.14) if me else Color(1,1,1,.05),16,Color(GOLD,.7) if me else Color(0,0,0,0),2))
        r.rank.text=str(place)
        r.badge.add_theme_stylebox_override("panel",box([GOLD,Color("dfe4ee"),Color("e59a62")][place-1] if place<=3 else Color(1,1,1,.2),int(r.badge.size.x/2)))
        set_avatar(r.avatar,p.character_id,p.nickname,GOLD if place==1 else Color(1,1,1,.2))
        r.name.text=p.nickname+("" if p.alive or game.phase!="playing" else "   · 观战")
        r.score.text=str(p.score)
        var gain=p.score-int(round_start_scores.get(p.pid,p.score))
        r.delta.text="+%d"%gain if with_delta and gain>0 else ""
func build_results():
    results=layer()
    results_backdrop=backdrop(results,"xiaobai_living_room",3.4,.5,.03)
    result_kicker=label(results,"",Vector2(130,52),Vector2(1100,34),22,GOLD,"black",6)
    result_title=label(results,"",Vector2(124,82),Vector2(1200,100),66,CREAM,"black",16)
    result_sub=label(results,"",Vector2(132,182),Vector2(1180,34),21,MUTED,"bold",5)
    var card=panel(results,Vector2(120,240),Vector2(1200,510))
    for i in 12:result_rows.append(rank_row(card,Vector2(20+int(i/6)*590,20+(i%6)*80),Vector2(570,70),true))
    result_next=label(results,"",Vector2(130,790),Vector2(800,40),22,CREAM,"black",8)
    button(results,"返回房间",Vector2(970,772),Vector2(350,74),func():game.return_lobby(),true).name="BackLobby"
func build_scores():
    scores=layer()
    var dim=ColorRect.new(); dim.color=Color(INK,.45); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dim.mouse_filter=Control.MOUSE_FILTER_IGNORE; scores.add_child(dim)
    var card=panel(scores,Vector2(370,110),Vector2(700,690)); card.name="Card"
    label(card,"积分榜",Vector2(30,18),Vector2(400,50),34,GOLD,"black")
    for i in 12:scoreboard_rows.append(rank_row(card,Vector2(20,78+i*50),Vector2(660,46),false))
func show_result(final:bool):
    show_phase("ended" if final else "results")
    results_backdrop.texture=load("res://assets/loading/%s.jpg"%map_key(game.map_name))
    result_kicker.text="比赛结束" if final else "第 %d / 8 回合  ·  %s"%[game.round_number,Rules.MODE_NAMES[game.mode]]
    result_title.text=game.winner_names()+"！" if final else game.result_reason
    result_title.add_theme_color_override("font_color",GOLD if final else CREAM)
    result_sub.text="总分最高的获胜，同分并列" if final else "本回合得分已经加进总分，下回合所有人重新上场"
    fill_ranks(result_rows,not final)
    results.get_node("BackLobby").visible=final and game.is_host()
func ranking()->String:
    var list=game.players.values(); list.sort_custom(func(a,b):return a.score>b.score)
    var out=""; var rank=0
    for p in list:
        rank+=1; out += "%02d     %-12s     %3d 分    %s\n" % [rank,p.nickname,p.score,"" if p.alive else "观战"]
    return out

# ---------------------------------------------------------------- pause / settings
func build_pause():
    pause_menu=layer()
    var dim=ColorRect.new(); dim.color=Color(INK,.62); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dim.mouse_filter=Control.MOUSE_FILTER_STOP; pause_menu.add_child(dim)
    var card=panel(pause_menu,Vector2(510,170),Vector2(420,560))
    label(card,"暂停",Vector2(34,26),Vector2(300,70),52,CREAM,"black",12)
    pause_note=label(card,"联机对局不会停，别离开太久",Vector2(36,100),Vector2(360,30),17,MUTED)
    button(card,"继续游戏",Vector2(34,160),Vector2(352,72),func():game.toggle_pause(),true)
    button(card,"切换第一 / 第三人称（V）",Vector2(34,252),Vector2(352,62),func():game.toggle_view())
    button(card,"设置",Vector2(34,332),Vector2(352,62),func():open_settings())
    pause_leave=button(card,"离开房间",Vector2(34,452),Vector2(352,62),func():game.leave_game(),false,"danger")
func slider(parent:Node,y:float,title:String,lo:float,hi:float,step:float,value:float,fmt:Callable,changed:Callable):
    var l=label(parent,title+"   "+fmt.call(value),Vector2(40,y),Vector2(560,30),19,CREAM,"black")
    var s=HSlider.new(); s.position=Vector2(40,y+38); s.size=Vector2(560,28); s.min_value=lo; s.max_value=hi; s.step=step; s.value=value; parent.add_child(s)
    s.value_changed.connect(func(v):l.text=title+"   "+fmt.call(v); changed.call(v); settings.save("user://settings.cfg"))
func build_settings():
    settings_layer=layer()
    var dim=ColorRect.new(); dim.color=Color(INK,.7); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dim.mouse_filter=Control.MOUSE_FILTER_STOP; settings_layer.add_child(dim)
    var card=panel(settings_layer,Vector2(400,40),Vector2(640,820))
    label(card,"设置",Vector2(40,24),Vector2(300,64),44,CREAM,"black",12)
    choice_row(card,108,"画质",["流畅","标准","精细"],game.graphics_quality,func(i):game.apply_graphics(i);settings.set_value("display","quality",i))
    choice_row(card,218,"窗口模式",["窗口","无边框全屏"],game.window_mode,func(i):game.apply_window_mode(i);settings.set_value("display","window",i))
    slider(card,330,"视野",65,100,1,game.view_fov,func(v):return "%d°"%v,func(v):game.view_fov=v;settings.set_value("display","fov",v))
    slider(card,420,"鼠标灵敏度",.3,2,.05,game.mouse_sensitivity,func(v):return "%.2f"%v,func(v):game.mouse_sensitivity=v;settings.set_value("controls","sensitivity",v))
    slider(card,510,"脚步音量",0,1,.05,game.step_volume,func(v):return "%d%%"%int(round(v*100)),func(v):game.step_volume=v;settings.set_value("audio","steps_v5",v))
    slider(card,600,"哈气音量",0,1,.05,game.hiss_volume,func(v):return "%d%%"%int(round(v*100)),func(v):game.hiss_volume=v;settings.set_value("audio","hiss_v5",v))
    button(card,"完成",Vector2(160,720),Vector2(320,70),func():settings_layer.hide(),true)
    settings_layer.hide()
func choice_row(card:Control,y:float,title:String,names:Array,current:int,picked:Callable):
    ## A titled row of toggle buttons (one selected); picking one applies it and saves the settings.
    label(card,title,Vector2(40,y),Vector2(300,30),19,CREAM,"black")
    var group=ButtonGroup.new();var w=(560.0-14*(names.size()-1))/names.size()
    for i in names.size():
        var b=Button.new(); b.text=names[i]; b.position=Vector2(40+i*(w+14),y+38); b.size=Vector2(w,58); b.toggle_mode=true; b.button_group=group; card.add_child(b)
        b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        var on=box(GOLD,16,GOLD_DARK,0,6,6); var off=box(Color("3b3060"),16,Color("221a3e"),0,6,6)
        b.add_theme_stylebox_override("pressed",on); b.add_theme_stylebox_override("hover_pressed",on); b.add_theme_stylebox_override("normal",off); b.add_theme_stylebox_override("hover",box(Color("4a3d78"),16,Color("221a3e"),0,6,6))
        b.add_theme_color_override("font_pressed_color",INK); b.add_theme_color_override("font_hover_pressed_color",INK)
        b.button_pressed=i==current
        b.pressed.connect(func():picked.call(i);settings.save("user://settings.cfg"))
func open_settings():settings_layer.show()
func toast(text:String):
    toast_label.text=text
    get_tree().create_timer(2.0).timeout.connect(func():if toast_label.text==text:toast_label.text="")

# ---------------------------------------------------------------- phases
func show_phase(phase:String):
    for c in [menu,training_layer,lobby,select,cover,results,hud,pause_menu,scores,settings_layer]:c.hide()
    match phase:
        "menu":menu.show(); refresh_character()
        "lobby":lobby.show()
        "select":
            select.show()
            var p=game.local_player()
            select_pick=p.character_id if p else game.selected_character
            select_stage.set_character(select_pick); show_pick()
        "loading":cover.show()
        "playing":
            hud.show()
            pause_note.text="训练营不计时，逛够了就离开" if game.training else "联机对局不会停，别离开太久"
            pause_leave.text="离开训练营" if game.training else "离开房间"
            if game.phase=="playing" and round_start_scores.get("_round",-1)!=game.round_number:
                round_start_scores={"_round":game.round_number}
                for x in game.players.values():round_start_scores[x.pid]=x.score
        "results","ended":results.show()
    # Only the visible turntable renders; portraits render once.
    menu_stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS if phase=="menu" else SubViewport.UPDATE_DISABLED
    select_stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS if phase=="select" else SubViewport.UPDATE_DISABLED
    host_card.hide(); join_card.hide()
    toast_label.text=""

func refresh():
    match game.phase:
        "lobby":refresh_lobby()
        "select":refresh_select()
        "loading":refresh_cover()
        "playing":refresh_hud()
        "results":
            result_next.text="下一回合  %d  秒后开始"%int(ceil(maxf(0,game.phase_time))) if game.round_number<8 else "最后结算马上公布"
        "ended":
            result_next.text="" if game.is_host() else "等待房主返回房间…"
    if scores.visible:
        fill_ranks(scoreboard_rows,false)
        # Card hugs the player count, centred on screen.
        var card:Panel=scores.get_node("Card"); card.size.y=96+game.players.size()*50; card.position.y=(900-card.size.y)/2

func _process(_dt):
    if is_instance_valid(dark_red):
        # V89 mode 9: the red edge when hit, the white-out when a C4 goes off.
        dark_hurt=move_toward(dark_hurt,0.0,_dt*2.2);dark_white=move_toward(dark_white,0.0,_dt*.55)
        dark_red.color=Color(.75,0,0,.38*dark_hurt);dark_red.visible=dark_hurt>0
        dark_flash.color=Color(1,.97,.9,minf(1.0,dark_white*1.4));dark_flash.visible=dark_white>0
    if not is_instance_valid(skill_overlay):return
    skill_notice.text=""
