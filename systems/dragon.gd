extends RefCounted

const Fly = preload("res://systems/flight.gd")
var loose = 0.0
var weight = 0.0
var riders = []
var hang_remainder = 0.5
var shake = 0.0
var flash = 0.0
var transition = 0.0

func relief(s):
	return s.cfg.weight_cap * weight / (weight+s.cfg.weight_half)

func recovery(s):
	var rate = s.cfg.recovery[s.form()] * pow(s.cfg.recovery_growth,maxi(s.stage-3,0))
	return rate * (1-relief(s)) if s.stage >= 3 else rate

func pose(s):
	# Both rendering and hit tests share a transform anchored on the princess's captor.
	var scale_y = 1.0
	if s.stage >= 3: scale_y += 0.085 - relief(s)*0.13
	var offset = Vector2(sin(shake*60)*shake*17,0)
	offset += Vector2(0,Fly.FOOT.y*(1-scale_y))
	return Transform2D(Vector2.RIGHT, Vector2.DOWN*scale_y, offset)

func impact(s,f,amount,p):
	var efficiency = 1.0
	if s.stage == 2:
		# Keep the stronger residual impulse. Small hits can only replace it after decay.
		var impulse = s.cfg.iron_bonus * amount / (amount+s.cfg.iron_half)
		loose = maxf(loose,impulse)
		shake = maxf(shake,impulse*0.42)
		efficiency = s.cfg.iron_base + loose
	if s.stage >= 3 and f.seen.is_empty():
		# Carry fractional recruits across batches so even single shots add weight.
		hang_remainder += f.n * s.cfg.hang_ratio
		f.hanging = floori(hang_remainder)
		hang_remainder -= f.hanging
		if f.hanging > 0:
			var load_value = f.hanging * (s.cfg.hang_advantage if f.w == 1 else 1.0)
			weight += load_value
			riders.append({"p":p,"n":f.hanging,"weight":load_value,"age":0.0})
	s.pressure += amount * efficiency
	flash = 0.14

func advance(s,dt):
	s.pressure = maxf(0,s.pressure-recovery(s)*dt)
	loose = maxf(0,loose-dt*s.cfg.iron_bonus/s.cfg.iron_time)
	flash = maxf(0,flash-dt)
	shake = maxf(0,shake-dt)
	transition = maxf(0,transition-dt)
	for i in range(riders.size()-1,-1,-1):
		var rider = riders[i]
		rider.age += dt
		if rider.age >= s.cfg.hang_time and rider.weight > 0:
			weight = maxf(0,weight-rider.weight)
			rider.weight = 0
		if rider.age >= s.cfg.hang_time+s.cfg.fall_time:
			s.fallen += rider.n
			riders.remove_at(i)

func finish_stage(s):
	if s.pressure < s.threshold(): return false
	s.stage += 1
	s.pressure = 0.0
	loose = 0.0
	transition = 3.0
	shake = 0.5
	return true
