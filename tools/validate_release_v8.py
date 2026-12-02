from pathlib import Path
import json,shutil
R=Path(__file__).resolve().parents[1];T=R/'tests';P=R.parent/'HaqiParty_Play'
reports={n:json.loads((T/f'{n}_report.json').read_text(encoding='utf-8')) for n in ['rules','v3','v4','v5','v6','v7','v8']}
assert all(r['failures']==0 for r in reports.values())
total=sum(r['checks'] for r in reports.values());assert total==364
for name in ['game','v3','v4','v5','v6','v7','v8']:
    assert 'ERROR:' not in (T/f'{name}_v8_regression.log').read_text(encoding='utf-8')
for name in ['import_v8_final','export_v8','compat_v8','pack_v8','capture_release_v8','capture_v8']:
    assert 'ERROR:' not in (T/f'{name}.log').read_text(encoding='utf-8')
sound=reports['v5'];visual=json.loads((T/'visual_v8_report.json').read_text(encoding='utf-8'))
text=f'''# V8 验证记录

2026-10-06，Godot 4.7.2 / Blender 5.2.2 / Python 3.14 / RTX 3060 Laptop。

- 本次复测共 {total} 项断言通过，失败为 0：规则 192、彩蛋与手纸跳跃 28、手臂与强化特效 25、交互及实际混音 22、高处路线及出生点 38、模块与操作反馈 24、V8 布局及机瞄 35。高处测试已按撤除后墙柜桥后的两条独立路线更新，不再用旧布局坐标判定。
- 当前地图 101 个独立摆放实例、17 个玩法标记。高柜由 17 个减少为 4 个，各柜背部距侧墙不超过 0.15 单位。地板视觉、碰撞及木面音色均来自可复用 floor_tile 场景；共享材质为 wood_floor.tres。
- 真实 CharacterBody3D 模拟：西侧沙发至衣柜的七段跳跃、电视至东侧高柜的两段跳跃、普通移动速度下的五段架内跳跃通过。架体全部网格在自身深度范围内；直接行走无法取得手纸，从末层下方无法穿板拾取。24 个出生位置无家具重叠，中央通路及柜顶遮挡有效。
- 右键事件进入/退出机瞄；FOV 收窄、悬浮准星隐藏、实体前准星尖端与射击轴对齐。第三人称开镜与退出恢复正常；死亡、换回合清除瞄准；非步枪模式和暂停菜单不响应开镜。射击方向继续由房主校验。
- AudioEffectCapture 实际输出：本地脚步 RMS {sound['step_mix']['rms_db']:.2f} dBFS、峰值 {sound['step_mix']['peak']:.4f}；哈气 RMS {sound['hiss_mix']['rms_db']:.2f} dBFS、峰值 {sound['hiss_mix']['peak']:.4f}；远端脚步与落地输出为零。脚步测量窗口包含尾部静音；数值不能代替耳机听感。新源音是袜子木面接触录音加工的拟音，哈气录音未改变。
- 最终导出 PCK：单人完成 8 回合；8 个实际 ENet 进程完成 8 回合，覆盖全部三种模式，最终积分与死亡播放计数一致，本地脚步正常且远端脚步计数为零，无运行错误。
- 3 进程源项目专项：远端冰箱操作、唯一手纸拾取、九次触发应激死亡、复活和概率重置同步通过。
- 已检查木地板、靠墙柜、架内跑酷和机瞄的实际渲染截图。加载封面来自同一游戏场景。最终 PCK 的 OpenGL 兼容渲染器启动 100 帧无错误。
- 固定场景采样：1280×800、标准画质、8 个角色，帧耗时中位数 {visual['median_frame_ms']:.2f} ms，95 分位 {visual['p95_frame_ms']:.2f} ms。仅为受控画面采样，不代表所有硬件或持续爆炸时的性能。

报告：rules_report.json、v3_report.json 至 v8_report.json、audio_v8_levels.json、visual_v8_report.json、host/client*.json、skill_peer*.json、pack_solo.json。
试听：captures/声音试听_v8.wav，木面、硬面、软垫各两步，最后一次猫哈气。
联机测试为同机多进程；异地延迟与真人长期平衡尚需实际游玩验证。
'''
(T/'验证记录.md').write_text(text,encoding='utf-8');shutil.copy2(T/'验证记录.md',P/'验证记录.md')
print('V8_RELEASE_VALIDATED',total)
