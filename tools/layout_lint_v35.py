"""Fast footprint lint for layouts (no Godot): overlapping solid collision boxes and pieces
outside the 40 x 52 room. Uses tools/module_sizes_v35.json (collision AABBs per module)."""
import json, math
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
SIZES = json.loads((ROOT / 'tools/module_sizes_v35.json').read_text(encoding='utf-8'))
NO_SOLID = {'drain', 'paper_pile', 'table_setting', 'prep_board', 'plate_stack', 'condiment_rack', 'pot', 'hanging_lantern', 'launch',
            'food_0', 'food_1', 'food_2', 'food_3', 'food_4', 'food_5', 'wheel_cabin'}


def obb(cx, cz, hx, hz, ang):
    q = math.radians(ang)
    c, s = math.cos(q), math.sin(q)
    # Godot rotation.y by ang: local (x, z) -> world (x c + z s, -x s + z c)
    return [(cx + x * c + z * s, cz - x * s + z * c) for x, z in ((-hx, -hz), (hx, -hz), (hx, hz), (-hx, hz))]


def sat(a, b):
    for poly in (a, b):
        for i in range(4):
            x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % 4]
            nx, nz = z2 - z1, x1 - x2
            pa = [nx * x + nz * z for x, z in a]; pb = [nx * x + nz * z for x, z in b]
            ln = math.hypot(nx, nz)
            if max(pa) <= min(pb) + .04 * ln or max(pb) <= min(pa) + .04 * ln:
                return False
    return True


def solid_boxes(m):
    out = []
    for d in m['modules']:
        k = d['key']
        if k in NO_SOLID or 'support_top' in d or k not in SIZES:
            continue
        s = SIZES[k]; sc = d.get('scale', 1)
        lo, hi = s['col_min'], s['col_max']
        if hi[0] - lo[0] <= 0:
            continue
        cxl, czl = (lo[0] + hi[0]) / 2 * sc, (lo[2] + hi[2]) / 2 * sc
        q = math.radians(d['angle'])
        wx = d['pos'][0] + cxl * math.cos(q) + czl * math.sin(q)
        wz = d['pos'][2] - cxl * math.sin(q) + czl * math.cos(q)
        y0, y1 = d['pos'][1] + lo[1] * sc, d['pos'][1] + hi[1] * sc
        out.append((d['name'], obb(wx, wz, (hi[0] - lo[0]) / 2 * sc, (hi[2] - lo[2]) / 2 * sc, d['angle']), y0, y1))
    for b in m['boxes']:
        if not b.get('solid', True):
            continue
        p, s = b['pos'], b['size']
        out.append((b['name'], obb(p[0], p[2], s[0] / 2, s[2] / 2, b.get('angle', 0)), p[1] - s[1] / 2, p[1] + s[1] / 2))
    return out


def lint(maps, skip_pairs=()):
    problems = {}
    for key, m in maps.items():
        boxes = solid_boxes(m); bad = []
        hx, hz = m.get('size', [20, 26])
        for i in range(len(boxes)):
            n1, p1, a0, a1 = boxes[i]
            for x, z in p1:
                if abs(x) > hx - .18 or abs(z) > hz - .18:
                    bad.append(('OUT', n1)); break
            for j in range(i + 1, len(boxes)):
                n2, p2, b0, b1 = boxes[j]
                if a1 <= b0 + .03 or b1 <= a0 + .03:
                    continue
                if any(s in n1 and t in n2 or s in n2 and t in n1 for s, t in skip_pairs):
                    continue
                if sat(p1, p2):
                    bad.append((n1, n2))
        problems[key] = bad
    return problems
