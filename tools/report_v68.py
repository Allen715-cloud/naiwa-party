from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V68'; (dst / '新版V68').mkdir(parents=True, exist_ok=True)
shots = [(cap / 'v68_fountain.png', '洗浴中心：奶蛙雕像的水流现在是流动的粒子水流，按重力落进池子，落点有水花、水波和水雾，还有流水声'),
         (cap / 'v68_fountain_close.png', '水流近景'),
         (cap / 'v68_wade_front.png', '水池加深到 1.2：耄耋的肩膀和脖子在水下，脸露出水面（原来 1.1）'),
         (cap / 'v68_wade_naifrog.png', '奶蛙站在池里大约到胸口'),
         (cap / 'v68_wade_move.png', '在水里走：身体周围一圈水线，走动时有小水花和水波'),
         (cap / 'v68_splash.png', '跳进水里：一圈水花、白色水沫和水波（从越高的地方跳下水花越大）'),
         (cap / 'v68_park_fountain.png', '游乐园湖心岛的奶蛙雕像也换成流动水流，转了 45 度，水落进湖里不落到桥上'),
         (cap / 'v68_depot_docks.png', '快递分拣中心：收货门前的光柱删掉了'),
         (cap / 'v68_depot_stairs.png', '卸货台两侧楼梯：碰撞改成平滑斜面，不会卡脚'),
         (R / 'assets/loading/depot.jpg', '加载画面（4 队时）：中间 3 号门「暂停收货」——2 队、4 队时为了左右对称关着'),
         (cap / 'yomi_shrine_start_eye.png', '彼岸参道起点：小鸟居从每边 8 座减到 4 座'),
         (cap / 'yomi_shrine_overview.png', '彼岸参道俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'depot_loading.jpg'; shutil.copy2(src, dst / '新版V68' / name); imgs.append((f'新版V68/{name}', c))
water = json.loads((cap / 'water_v68.json').read_text(encoding='utf-8'))
ramp = json.loads((cap / 'depot_ramp_v68.json').read_text(encoding='utf-8'))
ZH = {"the bath pools cover 耄耋's shoulders and neck (about 1.0 / 1.1) and stop at its chin (about 1.25)": '水池深度：盖过耄耋的肩膀和脖子（约 1.0 / 1.1），到下巴（约 1.25）为止',
      "standing on the pool bed the water comes up past 耄耋's shoulders": '耄耋站在池底，水面高过肩膀',
      'the 奶蛙 fountain pours a particle stream (no frozen arc)': '奶蛙雕像喷出流动的水流（旧的固定水柱已删除）',
      'the stream lands in the big pool in front of the statue': '水流落在雕像前方的大池子里',
      'where it lands: splash, rings, mist and a looping pour sound': '落点有水花、水波、水雾和循环的流水声',
      'pools use the animated water shader': '水池用上会动的水面（波纹、反光）',
      'jumping into a pool throws a big splash': '跳进水池溅起大水花',
      'wading kicks up small splashes and a foam ring sits at the waterline': '在水里走有小水花，身体周围有一圈水线',
      'out of the water the ring goes': '出水后水线消失',
      'maodie walks out of every pool by its ramp': '耄耋能从每个水池的斜坡走出来（7 条斜坡）',
      'naifrog walks out of every pool by its ramp': '奶蛙能从每个水池的斜坡走出来（7 条斜坡）',
      'the park fountain pours into the lagoon, clear of the island and bridges': '游乐园的雕像水流落进湖里，不落在岛上和桥上',
      'the hidden 木头人 guardian over the cold pool is not solid in other modes': '其他模式里隐藏的木头人守卫不再有碰撞（原来挡在冷水池上方）',
      'maodie walks up the dock ramps from every side without getting stuck': '耄耋从各个方向走上卸货台斜坡都不卡（3 个斜坡 × 7 个起点 × 3 条路线）',
      'naifrog walks up the dock ramps from every side without getting stuck': '奶蛙从各个方向走上卸货台斜坡都不卡',
      'maodie walks up the side stairs onto the dock (no jumping)': '耄耋不用跳就能走上两侧楼梯（6 条路线）',
      'naifrog walks up the side stairs onto the dock (no jumping)': '奶蛙不用跳就能走上两侧楼梯'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
row = lambda label, good, data: f'<tr><td>{html.escape(label)}</td><td>{ok(good)}</td><td>{html.escape(data[:160])}</td></tr>'
table = ''.join(row(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in ramp + water)
fig = lambda p, cap_: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap_}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>V68 修整</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V68 — 速递卡人、光柱、鸟居、洗浴中心的水</h1>
<h2>快递分拣中心</h2>
<p><b>为什么会卡人：</b>卸货台斜坡两边扶手的碰撞体是一块倾斜的长方体，比看到的扶手更靠外、底端还伸出斜坡脚；斜坡边上的黄色路沿末端是一个 0.57 高的小台阶；扶手碰撞体正面是平的。所以从斜坡侧面、沿着扶手或者斜着走上去时，会被这几处顶住。两侧楼梯每一级都是实心台阶，偶尔也会卡脚。<br>
<b>改法：</b>扶手碰撞体改成贴着扶手、前端削尖的形状（侧面蹭到会滑开），路沿只保留外观、没有碰撞，楼梯碰撞改成一整块平滑斜面（外观还是台阶）。</p>
<p><b>中间「暂停收货」的门没有删：</b>它按队伍数量开关——1 队时只开中间这个门，3 队时开 1、3、5 号门；2 队（2、4 号门）和 4 队（1、2、4、5 号门）时为了左右对称它才关着。删掉的话 1 队和 3 队就没有居中、对称的收货门了。</p>
<p>每个收货门前的光柱已删除，队伍颜色的门框、门上的牌子和地上的箭头照常指路。</p>
<h2>彼岸参道</h2><p>起点两条小鸟居通道每边从 8 座减到 4 座（间隔加大），起点不再是一片红墙；掩护够用（木头人测试通过）。</p>
<h2>奶蛙洗浴中心</h2>
<p>固定的水柱删掉了，换成真正流动的水流：粒子从奶蛙嘴里喷出，按重力画出弧线落进池子，落点有水花、扩散的水波和水雾，旁边能听到循环的流水声。游乐园湖心岛的同款雕像也换了，并转 45 度让水落进湖里。</p>
<p>水池从 1.1 加深到 1.2（量过模型：耄耋的肩膀约 1.0、下巴约 1.25、眼睛约 1.6）。试过 1.45（只剩眼睛露出水面）和 1.3（水到嘴）都太深，1.2 是肩膀、脖子都在水下而脸完整露出的位置。出池斜坡跟着加长（4.5），漩涡池只留一条斜坡。</p>
<p>水的画面和声音：水面换成会动的水（两层波纹、斜看时的反光、闪光）；跳进水里溅起一圈大水花、白色水沫和两圈水波（越高跳下越大），声音是新做的入水声（扑通 + 水花 + 气泡）；在水里走有小水花、水波和一圈贴着身体的水线，划水声也换了新的。别人跳水你在旁边也能听到。</p>
<p>顺带修好：木头人的守卫在其他模式里是隐藏的，但它自带的碰撞体还在原地（洗浴中心正好在冷水池上方），奶蛙走到冷水池最里面会被看不见的东西挡住。现在守卫的碰撞只在木头人模式里存在。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c_) for p, c_ in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V68', all(r['ok'] for r in ramp + water), len(imgs))
