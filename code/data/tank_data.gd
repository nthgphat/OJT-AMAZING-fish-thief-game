class_name TankData
extends RefCounted
## Một bể: của người chơi hoặc bể ma.

const OWNER_PLAYER := "player"
const OWNER_GHOST := "ghost"

var id: String = ""
var owner: String = OWNER_PLAYER
var fishes: Array[FishData] = []
var decors: Array[DecorData] = []
var eggs: Array[EggData] = []
var locked_fish_id: String = ""  # Cá hiếm nhất của bể ma, không trộm được
var seed: int = 0  # Để sinh lại đúng bể ma đó


static func create(p_owner: String = OWNER_PLAYER) -> TankData:
	var t := TankData.new()
	t.id = IdUtil.new_id("tank")
	t.owner = p_owner
	return t


func find_fish(fish_id: String) -> FishData:
	for f in fishes:
		if f.id == fish_id:
			return f
	return null


func remove_fish(fish_id: String) -> bool:
	for i in fishes.size():
		if fishes[i].id == fish_id:
			fishes.remove_at(i)
			return true
	return false


func remove_decor(decor_id: String) -> bool:
	for i in decors.size():
		if decors[i].id == decor_id:
			decors.remove_at(i)
			return true
	return false


func to_dict() -> Dictionary:
	var fish_list: Array = []
	for f in fishes:
		fish_list.append(f.to_dict())
	var decor_list: Array = []
	for d in decors:
		decor_list.append(d.to_dict())
	var egg_list: Array = []
	for e in eggs:
		egg_list.append(e.to_dict())
	return {
		"id": id,
		"owner": owner,
		"fishes": fish_list,
		"decors": decor_list,
		"eggs": egg_list,
		"locked_fish_id": locked_fish_id,
		"seed": seed,
	}


static func from_dict(d: Dictionary) -> TankData:
	var t := TankData.new()
	t.id = str(d.get("id", ""))
	t.owner = str(d.get("owner", OWNER_PLAYER))
	for fd in d.get("fishes", []):
		t.fishes.append(FishData.from_dict(fd))
	for dd in d.get("decors", []):
		t.decors.append(DecorData.from_dict(dd))
	for ed in d.get("eggs", []):
		t.eggs.append(EggData.from_dict(ed))
	t.locked_fish_id = str(d.get("locked_fish_id", ""))
	t.seed = int(d.get("seed", 0))
	return t
