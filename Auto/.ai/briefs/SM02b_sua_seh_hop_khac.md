# Brief agy 46q (số tạm): SM-02b sửa lỗi chạy thật 19/12 16:12

Log Sandy (ZzHàNhizZ, Tinh Túc): `CANH BAO C++ SEH trong Lua Step: 0xE06D7363` lặp 2 lần/giây ~12 s, sau đó `Sư Môn: NPC không có dòng nhận Q (lần 1/2). Các dòng: 0:-1,-1 #{XIYU_20071228_01} / 1:990010,1000 Quay về môn phái / ... / 7:990010,1011 Đi đến các môn phái`, rồi `Dich tram mp1>16: DT_DI`.

Nguyên nhân (Claude):
- A. Hộp thoại đang mở là của NPC Dịch trạm (script 990010) do code đi đường mở. `KLQuest.TalkAt` thấy có hộp mở là trả "OPEN" ngay, nên `Accept` coi đó là NPC giao Q, đọc chữ rồi đóng hộp của code đi đường.
- B. `ReadDialogText` (mod_su_mon.lua ~dòng 181) gọi `ModQBang._ReadQuestWindowText`, hàm này gọi `DataPool:GetMissionInfo_Text()` KHÔNG tham số → game ném C++ SEH ngoài pcall (cùng loại lỗi đã ghi: gọi hàm game thiếu tham số). Mỗi lượt có hộp mở là sập Step.

Chỉ sửa `lua/modules/mod_su_mon.lua`, `src/KL3DAuto.Gui/MainForm.cs`, changelog:
1. `ReadDialogText`: bỏ hẳn lời gọi `ModQBang._ReadQuestWindowText`; chỉ dùng `Q.OptionsText()`. Ghi chú 1 dòng lý do (SEH 0xE06D7363, 19/12). Không gọi bất kỳ `GetMissionInfo_*` nào.
2. Thêm `local function SafeTalk(x, y, scene, nameUtf8OrRaw, raw, nowMs, key, near)`: nếu `U().NpcDialogOpen()` và (`U().GetScene() ~= scene` hoặc khoảng cách tới (x,y) > (near or 6) + 2) → trả `"HOP_KHAC"`, KHÔNG đóng hộp (để code đi đường tự xử lý). Ngược lại gọi `Q.TalkAt` (raw = false) hoặc `Q.TalkAtRaw` (raw = true) như cũ. Thay cả 6 chỗ gọi `Q.TalkAt` / `Q.TalkAtRaw` trong file (dòng ~501, 804, 865, 1005, 1047 và TalkGiver).
3. `TalkGiver`: khi "OPEN" mà KHÔNG có dòng nào `o.script == SECT script` VÀ có dòng `o.script == 990010` → trả `"HOP_KHAC"`, không đóng hộp, không tính lần nhận hụt / trả hụt. Các nhánh nhận `r ~= "OPEN"` vẫn trả `SM_NHAN_<r>` / `SM_TRA_<r>` như cũ.
4. Đếm vòng/ngày theo nhân vật: lấy tên bằng `pcall(function() return Player:GetName() end)`; lưu `ModSuMon.Mem.byChar[ten] = { day = , rounds = }` thay cho `Mem.day/dayRounds` dùng chung. Không đọc được tên → dùng khoá "?".
5. `MainForm.cs` `IdleWhitelistPrefixes` (~dòng 5826): thêm `"SM_CHO_15_PHUT",  // mod_su_mon.lua: chờ khung 15 phút sau hủy Q / server từ chối`.
6. Changelog cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: `### 46q. [SM-02b] Sư Môn: sửa SEH 0xE06D7363 và nhầm hộp thoại Dịch trạm (19/12/2026)`.

Quy tắc như brief SM02 (Lua 5.0.1, C# .NET 4.0, không terminal, không commit). Báo cáo: `.ai/briefs/SM02b_bao_cao.md`.
