extends GutTest
## Sinh sản: menu chọn 2 cá tạo trứng, trứng ấp 1 giờ, tab Eggs trong kho, ấp nhanh bằng tiền.

const TEST_SAVE := "user://test_breeding_save.json"
const GAME_SCENE := "res://code/game.tscn"


func before_each() -> void:
	_delete_save()


func after_each() -> void:
	_delete_save()


func _delete_save() -> void:
	for p in [TEST_SAVE, TEST_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _make_game() -> Game:
	var g: Game = load(GAME_SCENE).instantiate()
	g.save_path = TEST_SAVE
	add_child_autofree(g)
	await wait_frames(3)
	return g


func _breeding_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is BreedingPopup and not n.is_queued_for_deletion())


func _inventory_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is InventoryPopup and not n.is_queued_for_deletion())


func _click(c: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	c._gui_input(ev)


func _fish_node_count(g: Game) -> int:
	return g.fishes.get_children().filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()).size()


func _open_inventory(g: Game, tab: int = 2) -> InventoryPopup:
	g.open_inventory()
	await wait_frames(3)
	var popup: InventoryPopup = _inventory_popups(g)[0]
	popup.tabs.current_tab = tab
	await wait_frames(3)
	return popup


# --- Dữ liệu trứng ---

func test_trung_mac_dinh_1_gio_va_luu_doc() -> void:
	var e := EggData.create("koi")
	assert_eq(e.rarity, SpeciesDb.RARITY_COMMON)
	assert_eq(e.time_left, GameConfig.EGG_HATCH_TIME)
	assert_eq(GameConfig.EGG_HATCH_TIME, 3600)
	var r := EggData.from_dict(e.to_dict())
	assert_eq(r.id, e.id)
	assert_eq(r.rarity, SpeciesDb.RARITY_COMMON)
	assert_eq(r.time_left, 3600)


func test_trung_hang_hai_loai_va_ca_hang() -> void:
	var rare := EggData.create(SpeciesDb.RARE_SPECIES)
	assert_eq(rare.rarity, SpeciesDb.RARITY_RARE)
	assert_eq(SpeciesDb.egg_rarity_of(SpeciesDb.COMMON_SPECIES), SpeciesDb.RARITY_COMMON)
	assert_eq(SpeciesDb.egg_rarity_of(SpeciesDb.RARE_SPECIES), SpeciesDb.RARITY_RARE)
	assert_eq(SpeciesDb.rarity_name_of("minnow"), "Common")
	assert_eq(SpeciesDb.rarity_name_of("rare_fish"), "Rare")
	assert_eq(SpeciesDb.SPECIES["rare_fish"]["texture"], "res://resources/rare_fish.png")
	var r := EggData.from_dict(rare.to_dict())
	assert_eq(r.rarity, SpeciesDb.RARITY_RARE)


func test_trung_duoc_luu_cung_be() -> void:
	var g := await _make_game()
	g.add_egg("koi", 1234)
	g.save_now()
	var saved := SaveStore.load_user(TEST_SAVE)
	assert_not_null(saved)
	assert_eq(saved.tank.eggs.size(), 1)
	assert_eq(saved.tank.eggs[0].rarity, SpeciesDb.RARITY_COMMON)
	assert_eq(saved.tank.eggs[0].time_left, 1234)


# --- Menu sinh sản ---

func test_nut_breeding_mo_menu_va_dong_khi_bam_ngoai() -> void:
	var g := await _make_game()
	assert_false(g.breeding_button == null)
	g.breeding_button.pressed.emit()
	await wait_frames(2)
	assert_eq(_breeding_popups(g).size(), 1)
	assert_not_null(g._breeding_popup)
	g.open_breeding()
	assert_eq(_breeding_popups(g).size(), 1, "chỉ mở một menu")
	var popup: BreedingPopup = _breeding_popups(g)[0]
	_click(popup, Vector2(2, 2))
	await wait_frames(2)
	assert_null(g._breeding_popup)
	assert_true(_breeding_popups(g).is_empty())


func test_bam_trong_menu_sinh_san_khong_dong() -> void:
	var g := await _make_game()
	g.open_breeding()
	await wait_frames(2)
	var popup: BreedingPopup = _breeding_popups(g)[0]
	_click(popup, popup.panel.get_global_rect().get_center())
	assert_false(popup.is_queued_for_deletion())


func test_can_it_nhat_2_ca_moi_cho_sinh_san() -> void:
	var g := await _make_game()
	g.open_breeding()
	await wait_frames(2)
	var popup: BreedingPopup = _breeding_popups(g)[0]
	assert_eq(popup.parent1_option.item_count, 1)
	assert_true(popup.breed_button.disabled)
	popup.breed_button.pressed.emit()
	assert_eq(g.user.tank.eggs.size(), 0)
	assert_eq(popup.message_label.text, "Need at least 2 fish.")


