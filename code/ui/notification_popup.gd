class_name NotificationsPopup
extends Control
## History of what happened in the tank, newest first. Click outside the box to close.

signal closed

const SCENE_PATH := "res://code/ui/notification_popup.tscn"

var game: Game

@onready var panel: PanelContainer = $Panel
@onready var empty_label: Label = $Panel/VBox/EmptyLabel
@onready var entries_box: VBoxContainer = $Panel/VBox/Scroll/EntriesBox


static func create(p_game: Game) -> NotificationsPopup:
	var popup: NotificationsPopup = load(SCENE_PATH).instantiate()
	popup.game = p_game
	return popup


func _ready() -> void:
	print("entries: ", game.notifications.size())
	empty_label.visible = game.notifications.is_empty()
	for n in game.notifications:
		var label := Label.new()
		label.text = "%s  %s" % [n["time"], n["text"]]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entries_box.add_child(label)
	game.mark_notifications_read()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			closed.emit()
			queue_free()
