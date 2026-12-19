# Báo cáo SM-02c (46r): Dịch trạm "Quay về môn phái"

## Tóm tắt
Đã làm đúng theo brief `.ai/briefs/SM02c_quay_ve_mon_phai.md`. Chỉ sửa 2 file:
- `lua/gauto_adapter.lua`
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`

Không chạy lệnh terminal, không commit.

## Chi tiết thay đổi

### 1. `lua/gauto_adapter.lua`
1. **`GAutoAdapter.GetEdges()` — lấy môn phái và cập nhật khoá cache (`key`):**
   - Khi `useDT` bật, gọi `KLQuest.MySectMap()` trong `pcall` (có kiểm tra `KLQuest` và `type(KLQuest.MySectMap) == "function"`).
   - Thêm `"MV" .. tostring(my or "")` vào khoá cache `key` để khi đổi nhân vật (khác môn phái hoặc chưa gia nhập phái) thì cache cạnh được tạo lại.
2. **`GAutoAdapter.GetEdges()` — thêm cạnh `"mv" .. b .. ">" .. my`:**
   - Trong khối `if useDT then` thứ hai, đặt **trước** vòng `for sc, np in pairs(GAutoAdapter.MON_PHAI) do` (tạo `mp sc>b` và `mp b>sc`).
   - Khi `my and GAutoAdapter.MON_PHAI[my]`: với mỗi thành `b, dts` trong `GAutoAdapter.DICH_TRAM`, nếu chưa có `GAutoAdapter._dt.bad["mv" .. b .. ">" .. my]`, chèn cạnh:
     ```lua
     { mapid = b, gateposx = dts[1].x, gateposy = dts[1].y, tomapid = my, gatetype = "mp", cands = dts,
         destName = "Quay về môn phái", dtOpt = 1000, mapname = GAutoAdapter.CITY_NAME[b],
         tomapname = (KLMapGraph and KLMapGraph.Scenes and KLMapGraph.Scenes[my]) or tostring(my),
         label = "Dich tram -> ve mon phai", badKey = bk }
     ```
   - Không có trường `menu`, để BFS cùng số bước ưu tiên cạnh này trước cạnh menu cũ `mp b>my`.
3. **`GAutoAdapter.UseDichTram()` và `GAutoAdapter.MoveTo()` — tách khoá `badKey`:**
   - Trong `UseDichTram`: đổi `local key = tostring(hop.gatetype) .. hop.mapid .. ">" .. hop.tomapid` thành `local key = hop.badKey or (tostring(hop.gatetype) .. hop.mapid .. ">" .. hop.tomapid)`. Như vậy `D.key`, `D.bad[key]`, `D.pending.key`, `TrackStuck`, `D.earlyTried` đều tách riêng giữa `"mvB>S"` và `"mpB>S"`.
   - Trong `MoveTo` (log khi trạng thái dịch trạm đổi): dùng `(hop.badKey or (tostring(hop.gatetype) .. hop.mapid .. ">" .. hop.tomapid))` để log nhất quán (`Dich tram mvB>S: ...`).
   - Không sửa khối bấm dòng ưu tiên 1 (`o.script == 990010 and o.opt == hop.dtOpt`).
4. **Log khi bấm dòng cạnh mới:**
   - Khi `hop.badKey and string.sub(hop.badKey, 1, 2) == "mv"`, ghi đúng mẫu:
     `Dich tram mvB>S: bam 'Quay ve mon phai'`
   - Các cạnh khác giữ nguyên log cũ.

### 2. `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- Thêm mục `### 46r. [SM-02c] Dịch trạm: cạnh "Quay về môn phái" (990010/1000) về thẳng môn phái của mình (19/12/2026)` ở cuối file.

## Kiểm tra thủ công Lua 5.0.1
- Không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, backslash trong chuỗi.
- Không chạy lệnh terminal theo yêu cầu brief — chờ biên dịch bằng `LuaPlus.dll` và kiểm thử trong game.

## CAU HOI CHO CLAUDE
1. **Cùng NPC Lý Thừa Phong khi kẹt đường:** Trong log 16:18, `mp1>16` hỏng vì kẹt đường khi đi tới Dịch trạm `(111,160)`. Vì `mv1>16` và `mp1>16` đều đi tới cùng toạ độ `(111,160)`, khi nhân vật thực sự kẹt đường tới `(111,160)` thì `mv1>16` sẽ hỏng trước rồi Auto rơi sang `mp1>16` và thử đi lại `(111,160)` thêm 1 lần trước khi bỏ cả hai để đi vòng Đại Lý (đúng với yêu cầu tách `badKey`). Nếu muốn tránh thử lại cùng NPC khi nguyên nhân hỏng là `ket duong`, có thể cân nhắc xử lý riêng trong brief sau.
2. **Hành vi dự phòng trong `UseDichTram` khi thiếu `990010/1000`:** Nếu hội thoại cấp 1 của NPC dịch trạm vì lý do nào đó không có `990010/1000`, ưu tiên 2 theo chữ (`"Quay về môn phái"`) sẽ không khớp vì `"môn phái"` nằm trong `DT_NEVER_KEYS` (điều này cũng giúp không bấm nhầm `"Đi đến các môn phái"`). Sau đó nếu không có menu con khác khớp `DT_MENU_KEYS` thì `DtNext` sẽ đánh dấu `bad["mvB>S"] = true` và tự chuyển sang cạnh `mpB>S` cũ. Nếu có bản game nào hiển thị dòng phụ khớp `DT_MENU_KEYS` không chứa `"môn phái"`, Auto có thể bấm nhầm tối đa 2 lần trước khi bỏ cạnh.
