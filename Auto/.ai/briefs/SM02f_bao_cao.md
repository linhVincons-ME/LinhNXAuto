# Báo cáo SM-02f: Q Sư Môn loại 6 — bấm điểm -> "Đang thao tác" -> bảng Vật phẩm -> Nhặt hết

Chỉ sửa `lua/modules/mod_su_mon.lua` (không chạy lệnh terminal, không sửa file khác, không commit).

## Các thay đổi (`lua/modules/mod_su_mon.lua`)

| Mục brief | Vị trí (`file:dòng`) | Nội dung |
|---|---|---|
| Hàm phụ ghi nhận miss + kiểm `gBadSid` | `lua/modules/mod_su_mon.lua:1358-1384` | Tách `RecordGatherMiss(qs, defId, pk)` dùng chung cho miss ở `THAO_TAC` (3 s không state 8 / không bảng) và `DEM` (túi không tăng): 2 `sid` khác nhau cùng `d0` hụt khi chưa biết `GatherType` => `ModSuMon.GatherBad[defId][d0] = true`; xoá `lastAt`, nếu `nearMs >= 15000` => thêm `gBadSid[sid]`. |
| Máy trạng thái `qs.gPick` (`THAO_TAC` -> `BANG` -> `DEM`) | `lua/modules/mod_su_mon.lua:1438-1529` | Không ra lệnh chạy, không lên ngựa, không bật auto train; luôn trả `"SM_TT_NHAT"` hoặc `"SM_TT_CHO"`. |
| Phase `"THAO_TAC"` | `lua/modules/mod_su_mon.lua:1447-1477` | Thấy `ui.LootOpen() == true` => chuyển ngay sang `"BANG"` (chạy luôn khối `"BANG"` cùng tick). Thấy `actState == 8` => đặt `saw8 = true`, tối đa 15 s thì sang `"DEM"`. Đã `saw8` mà hết 8 => ghi `end8At`, chờ 3 s không thấy bảng (hoặc quá 15 s từ `pk.at`) => sang `"DEM"`. Chưa `saw8` và quá 3 s đầu không bảng => log `[SM] nhat sid=... => tui <cnt0> -> <cnt>`, xoá `gPick`, gọi `RecordGatherMiss`. |
| Phase `"BANG"` | `lua/modules/mod_su_mon.lua:1479-1499` | Bảng đóng => sang `"DEM"` (`demAt = nowMs`). Bảng mở => gọi `ui.PickAll()` tối đa 1 lần / 1 s, tối đa 3 lần (lần 3 xong chờ 1 s rồi sang `"DEM"`). |
| Phase `"DEM"` | `lua/modules/mod_su_mon.lua:1501-1522` | Chờ 1.5 s (`nowMs - pk.demAt < 1500`) rồi đếm `cnt` (đã gọi `CountBagByDefId(defId)` đầu `WorkType6`). Log `[SM] nhat sid=... => tui <cnt0> -> <cnt>`, xoá `gPick`. `cnt > pk.cnt0` => lưu `ModSuMon.GatherType[defId] = pk.d0`, log `[SM] hoc ma diem thu thap ...`, xoá `gMiss[d0]` và `gTarget`. Không tăng => gọi `RecordGatherMiss`; nếu `lootOpen` và có `ui.LootClose` thì `pcall(ui.LootClose)` (đã kiểm `lua/kl3d_ui_helpers.lua`, hiện chưa có hàm đóng bảng Vật phẩm nên bỏ qua an toàn). |
| Log danh sách R mỗi 60 s khi `sid` đổi | `lua/modules/mod_su_mon.lua:1541-1577` | Dùng `qs.gMapLog = { count, lastAt, lastSig, lastMap }`. Log lần đầu vào map có `R`, và log lại khi cách lần trước `>= 60000 ms` và danh sách `sid` (đã `table.sort`) thay đổi; tối đa 10 lần mỗi Q. |
| Bỏ lọc `abil`, chỉ xếp ưu tiên | `lua/modules/mod_su_mon.lua:1579-1604` | Khi chưa biết `knownD0`: bỏ điều kiện `t.abil <= 0`, chỉ loại `badMap[t.d0]`. Xếp `prio = 0` (`abil <= 0`) trước `prio = 1` (`abil > 0`), cùng mức ưu tiên lấy khoảng cách gần nhất. Khi đã biết `knownD0`: lọc `t.d0 == knownD0`, lấy gần nhất. |
| Đồng hồ 15 s bỏ điểm (`gBadSid`) | `lua/modules/mod_su_mon.lua:1442-1444`, `1606-1641`, `1689-1691` | Đổi `qs.gTarget` sang `{ sid, nearMs = 0, lastAt = nil }`. Không tính khi `bestD > 2.5` (xoá `lastAt = nil`). Dừng khi có `qs.gPick` (xoá `lastAt = nil` cả khi `KL3D_TripperActive` trả `"OK"` lẫn trong `gPick`). Chỉ cộng `nearMs` khi đứng `<= 2.5` và chưa có `gPick`; đủ 15000 ms thì thêm `gBadSid`. |
| Log bấm điểm & khởi tạo `qs.gPick` | `lua/modules/mod_su_mon.lua:1653-1694` | Log `[SM] bam diem sid=%d d0=%d a=%d (%.1f,%.1f) => %s` (riêng `BUSY` giãn log tối thiểu 2 s tránh spam). Khi `"OK"` khởi tạo `qs.gPick = { sid, d0, cnt0, at, phase = "THAO_TAC", saw8 = false, end8At = nil, pickCount = 0, lastPickAt = nil, demAt = nil }`. Bỏ log lỗi trùng `gErrSid` cũ. |

