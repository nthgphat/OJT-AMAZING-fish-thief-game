extends GutTest

const TMP_SAVE := "user://test_save.json"


func after_each() -> void:
	if FileAccess.file_exists(TMP_SAVE):
		DirAccess.remove_absolute(TMP_SAVE)


func test_id_khong_trung() -> void:
	var seen := {}
	for i in 1000:
		seen[IdUtil.new_id("fish")] = true
	assert_eq(seen.size(), 1000, "1000 id phải khác nhau hết")


func test_ca_doi_qua_dict_va_nguoc_lai() -> void:
	var f := FishData.create("koi", true)
	f.size = 2
	f.position = Vector2(10.5, 20)
	var g := FishData.from_dict(f.to_dict())
	assert_eq(g.id, f.id)
	assert_eq(g.species_id, "koi")
	assert_eq(g.size, 2)
	assert_true(g.is_plain)
	assert_eq(g.position, Vector2(10.5, 20))


func test_ca_tu_dict_thieu_truong_dung_gia_tri_mac_dinh() -> void:
	var g := FishData.from_dict({"id": "x"})
	assert_eq(g.size, 1)
	assert_false(g.is_plain)
	assert_eq(g.position, Vector2.ZERO)


func test_ban_sao_ca_co_id_moi_giu_loai() -> void:
	var f := FishData.create("koi")
	var c := f.duplicate_with_new_id()
	assert_ne(c.id, f.id)
	assert_eq(c.species_id, "koi")


func test_be_them_tim_xoa_ca() -> void:
	var t := TankData.create()
	var f := FishData.create("minnow")
	t.fishes.append(f)
	assert_eq(t.find_fish(f.id), f)
	assert_true(t.remove_fish(f.id))
	assert_null(t.find_fish(f.id))
	assert_false(t.remove_fish("khong_co"), "xóa cá không có phải trả false")


func test_nguoi_choi_mac_dinh() -> void:
	var u := UserData.new()
	assert_eq(u.money, 0)
	assert_eq(u.spins, 10)
	assert_eq(u.attacks, 0)
	assert_eq(u.tank.owner, TankData.OWNER_PLAYER)


func test_luu_roi_doc_lai_giong_het() -> void:
	var u := UserData.new()
	u.level = 7
	u.money = 123
	u.spins = 4
	u.attacks = 2
	u.tank.fishes.append(FishData.create("angel"))
	u.tank.decors.append(DecorData.create("rock"))
	u.tank.locked_fish_id = u.tank.fishes[0].id
	assert_true(SaveStore.save(u, TMP_SAVE))
	var r := SaveStore.load_user(TMP_SAVE)
	assert_not_null(r)
	assert_eq(r.level, 7)
	assert_eq(r.money, 123)
	assert_eq(r.spins, 4)
	assert_eq(r.attacks, 2)
	assert_eq(r.tank.fishes.size(), 1)
	assert_eq(r.tank.fishes[0].id, u.tank.fishes[0].id)
	assert_eq(r.tank.decors[0].decor_type_id, "rock")
	assert_eq(r.tank.locked_fish_id, u.tank.locked_fish_id)


func test_doc_file_khong_ton_tai_tra_null() -> void:
	assert_null(SaveStore.load_user("user://khong_co_file_nay.json"))


func test_doc_file_hong_tra_null() -> void:
	var f := FileAccess.open(TMP_SAVE, FileAccess.WRITE)
	f.store_string("{ day khong phai json")
	f.close()
	assert_null(SaveStore.load_user(TMP_SAVE))


func test_doc_file_phien_ban_la_tra_null() -> void:
	var f := FileAccess.open(TMP_SAVE, FileAccess.WRITE)
	f.store_string('{"version": 999, "money": 5}')
	f.close()
	assert_null(SaveStore.load_user(TMP_SAVE))


func test_hang_hiem_cua_loai() -> void:
	assert_eq(SpeciesDb.rarity_of("blade"), 5)
	assert_eq(SpeciesDb.rarity_of("khong_co"), 0)
	assert_eq(SpeciesDb.ids_with_rarity(1), ["minnow"])
