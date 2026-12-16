class_name DicePopup
extends Control
## Dice: bet on two dice (under 7 / exactly 7 / over 7). Click outside the box to close.

signal closed

const SCENE_PATH := "res://code/ui/dice_popup.tscn"
const ROLL_TIME := 0.8

enum Bet { UNDER, SEVEN, OVER }

var game: Game
var _rolling := false

@onready var panel: PanelContainer = $Panel
@onready var info_label: Label = $Panel/VBox/InfoLabel
@onready var result_label: Label = $Panel/VBox/ResultLabel
@onready var die1_label: Label = $Panel/VBox/DiceRow/Die1Label
@onready var die2_label: Label = $Panel/VBox/DiceRow/Die2Label
@onready var under_button: Button = $Panel/VBox/BetRow/UnderButton
@onready var seven_button: Button = $Panel/VBox/BetRow/SevenButton
@onready var over_button: Button = $Panel/VBox/BetRow/OverButton


static func create(p_game: Game) -> DicePopup:
	var popup: DicePopup = load(SCENE_PATH).instantiate()
	popup.game = p_game
	return popup


func _ready() -> void:
	under_button.pressed.connect(_on_bet.bind(Bet.UNDER))
	seven_button.pressed.connect(_on_bet.bind(Bet.SEVEN))
	over_button.pressed.connect(_on_bet.bind(Bet.OVER))
	info_label.text = "Bet %d: Under/Over 7 pays x%d, exactly 7 pays x%d" % [
		GameConfig.DICE_COST, GameConfig.DICE_PAYOUT_RANGE, GameConfig.DICE_PAYOUT_SEVEN]
	result_label.text = ""
	refresh()


func refresh() -> void:
	var can_bet := not _rolling and game.money >= GameConfig.DICE_COST
	for b: Button in [under_button, seven_button, over_button]:
		b.disabled = not can_bet


func _on_bet(bet: Bet) -> void:
	if _rolling or game.money < GameConfig.DICE_COST:
		return
	_rolling = true
	game.money -= GameConfig.DICE_COST
	result_label.text = ""
	refresh()

	# Decide the result first, then play the tumbling animation
	var d1 := randi_range(1, 6)
	var d2 := randi_range(1, 6)
	var tween := create_tween()
	tween.tween_method(_show_random_faces, 0.0, 1.0, ROLL_TIME)
	await tween.finished

	die1_label.text = str(d1)
	die2_label.text = str(d2)
	var total := d1 + d2

	var win := 0
	match bet:
		Bet.UNDER:
			if total < 7:
				win = GameConfig.DICE_COST * GameConfig.DICE_PAYOUT_RANGE
		Bet.SEVEN:
			if total == 7:
				win = GameConfig.DICE_COST * GameConfig.DICE_PAYOUT_SEVEN
		Bet.OVER:
			if total > 7:
				win = GameConfig.DICE_COST * GameConfig.DICE_PAYOUT_RANGE

	if win > 0:
		game.money += win
		game.show_gain(game.money_pill, win)
		result_label.text = "%d + %d = %d. You win +%d!" % [d1, d2, total, win]
	else:
		result_label.text = "%d + %d = %d. No luck." % [d1, d2, total]

	_rolling = false
	refresh()


func _show_random_faces(_progress: float) -> void:
	die1_label.text = str(randi_range(1, 6))
	die2_label.text = str(randi_range(1, 6))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			_dismiss()


func _dismiss() -> void:
	if _rolling:
		return  # don't close mid-roll, or the payout would be lost
	closed.emit()
	queue_free()
