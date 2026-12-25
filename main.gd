extends Node2D

const State = preload("res://systems/kingdom.gd")
const Save = preload("res://systems/archive.gd")
const Fly = preload("res://systems/flight.gd")
const Battle = preload("res://systems/battle.gd")
const Story = preload("res://systems/story.gd")
const ART = [preload("res://art/sling.svg"),preload("res://art/tramp.svg"),preload("res://art/gun.svg")]
const WAR = preload("res://art/hero.svg")
const OFFSET = Vector2(26,135)
const GOLD = Color("#f1cd85")
const PALE = Color("#f1e6d1")
const MINT = Color("#9fe0c3")
const INK = Color("#20282b")

var s = State.new()
var battle
var font = SystemFont.new()
var saved = 0.0
var sheet: Panel
var graph: Control
var selected = 0
var buy_button: Button
var balance_label: Label
var legacy_label: Label
var legacy_button: Button
var progress_label: Label
var research_buttons = {}
var zoom = 1.0
var pan = Vector2(10,8)
var mode = ""
var dialog: ConfirmationDialog
var question = ""
var isolated = false
var subtitle = -1.0
var status_note = ""

func _ready():
	isolated = OS.get_cmdline_user_args().has("--test")
	if isolated: get_window().title = "国王的第N位公主 · V0.2 试玩（不存档）"
	if not isolated: Save.read_into(s)
	battle = Battle.new(s)
	font.font_names = PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC"])
	button(self,"研究科技树   ↗",Vector2(1510,800),Vector2(373,64),open.bind("research"))
	button(self,"王室传承   ♜",Vector2(1510,880),Vector2(373,64),open.bind("legacy"))
	dialog = ConfirmationDialog.new()
	add_child(dialog)
	dialog.confirmed.connect(confirm)
	dialog.ok_button_text = "确认"
	dialog.cancel_button_text = "取消"
	if s.intro < 2: open("story")

func box(color,border=Color.TRANSPARENT):
	var st = StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(9)
	st.set_border_width_all(2)
	st.border_color = border
	return st

func button(parent,caption,p,extent,action,accent=false):
	var b = Button.new()
	parent.add_child(b)
	b.position = p
	b.size = extent
	b.text = caption
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",24)
	b.add_theme_color_override("font_color",INK if accent else PALE)
	b.add_theme_color_override("font_hover_color",INK if accent else Color.WHITE)
	b.add_theme_color_override("font_pressed_color",INK if accent else PALE)
	b.add_theme_color_override("font_disabled_color",Color("#a7afa9"))
	b.add_theme_stylebox_override("normal",box(GOLD if accent else Color("#38494a"),Color("#99865f")))
	b.add_theme_stylebox_override("hover",box(Color("#ffe2a8") if accent else Color("#47625d"),GOLD))
	b.add_theme_stylebox_override("pressed",box(Color("#d5ac65") if accent else INK,GOLD))
	b.add_theme_stylebox_override("disabled",box(Color("#202b30")))
	b.pressed.connect(action)
	return b

func title(parent,t,p,n,c=PALE):
	var l = Label.new()
	parent.add_child(l)
	l.position = p
	l.text = t
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func txt(p,t,n=24,c=PALE):
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func num(v):
	if v>=1e8: return "%.2f亿"%(v/1e8)
	if v>=1e4: return "%.2f万"%(v/1e4)
	return "%.1f"%v

func _draw():
	draw_rect(Rect2(0,0,1920,1080),INK)
	txt(Vector2(28,46),"王 家 档 案 馆     /     龙 境 战 事",20,GOLD)
	txt(Vector2(26,109),"国王的第 N 位公主",48)
	txt(Vector2(1040,95),"第 %03d 位公主    ·    北境王城"%(s.history.size()+1),26)
	draw_set_transform(OFFSET)
	draw_texture(preload("res://art/valley.svg"),Vector2.ZERO)
	draw_texture(preload("res://art/princess.svg"),Vector2(-34,29))
	draw_dragon()
	draw_battle()
	draw_set_transform(Vector2.ZERO)
	draw_ledger()
	draw_guidance()