func test_chon_2_ca_va_bam_breed_tao_trung() -> void:
	var g := await _make_game()
	g.add_fish("koi")
	g.open_breeding()
	await wait_frames(2)
	var popup: BreedingPopup = _breeding_popups(g)[0]
	assert_eq(popup.parent1_option.item_count, 2)
	assert_eq(popup.parent2_option.item_count, 2)
	assert_false(popup.breed_button.disabled)
	assert_eq(popup.parent1_option.selected, 0)
	assert_eq(popup.parent2_option.selected, 1)
	popup.breed_button.pressed.emit()
	assert_eq(g.user.tank.eggs.size(), 1)
	assert_true(g.user.tank.eggs[0].rarity in [SpeciesDb.RARITY_COMMON, SpeciesDb.RARITY_RARE])
	assert_eq(g.user.tank.eggs[0].time_left, GameConfig.EGG_HATCH_TIME)
	assert_eq(popup.message_label.text, "Egg obtained!")
	assert_false(popup.is_queued_for_deletion(), "menu vẫn mở")


func test_ty_le_trung_hang_theo_ca_bo_me() -> void:
	var g := await _make_game()
	var common_a := FishData.create(SpeciesDb.COMMON_SPECIES)
	var common_b := FishData.create(SpeciesDb.COMMON_SPECIES)
	var rare_a := FishData.create(SpeciesDb.RARE_SPECIES)
	var rare_b := FishData.create(SpeciesDb.RARE_SPECIES)
	assert_almost_eq(g.breed_rare_egg_chance(common_a, common_b), 0.1, 0.0001)
	assert_almost_eq(g.breed_rare_egg_chance(rare_a, rare_b), 0.5, 0.0001)
	assert_almost_eq(g.breed_rare_egg_chance(common_a, rare_a), 0.3, 0.0001)


func test_breed_egg_chon_hang_theo_roll() -> void:
	var g := await _make_game()
	var common_a := FishData.create(SpeciesDb.COMMON_SPECIES)
	var common_b := FishData.create(SpeciesDb.COMMON_SPECIES)
	var rare_a := FishData.create(SpeciesDb.RARE_SPECIES)
	var rare_b := FishData.create(SpeciesDb.RARE_SPECIES)

	var e := g.breed_egg(common_a, common_b, 0.09)
	assert_eq(e.rarity, SpeciesDb.RARITY_RARE)
	e = g.breed_egg(common_a, common_b, 0.1)
	assert_eq(e.rarity, SpeciesDb.RARITY_COMMON)
	e = g.breed_egg(common_a, rare_a, 0.29)
	assert_eq(e.rarity, SpeciesDb.RARITY_RARE)
	e = g.breed_egg(common_a, rare_a, 0.3)
	assert_eq(e.rarity, SpeciesDb.RARITY_COMMON)
	e = g.breed_egg(rare_a, rare_b, 0.49)
	assert_eq(e.rarity, SpeciesDb.RARITY_RARE)
	e = g.breed_egg(rare_a, rare_b, 0.5)
	assert_eq(e.rarity, SpeciesDb.RARITY_COMMON)


func test_trung_ngau_nhien_chi_co_hai_hang() -> void:
	var g := await _make_game()
	var seen := {}
	for i in 100:
		var e := g.add_random_egg()
		assert_true(e.rarity in [SpeciesDb.RARITY_COMMON, SpeciesDb.RARITY_RARE])
		seen[e.rarity] = true
	assert_gt(seen.size(), 1, "phải có cả trứng thường và trứng hiếm")


func test_khong_chon_cung_mot_con_ca() -> void:
	var g := await _make_game()
	g.add_fish("koi")
	g.open_breeding()
	await wait_frames(2)
	var popup: BreedingPopup = _breeding_popups(g)[0]
	popup.parent2_option.select(0)
	popup.parent2_option.item_selected.emit(0)
	assert_true(popup.breed_button.disabled)
	popup.breed_button.pressed.emit()
	assert_eq(g.user.tank.eggs.size(), 0)


# --- Ấp trứng ---

func test_tru_thoi_gian_va_no_thanh_ca() -> void:
	var g := await _make_game()
	var e := g.add_egg_by_rarity(SpeciesDb.RARITY_COMMON, 2)
	assert_eq(g.tick_eggs(1), 0)
	assert_eq(e.time_left, 1)
	assert_eq(g.user.tank.fishes.size(), 1)
	var before := g.user.tank.fishes.size()
	assert_eq(g.tick_eggs(1), 1)
	assert_eq(g.user.tank.eggs.size(), 0)
	assert_eq(g.user.tank.fishes.size(), before + 1)
	var last_fish: FishData = g.user.tank.fishes[g.user.tank.fishes.size() - 1]
	assert_true(last_fish.species_id in SpeciesDb.species_ids_for_egg_rarity(SpeciesDb.RARITY_COMMON))
	assert_eq(_fish_node_count(g), before + 1)


