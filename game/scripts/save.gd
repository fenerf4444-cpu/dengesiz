class_name Save
## Kalıcı kayıt: mod rekorları ve tamamlanan görevler (user://dengesiz.cfg).

const PATH := "user://dengesiz.cfg"
static var _cfg: ConfigFile


static func _c() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(PATH)
	return _cfg


static func best(mode: String) -> float:
	return float(_c().get_value("best", mode, 0.0))


static func set_best(mode: String, h: float) -> void:
	_c().set_value("best", mode, h)
	_c().save(PATH)


static func mission_done(id: String) -> bool:
	return bool(_c().get_value("missions", id, false))


static func set_mission_done(id: String) -> void:
	_c().set_value("missions", id, true)
	_c().save(PATH)
