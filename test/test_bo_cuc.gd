extends GutTest
## Chữ và nút trên màn trộm không được chồng lên nhau.

const LONG_MESSAGE := "Trộm được 4 con: Cá thần tiên, Cá vàng, Cá koi, Cá tép. 1 con cá trơn tuột mất. Kẹp chỉ giữ được 1 con. Đã hết lượt tấn công!"


func _rect(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size)


func _visible_controls(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and (c is Button or c is Label or c is CheckBox):
			out.append(c)
	return out


func test_demo_khong_co_hai_thanh_phan_chong_nhau() -> void:
	var demo: Control = load("res://code/steal/steal_demo.tscn").instantiate()
	add_child_autofree(demo)
	await wait_frames(3)
	var scr: StealScreen = demo.find_children("*", "Control", true, false).filter(func(n): return n is StealScreen)[0]
	scr.message_label.text = LONG_MESSAGE
	await wait_frames(3)

	var items := _visible_controls(demo)
	# Bỏ nhãn "KHÓA" (cố ý nằm đè lên bể)
	items = items.filter(func(c): return not (c is Label and c.text == "KHÓA"))
	for i in items.size():
		for j in range(i + 1, items.size()):
			var a := _rect(items[i])
			var b := _rect(items[j])
			assert_false(a.intersects(b), "%s (%s) chồng lên %s (%s)" % [items[i].name, items[i].get("text"), items[j].name, items[j].get("text")])


func test_thong_bao_dai_van_nam_trong_man_hinh() -> void:
	var demo: Control = load("res://code/steal/steal_demo.tscn").instantiate()
	add_child_autofree(demo)
	await wait_frames(3)
	var scr: StealScreen = demo.find_children("*", "Control", true, false).filter(func(n): return n is StealScreen)[0]
	scr.message_label.text = LONG_MESSAGE
	await wait_frames(3)
	var screen_rect := _rect(demo)
	assert_true(screen_rect.encloses(_rect(scr.message_label)), "thông báo tràn ra ngoài màn hình")
