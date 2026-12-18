# SPEC 46o: Tự dùng Kinh Mạch Nghịch Hành (Tinh Túc, kỹ năng 447)

- Ngày 18/12/2026. Sandy duyệt 17:06: nhân vật Tinh Túc, luôn đánh ở Thủy Độn; dùng khi **khí < 70% và máu > 70%**; **Auto tự bật Thủy Độn**.
- Phân tích: `SUA_LOI/2026-12-18_PHANTICH_KINH_MACH_NGHICH_HANH.md`. Code: agy. Review: Claude.

## 1. Dữ liệu kỹ năng (SkillData/SkillTemplate server TLBB cùng gốc)
| Kỹ năng | Id | Ghi chú |
|---|---|---|
| Thủy Độn | 446 | Tư thế chiến đấu (buff), tốn 108 khí, **vận khí 5 s**, hồi chiêu **30 s**, không dùng chung với Mộc Độn |
| Kinh Mạch Nghịch Hành | 447 | Đổi máu lấy khí (cấp 1: -40 máu, +100 khí), **chỉ dùng được khi đang Thủy Độn**, hồi chiêu ~1,2 s |

## 2. Nhận biết đang ở Thủy Độn (chỉ đọc)
- Đọc danh sách buff của chính nhân vật bằng hàm game đã có trong Auto: `Player:GetBuffNumber()`, `Player:GetBuffToolTipsByIndex(i)`, `Player:GetBuffIconNameByIndex(i)`, chạy trong `BuffGuarded` (gauto_adapter.lua, có file chặn: nếu lần trước làm sập Lua thì tự tắt mọi việc đọc buff).
- Đang Thủy Độn = có buff mà tooltip (chữ game, hạ thường bằng `KL3DUI.GL`) chứa "thủy độn" hoặc "thuy don" (đổi sang mã game bằng `ToGame`), HOẶC icon trùng icon đã học (mục 3).
- **Học icon**: lúc Auto bấm 446, chụp tập icon buff trước; 7 s sau nếu có icon MỚI xuất hiện thì lưu icon đó là "icon Thủy Độn" cho phiên (log 1 lần). Nếu không có icon mới: **tắt tự bật Thủy Độn cho phiên này** và log 1 lần danh sách buff (icon|tooltip rút gọn) để Sandy gửi lại. Như vậy nếu nhận biết sai, tối đa bấm 446 **một lần** mỗi phiên.
- Không đọc được buff (BuffGuarded trả nil / đã tắt): **không bao giờ tự bấm 446**, chỉ dùng 447; log 1 lần "không đọc được buff, không tự bật Thủy Độn".

## 3. Hành vi `KL3DUI.KMNHStep(mpBelow, hpAbove, nowMs)` (Lua mới, kl3d_ui_helpers.lua)
Trả chuỗi trạng thái vào `__KL3D_OUT` ("" = không làm gì, không log):
1. Bỏ qua (""): chết; đang mở hội thoại NPC; đang cưỡi ngựa; `KL3DUI._kmnh.off` (phiên đã tắt); `MpPct() >= mpBelow`; `HpPct() <= hpAbove`; `MpPct() <= 0`.
2. Chưa học 447 (duyệt `EnumAction(i,"skill")` theo DefineID, cache 60 s): "KMNH_THIEU_447" một lần, đặt `off = true`.
3. Đang chờ bật Thủy Độn (`tdUntil`, 7 s sau khi bấm 446): trả "" (đang vận khí). Hết 7 s: làm bước học icon (mục 2).
4. Nghỉ (`restUntil` > now): "".
5. Kiểm Thủy Độn (mục 2): 
   - Không ở Thủy Độn và được phép tự bật (đọc được buff, chưa tắt tự bật, có học 446, qua 30 s từ lần bấm 446 trước): bấm 446 qua `FindAndCastSkill(nil, 446)` (EnumAction + DoAction, như các kỹ năng khác), đặt `tdUntil = now + 7000`, trả "KMNH_BAT_THUY_DON".
   - Không học 446: "KMNH_THIEU_446" một lần, rồi chỉ thử 447.
6. Bấm 447 nếu `Ready("kmnh", now, 1500)`: ghi khí trước khi bấm; trả "KMNH_DUNG|khí=x%".
7. Lần gọi sau (≥1,5 s) so khí: tăng thì `fails = 0`; không tăng thì `fails + 1`. `fails >= 2`: `restUntil = now + 30000`, `fails = 0`, trả "KMNH_KHI_KHONG_TANG" (GUI log câu dài).
Bọc toàn bộ thân hàm trong pcall; lỗi trả "KMNH_LOI|...". Lua 5.0.1.

