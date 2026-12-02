from pathlib import Path
import subprocess,concurrent.futures,json
R=Path.cwd();godot=r'godot'
def run(name):
 with (R/'tests'/f'{name}_v10_regression.log').open('w',encoding='utf-8') as log:
  a=[godot,'--path',str(R),'--script',f'res://tests/test_{name}.gd']
  if name!='v5':a.insert(1,'--headless')
  p=subprocess.run(a,stdout=log,stderr=subprocess.STDOUT,timeout=110,creationflags=subprocess.CREATE_NO_WINDOW)
 text=(R/'tests'/f'{name}_v10_regression.log').read_text(encoding='utf-8')
 assert p.returncode==0 and 'ERROR:' not in text,(name,text[-1800:])
 print('PASS',name,flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:list(ex.map(run,['game','v3','v4','v5','v6','v7','v8','v10']))
print('V10_REGRESSION_OK')
