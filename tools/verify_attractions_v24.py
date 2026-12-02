from pathlib import Path
import subprocess,time,json
R=Path(__file__).resolve().parents[1]
exe=r'godot'
procs=[];logs=[]
try:
 for role in ['host','client']:
  log=(R/'tests'/f'attractions_net_{role}_v24.log').open('w',encoding='utf-8');logs.append(log)
  args=[exe,'--headless','--path',str(R),'--script','res://tests/attractions_network_v24.gd']
  if role=='host':args+=['--','--server']
  procs.append(subprocess.Popen(args,stdout=log,stderr=subprocess.STDOUT,creationflags=subprocess.CREATE_NO_WINDOW));time.sleep(.5)
 for p in procs:p.wait(timeout=220)
 for role,p in zip(['host','client'],procs):
  assert p.returncode==0,role
  log=(R/'tests'/f'attractions_net_{role}_v24.log').read_text(encoding='utf-8');assert 'ERROR:' not in log,log
  report=json.loads((R/'tests'/f'attractions_net_{role}_v24.json').read_text(encoding='utf-8'));assert report['failures']==0,report
  print(role,report)
 print('ATTRACTIONS_ENET_V24_OK')
finally:
 for p in procs:
  if p.poll() is None:p.terminate()
 for log in logs:log.close()
