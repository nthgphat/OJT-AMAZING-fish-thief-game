class_name StealResult
extends RefCounted
## Kết quả một lần quay bắt cá.

enum Status { OK, NOT_ENOUGH_ATTACKS, NOTHING_TO_STEAL }

var status: Status = Status.OK
var rolled: int = 0  # Số con quay ra (có thể 0, có thể nhiều hơn số cá bắt được thật)
var stolen: Array[FishData] = []  # Bản MỚI (id mới) đã vào bể người chơi
var stolen_from_ids: Array[String] = []  # id gốc trong bể ma, để màn hình bỏ bóng đi
var slipped: Array[FishData] = []  # Cá trơn bị bắt nhưng tuột về bể
var clamp_limited: int = 0  # Số con bị bỏ lại vì kẹp chỉ giữ được tối đa 1


func is_ok() -> bool:
	return status == Status.OK
