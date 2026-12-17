class_name EggData
extends RefCounted
## Một quả trứng đang ấp. Trứng chỉ có hạng (common / rare); loài cá sẽ nở được chọn ngẫu nhiên khi ấp xong.

var id: String = ""
var rarity: String = SpeciesDb.RARITY_COMMON  # common / rare
var time_left: int = 0  # Giây còn lại tới khi nở


static func create(p_rarity_or_species: String = SpeciesDb.RARITY_COMMON, hatch_time: int = -1) -> EggData:
	var e := EggData.new()
	e.id = IdUtil.new_id("egg")
	e.rarity = _normalize_rarity(p_rarity_or_species)
	e.time_left = hatch_time if hatch_time >= 0 else GameConfig.EGG_HATCH_TIME
	return e


static func _normalize_rarity(value: String) -> String:
	if value == SpeciesDb.RARITY_COMMON or value == SpeciesDb.RARITY_RARE:
		return value
	return SpeciesDb.egg_rarity_of(value)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"rarity": rarity,
		"time_left": time_left,
	}


static func from_dict(d: Dictionary) -> EggData:
	var e := EggData.new()
	e.id = str(d.get("id", ""))
	if d.has("rarity"):
		e.rarity = _normalize_rarity(str(d["rarity"]))
	else:
		e.rarity = _normalize_rarity(str(d.get("species_id", "")))
	e.time_left = int(d.get("time_left", GameConfig.EGG_HATCH_TIME))
	return e
