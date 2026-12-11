class_name StealScreen
extends Control
## Màn đi trộm: bể ma với cá chỉ còn bóng đen. Giao diện giữ chỗ, chưa làm đẹp.
## Dựng giao diện bằng code để dễ ghép vào cảnh nào cũng được.

signal back_pressed
## Phát ra sau mỗi lần quay thành công (đã trừ lượt, đã chuyển cá).
signal attack_done(result: StealResult)

const DECOR_TEXTURE := "res://resources/decoration.png"
const FISH_SIZE := Vector2(32, 20)
const DECOR_SIZE := Vector2(28, 28)

var session: StealSession
## Có kẹp hay không. Kho đồ chưa làm, nên tạm là một công tắc; ghép vào game chính ở phần 5.
var use_clamp: bool = false

# Để test và các cảnh khác đọc được
var fish_nodes: Array[TextureRect] = []
var decor_nodes: Array[TextureRect] = []
var lock_labels: Array[Label] = []
var spin_button: Button
var message_label: Label

var _tank_area: Control
var _title_label: Label
var _attacks_label: Label
var _info_label: Label
var _fish_by_node: Dictionary = {}


static func create(p_session: StealSession) -> StealScreen:
	var s := StealScreen.new()
	s.session = p_session
	return s


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_build_tank_contents()
	refresh()
	_tank_area.resized.connect(_layout_tank_contents)
	_layout_tank_contents()


func refresh() -> void:
	_attacks_label.text = "Tấn công: %d" % session.user.attacks
	_info_label.text = "Cá thấy được: %d bóng · Đồ trang trí: %d" % [session.ghost.fishes.size(), session.ghost.decors.size()]
	spin_button.disabled = not session.can_attack() or not session.has_stealable()
	if message_label.text.is_empty():
		if not session.has_stealable():
			message_label.text = "Bể này không còn cá để trộm!"
		elif not session.can_attack():
			message_label.text = "Chưa đủ lượt tấn công!"


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.18)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# Hàng trên: về bể, tiêu đề, lượt tấn công
	var top := HBoxContainer.new()
	vbox.add_child(top)
	var back := Button.new()
	back.text = "Về bể"
	back.pressed.connect(func(): back_pressed.emit())
	top.add_child(back)
	_title_label = Label.new()
	_title_label.text = "BỂ MA · cấp %d" % session.user.level
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_title_label)
	_attacks_label = Label.new()
	top.add_child(_attacks_label)

	# Giữa: bể ma
	var frame := Panel.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = Vector2(0, 80)
	vbox.add_child(frame)
	_tank_area = Control.new()
	_tank_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tank_area.clip_contents = true
	frame.add_child(_tank_area)
	var water := ColorRect.new()
	water.color = Color(0.15, 0.35, 0.55)
	water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tank_area.add_child(water)

	# Hàng dưới: thông tin, nút quay, thông báo
	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_info_label)
	spin_button = Button.new()
	spin_button.text = "QUAY BẮT CÁ (tốn %d lượt)" % StealSession.ATTACK_COST
	spin_button.custom_minimum_size = Vector2(0, 32)
	spin_button.pressed.connect(_on_spin_pressed)
	vbox.add_child(spin_button)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Câu dài tự xuống dòng
	message_label.custom_minimum_size = Vector2(0, 36)  # Chừa sẵn 2 dòng, bố cục không nhảy
	vbox.add_child(message_label)


func _build_tank_contents() -> void:
	var shadow_tex: Texture2D = load(StealSession.SHADOW_TEXTURE)
	var decor_tex: Texture2D = load(DECOR_TEXTURE)

	for d in session.ghost.decors:
		var r := TextureRect.new()
		r.texture = decor_tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.size = DECOR_SIZE
		r.tooltip_text = d.decor_type_id
		_tank_area.add_child(r)
		decor_nodes.append(r)

	for f in session.ghost.fishes:
		var r := TextureRect.new()
		r.texture = shadow_tex
		r.modulate = Color(0, 0, 0, 0.85)  # Chỉ còn bóng đen
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.size = FISH_SIZE
		_tank_area.add_child(r)
		fish_nodes.append(r)
		_fish_by_node[r] = f
		if session.is_locked(f):
			var l := Label.new()
			l.text = "KHÓA"
			l.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
			l.add_theme_constant_override("outline_size", 4)
			_tank_area.add_child(l)
			lock_labels.append(l)


## Đặt cá và đồ theo tỉ lệ trong bể, nên đổi cỡ màn hình vẫn đúng chỗ.
func _layout_tank_contents() -> void:
	var size_now := _tank_area.size
	if size_now.x <= 0 or size_now.y <= 0:
		return
	var area := GhostConfig.FISH_AREA
	var lock_i := 0
	for r in fish_nodes:
		var f: FishData = _fish_by_node[r]
		var nx := clampf((f.position.x - area.position.x) / area.size.x, 0.0, 1.0)
		var ny := clampf((f.position.y - area.position.y) / area.size.y, 0.0, 1.0)
		var center := Vector2(nx, ny) * (size_now - FISH_SIZE) + FISH_SIZE / 2.0
		r.position = center - FISH_SIZE / 2.0
		if session.is_locked(f):
			var l := lock_labels[lock_i]
			lock_i += 1
			l.position = r.position + Vector2(FISH_SIZE.x / 2.0 - l.size.x / 2.0, -l.size.y)
	for i in decor_nodes.size():
		var d := session.ghost.decors[i]
		var gx := (d.cell.x + 0.5) / GhostConfig.DECOR_GRID.x
		var gy := (d.cell.y + 0.5) / GhostConfig.DECOR_GRID.y
		decor_nodes[i].position = Vector2(gx, gy) * size_now - DECOR_SIZE / 2.0


func _on_spin_pressed() -> void:
	var res := session.attack(use_clamp)
	match res.status:
		StealResult.Status.NOT_ENOUGH_ATTACKS:
			message_label.text = "Chưa đủ lượt tấn công!"
		StealResult.Status.NOTHING_TO_STEAL:
			message_label.text = "Bể này không còn cá để trộm!"
		StealResult.Status.OK:
			_remove_shadows(res.stolen_from_ids)
			message_label.text = describe(res)
			attack_done.emit(res)
			if not session.can_attack():
				message_label.text += " Đã hết lượt tấn công!"
	refresh()


## Câu thông báo kết quả quay (có tên loài cá vừa trộm được).
func describe(res: StealResult) -> String:
	var parts: Array[String] = []
	if res.stolen.is_empty():
		parts.append("Quay ra %d con, lần này không trộm được con nào." % res.rolled)
	else:
		var names: Array[String] = []
		for f in res.stolen:
			names.append(str(SpeciesDb.SPECIES.get(f.species_id, {}).get("name", f.species_id)))
		parts.append("Trộm được %d con: %s." % [res.stolen.size(), ", ".join(names)])
	if not res.slipped.is_empty():
		parts.append("%d con cá trơn tuột mất." % res.slipped.size())
	if res.clamp_limited > 0:
		parts.append("Kẹp chỉ giữ được %d con." % StealConfig.CLAMP_MAX_STOLEN)
	return " ".join(parts)


func _remove_shadows(original_ids: Array[String]) -> void:
	for r in fish_nodes.duplicate():
		if original_ids.has(_fish_by_node[r].id):
			fish_nodes.erase(r)
			_fish_by_node.erase(r)
			r.queue_free()
