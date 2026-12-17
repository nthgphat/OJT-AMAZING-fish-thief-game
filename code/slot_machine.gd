extends Control


@export var symbol_textures: Array[Texture2D] = []
@export var fish : PackedScene = preload("res://code/fish/fish.tscn")

@onready var game : Game = get_tree().get_first_node_in_group("Game")
@onready var fishes := get_tree().get_first_node_in_group("Fishes")
@onready var slotboxes: Array[TextureRect] = [$SlotBox1/Item, $SlotBox2/Item, $SlotBox3/Item]
@onready var spin_button : Button = $SpinButton


func _on_spin_button_pressed() -> void:
	if game.spins == 0:
		game.show_popup("You are out of spins!")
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
			var money_win := game.apply_slot_money_bonus(100)
			game.money += money_win
			game.show_gain(game.money_pill, money_win)
		elif t1 == symbol_textures[1]:
			game.spins += 20
			game.show_gain(game.spins_pill, 20)
		elif t1 == symbol_textures[2]:
			game.add_random_fish()
			game.show_fish_popup()
		elif t1 == symbol_textures[3]:
			game.add_random_decor()
			game.show_decor_popup()
	else:
		var money_gained := 0
		var spins_gained := 0
		for i in range(0, slotboxes.size()):
			if slotboxes[i].texture == symbol_textures[0]:
				money_gained += 10
			elif slotboxes[i].texture == symbol_textures[1]:
				spins_gained += 1
		if money_gained > 0:
			money_gained = game.apply_slot_money_bonus(money_gained)
		game.money += money_gained
		game.spins += spins_gained
		game.show_gain(game.money_pill, money_gained)
		game.show_gain(game.spins_pill, spins_gained)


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
