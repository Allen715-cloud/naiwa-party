extends SceneTree
## V69: every shared map is equally likely to turn up in a game (40,000 simulated schedules), each round's
## map can host its mode, shared maps never repeat within a game, exclusive modes keep their own maps.
## Also prints what the old per-round pick gave, for the report.
const Rules=preload("res://scripts/rules.gd")
const Maps=preload("res://scripts/map_catalog.gd")
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("BALANCE ",("PASS " if ok else "FAIL "),label," ",data)
func old_schedule(modes:Array,rng:RandomNumberGenerator)->Array:
	var result=[];var used=[]
	for mode in modes:
		if Maps.FIXED.has(mode):result.append(Maps.FIXED[mode]);continue
		var pool=Maps.maps_for(mode)
		var fresh=pool.filter(func(n):return n not in used)
		if not fresh.is_empty():pool=fresh
		var pick=pool[rng.randi_range(0,pool.size()-1)];used.append(pick);result.append(pick)
	return result
func run():
	var games=40000;var rng=RandomNumberGenerator.new();rng.seed=69
	var seen={};var old_seen={};var bad_mode=0;var repeats=0;var fixed_bad=0
	for n in Maps.MODES_FOR:seen[n]=0;old_seen[n]=0
	var orng=RandomNumberGenerator.new();orng.seed=96
	for g in games:
		var modes=Rules.schedule(rng);var maps=Maps.schedule(modes,rng)
		var shared=[]
		for i in modes.size():
			if Maps.FIXED.has(modes[i]):
				if maps[i]!=Maps.FIXED[modes[i]]:fixed_bad+=1
				continue
			if modes[i] not in Maps.MODES_FOR.get(maps[i],[]):bad_mode+=1
			if maps[i] in shared:repeats+=1
			shared.append(maps[i]);seen[maps[i]]+=1
		var omodes=Rules.schedule(orng)
		for n in old_schedule(omodes,orng):
			if old_seen.has(n):old_seen[n]+=1
	var rates={};var old_rates={}
	for n in seen:rates[n]=snappedf(100.0*seen[n]/games,.1);old_rates[n]=snappedf(100.0*old_seen[n]/games,.1)
	var even=rates.keys().filter(func(n):return n not in Maps.BALANCE_EXEMPT)   # V89: the depot (mode 9 only) has its own share
	var lo=even.map(func(n):return rates[n]).min();var hi=even.map(func(n):return rates[n]).max()
	print("BALANCE_RATES ",JSON.stringify(rates));print("BALANCE_OLD_RATES ",JSON.stringify(old_rates))
	var w=Maps.balance_weights();var cases=[]
	for out in Maps.combinations(Rules.SCHEDULED,Rules.SCHEDULED.size()-8):   # 8 modes a game, the rest left out (V110: 3 of 11)
		var wanted=[]
		for m in Rules.SCHEDULED:
			if m not in out and not Maps.FIXED.has(m):wanted.append(m)
		cases.append(Maps.valid_sets(wanted))
	var expected=Maps.shares(cases,w);var ev=even.map(func(n):return expected[n]);var elo=ev.min();var ehi=ev.max()
	check(ehi-elo<.002,"the balancing weights give every shared map the same expected share","%.4f .. %.4f per game"%[elo,ehi])
	check(hi-lo<1.6,"over %d games every shared map turns up equally often (within sampling noise)"%games,"%.1f%% .. %.1f%% of games"%[lo,hi])
	check(bad_mode==0 and repeats==0 and fixed_bad==0,"each round's map hosts its mode, no shared map repeats in a game, exclusive modes keep their maps","bad=%d repeats=%d fixed=%d"%[bad_mode,repeats,fixed_bad])
	var olo=old_rates.values().min();var ohi=old_rates.values().max()
	check(ohi-olo>10.0,"(for comparison) the old per-round pick was uneven","%.1f%% .. %.1f%%"%[olo,ohi])
	FileAccess.open("res://captures/maps_v35/map_balance_v69.json",FileAccess.WRITE).store_string(JSON.stringify({"results":results,"rates":rates,"old_rates":old_rates},"  "))
	var fails=results.filter(func(x):return not x.ok)
	print("MAP_BALANCE_V69 ",results.size()," checks, ",fails.size()," failures")
	quit()
