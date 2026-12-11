class_name FishData
extends RefCounted
## Một con cá cụ thể. Hạng hiếm lấy từ loài (species_id), không lưu ở đây.

var id: String = ""
var species_id: String = ""
var size: int = 1  # Mức lớn. Số mức tối đa nhóm chưa chốt.
var is_plain: bool = false  # Cá trơn: bị bắt thì tuột về bể
var position: Vector2 = Vector2.ZERO


static func create(p_species_id: String, p_is_plain: bool = false) -> FishData:
	var f := FishData.new()
	f.id = IdUtil.new_id("fish")
	f.species_id = p_species_id
	f.is_plain = p_is_plain
	return f


## Bản sao có id mới (dùng khi cá bị trộm sang bể khác).
func duplicate_with_new_id() -> FishData:
	var f := FishData.from_dict(to_dict())
	f.id = IdUtil.new_id("fish")
	return f


func to_dict() -> Dictionary:
	return {
		"id": id,
		"species_id": species_id,
		"size": size,
		"is_plain": is_plain,
		"position": [position.x, position.y],
	}


static func from_dict(d: Dictionary) -> FishData:
	var f := FishData.new()
	f.id = str(d.get("id", ""))
	f.species_id = str(d.get("species_id", ""))
	f.size = int(d.get("size", 1))
	f.is_plain = bool(d.get("is_plain", false))
	var pos: Array = d.get("position", [0, 0])
	f.position = Vector2(float(pos[0]), float(pos[1]))
	return f
