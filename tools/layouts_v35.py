"""V35 map layouts: every chase map replanned around loops, hiding spots and the 123 lane;
攀登顶峰 rebuilt as a three-route tide tower. 曼巴烧烤摊 keeps its checked V33 layout.

Room: x in [-19.8, 19.8], z in [-25.8, 25.8]; 4 units = 1 m. Players: 耄耋 66 cm / 2.64 u,
奶蛙 76 cm / 3.04 u, crouched 1.95 u, capsule radius .47, jump rise <= 1.15 u.
123 lane: start z = 23, finish z = -21.3, guardian at (0, z = -23).
Run: python tools/layouts_v35.py  (writes tools/map_layouts_v35.json and prints the lint)
"""
import json, math, random, sys
random.seed(36)  # reproducible chair angles: the chase grid must not change between builds
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from layout_lint_v35 import lint

# Helpers and the market from the V33 layout file (market is unchanged).
src = (ROOT / 'tools/layouts_v33.py').read_text(encoding='utf-8')
head = src[:src.index('# ============================================================ 小白客厅')]
market = src[src.index('# ============================================================ 曼巴烧烤摊'):src.index('# ============================================================ 通宵网吧')]
ns = {'__file__': str(ROOT / 'tools/layouts_v33.py')}
exec(head, ns)
exec(market.replace('destination_stack(-10.6, -23.4, 0)', 'destination_stack(-10.6, -22.7, 0)').replace("item('box_stack', -6.5, -20.8, angle=-8)", "item('box_stack', -5.5, -19.8, angle=-8)"), ns)
maps = ns['maps']
for k in list(maps):
    if k != 'cat_night_market':
        del maps[k]
new, box, light, spot, route, shot, local, litter = (ns[k] for k in ('new', 'box', 'light', 'spot', 'route', 'shot', 'local', 'litter'))
_count = {}


def item(key, x, z, y=0, angle=0, scale=1, name=None, **extra):
    """Same as V33 but names are unique so the lint reads well."""
    if name is None:
        _count[key] = _count.get(key, 0) + 1
        name = key if _count[key] == 1 else '%s%d' % (key, _count[key])
    return ns['item'](key, x, z, y=y, angle=angle, scale=scale, name=name, **extra)


ns['item'] = ns['item']  # keep the original for the market


def m():
    return ns['m']


def wall(name, x0, z0, x1, z1, h=8.6, t=.3, mat='wallpaper'):
    """Axis-aligned partition wall from (x0, z0) to (x1, z1)."""
    if abs(z1 - z0) < 1e-6:
        box(name, [(x0 + x1) / 2, h / 2, z0], [abs(x1 - x0), h, t], mat)
    else:
        box(name, [x0, h / 2, (z0 + z1) / 2], [t, h, abs(z1 - z0)], mat)


def table_cluster(x, z, angle=0, chairs=True, route_it=False):
    item('dining_table', x, z, angle=angle)
    item('table_setting', x, z, y=3, angle=angle, support_top=3, zone='table')
    for a, b, rot in [(-1.5, 2.5, 180), (1.35, 2.65, 190), (-1.1, -2.55, 0)]:
        xx, zz = local(x, z, angle, a, b)
        item('chair' if chairs else 'stool', xx, zz, angle=angle + rot)
    xx, zz = local(x, z, angle, -3.6, 1.7)
    item('step_stool', xx, zz, angle=angle + 8)
    if route_it:
        pts = []
        for a, b, y in [(-3.6, 1.7, .95), (-1.5, 2.5, 1.8), (-1.5, 1.1, 3.0), (0, 0, 3.0)]:
            xx, zz = local(x, z, angle, a, b)
            pts.append([xx, y, zz])
        route(pts)


def destination(x, z, angle=0):
    ns['destination_stack'](x, z, angle)


exec((ROOT / 'tools/layout_home_v63.py').read_text(encoding='utf-8'))  # V63 rebuild (was layout_home_v36.py)

exec((ROOT / 'tools/layout_cafe_v67.py').read_text(encoding='utf-8'))  # V67 rebuild (was layout_cafe_v38.py)

exec((ROOT / 'tools/layout_spa_v60.py').read_text(encoding='utf-8'))  # V60 rebuild (was layout_bath_v37.py)

exec((ROOT / 'tools/layout_park_v61.py').read_text(encoding='utf-8'))  # V61 rebuild (was layout_park_v37.py)

exec((ROOT / 'tools/layout_arcade_v65.py').read_text(encoding='utf-8'))  # V65 rebuild (was layout_arcade_v38.py)

exec((ROOT / 'tools/layout_summit_v73.py').read_text(encoding='utf-8'))  # V73 冲冲榜 course rework (was layout_summit_v41.py)

exec((ROOT / 'tools/layout_glass_v47.py').read_text(encoding='utf-8'))

exec((ROOT / 'tools/layout_mart_v62.py').read_text(encoding='utf-8'))  # V62 rebuild (was layout_store_v55.py)

exec((ROOT / 'tools/layout_ice_v55.py').read_text(encoding='utf-8'))

exec((ROOT / 'tools/layout_icepl_v56.py').read_text(encoding='utf-8'))

exec((ROOT / 'tools/layout_depot_v57.py').read_text(encoding='utf-8'))

exec((ROOT / 'tools/layout_yomi_v58.py').read_text(encoding='utf-8'))

exec((ROOT / 'tools/layout_bbq_v66.py').read_text(encoding='utf-8'))  # V66 rebuild (replaces the V33 market layout above)

# ----------------------------------------------------------------------------- lint + write
skip = [('Stall_', ''),
        ('Wall shelf', 'Shelf post'), ('Hanging shelf', 'Shelf post'), ('Climbing', 'Climbing'), ('Partition', 'Partition'),
        ('stone_ramp', 'Beach'), ('stone_ramp', 'Tier'), ('beach_crate', 'beach_crate'), ('Octagon', 'Octagon'), ('mushroom_umbrella', 'beach_crate'), ('Ramp', ''), ('Shore slope', ''), ('island_peak', ''), ('Ladder tower', 'Station'), ('beach_crate', 'Station'), ('iron_stair', 'Stair landing')]
problems = lint({k: v for k, v in maps.items()}, skip)
for k, v in problems.items():
    print('LINT', k, len(v), v[:12])
path = ROOT / 'tools/map_layouts_v35.json'
path.write_text(json.dumps(maps, ensure_ascii=False, indent=2), encoding='utf-8')
print('LAYOUTS_V35', len(maps), sum(len(x['modules']) for x in maps.values()), sum(len(x['boxes']) for x in maps.values()))
