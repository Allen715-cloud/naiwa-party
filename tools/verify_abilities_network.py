import pathlib,subprocess,time,json
r=pathlib.Path(__file__).resolve().parents[1]
godot=r'godot'
ps=[]; logs=[]
try:
    for i in range(3):
        name=f'skill_peer{i}'; f=(r/'tests'/(name+'.log')).open('w',encoding='utf-8'); logs.append(f)
        args=[godot,'--headless','--path',str(r),'--script','res://tests/network_abilities.gd','--',f'--report=res://tests/{name}.json']
        if i==0:args.append('--skill-host')
        ps.append(subprocess.Popen(args,stdout=f,stderr=subprocess.STDOUT,creationflags=subprocess.CREATE_NO_WINDOW))
        if i==0:time.sleep(.4)
    for p in ps:p.wait(timeout=30)
    assert all(p.returncode==0 for p in ps)
    rs=[json.loads((r/'tests'/f'skill_peer{i}.json').read_text(encoding='utf-8')) for i in range(3)]
    assert all(not x['paper_available'] and x['phase']=='ended' for x in rs)
    assert all(x['abilities']==rs[0]['abilities'] for x in rs), 'boost/revival state mismatch'
    assert all(x['furniture']==rs[0]['furniture'] and x['furniture']['open'] for x in rs), 'appliance state mismatch'
    assert all(x['death_effects']==1 for x in rs), 'stress death not replayed exactly once'
    revived=[x for x in rs[0]['abilities'].values() if x['revives']==1]
    assert len(revived)==1 and revived[0]['alive'] and revived[0]['procs']==0 and 18<revived[0]['buff']<20
    for i in range(3):assert 'ERROR:' not in (r/'tests'/f'skill_peer{i}.log').read_text(encoding='utf-8')
    print('PASS: remote refrigerator interaction, remote E pickup, unique roll, nine passive strikes, stress death, revival and reset synchronized across 3 peers')
finally:
    for p in ps:
        if p.poll() is None:p.terminate()
    for f in logs:f.close()
