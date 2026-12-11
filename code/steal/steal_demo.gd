extends Control
## Cảnh chạy thử riêng cho màn trộm (mở steal_demo.tscn rồi bấm F6).
## Hai nút thử ở góc sẽ bỏ khi ghép vào game chính (phần 5).

var _user := UserData.new()
var _screen: StealScreen
var _clamp := false
var _holder: Control


func _ready() -> void:
	_user.level = 12
	_user.attacks = 3

	# Màn trộm ở trên, hàng nút thử ở dưới (không đè lên nhau)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_holder = Control.new()
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_holder)

	var tools := HBoxContainer.new()
	tools.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(tools)
	var add := Button.new()
	add.text = "+1 lượt (thử)"
	add.pressed.connect(func():
		_user.attacks += 1
		_screen.message_label.text = ""
		_screen.refresh())
	tools.add_child(add)
	var clamp_box := CheckBox.new()
	clamp_box.text = "Có kẹp (thử)"
	clamp_box.toggled.connect(func(on: bool):
		_clamp = on
		_screen.use_clamp = on)
	tools.add_child(clamp_box)
	var regen := Button.new()
	regen.text = "Bể ma mới (thử)"
	regen.pressed.connect(_new_screen)
	tools.add_child(regen)
	_new_screen()


func _new_screen() -> void:
	if _screen:
		_screen.queue_free()
	_screen = StealScreen.create(StealSession.start(_user))
	_screen.use_clamp = _clamp
	_screen.back_pressed.connect(func(): get_tree().quit())
	_holder.add_child(_screen)
