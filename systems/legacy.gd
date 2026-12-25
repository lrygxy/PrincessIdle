extends RefCounted

static func form_reward(s):
	var last = s.cfg.form_points.size()-1
	var earned = int(s.cfg.form_points[mini(last,s.stage-1)])
	earned += maxi(0,s.stage-1-last)*int(s.cfg.deep_points)
	return maxi(earned,s.legacy_floor)

static func dps_reward(s):
	var earned = 0
	for threshold in s.cfg.milestones:
		if s.best_dps < threshold: break
		earned += 1
	return earned

static func train(s,i):
	if s.points <= 0: return
	s.points -= 1
	s.talents[i] += 1

static func rebirth(s):
	var reward = s.award()
	if reward <= 0: return false
	s.points += reward
	s.history.append(s.stage)
	s.stage = 1
	s.pressure = 0
	s.gold = s.cfg.start_gold*s.talents[1]
	s.lv.fill(0)
	s.clicks = 0
	s.best_dps = 0.0
	s.legacy_floor = 0
	s.sample_ticks = 0
	s.damage_log.clear()
	s.coins.clear()
	s.hint = false
	return true
