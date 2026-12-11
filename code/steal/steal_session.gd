class_name StealSession
extends RefCounted
## Một lần đi trộm: người chơi, bể ma, quay bắt cá và việc trừ lượt tấn công.
##
## Luật:
## - Mỗi lần quay tốn ATTACK_COST lượt, quay ra số con bắt được (có thể 0).
## - Cá bị khóa (hiếm nhất) không bao giờ bị trộm.
## - Cá trơn bị bắt thì tuột về bể, trừ khi có kẹp. Có kẹp thì chỉ trộm tối đa
##   CLAMP_MAX_STOLEN con mỗi lần (phần dư ở lại bể ma).
## - Cá trộm được là bản mới (id mới) trong bể người chơi và biến mất khỏi bể ma.

const ATTACK_COST := 1
## Mọi cá đều dùng chung một hình bóng, để không lộ loài hay hạng hiếm qua hình dáng.
const SHADOW_TEXTURE := "res://resources/fish.png"

var user: UserData
var ghost: TankData
var rng := RandomNumberGenerator.new()
## Chỉ để test: >= 0 thì lần quay luôn ra đúng số này.
var forced_roll: int = -1


static func start(p_user: UserData, seed_value: int = -1) -> StealSession:
	var s := StealSession.new()
	s.user = p_user
	s.ghost = GhostTankGenerator.generate(p_user.level, seed_value)
	if seed_value < 0:
		s.rng.randomize()
	else:
		s.rng.seed = hash([seed_value, "steal"])
	return s


func can_attack() -> bool:
	return user.attacks >= ATTACK_COST


## Trừ lượt tấn công. Trả về false (và không trừ gì) nếu không đủ lượt.
func spend_attack() -> bool:
	if not can_attack():
		return false
	user.attacks -= ATTACK_COST
	return true


func is_locked(fish: FishData) -> bool:
	return fish.id == ghost.locked_fish_id


## Cá còn có thể bị bắt (mọi cá trừ cá khóa).
func stealable_fish() -> Array[FishData]:
	var out: Array[FishData] = []
	for f in ghost.fishes:
		if not is_locked(f):
			out.append(f)
	return out


func has_stealable() -> bool:
	return not stealable_fish().is_empty()


## Quay ra số con bắt được, theo StealConfig.CATCH_WEIGHTS.
func roll_catch_count() -> int:
	var total := 0
	for k in StealConfig.CATCH_WEIGHTS:
		total += StealConfig.CATCH_WEIGHTS[k]
	var roll := rng.randi_range(1, total)
	for k in StealConfig.CATCH_WEIGHTS:
		roll -= StealConfig.CATCH_WEIGHTS[k]
		if roll <= 0:
			return k
	return 0


## Một lần quay bắt cá. Không đủ lượt hoặc hết cá để trộm thì không trừ lượt.
func attack(use_clamp: bool = false) -> StealResult:
	var res := StealResult.new()
	if not can_attack():
		res.status = StealResult.Status.NOT_ENOUGH_ATTACKS
		return res
	var pool: Array = stealable_fish()
	if pool.is_empty():
		res.status = StealResult.Status.NOTHING_TO_STEAL
		return res

	spend_attack()
	res.rolled = forced_roll if forced_roll >= 0 else roll_catch_count()

	_shuffle(pool)
	var caught: Array = pool.slice(0, mini(res.rolled, pool.size()))

	var keep: Array = []
	for f in caught:
		if f.is_plain and not use_clamp:
			res.slipped.append(f)  # Tuột về bể, vẫn nằm trong bể ma
		else:
			keep.append(f)

	if use_clamp and keep.size() > StealConfig.CLAMP_MAX_STOLEN:
		res.clamp_limited = keep.size() - StealConfig.CLAMP_MAX_STOLEN
		keep = keep.slice(0, StealConfig.CLAMP_MAX_STOLEN)

	for f in keep:
		ghost.remove_fish(f.id)
		var copy: FishData = f.duplicate_with_new_id()
		user.tank.fishes.append(copy)
		res.stolen.append(copy)
		res.stolen_from_ids.append(f.id)
	return res


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
