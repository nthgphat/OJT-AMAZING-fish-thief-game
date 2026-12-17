extends GutTest
## Máy slot hiếm: hồi 6 giờ sau khi quay, nút hiện đếm ngược HH:MM:SS hoặc thông báo sẵn sàng.

const TEST_SAVE := "user://test_rare_cooldown_save.json"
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


func _seconds_in_text(text: String) -> int:
	var parts := text.trim_prefix("Next rare spin in ").split(":")
	return int(parts[0]) * 3600 + int(parts[1]) * 60 + int(parts[2])


func test_ban_dau_nut_bao_rare_spin_ready() -> void:
	var g := await _make_game()
	assert_eq(g.rare_slot_machine_button.text, "Rare spin ready")
	assert_false(g.rare_slot_machine_button.disabled)
	assert_true(g.is_rare_spin_ready())
	assert_eq(g.rare_slot_cooldown_left(), 0)
	assert_true(g._rare_slot_timer is Timer)
	assert_true(g._rare_slot_ui_timer is Timer)


func test_bam_nut_khi_san_sang_mo_may_slot_hiem() -> void:
	var g := await _make_game()
	assert_false(g.rare_slot_machine.visible)
	g.rare_slot_machine_button.pressed.emit()
	assert_true(g.rare_slot_machine.visible)
	assert_false(g.rare_slot_machine.spin_button.disabled)


func test_bat_dau_hoi_6_gio_hien_dinh_dang_hh_mm_ss() -> void:
	var g := await _make_game()
	g.start_rare_slot_cooldown()
	assert_eq(g._rare_slot_timer.wait_time, GameConfig.RARE_SLOT_COOLDOWN)
	assert_eq(GameConfig.RARE_SLOT_COOLDOWN, 6 * 60 * 60)
	assert_true(g._rare_slot_timer.one_shot)
	assert_false(g.is_rare_spin_ready())
	assert_eq(g.rare_slot_machine_button.text, "Next rare spin in 06:00:00")
	assert_true(g.rare_slot_machine_button.disabled)


func test_dinh_dang_gio_phut_giay() -> void:
	var g := await _make_game()
	g._rare_slot_timer.start(3661.0)
	g._refresh_rare_slot_button()
	assert_eq(g.rare_slot_machine_button.text, "Next rare spin in 01:01:01")
	g._rare_slot_timer.start(59.0)
	g._refresh_rare_slot_button()
	assert_eq(g.rare_slot_machine_button.text, "Next rare spin in 00:00:59")


func test_dang_hoi_khong_mo_duoc_may_slot_hiem() -> void:
	var g := await _make_game()
	g.start_rare_slot_cooldown()
	g.rare_slot_machine_button.pressed.emit()
	assert_false(g.rare_slot_machine.visible, "đang hồi thì không mở được")
	g._rare_slot_timer.stop()
	g._refresh_rare_slot_button()
	assert_eq(g.rare_slot_machine_button.text, "Rare spin ready")
	assert_false(g.rare_slot_machine_button.disabled)
	g.rare_slot_machine_button.pressed.emit()
	assert_true(g.rare_slot_machine.visible, "hết hồi thì mở lại được")


func test_het_gio_tu_cap_nhat_thanh_san_sang() -> void:
	var g := await _make_game()
	g._rare_slot_timer.start(0.1)
	assert_false(g.is_rare_spin_ready())
	await wait_seconds(0.3)
	assert_true(g.is_rare_spin_ready())
	assert_eq(g.rare_slot_machine_button.text, "Rare spin ready")
	assert_false(g.rare_slot_machine_button.disabled)


func test_dong_ho_tren_nut_tu_giam_moi_giay() -> void:
	var g := await _make_game()
	g._rare_slot_timer.start(62.0)
	g._refresh_rare_slot_button()
	assert_eq(g._rare_slot_ui_timer.wait_time, 1.0)
	var before := _seconds_in_text(g.rare_slot_machine_button.text)
	assert_eq(before, 62)
	await wait_seconds(1.3)
	var after := _seconds_in_text(g.rare_slot_machine_button.text)
	assert_lt(after, before, "chữ đếm ngược phải giảm dần")
	assert_gte(after, 58)


func test_quay_may_slot_hiem_bat_dau_hoi_va_an_bang() -> void:
	var g := await _make_game()
	var rs := g.rare_slot_machine
	g.rare_slot_machine_button.pressed.emit()
	assert_true(rs.visible)
	rs.spin_button.pressed.emit()
	await wait_seconds(1.2)
	assert_false(g.is_rare_spin_ready(), "quay xong phải vào cooldown")
	assert_true(g.rare_slot_machine_button.disabled)
	assert_true(g.rare_slot_machine_button.text.begins_with("Next rare spin in 05:59:"))
	assert_false(rs.visible, "bảng slot hiếm đóng sau khi quay")
