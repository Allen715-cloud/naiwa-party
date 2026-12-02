from pathlib import Path
import subprocess,time,json
R=Path(__file__).resolve().parents[1];godot=r'godot'
processes=[];logs=[]
try:
 for i in range(3):
  log=(R/f'tests/laugh_peer{i}.log').open('w',encoding='utf-8');logs.append(log)
  args=[godot,'--headless','--path',str(R),'--script','res://tests/network_laughter_v9.gd','--',f'--result=res://tests/laugh_peer{i}.json']
  if i==0:args+=['--scenario-host']
  if i==1:args+=['--frog-client']
  processes.append(subprocess.Popen(args,stdout=log,stderr=subprocess.STDOUT,creationflags=subprocess.CREATE_NO_WINDOW))
  if i==0:time.sleep(.4)
 for p in processes:p.wait(timeout=35)
 assert all(p.returncode==0 for p in processes)
 rs=[json.loads((R/f'tests/laugh_peer{i}.json').read_text(encoding='utf-8')) for i in range(3)]
 assert all(r['source'] and r['infected'] and r['sound'] and r['silent_infected'] and r['cancelled'] and r['map']=='奶蛙游乐园' for r in rs),rs
 assert all(r['states']==rs[0]['states'] for r in rs),'diverging skill states'
 for i in range(3):assert 'ERROR:' not in (R/f'tests/laugh_peer{i}.log').read_text(encoding='utf-8')
 print('PASS: 3 peers, remote frog selection/Q, park synchronization, authoritative infection, audible source and silent infected actors')
finally:
 for p in processes:
  if p.poll() is None:p.terminate()
 for log in logs:log.close()
