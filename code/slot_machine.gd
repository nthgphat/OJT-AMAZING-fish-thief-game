extends Control


@export var symbol_textures: Array[Texture2D] = []
@export var fish : PackedScene = preload("res://code/fish/fish.tscn")

@onready var game : Game = get_tree().get_first_node_in_group("Game")
@onready var fishes := get_tree().get_first_node_in_group("Fishes")
@onready var slotboxes: Array[TextureRect] = [$SlotBox1/Item, $SlotBox2/Item, $SlotBox3/Item]
@onready var spin_button : Button = $SpinButton


func _on_spin_button_pressed() -> void:
	if game.spins == 0:
		game.message_label.text = "You are out of spins!"
		return
	
	game.spins -= 1
	spin_button.disabled = true
	
	var last_tween : Tween = null
	for i in range(slotboxes.size()):
		last_tween = spin_reel(slotboxes[i], 1.0) # spins for 1 second
	
	await last_tween.finished
	
	_check_result()
	spin_button.disabled = false


func _check_result() -> void:
	var t1 = slotboxes[0].texture
	var t2 = slotboxes[1].texture
	var t3 = slotboxes[2].texture
	
	if t1 == t2 && t2 == t3:
		if t1 == symbol_textures[0]:
			game.money += 100
			game.message_label.text = "+100 coins!"
		elif t1 == symbol_textures[1]:
			game.spins += 20
			game.message_label.text = "+20 spins!"
		elif t1 == symbol_textures[2]:
			var f : Fish = fish.instantiate()
			f.position = Vector2i(96, 96)
			fishes.add_child(f)
			game.message_label.text = "You got a fish!"
	else:
		var money_gained := 0
		var spins_gained := 0
		for i in range(0, slotboxes.size()):
			if slotboxes[i].texture == symbol_textures[0]:
				money_gained += 10
			elif slotboxes[i].texture == symbol_textures[1]:
				spins_gained += 1
		
		print(game.money, " ", game.spins)
		game.money += money_gained
		game.spins += spins_gained
		game.message_label.text = "+%d money, +%d spins" % [money_gained, spins_gained]


# Spin animation
func spin_reel(slotbox: TextureRect, duration: float) -> Tween:
	var tween = create_tween()
	# Simulate scrolling: quickly replace textures
	tween.tween_method(
		func(_progress):
			slotbox.texture = symbol_textures.pick_random(),
		0.0, 1.0, duration
	)
	
	return tween
