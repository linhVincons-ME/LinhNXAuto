# Báo cáo SM-02d

## Tóm tắt
Đã hoàn tất cả 4 mục sửa theo `.ai/briefs/SM02d_hop_dich_tram_va_toa_do_0.md` và ghi changelog `46s` ở cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không chạy lệnh terminal, không commit.

## Chi tiết từng chỗ đã sửa (file:dòng)

### Sửa 1 — `lua/modules/mod_su_mon.lua`
- **`SafeTalk` (`lua/modules/mod_su_mon.lua:516-552`):**
  - Khi `ui.NpcDialogOpen()`:
    - Nếu `curSc ~= scene` -> `isOther = true`.
    - Nếu cùng scene mà `px == 0 and py == 0` -> không dùng khoảng cách; kiểm tra `ui.NpcOptions()`: có dòng `o.script == 990010` và không có dòng `o.script == sectScript` -> `isOther = true`, ngược lại để `Q.TalkAt` / `Q.TalkAtRaw` xử lý như cũ (trả `"OPEN"`).
    - Nếu cùng scene và khác `(0,0)` -> `ui.Dist(px, py, x, y) > ((near or 6) + 2)` thì `isOther = true`.
  - Trong nhánh `isOther`: dựng `npcG` (`raw` dùng `nameUtf8OrRaw`, không `raw` dùng `ui.ToGame(nameUtf8OrRaw)` khi khác `""`), gọi `GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, npcG)`; `m == "KET_CUNG"` -> `"KET_CUNG"`, `m ~= "ARRIVED"` -> `"DI_" .. tostring(m)`, tới nơi vẫn là hộp khác -> `"HOP_KHAC"`.
- **Kiểm tra các chỗ gọi `SafeTalk` / `TalkGiver`:**
  - `TalkGiver`: trả thẳng `r, npc` (giữ nguyên `"DI_..."`).
  - `Accept`: `if r ~= "OPEN" then return "SM_NHAN_" .. r end` (không tính lỗi, không tăng `st.tries`).
  - `ReturnQuest`: `if r ~= "OPEN" then return "SM_TRA_" .. r end` (không tính lỗi, không tăng `st.retTries`).
  - `WorkType1`: trả `"WAIT"` trong hàng đợi khi `r` là `"DI_..."` (không tăng `qs.buyTries`).
  - `WorkType2`: trả `"SM_DUA_THU_" .. r` (không tăng `qs.talkTries`).
  - `WorkFuBen`: trả `"SM_FB_" .. r` (không tăng `qs.fbTries`).
  - `WorkType5`: trả `"SM_BAT_THU_DI_" .. r` (không tính lỗi, không tăng bộ đếm).
  - `WorkType0`: trả `"SM_KHO_" .. r` (không tính lỗi).

### Sửa 2 — `lua/modules/mod_su_mon.lua` & `lua/gauto_adapter.lua`
- **`lua/modules/mod_su_mon.lua:1357` (`ModSuMon.Step`):** thêm `if GAutoAdapter then GAutoAdapter.MySect = sect end` ngay sau khi kiểm tra `sect = Q.MySectMap()` hợp lệ.
- **`lua/gauto_adapter.lua:269-271`:** thêm `GAutoAdapter.MySect = GAutoAdapter.MySect or nil` và `GAutoAdapter._edgeLogKey = nil`.
- **`lua/gauto_adapter.lua:272-406` (`GAutoAdapter.GetEdges`):**
  - Khi `useDT` bật, lấy `my` theo thứ tự: `GAutoAdapter.MySect` (`"MySect"`) -> `KLQuest.MySectMap()` trong `pcall` (`"KLQuest"`) -> `Player:GetData("MEMPAI")` trong `pcall` tra `KLQuest.MENPAI_MAP` (`"MEMPAI"`), không có thì `"khong ro"`.
  - Giữ biến `hasMv` đánh dấu có thực sự chèn cạnh `mv` hay không.
  - Xác nhận lại thứ tự BFS: vòng chèn cạnh `mv b>my` (khi `my and GAutoAdapter.MON_PHAI[my]` và không nằm trong `_dt.bad`) nằm **trước** vòng chèn cạnh `mp sc>b` / `mp b>sc`, nên cùng số bước BFS sẽ ưu tiên `mv`.
  - Khi `useDT` bật và `GAutoAdapter._edgeLogKey ~= key`, log 1 dòng: `"Dich tram: phai cua minh = <my|nil> (nguon <MySect|KLQuest|MEMPAI|khong ro>), canh mv <co|khong>"` (không log mỗi tick).

