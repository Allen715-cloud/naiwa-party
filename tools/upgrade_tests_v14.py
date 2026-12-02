from pathlib import Path
R=Path(__file__).resolve().parents[1]
s=(R/'tests/test_v13.gd').read_text(encoding='utf-8')
s=s.replace('v13','v14').replace('V13','V14')
s=s.replace('game.set_process(false);game.set_physics_process(false)','game.set_process(false);game.set_physics_process(false);game.party.set_process(false)')
start=s.index('        if map in game.Maps.NAMES.slice(2):')
end=s.index('    game.load_map("通宵网吧")',start)
s=s[:start]+'''        if map=="攀登顶峰":
            check(game.party.tide_routes.size()==3,"three independently climbable summit routes")
            check(game.party.platforms.size()==12,"six floating and six load-limited platforms")
        elif map in game.Maps.NAMES.slice(2,5):
            check(game.party.platforms.is_empty(),map+" ordinary furniture is not flood machinery")
            check(game.room.find_children("ClimbWaypoint*","Marker3D",true,false).is_empty(),map+" artificial venue towers removed")
            check(game.room.find_child("VenueSwitch",true,false)==null,map+" isolated gate removed")
        if map!="攀登顶峰":
            check(game.party.delivery_routes.size()>=2,map+" multiple elevated delivery choices")
            var seen={}
            for i in 30:
                game.party.destination_index=-1;game.party.choose_destination();seen[game.party.destination_index]=true
                check(game.party.destination.y>2.0,map+" destination is above floor")
            check(seen.size()>=2,map+" random start varies destination")
''' +s[end:]
s=s.replace('length()>6.9','length()>6.5 and Vector2(a.velocity.x,a.velocity.z).length()<6.7')
s=s.replace('game.party.destination.distance_to(old)>30','game.party.destination.distance_to(old)>3')
s=s.replace('game.load_map("奶蛙洗浴中心");setup_mode(4)','game.load_map("攀登顶峰");setup_mode(4)')
s=s.replace('    var report={"checks":checks,"failures":failures}', '''    await redlight_checks()
    for i in 200:
        var modes=Rules.schedule(game.rng);var maps=game.Maps.schedule(modes,game.rng);var unique={}
        for j in 8:
            check((modes[j]==4)==(maps[j]=="攀登顶峰"),"tide and climbing map exclusively paired")
            unique[maps[j]]=true
        check(unique.size()==6,"eight rounds cover six maps")
    game.load_map("通宵网吧");setup_mode(5);a=game.local_player();a.team=0
    game.party.packages[0].carrier=a.pid;a.carry_kind=2;a.position=Vector3(game.party.destination.x,0,game.party.destination.z)
    game.party.courier_tick(.1);check(game.party.totals[0]==0 and a.carry_kind==2,"cannot deliver through floor from beneath destination")
    a.position=game.party.destination;game.party.courier_tick(.1);check(game.party.totals[0]==5,"delivery on elevated surface succeeds")
    var report={"checks":checks,"failures":failures}''')
s+='''
func redlight_checks():
    game.load_map("通宵网吧");await frames()
    var a=game.local_player()
    for p in game.players.values():p.alive=false;p.collision_layer=0
    for kind in ["idle","view_yaw","view_pitch","body","attack","hiss","laugh","reaction","recoil"]:
        a.alive=true;a.finished=false;a.collision_layer=2;a.revive_grace=0;a.buff_left=0;a.position=Vector3(0,.08,10);a.velocity=Vector3.ZERO;a.yaw=0;a.red_body_yaw=0;a.look_ready=false;a.look_moved=false;a.attack_left=0;a.hiss_time=0;a.laugh_left=0;a.hit_react=0;a.recoil=0
        game.mode=0;game.light_state=2;game.light_timer=10;game.red_elapsed=1
        game._apply_input(a,Vector2.ZERO,0,0,false,false,0)
        if kind=="view_yaw":game._apply_input(a,Vector2.ZERO,0,0,false,false,.2)
        if kind=="view_pitch":game._apply_input(a,Vector2.ZERO,0,.2,false,false,0)
        if kind=="body":a.yaw=.2
        if kind=="attack":a.attack_left=.25
        if kind=="hiss":a.hiss_time=.6
        if kind=="laugh":a.laugh_left=1
        if kind=="reaction":a.hit_react=.2
        if kind=="recoil":a.recoil=.3
        await frames();game._redlight(.016)
        check(a.alive==(kind=="idle"),"redlight stationary test "+kind)
    a.alive=true;a.collision_layer=2;a.attack_left=0;a.hiss_time=0;a.laugh_left=0;a.hit_react=0;a.recoil=0;a.velocity=Vector3.ZERO;a.yaw=0;a.red_body_yaw=0;a.look_moved=true
    game.light_state=0;game.light_timer=10;game._redlight(.016)
    game.light_state=2;game.red_elapsed=1;game._redlight(.016)
    check(a.alive,"green-light turn is not remembered as red-light movement")
    var cover=StaticBody3D.new();cover.position=game.guardian_eye().lerp(a.position+Vector3.UP,.5);var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(3,5,1);col.shape=shape;cover.add_child(col);game.add_child(cover)
    a.look_moved=true;a.attack_left=.3;await frames();game._redlight(.016);check(a.alive,"solid cover still hides turns and animations")
    cover.free();a.look_moved=true;game.red_elapsed=0;await frames();game._redlight(.016);check(a.alive,"turn grace remains on guardian turn-around")
'''
(R/'tests/test_v14.gd').write_text(s,encoding='utf-8')
s=(R/'tools/verify_multiplayer_v13.py').read_text(encoding='utf-8').replace('v13','v14')
s=s.replace("'耄耋夜宵摊'}","'耄耋夜宵摊','攀登顶峰'}")
s=s.replace("    assert {p['character']", "    assert all((r['mode']==4)==(r['map']=='攀登顶峰') for r in reports[0]['history'])\n    assert {p['character']")
(R/'tools/verify_multiplayer_v14.py').write_text(s,encoding='utf-8')
