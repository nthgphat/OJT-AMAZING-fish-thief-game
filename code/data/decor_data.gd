class_name DecorData
extends RefCounted
## Một món đồ trang trí.

var id: String = ""
var decor_type_id: String = ""
var cell: Vector2i = Vector2i.ZERO  # Ô trong bể. Nhóm chưa chốt ô ghép hay tự do.


static func create(p_decor_type_id: String) -> DecorData:
	var d := DecorData.new()
	d.id = IdUtil.new_id("decor")
	d.decor_type_id = p_decor_type_id
	return d


func to_dict() -> Dictionary:
	return {
		"id": id,
		"decor_type_id": decor_type_id,
		"cell": [cell.x, cell.y],
	}


static func from_dict(d: Dictionary) -> DecorData:
	var r := DecorData.new()
	r.id = str(d.get("id", ""))
	r.decor_type_id = str(d.get("decor_type_id", ""))
	var c: Array = d.get("cell", [0, 0])
	r.cell = Vector2i(int(c[0]), int(c[1]))
	return r
