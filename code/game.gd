extends Node
class_name Game

## Game chính. Tiền, lượt, cá của người chơi nằm trong `user` (UserData) và được lưu tự động.
## `money`, `spins` giữ nguyên tên cũ để máy slot dùng như trước.

const FISH_SCENE := preload("res://code/fish/fish.tscn")
const DECOR_SCENE := preload("res://code/fish/decor.tscn")
const FISH_ICON := preload("res://resources/fish.png")
const DECOR_ICON := preload("res://resources/decoration.png")
const MAX_NOTIFICATIONS := 50

## Nơi lưu. Test đổi sang file riêng để không đụng bản lưu thật.
var save_path: String = SaveStore.DEFAULT_PATH

var user: UserData

var money: int:
	get:
		return user.money
	set(new_money):
		user.money = new_money
		refresh_labels()
		_mark_dirty()

var spins: int:
	get:
		return user.spins
	set(new_spins):
		user.spins = new_spins
		refresh_labels()
		_mark_dirty()
		if _regen_timer != null:
			if new_spins < GameConfig.SPIN_REGEN_CAP and _regen_timer.is_stopped():
				_regen_timer.start()
			elif new_spins >= GameConfig.SPIN_REGEN_CAP and not _regen_timer.is_stopped():
				_regen_timer.stop()

var attacks: int:
	get:
		return user.attacks
	set(new_attacks):
		user.attacks = new_attacks
		refresh_labels()
		_mark_dirty()

@onready var rare_slot_machine_button : Button = $RareSlotMachineButton
@onready var rare_slot_machine : ColorRect = $RareSlotMachine
@onready var money_pill : StatPill = $MoneyPill
@onready var spins_pill : StatPill = $SpinsPill
@onready var attacks_pill : StatPill = $AttacksPill
@onready var steal_button : Button = $StealButton
@onready var breeding_button : Button = $BreedingButton
@onready var inventory_button : Button = $InventoryButton
@onready var shop_button : Button = $ShopButton
@onready var fishes := get_tree().get_first_node_in_group("Fishes")
@onready var decorations := get_tree().get_first_node_in_group("Decorations")
@onready var dice_button : Button = $DiceButton
@onready var notifications_button : Button = $NotificationsButton

var _fish_nodes: Dictionary = {}  # id cá -> nút Fish
var _decor_nodes: Dictionary = {}  # id đồ trang trí -> nút Decor
var _steal_screen: StealScreen
var _breeding_popup: BreedingPopup
var _inventory_popup: InventoryPopup
var _shop_popup: ShopPopup
var _spin_timer_popup: SpinRegenPopup
var _popup: ResultPopup
var _dirty := false
var _save_timer: Timer
var _regen_timer: Timer
var _dice_popup: DicePopup
var _rare_slot_timer: Timer
var _rare_slot_ui_timer: Timer
var _egg_timer: Timer
var notifications: Array[Dictionary] = []
var unread_notifications := 0
var _notifications_popup: NotificationsPopup
var _demo_notification_timer: Timer

