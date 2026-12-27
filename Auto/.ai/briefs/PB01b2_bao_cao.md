# Báo cáo PB-01 Đợt 2b: sửa lỗi thứ tự nạp Lua

Brief: `.ai/briefs/PB01b2_thu_tu_nap.md`

## 1. Các thay đổi đã thực hiện

1. **`src/KL3DAuto.Gui/MainForm.cs` (`EnsureAutoLuaLoaded`):**
   - Chuyển `@"modules\kl_quest.lua"` lên ngay sau `"gauto_adapter.lua"` và trước `@"modules\mod_thuong_nhan.lua"`.
   - Giữ nguyên thứ tự toàn bộ các file còn lại trong mảng `files`.
   - Thêm chú thích ngắn: `// Các module lấy KLQuest ngay lúc nạp nên kl_quest phải nạp trước.`

2. **`lua/modules/mod_ac_tac_ac_ba.lua`:**
   - Giữ `local Q = KLQuest` ở cấp file; gán lại `Q = KLQuest` ở đầu `ModAcTacAcBa.ShouldRunNow` và `ModAcTacAcBa.Step`.
   - Trong `ModAcTacAcBa.Step`: sau khi kiểm tra `enAT` / `enAB` (nếu cả hai tắt trả `"ATAB_OFF"`), kiểm tra `if not Q then return "ATAB_CHUA_NAP_KLQUEST" end` để không lỗi khi `KLQuest` vẫn `nil`.
   - Bỏ `local SECT_KEYS = (Q and Q.SECT_KEYS) or {}` và bỏ `ModAcTacAcBa.SECT_KEYS` (đã kiểm tra các file Lua khác và `MainForm.cs`: không có nơi nào ngoài module đọc `ModAcTacAcBa.SECT_KEYS`).
   - Trong `CheckSysMsg`: tra trực tiếp `Q.SECT_KEYS or {}` lúc dùng thay vì dùng bản chụp lúc nạp.
   - Đảm bảo chuẩn Lua 5.0.1 (không dùng `#`, `%`, `gmatch`, `s:method()`, `...`, dấu `\`, biến `L`).

3. **`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`:**
   - Cập nhật dòng `Brief:` và bổ sung mục **Đợt 2b** trong `## PB-01 (26/12)` ghi rõ nguyên nhân, cách sửa và việc bản trước PB-01 cũng có lỗi này (`TalkAt`, `ListMobs`).

## 2. Kết quả rà soát 3 module nạp trước `kl_quest.lua` ở thứ tự cũ (chỉ báo cáo, không sửa)

- **`lua/modules/mod_thuong_nhan.lua`:** Không tham chiếu, không giữ `KLQuest` (cả lúc nạp lẫn lúc chạy).
- **`lua/modules/mod_ky_nang_song.lua`:** Không tham chiếu, không giữ `KLQuest` (cả lúc nạp lẫn lúc chạy).
- **`lua/modules/mod_q_bang.lua`:** Không tham chiếu, không giữ `KLQuest` (cả lúc nạp lẫn lúc chạy).

## 3. Điểm chưa rõ / lưu ý

- Không có điểm mâu thuẫn hay chưa rõ trong brief.
- Do ràng buộc không chạy lệnh terminal, chưa chạy biên dịch C# (`KL3DAuto.Gui.exe`) hay kiểm tra cú pháp bằng trình biên dịch Lua 5.0.1; đã đọc lại toàn bộ các đoạn vừa sửa để rà tay.
