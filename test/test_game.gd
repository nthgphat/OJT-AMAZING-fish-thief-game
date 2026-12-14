extends GutTest
## Game chính: dữ liệu người chơi, lưu/đọc, cá, đi trộm. Dùng file lưu riêng, không đụng bản lưu thật.

const TEST_SAVE := "user://test_game_save.json"
const GAME_SCENE := "res://code/game.tscn"


func before_each() -> void:
	_delete_save()


func after_each() -> void:
	_delete_save()


func _delete_save() -> void:
	for p in [TEST_SAVE, TEST_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _write_raw(text: String) -> void:
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _read_raw(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	var t := f.get_as_text()
	f.close()
	return t


func test_file_luu_hong_duoc_cat_lai_khong_bi_ghi_de() -> void:
	_write_raw("{ day khong phai json")
	var g := await _make_game()
	g.money += 5
	g.save_now()
	assert_true(FileAccess.file_exists(TEST_SAVE + ".bak"), "phải có bản cất .bak")
	assert_eq(_read_raw(TEST_SAVE + ".bak"), "{ day khong phai json")
	assert_eq(g.spins, 10, "vào game như người chơi mới")
	assert_ne(_read_raw(TEST_SAVE), "{ day khong phai json", "file chính là bản lưu mới")


func test_file_luu_phien_ban_la_duoc_cat_lai() -> void:
	var raw := '{"version": 999, "money": 77}'
	_write_raw(raw)
	var g := await _make_game()
	g.save_now()
	assert_eq(_read_raw(TEST_SAVE + ".bak"), raw)
	assert_eq(g.money, 0)


func test_khong_co_file_luu_khong_tao_bak() -> void:
	var g := await _make_game()
	g.save_now()
	assert_false(FileAccess.file_exists(TEST_SAVE + ".bak"))


func test_file_luu_tot_khong_bi_cat() -> void:
	var g := await _make_game()
	g.money = 42
	g.save_now()
	var g2 := await _make_game()
	assert_eq(g2.money, 42)
	assert_false(FileAccess.file_exists(TEST_SAVE + ".bak"))


func _make_game() -> Game:
	var g: Game = load(GAME_SCENE).instantiate()
	g.save_path = TEST_SAVE
	add_child_autofree(g)
	await wait_frames(2)
	return g


func _fish_node_count(g: Game) -> int:
	return g.fishes.get_children().filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()).size()


# --- Người chơi mới ---

func test_nguoi_choi_moi_co_gia_tri_khoi_dau() -> void:
	var g := await _make_game()
	assert_eq(g.money, 0)
	assert_eq(g.spins, 10)
	assert_eq(g.attacks, GameConfig.STARTING_ATTACKS)
	assert_eq(g.user.tank.fishes.size(), 1, "1 cá khởi đầu")
	assert_eq(_fish_node_count(g), 1, "cá đặt sẵn trong cảnh phải được thay, không nhân đôi")


func test_pill_hien_so_luong() -> void:
	var g := await _make_game()
	assert_eq(g.money_pill.value, 0)
	assert_eq(g.spins_pill.value, 10)
	assert_eq(g.attacks_pill.value, GameConfig.STARTING_ATTACKS)
	assert_eq(g.money_pill._value_label.text, "0")
	assert_eq(g.spins_pill._value_label.text, "10")
	assert_eq(g.attacks_pill._value_label.text, str(GameConfig.STARTING_ATTACKS))


func test_pill_co_hinh_ben_trai() -> void:
	var g := await _make_game()
	assert_eq(g.money_pill._icon.texture.resource_path, "res://resources/money.png")
	assert_eq(g.spins_pill._icon.texture.resource_path, "res://resources/more_slots.png")
	assert_eq(g.attacks_pill._icon.texture.resource_path, "res://resources/blade_fish.png")
	for p in [g.money_pill, g.spins_pill, g.attacks_pill]:
		var icon: TextureRect = p._icon
		var num: Label = p._value_label
		assert_true(icon.global_position.x < num.global_position.x, "hình phải nằm bên trái số")


func test_ba_pill_nam_o_goc_tren_trai_giua_phai() -> void:
	var g := await _make_game()
	await wait_frames(3)
	var left := Rect2(g.spins_pill.global_position, g.spins_pill.size)
	var mid := Rect2(g.money_pill.global_position, g.money_pill.size)
	var right := Rect2(g.attacks_pill.global_position, g.attacks_pill.size)
	assert_eq(left.position.y, 8.0, "pill lượt quay sát mép trên")
	assert_eq(left.position.x, 8.0, "pill lượt quay sát mép trái")
	assert_almost_eq(mid.get_center().x, 256.0, 4.0, "pill tiền ở giữa bề ngang")
	assert_eq(mid.position.y, 8.0, "pill tiền sát mép trên")
	assert_eq(512.0 - right.end.x, 8.0, "pill tấn công sát mép phải")
	assert_eq(right.position.y, 8.0, "pill tấn công sát mép trên")
	assert_true(left.end.x < mid.position.x, "pill trái không chồng lên pill giữa")
	assert_true(mid.end.x < right.position.x, "pill giữa không chồng lên pill phải")


func test_doi_tien_va_luot_cap_nhat_du_lieu_va_pill() -> void:
	var g := await _make_game()
	g.money += 100
	g.spins -= 1
	assert_eq(g.user.money, 100)
	assert_eq(g.user.spins, 9)
	assert_eq(g.money_pill.value, 100)
	assert_eq(g.spins_pill.value, 9)
	assert_eq(g.money_pill._value_label.text, "100")
	assert_eq(g.spins_pill._value_label.text, "9")


# --- Cá ---

func test_them_ca_co_du_lieu_va_nut() -> void:
	var g := await _make_game()
	var d := g.add_fish("blade")
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_eq(_fish_node_count(g), 2)
	var node: Fish = g._fish_nodes[d.id]
	assert_eq(node.data, d)
	assert_eq(node.sprite.texture.resource_path, "res://resources/blade_fish.png", "hình theo loài")


func test_ca_moi_nam_trong_vung_be() -> void:
	var g := await _make_game()
	for i in 30:
		var d := g.add_fish("koi")
		assert_true(GameConfig.TANK_SPAWN_AREA.has_point(d.position))


func test_ca_slot_la_hang_thap() -> void:
	var g := await _make_game()
	for i in 20:
		assert_eq(SpeciesDb.rarity_of(g.add_random_fish().species_id), GameConfig.SLOT_FISH_RARITY)


# --- Lưu và đọc ---

func test_luu_roi_mo_lai_giong_het() -> void:
	var g := await _make_game()
	g.money = 77
	g.spins = 4
	g.attacks = 1
	g.add_fish("koi")
	g.save_now()
	g.free()
	await wait_frames(2)

	var g2 := await _make_game()
	assert_eq(g2.money, 77)
	assert_eq(g2.spins, 4)
	assert_eq(g2.attacks, 1)
	assert_eq(g2.user.tank.fishes.size(), 2)
	assert_eq(_fish_node_count(g2), 2)
	var species := g2.user.tank.fishes.map(func(f): return f.species_id)
	assert_true(species.has("koi"))


func test_tu_dong_luu_sau_mot_luc() -> void:
	var g := await _make_game()
	g.money = 5
	await wait_seconds(GameConfig.SAVE_DELAY + 0.5)
	var saved := SaveStore.load_user(TEST_SAVE)
	assert_not_null(saved, "phải tự lưu mà không cần gọi tay")
	assert_eq(saved.money, 5)


func test_file_luu_hong_van_vao_game_moi() -> void:
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string("hong het")
	f.close()
	var g := await _make_game()
	assert_eq(g.money, 0)
	assert_eq(g.attacks, GameConfig.STARTING_ATTACKS)
	assert_eq(_fish_node_count(g), 1)


func test_luu_vi_tri_ca() -> void:
	var g := await _make_game()
	var d := g.add_fish("koi")
	g._fish_nodes[d.id].position = Vector2(123, 45)
	g.save_now()
	var saved := SaveStore.load_user(TEST_SAVE)
	var found := saved.tank.find_fish(d.id)
	assert_eq(found.position, Vector2(123, 45))


# --- Đi trộm ---

func test_nut_di_trom_mo_man_trom() -> void:
	var g := await _make_game()
	g.steal_button.pressed.emit()
	await wait_frames(2)
	assert_not_null(g._steal_screen)
	assert_true(g._steal_screen.is_inside_tree())


func test_bam_di_trom_hai_lan_chi_mo_mot_man() -> void:
	var g := await _make_game()
	g.open_steal()
	g.open_steal()
	await wait_frames(2)
	var screens := g.get_children().filter(func(n): return n is StealScreen)
	assert_eq(screens.size(), 1)


func test_tron_ca_roi_ve_be_thi_ca_hien_trong_be_va_duoc_luu() -> void:
	var g := await _make_game()
	g.open_steal()
	await wait_frames(2)
	var scr := g._steal_screen
	scr.session.forced_roll = 99
	scr.use_clamp = false
	scr.spin_button.pressed.emit()
	await wait_frames(2)

	var stolen := scr.session.user.tank.fishes.size() - 1
	assert_gt(stolen, 0, "bể ma có cá thường nên phải trộm được")
	assert_eq(g.attacks, GameConfig.STARTING_ATTACKS - 1)
	assert_eq(g.attacks_pill.value, GameConfig.STARTING_ATTACKS - 1)

	scr.back_pressed.emit()
	await wait_frames(2)
	assert_null(g._steal_screen, "đã đóng màn trộm")
	assert_eq(_fish_node_count(g), 1 + stolen, "cá trộm được hiện trong bể")
	for d in g.user.tank.fishes:
		assert_true(GameConfig.TANK_SPAWN_AREA.grow(1).has_point(d.position), "vị trí cá phải nằm trong bể của mình")

	var saved := SaveStore.load_user(TEST_SAVE)
	assert_not_null(saved, "rời màn trộm phải lưu ngay")
	assert_eq(saved.tank.fishes.size(), 1 + stolen)
	assert_eq(saved.attacks, GameConfig.STARTING_ATTACKS - 1)


func test_het_luot_tan_cong_khong_trom_duoc() -> void:
	var g := await _make_game()
	g.attacks = 0
	g.open_steal()
	await wait_frames(2)
	assert_true(g._steal_screen.spin_button.disabled)
	g._steal_screen.back_pressed.emit()
	await wait_frames(2)
	assert_eq(_fish_node_count(g), 1)


func test_moi_lan_vao_trom_la_mot_be_ma_moi() -> void:
	var g := await _make_game()
	g.open_steal()
	var first := g._steal_screen.session.ghost.id
	g._steal_screen.back_pressed.emit()
	await wait_frames(2)
	g.open_steal()
	assert_ne(g._steal_screen.session.ghost.id, first)


# --- Máy slot vẫn chạy như cũ ---

func _gain_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is Label and n.has_meta("gain_popup") and not n.is_queued_for_deletion())


