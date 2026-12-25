extends RefCounted

const Fly = preload("res://systems/flight.gd")
const Dragon = preload("res://systems/dragon.gd")
const Weakness = preload("res://systems/weakness.gd")
const Launcher = preload("res://systems/input.gd")
const HZ = 60
const STEP = 1.0 / HZ
const SAMPLE = 30 * HZ

var s
var dragon = Dragon.new()
var weak = Weakness.new()
var sling = Launcher.new()
var shots = []
var labels = []
var records = []
var rates = [0.0,0.0,0.0,0.0,0.0]
var cooldown = [0.0,0.0,0.0]
var recoil = [0.0,0.0,0.0]
var window_damage = 0.0
var accumulator = 0.0
var first_coin = false
var hint_fade = 0.0

func _init(state):
	s = state
	for entry in s.damage_log: window_damage += entry[1]
	weak.spawn(s)

func valid_target(p):
	return Fly.valid(weak.mask,p,s.stage>=3)

func record(kind,value):
	records.append([s.sample_ticks,kind,value])
	rates[kind] += value / 5.0
	if kind > 1: return
	window_damage += value
	if not s.damage_log.is_empty() and s.damage_log.back()[0] == s.sample_ticks:
		s.damage_log.back()[1] += value
	else:
		s.damage_log.append([s.sample_ticks,value])

func expire():
	while not records.is_empty() and s.sample_ticks-records[0][0] >= 5*HZ:
		var r = records.pop_front()
		rates[r[1]] = maxf(0, rates[r[1]]-r[2]/5.0)
	while not s.damage_log.is_empty() and s.sample_ticks-s.damage_log[0][0] >= SAMPLE:
		window_damage -= s.damage_log.pop_front()[1]

func launch(w,target):
	var count = s.count(w,rates[3])
	record(4 if w==0 else 3,count)
	recoil[w] = 1.0
	if w==0 and s.hint:
		s.hint = false
		hint_fade = 0.8
	var speed = 1+s.cfg.flight_speed_step*s.lv[2] if w==0 else 1.0
	shots.append({"a":Fly.origin(w)-Vector2(0,60),"b":dragon.pose(s)*target,
		"target":target,"arc":s.cfg.arc_height[w],"span":s.cfg.flight_times[w]/speed,
		"age":0.0,"w":w,"n":count,"left":s.lv[4],"seen":[],"hanging":0})

func auto_target(w):
	if weak.life > 0 and s.lv[11] > 0: return weak.center
	var base = Fly.BACK if w==1 else Fly.BODY
	return base + Vector2(weak.rng.randf_range(-64,64),weak.rng.randf_range(-12,12))

func strike(f,zone,p):
	var amount = s.damage(f.w)*f.n
	if zone == 1: amount *= s.cfg.back_multiplier
	if weak.boost > 0: amount *= 1 + s.cfg.boost_step*s.lv[12]
	var bonus = weak.consume(s,f.w,p)
	if bonus: amount *= s.cfg.weak_multiplier + s.cfg.aim_bonus*s.lv[3]
	record(0 if f.w==0 else 1,amount)
	var reward = s.Economy.income(s,amount)
	s.coins.append({"value":reward,"age":0.0,"a":dragon.pose(s)*Vector2(308,336),
		"b":Vector2(weak.rng.randf_range(210,510),716)})
	labels.append({"p":dragon.pose(s)*p,"amount":amount,"bonus":bonus,"age":0.0})
	dragon.impact(s,f,amount,p)
	f.seen.append(zone)

func fly(dt):
	var pose = dragon.pose(s)
	var inverse = pose.affine_inverse()
	for i in range(shots.size()-1,-1,-1):
		var f = shots[i]
		f.age += dt
		var t = f.age/f.span
		f.b = pose*f.target
		if t >= 1 and f.seen.is_empty():
			strike(f,Fly.zone(f.target),f.target)
		if t > 1 and f.left > 0:
			for step in 6:
				var q = inverse*Fly.pos(f,maxf(1.0,t-dt/f.span*(1-step/5.0)))
				if not valid_target(q): continue
				var zone = Fly.zone(q)
				if zone not in f.seen:
					strike(f,zone,q)
					f.left -= 1
					if f.left == 0: break
		if t>=1 and (f.left==0 or t>=1.65):
			s.fallen += f.n-f.hanging
			shots.remove_at(i)

func unsettled():
	var count = 0
	for f in shots: count += f.n-f.hanging
	for rider in dragon.riders: count += rider.n
	return count

func advance(dt):
	accumulator += dt
	while accumulator+0.00000001 >= STEP:
		accumulator -= STEP
		tick()

func tick():
	s.sample_ticks += 1
	expire()
	dragon.advance(s,STEP)
	weak.advance(s,STEP)
	hint_fade = maxf(0,hint_fade-STEP)
	for i in 3: recoil[i] = maxf(0,recoil[i]-STEP*5)
	for i in range(labels.size()-1,-1,-1):
		labels[i].age += STEP
		if labels[i].age > 0.72: labels.remove_at(i)
	for i in range(s.coins.size()-1,-1,-1):
		var coin = s.coins[i]
		coin.age += STEP
		if coin.age >= 0.8:
			s.gold += coin.value
			record(2,coin.value)
			s.coins.remove_at(i)
			if not s.coin_story:
				s.coin_story = true
				first_coin = true
	sling.advance(self,STEP)
	for w in range(1,mini(3,s.stage)):
		cooldown[w] -= STEP
		if cooldown[w] <= 0:
			launch(w,auto_target(w))
			cooldown[w] += s.period(w)
	fly(STEP)
	if dragon.finish_stage(s):
		weak.retire(s)
	if s.sample_ticks >= SAMPLE:
		s.best_dps = maxf(s.best_dps,window_damage/30.0)
