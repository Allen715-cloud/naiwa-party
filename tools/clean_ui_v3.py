from pathlib import Path
r=Path(__file__).resolve().parents[1]
p=r/'scripts/ui.gd'; s=p.read_text(encoding='utf-8')
remove=['HAQI PARTY  /  私人综艺现场','朋友是暂时的','脾气不大','导演提示','倒下的是这一轮']
s='\n'.join(line for line in s.splitlines() if not any(x in line for x in remove))+'\n'
for a,b in {
'01  /  千禧客厅':'小白客厅',
'8 个回合  /  3 种游戏  /  1—8 人\\n上一轮的倒霉蛋，下一轮也能翻盘。':'8 个回合  /  3 种游戏  /  1—8 人',
'鼠标右键   哈气   /   动作 + 声音':'被动哈气：贴身时有 15% 概率轻推',
'房间已就位':'房间', '演 员 名 单':'玩 家', '本期节目':'游戏模式','全员上场  →':'开始游戏  →',
'耄耋：右键哈气（当前无伤害）':'耄耋：被动哈气',
'千禧客厅  /  老家具，新恩怨':'小白客厅',
'HAQI PARTY  /  片场结算':'对局结算','本场杀青 · %s':'%s',
'休息一下？':'菜单','Space 跳跃  右键 哈气  Tab 积分':'Space 跳跃  E 拾取  Tab 积分',
'else:bomb_label.text="右键 哈气   %s" % ("%.1fs" % p.hiss_cd if p.hiss_cd>0 else "就绪")':'else:bomb_label.text="被动哈气"',
}.items():s=s.replace(a,b)
s=s.replace('            crosshair.visible=p.alive and not p.finished','''            if p.revive_wait>0:bomb_label.text="即将复活"
            elif p.alive and game.skills.can_pickup(p):bomb_label.text="E  拾取手纸"
            if p.buff_left>0:
                bottom_label.text="%s · %d 分   手纸强化 %.1fs\\n移速 +9%% · 免疫击退   哈气 %d/9 · 复活率 %d%%" % [p.nickname,p.score,p.buff_left,p.proc_count,roundi(Rules.revive_chance(p.proc_count)*100)]
            crosshair.visible=p.alive and not p.finished''')
p.write_text(s,encoding='utf-8')
p=r/'scripts/main.gd'; s=p.read_text(encoding='utf-8')
s=s.replace(' 离开了片场',' 离开房间').replace(' 把锅炖熟了',' 被炸弹淘汰').replace(' 没能及时甩锅',' 被炸弹淘汰')
p.write_text(s,encoding='utf-8')
p=r/'project.godot'; s=p.read_text(encoding='utf-8').replace('千禧客厅','小白客厅'); p.write_text(s,encoding='utf-8')
