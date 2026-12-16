class_name EggData
extends RefCounted
## Một quả trứng đang ấp. Loại trứng lấy theo loài cá sẽ nở.

var id: String = ""
var species_id: String = ""
var time_left: int = 0  # Giây còn lại tới khi nở


static func create(p_species_id: String, hatch_time: int = -1) -> EggData:
	var e := EggData.new()
	e.id = IdUtil.new_id("egg")
	e.species_id = p_species_id
	e.time_left = hatch_time if hatch_time >= 0 else GameConfig.EGG_HATCH_TIME
	return e


func to_dict() -> Dictionary:
	return {
		"id": id,
		"species_id": species_id,
		"time_left": time_left,
	}


static func from_dict(d: Dictionary) -> EggData:
	var e := EggData.new()
	e.id = str(d.get("id", ""))
	e.species_id = str(d.get("species_id", ""))
	e.time_left = int(d.get("time_left", GameConfig.EGG_HATCH_TIME))
	return e
