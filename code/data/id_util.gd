class_name IdUtil
extends RefCounted
## Tạo id duy nhất cho cá, đồ trang trí, bể.

static var _counter: int = 0


static func new_id(prefix: String) -> String:
	_counter += 1
	return "%s_%d_%d_%d" % [prefix, Time.get_unix_time_from_system(), _counter, randi() % 100000]
