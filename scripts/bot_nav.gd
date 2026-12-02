extends RefCounted
## V60: waypoint navigation for chase-mode bots (传传爆 / 谁是狙神 / 抢夺帽子) on maps that carry nav routes
## (navnode / navlink / navstairs / navoneway, the same contract as the depot): edges between waypoints at
## the same height wherever the way is clear and there is floor all along it (so pools and gallery edges are
## respected), plus the authored stairs, steps and one-way slides. Built lazily on the host.
var game
var room_id=0
var built=false
var nav=[]
var links={}
var plans={}
var no_skip={}
var ex=[]
var flee_goal={}

func setup(owner_game):game=owner_game
func ready()->bool:
	if game.room.get_instance_id()!=room_id:
		room_id=game.room.get_instance_id();built=false;nav.clear();links.clear();plans.clear();no_skip.clear();flee_goal.clear()  # V63: goals index the old map's waypoints
		var g=game.room.get_node_or_null("Gameplay")
		if g:
			for r in g.get_children():
				for kind in ["navnode","navlink","navstairs","navoneway"]:
					if r.has_meta(kind+"_route"):
						var ids=[]
						for m in r.get_children():ids.append(node_id(m.global_position))
						if kind!="navnode":
							var w=4.0 if kind=="navstairs" else 1.0
							for i in range(1,ids.size()):
								link(ids[i-1],ids[i],w)
								if kind!="navoneway":link(ids[i],ids[i-1],w)
	if nav.is_empty():return false
	if not built:build_links();built=true
	return true
func node_id(q:Vector3)->int:
	for i in nav.size():
		if nav[i].distance_to(q)<.5:return i
	nav.append(q);links[nav.size()-1]=[];return nav.size()-1
func link(a:int,b:int,w:=1.0):
	for e in links[a]:
		if e[0]==b:return
	links[a].append([b,(nav[a].distance_to(nav[b])+absf(nav[a].y-nav[b].y)*1.5)*w])
func clear_line(a:Vector3,b:Vector3)->bool:
	var flat=Vector3(b.x-a.x,0,b.z-a.z);var side=flat.cross(Vector3.UP).normalized()*.5 if flat.length()>.01 else Vector3.ZERO
	for o in [Vector3(0,.55,0),Vector3(0,1.6,0),side+Vector3(0,.35,0),-side+Vector3(0,.35,0)]:
		if not game._ray(a+o,b+o,ex).is_empty():return false
	return true
func supported(a:Vector3,b:Vector3)->bool:
	var steps=int(a.distance_to(b)/1.2)+1
	for i in range(1,steps):
		var q=a.lerp(b,float(i)/steps)
		var hit=game._ray(q+Vector3.UP*.5,q-Vector3.UP*.9,ex)
		if hit.is_empty():return false
	return true
func build_links():
	for i in nav.size():
		for j in range(i+1,nav.size()):
			var a=nav[i];var b=nav[j]
			if absf(a.y-b.y)>.8 or Vector2(a.x-b.x,a.z-b.z).length()>24:continue
			if clear_line(a,b) and supported(a,b):
				# Wading is slow: routes through a pool cost more than walking round it.
				var cost=a.distance_to(b)*(2.5 if a.y<-1.0 and b.y<-1.0 else 1.0);links[i].append([j,cost]);links[j].append([i,cost])
func nearest_node(pos:Vector3)->int:
	var order=[]
	for i in nav.size():order.append([pos.distance_to(nav[i])+absf(pos.y-nav[i].y)*2.0,i])
	order.sort_custom(func(x,y):return x[0]<y[0])
	for k in mini(order.size(),10):
		var i=order[k][1]
		if absf(nav[i].y-pos.y)<1.3 and clear_line(pos,nav[i]):return i
	# Nothing in sight on this level (a goal inside furniture, or half way up a staircase): the nearest
	# waypoint in sight at any height, then the nearest on this level.
	for k in mini(order.size(),8):
		var i=order[k][1]
		if not links[i].is_empty() and clear_line(pos,nav[i]):return i
	for k in order.size():
		var i=order[k][1]
		if absf(nav[i].y-pos.y)<1.3 and not links[i].is_empty():return i
	return -1
func path_between(a:int,b:int)->Array:
	var dist={a:0.0};var prev={};var open=[a];var done={}
	while not open.is_empty():
		var best=0
		for i in open.size():
			if dist[open[i]]<dist[open[best]]:best=i
		var c=open[best];open.remove_at(best)
		if c==b:break
		if done.has(c):continue
		done[c]=true
		for e in links[c]:
			var nd=dist[c]+float(e[1])
			if nd<float(dist.get(e[0],INF)):dist[e[0]]=nd;prev[e[0]]=c;open.append(e[0])
	if not dist.has(b):return []
	var out=[b]
	while out[0]!=a:out.push_front(prev[out[0]])
	return out
