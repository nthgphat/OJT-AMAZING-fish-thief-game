class_name BreedingPopup
extends Control
## Menu sinh sản: chọn 2 con cá để tạo một quả trứng. Bấm ra ngoài hộp để đóng.

signal closed

const SCENE_PATH := "res://code/ui/breeding_popup.tscn"

var game: Game

@onready var panel: PanelContainer = $Panel
@onready var parent1_option: OptionButton = $Panel/VBox/Parent1
@onready var parent2_option: OptionButton = $Panel/VBox/Parent2
@onready var message_label: Label = $Panel/VBox/Message
@onready var breed_button: Button = $Panel/VBox/BreedButton

var _fish_ids: Array[String] = []


static func create(p_game: Game) -> BreedingPopup:
	var popup: BreedingPopup = load(SCENE_PATH).instantiate()
	popup.game = p_game
	return popup


func _ready() -> void:
	parent1_option.item_selected.connect(func(_i): _update_breed_button())
	parent2_option.item_selected.connect(func(_i): _update_breed_button())
	breed_button.pressed.connect(_on_breed_pressed)
	refresh_options()


func refresh_options() -> void:
	_fish_ids.clear()
	parent1_option.clear()
	parent2_option.clear()
	if game != null and game.user != null:
		var index := 0
		for f in game.user.tank.fishes:
			index += 1
			var info: Dictionary = SpeciesDb.SPECIES.get(f.species_id, {})
			var label := "%d. %s" % [index, str(info.get("name", f.species_id))]
			_fish_ids.append(f.id)
			parent1_option.add_item(label)
			parent2_option.add_item(label)
	if _fish_ids.size() >= 1:
		parent1_option.select(0)
	if _fish_ids.size() >= 2:
		parent2_option.select(1)
	elif _fish_ids.size() == 1:
		parent2_option.select(0)
	message_label.text = "Need at least 2 fish." if _fish_ids.size() < 2 else ""
	_update_breed_button()


func _update_breed_button() -> void:
	var i1 := parent1_option.selected
	var i2 := parent2_option.selected
	breed_button.disabled = _fish_ids.size() < 2 or i1 < 0 or i2 < 0 or i1 == i2


func _on_breed_pressed() -> void:
	var i1 := parent1_option.selected
	var i2 := parent2_option.selected
	if _fish_ids.size() < 2 or i1 < 0 or i2 < 0 or i1 == i2:
		return
	var parent1: FishData = game.user.tank.find_fish(_fish_ids[i1])
	var parent2: FishData = game.user.tank.find_fish(_fish_ids[i2])
	if parent1 == null or parent2 == null:
		refresh_options()
		return
	game.breed_egg(parent1, parent2)
	message_label.text = "Egg obtained!"
	_update_breed_button()


func _gui_input(event: InputEvent) -> void:
	# Lớp phủ nhận cú bấm ngoài hộp; bấm trong hộp bị Panel chặn trước.
	if event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			_dismiss()


func _dismiss() -> void:
	closed.emit()
	queue_free()
