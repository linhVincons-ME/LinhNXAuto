# SPEC QB-23: Q bang không kẹt ở toạ độ cổng thành bang dự phòng

Ngày 31/12/2026. Nền: bản QB-22. Chỉ sửa `GoCity` trong `lua/modules/mod_q_bang.lua`.

## Nguyên nhân (log 31/12, ZzHàNhizZ)
`GoCity` có 2 toạ độ cổng mỗi thành (`ModQBang.GATE`): toạ độ Kiếm Long, và toạ độ TLBB dự phòng. Một lần không thấy NPC là `st.gateAlt` đổi sang 2, không có chỗ nào đưa về 1 khi vào thành được hay khi toạ độ 2 không tới được. Từ 10:37:46 Hà Nhi ở Lạc Dương đi mãi tới (237,236), kẹt ở (233,218): `MoveTo` trả `KET_HAN` lặp lại, `GATE_DI_KET_HAN` không tính là lần hỏng nên không bao giờ đổi lại (140,95).

## Việc phải làm
1. `VAO_THANH` thành công: `st.gateAlt = 1`, xoá `st.gateKetAt`.
2. `MoveTo` tới cổng trả `KET_HAN`: đổi sang toạ độ kia (1 <-> 2), `GAutoAdapter.QuenKet()` (có thì gọi), `st.gateFail + 1`, log 1 dòng toạ độ cũ -> mới, trả `GATE_DOI_TOA_DO`; đủ 4 lần thì như cũ (`KHONG_VAO_DUOC_THANH_BANG`, `gateFail = 0`) và `st.gateAlt = 1`.
   `KET_CUNG` (sửa sau review): đang ở toạ độ 1 thì GIỮ như cũ (trả `GATE_DI_KET_CUNG` để `Step` gọi `ChoThuLai`, test cũ `t_keep01_qb` 1a-1e, 2, 14 dựa vào đó); đang ở toạ độ 2 thì về toạ độ 1 như `KET_HAN`.
3. Đang dùng toạ độ 2 mà đi quá 60 s chưa tới: về toạ độ 1 (mốc giờ để trong `st`, đặt lại khi đổi toạ độ, đổi scene, hoặc hơn 30 s không gọi).
4. Đổi sang thành khác (scene thành đổi so với lần gọi trước): bắt đầu lại từ toạ độ 1.
5. Nạp lại Lua khi đang kẹt sẵn ở toạ độ 2 (state cũ không có mốc giờ): mục 3 vẫn phải đưa về 1 trong 60 s.
Không dùng `GATE_DI_KET_HAN` làm trạng thái trả ra nữa. Ràng buộc Lua 5.0.1 và cách viết như QB-22.

## Test
`tests/lua/pb01/t_qb23.lua` (mẫu `t_qb22.lua`), đăng ký trong `tests/run_tests.py`, ít nhất 5 phép thử theo 5 mục trên, gồm ca Hà Nhi: `st.gateAlt = 2` sẵn, map 0, (237,236) không tới được thì phải đi về (140,95) và vào được thành. Không sửa test cũ.

## Tài liệu
1 dòng cuối bảng `SUA_LOI/README.md`, 1 mục cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
