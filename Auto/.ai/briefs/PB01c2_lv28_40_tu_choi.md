# Brief PB-01 Đợt 3b: Lv28-40 phải dừng khi phó bản dừng

Lỗi đã tái hiện bằng mô phỏng: `mod_chinh_tuyen.lua` gọi `ModKyCuoc.Step(nowMs, true)` và `ModAcTacAcBa.Step(nowMs, "AT"/"AB")`. Khi NPC từ chối (hết lượt), module phó bản trả `KC_DUNG_*` / `ATAB_DUNG_*` và xoá state, nhưng Lv28-40 không dừng mà nhịp sau gọi lại từ đầu: nói chuyện NPC khoảng 70 lần trong 180 s, bộ đếm 5 lần cũng bị xoá nên lặp mãi.

Chỉ sửa `lua/modules/mod_chinh_tuyen.lua` và changelog. Không sửa file khác. Không chạy lệnh terminal, không git. Lua 5.0.1 (không `#`, `%`, `gmatch`, `s:method()`, `...`, dấu `\`, biến `L`). Giữ kiểu xuống dòng.

1. Trong `ModChinhTuyen.Step`: kết quả của phó bản kết thúc bằng `_HET_LUOT` hoặc `_CHUA_VAO_DUOC` và là trạng thái dừng (`KC_DUNG_`, `ATAB_DUNG_AT_`, `ATAB_DUNG_AB_`) thì gọi `Stop(...)` của module để trả `CT_DUNG_KC_HET_LUOT`, `CT_DUNG_AT_CHUA_VAO_DUOC`... (KC/AT/AB + lý do). Áp dụng cho cả ba chỗ gọi. `MainForm.cs` đã bỏ tích Lv28-40 khi thấy `CT_DUNG`.
2. Trạng thái khác giữ nguyên như cũ, kể cả `KC_DUNG_*` lý do khác -> `CT_KC_XONG_*`.
3. Sửa chú thích "Kỳ Cuộc tự dừng (ra khỏi scene 44 / ...)" cho đúng hành vi mới.
4. Thêm mục "Đợt 3b" vào `## PB-01` của `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
