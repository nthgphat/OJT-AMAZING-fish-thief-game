extends GutTest
## Font chung của dự án phải có đủ chữ tiếng Việt có dấu, nếu không web sẽ hiện ô vuông.

const VIET := "aàáảãạăằắẳẵặâầấẩẫậeèéẻẽẹêềếểễệiìíỉĩịoòóỏõọôồốổỗộơờớởỡợuùúủũụưừứửữựyỳýỷỹỵđAÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬEÈÉẺẼẸÊỀẾỂỄỆIÌÍỈĨỊOÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢUÙÚỦŨỤƯỪỨỬỮỰYỲÝỶỸỴĐ"


func test_font_chung_du_tieng_viet() -> void:
	var path: String = ProjectSettings.get_setting("gui/theme/custom_font")
	var font: Font = load(path)
	assert_not_null(font, "phải có font chung")
	var missing := ""
	for ch in VIET:
		if not font.has_char(ch.unicode_at(0)):
			missing += ch
	assert_eq(missing, "", "font chung thiếu chữ: " + missing)


func test_chu_tren_man_tron_deu_co_trong_font() -> void:
	var font: Font = load(ProjectSettings.get_setting("gui/theme/custom_font"))
	var texts := ["Về bể", "BỂ MA · cấp 12", "Tấn công: 3", "QUAY BẮT CÁ (tốn 1 lượt)", "Cá thấy được: 9 bóng · Đồ trang trí: 2",
		"Chưa đủ lượt tấn công!", "Đã hết lượt tấn công!", "KHÓA", "+1 lượt (thử)", "Bể ma mới (thử)", "Có kẹp (thử)",
		"Bể này không còn cá để trộm!", "Quay ra 3 con, lần này không trộm được con nào.", "Trộm được 2 con: Cá tép, Cá vàng, Cá koi, Cá thần tiên, Cá lưỡi dao.",
		"2 con cá trơn tuột mất.", "Kẹp chỉ giữ được 1 con.", "You got a fish!", "You are out of spins!", "You got a decoration!",
		"Shop", "10 Spins", "Adds 10 spins.", "Fish", "Adds a fish to your tank.", "$100",
		"Spin Timer", "Spins: 10 / 100", "Next spin in 05:00", "Every 5 minutes you get 1 spin (up to 100).",
		"Inventory", "Decoration", "Rarity: 1", "Sell $100", "x10", "Rock", "Plant", "Castle",
		"Rare spin ready", "Next rare spin in 00:00:00",
		"Breeding", "Fish Breeding", "Parent 1", "Parent 2", "Breed Egg", "Need at least 2 fish.", "Egg obtained!",
		"Eggs", "Cá tép Egg", "Common Egg", "Rare Egg", "Time left: 01:00:00", "Hatch $100",
		"Cá hiếm", "Rarity: Common", "Rarity: Rare",
		"Adds a decoration (+5% slot money).", "$200", "On", "Off"]
	for t in texts:
		for ch in t:
			assert_true(font.has_char(ch.unicode_at(0)), "thiếu ký tự '%s' trong '%s'" % [ch, t])