func draw_dragon():
	var d = battle.dragon
	var pose = d.pose(s)
	pose.origin += OFFSET
	draw_set_transform_matrix(pose)
	if s.stage >= 3:
		var wing = PackedVector2Array(Fly.WING)
		draw_colored_polygon(wing,Color("#985466"))
		wing.append(wing[0])
		draw_polyline(wing,Color("#412f3b"),6,true)
		for index in [2,3,6,8]:
			draw_line(wing[0],wing[index],Color("#603b48"),5,true)
	var tint = Color("#a6bcca") if s.stage==2 else Color.WHITE
	draw_texture(preload("res://art/dragon.svg"),Vector2.ZERO,tint.lerp(Color("#ff9c80"),d.flash*3))
	if s.stage==2:
		for i in 12:
			var p = Vector2(583+(i%6)*44,271+floori(i/6.0)*42)
			var lift = d.loose*10*(1+i%2)
			var plate = PackedVector2Array([p,p+Vector2(35,-lift),p+Vector2(34,18-lift),
				p+Vector2(15,31-lift),p+Vector2(-3,18)])
			draw_colored_polygon(plate,Color("#7995a6"))
			draw_polyline(plate,Color("#3b4d59"),3,true)
			draw_line(p+Vector2(2,4),p+Vector2(29,4-lift),Color("#c3e0dd"),3,true)
			if d.loose>0.4:
				draw_polyline(PackedVector2Array([p+Vector2(13,0),p+Vector2(23,9),p+Vector2(12,23)]),INK,3)
	var shown = 0
	for rider in d.riders:
		if shown>=s.cfg.visible_riders: break
		var fall = maxf(0,rider.age-s.cfg.hang_time)/s.cfg.fall_time
		for j in mini(3,rider.n):
			if shown>=s.cfg.visible_riders: break
			var p = rider.p+Vector2(sin(shown*2.4)*34,cos(shown*1.7)*21+260*fall*fall)
			draw_texture_rect(WAR,Rect2(p-Vector2(13,13),Vector2(29,29)),false,Color(1,1,1,1-fall))
			shown += 1
	var weak = battle.weak
	if weak.life>0:
		var r = s.cfg.weak_radius
		draw_circle(weak.center,r+4,Color("#4222373b"))
		draw_arc(weak.center,r,0,TAU,64,INK,8,true)
		draw_arc(weak.center,r,-PI/2,TAU*weak.life/s.cfg.weak_life-PI/2,64,Color("#ffe391"),5,true)
		draw_circle(weak.center,12,Color("#fff3c0"))
		draw_circle(weak.center,7,Color("#cf5342"))
		for i in 4:
			var axis = Vector2.RIGHT.rotated(i*PI/2)
			draw_line(weak.center+axis*(r-7),weak.center+axis*(r+9),Color.WHITE,3,true)
	if weak.burst>0:
		draw_arc(weak.center,35+140*(0.45-weak.burst),0,TAU,48,Color(1,0.91,0.53,weak.burst*2),5,true)
	draw_set_transform(OFFSET)

func draw_battle():
	for w in mini(s.stage,3):
		var p = Fly.origin(w)
		var kick = battle.recoil[w]
		draw_rect(Rect2(p-Vector2(55,-3),Vector2(110,15)),Color("#514645"))
		draw_texture_rect(ART[w],Rect2(p-Vector2(52,85-kick*25),Vector2(105,87-kick*16)),false)
		if w==2 and kick>0.45:
			draw_circle(p-Vector2(42,68),kick*14,GOLD)
	for f in battle.shots:
		var t = f.age/f.span
		var p = Fly.pos(f,t)
		draw_line(p,Fly.pos(f,maxf(0,t-0.045)),Color("#ffedb4"),3,true)
		for j in mini(5,f.n):
			draw_set_transform(OFFSET+p+Vector2(j*10,-j*6),t*(9 if f.w==1 else 3)+j*0.2)
			draw_texture_rect(WAR,Rect2(-15,-15,30,30),false)
		draw_set_transform(OFFSET)
	for c in s.coins:
		var t = c.age/0.8
		var p = c.a.lerp(c.b,t)+Vector2.UP*430*t*(1-t)
		draw_circle(p,11,Color("#895b36"))
		draw_circle(p,8,GOLD)
		draw_line(p-Vector2(0,4),p+Vector2(0,4),Color("#a26e3d"),2)
	for l in battle.labels:
		var msg = ("击破！ " if l.bonus else "")+num(l.amount)
		var pos = l.p-Vector2(0,l.age*58+34)
		draw_string_outline(font,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,26,6,INK)
		txt(pos,msg,26,GOLD if l.bonus else PALE)

