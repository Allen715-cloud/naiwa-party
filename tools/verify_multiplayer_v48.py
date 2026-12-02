"""V48: real ENet processes (host + 3 clients + 2 bots) go through character select, then all 8 rounds.
Each human locks the character given on its command line through the select RPC; bots pick on their own.
Run: python tools/verify_multiplayer_v48.py [--pack]"""
import pathlib, subprocess, time, json, sys
root = pathlib.Path(__file__).resolve().parents[1]
godot = pathlib.Path(r'godot')
names = ['host', 'client1', 'client2', 'client3']
chars = ['maodie', 'naifrog', 'maodie', 'naifrog']
procs = []; logs = []
try:
    for i, name in enumerate(names):
        log = (root / 'tests' / f'v48_{name}.log').open('w', encoding='utf-8'); logs.append(log)
        from_package = any(a.startswith('--pack') for a in sys.argv)
        args = [str(godot), '--headless', '--path', str(root.parent / '奶蛙派对_Play' if from_package else root)]
        if from_package: args += ['--main-pack', next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--pack=')), '奶蛙派对.pck')]
        args += ['--', '--fast', '--port=28048', f'--report={root / "tests" / ("v48_" + name + ".json")}', f'--character={chars[i]}']
        first = next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--first-mode=')), None)  # V57: force round 1's mode
        args += ['--auto-host', '--auto-start', '--bots=2', '--wait-players=6'] + ([f'--mode={first}'] if first else []) if i == 0 else ['--auto-join', '--exercise']
        procs.append(subprocess.Popen(args, stdout=log, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW))
        if i == 0: time.sleep(.35)
    for p in procs: p.wait(timeout=150)
    reports = [json.loads((root / 'tests' / f'v48_{n}.json').read_text(encoding='utf-8')) for n in names]
    assert all(p.returncode == 0 for p in procs), 'process failure'
    assert all(r['phase'] == 'ended' and r['round'] == 8 and r['players'] == 6 for r in reports), reports
    assert len(reports[0]['history']) == 8
    modes = [r['mode'] for r in reports[0]['history']]
    assert len(set(modes)) >= (7 if first else 8) and set(modes) <= set(range(11)), modes  # 10 modes dealt (V89), 8 different per match; V108: 车车爆 (10) only when forced
    if first: assert modes[0] == int(first), modes
    # The character each human locked in select is the one it played all match, on every peer.
    for i, r in enumerate(reports):
        own = r['abilities'][str(r['local_peer'])]['character']
        assert own == chars[i], (names[i], own)
        assert {k: v['character'] for k, v in r['abilities'].items()} == {k: v['character'] for k, v in reports[0]['abilities'].items()}, 'characters diverged'
    assert all(r['scores'] == reports[0]['scores'] for r in reports), 'scores diverged'
    for n in names:
        text = (root / 'tests' / f'v48_{n}.log').read_text(encoding='utf-8')
        assert 'SCRIPT ERROR' not in text and 'ERROR:' not in text, n
    print('PASS: 4 ENet peers + 2 bots, character select over the network, 8 rounds, 8 different modes, identical scores and characters')
finally:
    for p in procs:
        if p.poll() is None: p.terminate()
    for f in logs: f.close()