func _ready() -> void:
	user = SaveStore.load_user(save_path)
	if user == null:
		SaveStore.backup_unreadable(save_path)  # file hỏng/lạ: cất lại, không để bị ghi đè
		user = _new_user()

	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = GameConfig.SAVE_DELAY
	_save_timer.timeout.connect(save_now)
	add_child(_save_timer)

	# Timer của engine chạy giống nhau trên mọi nền tảng; hết giờ thì cộng 1 lượt.
	_regen_timer = Timer.new()
	_regen_timer.name = "SpinRegenTimer"
	_regen_timer.wait_time = GameConfig.SPIN_REGEN_INTERVAL
	_regen_timer.one_shot = false
	_regen_timer.timeout.connect(_on_regen_timer_timeout)
	add_child(_regen_timer)

	# Hồi máy slot hiếm: một Timer 6 giờ và một Timer 1 giây để cập nhật chữ trên nút.
	_rare_slot_timer = Timer.new()
	_rare_slot_timer.name = "RareSlotCooldownTimer"
	_rare_slot_timer.wait_time = GameConfig.RARE_SLOT_COOLDOWN
	_rare_slot_timer.one_shot = true
	_rare_slot_timer.timeout.connect(_on_rare_slot_timer_timeout)
	add_child(_rare_slot_timer)

	_rare_slot_ui_timer = Timer.new()
	_rare_slot_ui_timer.name = "RareSlotButtonTimer"
	_rare_slot_ui_timer.wait_time = 1.0
	_rare_slot_ui_timer.one_shot = false
	_rare_slot_ui_timer.timeout.connect(_refresh_rare_slot_button)
	add_child(_rare_slot_ui_timer)
	_rare_slot_ui_timer.start()

	# Đồng hồ ấp trứng: mỗi giây trừ thời gian còn lại của mọi trứng.
	_egg_timer = Timer.new()
	_egg_timer.name = "EggHatchTimer"
	_egg_timer.wait_time = 1.0
	_egg_timer.one_shot = false
	_egg_timer.timeout.connect(_on_egg_timer_timeout)
	add_child(_egg_timer)
	_egg_timer.start()

	# Bỏ cá đặt sẵn trong cảnh, dựng lại cá từ dữ liệu
	for c in fishes.get_children():
		fishes.remove_child(c)
		c.queue_free()
	_sync_fish_nodes()
	_sync_decor_nodes()

	steal_button.pressed.connect(open_steal)
	breeding_button.pressed.connect(open_breeding)
	inventory_button.pressed.connect(open_inventory)
	shop_button.pressed.connect(open_shop)
	spins_pill.clicked.connect(open_spin_timer)
	dice_button.pressed.connect(open_dice)
	notifications_button.pressed.connect(open_notifications)
	if GameConfig.DEMO_NOTIFICATIONS_ENABLED:
		_demo_notification_timer = Timer.new()
		_demo_notification_timer.wait_time = GameConfig.DEMO_NOTIFICATION_INTERVAL
		_demo_notification_timer.one_shot = false
		_demo_notification_timer.timeout.connect(_on_demo_notification_timeout)
		add_child(_demo_notification_timer)
		_demo_notification_timer.start()
		_add_demo_backlog()
	if user.spins < GameConfig.SPIN_REGEN_CAP:
		_regen_timer.start()
	_refresh_rare_slot_button()
	refresh_labels()


func _on_regen_timer_timeout() -> void:
	if user == null or user.spins >= GameConfig.SPIN_REGEN_CAP:
		_regen_timer.stop()
		return
	spins += 1


func _new_user() -> UserData:
	var u := UserData.new()
	u.attacks = GameConfig.STARTING_ATTACKS
	var starter := FishData.create(GameConfig.STARTER_SPECIES)
	starter.position = Vector2(96, 96)
	u.tank.fishes.append(starter)
	return u


func spin_regen_seconds_left() -> int:
	if user == null or _regen_timer == null:
		return 0
	if user.spins >= GameConfig.SPIN_REGEN_CAP or _regen_timer.is_stopped():
		return 0
	return ceili(_regen_timer.time_left)


func refresh_labels() -> void:
	if money_pill == null:
		return
	money_pill.set_value(user.money)
	spins_pill.set_value(user.spins)
	attacks_pill.set_value(user.attacks)


## Hiện "+N" cạnh pill (tiền/lượt) vài giây rồi mờ dần, thay cho chữ trên MessageLabel.
func show_gain(pill: StatPill, amount: int) -> void:
	if pill == null or amount <= 0:
		return
	var gain := Label.new()
	gain.name = "GainPopup"
	gain.set_meta("gain_popup", true)
	gain.text = "+%d" % amount
	gain.add_theme_color_override("font_color", GameConfig.GAIN_COLOR)
	gain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gain.visible = false
	add_child(gain)

	# Chờ pill co giãn theo số mới rồi mới đặt số cộng cho khỏi chồng lên pill.
	await get_tree().process_frame
	if not is_instance_valid(gain) or not is_instance_valid(pill):
		return
	gain.show()

	# Đặt cạnh pill, ưu tiên bên phải; tràn màn hình thì chuyển sang trái.
	var size := gain.get_combined_minimum_size()
	var screen_width := get_viewport().get_visible_rect().size.x
	var x := pill.global_position.x + pill.size.x + 4.0
	if x + size.x > screen_width - 4.0:
		x = pill.global_position.x - size.x - 4.0
	var start_y := pill.global_position.y + (pill.size.y - size.y) * 0.5
	gain.position = Vector2(x, start_y)

	var fade := create_tween()
	fade.tween_interval(GameConfig.GAIN_HOLD_TIME)
	fade.set_parallel(true)
	fade.tween_property(gain, "modulate:a", 0.0, GameConfig.GAIN_FADE_TIME)
	fade.tween_property(gain, "position:y", start_y - 6.0, GameConfig.GAIN_FADE_TIME)
	fade.set_parallel(false)
	fade.tween_callback(gain.queue_free)