func test_slot_ba_tien_hien_so_cong_canh_pill_tien() -> void:
	var g := await _make_game()
	await wait_frames(2)
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[0]
	sm._check_result()
	await wait_frames(2)

	var popups := _gain_popups(g)
	assert_eq(popups.size(), 1, "một số cộng cho tiền")
	assert_eq(popups[0].text, "+100")
	var pill := Rect2(g.money_pill.global_position, g.money_pill.size)
	var popup: Rect2 = Rect2(popups[0].global_position, popups[0].size)
	assert_true(pill.end.x <= popup.position.x, "số cộng nằm bên phải pill tiền")
	assert_true(popup.position.y >= pill.position.y and popup.end.y <= pill.end.y + 1.0, "số cộng ngang tầm pill tiền")


func test_slot_ba_luot_hien_so_cong_canh_pill_luot() -> void:
	var g := await _make_game()
	await wait_frames(2)
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[1]
	sm._check_result()
	await wait_frames(2)

	var popups := _gain_popups(g)
	assert_eq(popups.size(), 1, "một số cộng cho lượt")
	assert_eq(popups[0].text, "+20")
	var pill := Rect2(g.spins_pill.global_position, g.spins_pill.size)
	assert_true(pill.end.x <= popups[0].global_position.x, "số cộng nằm bên phải pill lượt")


