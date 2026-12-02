# ============================================================ 电玩城 (arcade) — V38
# 48 x 60 (was 40 x 52), a new design from the arcade set (tools/mapkit_arcade_v38.py).
#   south      entrance: token changers, 兑奖台 (速递 A), two 大头贴 photo booths
#   west       claw-machine wall (press E: prize balls fly out), coin pusher
#   east       fighting-game cabinets with stools, two racing simulators, boxing machine
#   north      three basketball lanes (run up to the hoop), dance stage (pads launch dancers)
#   centre     spinning VR pod ride, two air-hockey tables (moving puck), neon jump pads,
#              second prize counter (速递 B), neon pillars and benches as cover
new('arcade', 'arcade', 16)
m()['size'] = [24, 30]


def prize_route(x, z, angle=0):
    pts = []
    for a, y, b in [(-4.2, 1.0, 2.4), (-3.6, 2.0, 0.0), (-1.3, 3.0, -0.4), (1.0, 4.0, -1.2), (3.0, 4.0, -1.6)]:
        xx, zz = local(x, z, angle, a, b)
        pts.append([round(xx, 3), y, round(zz, 3)])
    route(pts)


# Entrance (south)
box('Entrance glass', [0, 4.6, 29.86], [7.0, 9.2, .06], 'glass', False)
box('Entrance arch', [0, 9.6, 29.8], [8.0, .8, .3], 'neon_pink', False)
item('prize_counter', -17.0, 25.0, angle=0); prize_route(-17.0, 25.0, 0)
item('token_machine', -9.5, 28.6, angle=180); item('token_machine', 9.5, 28.6, angle=180)
item('photo_booth', 13.5, 26.6, angle=180); item('photo_booth', 19.5, 26.6, angle=180)
item('arcade_bench', -2.5, 19.5, angle=0)
# West: claw-machine wall and the coin pusher
for z in (4.0, 7.2, 10.4, 13.6):
    item('claw_machine', -22.3, z, angle=90)
item('coin_pusher', -18.5, -6.0, angle=90)
item('arcade_bench', -15.5, 9.0, angle=90)
# East: fighting cabinets with stools, racing sims, boxing machine
for z in (-6.0, -3.2, -0.4, 2.4):
    item('fight_cabinet', 22.6, z, angle=-90); item('arcade_stool', 19.6, z)
item('racing_sim', 20.0, 9.5, angle=-90); item('racing_sim', 20.0, 16.0, angle=-90)
item('boxing_machine', 22.6, -14.0, angle=-90)
# North: basketball lanes and the dance stage
for x in (-21.0, -17.0, -13.0):
    item('basketball_machine', x, -24.0, angle=0)
item('dance_stage', 14.5, -25.0, angle=0)
# Centre: VR ride, air hockey, jump pads, prize counter B, pillars and benches
item('vr_ride', 0.0, 3.0)
item('hockey_table', -9.5, -11.5, angle=0); item('hockey_table', 9.5, -11.5, angle=0)
item('arcade_stool', -9.5, -8.6); item('arcade_stool', 9.5, -14.4)
item('jump_pad', -7.0, 16.0); item('jump_pad', 7.0, 16.0)
item('prize_counter', 13.5, -3.0, angle=90); prize_route(13.5, -3.0, 90)
for x, z in [(-6.5, -19.5), (6.5, -19.5), (-12.0, 1.0), (12.0, 13.0), (-4.0, 23.0)]:
    item('neon_column', x, z)
item('arcade_bench', 2.0, -20.0, angle=0)
box('Carpet', [0, .02, 0], [46, .03, 58], 'carpet', False)
# Entrance and lane: brighter so the 123 start line reads.
for x, z in [(-6, 20), (6, 20), (0, 12), (0, 26)]:
    light([x, 12.0, z], 'f0e6ff', 1.5, 15)
for x in (-12, 0, 12):
    for z in (-18, -4, 10, 23):
        light([x, 14.5, z], 'c8c2e8', 1.0, 16, shadow=(x, z) in [(0, -4), (-12, 10)])
for x, z, c in [(-20.5, 9.0, 'ff4fd8'), (20.0, -2.0, '3fd7ff'), (20.0, 12.7, '6dff9a'), (-17.0, -22.0, 'ffb04f'), (14.5, -22.0, 'ff5fd0'),
                (0.0, 3.0, '9a7bff'), (-9.5, -11.5, '4fffe1'), (9.5, -11.5, 'ffd04f'), (-17.0, 23.5, 'ffd27a'), (16.5, 25.0, 'ff7fc8')]:
    light([x, 6.5, z], c, 1.6, 11)
shot('overview', [36, 40, 44], [0, 2, 0]); shot('claw_wall', [-12, 3, 9], [-22, 4, 9]); shot('vr_hockey', [0, 4.5, 16], [0, 2, -6])
shot('basketball', [-10, 5, -12], [-17, 5, -24]); shot('dance', [5.5, 4.5, -16], [14.5, 3, -24]); shot('entrance', [0, 4, 18], [12, 4, 27])
shot('fight_row', [12, 3, 6], [22, 3.5, -2])
