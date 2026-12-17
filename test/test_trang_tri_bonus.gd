extends GutTest
## Đồ trang trí bật/tắt: mỗi món +5% tiền slot (làm tròn lên), tối đa 10 món bật.

const TEST_SAVE := "user://test_decor_bonus_save.json"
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


func _inventory_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is InventoryPopup and not n.is_queued_for_deletion())


func _open_decor_tab(g: Game) -> InventoryPopup:
	g.open_inventory()
	await wait_frames(3)
	var popup: InventoryPopup = _inventory_popups(g)[0]
	popup.tabs.current_tab = 1
	await wait_frames(3)
	return popup


func test_moi_do_dang_bat_cong_5_phan_tram_lam_tron_len() -> void:
	var g := await _make_game()
	assert_eq(g.active_decor_count(), 0)
	assert_eq(g.apply_slot_money_bonus(100), 100)
	g.add_decor("rock")
	assert_eq(g.active_decor_count(), 1)
	assert_eq(g.slot_money_bonus_percent(), 5)
	assert_eq(g.apply_slot_money_bonus(100), 105)
	assert_eq(g.apply_slot_money_bonus(20), 21)
	assert_eq(g.apply_slot_money_bonus(10), 11, "10.5 làm tròn lên thành 11")
	g.add_decor("plant")
	assert_eq(g.apply_slot_money_bonus(100), 110)


func test_toi_da_10_mon_duoc_bat_cung_luc() -> void:
	var g := await _make_game()
	var decors: Array[DecorData] = []
	for i in 11:
		decors.append(g.add_decor("rock"))
	assert_eq(g.user.tank.decors.size(), 11)
	assert_eq(g.active_decor_count(), GameConfig.MAX_ACTIVE_DECORS)
	assert_true(decors[0].enabled)
	assert_false(decors[10].enabled, "món thứ 11 mặc định tắt")
	assert_false(g.toggle_decor(decors[10].id), "đủ 10 món bật thì không bật thêm được")
	assert_eq(g.active_decor_count(), 10)
	assert_true(g.set_decor_enabled(decors[0].id, false))
	assert_eq(g.active_decor_count(), 9)
	assert_true(g.toggle_decor(decors[10].id), "bớt 1 món thì bật được món thứ 11")
	assert_eq(g.active_decor_count(), 10)
	assert_true(decors[10].enabled)


func test_tat_do_thi_mat_bonus() -> void:
	var g := await _make_game()
	var a := g.add_decor("rock")
	g.add_decor("rock")
	assert_eq(g.apply_slot_money_bonus(100), 110)
	assert_true(g.toggle_decor(a.id))
	assert_false(a.enabled)
	assert_eq(g.active_decor_count(), 1)
	assert_eq(g.apply_slot_money_bonus(100), 105)
	assert_true(g.toggle_decor(a.id))
	assert_eq(g.apply_slot_money_bonus(100), 110)


func test_slot_machine_cong_tien_co_bonus_lam_tron() -> void:
	var g := await _make_game()
	g.add_decor("rock")
	g.add_decor("plant")
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[0]
	sm._check_result()
	assert_eq(g.money, 110, "100 + 10%")
	var popups := g.get_children().filter(func(n): return n is Label and n.has_meta("gain_popup") and not n.is_queued_for_deletion())
	assert_eq(popups.size(), 1)
	assert_eq(popups[0].text, "+110")


func test_slot_machine_phan_thuong_le_lam_tron_len() -> void:
	var g := await _make_game()
	g.add_decor("rock")
	var sm := g.get_node("SlotMachine")
	sm.slotboxes[0].texture = sm.symbol_textures[0]
	sm.slotboxes[1].texture = sm.symbol_textures[0]
	sm.slotboxes[2].texture = sm.symbol_textures[1]
	sm._check_result()
	assert_eq(g.money, 21, "20 + 5% = 21")
	assert_eq(g.spins, 11)


func test_bat_tat_do_trong_kho() -> void:
	var g := await _make_game()
	var d := g.add_decor("rock")
	var popup: InventoryPopup = await _open_decor_tab(g)
	var row: HBoxContainer = popup.decor_list.get_node("DecorRow_rock")
	var toggle1: Button = row.get_node("Toggles/Toggle_1")
	assert_eq(toggle1.text, "On")
	toggle1.pressed.emit()
	await wait_frames(2)
	assert_false(d.enabled)
	assert_eq(g.active_decor_count(), 0)
	var new_row: HBoxContainer = popup.decor_list.get_node("DecorRow_rock")
	assert_eq(new_row.get_node("Toggles/Toggle_1").text, "Off")
	new_row.get_node("Toggles/Toggle_1").pressed.emit()
	await wait_frames(2)
	assert_true(d.enabled)
	assert_eq(g.active_decor_count(), 1)


func test_nut_bat_bi_khoa_khi_du_10_mon() -> void:
	var g := await _make_game()
	for i in 11:
		g.add_decor("rock")
	var popup: InventoryPopup = await _open_decor_tab(g)
	var row: HBoxContainer = popup.decor_list.get_node("DecorRow_rock")
	assert_eq(row.get_node("Toggles").get_child_count(), 11)
	var toggle11: Button = row.get_node("Toggles/Toggle_11")
	assert_eq(toggle11.text, "Off")
	assert_true(toggle11.disabled, "đủ 10 món bật thì nút bật món thứ 11 bị khóa")

	row.get_node("Toggles/Toggle_1").pressed.emit()
	await wait_frames(2)
	var new_row: HBoxContainer = popup.decor_list.get_node("DecorRow_rock")
	var new_toggle11: Button = new_row.get_node("Toggles/Toggle_11")
	assert_false(new_toggle11.disabled, "bớt 1 món thì mở lại nút bật")
	new_toggle11.pressed.emit()
	await wait_frames(2)
	assert_eq(g.active_decor_count(), 10)
	var final_row: HBoxContainer = popup.decor_list.get_node("DecorRow_rock")
	assert_eq(final_row.get_node("Toggles/Toggle_11").text, "On")


func test_luu_va_doc_trang_thai_bat_tat() -> void:
	var g := await _make_game()
	var a := g.add_decor("rock")
	g.add_decor("rock")
	g.set_decor_enabled(a.id, false)
	g.save_now()
	g.free()
	await wait_frames(2)

	var g2 := await _make_game()
	assert_eq(g2.user.tank.decors.size(), 2)
	assert_false(g2.user.tank.decors[0].enabled)
	assert_true(g2.user.tank.decors[1].enabled)
	assert_eq(g2.active_decor_count(), 1)
