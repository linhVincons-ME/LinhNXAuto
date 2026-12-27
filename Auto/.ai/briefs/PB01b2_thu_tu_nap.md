# Brief PB-01 Đợt 2b: sửa lỗi thứ tự nạp Lua

Lỗi đã tái hiện: `MainForm.cs` (`EnsureAutoLuaLoaded`) nạp `modules\mod_ac_tac_ac_ba.lua` TRƯỚC `modules\kl_quest.lua`. Trong module có `local Q = KLQuest` và `local SECT_KEYS = (Q and Q.SECT_KEYS) or {}` chạy ngay lúc nạp, nên lần nạp đầu `Q` = nil và `SECT_KEYS` rỗng. Kết quả: `mod_ac_tac_ac_ba.lua:500: attempt to call field 'InstCheck' (a nil value)`. Bản gốc cũng lỗi (`TalkAt`, `ListMobs`).

Chỉ làm 4 việc, không sửa gì khác. Không chạy lệnh terminal, không git, không đụng thư mục khác, `bin/`, `Release/`, .ini. Lua 5.0.1 (không `#`, `%`, `gmatch`, `s:method()`, `...`, dấu `\`, biến `L`). Giữ BOM và kiểu xuống dòng.

1. `src/KL3DAuto.Gui/MainForm.cs`: trong mảng `files` của `EnsureAutoLuaLoaded`, chuyển `@"modules\kl_quest.lua"` lên ngay sau `"gauto_adapter.lua"`, trước `mod_thuong_nhan.lua`. Các file khác giữ nguyên thứ tự. Thêm chú thích ngắn: module lấy KLQuest ngay lúc nạp nên kl_quest phải nạp trước.
2. `lua/modules/mod_ac_tac_ac_ba.lua`: module phải chạy đúng cả khi được nạp trước `kl_quest.lua` (GUI cũ). Bỏ việc giữ `Q` nil: ở đầu `ModAcTacAcBa.Step` và `ShouldRunNow` gán lại `Q = KLQuest` (Q vẫn là biến local cấp file). `SECT_KEYS` không giữ bản chụp lúc nạp; tra `Q.SECT_KEYS` lúc dùng. Nếu không ai ngoài module đọc `ModAcTacAcBa.SECT_KEYS` thì bỏ trường đó. Nếu `KLQuest` vẫn nil thì `Step` trả `"ATAB_CHUA_NAP_KLQUEST"`, không lỗi.
3. Rà các module còn lại nạp trước `kl_quest.lua` ở thứ tự cũ (`mod_thuong_nhan`, `mod_ky_nang_song`, `mod_q_bang`): có giữ `KLQuest` lúc nạp không? Chỉ ghi báo cáo, không sửa.
4. Thêm vào mục `## PB-01 (26/12)` của `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: nguyên nhân, cách sửa, và rằng bản trước cũng có lỗi này.
