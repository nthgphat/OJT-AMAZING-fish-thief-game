class_name InventoryPopup
extends Control
## Kho đồ: tab cá (xem loài, hạng hiếm, số lượng, bán), đồ trang trí và trứng.
## Bấm ra ngoài hộp để đóng.

signal closed

const SCENE_PATH := "res://code/ui/inventory_popup.tscn"
const DECOR_TEXTURE := "res://resources/decoration.png"
const FALLBACK_FISH_TEXTURE := "res://resources/fish.png"

var game: Game

@onready var panel: PanelContainer = $Panel
@onready var tabs: TabContainer = $Panel/VBox/Tabs
@onready var fish_list: VBoxContainer = $Panel/VBox/Tabs/Fish/List
@onready var decor_list: VBoxContainer = $Panel/VBox/Tabs/Decoration/List
@onready var egg_list: VBoxContainer = $Panel/VBox/Tabs/Eggs/List
@onready var refresh_timer: Timer = $RefreshTimer


static func create(p_game: Game) -> InventoryPopup:
	var popup: InventoryPopup = load(SCENE_PATH).instantiate()
	popup.game = p_game
	return popup


func _ready() -> void:
	refresh_timer.timeout.connect(_on_refresh_timer_timeout)
	tabs.tab_changed.connect(_on_tab_changed)
	refresh()
	refresh_timer.start()


func refresh() -> void:
	if game == null or game.user == null:
		return
	_clear(fish_list)
	_clear(decor_list)
	_clear(egg_list)
	_build_fish_rows()
	_build_decor_rows()
	_build_egg_rows()


func _on_tab_changed(tab: int) -> void:
	if game == null or game.user == null:
		return
	if tab == 0:
		_clear(fish_list)
		_build_fish_rows()
	elif tab == 1:
		_clear(decor_list)
		_build_decor_rows()
	elif tab == 2:
		_refresh_eggs()


func _on_refresh_timer_timeout() -> void:
	if game == null or game.user == null:
		return
	var before := game.user.tank.eggs.size()
	_refresh_eggs()
	if game.user.tank.eggs.size() < before:
		_clear(fish_list)
		_build_fish_rows()


func _clear(list: Node) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()


func _build_fish_rows() -> void:
	var counts: Dictionary = {}
	for f in game.user.tank.fishes:
		counts[f.species_id] = int(counts.get(f.species_id, 0)) + 1

	var ordered: Array[String] = []
	for species_id in SpeciesDb.SPECIES:
		if counts.has(species_id):
			ordered.append(species_id)
	for species_id in counts:
		if not ordered.has(species_id):
			ordered.append(species_id)

	for species_id in ordered:
		fish_list.add_child(_make_fish_row(species_id, int(counts[species_id])))


func _make_fish_row(species_id: String, count: int) -> HBoxContainer:
	var info: Dictionary = SpeciesDb.SPECIES.get(species_id, {})
	var row := HBoxContainer.new()
	row.name = "FishRow_" + species_id
	row.add_theme_constant_override("separation", 6)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.texture = load(str(info.get("texture", FALLBACK_FISH_TEXTURE)))
	row.add_child(icon)

	var text_box := VBoxContainer.new()
	text_box.name = "Info"
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 0)
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = str(info.get("name", species_id))
	text_box.add_child(name_label)
	var rarity_label := Label.new()
	rarity_label.name = "Rarity"
	rarity_label.text = "Rarity: %s" % SpeciesDb.rarity_name_of(species_id)
	rarity_label.add_theme_color_override("font_color", Color(0.75, 0.8, 0.9, 1))
	text_box.add_child(rarity_label)
	row.add_child(text_box)

	var owned_label := Label.new()
	owned_label.name = "Owned"
	owned_label.text = "x%d" % count
	owned_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(owned_label)

	var quantity := SpinBox.new()
	quantity.name = "Quantity"
	quantity.min_value = 1
	quantity.max_value = count
	quantity.step = 1
	quantity.value = 1
	quantity.rounded = true
	quantity.allow_greater = false
	quantity.allow_lesser = false
	quantity.custom_minimum_size = Vector2(58, 0)
	quantity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(quantity)

	var sell_button := Button.new()
	sell_button.name = "SellButton"
	sell_button.text = "Sell $%d" % GameConfig.SELL_FISH_PRICE
	sell_button.custom_minimum_size = Vector2(84, 0)
	sell_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sell_button.pressed.connect(func(): _on_sell_pressed(species_id, quantity))
	row.add_child(sell_button)
	return row


func _build_decor_rows() -> void:
	var groups: Dictionary = {}
	for d in game.user.tank.decors:
		if not groups.has(d.decor_type_id):
			groups[d.decor_type_id] = []
		groups[d.decor_type_id].append(d)
	var keys := groups.keys()
	keys.sort()
	for decor_type_id in keys:
		var items: Array = groups[decor_type_id]
		decor_list.add_child(_make_decor_row(str(decor_type_id), items))