### Sửa 3 — `lua/gauto_adapter.lua`
- **`lua/gauto_adapter.lua:1306` (`UseDichTram`):** reset `D.pos0LogKey = nil` khi đổi `key` hoặc quá 180 s.
- **`lua/gauto_adapter.lua:1354-1400` (`UseDichTram`):**
  - Nếu `p.X == 0 and p.Y == 0`: bỏ nhánh `d > 3` / `TrackStuck`; log 1 lần mỗi `key` `"Dich tram: toa do doc (0,0), bo qua khoang cach, tim NPC truc tiep"`; tìm NPC qua `ui.NpcFind(ui.ToGame(c.name), c.x, c.y, 10)`; thấy thì đi thẳng xuống nhánh `ui.NpcTalk` như khi tới nơi; không thấy thì gọi `IssueRun(c.x, c.y, p.SceneID, nowMs, false)` và trả `"DT_DI"`.

### Sửa 4 — `lua/kl3d_ui_helpers.lua`
- **`lua/kl3d_ui_helpers.lua:562-617` (`_pos0Logged`, `ReadCoreSelfPos`, `KL3DUI.GetPos`):**
  - `ReadCoreSelfPos()` trả thêm giá trị thứ 3 là chuỗi thô `KL3D_SelfPos` (hoặc `"pcall_err:" .. tostring(raw)` nếu `pcall` lỗi, hoặc `nil` nếu không có hàm).
  - Trong `KL3DUI.GetPos()`: nếu `cx, cy` khác 0 và `fixed == true` -> trả `cx, cy`. Ngược lại đọc `rx, ry = ReadOldPos()`. Nếu `cx, cy` khác 0 (tức `fixed == false`) và `rx == 0 and ry == 0` -> trả `cx, cy` của Core.
  - Nếu kết quả cuối có `math.abs(rx) < 0.5 and math.abs(ry) < 0.5` và chưa log scene đó (`KL3DUI._pos0Logged[sc]`) -> đọc `Player:GetPos()` thô trong `pcall` riêng và log đúng định dạng:
    `"GetPos (0,0) map <sc>: Core='<raw>' fixed=<true/false> Player:GetPos=<a>,<b> scale=<COORD_SCALE> loi=<err>"`.

### Changelog
- Đã thêm mục `46s` vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

## Kiểm tra Lua 5.0.1 (rà soát thủ công)
- Đã rà soát 3 khối code sửa trong `mod_su_mon.lua`, `gauto_adapter.lua`, `kl3d_ui_helpers.lua`:
  - Không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, biến `L[`, dấu backslash trong chuỗi.
  - Đóng mở `if/elseif/else/end`, `for/end`, `function/end` cân đối.
  - Tất cả log mới là ASCII không dấu.
- **Chưa chạy biên dịch (`luac`)** do yêu cầu không chạy lệnh terminal; cần kiểm tra biên dịch bằng `LuaPlus.dll` và thử lại trong game.

## CAU HOI CHO CLAUDE
1. **Đổi nhân vật cùng cửa sổ game:** Hiện `GAutoAdapter.MySect` chỉ được gán trong `ModSuMon.Step` khi Sư Môn đang bật. Nếu người dùng đổi sang nhân vật khác phái rồi chạy module khác (không bật Sư Môn), `GAutoAdapter.MySect` vẫn giữ phái của nhân vật cũ. Có nên reset `GAutoAdapter.MySect = nil` trong `SwitchProfile` ở GUI hoặc mỗi lần `OnSceneChanged`/kiểm `Player:GetName()` không?
2. **`WorkType1` trong `Q.Queue`:** Khi `SafeTalk` trả `"DI_..."`, `WorkType1` trả `"WAIT"` trong hàng đợi (`kl_quest.lua` giới hạn `qWait > 150` ≈ 60 s). Nếu đi bộ/dịch trạm lâu hơn 60 s, hàng đợi sẽ tự bỏ lượt rồi khởi động lại (không tăng `buyTries`). Hiện giữ nguyên theo brief; nếu cần thì cân nhắc xử lý ngoài `Q.Queue`.
3. **Chuỗi trạng thái `WorkType5`:** `WorkType5` nối `"SM_BAT_THU_DI_" .. r` nên khi `r` là `"DI_..."` sẽ ra `"SM_BAT_THU_DI_DI_..."` (chỉ là nhãn hiển thị, không ảnh hưởng logic).
4. **Cạnh `mv` ở log 16:23:** Bản chạy thật trước đó cần xác nhận đã nạp lại `gauto_adapter.lua` bản 46r hay chưa; log mới `"Dich tram: phai cua minh = ..."` và `"GetPos (0,0) map ..."` sẽ cho biết ngay nguyên nhân gốc ở lần thử tiếp theo.
