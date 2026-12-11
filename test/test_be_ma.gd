extends GutTest

const LEVELS := [1, 5, 6, 11, 16, 21, 50]


func _normal_fish(t: TankData) -> Array:
	return t.fishes.filter(func(f): return not f.is_plain)


func _plain_fish(t: TankData) -> Array:
	return t.fishes.filter(func(f): return f.is_plain)


func test_hang_hiem_mo_theo_cap() -> void:
	assert_eq(GhostConfig.max_rarity_for_level(1), 1)
	assert_eq(GhostConfig.max_rarity_for_level(5), 1)
	assert_eq(GhostConfig.max_rarity_for_level(6), 2)
	assert_eq(GhostConfig.max_rarity_for_level(21), 5)
	assert_eq(GhostConfig.max_rarity_for_level(999), 5, "không vượt hạng 5")
	assert_eq(GhostConfig.max_rarity_for_level(0), 1, "cấp sai vẫn ra hạng 1")


func test_so_luong_trong_khoang_cho_phep() -> void:
	for level in LEVELS:
		for s in 60:
			var t := GhostTankGenerator.generate(level, s)
			var n := _normal_fish(t).size()
			var p := _plain_fish(t).size()
			assert_between(n, GhostConfig.FISH_MIN, GhostConfig.FISH_MAX, "cá thường cấp %d seed %d" % [level, s])
			assert_between(p, GhostConfig.PLAIN_MIN, GhostConfig.PLAIN_MAX, "cá trơn")
			assert_between(t.decors.size(), GhostConfig.DECOR_MIN, GhostConfig.DECOR_MAX, "đồ trang trí")
			assert_eq(t.owner, TankData.OWNER_GHOST)


func test_khong_ca_nao_vuot_hang_cua_cap() -> void:
	for level in LEVELS:
		var max_r := GhostConfig.max_rarity_for_level(level)
		for s in 60:
			var t := GhostTankGenerator.generate(level, s)
			for f in _normal_fish(t):
				assert_lte(SpeciesDb.rarity_of(f.species_id), max_r, "cấp %d seed %d" % [level, s])


func test_ca_hiem_nhat_bi_khoa() -> void:
	for level in LEVELS:
		for s in 60:
			var t := GhostTankGenerator.generate(level, s)
			var locked := t.find_fish(t.locked_fish_id)
			assert_not_null(locked, "phải có cá bị khóa")
			assert_false(locked.is_plain, "cá trơn không được khóa")
			var top := 0
			for f in _normal_fish(t):
				top = maxi(top, SpeciesDb.rarity_of(f.species_id))
			assert_eq(SpeciesDb.rarity_of(locked.species_id), top, "khóa đúng con hiếm nhất")


func test_cung_seed_ra_cung_be() -> void:
	var a := GhostTankGenerator.generate(12, 777)
	var b := GhostTankGenerator.generate(12, 777)
	assert_eq(a.seed, 777)
	assert_eq(a.fishes.size(), b.fishes.size())
	for i in a.fishes.size():
		assert_eq(a.fishes[i].species_id, b.fishes[i].species_id)
		assert_eq(a.fishes[i].is_plain, b.fishes[i].is_plain)
		assert_eq(a.fishes[i].position, b.fishes[i].position)
	assert_eq(a.decors.size(), b.decors.size())
	assert_ne(a.id, b.id, "id luôn mới")


func test_khong_co_seed_van_sinh_duoc_va_luu_lai_seed() -> void:
	for i in 200:  # Seed ngẫu nhiên, nên thử nhiều lần
		var t := GhostTankGenerator.generate(10)
		assert_gte(t.seed, 0, "seed phải không âm")
		var again := GhostTankGenerator.generate(10, t.seed)
		assert_eq(again.fishes.size(), t.fishes.size(), "sinh lại bằng seed đã lưu ra cùng bể")
		for k in t.fishes.size():
			assert_eq(again.fishes[k].species_id, t.fishes[k].species_id)


func test_id_trong_be_khong_trung() -> void:
	var t := GhostTankGenerator.generate(30, 5)
	var seen := {}
	for f in t.fishes:
		seen[f.id] = true
	for d in t.decors:
		seen[d.id] = true
	assert_eq(seen.size(), t.fishes.size() + t.decors.size())


func test_do_trang_tri_khong_trung_o() -> void:
	for s in 100:
		var t := GhostTankGenerator.generate(20, s)
		var cells := {}
		for d in t.decors:
			assert_false(cells.has(d.cell), "hai món cùng một ô, seed %d" % s)
			cells[d.cell] = true
			assert_true(d.cell.x >= 0 and d.cell.x < GhostConfig.DECOR_GRID.x and d.cell.y >= 0 and d.cell.y < GhostConfig.DECOR_GRID.y)


func test_cac_be_khac_seed_co_khac_nhau() -> void:
	var sizes := {}
	for s in 50:
		sizes[GhostTankGenerator.generate(20, s).fishes.size()] = true
	assert_gt(sizes.size(), 1, "50 bể không thể có cùng số cá")


func test_be_ma_luu_va_doc_giu_nguyen_cá_khóa() -> void:
	var t := GhostTankGenerator.generate(15, 3)
	var r := TankData.from_dict(t.to_dict())
	assert_eq(r.locked_fish_id, t.locked_fish_id)
	assert_eq(r.owner, TankData.OWNER_GHOST)
	assert_eq(r.fishes.size(), t.fishes.size())
