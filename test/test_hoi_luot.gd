extends GutTest
## Hồi lượt quay bằng Timer: mỗi 5 phút 1 lượt, tối đa 100, và hộp hẹn giờ mở từ pill lượt.

const TEST_SAVE := "user://test_spin_regen_save.json"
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


func _spin_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is SpinRegenPopup and not n.is_queued_for_deletion())


func _click(c: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	c._gui_input(ev)


func _click_pill(pill: StatPill) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(2, 2)
	pill._gui_input(ev)


func _popup_seconds(text: String) -> int:
	var parts := text.trim_prefix("Next spin in ").split(":")
	return int(parts[0]) * 60 + int(parts[1])


func test_nguoi_choi_moi_bat_dau_timer_5_phut() -> void:
	var g := await _make_game()
	assert_true(g._regen_timer is Timer, "phải dùng Timer của engine")
	assert_eq(g._regen_timer.wait_time, GameConfig.SPIN_REGEN_INTERVAL)
	assert_false(g._regen_timer.one_shot)
	assert_false(g._regen_timer.is_stopped())
	assert_eq(g.spins, 10)
	assert_almost_eq(g.spin_regen_seconds_left(), GameConfig.SPIN_REGEN_INTERVAL, 2)


func test_het_gio_hoi_1_luot_cap_nhat_pill_va_luu() -> void:
	var g := await _make_game()
	g._regen_timer.timeout.emit()
	assert_eq(g.spins, 11)
	assert_eq(g.spins_pill.value, 11)
	g.save_now()
	g.free()
	await wait_frames(2)

	var saved := SaveStore.load_user(TEST_SAVE)
	assert_not_null(saved)
	assert_eq(saved.spins, 11)


func test_timer_tu_chay_khi_het_gio() -> void:
	var g := await _make_game()
	g._regen_timer.one_shot = true
	g._regen_timer.start(0.1)
	await wait_seconds(0.3)
	assert_eq(g.spins, 11, "Timer phải tự phát timeout để cộng lượt")
	assert_eq(g.spins_pill.value, 11)


func test_toi_da_thi_dung_timer_va_khong_hoi_them() -> void:
	var g := await _make_game()
	g.spins = GameConfig.SPIN_REGEN_CAP
	assert_true(g._regen_timer.is_stopped(), "đầy lượt thì dừng timer")
	assert_eq(g.spin_regen_seconds_left(), 0)
	g._regen_timer.timeout.emit()
	assert_eq(g.spins, GameConfig.SPIN_REGEN_CAP)


func test_tieu_bot_tu_toi_da_thi_timer_chay_lai() -> void:
	var g := await _make_game()
	g.spins = GameConfig.SPIN_REGEN_CAP
	assert_true(g._regen_timer.is_stopped())
	g.spins = GameConfig.SPIN_REGEN_CAP - 1
	assert_false(g._regen_timer.is_stopped(), "dưới tối đa thì timer chạy lại")
	assert_eq(g.spin_regen_seconds_left(), GameConfig.SPIN_REGEN_INTERVAL)
	g._regen_timer.timeout.emit()
	assert_eq(g.spins, GameConfig.SPIN_REGEN_CAP)
	assert_true(g._regen_timer.is_stopped())


func test_doi_luot_khac_khong_lam_moi_timer() -> void:
	var g := await _make_game()
	g._regen_timer.start(100.0)
	g.spins += 5
	assert_eq(g.spins, 15)
	assert_almost_eq(g._regen_timer.time_left, 100.0, 2.0, "cộng lượt từ máy slot không đặt lại đồng hồ")


func test_bam_pill_luot_mo_hop_hen_gio() -> void:
	var g := await _make_game()
	_click_pill(g.spins_pill)
	await wait_frames(2)
	assert_eq(_spin_popups(g).size(), 1)
	assert_not_null(g._spin_timer_popup)
	g.open_spin_timer()
	assert_eq(_spin_popups(g).size(), 1, "chỉ mở một hộp")


func test_hop_hen_gio_hien_dem_nguoc_so_luot_va_loi_nhan() -> void:
	var g := await _make_game()
	g._regen_timer.start(180.0)
	g.open_spin_timer()
	await wait_frames(2)
	var popup: SpinRegenPopup = _spin_popups(g)[0]
	assert_true(popup.refresh_timer is Timer, "hộp phải dùng Timer của engine")
	assert_eq(popup.refresh_timer.wait_time, 1.0)
	assert_eq(popup.count_label.text, "Spins: 10 / %d" % GameConfig.SPIN_REGEN_CAP)
	assert_eq(popup.message_label.text, "Every 5 minutes you get 1 spin (up to 100).")
	assert_true(popup.timer_label.text.begins_with("Next spin in "))
	assert_between(_popup_seconds(popup.timer_label.text), 176, 180, "còn khoảng 3 phút")

	g._regen_timer.start(30.0)
	popup.refresh_timer.timeout.emit()
	assert_between(_popup_seconds(popup.timer_label.text), 26, 30, "timer trong hộp cập nhật theo timeout")

	var screen := Rect2(Vector2.ZERO, g.get_viewport().get_visible_rect().size)
	assert_true(screen.encloses(popup.panel.get_global_rect()), "hộp phải nằm trong màn hình")


func test_hop_hen_gio_khi_da_toi_da() -> void:
	var g := await _make_game()
	g.spins = GameConfig.SPIN_REGEN_CAP
	g.open_spin_timer()
	await wait_frames(2)
	var popup: SpinRegenPopup = _spin_popups(g)[0]
	assert_eq(popup.count_label.text, "Spins: 100 / 100")
	assert_eq(popup.timer_label.text, "Next spin in 00:00")


func test_bam_ngoai_hop_hen_gio_thi_dong() -> void:
	var g := await _make_game()
	g.open_spin_timer()
	await wait_frames(2)
	var popup: SpinRegenPopup = _spin_popups(g)[0]
	_click(popup, Vector2(2, 2))
	assert_true(popup.is_queued_for_deletion(), "bấm ra ngoài phải đóng hộp")
	await wait_frames(2)
	assert_true(_spin_popups(g).is_empty())
	assert_null(g._spin_timer_popup)


func test_bam_trong_hop_hen_gio_khong_dong() -> void:
	var g := await _make_game()
	g.open_spin_timer()
	await wait_frames(2)
	var popup: SpinRegenPopup = _spin_popups(g)[0]
	_click(popup, popup.panel.get_global_rect().get_center())
	assert_false(popup.is_queued_for_deletion(), "bấm trong hộp không được đóng")