func _make_decor_row(decor_type_id: String, items: Array) -> HBoxContainer:
	var count := items.size()
	var row := HBoxContainer.new()
	row.name = "DecorRow_" + decor_type_id
	row.add_theme_constant_override("separation", 6)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.texture = load(DECOR_TEXTURE)
	row.add_child(icon)

	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = decor_type_id.capitalize()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)

	var owned_label := Label.new()
	owned_label.name = "Owned"
	owned_label.text = "x%d" % count
	owned_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(owned_label)

	var quantity := SpinBox.new()
	quantity.name = "Quantity"
	quantity.min_value = 1
	quantity.max_value = count
	quantity.step = 1
	quantity.value = 1
	quantity.rounded = true
	quantity.allow_greater = false
	quantity.allow_lesser = false
	quantity.custom_minimum_size = Vector2(58, 0)
	quantity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(quantity)

	var sell_button := Button.new()
	sell_button.name = "SellButton"
	sell_button.text = "Sell $%d" % GameConfig.SELL_DECOR_PRICE
	sell_button.custom_minimum_size = Vector2(84, 0)
	sell_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sell_button.pressed.connect(func(): _on_sell_decor_pressed(decor_type_id, quantity))
	row.add_child(sell_button)

	var toggles := VBoxContainer.new()
	toggles.name = "Toggles"
	toggles.add_theme_constant_override("separation", 2)
	var active_total := game.active_decor_count()
	for i in items.size():
		var decor: DecorData = items[i]
		var toggle := Button.new()
		toggle.name = "Toggle_%d" % (i + 1)
		toggle.text = "On" if decor.enabled else "Off"
		toggle.set_meta("decor_id", decor.id)
		toggle.custom_minimum_size = Vector2(44, 0)
		toggle.disabled = not decor.enabled and active_total >= GameConfig.MAX_ACTIVE_DECORS
		toggle.pressed.connect(func(): _on_toggle_decor_pressed(decor.id))
		toggles.add_child(toggle)
	row.add_child(toggles)
	return row


func _on_toggle_decor_pressed(decor_id: String) -> void:
	var decor := game.find_decor(decor_id)
	if decor == null:
		return
	game.set_decor_enabled(decor_id, not decor.enabled)
	_clear(decor_list)
	_build_decor_rows()


func _on_sell_pressed(species_id: String, quantity: SpinBox) -> void:
	game.sell_fish(species_id, int(quantity.value))
	refresh()


func _on_sell_decor_pressed(decor_type_id: String, quantity: SpinBox) -> void:
	game.sell_decor(decor_type_id, int(quantity.value))
	refresh()


func _refresh_eggs() -> void:
	_clear(egg_list)
	_build_egg_rows()


func _build_egg_rows() -> void:
	var counts: Dictionary = {}
	var current: Dictionary = {}
	for e in game.user.tank.eggs:
		counts[e.rarity] = int(counts.get(e.rarity, 0)) + 1
		if not current.has(e.rarity) or e.time_left < current[e.rarity].time_left:
			current[e.rarity] = e
	for rarity in [SpeciesDb.RARITY_COMMON, SpeciesDb.RARITY_RARE]:
		if counts.has(rarity):
			egg_list.add_child(_make_egg_row(rarity, int(counts[rarity]), current[rarity]))


func _make_egg_row(rarity: String, count: int, egg: EggData) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "EggRow_" + rarity
	row.add_theme_constant_override("separation", 6)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.texture = load(SpeciesDb.egg_texture_for_rarity(rarity))
	row.add_child(icon)

	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = "%s Egg" % rarity.capitalize()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)

	var owned_label := Label.new()
	owned_label.name = "Owned"
	owned_label.text = "x%d" % count
	owned_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(owned_label)

	var left := maxi(0, egg.time_left)
	var hours := floori(float(left) / 3600.0)
	var minutes := floori(float(left % 3600) / 60.0)
	var seconds := left % 60
	var time_label := Label.new()
	time_label.name = "TimeLeft"
	time_label.text = "Time left: %02d:%02d:%02d" % [hours, minutes, seconds]
	time_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(time_label)

	var cost := game.egg_instant_hatch_cost(egg)
	var hatch_button := Button.new()
	hatch_button.name = "HatchButton"
	hatch_button.text = "Hatch $%d" % cost
	hatch_button.custom_minimum_size = Vector2(78, 0)
	hatch_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hatch_button.disabled = game.money < cost
	hatch_button.pressed.connect(func(): _on_hatch_egg_pressed(egg.id))
	row.add_child(hatch_button)
	return row


func _on_hatch_egg_pressed(egg_id: String) -> void:
	game.instant_hatch_egg(egg_id)
	_refresh_eggs()


func _gui_input(event: InputEvent) -> void:
	# Lớp phủ nhận cú bấm ngoài hộp; bấm trong hộp bị Panel chặn trước.
	if event is InputEventMouseButton and event.pressed:
		if not panel.get_global_rect().has_point(event.position):
			_dismiss()


func _dismiss() -> void:
	closed.emit()
	queue_free()
