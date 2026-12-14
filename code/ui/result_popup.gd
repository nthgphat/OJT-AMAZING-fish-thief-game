class_name ResultPopup
extends Control
## Hộp thông báo giữa màn hình: hình (nếu có) + chữ. Bấm ra ngoài hộp để đóng.

signal closed

const SCENE_PATH := "res://code/ui/result_popup.tscn"

@export var message: String = "You got a fish!"
@export var icon_texture: Texture2D

@onready var panel: PanelContainer = $Panel
@onready var _icon: TextureRect = $Panel/Row/Icon
@onready var message_label: Label = $Panel/Row/Message


## Tạo hộp với nội dung cho trước. Đặt trước khi vào cảnh nên `_ready` áp dụng.
static func create(text: String, icon: Texture2D = null) -> ResultPopup:
	var popup: ResultPopup = load(SCENE_PATH).instantiate()
	popup.message = text
	popup.icon_texture = icon
	return popup


func _ready() -> void:
	message_label.text = message
	_icon.texture = icon_texture
	_icon.visible = icon_texture != null


func _gui_input(event: InputEvent) -> void:
	# Lớp phủ nhận cú bấm ngoài hộp; bấm trong hộp bị Panel chặn trước.
	if event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			_dismiss()


func _dismiss() -> void:
	closed.emit()
	queue_free()
