extends SceneTree
## V59: shared maps host only the modes the user assigned them; exclusive modes keep their own maps.
const Maps=preload("res://scripts/map_catalog.gd")
const Rules=preload("res://scripts/rules.gd")
func _initialize():
	var rng=RandomNumberGenerator.new();rng.seed=59
	# V89: the new mode 9 on every shared map and the depot.
	var allowed={"小白客厅":[1,3,9],"奶蛙游乐园":[1,2,3,9],"通宵网吧":[2,9],"奶蛙洗浴中心":[1,3,9],"曼巴烧烤摊":[1,2,3,9],"电玩城":[1,2,3,9],"小超市":[1,2,3,9],"快递分拣中心":[9]}
	var bad=[];var seen={};var repeats=0
	for k in 3000:
		var modes=Rules.schedule(rng);var maps=Maps.schedule(modes,rng);var shared=[]
		for i in modes.size():
			var m=modes[i];var n=maps[i]
			if Maps.FIXED.has(m):
				if n!=Maps.FIXED[m]:bad.append("%d->%s"%[m,n])
			else:
				if not allowed.has(n) or m not in allowed[n]:bad.append("%d->%s"%[m,n])
				seen["%s:%d"%[n,m]]=true;shared.append(n)
		var uniq={}
		for n in shared:uniq[n]=true
		if uniq.size()<shared.size():repeats+=1
	var want=0
	for n in allowed:want+=allowed[n].size()
	var ok=bad.is_empty() and seen.size()==want and repeats==0
	print("MAP_MODES_V59 ",("PASS" if ok else "FAIL")," bad=",bad.slice(0,5)," pairs=",seen.size(),"/",want," repeat_matches=",repeats)
	quit()
