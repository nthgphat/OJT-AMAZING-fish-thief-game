extends GutTest


func _make_user(level: int, attacks: int) -> UserData:
	var u := UserData.new()
	u.level = level
	u.attacks = attacks
	return u


# --- Logic phiên trộm ---

func test_tru_luot_khi_du() -> void:
	var s := StealSession.start(_make_user(10, 3), 1)
	assert_true(s.spend_attack())
	assert_eq(s.user.attacks, 2)


func test_het_luot_khong_tru_va_bao_false() -> void:
	var s := StealSession.start(_make_user(10, 0), 1)
	assert_false(s.can_attack())
	assert_false(s.spend_attack())
	assert_eq(s.user.attacks, 0, "không được xuống âm")


func test_tru_den_het_roi_dung() -> void:
	var s := StealSession.start(_make_user(10, 2), 1)
	assert_true(s.spend_attack())
	assert_true(s.spend_attack())
	assert_false(s.spend_attack())
	assert_eq(s.user.attacks, 0)


func test_be_ma_theo_cap_nguoi_choi() -> void:
	var s := StealSession.start(_make_user(1, 1), 4)
	for f in s.ghost.fishes:
		assert_eq(SpeciesDb.rarity_of(f.species_id), 1, "cấp 1 chỉ gặp cá hạng 1")
	assert_eq(s.ghost.owner, TankData.OWNER_GHOST)


func test_cung_hinh_bong_cho_moi_loai() -> void:
	# Nếu bóng khác nhau theo loài thì lộ hạng hiếm (cá lưỡi dao có hình riêng).
	assert_eq(StealSession.SHADOW_TEXTURE, "res://resources/fish.png")


# --- Màn hình ---

func _make_screen(level: int, attacks: int, seed_value: int) -> StealScreen:
	var scr := StealScreen.create(StealSession.start(_make_user(level, attacks), seed_value))
	add_child_autofree(scr)
	await wait_frames(3)
	return scr


func test_man_hinh_co_du_bong_ca_va_do() -> void:
	var scr := await _make_screen(20, 3, 11)
	assert_eq(scr.fish_nodes.size(), scr.session.ghost.fishes.size())
	assert_eq(scr.decor_nodes.size(), scr.session.ghost.decors.size())


func test_chi_mot_ca_bi_khoa_va_co_nhan() -> void:
	var scr := await _make_screen(20, 3, 11)
	assert_eq(scr.lock_labels.size(), 1)


func test_ca_la_bong_den() -> void:
	var scr := await _make_screen(20, 3, 11)
	for r in scr.fish_nodes:
		assert_eq(r.modulate.r, 0.0)
		assert_eq(r.modulate.g, 0.0)
		assert_eq(r.modulate.b, 0.0)


func test_ca_nam_trong_be() -> void:
	for seed_value in 10:
		var scr := await _make_screen(25, 3, seed_value)
		var area := Rect2(Vector2.ZERO, scr.fish_nodes[0].get_parent().size)
		for r in scr.fish_nodes:
			assert_true(area.encloses(Rect2(r.position, r.size)), "cá nằm ngoài bể, seed %d" % seed_value)
		scr.queue_free()


func test_bam_nut_tru_mot_luot() -> void:
	var scr := await _make_screen(10, 2, 3)
	assert_false(scr.spin_button.disabled)
	scr.spin_button.pressed.emit()
	assert_eq(scr.session.user.attacks, 1)


func test_het_luot_nut_bi_tat_va_co_thong_bao() -> void:
	var scr := await _make_screen(10, 1, 3)
	scr.spin_button.pressed.emit()
	assert_eq(scr.session.user.attacks, 0)
	assert_true(scr.spin_button.disabled)
	assert_true(scr.message_label.text.contains("hết lượt"), "phải báo đã hết lượt")


func test_bam_khi_het_luot_bao_chua_du_luot() -> void:
	var scr := await _make_screen(10, 0, 3)
	scr.spin_button.pressed.emit()  # nút tắt nhưng vẫn thử phát tín hiệu
	assert_eq(scr.message_label.text, "Chưa đủ lượt tấn công!")
	assert_eq(scr.session.user.attacks, 0)


func test_vao_man_khi_khong_co_luot_nut_tat_ngay() -> void:
	var scr := await _make_screen(10, 0, 3)
	assert_true(scr.spin_button.disabled)


func test_nut_ve_be_phat_tin_hieu() -> void:
	var scr := await _make_screen(10, 1, 3)
	watch_signals(scr)
	var back := scr.find_children("*", "Button", true, false)[0] as Button
	back.pressed.emit()
	assert_signal_emitted(scr, "back_pressed")


# --- Kết quả quay trên màn hình ---

func test_quay_that_su_bo_bong_ca_da_trom() -> void:
	var scr := await _make_screen(20, 3, 11)
	var before := scr.fish_nodes.size()
	scr.session.forced_roll = 2
	scr.spin_button.pressed.emit()
	await wait_frames(2)
	var stolen := before - scr.fish_nodes.size()
	assert_eq(stolen, scr.session.user.tank.fishes.size(), "số bóng mất đi bằng số cá vào bể người chơi")
	assert_eq(scr.lock_labels.size(), 1, "cá khóa vẫn còn")
	assert_true(scr.message_label.text.begins_with("Trộm được") or scr.message_label.text.begins_with("Quay ra"))


func test_quay_ra_0_thong_bao_dung() -> void:
	var scr := await _make_screen(20, 3, 11)
	scr.session.forced_roll = 0
	scr.spin_button.pressed.emit()
	assert_true(scr.message_label.text.contains("không trộm được con nào"))
	assert_eq(scr.session.user.tank.fishes.size(), 0)


func test_het_ca_de_trom_nut_tat_va_co_thong_bao() -> void:
	var scr := await _make_screen(20, 50, 11)
	# Bỏ cá trơn: chúng tuột về bể nên sẽ luôn còn "để bắt"
	scr.session.ghost.fishes = scr.session.ghost.fishes.filter(func(f): return not f.is_plain)
	scr.session.forced_roll = 99
	scr.spin_button.pressed.emit()
	await wait_frames(2)
	assert_true(scr.spin_button.disabled)
	assert_eq(scr.message_label.text.contains("Trộm được"), true)
	scr.message_label.text = ""
	scr.refresh()
	assert_eq(scr.message_label.text, "Bể này không còn cá để trộm!")


func test_thong_bao_ca_tron_tuot() -> void:
	var scr := await _make_screen(20, 3, 11)
	var res := StealResult.new()
	res.slipped.append(FishData.create("minnow", true))
	assert_true(scr.describe(res).contains("tuột"))
