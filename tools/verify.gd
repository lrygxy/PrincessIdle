extends SceneTree

const Game = preload("res://main.gd")
const State = preload("res://systems/kingdom.gd")
const Battle = preload("res://systems/battle.gd")
const Fly = preload("res://systems/flight.gd")
const Save = preload("res://systems/archive.gd")
const TEST_FILE = "user://v02-test.save"
var failures = 0
var passed = 0

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if ok: passed += 1
	else: failures += 1

func _initialize():
	if not OS.get_cmdline_user_args().has("--test"):
		quit(2)
		return
	call_deferred("run")

func mouse(p,down):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	e.global_position = p
	root.push_input(e,true)

func click(p):
	mouse(p,true)
	mouse(p,false)

func run():
	var g = Game.new()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var p = Game.OFFSET+Fly.BODY
	click(p)
	check(g.mode=="story" and g.s.clicks==0 and g.s.gold==0,"intro modal")
	click(Vector2(1500,990))
	await process_frame
	check(g.s.intro==1 and g.mode=="story" and g.s.clicks==0,"continue card without firing")
	click(Vector2(1500,990))
	await process_frame
	check(g.s.intro==2 and g.mode=="" and g.s.hint and g.s.gold==0,"rescue starts empty")
	mouse(p,true)
	g._process(0.6)
	check(g.s.clicks==1 and not g.s.hint and not g.s.coin_story and g.s.gold==0,"single shot, hit before income")
	g._process(1.0)
	check(g.s.clicks==1 and g.s.gold>0 and g.s.coin_story and g.subtitle>=0,"first real collection")
	click(p)
	check(g.s.clicks==2 and g.mode=="","subtitle nonblocking")
	g._process(0.5)
	g.s.gold = 1e6
	check(g.s.buy(6) and g.s.buy(19) and g.s.lv[5]==0 and not g.s.buy(8) and not g.s.buy(14),"free research, device gates")
	mouse(p,true)
	g._process(0.2)
	mouse(p,false)
	mouse(p,true)
	g._process(0.1)
	check(g.s.clicks==3,"shared cooldown")
	g._process(0.6)
	check(g.s.clicks==5,"hold repeats")
	mouse(Vector2.ZERO,false)
	g._process(1.0)
	check(g.s.clicks==5,"release outside")
	mouse(p,true)
	g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	g._process(1.0)
	check(g.s.clicks==6 and not g.battle.sling.held,"focus loss")
	mouse(p,false)
	click(Vector2(1600,830))
	await process_frame
	click(p)
	g._process(0.5)
	check(g.mode=="research" and g.s.clicks==6,"research consumes attack")
	click(Vector2(535,300))
	await process_frame
	click(Vector2(1480,856))
	await process_frame
	check(g.selected==1 and g.s.lv[1]==1 and g.s.clicks==6,"buy through technology screen without shooting")
	g.close()
	g.question = "reset"
	g.confirm()
	await process_frame
	click(Vector2(340,990))
	await process_frame
	check(g.s.intro==2 and g.s.coin_story and g.s.hint and g.s.clicks==0,"full reset and skip")
	click(p)
	g._process(2.0)
	check(g.subtitle<0 and g.s.gold>0,"skip silences income dialogue")
	g.s.lv[6] = 1
	mouse(p,true)
	g.open("research")
	g._process(1.0)
	check(not g.battle.sling.held and g.s.clicks==2,"modal stops held fire")
	mouse(p,false)
	g.close()
	g.s.stage = 2
	g.open("legacy")
	g.s.pressure = g.s.threshold()-0.1
	g._process(1.6)
	check(g.s.stage==3 and not g.legacy_button.disabled and g.s.award()==1,"live legacy after threshold")
	g._process(2.0)
	check(g.battle.rates[1]>0 and g.s.clicks==2 and g.battle.rates[3]>0,"automatic fire during panel")
	g.s.best_dps = 450
	g.s.talents = [1,2]
	var expected = g.s.award()
	var total = g.s.fallen+g.battle.unsettled()
	g.open("legacy")
	g.open("legacy")
	check(g.s.points==0 and g.s.award()==expected,"no early credit")
	g.question = "rebirth"
	g.confirm()
	g.confirm()
	check(g.s.stage==1 and g.s.points==expected and g.s.history==[3] and g.s.fallen==total and
		g.s.gold==200 and g.s.intro==2 and g.s.coin_story and g.s.award()==0 and
		g.s.lv.count(0)==22 and g.battle.shots.is_empty() and g.battle.rates[1]==0,"one rebirth and persistent story")
	g.free()
	test_weak()
	test_dragon()
	test_legacy()
	test_archive()
	test_stress()
	print("RESULT ",passed," passed, ",failures," failed")
	quit(1 if failures else 0)

