extends RefCounted

const Fly = preload("res://systems/flight.gd")
var mask = BitMap.new()
var center = Vector2.ZERO
var life = 0.0
var wait = 0.0
var boost = 0.0
var burst = 0.0
var rng = RandomNumberGenerator.new()

func _init():
	mask.create_from_image_alpha(preload("res://art/dragon.svg").get_image())

func fits(s, p):
	if not Fly.valid(mask,p,s.stage >= 3): return false
	for i in 12:
		var edge = p + Vector2.RIGHT.rotated(TAU*i/12) * s.cfg.weak_radius
		if not Fly.valid(mask,edge,s.stage >= 3): return false
	return true

func spawn(s):
	for attempt in 120:
		var p = Vector2(rng.randi_range(300,1260), rng.randi_range(85,435))
		if fits(s,p):
			center = p
			life = s.cfg.weak_life
			return
	center = Fly.BODY
	life = s.cfg.weak_life

func retire(s):
	life = 0.0
	wait = s.cfg.weak_wait / (1 + s.cfg.weak_haste * s.lv[7])

func advance(s,dt):
	boost = maxf(0, boost-dt)
	burst = maxf(0, burst-dt)
	if life > 0:
		life -= dt
		if life <= 0: retire(s)
	else:
		wait -= dt
		if wait <= 0: spawn(s)

func consume(s,w,p):
	if life <= 0 or (w != 0 and s.lv[11] == 0): return false
	if center.distance_to(p) > s.cfg.weak_radius: return false
	retire(s)
	burst = 0.45
	if s.lv[12] > 0:
		boost = s.cfg.boost_time + s.cfg.boost_extra * s.lv[16]
	return true
