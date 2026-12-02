"""Real ENet processes, one host plus eleven clients, run all eight rounds."""
import pathlib, subprocess, time, json, sys
root=pathlib.Path(__file__).resolve().parents[1]
godot=pathlib.Path(r'godot')
procs=[]; logs=[]
try:
    for i in range(12):
        name='host' if i==0 else f'client{i}'
        log=(root/'tests'/f'v24_{name}.log').open('w',encoding='utf-8'); logs.append(log)
        from_package='--pack' in sys.argv
        args=[str(godot),'--headless','--path',str(root.parent/'咪哈游_Play' if from_package else root)]
        if from_package:args+=['--main-pack','咪哈游.pck']
        args+=['--','--fast','--port=27918',f'--report={root / "tests" / ("v24_"+name+".json")}',f'--character={"naifrog" if i%2 else "maodie"}']
        args+=['--auto-host','--auto-start','--bots=0','--wait-players=12'] if i==0 else ['--auto-join','--exercise']
        procs.append(subprocess.Popen(args,stdout=log,stderr=subprocess.STDOUT,creationflags=subprocess.CREATE_NO_WINDOW))
        if i==0:time.sleep(.35)
    for p in procs:p.wait(timeout=130)
    reports=[json.loads((root/'tests'/f'v24_{"host" if i==0 else "client"+str(i)}.json').read_text(encoding='utf-8')) for i in range(12)]
    assert all(p.returncode==0 for p in procs), 'process failure'
    assert all(r['phase']=='ended' and r['round']==8 and r['players']==12 for r in reports), reports
    assert len(reports[0]['history'])==8
    assert set(r['mode'] for r in reports[0]['history'])=={0,1,2,3,4,5}
    assert set(r['map'] for r in reports[0]['history'])=={'小白客厅','奶蛙游乐园','通宵网吧','奶蛙洗浴中心','曼巴烧烤摊','攀登顶峰','电玩城'}
    assert all((r['mode']==4)==(r['map']=='攀登顶峰') for r in reports[0]['history'])
    assert {p['character'] for p in reports[0]['abilities'].values()}=={'maodie','naifrog'}
    assert reports[0]['laugh_casts']>0, 'frog client skills not exercised'
    assert all(r['scores']==reports[0]['scores'] for r in reports), 'scores diverged'
    assert all(r['party']==reports[0]['party'] for r in reports), 'mode state diverged'
    assert all(r['snapshots']>50 for r in reports[1:]), 'too few snapshots'
    assert reports[0]['input_messages']>100 and reports[0]['action_messages']>10, 'client inputs not exercised'
    assert reports[0]['death_effects']>0, 'death effects not exercised'
    assert all(r['death_effects']==reports[0]['death_effects'] for r in reports), 'death playback diverged or duplicated'
    for r in reports:
        assert all(count==0 for pid,count in r['footsteps'].items() if int(pid)!=r['local_peer']), 'remote footsteps played'
    assert all(r['footsteps'].get(str(r['local_peer']),0)>0 for r in reports[1:]), 'local footsteps not exercised'
    for f in (root/'tests').glob('v24_client*.log'):
        assert 'ERROR:' not in f.read_text(encoding='utf-8'), f
    assert not any(word in (root/'tests/v24_host.log').read_text(encoding='utf-8') for word in ['ERROR:','above the MTU'])
    print('PASS: 12 actual ENet peers, 8 rounds, every mode, identical final scores and death playback counts, no runtime errors')
finally:
    for p in procs:
        if p.poll() is None:p.terminate()
    for f in logs:f.close()

