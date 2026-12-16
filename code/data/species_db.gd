class_name SpeciesDb
extends RefCounted
## Danh sách loài cá TẠM. Phần của Tai (hạng hiếm, màu, hình) sẽ thay file này.
## rarity: 1 = thường ... 5 = rất hiếm.

const RARITY_COMMON := "common"
const RARITY_RARE := "rare"
const COMMON_SPECIES := "minnow"
const RARE_SPECIES := "rare_fish"
const COMMON_EGG_TEXTURE := "res://resources/egg.png"
const RARE_EGG_TEXTURE := "res://resources/rare_egg.png"

const SPECIES := {
	"minnow": {"name": "Cá tép", "rarity": 1, "texture": "res://resources/fish.png"},
	"goldfish": {"name": "Cá vàng", "rarity": 2, "texture": "res://resources/fish.png"},
	"koi": {"name": "Cá koi", "rarity": 3, "texture": "res://resources/fish.png"},
	"angel": {"name": "Cá thần tiên", "rarity": 4, "texture": "res://resources/fish.png"},
	"blade": {"name": "Cá lưỡi dao", "rarity": 5, "texture": "res://resources/blade_fish.png"},
	"rare_fish": {"name": "Cá hiếm", "rarity": 5, "texture": "res://resources/rare_fish.png", "egg_rarity": "rare"},
}


static func egg_rarity_of(species_id: String) -> String:
	return str(SPECIES.get(species_id, {}).get("egg_rarity", RARITY_COMMON))


static func rarity_name_of(species_id: String) -> String:
	return "Rare" if egg_rarity_of(species_id) == RARITY_RARE else "Common"


static func species_for_egg_rarity(rarity: String) -> String:
	return RARE_SPECIES if rarity == RARITY_RARE else COMMON_SPECIES


static func egg_texture_for_rarity(rarity: String) -> String:
	return RARE_EGG_TEXTURE if rarity == RARITY_RARE else COMMON_EGG_TEXTURE


static func species_ids_for_egg_rarity(rarity: String) -> Array[String]:
	var out: Array[String] = []
	for k in SPECIES:
		if egg_rarity_of(k) == rarity:
			out.append(k)
	if out.is_empty():
		out.append(COMMON_SPECIES)
	return out


static func random_species_for_egg_rarity(rarity: String) -> String:
	return species_ids_for_egg_rarity(rarity).pick_random()


static func rarity_of(species_id: String) -> int:
	return int(SPECIES.get(species_id, {}).get("rarity", 0))


static func ids_with_rarity(rarity: int) -> Array[String]:
	var out: Array[String] = []
	for k in SPECIES:
		if SPECIES[k]["rarity"] == rarity:
			out.append(k)
	return out
