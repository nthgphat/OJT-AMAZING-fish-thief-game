extends GutTest
## Cửa hàng: nút mở ở góc dưới phải, hai lựa chọn mua, đóng khi bấm ra ngoài.

const TEST_SAVE := "user://test_shop_save.json"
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


func _shop_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is ShopPopup and not n.is_queued_for_deletion())


func _click(c: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	c._gui_input(ev)


func test_nut_shop_o_goc_duoi_phai_man_hinh_chinh() -> void:
	var g := await _make_game()
	var screen := Rect2(Vector2.ZERO, g.get_viewport().get_visible_rect().size)
	var r := Rect2(g.shop_button.global_position, g.shop_button.size)
	assert_true(screen.encloses(r), "nút Shop phải nằm trong màn hình")
	assert_true(r.position.x > screen.size.x * 0.5, "nút Shop ở nửa phải màn hình")
	assert_true(r.position.y > screen.size.y * 0.5, "nút Shop ở nửa dưới màn hình")
	var steal := Rect2(g.steal_button.global_position, g.steal_button.size)
	assert_false(r.intersects(steal), "nút Shop không chồng nút Đi trộm")


func test_bam_nut_shop_mo_cua_hang() -> void:
	var g := await _make_game()
	g.shop_button.pressed.emit()
	await wait_frames(2)
	assert_eq(_shop_popups(g).size(), 1)
	assert_not_null(g._shop_popup)
	g.open_shop()
	assert_eq(_shop_popups(g).size(), 1, "chỉ mở một cửa hàng")


func test_hai_lua_chon_co_hinh_ten_mo_ta_va_nut_gia() -> void:
	var g := await _make_game()
	g.open_shop()
	await wait_frames(2)
	var shop: ShopPopup = _shop_popups(g)[0]
	assert_eq(shop.spins_icon.texture.resource_path, "res://resources/more_slots.png")
	assert_eq(shop.fish_icon.texture.resource_path, "res://resources/fish.png")
	assert_eq(shop.spins_name.text, "10 Spins")
	assert_eq(shop.spins_desc.text, "Adds 10 spins.")
	assert_eq(shop.fish_name.text, "Fish")
	assert_eq(shop.fish_desc.text, "Adds a fish to your tank.")
	assert_eq(shop.buy_spins_button.text, "$100")
	assert_eq(shop.buy_fish_button.text, "$100")
	assert_eq(shop.decor_icon.texture.resource_path, "res://resources/decoration.png")
	assert_eq(shop.decor_name.text, "Decoration")
	assert_eq(shop.decor_desc.text, "Adds a decoration (+5% slot money).")
	assert_eq(shop.buy_decor_button.text, "$200")
	for row in [shop.spin_row, shop.fish_row, shop.decor_row]:
		var icon: TextureRect = row.get_node("Icon")
		var info: Control = row.get_node("Info")
		var buy: Button = row.get_node("BuyButton")
		var name_label: Label = row.get_node("Info/Name")
		var desc_label: Label = row.get_node("Info/Desc")
		assert_true(icon.global_position.x < info.global_position.x, "hình nằm bên trái tên/mô tả")
		assert_true(info.global_position.x < buy.global_position.x, "nút mua nằm bên phải tên/mô tả")
		assert_true(name_label.global_position.y < desc_label.global_position.y, "tên nằm trên mô tả")
	var screen := Rect2(Vector2.ZERO, g.get_viewport().get_visible_rect().size)
	assert_true(screen.encloses(shop.panel.get_global_rect()), "cửa hàng phải nằm trong màn hình")


func test_mua_luot_quay_tru_tien_va_cong_luot() -> void:
	var g := await _make_game()
	g.money = 150
	g.spins = 10
	g.open_shop()
	await wait_frames(2)
	var shop: ShopPopup = _shop_popups(g)[0]
	shop.buy_spins_button.pressed.emit()
	assert_eq(g.money, 50)
	assert_eq(g.spins, 20)
	assert_eq(g.money_pill.value, 50)
	assert_eq(g.spins_pill.value, 20)
	assert_true(shop.buy_spins_button.disabled, "hết đủ tiền thì nút mua bị khóa")
	assert_true(shop.buy_fish_button.disabled)
	assert_true(shop.buy_decor_button.disabled)


func test_mua_do_trang_tri_tru_200_tien_va_them_do() -> void:
	var g := await _make_game()
	g.money = 250
	g.open_shop()
	await wait_frames(2)
	var shop: ShopPopup = _shop_popups(g)[0]
	assert_false(shop.buy_decor_button.disabled)
	shop.buy_decor_button.pressed.emit()
	await wait_frames(2)
	assert_eq(g.money, 50)
	assert_eq(g.user.tank.decors.size(), 1)
	assert_eq(g.user.tank.decors[0].enabled, true)
	assert_true(shop.buy_decor_button.disabled, "còn 50 tiền thì không đủ 200")


func test_mua_ca_tru_tien_va_them_ca() -> void:
	var g := await _make_game()
	g.money = 100
	var before := g.user.tank.fishes.size()
	var nodes_before := g.fishes.get_child_count()
	g.open_shop()
	await wait_frames(2)
	var shop: ShopPopup = _shop_popups(g)[0]
	shop.buy_fish_button.pressed.emit()
	await wait_frames(2)
	assert_eq(g.money, 0)
	assert_eq(g.user.tank.fishes.size(), before + 1)
	assert_eq(g.fishes.get_child_count(), nodes_before + 1)
	assert_true(shop.buy_fish_button.disabled)
	assert_true(shop.buy_spins_button.disabled)


func test_khong_du_tien_khong_mua_duoc() -> void:
	var g := await _make_game()
	g.money = 99
	g.open_shop()
	await wait_frames(2)
	var shop: ShopPopup = _shop_popups(g)[0]
	assert_true(shop.buy_spins_button.disabled)
	assert_true(shop.buy_fish_button.disabled)
	assert_true(shop.buy_decor_button.disabled)
	shop.buy_spins_button.pressed.emit()
	shop.buy_fish_button.pressed.emit()
	shop.buy_decor_button.pressed.emit()
	assert_eq(g.money, 99)
	assert_eq(g.spins, 10)
	assert_eq(g.user.tank.fishes.size(), 1)
	assert_eq(g.user.tank.decors.size(), 0)


func test_bam_ngoai_hop_thi_dong_cua_hang() -> void:
	var g := await _make_game()
	g.open_shop()
	await wait_frames(2)
	var shop: ShopPopup = _shop_popups(g)[0]
	_click(shop, Vector2(2, 2))
	assert_true(shop.is_queued_for_deletion(), "bấm ra ngoài phải đóng cửa hàng")
	await wait_frames(2)
	assert_true(_shop_popups(g).is_empty())
	assert_null(g._shop_popup)


func test_bam_trong_hop_khong_dong_cua_hang() -> void:
	var g := await _make_game()
	g.open_shop()
	await wait_frames(2)
	var shop: ShopPopup = _shop_popups(g)[0]
	_click(shop, shop.panel.get_global_rect().get_center())
	assert_false(shop.is_queued_for_deletion(), "bấm trong hộp không được đóng")