func test_weak():
	var s = State.new()
	var b = Battle.new(s)
	b.weak.rng.seed = 71
	var areas = {}
	var fits = true
	for stage in [1,2,3]:
		s.stage = stage
		for i in 200:
			b.weak.spawn(s)
			fits = fits and b.weak.fits(s,b.weak.center)
			areas[Fly.zone(b.weak.center)] = true
	check(fits and areas.size()==4,"600 valid positions across dragon")
	var original = b.weak.center
	b.weak.advance(s,7.1)
	check(b.weak.life==0 and b.weak.wait>0,"weak expiry")
	b.weak.advance(s,4.1)
	check(b.weak.life>0 and b.weak.center!=original,"weak refresh")
	s.lv[12] = 2
	check(not b.weak.consume(s,1,b.weak.center),"no automatic break without research")
	s.lv[11] = 1
	check(b.auto_target(1)==b.weak.center and b.auto_target(2)==b.weak.center,"both devices retarget")
	b.launch(2,b.weak.center)
	b.launch(2,b.weak.center)
	b.fly(0.5)
	check(b.labels.size()==2 and b.labels[0].bonus and not b.labels[1].bonus and b.weak.boost==4,"one break in simultaneous hits")
	b.weak.advance(s,2)
	b.weak.spawn(s)
	b.weak.consume(s,0,b.weak.center)
	check(b.weak.boost==4,"boost refresh capped")
	b.weak.advance(s,4.1)
	check(b.weak.boost==0,"boost expires")
	s.lv[17] = 10
	check(s.count(0,100)==11 and s.count(0,100)==11,"mobilization excludes manual shots")
	s.lv[18] = 2
	s.clicks = 4
	check(s.count(0,100)==33,"volley after mobilization")

func test_dragon():
	var s = State.new()
	var b = Battle.new(s)
	b.weak.retire(s)
	b.launch(0,Fly.BODY)
	b.advance(6.0)
	check(s.pressure==0 and s.gold==1 and s.fallen==1,"income survives full recovery")
	s.pressure = s.threshold()-0.1
	b.launch(0,Fly.BODY)
	b.launch(0,Fly.BODY)
	b.advance(0.6)
	check(s.stage==2 and b.shots.size()==1 and b.shots[0].w==1 and s.award()==0,"one progression, direct trampoline")
	var small = b.Dragon.new()
	var heavy = b.Dragon.new()
	small.impact(s,{},1,Fly.BODY)
	heavy.impact(s,{},40,Fly.BODY)
	var peak = heavy.loose
	for i in 180:
		heavy.advance(s,1.0/60)
		heavy.impact(s,{},1,Fly.BODY)
	check(peak>small.loose*5 and is_equal_approx(heavy.loose,small.loose),"large impulse and decay under small hits")
	s.stage = 3
	s.lv[4] = 2
	var previous_fallen = s.fallen
	b = Battle.new(s)
	b.launch(1,Fly.BACK)
	var f = b.shots[0]
	b.strike(f,1,Fly.BACK)
	b.strike(f,0,Fly.BODY)
	check(b.dragon.riders.size()==1 and b.dragon.weight==6.25 and b.unsettled()==6,"one weighted group across penetration")
	b.fly(2.4)
	check(s.fallen==previous_fallen+1 and b.unsettled()==5,"unattached hero retires with flight")
	var rate = b.dragon.recovery(s)
	b.dragon.advance(s,3.3)
	check(rate<b.dragon.recovery(s) and b.dragon.weight==0 and b.dragon.riders.size()==1,"weight ends before fall")
	b.dragon.advance(s,0.6)
	check(s.fallen==previous_fallen+f.n and b.dragon.riders.is_empty(),"riders counted once")
	var a = Battle.new(State.new())
	var c = Battle.new(State.new())
	for test in [a,c]:
		test.s.stage = 3
		test.s.pressure = 5000
		test.weak.rng.seed = 42
		test.weak.spawn(test.s)
	for frame in 240: a.advance(1.0/24)
	for frame in 1440: c.advance(1.0/144)
	check(a.s.snapshot()==c.s.snapshot(),"24 and 144 Hz simulation parity")

