# Báo cáo PB-01 Đợt 3b: Lv28-40 dừng khi phó bản dừng

Brief: `.ai/briefs/PB01c2_lv28_40_tu_choi.md`.

## 1. File đã sửa
1. `lua/modules/mod_chinh_tuyen.lua`
2. `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`

(Không sửa file nào khác, không đụng thư mục khác, không chạy lệnh terminal, không chạy git.)

## 2. Chi tiết thay đổi

### `lua/modules/mod_chinh_tuyen.lua`
- Thêm hàm cục bộ `DungeonStopReason(r, prefix)` dùng `string.len` và `string.sub` (tương thích Lua 5.0.1, không dùng `#`, `%`, `gmatch`, `s:method()`, `...`, `\`, biến `L`):
  - Kiểm tra `r` bắt đầu bằng `prefix` (`"KC_DUNG_"`, `"ATAB_DUNG_AB_"`, `"ATAB_DUNG_AT_"`) và kết thúc bằng `"_HET_LUOT"` (9 ký tự cuối) hoặc `"_CHUA_VAO_DUOC"` (14 ký tự cuối).
  - Nếu khớp thì trả về phần lý do sau `prefix` (`"HET_LUOT"`, `"CHUA_VAO_DUOC"`, ...); ngược lại trả `nil`.
- Áp dụng cho cả 3 chỗ gọi trong `ModChinhTuyen.Step`:
  - Nhánh Kỳ Cuộc (`ModKyCuoc.Step(nowMs, true)`): khớp `KC_DUNG_` + `_HET_LUOT`/`_CHUA_VAO_DUOC` -> gọi `Stop("KC_" .. why)` trả `"CT_DUNG_KC_HET_LUOT"` / `"CT_DUNG_KC_CHUA_VAO_DUOC"`. Các lý do `KC_DUNG_*` khác giữ nguyên đổi sang `"CT_KC_XONG_*"`.
  - Nhánh Ác Bá (`ModAcTacAcBa.Step(nowMs, "AB")`): khớp `ATAB_DUNG_AB_` + `_HET_LUOT`/`_CHUA_VAO_DUOC` -> gọi `Stop("AB_" .. why)` trả `"CT_DUNG_AB_HET_LUOT"` / `"CT_DUNG_AB_CHUA_VAO_DUOC"`. Trạng thái khác giữ nguyên `"CT_" .. r`.
  - Nhánh Ác Tặc (`ModAcTacAcBa.Step(nowMs, "AT")`): khớp `ATAB_DUNG_AT_` + `_HET_LUOT`/`_CHUA_VAO_DUOC` -> gọi `Stop("AT_" .. why)` trả `"CT_DUNG_AT_HET_LUOT"` / `"CT_DUNG_AT_CHUA_VAO_DUOC"`. Trạng thái khác giữ nguyên `"CT_" .. r`.
- Sửa chú thích ở nhánh Kỳ Cuộc từ `-- Kỳ Cuộc tự dừng (ra khỏi scene 44 / không vào được): lần sau đọc lại sổ Q` thành `-- Kỳ Cuộc dừng vì hết lượt / chưa vào được thì dừng hẳn Lv28-40; lý do dừng khác đổi sang KC_XONG_ để lần sau đọc lại sổ Q`.

### `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- Bổ sung `.ai/briefs/PB01c2_lv28_40_tu_choi.md` vào dòng Brief của mục `## PB-01 (26/12)`.
- Thêm mục **Đợt 3b (Lv28-40 dừng khi phó bản dừng)** vào `## PB-01`.

## 3. Kiểm tra
- Đọc lại toàn bộ `lua/modules/mod_chinh_tuyen.lua` và đoạn cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`:
  - Đúng cú pháp Lua 5.0.1 (không `#`, `%`, `gmatch`, `s:method()`, `...`, `\`, biến `L`).
  - Giữ nguyên kiểu xuống dòng CRLF.
  - Kiểm tra đối chiếu chuỗi trả về thực tế từ `mod_ky_cuoc.lua` (`KC_DUNG_HET_LUOT`, `KC_DUNG_CHUA_VAO_DUOC`, `KC_DUNG_KHONG_RA_DUOC`) và `mod_ac_tac_ac_ba.lua` (`ATAB_DUNG_AT_HET_LUOT`, `ATAB_DUNG_AT_CHUA_VAO_DUOC`, `ATAB_DUNG_AB_HET_LUOT`, `ATAB_DUNG_AB_CHUA_VAO_DUOC`).
- Chưa chạy biên dịch / mô phỏng vì brief yêu cầu không chạy lệnh terminal.

## 4. Điểm sai hoặc chưa rõ trong brief/spec
- Không phát hiện điểm sai hay mơ hồ trong brief.
