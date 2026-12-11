class_name GhostConfig
extends RefCounted
## Luật bể ma. Chỉ là số cấu hình, chỉnh ở đây, không cần sửa code khác.

const FISH_MIN := 4
const FISH_MAX := 10
const PLAIN_MIN := 0  # Cá trơn tính thêm, ngoài số cá thường ở trên
const PLAIN_MAX := 2
const DECOR_MIN := 0
const DECOR_MAX := 2

## Cứ mỗi LEVELS_PER_RARITY cấp thì mở thêm một hạng hiếm (tối đa 5).
const LEVELS_PER_RARITY := 5

## Độ dễ gặp của từng hạng (số lớn = hay gặp). Chỉ tính các hạng đã mở.
const RARITY_WEIGHT := {1: 60, 2: 25, 3: 10, 4: 4, 5: 1}

## Loại đồ trang trí và vùng đặt TẠM, chờ phần của Trung.
const DECOR_TYPES: Array[String] = ["rock", "plant", "castle"]
const DECOR_GRID := Vector2i(8, 4)
const FISH_AREA := Rect2(80, 80, 1000, 500)


static func max_rarity_for_level(level: int) -> int:
	return clampi(1 + (maxi(level, 1) - 1) / LEVELS_PER_RARITY, 1, 5)
