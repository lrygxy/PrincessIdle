extends RefCounted

const B = preload("res://data/balance.json")
const Technology = preload("res://systems/technology.gd")
const Weapons = preload("res://systems/weapons.gd")
const Economy = preload("res://systems/economy.gd")
const Legacy = preload("res://systems/legacy.gd")
const FIELDS = ["gold","stage","pressure","lv","points","talents","history","fallen",
	"clicks","best_dps","sample_ticks","damage_log","legacy_floor","intro","coin_story","hint","coins"]
var cfg = B.data
var gold = 0.0
var stage = 1
var pressure = 0.0
var lv = []
var points = 0
var talents = [0,0]
var history = []
var fallen = 0
var clicks = 0
var best_dps = 0.0
var sample_ticks = 0
var damage_log = []
var legacy_floor = 0
var intro = 0
var coin_story = false
var hint = true
var coins = []

func _init():
	lv.resize(cfg.nodes.size())
	lv.fill(0)

func form():
	return mini(stage,3)-1

func threshold():
	return cfg.thresholds[form()] * pow(cfg.pressure_growth, maxi(stage-3,0))

func cost(i):
	return Technology.cost(self,i)

func buy(i):
	return Technology.buy(self,i)

func period(w):
	return Weapons.period(cfg,lv,w)

func count(w,rate):
	if w == 0: clicks += 1
	return Weapons.count(cfg,lv,clicks,w,rate)

func damage(w):
	return Weapons.damage(cfg,lv,talents,w)

func award():
	return Legacy.form_reward(self) + Legacy.dps_reward(self)

func snapshot():
	var data = {"version":2}
	for k in FIELDS: data[k] = get(k)
	return data.duplicate(true)