func draw_ledger():
	txt(Vector2(1510,169),"战 地 账 簿",21,GOLD)
	txt(Vector2(1510,232),"%s 金币"%num(s.gold),40)
	var stats = battle.rates
	var names = ["金币 / 秒","总伤害 / 秒","手动 DPS","自动 DPS","勇者 / 秒"]
	var vals = [stats[2],stats[0]+stats[1],stats[0],stats[1],stats[3]+stats[4]]
	for i in 5:
		txt(Vector2(1510,286+i*43),names[i],23)
		txt(Vector2(1720,286+i*43),num(vals[i]),23,GOLD)
	draw_line(Vector2(1510,486),Vector2(1882,486),Color("#52605e"),2)
	txt(Vector2(1510,538),"%s  ·  第 %d 阶"%[s.cfg.forms[s.form()],s.stage],30)
	draw_rect(Rect2(1510,566,372,13),Color("#455256"))
	draw_rect(Rect2(1510,566,372*s.pressure/s.threshold(),13),GOLD)
	txt(Vector2(1510,617),"压制  %s / %s"%[num(s.pressure),num(s.threshold())],22)
	var d = battle.dragon
	txt(Vector2(1510,660),"稳定恢复  %.2f / 秒"%d.recovery(s),22)
	var special = "击退后建造巨型蹦床"
	if s.stage==2: special = "松鳞中 · 压制 ×%.2f"%(s.cfg.iron_base+d.loose) if d.loose>0 else "厚鳞稳固 · 重砸可松鳞"
	if s.stage>=3: special = "负重 · 恢复速度下降 %.1f%%"%(100*d.relief(s))
	txt(Vector2(1510,706),special,23,MINT)
	var weak = battle.weak
	if weak.boost>0:
		txt(Vector2(1510,756),"全军伤害 +%d%%　剩 %.1f 秒"%[s.cfg.boost_step*s.lv[12]*100,weak.boost],22,GOLD)
	else:
		txt(Vector2(1510,756),("弱点消失  %.1f 秒"%weak.life if weak.life>0 else "弱点刷新  %.1f 秒"%weak.wait),22,GOLD)
	txt(Vector2(1510,1000),"预计传承   +%d 点"%s.award(),24,MINT)
	txt(Vector2(1510,1042),status_note if status_note!="" else "本局最佳 30 秒 DPS   "+num(s.best_dps),19)

func draw_guidance():
	if mode=="story": return
	var d = battle.dragon
	if d.transition>0:
		var msg = "击退普通巨龙！巨型蹦床已建成" if s.stage==2 else "击退铁鳞巨龙！勇者机关枪已建成"
		if s.stage>3: msg = "展翼巨龙再次站稳 · 第 %d 阶"%s.stage
		draw_style_box(box(INK,GOLD),Rect2(52,159,550,60))
		txt(Vector2(76,199),msg,25,GOLD)
	if subtitle>=0:
		txt(Vector2(45,1021),Story.COIN[int(subtitle/Story.SECONDS)],31,GOLD)
	elif s.hint or battle.hint_fade>0:
		var color = GOLD
		if not s.hint: color.a = battle.hint_fade/0.8
		txt(Vector2(45,1021),"点击巨龙，发射第一位勇者。",31,color)
	else:
		txt(Vector2(40,1003),"皇家弹弓　 ·　"+("按住连射" if s.lv[6] else "点击发射"),26,GOLD)
		txt(Vector2(40,1043),"瞄准金环，击破随机弱点。",21)
		if s.stage>=2: txt(Vector2(608,1014),"巨型蹦床  ·  自动",25,MINT)
		if s.stage>=3: txt(Vector2(1030,1014),"勇者机关枪  ·  自动",25,MINT)

func _process(dt):
	if mode!="story":
		battle.advance(dt)
		if battle.first_coin:
			battle.first_coin = false
			subtitle = 0
			persist()
		if subtitle>=0 and mode=="":
			subtitle += dt
			if subtitle>=Story.SECONDS*Story.COIN.size(): subtitle = -1
	if mode=="research": update_research()
	if mode=="legacy": update_legacy()
	saved += dt
	if saved>5: persist()
	queue_redraw()

func persist():
	saved = 0
	if isolated: return
	status_note = "" if Save.write(s,Save.PATH,battle.unsettled()) else "存档写入失败，请检查磁盘"

func _notification(what):
	if not battle: return
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_MOUSE_EXIT]:
		battle.sling.release()
	if what==NOTIFICATION_WM_CLOSE_REQUEST: persist()

