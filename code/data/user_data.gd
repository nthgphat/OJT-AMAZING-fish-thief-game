class_name UserData
extends RefCounted
## Người chơi: cấp, tiền, lượt, bể.

const SAVE_VERSION := 1

var level: int = 1
var money: int = 0
var spins: int = 10
var attacks: int = 0  # Lượt tấn công, tách riêng khỏi spins
var tank: TankData = TankData.create(TankData.OWNER_PLAYER)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"level": level,
		"money": money,
		"spins": spins,
		"attacks": attacks,
		"tank": tank.to_dict(),
	}


static func from_dict(d: Dictionary) -> UserData:
	var u := UserData.new()
	u.level = int(d.get("level", 1))
	u.money = int(d.get("money", 0))
	u.spins = int(d.get("spins", 10))
	u.attacks = int(d.get("attacks", 0))
	if d.has("tank"):
		u.tank = TankData.from_dict(d["tank"])
	return u
