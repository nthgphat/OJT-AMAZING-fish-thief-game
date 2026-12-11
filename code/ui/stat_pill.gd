class_name StatPill
extends PanelContainer
## Viên thông tin nhỏ: hình ở bên trái, số lượng ở bên phải.

@export var icon: Texture2D

## Số lượng đang hiển thị.
var value: int = 0

var _built := false

@onready var _icon: TextureRect = $Row/Icon
@onready var _value_label: Label = $Row/Value


func _ready() -> void:
	_icon.texture = icon
	_built = true
	_refresh()


## Đổi số lượng hiển thị. Gọi trước khi nút sẵn sàng cũng không sao.
func set_value(new_value: int) -> void:
	value = new_value
	if _built:
		_refresh()


func _refresh() -> void:
	_value_label.text = str(value)
