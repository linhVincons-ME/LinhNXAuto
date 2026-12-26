# Brief SM-13b: điểm Q không nằm trong vùng nào

Chỉ sửa `.ai/work/mod_su_mon.lua`, hàm WorkType3 (KHÔNG sửa file trong `lua/`). Không chạy lệnh terminal.

Lỗi do brief SM-13 thiếu: khi có `aim` nhưng `aim` không nằm trong vùng nào, code chọn vùng gần nhất (`bestD`). Với logic mới, nhân vật tới đúng điểm Q nhưng "ngoài vùng" nên không dùng món và hủy Q sau 20 giây.

Sửa: ở nhánh chọn vùng gần nhất, vẫn giữ `rect` và `areaIdx` để chọn món như cũ, nhưng đặt cờ `rectDoan = true` (local, mặc định false, khai báo cạnh `rect`). Trong đoạn tính vị trí, tạo `local vung = rect` và nếu `rectDoan` thì `vung = nil`. Mọi chỗ kiểm vùng (`inRect`, `inArea`, `tol`, `needMove`, `vpNgoaiAt`, log R4) dùng `vung` thay cho `rect`, tức là trường hợp này chạy theo khoảng cách <= 5 ô như phái không có vùng.

Bổ sung 1 dòng vào `.ai/briefs/SM13_bao_cao.md` và mục SM-13 trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
Ràng buộc Lua 5.0.1 như brief SM-13.
