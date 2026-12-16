extends GutTest
## Kho đồ: nút mở cạnh nút Shop, 2 tab cá/đồ trang trí, bán cá theo số lượng chọn được.

const TEST_SAVE := "user://test_inventory_save.json"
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


func _click(c: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	c._gui_input(ev)


func _fish_node_count(g: Game) -> int:
	return g.fishes.get_children().filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()).size()


func test_nut_kho_do_nam_ben_trai_nut_shop() -> void:
	var g := await _make_game()
	var screen := Rect2(Vector2.ZERO, g.get_viewport().get_visible_rect().size)
	var inv := Rect2(g.inventory_button.global_position, g.inventory_button.size)
	var shop := Rect2(g.shop_button.global_position, g.shop_button.size)
	var steal := Rect2(g.steal_button.global_position, g.steal_button.size)
	assert_true(screen.encloses(inv), "nút Inventory phải nằm trong màn hình")
	assert_true(inv.end.x <= shop.position.x, "nút Inventory phải ở bên trái nút Shop")
	assert_false(inv.intersects(shop), "nút Inventory không chồng nút Shop")
	assert_false(inv.intersects(steal), "nút Inventory không chồng nút Đi trộm")


func test_bam_nut_kho_do_mo_kho_va_chi_mot_cai() -> void:
	var g := await _make_game()
	g.inventory_button.pressed.emit()
	await wait_frames(2)
	assert_eq(_inventory_popups(g).size(), 1)
	assert_not_null(g._inventory_popup)
	g.open_inventory()
	assert_eq(_inventory_popups(g).size(), 1, "chỉ mở một kho")


func test_kho_co_ba_tab_ca_do_trang_tri_va_trung() -> void:
	var g := await _make_game()
	g.open_inventory()
	await wait_frames(2)
	var popup: InventoryPopup = _inventory_popups(g)[0]
	assert_eq(popup.tabs.get_tab_count(), 3)
	assert_eq(popup.tabs.get_tab_title(0), "Fish")
	assert_eq(popup.tabs.get_tab_title(1), "Decoration")
	assert_eq(popup.tabs.get_tab_title(2), "Eggs")
	var screen := Rect2(Vector2.ZERO, g.get_viewport().get_visible_rect().size)
	assert_true(screen.encloses(popup.panel.get_global_rect()), "kho phải nằm trong màn hình")


func test_tab_ca_gom_loai_hien_hinh_ten_hang_so_luong_va_nut_ban() -> void:
	var g := await _make_game()
	g.add_fish("minnow")
	g.add_fish("minnow")
	g.add_fish("koi")
	var popup: InventoryPopup = await _open_inventory(g)
	assert_eq(popup.fish_list.get_child_count(), 2, "2 loài cá trong bể")
	var row: HBoxContainer = popup.fish_list.get_node("FishRow_minnow")
	var icon: TextureRect = row.get_node("Icon")
	var info: Control = row.get_node("Info")
	var owned: Label = row.get_node("Owned")
	var quantity: SpinBox = row.get_node("Quantity")
	var sell: Button = row.get_node("SellButton")
	assert_eq(icon.texture.resource_path, "res://resources/fish.png")
	assert_eq(row.get_node("Info/Name").text, "Cá tép")
	assert_eq(row.get_node("Info/Rarity").text, "Rarity: Common")
	assert_eq(owned.text, "x3")
	assert_eq(quantity.min_value, 1.0)
	assert_eq(quantity.max_value, 3.0)
	assert_eq(quantity.value, 1.0)
	assert_eq(sell.text, "Sell $100")
	assert_true(icon.global_position.x < info.global_position.x, "hình cá nằm bên trái tên/hạng")
	assert_true(info.global_position.x < sell.global_position.x, "nút bán nằm bên phải")
	assert_true(info.global_position.x < quantity.global_position.x, "ô chọn số lượng nằm bên phải tên/hạng")
	assert_true(quantity.global_position.x < sell.global_position.x, "nút bán nằm bên phải ô số lượng")