func test_legacy():
	var s = State.new()
	var b = Battle.new(s)
	b.advance(1.0)
	b.record(1,3600.0)
	b.advance(28.9)
	check(s.best_dps==0 and s.award()==0,"partial window")
	b.advance(0.1)
	check(s.best_dps==120 and s.award()==1,"full 30 second sample unlocks independently")
	b.advance(32.0)
	check(b.window_damage==0 and s.best_dps==120 and s.award()==1,"locked peak after idle")
	s.stage = 3
	b.dragon.weight = 90
	b.advance(5.0)
	check(b.rates[1]<20 and s.best_dps==120,"recovery reduction excluded from DPS")

func test_archive():
	var old = {"lv":[],"slots":[1,2,2],"stage":13,"gold":15.5,"hp":120*pow(1.8,12),
		"talents":[2,1],"points":4,"history":[14,12],"fallen":200,"clicks":88}
	old.lv.resize(22)
	old.lv.fill(1)
	var file = FileAccess.open(TEST_FILE,FileAccess.WRITE)
	file.store_var(old)
	file.close()
	var s = State.new()
	check(Save.read_into(s,TEST_FILE) and s.gold==7435.5 and s.stage==5 and s.lv[6]==0 and s.lv[8]==1
		and s.intro==2 and s.coin_story and s.history==old.history and s.points==4 and s.talents==[2,1]
		and is_equal_approx(s.pressure,s.threshold()/2) and s.fallen==200,"V0.1 migration and refund")
	var again = State.new()
	check(FileAccess.file_exists(TEST_FILE+".v01"),"archived V0.1 file")
	check(Save.read_into(again,TEST_FILE) and again.snapshot()==s.snapshot(),"migration idempotence")
	s = State.new()
	s.intro = 2
	var b = Battle.new(s)
	b.sling.press(b,Fly.BODY)
	b.advance(0.6)
	Save.write(s,TEST_FILE)
	check(Save.read_into(again,TEST_FILE) and again.snapshot()==s.snapshot(),"pending coin and DPS sample round trip")
	b = Battle.new(again)
	b.advance(1)
	check(b.first_coin and again.coin_story and again.gold>0,"true collection across reload")
	Save.write(again,TEST_FILE)
	var loaded = State.new()
	Save.read_into(loaded,TEST_FILE)
	check(loaded.intro==2 and loaded.coin_story and loaded.snapshot()==again.snapshot(),"story persisted")

func test_stress():
	var s = State.new()
	s.stage = 3
	s.lv[14] = 1000
	var b = Battle.new(s)
	var start = Time.get_ticks_usec()
	b.advance(10)
	print("stress ms=",(Time.get_ticks_usec()-start)/1000.0," rate=",b.rates[3]," flying=",b.shots.size()," hanging=",b.dragon.riders.size())
	check(b.rates[3]>6000 and b.shots.size()<8 and b.dragon.riders.size()<25 and b.dragon.weight>0,"logical load and bounded batches")
