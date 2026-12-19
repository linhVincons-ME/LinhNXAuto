# Brief agy 46r (số tạm): SM-02c dịch trạm "Quay về môn phái"

Log Sandy 19/12 16:12 (Tô Châu, Dịch trạm Lý Thừa Phong) có dòng cấp 1: `1:990010,1000 Quay về môn phái`, `7:990010,1011 Đi đến các môn phái`. Log 16:18: cạnh `mp1>16` (Tô Châu → Tinh Túc qua menu "Đi đến các môn phái") hỏng (kẹt đường), Auto bỏ cạnh và đi vòng qua Đại Lý.

Chỉ sửa `lua/gauto_adapter.lua` (+ changelog SUA_LOI/THAY_DOI_VA_SUA_LOI.md):
1. Trong `GAutoAdapter.GetEdges()`, khối `if useDT then` thứ hai (môn phái <-> 3 thành), TRƯỚC vòng tạo cạnh `"mp" .. b .. ">" .. sc`: thêm cạnh riêng cho MÔN PHÁI CỦA MÌNH: lấy `my` = `KLQuest.MySectMap()` (gọi trong pcall, KLQuest có thể nil). Nếu `my` và `GAutoAdapter.MON_PHAI[my]`: với mỗi thành b trong `DICH_TRAM`, nếu không `GAutoAdapter._dt.bad["mv" .. b .. ">" .. my]` thì thêm `{ mapid = b, gateposx = dts[1].x, gateposy = dts[1].y, tomapid = my, gatetype = "mp", cands = dts, destName = "Quay về môn phái", dtOpt = 1000, mapname = CITY_NAME[b], tomapname = tên scene my, label = "Dich tram -> ve mon phai", badKey = "mv" .. b .. ">" .. my }` (KHÔNG có trường `menu`). Đặt cạnh này vào list TRƯỚC các cạnh `mp b>sc` để BFS cùng số bước chọn nó trước.
2. Khoá cache cạnh (`key` đầu hàm) thêm `my` để đổi nhân vật thì tạo lại cạnh.
3. Trong `UseDichTram` / chỗ đánh dấu cạnh hỏng (`DtNext` / `_dt.bad[...]`): nếu khoá đang tạo từ `"mp" .. mapid .. ">" .. tomapid` thì dùng `hop.badKey` khi có, để cạnh "Quay về môn phái" hỏng không làm hỏng cạnh menu cũ và ngược lại. Chỗ bấm dòng ưu tiên 1 (`o.script == 990010 and o.opt == hop.dtOpt`) đã đúng cho opt 1000, không sửa.
4. Log khi dùng cạnh mới: `Dich tram mvB>S: bam 'Quay ve mon phai'`.
5. Changelog cuối file: `### 46r. [SM-02c] Dịch trạm: cạnh "Quay về môn phái" (990010/1000) về thẳng môn phái của mình (19/12/2026)`.

Quy tắc: Lua 5.0.1 (không #, %, gmatch/match, ..., s:method(), backslash trong chuỗi), không chạy terminal, không commit. Báo cáo vào `.ai/briefs/SM02c_bao_cao.md`.
