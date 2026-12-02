from pathlib import Path
R=Path(__file__).resolve().parents[1]
for filename in ['build_remains_v15.py','fix_remains_colors_v15.py','build_fragments_v18.py']:
    source=(R/'tools'/filename).read_text(encoding='utf-8').split('exec(compile(')[0]
    source=source.replace("['maodie','naifrog']","['naifrog']").replace("['maodie', 'naifrog']","['naifrog']")
    exec(compile(source,filename,'exec'))