## Kiểm tra cú pháp Lua 5.0.1 (rà tay)
- Không chạy terminal theo yêu cầu, nên chưa chạy `luac` 5.0.1 / giả lập.
- Đã rà toàn bộ phần sửa (`1358-1694`):
  - Không dùng `#`, toán tử `%` (chỉ dùng `%d`, `%.1f`, `%s` trong `string.format`), `string.gmatch`/`string.match`, `...`, `s:method()`, `L[`, dấu `\` trong chuỗi.
  - Dùng `table.getn`, `table.sort`, `table.concat`, `table.insert`, `pcall`.
  - Đã đối chiếu cân đủ `if`/`elseif`/`else`/`for`/`function`/`end`.
  - Chưa chạy kiểm thử trong game.

## CAU HOI CHO CLAUDE
1. **Hàm đóng bảng Vật phẩm (`LootPacket_Env`)**: trong `lua/kl3d_ui_helpers.lua` hiện chỉ có `KL3DUI.LootOpen()` (đọc `EnvVisible("LootPacket_Env") == true`) và `KL3DUI.PickAll()`, **chưa có** hàm đóng bảng. Code hiện gọi `if lootOpen and ui.LootClose then pcall(ui.LootClose) end` (an toàn, bỏ qua khi chưa có). Claude có muốn thêm `KL3DUI.LootClose()` (dùng `LootPacket_Env.this:Hide()` giống `NpcClose` / `ShopClose`) ở đợt sau không?
2. **Bấm hụt lặp lại trên cùng 1 `sid`**: vì đồng hồ `gTarget.nearMs` không chạy khi đang chạy tới (`> 2.5`) và dừng khi có `qs.gPick` (gồm cả lúc `TripperActive` trả `"OK"` và xoá `lastAt = nil`), nếu một `sid` luôn trả `"OK"` nhưng luôn miss ở `THAO_TAC` (3 s) hoặc `DEM` (không tăng túi) thì `nearMs` gần như bằng `0` và sẽ lặp trên đúng `sid` đó (đặc biệt khi đã biết `GatherType` hoặc map chỉ có 1 điểm `R`) tới hết hạn 20 phút. Có nên thêm bộ đếm số lần miss theo `sid` (ví dụ `miss >= 3 => gBadSid[sid] = true`) không?
3. **Log `BUSY` của `KL3D_TripperActive`**: hiện mình giãn log `BUSY` tối thiểu 2 s/lần để tránh spam khi server/core trả `BUSY` liên tục; mọi kết quả khác (`OK`, `NOTFOUND`, `BADTYPE`, `ERR`, ...) đều log mỗi lần bấm. Nếu muốn log cả mọi lần `BUSY` thì bỏ khối `shouldLogClick`.
4. **Changelog 46u**: chưa sửa `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` vì brief chỉ cho sửa `lua/modules/mod_su_mon.lua`. Nhờ Claude cập nhật mục `46u` sau khi kiểm tra `luac`/giả lập.