func _input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		battle.sling.release()
	if e is InputEventMouseMotion and battle.sling.held:
		battle.sling.aim = local_target(e.position)
		if not e.button_mask & MOUSE_BUTTON_MASK_LEFT: battle.sling.release()

func local_target(p):
	return battle.dragon.pose(s).affine_inverse()*(p-OFFSET)

func _unhandled_input(e):
	if mode!="":
		if mode!="story" and e.is_action_pressed("ui_cancel"): close()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		battle.sling.press(battle,local_target(e.position))


func close():
	if is_instance_valid(sheet):
		sheet.hide()
		sheet.queue_free()
	research_buttons.clear()
	mode = ""

func open(which):
	if s.intro<2 and which!="story": return
	battle.sling.release()
	close()
	mode = which
	sheet = Panel.new()
	add_child(sheet)
	sheet.size = Vector2(1920,1080)
	sheet.add_theme_stylebox_override("panel",box(Color("#12191d99")))
	var card = Panel.new()
	sheet.add_child(card)
	card.add_theme_stylebox_override("panel",box(Color("#283336"),Color("#9e875e")))
	if which=="story":
		build_intro(card)
		return
	card.position = Vector2(70,85)
	card.size = Vector2(1780,910)
	title(card,"王家工程院   /   科技树" if which=="research" else "王室传承   /   历代公主",Vector2(45,30),37)
	button(card,"关闭 ×",Vector2(1580,27),Vector2(152,54),close)
	if which=="research": build_research(card)
	else: build_legacy(card)

func build_intro(card):
	card.position = Vector2(220,646)
	card.size = Vector2(1480,411)
	title(card,"皇家直达救援",Vector2(56,21),39,GOLD)
	title(card,"第 %d / 2 幕"%(s.intro+1),Vector2(1280,34),22)
	for i in 3:
		var line = Story.CARDS[s.intro][i]
		title(card,line[0],Vector2(60,102+63*i),27,MINT)
		title(card,line[1],Vector2(295,97+63*i),32)
	button(card,"跳过开场",Vector2(58,315),Vector2(202,61),advance_story.bind(true))
	button(card,"继续" if s.intro==0 else "开始营救",Vector2(1165,315),Vector2(255,61),advance_story.bind(false),true)

func advance_story(skip):
	if skip:
		s.coin_story = true
		s.intro = 2
	else:
		s.intro += 1
	if s.intro<2: open("story")
	else: close()
	persist()

func build_research(card):
	balance_label = title(card,"",Vector2(1100,37),27,GOLD)
	var viewport = Control.new()
	card.add_child(viewport)
	viewport.position = Vector2(32,108)
	viewport.size = Vector2(1715,565)
	viewport.clip_contents = true
	viewport.gui_input.connect(graph_input)
	graph = Control.new()
	viewport.add_child(graph)
	graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	graph.position = pan
	graph.scale = Vector2.ONE*zoom
	for group in 5:
		var x = 14+group*340
		var color = GOLD if group==2 else MINT
		title(graph,s.cfg.groups[group],Vector2(x+15,0),27,color)
		var stripe = ColorRect.new()
		graph.add_child(stripe)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripe.color = color.darkened(0.25)
		stripe.position = Vector2(x,50)
		stripe.size = Vector2(300,3)
		var index = 0
		for i in s.lv.size():
			var row = s.cfg.nodes[i]
			if int(row[2])!=group: continue
			var node = button(graph,"",Vector2(x,65+index*82),Vector2(300,74),select.bind(i),i==selected)
			node.add_theme_font_size_override("font_size",22)
			research_buttons[i] = node
			index += 1
	var choice = s.cfg.nodes[selected]
	title(card,choice[0]+"   Lv.%d / %d"%[s.lv[selected],choice[3]],Vector2(52,702),30,GOLD)
	title(card,choice[4],Vector2(52,754),25)
	title(card,"各项独立研究　 ·　 滚轮缩放，拖动空白处平移",Vector2(52,828),22,MINT)
	buy_button = button(card,"",Vector2(1270,733),Vector2(450,85),buy,true)
	update_research()