func flee(p,threat:Vector3)->Vector3:
	## Somewhere worth running to: a waypoint far from the threat and not too far from here (often across the
	## gallery or up / down a staircase), kept for a few seconds so the bot commits to it.
	var g=flee_goal.get(p.pid)
	if g and int(g.node)<nav.size() and game.elapsed<float(g.until) and nav[g.node].distance_to(threat)>5.0:return nav[g.node]
	var best=-1;var score=-INF
	for i in nav.size():
		if links[i].is_empty():continue
		# The other floor from the chaser is a good place to be.
		var s=nav[i].distance_to(threat)-.4*nav[i].distance_to(p.position)+game.rng.randf()*6.0+(14.0 if absf(nav[i].y-threat.y)>6.0 else 0.0)
		if s>score:score=s;best=i
	if best<0:return p.position
	flee_goal[p.pid]={"node":best,"until":game.elapsed+14.0};return nav[best]
func wander(p)->Vector3:
	## Nothing after you: stroll to a random waypoint somewhere on the map (either floor), for a while.
	var g=fleeing(p)
	if g!=null:return g
	# Half the time the other floor, so the whole building gets used.
	var other=game.rng.randf()<.5;var pick=[]
	for i in nav.size():
		if links[i].is_empty() or nav[i].y<-1.0:continue
		if not other or absf(nav[i].y-p.position.y)>6.0:pick.append(i)
	if pick.is_empty():return p.position
	var i=pick[game.rng.randi_range(0,pick.size()-1)]
	flee_goal[p.pid]={"node":i,"until":game.elapsed+22.0};return nav[i]
func fleeing(p):
	## The escape target a bot is still committed to (null once reached or expired).
	var g=flee_goal.get(p.pid)
	if g==null or int(g.node)>=nav.size() or game.elapsed>float(g.until) or p.position.distance_to(nav[g.node])<1.5:return null
	return nav[g.node]
func steer(p,goal:Vector3)->Vector3:
	## Next point to walk to on the way to goal (straight there when it's on the same level and in sight).
	if absf(goal.y-p.position.y)<1.0 and game.elapsed>float(no_skip.get(p.pid,0)) and clear_line(p.position,goal) and supported(p.position,goal):
		plans.erase(p.pid);return goal
	var plan=plans.get(p.pid)
	var stuck=plan!=null and p.position.distance_to(plan.seen)<.5 and game.elapsed-float(plan.seen_at)>1.5
	if plan!=null and (stuck or p.position.distance_to(plan.seen)>=.5):plan.seen=p.position;plan.seen_at=game.elapsed
	if stuck:no_skip[p.pid]=game.elapsed+2.5;p.jump_queued=true
	if plan==null or stuck or plan.goal.distance_to(goal)>3.0 or game.elapsed-plan.at>1.6 or plan.step>=plan.path.size():
		var a=nearest_node(p.position);var b=nearest_node(goal)
		plan={"goal":goal,"path":path_between(a,b) if a>=0 and b>=0 else [],"step":0,"at":game.elapsed,"seen":p.position,"seen_at":game.elapsed};plans[p.pid]=plan
		if plan.path.is_empty():return goal
	var target:Vector3=nav[plan.path[plan.step]]
	if Vector2(target.x-p.position.x,target.z-p.position.z).length()<1.1 and absf(target.y-p.position.y)<1.6:
		plan.step+=1
		if plan.step>=plan.path.size():return goal
		target=nav[plan.path[plan.step]]
	elif plan.step+1<plan.path.size() and game.elapsed>float(no_skip.get(p.pid,0)):
		var nxt:Vector3=nav[plan.path[plan.step+1]]
		if absf(nxt.y-p.position.y)<.8 and clear_line(p.position,nxt) and supported(p.position,nxt):plan.step+=1;target=nxt
	var dy=target.y-p.position.y;var across=Vector2(target.x-p.position.x,target.z-p.position.z)
	if p.grounded and dy>.5:
		var fwd=Vector3(across.x,0,across.y).normalized()
		for h in [.35,1.0]:
			var hit=game._ray(p.position+Vector3.UP*h,p.position+Vector3.UP*h+fwd*1.1,[p.get_rid()])
			if hit and absf(hit.normal.y)<.5:p.jump_queued=true
	return target
