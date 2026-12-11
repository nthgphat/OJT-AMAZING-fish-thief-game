class_name SaveStore
extends RefCounted
## Lưu và đọc UserData dạng JSON. Trên web, user:// nằm trong trình duyệt.

const DEFAULT_PATH := "user://save.json"


static func save(user: UserData, path: String = DEFAULT_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Không ghi được file lưu: %s" % path)
		return false
	file.store_string(JSON.stringify(user.to_dict()))
	return true


## Trả về null nếu chưa có file, file hỏng hoặc phiên bản lạ. Gọi hàm này phải tự xử lý null.
static func load_user(path: String = DEFAULT_PATH) -> UserData:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		push_warning("File lưu hỏng: %s" % path)
		return null
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("File lưu hỏng: %s" % path)
		return null
	if int(parsed.get("version", 0)) != UserData.SAVE_VERSION:
		push_warning("File lưu có phiên bản không hỗ trợ: %s" % path)
		return null
	return UserData.from_dict(parsed)


## Cất file lưu không đọc được sang `<path>.bak` để lần lưu sau không ghi đè mất.
## Trả về true nếu đã cất. Không có file thì không làm gì.
static func backup_unreadable(path: String = DEFAULT_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var bak := path + ".bak"
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(bak)
	var err := DirAccess.rename_absolute(path, bak)
	if err != OK:
		push_warning("Không cất được file lưu hỏng: %s" % path)
		return false
	push_warning("Đã cất file lưu không đọc được sang: %s" % bak)
	return true
