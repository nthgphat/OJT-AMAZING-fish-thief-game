class_name GhostTankGenerator
extends RefCounted
## Sinh bể ma theo cấp người chơi. Cùng cấp và cùng seed thì ra đúng cùng một bể
## (trừ id, vì id luôn mới).


static func generate(player_level: int, seed_value: int = -1) -> TankData:
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
		seed_value = rng.randi() & 0x7FFFFFFF  # Luôn không âm, để dùng lại được
	rng.seed = seed_value

	var tank := TankData.create(TankData.OWNER_GHOST)
	tank.seed = seed_value

	var max_rarity := GhostConfig.max_rarity_for_level(player_level)

	var fish_count := rng.randi_range(GhostConfig.FISH_MIN, GhostConfig.FISH_MAX)
	for i in fish_count:
		tank.fishes.append(_make_fish(rng, _pick_rarity(rng, max_rarity), false))

	var plain_count := rng.randi_range(GhostConfig.PLAIN_MIN, GhostConfig.PLAIN_MAX)
	for i in plain_count:
		tank.fishes.append(_make_fish(rng, 1, true))

	tank.locked_fish_id = _find_rarest_normal_fish(tank).id

	var decor_count := rng.randi_range(GhostConfig.DECOR_MIN, GhostConfig.DECOR_MAX)
	var free_cells: Array[Vector2i] = []
	for x in GhostConfig.DECOR_GRID.x:
		for y in GhostConfig.DECOR_GRID.y:
			free_cells.append(Vector2i(x, y))
	for i in decor_count:
		var d := DecorData.create(GhostConfig.DECOR_TYPES[rng.randi() % GhostConfig.DECOR_TYPES.size()])
		var idx := rng.randi() % free_cells.size()
		d.cell = free_cells[idx]
		free_cells.remove_at(idx)  # Mỗi ô chỉ một món
		tank.decors.append(d)

	return tank


static func _pick_rarity(rng: RandomNumberGenerator, max_rarity: int) -> int:
	var total := 0
	for r in range(1, max_rarity + 1):
		total += GhostConfig.RARITY_WEIGHT[r]
	var roll := rng.randi_range(1, total)
	for r in range(1, max_rarity + 1):
		roll -= GhostConfig.RARITY_WEIGHT[r]
		if roll <= 0:
			return r
	return 1


static func _make_fish(rng: RandomNumberGenerator, rarity: int, is_plain: bool) -> FishData:
	var options := SpeciesDb.ids_with_rarity(rarity)
	var f := FishData.create(options[rng.randi() % options.size()], is_plain)
	f.position = Vector2(
		rng.randf_range(GhostConfig.FISH_AREA.position.x, GhostConfig.FISH_AREA.end.x),
		rng.randf_range(GhostConfig.FISH_AREA.position.y, GhostConfig.FISH_AREA.end.y))
	return f


## Cá thường (không phải cá trơn) có hạng cao nhất. Cùng hạng thì lấy con đầu tiên.
static func _find_rarest_normal_fish(tank: TankData) -> FishData:
	var best: FishData = null
	for f in tank.fishes:
		if f.is_plain:
			continue
		if best == null or SpeciesDb.rarity_of(f.species_id) > SpeciesDb.rarity_of(best.species_id):
			best = f
	return best