func test_slot_khong_trung_hien_hai_so_cong_dung_pill() -> void:
	var g := await _make_game()
	await wait_frames(2)
	var sm := g.get_node("SlotMachine")
	sm.slotboxes[0].texture = sm.symbol_textures[0]
	sm.slotboxes[1].texture = sm.symbol_textures[1]
	sm.slotboxes[2].texture = sm.symbol_textures[0]
	sm._check_result()
	await wait_frames(2)

	var popups := _gain_popups(g)
	assert_eq(popups.size(), 2, "mỗi loại phần thưởng một số cộng")
	var by_text := {}
	for p in popups:
		by_text[p.text] = p
	assert_true(by_text.has("+20"), "2 biểu tượng tiền được +20")
	assert_true(by_text.has("+1"), "1 biểu tượng lượt được +1")
	assert_true(g.money_pill.global_position.x + g.money_pill.size.x <= by_text["+20"].global_position.x, "+20 cạnh pill tiền")
	assert_true(g.spins_pill.global_position.x + g.spins_pill.size.x <= by_text["+1"].global_position.x, "+1 cạnh pill lượt")


func test_so_cong_tu_bien_mat_sau_vai_giay() -> void:
	var g := await _make_game()
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[0]
	sm._check_result()
	assert_eq(_gain_popups(g).size(), 1)
	await wait_seconds(GameConfig.GAIN_HOLD_TIME + GameConfig.GAIN_FADE_TIME + 0.4)
	await wait_frames(2)
	assert_eq(_gain_popups(g).size(), 0, "số cộng phải tự biến mất")


