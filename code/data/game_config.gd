class_name GameConfig
extends RefCounted
## Số cấu hình của game chính. Chỉnh ở đây, không cần sửa code khác.

## Lượt tấn công của người chơi mới. TẠM, đến khi vòng quay của Phát cấp lượt thật.
const STARTING_ATTACKS := 3

## Loài của con cá khởi đầu, và loài cho cá từ máy slot (TẠM, chờ Phát và Tai chốt).
const STARTER_SPECIES := "minnow"
const SLOT_FISH_RARITY := 1

## Số "+N" cạnh pill khi máy slot trả thưởng: giữ vài giây rồi mờ dần.
const GAIN_HOLD_TIME := 1.5
const GAIN_FADE_TIME := 0.5
const GAIN_COLOR := Color(0.55, 1.0, 0.55)

## Lưu sau chừng này giây kể từ lần thay đổi gần nhất (web đóng tab không báo trước).
const SAVE_DELAY := 1.0

## Vùng cá xuất hiện trong bể người chơi (theo màn hình 512x256 hiện tại).
const TANK_SPAWN_AREA := Rect2(40, 40, 430, 170)

## Cửa hàng: vật phẩm và giá.
const SHOP_SPINS_AMOUNT := 10
const SHOP_SPINS_PRICE := 100
const SHOP_FISH_PRICE := 100

## Hồi lượt quay: cứ mỗi 5 phút thêm 1 lượt, tối đa 100.
const SPIN_REGEN_INTERVAL := 300
const SPIN_REGEN_CAP := 100

## Giá bán một con cá / một món đồ trang trí trong kho.
const SELL_FISH_PRICE := 100
const SELL_DECOR_PRICE := 100

## Vùng đồ trang trí mới rơi xuống trong bể người chơi (gần mặt nước).
const DECOR_SPAWN_AREA := Rect2(40, 20, 430, 20)
## Dice: cost per bet and payout multipliers (placeholders, tune with the team).
const DICE_COST := 20
const DICE_PAYOUT_RANGE := 2
const DICE_PAYOUT_SEVEN := 5

## Thời gian hồi của máy slot hiếm sau mỗi lần quay (6 giờ).
const RARE_SLOT_COOLDOWN := 6 * 60 * 60

## Ấp trứng: mỗi trứng mất 1 giờ; tiền ấp nhanh tỉ lệ theo thời gian còn lại (đủ giờ = 100).
const EGG_HATCH_TIME := 3600
const EGG_RUSH_PRICE := 100

## Tỉ lệ ra trứng hiếm khi sinh sản. Cá thường 10%, cá hiếm 50%; ghép đôi lấy trung bình.
const COMMON_FISH_RARE_EGG_CHANCE := 0.1
const RARE_FISH_RARE_EGG_CHANCE := 0.5

## Demo notifications: fake events that only fill the Alerts list (nothing really happens).
const DEMO_NOTIFICATIONS_ENABLED := true
const DEMO_NOTIFICATION_INTERVAL := 30.0
