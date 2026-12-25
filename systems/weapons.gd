extends RefCounted

static func period(cfg, lv, w):
	match w:
		0: return cfg.manual_period
		1: return cfg.tramp_period / (1 + cfg.tramp_frequency * lv[9])
		_: return cfg.gun_period / (1 + cfg.gun_frequency * lv[13])

static func count(cfg, lv, clicks, w, rate):
	if w == 0:
		var extra = floori(rate * lv[17] * cfg.mobilization_step)
		var volley = clicks % int(cfg.volley_interval) == 0
		return (1 + lv[1] + extra) * (1 + (lv[18] if volley else 0))
	var batch = int(cfg.tramp_batch) + int(cfg.tramp_batch_step) * lv[8]
	if w == 2: batch = 1 + int(cfg.gun_batch_step) * lv[14]
	return batch * (1 + lv[21])

static func damage(cfg, lv, talents, w):
	var shared = cfg.base_damage * (1 + cfg.forge_damage * lv[0] + cfg.steel_damage * lv[20])
	shared *= 1 + cfg.legacy_bonus * talents[0]
	match w:
		0: return shared * (cfg.mobilized_damage if lv[17] > 0 else 1.0)
		1: return shared * cfg.tramp_impact * (1 + cfg.boots_damage * lv[10])
		_: return shared * (1 + cfg.gun_damage * lv[15])
