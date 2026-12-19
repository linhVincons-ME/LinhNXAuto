# Báo cáo SM-02b (46q): sửa SEH 0xE06D7363 và nhầm hộp thoại Dịch trạm

Không chạy lệnh terminal, không commit, không đụng `bin/` theo đúng yêu cầu brief.

## Các thay đổi đã thực hiện

1. **`ReadDialogText` (`lua/modules/mod_su_mon.lua:203-206`)**
   - Bỏ hẳn lời gọi `ModQBang._ReadQuestWindowText`.
   - Chỉ trả `Q.OptionsText()`, kèm ghi chú 1 dòng lý do SEH `0xE06D7363` (19/12). Không gọi bất kỳ `GetMissionInfo_*` nào.

2. **`SafeTalk` và thay toàn bộ chỗ gọi `Q.TalkAt` / `Q.TalkAtRaw` (`lua/modules/mod_su_mon.lua`)**
   - Thêm `SafeTalk(x, y, scene, nameUtf8OrRaw, raw, nowMs, key, near)` tại dòng `516-528`: khi `U().NpcDialogOpen()` và (`U().GetScene() ~= scene` hoặc `U().Dist(px, py, x, y) > ((near or 6) + 2)`) thì trả `"HOP_KHAC"` và không đóng hộp thoại; ngược lại gọi `Q.TalkAtRaw` (`raw = true`) hoặc `Q.TalkAt` (`raw = false`).
   - Đã thay cả **5** chỗ gọi thực tế trong file (`TalkGiver` chính là chỗ gọi dòng ~501 cũ):
     - `TalkGiver`: dòng `532` (`raw = false`)
     - `WorkType1`: dòng `845` (`raw = true`, `near = 4`)
     - `WorkType2`: dòng `906` (`raw = true`, `near = 6`)
     - `WorkFuBen`: dòng `1046` (`raw = true`, `near = 6`)
     - `WorkType5`: dòng `1088` (`raw = false`, `near = 6`)
   - Lưu ý: brief ghi "cả 6 chỗ gọi ... (dòng ~501, 804, 865, 1005, 1047 và TalkGiver)", nhưng rà toàn bộ file `mod_su_mon.lua` chỉ có 5 chỗ (`501` cũ nằm bên trong `TalkGiver`).

3. **`TalkGiver` lọc hộp thoại Dịch trạm (`lua/modules/mod_su_mon.lua:530-548`)**
   - Khi `r == "OPEN"`, duyệt `U().NpcOptions()`: nếu KHÔNG có dòng nào `o.script == sectScript` VÀ có dòng `o.script == 990010` thì trả `"HOP_KHAC", nil`, không đóng hộp, không tính nhận hụt / trả hụt.
   - Các nhánh `r ~= "OPEN"` ở `Accept`, `ReturnQuest`, `WorkType0` vẫn trả `SM_NHAN_<r>`, `SM_TRA_<r>`, `SM_KHO_<r>` như cũ.

4. **Đếm vòng/ngày theo nhân vật (`lua/modules/mod_su_mon.lua:77, 103-149`)**
   - Thêm `CharKey()` gọi `pcall(function() return Player:GetName() end)` (trim; lỗi/rỗng trả `"?"`) và `CharRec()` khởi tạo `ModSuMon.Mem.byChar[k] = { day = nil, rounds = 0 }`.
   - `SyncDay`, `CurrentRounds`, `AddRound` đọc/ghi `ModSuMon.Mem.byChar[ten]` thay cho `Mem.day` / `Mem.dayRounds` dùng chung. Cập nhật chú thích dòng `77`.

5. **Whitelist đứng im (`src/KL3DAuto.Gui/MainForm.cs:5869`)**
   - Thêm `"SM_CHO_15_PHUT",     // mod_su_mon.lua: chờ khung 15 phút sau hủy Q / server từ chối` vào `IdleWhitelistPrefixes`.

6. **Changelog (`SUA_LOI/THAY_DOI_VA_SUA_LOI.md:2995-3004`)**
   - Thêm mục `### 46q. [SM-02b] Sư Môn: sửa SEH 0xE06D7363 và nhầm hộp thoại Dịch trạm (19/12/2026)` ở cuối file.

## Kiểm tra thủ công

- **Lua 5.0.1:** Không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, backslash trong chuỗi, biến `L[`. `Player:GetName()` bọc `pcall` theo đúng mẫu các hàm `Player:*` khác trong file.
- **C# .NET 4.0:** Chỉ thêm 1 chuỗi hằng vào mảng `IdleWhitelistPrefixes`.
- **Chưa chạy:** biên dịch LuaPlus / build GUI / thử trong game (do brief cấm chạy terminal).

## Điểm lưu ý cho Claude

- `ModSuMon.VER` giữ nguyên `"SM-02 (19/12)"` vì brief không yêu cầu đổi.
- Chưa thêm `"SM_NHAN_HOP_KHAC"` / `"SM_TRA_HOP_KHAC"` vào `IdleWhitelistPrefixes` (không có trong brief); hộp thoại khác thường chỉ thoáng qua khi code đi đường đang dùng Dịch trạm.
