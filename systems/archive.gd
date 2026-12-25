extends RefCounted

const PATH = "user://royal.save"
const RETIRED = {6:55, 7:165, 11:1100, 12:1500, 16:4600}

static func write(s,path=PATH,unsettled=0):
	var data = s.snapshot()
	data.fallen += unsettled
	var file = FileAccess.open(path+".tmp", FileAccess.WRITE)
	if not file: return false
	file.store_var(data)
	file.flush()
	var ok = file.get_error() == OK
	file.close()
	if not ok: return false
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path,path+".bak") != OK: return false
	return DirAccess.rename_absolute(path+".tmp",path) == OK

static func migrate(s,data):
	if not data.has_all(["stage","gold","hp","lv","slots","points","history","fallen","talents","clicks"]):
		return false
	if not data.lv is Array or data.lv.size()!=22 or data.stage < 1: return false
	var old_stage = int(data.stage)
	var progress = clampf(1-data.hp/(240*pow(1.8,old_stage-1)),0,1)
	var unlocked = 3 if data.lv[12] else (2 if data.lv[7] else 1)
	for k in ["points","history","fallen","talents","clicks","gold","lv"]:
		s.set(k,data[k])
	for id in RETIRED:
		s.gold += RETIRED[id]*s.lv[id]
		s.lv[id] = 0
	s.stage = maxi(unlocked,1+floori((old_stage-1)/3.0))
	s.pressure = progress*s.threshold()
	s.legacy_floor = maxi(0,old_stage-11)
	s.intro = 2
	s.coin_story = true
	s.hint = false
	return true

static func read_into(s,base=PATH):
	for path in [base,base+".bak"]:
		if not FileAccess.file_exists(path): continue
		var file = FileAccess.open(path,FileAccess.READ)
		if not file: continue
		var data = file.get_var()
		file.close()
		if not data is Dictionary: continue
		if not data.has("version"):
			if not migrate(s,data): continue
			if not FileAccess.file_exists(base+".v01"):
				if DirAccess.copy_absolute(path,base+".v01") != OK:
					push_warning("无法另存 V0.1 归档，保留常规轮换备份。")
			if not write(s,base): push_warning("旧档转换写入失败，稍后重试。")
			return true
		if data.version != 2 or not data.has_all(s.FIELDS): continue
		if not data.lv is Array or data.lv.size()!=s.lv.size() or data.stage<1: continue
		for k in s.FIELDS: s.set(k,data[k])
		return true
	return false
