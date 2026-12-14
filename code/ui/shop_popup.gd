class_name ShopPopup
extends Control
## Cửa hàng: mua lượt quay hoặc cá. Bấm ra ngoài hộp để đóng.

signal closed

const SCENE_PATH := "res://code/ui/shop_popup.tscn"

var game: Game

@onready var panel: PanelContainer = $Panel
@onready var spin_row: Control = $Panel/VBox/SpinRow
@onready var fish_row: Control = $Panel/VBox/FishRow
@onready var spins_icon: TextureRect = $Panel/VBox/SpinRow/Icon
@onready var spins_name: Label = $Panel/VBox/SpinRow/Info/Name
@onready var spins_desc: Label = $Panel/VBox/SpinRow/Info/Desc
@onready var fish_icon: TextureRect = $Panel/VBox/FishRow/Icon
@onready var fish_name: Label = $Panel/VBox/FishRow/Info/Name
@onready var fish_desc: Label = $Panel/VBox/FishRow/Info/Desc
@onready var buy_spins_button: Button = $Panel/VBox/SpinRow/BuyButton
@onready var buy_fish_button: Button = $Panel/VBox/FishRow/BuyButton


static func create(p_game: Game) -> ShopPopup:
	var popup: ShopPopup = load(SCENE_PATH).instantiate()
	popup.game = p_game
	return popup


func _ready() -> void:
	buy_spins_button.pressed.connect(_on_buy_spins)
	buy_fish_button.pressed.connect(_on_buy_fish)
	refresh()


func refresh() -> void:
	buy_spins_button.disabled = game.money < GameConfig.SHOP_SPINS_PRICE
	buy_fish_button.disabled = game.money < GameConfig.SHOP_FISH_PRICE


func _on_buy_spins() -> void:
	if game.money < GameConfig.SHOP_SPINS_PRICE:
		return
	game.money -= GameConfig.SHOP_SPINS_PRICE
	game.spins += GameConfig.SHOP_SPINS_AMOUNT
	refresh()


func _on_buy_fish() -> void:
	if game.money < GameConfig.SHOP_FISH_PRICE:
		return
	game.money -= GameConfig.SHOP_FISH_PRICE
	game.add_random_fish()
	refresh()


func _gui_input(event: InputEvent) -> void:
	# Lớp phủ nhận cú bấm ngoài hộp; bấm trong hộp bị Panel chặn trước.
	if event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			_dismiss()


func _dismiss() -> void:
	closed.emit()
	queue_free()
