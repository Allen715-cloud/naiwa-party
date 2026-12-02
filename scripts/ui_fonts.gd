extends RefCounted
## V48 shared UI font: the bundled Noto Sans SC variable font at a chosen weight.
## The font defaults to weight 100; the axis only takes the integer OpenType tag.
static var cache={}
static func weight(w:int)->FontVariation:
    if not cache.has(w):
        var f=FontVariation.new(); f.base_font=load("res://assets/fonts/NotoSansSC-VF.ttf")
        f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):w}
        cache[w]=f
    return cache[w]
