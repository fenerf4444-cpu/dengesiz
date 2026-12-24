class_name Save
## Kalıcı kayıt: rekorlar, görevler, seviye (xp), günün hedefi, seçili mekân/masa (user://dengesiz.cfg).

const PATH := "user://dengesiz.cfg"
static var _cfg: ConfigFile

## Seviye ödülleri: [seviye, tür, kimlik, ad]
const UNLOCKS := [
	[2, "table", "MERMER_TEZGAH", "Mermer Tezgâh"], [3, "env", "KIRAATHANE", "Kıraathane"], [4, "table", "CUHA_ORTU", "Kahve Çuhası"],
	[5, "env", "OFIS", "Ofis"], [6, "table", "CELIK_TEZGAH", "Çelik Tezgâh"], [7, "env", "COCUK_ODASI", "Çocuk Odası"],
	[8, "table", "DOGAL_TRAVERTEN", "Doğal Traverten"], [9, "env", "TAMIRHANE", "Tamirhane"],
]
const DAILY := [
	{"key": "place", "target": 30.0, "text": "Bugün 30 eşya bırak"},
	{"key": "perfect", "target": 6.0, "text": "6 mükemmel yerleştirme yap"},
	{"key": "break", "target": 20.0, "text": "Kır Geç'te 20 eşya kır"},
	{"key": "height", "target": 0.7, "text": "0.70 m'lik kule kur"},
	{"key": "games", "target": 4.0, "text": "4 oyun oyna"},
]
const DAILY_XP := 120


static func _c() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(PATH)
	return _cfg


static func get_v(sec: String, key: String, def: Variant) -> Variant:
	return _c().get_value(sec, key, def)


static func set_v(sec: String, key: String, v: Variant) -> void:
	_c().set_value(sec, key, v)
	_c().save(PATH)


static func best(mode: String) -> float:
	return float(get_v("best", mode, 0.0))


static func set_best(mode: String, h: float) -> void:
	set_v("best", mode, h)


static func mission_done(id: String) -> bool:
	return bool(get_v("missions", id, false))


static func set_mission_done(id: String) -> void:
	set_v("missions", id, true)


# ------------------------------------------------------------------ seviye
static func xp() -> int:
	return int(get_v("player", "xp", 0))


## n. seviyeye ulaşmak için gereken toplam xp: 0, 150, 450, 900...
static func xp_for(level_n: int) -> int:
	return 75 * level_n * (level_n - 1)


static func level() -> int:
	var l := 1
	while xp() >= xp_for(l + 1):
		l += 1
	return l


static func level_progress() -> float:
	var l := level()
	return float(xp() - xp_for(l)) / float(xp_for(l + 1) - xp_for(l))


## xp ekler; atlanan seviyelerde açılan ödüllerin adlarını döndürür
static func add_xp(n: int) -> Array:
	var before := level()
	set_v("player", "xp", xp() + n)
	var out := []
	for u in UNLOCKS:
		if u[0] > before and u[0] <= level():
			out.append(u[3])
	return out


static func unlocked(kind: String) -> Array:
	var out := ["MUTFAK"] if kind == "env" else ["CEVIZ_MASA"]
	for u in UNLOCKS:
		if u[1] == kind and level() >= u[0]:
			out.append(u[2])
	return out


static func next_unlock() -> Array:
	for u in UNLOCKS:
		if u[0] > level():
			return u
	return []


static func selected(kind: String) -> String:
	var v := String(get_v("player", kind, ""))
	var list := unlocked(kind)
	return v if v in list else String(list[0])


# ------------------------------------------------------------------ günün hedefi
static func daily() -> Dictionary:
	var today := Time.get_date_string_from_system()
	if String(get_v("daily", "date", "")) != today:
		set_v("daily", "date", today)
		set_v("daily", "progress", 0.0)
		set_v("daily", "done", false)
	var d: Dictionary = DAILY[absi(hash(today)) % DAILY.size()].duplicate()
	d["progress"] = minf(float(get_v("daily", "progress", 0.0)), d["target"])
	d["done"] = bool(get_v("daily", "done", false))
	return d


## stats: {place, perfect, break, height, games}; hedef yeni tamamlandıysa true
static func daily_add(stats: Dictionary) -> bool:
	var d := daily()
	if d["done"]:
		return false
	var add := float(stats.get(d["key"], 0.0))
	var p: float = maxf(d["progress"], add) if d["key"] == "height" else d["progress"] + add
	set_v("daily", "progress", p)
	if p >= float(d["target"]) - 0.0001:
		set_v("daily", "done", true)
		return true
	return false
