extends GutTest
## Đồ trang trí: biểu tượng trong máy slot, rơi xuống đáy bể, bán trong tab Decoration.

const TEST_SAVE := "user://test_decor_save.json"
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


func _result_popups(g: Game) -> Array:
	return g.get_children().filter(func(n): return n is ResultPopup and not n.is_queued_for_deletion())


func _decor_node_count(g: Game) -> int:
	return g.decorations.get_children().filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()).size()


func _open_inventory(g: Game) -> InventoryPopup:
	g.open_inventory()
	await wait_frames(3)
	return _inventory_popups(g)[0]


func test_may_slot_co_bieu_tuong_do_trang_tri() -> void:
	var g := await _make_game()
	var sm := g.get_node("SlotMachine")
	assert_eq(sm.symbol_textures.size(), 4)
	assert_eq(sm.symbol_textures[3].resource_path, "res://resources/decoration.png")


func test_ba_bieu_tuong_do_trang_tri_cho_do_va_hien_hop() -> void:
	var g := await _make_game()
	var sm := g.get_node("SlotMachine")
	for b in sm.slotboxes:
		b.texture = sm.symbol_textures[3]
	sm._check_result()
	await wait_frames(2)
	assert_eq(g.user.tank.decors.size(), 1, "được đúng 1 món đồ trang trí")
	assert_eq(_decor_node_count(g), 1, "có một nút Decor trong bể")
	assert_eq(g.money, 0, "không cộng tiền")
	assert_eq(g.spins, 10, "không cộng lượt")
	assert_eq(g.user.tank.fishes.size(), 1, "không thêm cá")
	var popups := _result_popups(g)
	assert_eq(popups.size(), 1)
	assert_eq(popups[0].message_label.text, "You got a decoration!")
	assert_true(popups[0]._icon.visible)
	assert_eq(popups[0]._icon.texture.resource_path, "res://resources/decoration.png")


func test_do_trang_tri_chiu_trong_luc_va_chim_xuong_day() -> void:
	var g := await _make_game()
	var d := g.add_decor("rock")
	await wait_frames(2)
	var node: Decor = g._decor_nodes[d.id]
	assert_not_null(node)
	assert_true(node is RigidBody2D, "đồ trang trí phải là vật lý")
	assert_gt(node.gravity_scale, 0.0, "phải chịu trọng lực")
	var start_y := node.position.y
	assert_lt(start_y, 80.0, "mới sinh gần mặt nước")
	await wait_seconds(1.5)
	assert_gt(node.position.y, start_y + 100.0, "phải rơi xuống")
	assert_gte(node.position.y, 230.0, "phải chìm tới đáy bể")
	assert_lte(node.position.y, 256.0, "không rơi ra ngoài bể")


func test_tab_do_trang_tri_hien_ten_so_luong_va_ban_duoc() -> void:
	var g := await _make_game()
	g.add_decor("rock")
	g.add_decor("rock")
	g.add_decor("plant")
	var popup: InventoryPopup = await _open_inventory(g)
	popup.tabs.current_tab = 1
	await wait_frames(3)
	assert_eq(popup.decor_list.get_child_count(), 2)

	var rock: HBoxContainer = popup.decor_list.get_node("DecorRow_rock")
	assert_eq(rock.get_node("Name").text, "Rock")
	assert_eq(rock.get_node("Owned").text, "x2")
	var quantity: SpinBox = rock.get_node("Quantity")
	assert_eq(quantity.min_value, 1.0)
	assert_eq(quantity.max_value, 2.0)
	var sell: Button = rock.get_node("SellButton")
	assert_eq(sell.text, "Sell $100")
	var icon: TextureRect = rock.get_node("Icon")
	assert_eq(icon.texture.resource_path, "res://resources/decoration.png")
	assert_true(icon.global_position.x < rock.get_node("Name").global_position.x, "hình nằm bên trái tên")
	assert_true(rock.get_node("Name").global_position.x < sell.global_position.x, "nút bán nằm bên phải")

	quantity.value = 2
	sell.pressed.emit()
	await wait_frames(2)
	assert_eq(g.money, 200)
	assert_eq(g.money_pill.value, 200)
	assert_eq(g.user.tank.decors.size(), 1)
	assert_eq(_decor_node_count(g), 1, "bớt một món trong bể")
	assert_false(popup.decor_list.has_node("DecorRow_rock"))
	assert_true(popup.decor_list.has_node("DecorRow_plant"))


func test_ban_het_do_trang_tri_het_hang() -> void:
	var g := await _make_game()
	g.add_decor("plant")
	var popup: InventoryPopup = await _open_inventory(g)
	popup.tabs.current_tab = 1
	await wait_frames(2)
	popup.decor_list.get_node("DecorRow_plant/SellButton").pressed.emit()
	await wait_frames(2)
	assert_eq(g.money, 100)
	assert_eq(g.user.tank.decors.size(), 0)
	assert_eq(_decor_node_count(g), 0)
	assert_eq(popup.decor_list.get_child_count(), 0)


func test_ban_do_trang_tri_khong_vuot_qua_so_luong() -> void:
	var g := await _make_game()
	g.add_decor("rock")
	assert_eq(g.sell_decor("rock", 5), 1)
	assert_eq(g.money, 100)
	assert_eq(g.sell_decor("rock", 1), 0)
	assert_eq(g.money, 100)


func test_do_trang_tri_duoc_luu_va_tai_lai() -> void:
	var g := await _make_game()
	var d := g.add_decor("plant")
	var pos := g._decor_nodes[d.id].position
	g.save_now()
	g.free()
	await wait_frames(2)

	var saved := SaveStore.load_user(TEST_SAVE)
	assert_not_null(saved)
	assert_eq(saved.tank.decors.size(), 1)
	assert_eq(saved.tank.decors[0].decor_type_id, "plant")
	assert_eq(saved.tank.decors[0].position, pos)
	var g2 := await _make_game()
	assert_eq(g2._decor_nodes.size(), 1, "tải lại phải sinh lại đồ trang trí trong bể")
	assert_eq(_decor_node_count(g2), 1)


func test_may_slot_hiem_ra_do_trang_tri_cung_them_vao_kho() -> void:
	var g := await _make_game()
	var rs := g.rare_slot_machine
	rs.slotbox.texture = rs.symbol_textures[1]
	rs._check_result()
	await wait_frames(2)
	assert_eq(g.user.tank.decors.size(), 1)
	assert_eq(_decor_node_count(g), 1)
