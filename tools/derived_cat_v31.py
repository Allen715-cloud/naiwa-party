"""V31/V32: regenerate 耄耋 death remains and fragments from the current assets/models/maodie.glb.
The cutter measures body width on the left side only; the tail sticks out on the right."""
from pathlib import Path
R=Path(__file__).resolve().parents[1]
for filename in ['build_remains_v15.py','fix_remains_colors_v15.py','build_fragments_v18.py']:
    source=(R/'tools'/filename).read_text(encoding='utf-8').split('exec(compile(')[0]
    source=source.replace("['maodie','naifrog']","['maodie']").replace("['maodie', 'naifrog']","['maodie']")
    source=source.replace("width=max(abs(v.co.x) for v in source.data.vertices)","width=max(-v.co.x for v in source.data.vertices)")
    exec(compile(source,filename,'exec'))