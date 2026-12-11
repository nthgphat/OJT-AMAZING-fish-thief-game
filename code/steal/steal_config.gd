class_name StealConfig
extends RefCounted
## Luật quay bắt cá. Chỉ là số cấu hình, chỉnh ở đây.

## Độ dễ ra của từng số con bắt được trong một lần quay (số lớn = hay ra). Có thể ra 0.
const CATCH_WEIGHTS := {0: 20, 1: 35, 2: 25, 3: 15, 4: 5}

## Khi dùng kẹp: cá trơn không tuột nữa, nhưng chỉ trộm tối đa bấy nhiêu con mỗi lần.
const CLAMP_MAX_STOLEN := 1