func test_ban_ca_theo_so_luong_chon_duoc() -> void:
	var g := await _make_game()
	g.add_fish("minnow")
	g.add_fish("minnow")
	var popup: InventoryPopup = await _open_inventory(g)
	var row: HBoxContainer = popup.fish_list.get_node("FishRow_minnow")
	var quantity: SpinBox = row.get_node("Quantity")
	quantity.value = 2
	var sell: Button = row.get_node("SellButton")
	sell.pressed.emit()
	await wait_frames(2)

	assert_eq(g.money, 200, "2 con cá bán được 200 tiền")
	assert_eq(g.money_pill.value, 200)
	assert_eq(g.user.tank.fishes.size(), 1, "còn lại 1 con cá")
	assert_eq(_fish_node_count(g), 1, "nút cá trong bể cũng bớt theo")
	var new_row: HBoxContainer = popup.fish_list.get_node("FishRow_minnow")
	assert_eq(new_row.get_node("Owned").text, "x1")
	assert_eq(new_row.get_node("Quantity").max_value, 1.0)


func test_ban_het_loai_thi_hang_bien_mat() -> void:
	var g := await _make_game()
	g.add_fish("koi")
	var popup: InventoryPopup = await _open_inventory(g)
	assert_eq(popup.fish_list.get_child_count(), 2)
	var row: HBoxContainer = popup.fish_list.get_node("FishRow_koi")
	row.get_node("SellButton").pressed.emit()
	await wait_frames(2)
	assert_eq(g.money, 100)
	assert_eq(popup.fish_list.get_child_count(), 1)
	assert_false(popup.fish_list.has_node("FishRow_koi"))
	assert_eq(popup.fish_list.get_child_count(), 1)


func test_ban_khong_vuot_qua_so_ca_dang_co() -> void:
	var g := await _make_game()
	assert_eq(g.sell_fish("minnow", 99), 1, "chỉ bán được con cá duy nhất")
	assert_eq(g.money, 100)
	assert_eq(g.user.tank.fishes.size(), 0)
	assert_eq(g.sell_fish("minnow", 1), 0, "hết cá thì không bán được nữa")
	assert_eq(g.money, 100)


func test_tab_do_trang_tri_gom_loai_va_so_luong() -> void:
	var g := await _make_game()
	g.user.tank.decors.append(DecorData.create("rock"))
	g.user.tank.decors.append(DecorData.create("rock"))
	g.user.tank.decors.append(DecorData.create("plant"))
	var popup: InventoryPopup = await _open_inventory(g)
	popup.tabs.current_tab = 1
	await wait_frames(3)
	assert_eq(popup.decor_list.get_child_count(), 2)
	var rock: HBoxContainer = popup.decor_list.get_node("DecorRow_rock")
	assert_eq(rock.get_node("Name").text, "Rock")
	assert_eq(rock.get_node("Owned").text, "x2")
	var plant: HBoxContainer = popup.decor_list.get_node("DecorRow_plant")
	assert_eq(plant.get_node("Name").text, "Plant")
	assert_eq(plant.get_node("Owned").text, "x1")
	var icon: TextureRect = rock.get_node("Icon")
	assert_eq(icon.texture.resource_path, "res://resources/decoration.png")
	assert_true(icon.global_position.x < rock.get_node("Name").global_position.x, "hình đồ trang trí nằm bên trái tên")


func test_bam_ngoai_kho_thi_dong() -> void:
	var g := await _make_game()
	g.open_inventory()
	await wait_frames(2)
	var popup: InventoryPopup = _inventory_popups(g)[0]
	_click(popup, Vector2(2, 2))
	assert_true(popup.is_queued_for_deletion(), "bấm ra ngoài phải đóng kho")
	await wait_frames(2)
	assert_true(_inventory_popups(g).is_empty())
	assert_null(g._inventory_popup)


func test_bam_trong_kho_khong_dong() -> void:
	var g := await _make_game()
	g.open_inventory()
	await wait_frames(2)
	var popup: InventoryPopup = _inventory_popups(g)[0]
	_click(popup, popup.panel.get_global_rect().get_center())
	assert_false(popup.is_queued_for_deletion(), "bấm trong kho không được đóng")


func _open_inventory(g: Game) -> InventoryPopup:
	g.open_inventory()
	await wait_frames(3)
	return _inventory_popups(g)[0]