func update_research():
	balance_label.text = "金库　%s 金币"%num(s.gold)
	for i in research_buttons:
		var data = s.cfg.nodes[i]
		var locked = s.Technology.requirement(s,i)
		var detail = "%d 金币"%s.cost(i)
		if s.lv[i]>=data[3]: detail = "已满级"
		if locked!="": detail = "需击退普通巨龙" if data[2]==3 else "需击退铁鳞巨龙"
		var node = research_buttons[i]
		node.text = "%s   %d/%d\n%s"%[data[0],s.lv[i],data[3],detail]
		node.modulate = Color("#a0a5a6") if locked!="" else Color.WHITE
	var price = s.cost(selected)
	var requirement = s.Technology.requirement(s,selected)
	var full = s.lv[selected]>=s.cfg.nodes[selected][3]
	buy_button.disabled = full or requirement!="" or s.gold<price
	if full: buy_button.text = "已达满级"
	elif requirement!="": buy_button.text = requirement
	elif s.gold<price: buy_button.text = "还差 %d 金币"%ceili(price-s.gold)
	else: buy_button.text = "研究   ·   %d 金币"%price

func graph_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
		var old = zoom
		zoom = clampf(zoom*(1.12 if e.button_index==4 else 1/1.12),0.65,1.5)
		pan = e.position-(e.position-pan)*zoom/old
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pan += e.relative
	pan = pan.clamp(Vector2(minf(-10,1680-1710*zoom),minf(-8,555-550*zoom)),Vector2(55,35))
	graph.position = pan
	graph.scale = Vector2.ONE*zoom

func select(i):
	selected = i
	open("research")

func buy():
	if s.buy(selected): open("research")

func build_legacy(card):
	legacy_label = title(card,"",Vector2(54,132),28,GOLD)
	progress_label = title(card,"",Vector2(54,224),26)
	progress_label.add_theme_constant_override("line_spacing",16)
	for i in 2:
		var name_ = ["世袭剑术 +55%","下周目金库 +100"][i]
		var b = button(card,name_+"   Lv.%d · 1 点"%s.talents[i],Vector2(54+i*530,585),Vector2(485,70),train.bind(i))
		b.disabled = s.points<1
	legacy_button = button(card,"",Vector2(54,755),Vector2(530,76),ask.bind("rebirth"),true)
	button(card,"重置全部进度",Vector2(1385,766),Vector2(335,63),ask.bind("reset"))
	update_legacy()

func update_legacy():
	var form = s.Legacy.form_reward(s)
	var milestones = s.Legacy.dps_reward(s)
	legacy_label.text = "第 %d 位公主　　 可用传承点 %d　　 累计牺牲 %d　　 预计传承 +%d 点"%[s.history.size()+1,s.points,s.fallen,s.award()]
	var lines = PackedStringArray()
	lines.append("形态成就　+%d 点　　 已击退 %d 阶　 ·　 击退铁鳞起计分"%[form,s.stage-1])
	var dps = "最高完整 30 秒 DPS  "+num(s.best_dps)
	if s.sample_ticks<Battle.SAMPLE: dps = "采样中　%d / 30 秒"%floori(s.sample_ticks/60.0)
	lines.append("火力成就　+%d 点　　 %s"%[milestones,dps])
	var earned = PackedStringArray()
	for i in milestones: earned.append(str(int(s.cfg.milestones[i])))
	lines.append("已达成的 DPS　 "+("、".join(earned) if milestones else "暂无"))
	if milestones<s.cfg.milestones.size():
		var goal = s.cfg.milestones[milestones]
		lines.append("下一目标　 %d DPS　 ·　 距最佳纪录还差 %.2f DPS"%[goal,goal-s.best_dps])
	else: lines.append("本局全部火力成就已达成")
	lines.append("历代公主止步阶段　 "+str(s.history.slice(-16)) if s.history.size() else "历代公主止步阶段　 暂无")
	progress_label.text = "\n".join(lines)
	legacy_button.disabled = s.award()==0
	legacy_button.text = "放弃本代公主　 ·　 传承 +%d 点"%s.award()

func train(i):
	s.Legacy.train(s,i)
	persist()
	open("legacy")

func ask(q):
	question = q
	dialog.dialog_text = "确认清除全部进度，重新观看开场？" if q=="reset" else "确认放弃本代公主？金币、科技与装置将重置。"
	dialog.popup_centered()

func confirm():
	if question=="reset":
		s = State.new()
	elif question=="rebirth" and s.Legacy.rebirth(s):
		s.fallen += battle.unsettled()
	else:
		return
	question = ""
	battle = Battle.new(s)
	subtitle = -1
	selected = 0
	close()
	if s.intro<2: open("story")
	persist()