func test_ca_no_ngau_nhien_theo_hang_trung() -> void:
	var g := await _make_game()
	var common_pool := SpeciesDb.species_ids_for_egg_rarity(SpeciesDb.RARITY_COMMON)
	assert_gt(common_pool.size(), 1, "cần nhiều loài cá thường để ngẫu nhiên")
	var seen := {}
	for i in 40:
		g.add_egg_by_rarity(SpeciesDb.RARITY_COMMON, 0)
		g.tick_eggs(1)
		var species: String = g.user.tank.fishes[g.user.tank.fishes.size() - 1].species_id
		assert_true(species in common_pool, "trứng thường chỉ nở cá thường")
		seen[species] = true
	assert_gt(seen.size(), 1, "loài cá nở từ trứng thường phải ngẫu nhiên")
	g.add_egg_by_rarity(SpeciesDb.RARITY_RARE, 0)
	g.tick_eggs(1)
	var rare_species: String = g.user.tank.fishes[g.user.tank.fishes.size() - 1].species_id
	assert_eq(rare_species, SpeciesDb.RARE_SPECIES)
	assert_eq(SpeciesDb.egg_rarity_of(rare_species), SpeciesDb.RARITY_RARE)


func test_dong_ho_ap_trung_tu_chay_moi_giay() -> void:
	var g := await _make_game()
	assert_true(g._egg_timer is Timer)
	assert_eq(g._egg_timer.wait_time, 1.0)
	g.add_egg("minnow", 1)
	await wait_seconds(1.3)
	assert_eq(g.user.tank.eggs.size(), 0, "trứng phải tự nở khi hết giờ")
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_eq(_fish_node_count(g), 2)


func test_tien_ap_nhanh_ti_le_thoi_gian_con_lai() -> void:
	var g := await _make_game()
	assert_eq(g.egg_instant_hatch_cost(EggData.create("minnow", 3600)), 100)
	assert_eq(g.egg_instant_hatch_cost(EggData.create("minnow", 1800)), 50)
	assert_eq(g.egg_instant_hatch_cost(EggData.create("minnow", 900)), 25)
	assert_eq(g.egg_instant_hatch_cost(EggData.create("minnow", 1)), 1)
	assert_eq(g.egg_instant_hatch_cost(EggData.create("minnow", 0)), 0)


func test_ap_nhanh_tru_tien_va_them_ca() -> void:
	var g := await _make_game()
	g.money = 50
	var e := g.add_egg_by_rarity(SpeciesDb.RARITY_COMMON, 1800)
	assert_true(g.instant_hatch_egg(e.id))
	assert_eq(g.money, 0)
	assert_eq(g.money_pill.value, 0)
	assert_eq(g.user.tank.eggs.size(), 0)
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_true(g.user.tank.fishes[1].species_id in SpeciesDb.species_ids_for_egg_rarity(SpeciesDb.RARITY_COMMON))
	assert_eq(_fish_node_count(g), 2)


func test_khong_du_tien_khong_ap_nhanh_duoc() -> void:
	var g := await _make_game()
	g.money = 49
	var e := g.add_egg("koi", 1800)
	assert_false(g.instant_hatch_egg(e.id))
	assert_eq(g.money, 49)
	assert_eq(g.user.tank.eggs.size(), 1)


# --- Tab Eggs trong kho ---

func test_trung_hiem_co_icon_rieng_va_no_ra_ca_hiem() -> void:
	var g := await _make_game()
	var rare_egg := g.add_egg_by_rarity(SpeciesDb.RARITY_RARE, 100)
	g.money = 100
	var popup: InventoryPopup = await _open_inventory(g, 2)
	var egg_row: HBoxContainer = popup.egg_list.get_node("EggRow_" + SpeciesDb.RARITY_RARE)
	assert_eq(egg_row.get_node("Icon").texture.resource_path, "res://resources/rare_egg.png")
	assert_eq(egg_row.get_node("Name").text, "Rare Egg")
	assert_true(g.instant_hatch_egg(rare_egg.id))
	assert_eq(g.user.tank.fishes[g.user.tank.fishes.size() - 1].species_id, SpeciesDb.RARE_SPECIES)
	popup.tabs.current_tab = 0
	await wait_frames(3)
	var fish_row: HBoxContainer = popup.fish_list.get_node("FishRow_" + SpeciesDb.RARE_SPECIES)
	assert_eq(fish_row.get_node("Icon").texture.resource_path, "res://resources/rare_fish.png")
	assert_eq(fish_row.get_node("Info/Name").text, "Cá hiếm")
	assert_eq(fish_row.get_node("Info/Rarity").text, "Rarity: Rare")


