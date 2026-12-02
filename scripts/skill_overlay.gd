extends Control
var game
var pulse=0.0
var pickup=0.0
var empowered=false
var hit_confirm=0.0
func _ready():mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(dt):
    pulse=maxf(0,pulse-dt); pickup=maxf(0,pickup-dt);hit_confirm=maxf(0,hit_confirm-dt)
    var p=game.local_player()
    visible=game.phase=="playing" and p!=null and p.alive
    empowered=p!=null and p.alive and p.buff_left>0
    queue_redraw()
func _draw():
    var s=get_viewport_rect().size; var center=s*.5
    if hit_confirm>0:
        for sign_x in [-1,1]:
            for sign_y in [-1,1]:draw_line(center+Vector2(sign_x,sign_y)*8,center+Vector2(sign_x,sign_y)*15,Color(1,.92,.74,hit_confirm/.18),2,true)
    if empowered:
        # Peripheral raised-fur silhouette; never obscure the center / aiming area.
        for side in [-1,1]:
            var x=0.0 if side==1 else s.x
            for i in range(16):
                var y=s.y*(.23+i*.043); var length=13+(i*17%27)
                draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+side*length,y+19),Vector2(x,y+39)]),Color(1,.69,.25,.23))
        draw_line(Vector2(0,s.y-3),Vector2(s.x,s.y-3),Color(1,.65,.22,.65),3)
    if pulse>0:
        var k=pulse/.65
        draw_arc(center,36+(1-k)*29,-.8,2.4,40,Color(1,.77,.34,k),3,true)
        for i in range(3):
            var a=center+Vector2(48+i*11,-39)
            draw_line(a,a+Vector2(-24,39),Color(1,.87,.6,k),3,true)
    if pickup>0:
        draw_arc(center,80+(1-pickup/1.1)*150,0,TAU,80,Color(1,.74,.3,pickup/1.1*.7),4,true)