## 4. GUI (MainForm.cs)
- Nhóm "Phục Hồi và Chăm sóc Pet" (grpPet), hàng dưới cùng (y≈71) bên phải `_numPetMaxLv`, thêm CUỐI danh sách Controls của nhóm: ô `_cboxKMNH` "KMNH" (x≈212), nhãn "Khí<" + `_numKMNHKhi` (mặc định 70, 1..99), nhãn "Máu>" + `_numKMNHMau` (mặc định 70, 1..99). Không tràn quá bề rộng 416.
- Tooltip cả 3: "Kinh Mạch Nghịch Hành (Tinh Túc): dùng kỹ năng 447 đổi máu lấy khí khi khí dưới X% và máu trên Y%. Auto tự bật Thủy Độn (446) nếu chưa bật."
- Lưu theo nhân vật như các ô khác (AccountRuntimeConfig + đọc/ghi map + SwitchProfile), ô mặc định TẮT.
- Tick: ngay TRƯỚC khối "1. Tự ăn máu / mana" (để ưu tiên trước bình khí), nếu `cfg.KMNH` và `_tickCount % 3 == 0`: `QueryLua("if KL3DUI and KL3DUI.KMNHStep then KL3DUI.KMNHStep(X, Y, now) end")`. Kết quả khác rỗng thì log "[KMNH][tên] ...": DUNG → "dùng Kinh Mạch Nghịch Hành (khí x%)"; BAT_THUY_DON → "bật Thủy Độn"; KHI_KHONG_TANG → "khí không tăng, có thể chưa ở Thủy Độn / thiếu kỹ năng, nghỉ 30 s"; THIEU_447/THIEU_446 → "nhân vật chưa học kỹ năng 447/446"; dòng khác (học icon, danh sách buff, lỗi) log nguyên văn.

## 5. Kiểm tra
luac; giả lập: đủ điều kiện + đang Thủy Độn → bấm 447; chưa Thủy Độn → bấm 446, chờ 7 s, học icon, rồi bấm 447; không có icon mới → tắt tự bật, log buff; khí đủ / máu thấp → không làm; khí không tăng 2 lần → nghỉ 30 s; thiếu 447 → tắt phiên; thiếu 446 → chỉ 447; không đọc được buff → không bấm 446; chết; ô tắt (GUI không gọi). Giả lập cũ vẫn đạt; build GUI file riêng 0 lỗi.

## 6. THAY ĐỔI theo Sandy 18/12 17:09 (thay mục 2-4 ở trên)
Sandy: "Kiểu iAuto, để ở ô trên (menu Thiết lập), bỏ qua auto mặc định Thủy Độn; có acc Tinh Túc thì mới có tác dụng với ô đó, và nếu không để Thủy Độn thì cũng không có tác dụng."
- **GUI**: KHÔNG có ô/số trong nhóm Phục hồi. Thêm mục menu tích được **Thiết lập > "Kinh Mạch Nghịch Hành (Tinh Túc)"** (`_mKMNH`, CheckOnClick, mặc định TẮT), đặt ngay sau "Tự bấm đồng ý chuyển cảnh" (trước dấu gạch), lưu chung như các mục menu khác (`menu.kmnh=0/1`, đọc lại khi nạp, đánh dấu dirty khi đổi). Tooltip: "Tinh Túc đang ở Thủy Độn: tự dùng Kinh Mạch Nghịch Hành (447) đổi máu lấy khí khi khí < 70% và máu > 70%. Nhân vật không phải Tinh Túc hoặc không ở Thủy Độn: không có tác dụng."
- Ngưỡng cố định khí < 70, máu > 70 (GUI truyền 70, 70).
- **Không bao giờ bấm Thủy Độn (446).** Bỏ hết phần tự bật / học icon.
- Áp cho mọi nhân vật; nhân vật chưa học 447 (không phải Tinh Túc): im lặng, không log, không làm gì (cache "không có 447" 60 s rồi kiểm lại).
- Nhận biết Thủy Độn: đọc buff (`GAutoAdapter.BuffList()`), có buff tooltip chứa "thủy độn"/"thuy don" → coi là đang Thủy Độn. Không đọc được buff hoặc không thấy chữ đó: vẫn thử 447 nhưng có chặn: 2 lần bấm khí không tăng → nghỉ 30 s (game tự từ chối khi không ở Thủy Độn). Log "khí không tăng..." tối đa 1 lần / 10 phút mỗi nhân vật. Lần đầu bật mỗi phiên, nếu đọc được buff thì log 1 lần danh sách buff (icon|tooltip rút gọn 40 ký tự) để Claude kiểm chữ nhận biết.
