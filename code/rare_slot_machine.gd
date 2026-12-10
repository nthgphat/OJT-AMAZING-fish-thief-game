extends Control


@export var symbol_textures: Array[Texture2D] = []
@export var fish : PackedScene = preload("res://code/fish/fish.tscn")

@onready var game : Game = get_tree().get_first_node_in_group("Game")
@onready var fishes := get_tree().get_first_node_in_group("Fishes")
@onready var slotbox: TextureRect = $Panel/SlotBox/Item
@onready var spin_button : Button = $Panel/SpinButton


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton && event.is_pressed():
		hide()


func _on_spin_button_pressed() -> void:
	spin_button.disabled = true
	
	var last_tween : Tween = null
	last_tween = spin_reel(1.0) # spins for 1 second
	
	await last_tween.finished
	
	_check_result()
	
	game.rare_slot_machine_button.hide()


func _check_result() -> void:
	if slotbox.texture == symbol_textures[0]:
		var f : Fish = fish.instantiate()
		f.position = Vector2i(96, 96)
		fishes.add_child(f)
		game.message_label.text = "You got a fish!"
	elif slotbox.texture == symbol_textures[1]:
		game.message_label.text = "You got a decoration!"


# Spin animation
func spin_reel(duration: float) -> Tween:
	var tween = create_tween()
	# Simulate scrolling: quickly replace textures
	tween.tween_method(
		func(_progress):
			slotbox.texture = symbol_textures.pick_random(),
		0.0, 1.0, duration
	)
	
	return tween