## Hộp thông báo giữa màn hình (mỗi lúc một cái). Bấm ra ngoài hộp để đóng.
func show_popup(text: String, icon: Texture2D = null) -> ResultPopup:
	if _popup != null and is_instance_valid(_popup):
		return _popup
	_popup = ResultPopup.create(text, icon)
	_popup.closed.connect(_on_popup_closed)
	add_child(_popup)
	return _popup


## Cá nhận được từ máy slot: hộp có hình con cá.
func show_fish_popup() -> ResultPopup:
	return show_popup("You got a fish!", FISH_ICON)


## Đồ trang trí nhận được từ máy slot hiếm.
func show_decor_popup() -> ResultPopup:
	return show_popup("You got a decoration!", DECOR_ICON)


func _on_popup_closed() -> void:
	_popup = null


# --- Cá ---

## Thêm một con cá vào bể người chơi (dữ liệu + nút cá) và trả về dữ liệu của nó.
func add_fish(species_id: String) -> FishData:
	var data := FishData.create(species_id)
	data.position = _random_tank_position()
	user.tank.fishes.append(data)
	_sync_fish_nodes()
	_mark_dirty()
	return data


## Cá cho máy slot. TẠM: loài ngẫu nhiên hạng thấp, chờ Phát và Tai chốt.
func add_random_fish() -> FishData:
	return add_fish(SpeciesDb.ids_with_rarity(GameConfig.SLOT_FISH_RARITY).pick_random())


## Thêm một món đồ trang trí vào bể người chơi (dữ liệu + vật lý rơi xuống đáy).
func add_decor(decor_type_id: String) -> DecorData:
	var data := DecorData.create(decor_type_id)
	data.position = _random_decor_spawn_position()
	user.tank.decors.append(data)
	_sync_decor_nodes()
	_mark_dirty()
	return data


func add_random_decor() -> DecorData:
	return add_decor(GhostConfig.DECOR_TYPES.pick_random())


func _random_decor_spawn_position() -> Vector2:
	var a := GameConfig.DECOR_SPAWN_AREA
	return Vector2(randf_range(a.position.x, a.end.x), randf_range(a.position.y, a.end.y))


## Bán cá trong bể theo loài. Trả về số cá thực sự bán được.
func sell_fish(species_id: String, quantity: int) -> int:
	if quantity <= 0:
		return 0
	var to_remove: Array[String] = []
	for f in user.tank.fishes:
		if f.species_id == species_id and to_remove.size() < quantity:
			to_remove.append(f.id)
	for id in to_remove:
		user.tank.remove_fish(id)
	var removed := to_remove.size()
	if removed > 0:
		money += removed * GameConfig.SELL_FISH_PRICE
		_sync_fish_nodes()
		_mark_dirty()
	return removed


## Bán đồ trang trí theo loại. Trả về số món thực sự bán được.
func sell_decor(decor_type_id: String, quantity: int) -> int:
	if quantity <= 0:
		return 0
	var to_remove: Array[String] = []
	for d in user.tank.decors:
		if d.decor_type_id == decor_type_id and to_remove.size() < quantity:
			to_remove.append(d.id)
	for id in to_remove:
		user.tank.remove_decor(id)
	var removed := to_remove.size()
	if removed > 0:
		money += removed * GameConfig.SELL_DECOR_PRICE
		_sync_decor_nodes()
		_mark_dirty()
	return removed


