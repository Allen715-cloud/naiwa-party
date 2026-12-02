import pathlib, urllib.request, json
R=pathlib.Path(__file__).resolve().parents[1]
for asset in ['floor_tiles_06','grey_plaster','fabric_pattern_05']:
    data=json.loads((R/'tools'/(asset+'.json')).read_text(encoding='utf-8-sig'))
    (R/'assets/textures'/asset).mkdir(exist_ok=True)
    for key,name in [('diff','color'),('nor_gl','normal'),('rough','rough')]:
        aliases=[key,{'diff':'diffuse','rough':'roughness'}.get(key,key)]
        if asset=='fabric_pattern_05' and key=='diff':aliases.append('col_02')
        actual=next((k for k in data if k.lower() in aliases),None)
        if not actual:continue
        options=data[actual].get('1k',{})
        if 'jpg' not in options:continue
        target=R/'assets/textures'/asset/(name+'.jpg')
        if not target.exists():urllib.request.urlretrieve(options['jpg']['url'],target)
        print(asset,name,target.stat().st_size)
