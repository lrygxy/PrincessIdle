extends RefCounted

var held = false
var aim = Vector2.ZERO
var remaining = 0.0

func release():
	held = false

func press(battle,p):
	release()
	if not battle.valid_target(p): return
	aim = p
	held = battle.s.lv[6] > 0
	if remaining <= 0:
		battle.launch(0,p)
		remaining = battle.s.period(0)

func advance(battle,dt):
	remaining = maxf(0,remaining-dt)
	if remaining < 0.000001: remaining = 0
	if held and remaining == 0 and battle.valid_target(aim):
		battle.launch(0,aim)
		remaining = battle.s.period(0)