## Thêm một quả trứng vào bể (mặc định ấp 1 giờ). Nhận hạng trứng (common/rare) hoặc id loài.
func add_egg(rarity: String, hatch_time: int = -1) -> EggData:
	var data := EggData.create(rarity, hatch_time)
	user.tank.eggs.append(data)
	_mark_dirty()
	return data


## Tạo trứng theo hạng (common / rare).
func add_egg_by_rarity(rarity: String, hatch_time: int = -1) -> EggData:
	return add_egg(rarity, hatch_time)


## Tạo trứng ngẫu nhiên 50/50 common hoặc rare (không dùng cho sinh sản).
func add_random_egg(hatch_time: int = -1) -> EggData:
	return add_egg_by_rarity(SpeciesDb.RARITY_RARE if randf() < 0.5 else SpeciesDb.RARITY_COMMON, hatch_time)


## Tỉ lệ ra trứng hiếm của một con cá: cá thường 10%, cá hiếm 50%.
func rare_egg_chance_for_species(species_id: String) -> float:
	if SpeciesDb.egg_rarity_of(species_id) == SpeciesDb.RARITY_RARE:
		return GameConfig.RARE_FISH_RARE_EGG_CHANCE
	return GameConfig.COMMON_FISH_RARE_EGG_CHANCE


## Tỉ lệ ra trứng hiếm khi ghép 2 con cá: trung bình tỉ lệ của cả hai.
func breed_rare_egg_chance(fish1: FishData, fish2: FishData) -> float:
	if fish1 == null or fish2 == null:
		return GameConfig.COMMON_FISH_RARE_EGG_CHANCE
	return (rare_egg_chance_for_species(fish1.species_id) + rare_egg_chance_for_species(fish2.species_id)) * 0.5


## Sinh sản 2 cá thành 1 trứng. `roll` (0..1) có thể truyền sẵn để test; < 0 thì bốc ngẫu nhiên.
func breed_egg(fish1: FishData, fish2: FishData, roll: float = -1.0) -> EggData:
	var chance := breed_rare_egg_chance(fish1, fish2)
	var r := roll if roll >= 0.0 else randf()
	var rarity := SpeciesDb.RARITY_RARE if r < chance else SpeciesDb.RARITY_COMMON
	return add_egg_by_rarity(rarity)


func find_egg(egg_id: String) -> EggData:
	for e in user.tank.eggs:
		if e.id == egg_id:
			return e
	return null


func _on_egg_timer_timeout() -> void:
	tick_eggs(1)


## Giảm thời gian ấp của mọi trứng; trứng nào hết giờ thì nở thành cá. Trả về số trứng đã nở.
func tick_eggs(seconds: int = 1) -> int:
	if user == null or seconds <= 0 or user.tank.eggs.is_empty():
		return 0
	var hatched: Array[EggData] = []
	for egg in user.tank.eggs:
		egg.time_left = maxi(0, egg.time_left - seconds)
		if egg.time_left <= 0:
			hatched.append(egg)
	if hatched.is_empty():
		_mark_dirty()
		return 0
	for egg in hatched:
		user.tank.eggs.erase(egg)
		add_fish(SpeciesDb.random_species_for_egg_rarity(egg.rarity))
	_mark_dirty()
	return hatched.size()


## Tiền cần để ấp nhanh một quả trứng: tỉ lệ theo thời gian còn lại (đủ 1 giờ = 100).
func egg_instant_hatch_cost(egg: EggData) -> int:
	if egg == null or egg.time_left <= 0:
		return 0
	return ceili(float(GameConfig.EGG_RUSH_PRICE) * float(egg.time_left) / float(GameConfig.EGG_HATCH_TIME))


## Trả tiền để ấp nhanh một quả trứng ngay lập tức. Trả về true nếu thành công.
func instant_hatch_egg(egg_id: String) -> bool:
	var egg := find_egg(egg_id)
	if egg == null:
		return false
	var cost := egg_instant_hatch_cost(egg)
	if money < cost:
		return false
	money -= cost
	user.tank.eggs.erase(egg)
	add_fish(SpeciesDb.random_species_for_egg_rarity(egg.rarity))
	_mark_dirty()
	return true