func test_common_egg_hatch_ra_ca_tep_va_hien_rarity_common() -> void:
	var g := await _make_game()
	g.add_egg_by_rarity(SpeciesDb.RARITY_COMMON)
	var popup: InventoryPopup = await _open_inventory(g, 0)
	var row: HBoxContainer = popup.fish_list.get_node("FishRow_minnow")
	assert_eq(row.get_node("Info/Rarity").text, "Rarity: Common")


func test_tab_eggs_hien_hinh_ten_so_luong_thoi_gian_va_nut() -> void:
	var g := await _make_game()
	g.add_egg("minnow", 500)
	g.add_egg("minnow", 1000)
	g.add_egg("koi", 3600)
	g.add_egg_by_rarity(SpeciesDb.RARITY_RARE, 3600)
	g.money = 100
	var popup: InventoryPopup = await _open_inventory(g, 2)
	assert_eq(popup.egg_list.get_child_count(), 2)
	var row: HBoxContainer = popup.egg_list.get_node("EggRow_" + SpeciesDb.RARITY_COMMON)
	var icon: TextureRect = row.get_node("Icon")
	var name_label: Label = row.get_node("Name")
	var owned: Label = row.get_node("Owned")
	var time_label: Label = row.get_node("TimeLeft")
	var hatch_button: Button = row.get_node("HatchButton")
	assert_eq(icon.texture.resource_path, "res://resources/egg.png")
	assert_eq(name_label.text, "Common Egg")
	assert_eq(owned.text, "x3")
	assert_eq(time_label.text, "Time left: 00:08:20", "thời gian của quả trứng gần nở nhất")
	assert_eq(hatch_button.text, "Hatch $14", "100 * 500 / 3600 làm tròn lên")
	assert_false(hatch_button.disabled)
	assert_true(icon.global_position.x < name_label.global_position.x, "hình bên trái tên")
	assert_true(name_label.global_position.x < owned.global_position.x)
	assert_true(owned.global_position.x < time_label.global_position.x)
	assert_true(time_label.global_position.x < hatch_button.global_position.x, "nút ấp nhanh bên phải")


func test_bam_ap_nhanh_trong_kho_hat_trung_va_doi_trang_thai() -> void:
	var g := await _make_game()
	g.add_egg("minnow", 500)
	g.add_egg("minnow", 1000)
	g.money = 100
	var popup: InventoryPopup = await _open_inventory(g, 2)
	var row: HBoxContainer = popup.egg_list.get_node("EggRow_" + SpeciesDb.RARITY_COMMON)
	row.get_node("HatchButton").pressed.emit()
	await wait_frames(2)
	assert_eq(g.money, 86, "trả 14 tiền cho quả trứng còn 500 giây")
	assert_eq(g.user.tank.eggs.size(), 1, "trứng 500 giây đã nở")
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_eq(_fish_node_count(g), 2)
	var new_row: HBoxContainer = popup.egg_list.get_node("EggRow_" + SpeciesDb.RARITY_COMMON)
	assert_eq(new_row.get_node("Owned").text, "x1")
	assert_eq(new_row.get_node("TimeLeft").text, "Time left: 00:16:40")
	assert_eq(new_row.get_node("HatchButton").text, "Hatch $28")


func test_khong_du_tien_nut_ap_nhanh_bi_khoa() -> void:
	var g := await _make_game()
	g.add_egg("minnow", 1800)
	g.money = 49
	var popup: InventoryPopup = await _open_inventory(g, 2)
	var button: Button = popup.egg_list.get_node("EggRow_" + SpeciesDb.RARITY_COMMON + "/HatchButton")
	assert_true(button.disabled)


func test_dong_ho_trong_kho_cap_nhat_thoi_gian_con_lai() -> void:
	var g := await _make_game()
	g.add_egg("minnow", 120)
	var popup: InventoryPopup = await _open_inventory(g, 2)
	assert_eq(popup.egg_list.get_node("EggRow_" + SpeciesDb.RARITY_COMMON + "/TimeLeft").text, "Time left: 00:02:00")
	g.tick_eggs(1)
	popup.refresh_timer.timeout.emit()
	await wait_frames(1)
	assert_eq(popup.egg_list.get_node("EggRow_" + SpeciesDb.RARITY_COMMON + "/TimeLeft").text, "Time left: 00:01:59")