func test_slot_ba_tien_van_cong_100() -> void:
	var g := await _make_game()
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[0]
	sm._check_result()
	assert_eq(g.money, 100)


func test_slot_ba_luot_van_cong_20() -> void:
	var g := await _make_game()
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[1]
	sm._check_result()
	assert_eq(g.spins, 30)


func test_slot_ba_ca_cho_ca_co_du_lieu() -> void:
	var g := await _make_game()
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[2]
	sm._check_result()
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_eq(_fish_node_count(g), 2)


func test_slot_hiem_ra_ca_cho_ca_co_du_lieu() -> void:
	var g := await _make_game()
	var rs := g.rare_slot_machine
	rs.slotbox.texture = rs.symbol_textures[0]
	rs._check_result()
	assert_eq(g.user.tank.fishes.size(), 2)
	assert_eq(_fish_node_count(g), 2)


# --- Hộp thông báo khi cá về ---

func _result_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is ResultPopup and not n.is_queued_for_deletion())


func _click(c: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	c._gui_input(ev)


func test_slot_ba_ca_hien_hop_co_hinh_va_chu() -> void:
	var g := await _make_game()
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[2]
	sm._check_result()
	await wait_frames(2)

	var popups := _result_popups(g)
	assert_eq(popups.size(), 1, "có đúng một hộp thông báo")
	var popup: ResultPopup = popups[0]
	assert_eq(popup.message_label.text, "You got a fish!")
	assert_true(popup._icon.visible, "hộp cá phải có hình")
	assert_eq(popup._icon.texture.resource_path, "res://resources/fish.png")
	assert_gt(popup.panel.size.x, 60.0, "hộp phải co giãn theo nội dung")
	var screen := Rect2(Vector2.ZERO, g.get_viewport().get_visible_rect().size)
	assert_true(screen.encloses(popup.panel.get_global_rect()), "hộp phải nằm trong màn hình")


func test_slot_hiem_ra_ca_cung_hien_hop_ca() -> void:
	var g := await _make_game()
	var rs := g.rare_slot_machine
	rs.slotbox.texture = rs.symbol_textures[0]
	rs._check_result()
	await wait_frames(2)
	assert_eq(_result_popups(g).size(), 1)
	assert_eq(_result_popups(g)[0].message_label.text, "You got a fish!")


func test_het_luot_quay_hien_hop_thong_bao_khong_hinh() -> void:
	var g := await _make_game()
	g.spins = 0
	g.get_node("SlotMachine").spin_button.pressed.emit()
	await wait_frames(2)
	var popups := _result_popups(g)
	assert_eq(popups.size(), 1)
	assert_eq(popups[0].message_label.text, "You are out of spins!")
	assert_false(popups[0]._icon.visible, "thông báo thường không có hình")


func test_bam_ngoai_hop_thi_dong() -> void:
	var g := await _make_game()
	g.show_fish_popup()
	await wait_frames(2)
	var popup: ResultPopup = _result_popups(g)[0]
	_click(popup, Vector2(2, 2))
	assert_true(popup.is_queued_for_deletion(), "bấm ra ngoài phải đóng hộp")
	await wait_frames(2)
	assert_true(_result_popups(g).is_empty())
	assert_null(g._popup)


func test_bam_trong_hop_khong_dong() -> void:
	var g := await _make_game()
	g.show_fish_popup()
	await wait_frames(2)
	var popup: ResultPopup = _result_popups(g)[0]
	_click(popup, popup.panel.get_global_rect().get_center())
	assert_false(popup.is_queued_for_deletion(), "bấm trong hộp không được đóng")
