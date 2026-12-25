extends RefCounted

static func cost(s, i):
	return ceil(s.cfg.nodes[i][1] * pow(s.cfg.cost_growth, s.lv[i]))

static func requirement(s, i):
	match int(s.cfg.nodes[i][2]):
		3:
			if s.stage < 2: return "击退普通巨龙后建成蹦床"
		4:
			if s.stage < 3: return "击退铁鳞巨龙后建成机关枪"
	return ""

static func buy(s, i):
	if requirement(s, i) != "" or s.lv[i] >= s.cfg.nodes[i][3]:
		return false
	var price = cost(s, i)
	if s.gold < price: return false
	s.gold -= price
	s.lv[i] += 1
	return true
