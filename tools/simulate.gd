extends SceneTree

const State = preload("res://systems/kingdom.gd")
const Battle = preload("res://systems/battle.gd")
const Fly = preload("res://systems/flight.gd")
const PLAN = [6,0,8,5,9,10,1,0,8,5,13,14,15,11,12,19,20,21,17,18,13,14,
	9,10,8,0,1,5,12,13,14,15,17,17,18,20,21,19,0,8,10,9,5,1,13,14,15,21,17,17,18,
	20,19,21,13,14,15,9,10,8,17,17,18,20,21,19,13,14,15,21,17,17,17]

func _initialize():
	for mode in ["auto","click","hold"]:
		simulate(mode)
	for target in [1,10]:
		compare_resets(target)
	quit()

func compare_resets(target):
	var s = State.new()
	s.intro = 2
	s.coin_story = true
	var battle = Battle.new(s)
	battle.weak.rng.seed = 2026
	battle.weak.spawn(s)
	var order = PLAN.duplicate()
	var resets = []
	for second in range(1,601):
		for half in 2:
			battle.sling.press(battle,Fly.BODY)
			battle.sling.release()
			battle.advance(0.5)
		if not order.is_empty() and s.buy(order.front()): order.pop_front()
		if s.award() >= target:
			s.fallen += battle.unsettled()
			s.Legacy.rebirth(s)
			while s.points > 0: s.Legacy.train(s,0)
			resets.append(second)
			battle = Battle.new(s)
			battle.weak.rng.seed = 2026
			battle.weak.spawn(s)
			order = PLAN.duplicate()
	print("reset at ",target," times=",resets," total earned=",s.talents[0]," pending=",s.award())

func simulate(mode):
	var s = State.new()
	s.intro = 2
	s.coin_story = true
	var b = Battle.new(s)
	b.weak.rng.seed = 2026
	b.weak.spawn(s)
	var plan = PLAN.duplicate()
	var stages = []
	var prior = s.stage
	var active = 0.0
	var passive = 0.0
	var earned = 0.0
	var first_reward = 0
	for second in range(1,1201):
		var before = s.gold
		for half in 2:
			if mode=="hold" and s.lv[6]:
				if not b.sling.held: b.sling.press(b,Fly.BODY)
			elif mode!="auto" or s.stage==1:
				b.sling.press(b,Fly.BODY)
				b.sling.release()
			b.advance(0.5)
		earned += s.gold-before
		if not plan.is_empty() and s.buy(plan.front()): plan.pop_front()
		if prior != s.stage:
			stages.append([s.stage,second])
			prior = s.stage
		if s.award()>0 and first_reward==0:
			first_reward = second
		if second in [60,180,300,600,900,1200]:
			print(mode," t=",second," form=",s.stage," points=",s.award()," earned=",roundi(earned),
				" best=",snapped(s.best_dps,0.1)," purchases=",PLAN.size()-plan.size())
		if second > 1140:
			active += b.rates[0]
			passive += b.rates[1]
	print(mode," first point=",first_reward," stages=",stages,
		" late share=",snapped(active/(active+passive)*100,0.01)," levels=",s.lv)
