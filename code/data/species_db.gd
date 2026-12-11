class_name SpeciesDb
extends RefCounted
## Danh sách loài cá TẠM. Phần của Tai (hạng hiếm, màu, hình) sẽ thay file này.
## rarity: 1 = thường ... 5 = rất hiếm.

const SPECIES := {
	"minnow": {"name": "Cá tép", "rarity": 1, "texture": "res://resources/fish.png"},
	"goldfish": {"name": "Cá vàng", "rarity": 2, "texture": "res://resources/fish.png"},
	"koi": {"name": "Cá koi", "rarity": 3, "texture": "res://resources/fish.png"},
	"angel": {"name": "Cá thần tiên", "rarity": 4, "texture": "res://resources/fish.png"},
	"blade": {"name": "Cá lưỡi dao", "rarity": 5, "texture": "res://resources/blade_fish.png"},
}


static func rarity_of(species_id: String) -> int:
	return int(SPECIES.get(species_id, {}).get("rarity", 0))


static func ids_with_rarity(rarity: int) -> Array[String]:
	var out: Array[String] = []
	for k in SPECIES:
		if SPECIES[k]["rarity"] == rarity:
			out.append(k)
	return out
