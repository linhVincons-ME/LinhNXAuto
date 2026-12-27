# LOGIC-02: Đứng im hoặc lặp vô hạn khi kẹt đường, bản đồ kho báu đọc hỏng

- Ngày: 28/12/2026. Tiếp theo LOGIC-01, cùng yêu cầu của Sandy: còn lỗi logic thì sửa code.
- agy sửa code, Claude viết đặc tả, testcase và duyệt.
- File được sửa: `lua/kl3d_auto_main.lua`, `lua/gauto_adapter.lua`, `lua/modules/mod_q_bang.lua`, `lua/modules/mod_tang_bao_do.lua`, `lua/modules/mod_su_mon.lua`.

## 1. Lỗi và cách sửa
| Mã | Lỗi | Sửa |
|---|---|---|
| M1 | Tàng Bảo Đồ: đọc hỏng toạ độ một tấm thì chuột phải lại mãi. `st.probe.tries` luôn tạo mới bằng 1 rồi bị xoá, nên điều kiện `>= 2` không bao giờ đúng | Đếm số lần hỏng theo ô và loại vật phẩm trong `st.probeFails[slot .. ":" .. actId]`. Hỏng lần 2 thì đặt `st.badSlots[slot] = true`, ghi log đang có, xoá bộ đếm. Đọc được thì xoá bộ đếm của ô đó. Bỏ trường `tries` |
| M2 | Tàng Bảo Đồ: điểm đào ở map không có đường (`KET_LO_TRINH`, `KET_LO_TRINH_KHONG_CO_DUONG`) thì đứng im mãi | Trong pha E, `mv` chứa `KET_LO_TRINH` liên tục đủ 60 giây (mốc `t.ketLoAt`, xoá khi `mv` khác) thì bỏ qua ô như khi kẹt 3 lần, có log |
| M3 | Trừng Ác, Sư Môn, Kỳ Cuộc, Túc Cầu, Ác Tặc, Ác Bá, Linh Thú, Cầu Phúc, Lv28-40, Tàng Bảo Đồ: kẹt lộ trình hoặc kẹt cứng thì đứng im mãi, không báo | Thêm bộ canh chung ở `KL3DAuto.Step`, mục 2 |
| M4 | Sư Môn: đang nạp map, `MEMPAI` đọc tạm bằng -1 là dừng ngay `KHONG_RO_MAP` | Chỉ ghi log và dừng khi tình trạng kéo dài liên tục từ 10 giây; trước đó trả `SM_CHO_DOC_PHAI`. Mốc `st.khongRoTu`, xoá khi đọc được; đồng hồ lùi thì đặt lại mốc |

## 2. Bộ canh kẹt đường (bản đã duyệt, Claude sửa lại sau khi rà bản đầu)
- `GAutoAdapter.QuenKet()`: một hàm xoá mọi nhớ kẹt (`_dt.bad`, `_dt.ver`, `_mv.noPathKey`, `_gr.failed`, `_gr.cur`, `ResetStuck`). Q bang dùng chung. Bản đầu thiếu `_gr.failed` nên thử lại vẫn bị chặn.
- `GAutoAdapter.MoveTo` ghi `_ketTick` khi báo `KET_LO_TRINH`, vì nhiều module đi qua hàng đợi và trả trạng thái khác (`SM_THAO_TAC`...).
- `CanhKetDuong(status, nowMs)` trong `kl3d_auto_main.lua`, gọi cuối `KL3DAuto.Step`. Kẹt khi trạng thái chứa `KET_LO_TRINH`, `KET_CUNG`, hoặc có `_ketTick`.
- Tính lại từ đầu khi đổi module, đổi map, đi xa hơn 30 ô, đồng hồ lùi, hoặc hơn 15 giây không kẹt.
- Kẹt 60 giây: `QuenKet()`, log. Kẹt thêm 120 giây: tắt đánh, ghi log và file lỗi, trả `<tiền tố>_DUNG_KET_DUONG`.
- Áp dụng cho Trừng Ác, Sư Môn, Kỳ Cuộc, Túc Cầu, Ác Tặc, Ác Bá, Linh Thú, Cầu Phúc, Lv28-40, Tàng Bảo Đồ, Thương nhân, Q12, Chế Dược. Kỹ năng sống chỉ tìm lại đường mỗi 60 giây, không dừng. Q bang giữ cách riêng.

## 3. Quy tắc
- Lua 5.0.1: không `#`, toán tử `%`, `gmatch`, `match`, `...`, `s:method()` với chuỗi, dấu gạch chéo ngược trong chuỗi, biến tên `L`. Không viết `ipairs(f())` khi `f` trả nhiều hơn một giá trị.
- `string.find` với chuỗi thường phải có `1, true`.
- Giữ kiểu xuống dòng và mã hoá của từng file. Không thêm hàm hay biến không dùng.

## 4. Kiểm thử
Testcase tự động: M1 (hỏng 2 lần thì bỏ ô, đọc được thì xoá đếm), M2, M3 (60 giây thử lại, thêm 120 giây thì dừng đúng mã; hết kẹt 15 giây thì tính lại; Q bang và Thương nhân không bị đụng), M4.
