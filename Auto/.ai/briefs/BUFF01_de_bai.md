# BUFF-01 đề bài cho agy

Đọc trước: `SUA_LOI/2026-12-28_SPEC_BUFF01_TU_THEO_THOI_GIAN_VA_THE_KHONG_HAN.md` (phương án A đã duyệt) và `CLAUDE.md`.
CHỈ sửa file trong `.ai/buff01/`. Không đụng `lua/`, `src/`, `bin/`, `tests/` ở thư mục gốc (Auto đang chạy nạp nóng `lua/`). Không commit, không push, không mở game.

## Lua: `.ai/buff01/lua/kl3d_ui_helpers.lua`
Lua 5.0.1: không `#`, `%` toán tử, `gmatch/match`, `...`, `s:method()` trên chuỗi, không dấu gạch chéo ngược, không biến `L` theo sau là `[`. So chuỗi tiếng Việt bằng K{}/GL()/MatchAny sẵn có (game dùng VISCII; "Thuỷ"/"Thủy" viết 2 kiểu, phải khớp cả hai).

1. `KL3DUI.SkillKind(defId, name, desc, xinfa)` -> `kind, sec, other, need, cd`
   - Bỏ mã màu `#cXXXXXX`, `#G #W #Y`, `#r` trước khi so.
   - Thứ tự xét đúng mục 2 của spec. kind: `BIDONG`, `THE`, `NO`, `DANH`, `CHUNG`, `HOI`, `BUFF`, `LA` (chưa rõ).
   - `sec`: thời gian "kéo dài [trong] N giây/phút" (chỉ BUFF, từ 60 trở lên). `other`: tên thế loại trừ. `need`: tên thế trong "Cần trạng thái X" (bỏ "bán nộ", "đầy nộ"). `cd`: "Thời gian phục hồi: N giây/phút" (giây).
   - 409 và 413: kind BUFF, sec = cd (60, 300). 447 và 411: `LA`, không bao giờ vào khung buff. Không có mô tả: `LA`.
   - Kết quả phải khớp: BUFF = 241,246 (300), 436 (600), 438 (480), 439 (1800), 452 và 422 (1620), 417 (60, cần Diệt Kiếm Thức), 409 (60), 413 (300, cần Tuyệt Kiếm Thức); THE = 412, 416, 442, 446; HOI = 406, 407, 408; BIDONG = 410, 414, 440, 444; NO = 418, 419, 420, 448, 449, 450; 402 là DANH.
2. `KL3DUI.ListSkills()` giữ nguyên hai trường đầu, thêm trường: `id~tên~kind~sec~need~other`. Phần C# cũ đọc `kv[0]`, `kv[1]` vẫn chạy.
3. `KL3DUI.ListFSlots()` -> `__KL3D_OUT = "1~tên|2~|..."`: lấy `MainMenuBar_Env["Button_Action"..i]:GetActionItem()` rồi so với `GetID()` của `EnumAction(k,"skill")`; -1 hoặc không thấy thì tên trống. Bọc pcall.
4. `KL3DUI.BuffStep(csv, nowMs)`; csv = `S:412~0|S:422~0|F:3~300` (chỉ mục đã tích; số là giây người dùng đặt, 0 = tự theo chiêu). Mỗi lần gọi làm tối đa 1 chiêu. Trả `__KL3D_OUT` là dòng log (trống nếu không có gì để báo).
   - Hoãn, không đổi trạng thái: chết, hội thoại NPC / CityShop đang mở, đang cưỡi, `NmGate(nowMs)` true, `KL3DUI.NmWantHeal(nowMs)` true, act 2, 5, 8 (di chuyển, niệm, thu thập). Không đọc được act (-1) thì vẫn làm.
   - Buff trên người: `GAutoAdapter.BuffList()`. Thêm trường `left` cho mỗi buff: `Player:GetBuffTimeTextByIndex(i)` (tonumber, lỗi thì nil), gọi trong cùng pcall kiểu `BuffText`, vẫn nằm trong `BuffGuarded`. Khớp buff khi tip (GL, chuẩn hóa thuỷ/thủy) BẮT ĐẦU bằng tên chiêu rồi tới ":" hoặc hết chuỗi. BuffList trả nil hoặc rỗng = không đọc được.
   - THE: chỉ bấm khi đọc được buff và không thấy thế đó ở 2 lần kiểm liên tiếp cách nhau >= 2000 ms. Không đọc được buff: KHÔNG bấm. Nếu csv có cả hai thế loại trừ nhau: chỉ dùng thế đứng trước, log 1 lần. Đang đánh (act 7) thì chờ tối đa 20 s kể từ lúc thấy mất rồi mới bấm. Giữa hai lần bấm THE bất kỳ >= 31 s.
   - BUFF: bấm khi không thấy buff (2 lần kiểm cách >= 1000 ms), hoặc `left` > 0 và `left` <= max(10, 10% sec). Người dùng đặt giây > 0: thêm điều kiện bấm lại khi đủ chu kỳ đó. Không đọc được buff: theo chu kỳ (giây đặt, hoặc 90% sec) kể từ lần bấm thành công cuối.
   - 409/413 (sec = cd): không cần nhìn tip, theo chu kỳ cd. `need` khác trống: chỉ bấm khi đọc được buff và thấy thế đó.
   - Trước khi bấm chiêu có "Cự ly hiệu quả" (422, 452): chọn bản thân làm mục tiêu rồi trả lại quái cũ, dùng lại NmSelectSelf / NmReadMainTargetSid / NmRestoreTarget.
   - Sau khi bấm: giữ lượt bằng `KL3DUI._nmCastUntil` với `nm.phase = "BUFF"` để `NmGate` chặn việc khác: THE 5300 ms, chiêu có "Thời gian vận khí: N" thì N s + 300, còn lại 800 ms. Phase "BUFF" không được đếm hụt vào `nm.fails` của Nga My.
   - Kết quả: sau khi hết giữ lượt, nếu thấy buff thì ghi giờ thành công và log `Buff: <tên>`; không thấy trong 3 s thì tính hụt, thử lại sau 5 s (THE sau 31 s); hụt 3 lần liền nghỉ 60 s và log `Buff: <tên> không lên (3 lần)`. Không đọc được buff thì coi là đã ra.
   - Chết (IsDead) hoặc đồng hồ lùi: xóa trạng thái giờ của mọi chiêu. Chưa học chiêu: bỏ qua, log 1 lần.
   - `F:n`: bấm CastSlot theo chu kỳ (giây đặt, tối thiểu 5, 0 thì 300).
   - Lưu trạng thái ở `KL3DUI._bf`, sống qua nạp nóng.
   - Bộ nhớ đệm loại chiêu theo defId (mô tả không đọc lại mỗi nhịp), làm mới mỗi 60 s.
