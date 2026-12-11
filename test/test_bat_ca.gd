extends GutTest
## Luật quay bắt cá. Bể ma dựng tay để biết chắc trong bể có gì.


func _session(attacks: int = 5) -> StealSession:
	var u := UserData.new()
	u.level = 10
	u.attacks = attacks
	var s := StealSession.start(u, 1)
	s.ghost = TankData.create(TankData.OWNER_GHOST)
	return s


func _add(s: StealSession, species: String, plain: bool = false, lock: bool = false) -> FishData:
	var f := FishData.create(species, plain)
	s.ghost.fishes.append(f)
	if lock:
		s.ghost.locked_fish_id = f.id
	return f


# --- Điều kiện quay ---

func test_khong_du_luot_khong_quay_khong_doi_gi() -> void:
	var s := _session(0)
	_add(s, "koi")
	var res := s.attack()
	assert_eq(res.status, StealResult.Status.NOT_ENOUGH_ATTACKS)
	assert_eq(s.user.attacks, 0)
	assert_eq(s.ghost.fishes.size(), 1)
	assert_eq(s.user.tank.fishes.size(), 0)


func test_chi_con_ca_khoa_thi_khong_tru_luot() -> void:
	var s := _session(3)
	_add(s, "blade", false, true)
	var res := s.attack()
	assert_eq(res.status, StealResult.Status.NOTHING_TO_STEAL)
	assert_eq(s.user.attacks, 3, "không được mất lượt oan")


func test_quay_hop_le_tru_dung_mot_luot() -> void:
	var s := _session(3)
	_add(s, "koi")
	s.forced_roll = 1
	assert_true(s.attack().is_ok())
	assert_eq(s.user.attacks, 2)


# --- Số con bắt được ---

func test_quay_ra_0_van_mat_luot_va_khong_trom_gi() -> void:
	var s := _session(3)
	_add(s, "koi")
	s.forced_roll = 0
	var res := s.attack()
	assert_true(res.is_ok())
	assert_eq(res.stolen.size(), 0)
	assert_eq(s.user.attacks, 2)
	assert_eq(s.ghost.fishes.size(), 1)
	assert_eq(s.user.tank.fishes.size(), 0)


func test_quay_nhieu_hon_so_ca_co_the_bat_thi_bat_het() -> void:
	var s := _session()
	_add(s, "minnow")
	_add(s, "goldfish")
	_add(s, "blade", false, true)
	s.forced_roll = 99
	var res := s.attack()
	assert_eq(res.stolen.size(), 2, "chỉ có 2 con trộm được")


func test_phan_bo_quay_nam_trong_cau_hinh() -> void:
	var s := _session()
	var seen := {}
	for i in 3000:
		seen[s.roll_catch_count()] = true
	for k in seen:
		assert_true(StealConfig.CATCH_WEIGHTS.has(k), "ra số %d không có trong cấu hình" % k)
	assert_true(seen.has(0), "phải có thể ra 0")
	assert_eq(seen.size(), StealConfig.CATCH_WEIGHTS.size(), "mọi số trong cấu hình đều phải ra được")


# --- Cá khóa ---

func test_ca_khoa_khong_bao_gio_bi_trom() -> void:
	for seed_value in 200:
		var u := UserData.new()
		u.level = 30
		u.attacks = 50
		var s := StealSession.start(u, seed_value)
		s.forced_roll = 99
		var locked_id := s.ghost.locked_fish_id
		var res := s.attack()
		assert_false(res.stolen_from_ids.has(locked_id), "cá khóa bị trộm, seed %d" % seed_value)
		assert_not_null(s.ghost.find_fish(locked_id), "cá khóa phải còn trong bể ma")


# --- Cá trộm được ---

func test_ca_trom_la_ban_moi_trong_be_nguoi_choi_va_mat_khoi_be_ma() -> void:
	var s := _session()
	var orig := _add(s, "koi")
	_add(s, "blade", false, true)
	s.forced_roll = 1
	var res := s.attack()
	assert_eq(res.stolen.size(), 1)
	var copy := res.stolen[0]
	assert_ne(copy.id, orig.id, "bản mới phải có id khác")
	assert_eq(copy.species_id, "koi")
	assert_eq(res.stolen_from_ids, [orig.id])
	assert_eq(s.user.tank.fishes.size(), 1)
	assert_eq(s.user.tank.fishes[0].id, copy.id)
	assert_null(s.ghost.find_fish(orig.id), "cá đã trộm không còn trong bể ma")


func test_bao_toan_so_ca() -> void:
	for seed_value in 100:
		var u := UserData.new()
		u.level = 20
		u.attacks = 10
		var s := StealSession.start(u, seed_value)
		var before := s.ghost.fishes.size()
		var res := s.attack()
		assert_eq(s.ghost.fishes.size() + res.stolen.size(), before, "cá không tự sinh ra hay mất đi")
		assert_eq(s.user.tank.fishes.size(), res.stolen.size())


func test_khong_trom_lai_con_da_trom() -> void:
	var s := _session()
	_add(s, "koi")
	_add(s, "goldfish")
	_add(s, "blade", false, true)
	s.forced_roll = 99
	s.attack()
	var res2 := s.attack()
	assert_eq(res2.status, StealResult.Status.NOTHING_TO_STEAL, "hết cá để trộm")
	assert_eq(s.user.tank.fishes.size(), 2)


# --- Cá trơn và kẹp ---

func test_ca_tron_bi_bat_thi_tuot_ve_be() -> void:
	var s := _session()
	var plain := _add(s, "minnow", true)
	_add(s, "blade", false, true)
	s.forced_roll = 5
	var res := s.attack(false)
	assert_eq(res.stolen.size(), 0)
	assert_eq(res.slipped.size(), 1)
	assert_not_null(s.ghost.find_fish(plain.id), "cá trơn tuột phải còn trong bể ma")
	assert_eq(s.user.tank.fishes.size(), 0)


func test_khong_kep_ca_thuong_bat_duoc_nhieu_con() -> void:
	var s := _session()
	_add(s, "minnow")
	_add(s, "goldfish")
	_add(s, "koi")
	_add(s, "blade", false, true)
	s.forced_roll = 3
	assert_eq(s.attack(false).stolen.size(), 3, "không kẹp thì không giới hạn 1 con")


func test_co_kep_ca_tron_khong_tuot_nhung_chi_trom_toi_da_1() -> void:
	var s := _session()
	var plain := _add(s, "minnow", true)
	_add(s, "blade", false, true)
	s.forced_roll = 1
	var res := s.attack(true)
	assert_eq(res.stolen.size(), 1, "có kẹp: cá trơn không tuột")
	assert_eq(res.slipped.size(), 0)
	assert_eq(res.stolen[0].is_plain, true)
	assert_null(s.ghost.find_fish(plain.id))


func test_co_kep_bat_nhieu_van_chi_giu_1_con_phan_du_o_lai() -> void:
	var s := _session()
	_add(s, "minnow")
	_add(s, "goldfish", true)
	_add(s, "koi")
	_add(s, "blade", false, true)
	s.forced_roll = 3
	var res := s.attack(true)
	assert_eq(res.stolen.size(), 1)
	assert_eq(res.clamp_limited, 2)
	assert_eq(s.ghost.fishes.size(), 3, "2 con dư ở lại bể ma + cá khóa")
	assert_eq(res.slipped.size(), 0)
