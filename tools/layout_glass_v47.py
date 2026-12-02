# ============================================================ 玻璃桥 (glass bridge) — V47
# 16 x 57 corridor (V49: 6 rows, was 16 rows / 111 long). A start platform and a finish platform 12 units (3 m) above a dark pit,
# joined by 6 rows of paired glass panes (party_modes.gd: in a trap row one pane shatters
# under a player). Rows are 5.4 apart with 2.6 gaps: the next row is an easy jump, the one
# after is out of reach (a sprint jump carries about 6.8 units).
#   south  start platform (spawns), carpet, yellow edge trim
#   centre the bridge: steel frames and rails with LED strips under each column
#   north  finish platform in front of the olive end wall with the countdown screen
new('glass_bridge', 'glass', 30)
HX, HZ = 8, 28.5
TOP = 12.0
m()['size'] = [HX, HZ]
m()['start_y'] = TOP
ROWS, PITCH = 6, 5.4
PANE = [2.8, .16, 2.8]
COLS = [-2.2, 2.2]
ZS = HZ - 12                    # start platform front edge (16.5)
Z0 = ZS - 2.6 - PANE[2] / 2     # first row centre
ZL = Z0 - (ROWS - 1) * PITCH    # last row centre
ZE = ZL - PANE[2] / 2 - 2.6     # finish platform front edge (-18.5)
m()['special'].append(dict(kind='glass_bridge', rows=ROWS, pitch=PITCH, top=TOP, z0=Z0, pane=PANE, columns=COLS,
                           finish_z=ZE - 1.5, fall_y=TOP - 4.0, rail_z=[ZS, ZE]))

# Platforms: solid blocks from the pit floor up to TOP, carpeted, with a yellow lip.
for name, z0, z1 in [('Start platform', ZS, HZ - .2), ('Finish platform', -HZ + .2, ZE)]:
    box(name, [0, TOP / 2, (z0 + z1) / 2], [HX * 2 - .4, TOP, z1 - z0], 'bridge_wall')
    box(name + ' carpet', [0, TOP + .01, (z0 + z1) / 2], [HX * 2 - .1, .02, z1 - z0 - .1], 'bridge_carpet', False)
for z in (ZS, ZE):
    box('Edge trim', [0, TOP - .12, z], [HX * 2, .24, .24], 'yellow', False)
    box('Edge LED', [0, TOP - .34, z + (.13 if z > 0 else -.13)], [HX * 2, .07, .04], 'led_white', False)
# Finish deck: a raised coral-topped stage like a winners' podium in front of the end wall.
box('Finish deck', [0, TOP + .35, -HZ + 4.2], [7.0, .7, 4.0], 'bridge_carpet')
box('Finish deck rim', [0, TOP + .72, -HZ + 4.2], [7.3, .06, 4.3], 'yellow', False)
# Yellow skirting along both walls at platform height, and the long ceiling LED tubes.
for x in (-HX + .06, HX - .06):
    for z0, z1 in [(ZS, HZ), (-HZ, ZE)]:
        box('Skirting', [x, TOP + .3, (z0 + z1) / 2], [.08, .6, z1 - z0], 'yellow', False)
    box('Ceiling LED', [x - (.2 if x > 0 else -.2), 29.6, 0], [.12, .12, HZ * 2 - .4], 'led_white', False)
    box('Pit LED', [x - (.12 if x > 0 else -.12), TOP - .6, (ZS + ZE) / 2], [.06, .06, ZS - ZE], 'led_white', False)
for z in (-HZ + .2, HZ - .2):
    box('Ceiling LED', [0, 29.6, z], [HX * 2 - .4, .12, .12], 'led_white', False)
# End wall: olive panel, countdown screen (party_modes.gd writes the time), two small lamps.
box('End wall panel', [0, 21.0, -HZ + .24], [HX * 2 - .2, 18.0, .06], 'bridge_end', False)
box('Timer screen', [0, TOP + 9.0, -HZ + .32], [6.2, 3.4, .16], 'black', False)
box('Timer bezel', [0, TOP + 9.0, -HZ + .27], [6.6, 3.8, .06], 'iron', False)
m()['special'].append(dict(kind='marker', name='BridgeTimer', pos=[0, TOP + 9.0, -HZ + .45]))
for x in (-1.6, 1.6):
    box('Wall lamp', [x, TOP + 12.4, -HZ + .3], [.5, .5, .08], 'led_white', False)
box('Start wall panel', [0, 21.0, HZ - .24], [HX * 2 - .2, 18.0, .06], 'bridge_end', False)
# Light: cool corridor wash, warm on the finish, a dim glow down in the pit.
for z in (20, 6, -8, -22):
    light([0, 27.0, z], 'e8e4ff', 1.0, 22)
light([0, TOP + 6, -HZ + 6], 'ffe1b0', 1.6, 16, shadow=True)
spot([0, TOP + 16, -HZ + 22], [0, TOP + 7, -HZ], 'fff0d0', 3.0, 30, 38, shadow=False)
light([0, TOP + 6, HZ - 6], 'ffe1b0', 1.0, 14)
for z in (12, 0, -12):
    light([0, 3.0, z], '6a5bd6', .7, 16)
spot([0, 26.0, 10], [0, TOP, 0], 'f2f0ff', 2.2, 40, 34, shadow=True)
# The physics test leaps along the left column from the start edge to the finish platform.
route([[COLS[0], TOP, ZS + 1.0]] + [[COLS[0], TOP, Z0 - r * PITCH] for r in range(ROWS)] + [[COLS[0], TOP, ZE - 1.0]], kind='climb')
shot('overview', [14, 34, 40], [0, 8, 0]); shot('start', [0, TOP + 3.2, HZ - 3], [0, TOP + 1, 20])
shot('mid', [5.5, TOP + 4.5, 8], [0, TOP, -10]); shot('finish', [0, TOP + 3.2, -8], [0, TOP + 7, -HZ])
shot('pit', [6.5, TOP + 2, 14], [0, 0, 0])
