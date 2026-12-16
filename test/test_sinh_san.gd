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
	assert_eq(e.species_id, "koi")
	assert_eq(e.time_left, GameConfig.EGG_HATCH_TIME)
	assert_eq(GameConfig.EGG_HATCH_TIME, 3600)
	var r := EggData.from_dict(e.to_dict())
	assert_eq(r.id, e.id)
	assert_eq(r.species_id, "koi")
	assert_eq(r.time_left, 3600)


func test_trung_duoc_luu_cung_be() -> void:
	var g := await _make_game()
	g.add_egg("koi", 1234)
	g.save_now()
	var saved := SaveStore.load_user(TEST_SAVE)
	assert_not_null(saved)
	assert_eq(saved.tank.eggs.size(), 1)
	assert_eq(saved.tank.eggs[0].species_id, "koi")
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
	assert_eq(g.user.tank.eggs[0].species_id, "minnow", "TẠM lấy loài cá bố/mẹ thứ nhất")
	assert_eq(g.user.tank.eggs[0].time_left, GameConfig.EGG_HATCH_TIME)
	assert_eq(popup.message_label.text, "Egg obtained!")
	assert_false(popup.is_queued_for_deletion(), "menu vẫn mở")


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
	var e := g.add_egg("koi", 2)
	assert_eq(g.tick_eggs(1), 0)
	assert_eq(e.time_left, 1)
	assert_eq(g.user.tank.fishes.size(), 1)
	var before := g.user.tank.fishes.size()
	assert_eq(g.tick_eggs(1), 1)
	assert_eq(g.user.tank.eggs.size(), 0)
	assert_eq(g.user.tank.fishes.size(), before + 1)
	var last_fish: FishData = g.user.tank.fishes[g.user.tank.fishes.size() - 1]
	assert_eq(last_fish.species_id, "koi")
	assert_eq(_fish_node_count(g), before + 1)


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
	var e := g.add_egg("koi", 1800)
	assert_true(g.instant_hatch_egg(e.id))
	assert_eq(g.money, 0)
	assert_eq(g.money_pill.value, 0)
	assert_eq(g.user.tank.eggs.size(), 0)
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_eq(g.user.tank.fishes[1].species_id, "koi")
	assert_eq(_fish_node_count(g), 2)


func test_khong_du_tien_khong_ap_nhanh_duoc() -> void:
	var g := await _make_game()
	g.money = 49
	var e := g.add_egg("koi", 1800)
	assert_false(g.instant_hatch_egg(e.id))
	assert_eq(g.money, 49)
	assert_eq(g.user.tank.eggs.size(), 1)


# --- Tab Eggs trong kho ---

func test_tab_eggs_hien_hinh_ten_so_luong_thoi_gian_va_nut() -> void:
	var g := await _make_game()
	g.add_egg("minnow", 500)
	g.add_egg("minnow", 1000)
	g.add_egg("koi", 3600)
	g.money = 100
	var popup: InventoryPopup = await _open_inventory(g, 2)
	assert_eq(popup.egg_list.get_child_count(), 2)
	var row: HBoxContainer = popup.egg_list.get_node("EggRow_minnow")
	var icon: TextureRect = row.get_node("Icon")
	var name_label: Label = row.get_node("Name")
	var owned: Label = row.get_node("Owned")
	var time_label: Label = row.get_node("TimeLeft")
	var hatch_button: Button = row.get_node("HatchButton")
	assert_eq(icon.texture.resource_path, "res://resources/fish.png")
	assert_eq(name_label.text, "Cá tép Egg")
	assert_eq(owned.text, "x2")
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
	var row: HBoxContainer = popup.egg_list.get_node("EggRow_minnow")
	row.get_node("HatchButton").pressed.emit()
	await wait_frames(2)
	assert_eq(g.money, 86, "trả 14 tiền cho quả trứng còn 500 giây")
	assert_eq(g.user.tank.eggs.size(), 1, "trứng 500 giây đã nở")
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_eq(_fish_node_count(g), 2)
	var new_row: HBoxContainer = popup.egg_list.get_node("EggRow_minnow")
	assert_eq(new_row.get_node("Owned").text, "x1")
	assert_eq(new_row.get_node("TimeLeft").text, "Time left: 00:16:40")
	assert_eq(new_row.get_node("HatchButton").text, "Hatch $28")


func test_khong_du_tien_nut_ap_nhanh_bi_khoa() -> void:
	var g := await _make_game()
	g.add_egg("minnow", 1800)
	g.money = 49
	var popup: InventoryPopup = await _open_inventory(g, 2)
	var button: Button = popup.egg_list.get_node("EggRow_minnow/HatchButton")
	assert_true(button.disabled)


func test_dong_ho_trong_kho_cap_nhat_thoi_gian_con_lai() -> void:
	var g := await _make_game()
	g.add_egg("minnow", 120)
	var popup: InventoryPopup = await _open_inventory(g, 2)
	assert_eq(popup.egg_list.get_node("EggRow_minnow/TimeLeft").text, "Time left: 00:02:00")
	g.tick_eggs(1)
	popup.refresh_timer.timeout.emit()
	await wait_frames(1)
	assert_eq(popup.egg_list.get_node("EggRow_minnow/TimeLeft").text, "Time left: 00:01:59")