func _random_tank_position() -> Vector2:
	var a := GameConfig.TANK_SPAWN_AREA
	return Vector2(randf_range(a.position.x, a.end.x), randf_range(a.position.y, a.end.y))


## Làm cho nút cá khớp với dữ liệu bể: thiếu thì sinh, thừa thì bỏ.
func _sync_fish_nodes() -> void:
	var present := {}
	for data in user.tank.fishes:
		present[data.id] = true
		if _fish_nodes.has(data.id):
			continue
		var node: Fish = FISH_SCENE.instantiate()
		node.data = data
		node.position = data.position
		fishes.add_child(node)
		_fish_nodes[data.id] = node
	for id in _fish_nodes.keys():
		if not present.has(id):
			_fish_nodes[id].queue_free()
			_fish_nodes.erase(id)


## Làm cho nút đồ trang trí khớp với dữ liệu bể: thiếu thì sinh, thừa thì bỏ.
func _sync_decor_nodes() -> void:
	var present := {}
	for data in user.tank.decors:
		present[data.id] = true
		if _decor_nodes.has(data.id):
			continue
		var node: Decor = DECOR_SCENE.instantiate()
		node.data = data
		node.position = data.position
		decorations.add_child(node)
		_decor_nodes[data.id] = node
	for id in _decor_nodes.keys():
		if not present.has(id):
			_decor_nodes[id].queue_free()
			_decor_nodes.erase(id)


# --- Đi trộm ---

func open_steal() -> void:
	if _steal_screen != null:
		return
	_steal_screen = StealScreen.create(StealSession.start(user))
	_steal_screen.back_pressed.connect(_close_steal)
	_steal_screen.attack_done.connect(_on_attack_done)
	add_child(_steal_screen)


func _on_attack_done(res: StealResult) -> void:
	# Cá trộm được mang tọa độ bể ma, đặt lại chỗ trong bể của mình
	for f in res.stolen:
		f.position = _random_tank_position()
	refresh_labels()
	_mark_dirty()


func _close_steal() -> void:
	_steal_screen.queue_free()
	_steal_screen = null
	_sync_fish_nodes()
	refresh_labels()
	save_now()


# --- Sinh sản ---

func open_breeding() -> void:
	if _breeding_popup != null and is_instance_valid(_breeding_popup):
		return
	_breeding_popup = BreedingPopup.create(self)
	_breeding_popup.closed.connect(_on_breeding_closed)
	add_child(_breeding_popup)


func _on_breeding_closed() -> void:
	_breeding_popup = null


# --- Kho đồ ---

func open_inventory() -> void:
	if _inventory_popup != null and is_instance_valid(_inventory_popup):
		return
	_inventory_popup = InventoryPopup.create(self)
	_inventory_popup.closed.connect(_on_inventory_closed)
	add_child(_inventory_popup)


func _on_inventory_closed() -> void:
	_inventory_popup = null


# --- Cửa hàng ---

func open_shop() -> void:
	if _shop_popup != null and is_instance_valid(_shop_popup):
		return
	_shop_popup = ShopPopup.create(self)
	_shop_popup.closed.connect(_on_shop_closed)
	add_child(_shop_popup)


func _on_shop_closed() -> void:
	_shop_popup = null

func open_dice() -> void:
	if _dice_popup != null and is_instance_valid(_dice_popup):
		return
	_dice_popup = DicePopup.create(self)
	_dice_popup.closed.connect(_on_dice_closed)
	add_child(_dice_popup)


func _on_dice_closed() -> void:
	_dice_popup = null

# --- Hẹn giờ hồi lượt quay ---

func open_spin_timer() -> void:
	if _spin_timer_popup != null and is_instance_valid(_spin_timer_popup):
		return
	_spin_timer_popup = SpinRegenPopup.create(self)
	_spin_timer_popup.closed.connect(_on_spin_timer_closed)
	add_child(_spin_timer_popup)


func _on_spin_timer_closed() -> void:
	_spin_timer_popup = null


# --- Lưu ---

func _mark_dirty() -> void:
	_dirty = true
	if _save_timer != null and _save_timer.is_stopped() and _save_timer.is_inside_tree():
		_save_timer.start()


