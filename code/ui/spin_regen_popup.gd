class_name SpinRegenPopup
extends Control
## Hộp thời gian hồi lượt quay: đếm ngược, số lượt hiện có và lời giải thích.
## Bấm ra ngoài hộp để đóng.

signal closed

const SCENE_PATH := "res://code/ui/spin_regen_popup.tscn"

var game: Game

@onready var panel: PanelContainer = $Panel
@onready var timer_label: Label = $Panel/VBox/Timer
@onready var count_label: Label = $Panel/VBox/Count
@onready var message_label: Label = $Panel/VBox/Message
@onready var refresh_timer: Timer = $RefreshTimer


static func create(p_game: Game) -> SpinRegenPopup:
	var popup: SpinRegenPopup = load(SCENE_PATH).instantiate()
	popup.game = p_game
	return popup


func _ready() -> void:
	refresh_timer.timeout.connect(_refresh)
	_refresh()
	refresh_timer.start()


func _refresh() -> void:
	if game == null or game.user == null:
		return
	count_label.text = "Spins: %d / %d" % [game.user.spins, GameConfig.SPIN_REGEN_CAP]
	var left := game.spin_regen_seconds_left()
	var minutes := floori(float(left) / 60.0)
	var seconds := left % 60
	timer_label.text = "Next spin in %02d:%02d" % [minutes, seconds]


func _gui_input(event: InputEvent) -> void:
	# Lớp phủ nhận cú bấm ngoài hộp; bấm trong hộp bị Panel chặn trước.
	if event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			_dismiss()


func _dismiss() -> void:
	closed.emit()
	queue_free()