5. Giữ `CastBuffKey` để GUI cũ còn chạy.

## C#: `.ai/buff01/src/KL3DAuto.Gui/MainForm.cs` (cần thì `AccountContext.cs`)
1. `LoadSkillsFromGame`: đọc thêm kind/sec/need/other. Lưu loại vào khóa mới `list.skillInfo` theo từng nhân vật (thêm vào ListKeys, Get, Set, giống các khóa list khác), khuôn `id~kind~sec~need~other|...`. Không đổi khuôn của `list.attackSkills`, `list.buffSkills`.
2. Tự nạp lại khi vào game (mỗi phiên 1 lần, kể cả khi đã có danh sách) và khi số chiêu của game đổi (kiểm mỗi 60 s, chỉ đọc `GetActionNum("skill")`). Giữ thứ tự, dấu tích, Delay.
3. Khung buff: tự liệt kê mọi chiêu BUFF và THE đã học, mặc định KHÔNG tích; cột "Chu kỳ (s)" đổi thành "Thời gian": `27 phút`, `5 phút`, `Không hạn`, hoặc `N s (tự đặt)`. DelaySec = 0 nghĩa là tự. Tích một THE thì tự bỏ tích thế loại trừ (dựa vào `other`). Nút Thêm và ô giây vẫn dùng để đặt giây riêng hoặc thêm phím F; ô chọn chỉ liệt kê BUFF, THE, LA và phím F; Xóa chiêu BUFF/THE = đưa về không tích, giây 0. Hạ Minimum ô giây xuống 0 (0 = tự), mặc định 0, tooltip giải thích.
4. Khung đánh: chỉ hiện DANH, NO, LA và phím F (kèm tên chiêu đang gắn, ví dụ `Phím F1: Chiêu Quân Xuất Tái`, ô trống thì `Phím F7: (trống)`). Thêm ô "Hiện tất cả" (mặc định tắt) trong khung đánh, không đè nút khác. QUAN TRỌNG: `SaveAttackSkillsFromUi` và nút lên/xuống phải giữ nguyên các mục đang bị ẩn, không làm mất dấu tích hay Delay của chúng. Chiêu đang tích mà bị ẩn vẫn phải HIỆN (để người dùng bỏ tích được). Chưa có `list.skillInfo` thì hiện hết như cũ.
   `_cboNMSkill` vẫn lấy từ toàn bộ danh sách.
5. `RunPeriodicBuffs`: gọi `KL3DUI.BuffStep(csv, nowMs)` với các mục đã tích, kết quả khác trống thì AppendLog có tên nhân vật. Lua cũ không có BuffStep thì dùng nhánh cũ. Bỏ chặn `cfg.TNFullAuto`? KHÔNG, giữ nguyên.
6. Log 1 lần mỗi phiên nếu chiêu kind BUFF hoặc THE đang tích ở khung đánh: gợi ý chuyển sang khung buff. Không tự đổi. Nếu bật Kinh Mạch Nghịch Hành mà tích Mộc Độn: log 1 lần báo xung đột.

## Test
`.ai/buff01/tests/lua/unit/t_buff01.lua`, đăng ký trong `tests/run_tests.py` (nạp `d_mo_ta_chieu.lua` trước, dữ liệu thật 60 chiêu, đừng sửa file này). Phủ: phân loại đủ danh sách ở trên; mất buff; còn 10%; hụt 3 lần; cưỡi; chết; không đọc được buff (THE không bấm, BUFF theo chu kỳ); hai thế cùng tích; chờ quái 20 s; 413 cần thế; trả mục tiêu; NmGate chặn và không tính hụt Nga My; ListSkills vẫn đúng 2 trường đầu. Nếu tách được hàm C# thuần (chọn hiện/ẩn, giữ mục ẩn khi lưu, loại trừ thế) thì thêm vào `tests/gui/GuiTests.cs`.
Chạy từ `.ai/buff01`: `python -I tests/run_tests.py --game C:/Users/linhSandy/Downloads/KiemLong3DFULL`. Riêng "STATIC du lieu = GAuto" báo 0 phép thử ở bản sao là bình thường.
Thêm mục BUFF-01 ngắn vào cuối `.ai/buff01/SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Cuối cùng in tóm tắt việc đã làm và chỗ chưa chắc.