func save_now() -> void:
	for id in _fish_nodes:
		var node: Fish = _fish_nodes[id]
		if is_instance_valid(node):
			node.data.position = node.position
	for id in _decor_nodes:
		var node: Decor = _decor_nodes[id]
		if is_instance_valid(node):
			node.data.position = node.position
	SaveStore.save(user, save_path)
	_dirty = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _dirty:
		save_now()


# --- Máy slot hiếm ---

func start_rare_slot_cooldown() -> void:
	_rare_slot_timer.start()
	_refresh_rare_slot_button()


func is_rare_spin_ready() -> bool:
	return _rare_slot_timer == null or _rare_slot_timer.is_stopped()


func rare_slot_cooldown_left() -> int:
	if _rare_slot_timer == null or _rare_slot_timer.is_stopped():
		return 0
	return ceili(_rare_slot_timer.time_left)


func _on_rare_slot_timer_timeout() -> void:
	_refresh_rare_slot_button()


func _refresh_rare_slot_button() -> void:
	if rare_slot_machine_button == null:
		return
	if is_rare_spin_ready():
		rare_slot_machine_button.text = "Rare spin ready"
		rare_slot_machine_button.disabled = false
		return
	var left := rare_slot_cooldown_left()
	var hours := floori(float(left) / 3600.0)
	var minutes := floori(float(left % 3600) / 60.0)
	var seconds := left % 60
	rare_slot_machine_button.text = "Next rare spin in %02d:%02d:%02d" % [hours, minutes, seconds]
	rare_slot_machine_button.disabled = true


func _on_rare_slot_machine_button_pressed() -> void:
	if not is_rare_spin_ready():
		return
	rare_slot_machine.spin_button.disabled = false
	rare_slot_machine.show()

# --- Notifications ---

func add_notification(text: String, seconds_ago: int = 0) -> void:
	notifications.push_front({
		"text": text,
		"time": _time_string(seconds_ago),
	})
	if notifications.size() > MAX_NOTIFICATIONS:
		notifications.pop_back()
	unread_notifications += 1
	_refresh_notifications_button()


## Local time as "YYYY-MM-DD HH:MM:SS", optionally some seconds in the past.
func _time_string(seconds_ago: int = 0) -> String:
	var bias_minutes: int = Time.get_time_zone_from_system()["bias"]
	var local_unix := int(Time.get_unix_time_from_system()) + bias_minutes * 60 - seconds_ago
	return Time.get_datetime_string_from_unix_time(local_unix, true)


func mark_notifications_read() -> void:
	unread_notifications = 0
	_refresh_notifications_button()


func _refresh_notifications_button() -> void:
	if notifications_button == null:
		return
	if unread_notifications > 0:
		notifications_button.text = "Alerts (%d)" % unread_notifications
	else:
		notifications_button.text = "Alerts"


func open_notifications() -> void:
	if _notifications_popup != null and is_instance_valid(_notifications_popup):
		return
	_notifications_popup = NotificationsPopup.create(self)
	_notifications_popup.closed.connect(_on_notifications_closed)
	add_child(_notifications_popup)


func _on_notifications_closed() -> void:
	_notifications_popup = null

func _on_demo_notification_timeout() -> void:
	var raider := "Player #%d" % randi_range(1000, 9999)
	var options: Array[String] = [
		"%s just raided your tank and stole a fish!" % raider,
		"%s tried to raid your tank but failed." % raider,
	]
	if not user.tank.fishes.is_empty():
		var f: FishData = user.tank.fishes.pick_random()
		options.append("Your %s just died." % f.species_id)
	add_notification(options.pick_random())

## Fake "while you were away" history, oldest first so the newest ends up on top.
func _add_demo_backlog() -> void:
	var raider := "Player #%d" % randi_range(1000, 9999)
	add_notification("%s raided your tank and stole %d fish!" % [raider, randi_range(1, 3)], 5 * 3600)
	add_notification("Player #%d tried to raid your tank but failed." % randi_range(1000, 9999), 2 * 3600)
	if not user.tank.fishes.is_empty():
		var f: FishData = user.tank.fishes.pick_random()
		add_notification("Your %s died." % f.species_id, 40 * 60)
