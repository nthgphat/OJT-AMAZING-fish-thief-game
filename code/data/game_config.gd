class_name GameConfig
extends RefCounted
## Số cấu hình của game chính. Chỉnh ở đây, không cần sửa code khác.

## Lượt tấn công của người chơi mới. TẠM, đến khi vòng quay của Phát cấp lượt thật.
const STARTING_ATTACKS := 3

## Loài của con cá khởi đầu, và loài cho cá từ máy slot (TẠM, chờ Phát và Tai chốt).
const STARTER_SPECIES := "minnow"
const SLOT_FISH_RARITY := 1

## Lưu sau chừng này giây kể từ lần thay đổi gần nhất (web đóng tab không báo trước).
const SAVE_DELAY := 1.0

## Vùng cá xuất hiện trong bể người chơi (theo màn hình 512x256 hiện tại).
const TANK_SPAWN_AREA := Rect2(40, 40, 430, 170)
