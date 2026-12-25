extends RefCounted

static func income(s, damage):
	var rate = 1 + (s.stage-1)*s.cfg.reward_growth
	return damage * rate * (1 + s.cfg.gold_bonus*s.lv[5] + s.cfg.tax_bonus*s.lv[19])
