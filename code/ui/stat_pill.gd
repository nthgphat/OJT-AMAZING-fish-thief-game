class_name StatPill
extends PanelContainer
## Viên thông tin nhỏ: hình ở bên trái, số lượng ở bên phải.

signal clicked

@export var icon: Texture2D
@export var clickable: bool = false

## Số lượng đang hiển thị.
var value: int = 0

var _built := false

@onready var _icon: TextureRect = $Row/Icon
@onready var _value_label: Label = $Row/Value


func _ready() -> void:
	_icon.texture = icon
	_built = true
	_refresh()
	if clickable:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for n in find_children("*", "Control", true, false):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _gui_input(event: InputEvent) -> void:
	if not clickable:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()


## Đổi số lượng hiển thị. Gọi trước khi nút sẵn sàng cũng không sao.
func set_value(new_value: int) -> void:
	value = new_value
	if _built:
		_refresh()


func _refresh() -> void:
	_value_label.text = str(value)
