# Báo cáo SM-02e: Q Sư Môn loại 6 (thu thập 5 món) = nhặt vật phẩm trên map phái

Ngày: 19/12/2026 | Changelog: `46t` (cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`)
Phạm vi: chỉ sửa `lua/modules/mod_su_mon.lua` (không sửa `kl3d_ui_helpers.lua`, không sửa `MainForm.cs`, không sửa DLL, không chạy lệnh terminal, không commit).

## 1. Tóm tắt thay đổi

Bỏ hoàn toàn đường gọi `Q.Fight` (đánh quái) khỏi `WorkType6`. Thay bằng vòng nhặt vật phẩm `kind == "R"` qua `KL3D_ListTrippers` / `KL3D_TripperActive` / `KL3D_ActionState` theo đúng luồng `Class106.method_428` (`TimDo`) của iAuto và học mã loại `d0` theo từng `itemId` (`m.v6`).

## 2. Chi tiết từng chỗ sửa (`file:dòng`)

Tất cả thay đổi mã nguồn nằm trong `lua/modules/mod_su_mon.lua`:

- **`lua/modules/mod_su_mon.lua:71-79`**
  - Đánh dấu `-- không dùng từ 46t` ở `ModSuMon.NM_GATHER_MAP`.
  - Thêm bảng nhớ bền (sống qua các Q, không bị xoá trong `ModSuMon.Reset()`):
    - `ModSuMon.GatherType = ModSuMon.GatherType or {}` (`[itemId] = d0` tốt).
    - `ModSuMon.GatherBad = ModSuMon.GatherBad or {}` (`[itemId][d0] = true` sai).
- **`lua/modules/mod_su_mon.lua:657-662`** (`ClassifyQuest`)
  - Bổ sung 3 cụm từ khoá dự phòng của iAuto khi `v1 <= 0` cho loại 6: `"tìm điểm chỉ dẫn màu vàng"`, `"tìm được điểm nhắc nhở màu vàng"`, `"tìm điểm chỉ thị màu vàng"` (cạnh 2 cụm cũ `"tìm và thu thập"`, `"điểm nhắc nhở màu vàng"`).
- **`lua/modules/mod_su_mon.lua:1194-1210`** (`ExtractGatherMob`)
  - Đánh dấu `-- không dùng từ 46t`; không còn được gọi từ `WorkType6`.
- **`lua/modules/mod_su_mon.lua:1212-1333`** (các hàm helper nội bộ cho loại 6, đặt trong `mod_su_mon.lua` để không cần đụng `kl3d_ui_helpers.lua`):
  - `VASCII` (dòng 1213-1221): bảng chuyển 67 byte VISCII chữ thường có dấu sang ASCII không dấu (đối chiếu khớp đủ 67 cặp của `VLOW` / 134 cặp của `U2V` trong `lua/kl3d_ui_helpers.lua`, dùng khoá số nên không có backslash).
  - `FoldMapName(s)` (dòng 1223-1239): `KL3DUI.GL` -> bỏ dấu qua `VASCII` -> trim, bỏ số cuối, gộp khoảng trắng.
  - `ExtractGatherItemName(memo)` (dòng 1241-1253): lấy phần sau `#G` (tới `#G` kế hoặc `#W`); nếu có `#u...#u` thì lấy tên bên trong, ngược lại bỏ `{...}`, `#a[a-zA-Z]`, `#[a-zA-Z]` và trim.
  - `ResolveGatherMap(memo, sect)` (dòng 1255-1296): tìm chữ `tại` (VISCII chữ thường) -> lấy chữ giữa `#Y` và `#W` sau đó -> so với `FoldMapName(KLQuest.SceneName(sc))` cho `sc = 9..17` (ưu tiên khớp đúng, dự phòng khớp chứa khi không rỗng); không đọc được thì trả `sect`.
  - `ListGatherTrippers()` (dòng 1298-1332): gọi `pcall(KL3D_ListTrippers)`, tách `;` rồi `,`, chỉ giữ `kind == "R"` (`f[2] == "R"`, `table.getn(f) >= 5`), đọc `sid, kind, x, y, abil, d0 (f[6]), d1 (f[7])`.
  - `ReadActionState()` (dòng 1334-1339): bọc `pcall(KL3D_ActionState)`, thiếu/lỗi trả `-1`.
  - `AutoMountEnabled()` (dòng 1341-1344): kiểm `ModKyNangSong.Config.UseMount == true` hoặc `GAutoAdapter.Config.RideDist > 0`.
  - `RandInt(a, b)` (dòng 1346-1352): bọc `math.random(a, b)` an toàn (hoán đổi nếu `a > b`, trả `a` nếu `a == b`).
- **`lua/modules/mod_su_mon.lua:1354-1599`** (`WorkType6`)
  - Giữ kiểm đủ 5 món (`cnt >= 5`) hoặc `m.done` -> `ReturnQuest(sect, m, 6, nowMs)` và giới hạn 20 phút không tăng món -> `AbandonOrStop(..., "THU_THAP_QUA_20_PHUT", ...)` (dòng 1360-1370).
  - Xác định map và tên vật 1 lần theo Q (`qs.gTargetMap`, `qs.gItemName`), log 1 lần `Log("[SM] thu thap ", showName .. " x5 tai map " .. tostring(qs.gTargetMap))` (dòng 1372-1380; truyền `showName` ở tham số `raw` để không bị `ToGame` làm hỏng chữ VISCII từ game).
  - Chưa ở `targetMap`: tắt auto train, xoá `gTarget`/`gPick`, gọi `GAutoAdapter.MoveTo` tới NPC giao Q (nếu `targetMap == sect`) hoặc tâm `SECT_BY_SC[targetMap].area[1]`, trả `"SM_TT_DI_MAP"` (dòng 1385-1403).
  - Chờ sau khi bấm (`qs.gPick`): khi `actState == 8` hoặc `< 8000 ms` -> trả `"SM_TT_CHO"`, không làm gì khác. Sau 8 s và hết `actState == 8`:
    - `cnt > pk.cnt`: học `ModSuMon.GatherType[defId] = pk.d0`, log `"[SM] hoc ma diem thu thap <defId> = <d0>"`, xoá `qs.gMiss[pk.d0]` và `qs.gTarget` (dòng 1416-1422).
    - Không tăng: khi `GatherType[defId] == nil`, đếm miss theo `pk.d0` trên 2 `sid` khác nhau (`rec.lastSid ~= pk.sid`); đạt 2 -> đặt `ModSuMon.GatherBad[defId][pk.d0] = true` và log `"[SM] bo ma diem thu thap sai <defId> d0=<d0>"` (dòng 1423-1438). Nếu `qs.gTarget` cùng `sid` đã quá 15 s -> cho vào `qs.gBadSid` và xoá `qs.gTarget` (dòng 1439-1447).
  - `actState == 8` (kể cả không có `qs.gPick`) -> trả `"SM_TT_CHO"` (dòng 1451-1453).
  - Lần đầu vào map thấy `R` (`nR > 0`): log 1 lần toàn bộ danh sách `R` (`sid, x, y, abil, d0, d1`), chia lô 8 mục/dòng để không tràn `GAutoAdapter.LogQ` (dòng 1465-1479).
  - Chọn ứng viên `R` gần nhất (bỏ `qs.gBadSid`): đã biết `GatherType[defId]` thì chỉ lấy `t.d0 == knownD0`; chưa biết thì lấy `t.abil <= 0` và chưa nằm trong `GatherBad[defId]` (dòng 1482-1501).
  - Có ứng viên:
    - Theo dõi `qs.gTarget = { sid, at }`, quá 15 s chưa nhặt được -> `qs.gBadSid[sid] = true`, xoá `gTarget`, log, trả `"SM_TT_TIM"` (dòng 1503-1514).
    - Cách `> 2.5`: tắt auto train, gọi `AutoRunToTarget(x, y, targetMap)` (dự phòng `GAutoAdapter.MoveTo`) tối đa 1 lệnh/1,5 s, trả `"SM_TT_TOI"` (dòng 1516-1527).
    - Tới nơi (`<= 2.5`): tắt auto train, đang cưỡi thì gọi `GAutoAdapter.Ride(false, nowMs)` (đang niệm trả `"SM_TT_NHAT"`), gọi `KL3D_TripperActive(tostring(best.sid))`:
      - `"BUSY"` -> `"SM_TT_CHO"`.
      - `"NOTFOUND"` / `"BADTYPE"` -> `qs.gBadSid[sid] = true`, xoá `gTarget`, `"SM_TT_TIM"`.
      - `"OK"` -> ghi `qs.gPick = { sid, d0, cnt, at }`, trả `"SM_TT_NHAT"`.
      - Khác (`"OFF"` / `"ERR"`) -> log 1 lần mỗi `sid`, trả `"SM_TT_CHO"` (dòng 1529-1556).
  - Không có ứng viên: xoá `gTarget`, tắt auto train, chọn điểm ngẫu nhiên (`RandInt`) trong các hình chữ nhật `SECT_BY_SC[targetMap].area` (đổi khi `<= 4` hoặc quá 30 s), lên ngựa nếu `AutoMountEnabled()`, gọi `GAutoAdapter.MoveTo`, trả `"SM_TT_TUAN_TRA"` (dòng 1559-1598).

## 3. Kiểm tra `MainForm.cs` / `IdleWhitelistPrefixes` (không sửa)

- **`src/KL3DAuto.GUI/MainForm.cs:4864`**: `acc.AutoTrainOn` chỉ bật khi trạng thái chứa `"_DANH_TRAIN"`. Cả 6 trạng thái mới (`SM_TT_DI_MAP`, `SM_TT_TIM`, `SM_TT_TOI`, `SM_TT_NHAT`, `SM_TT_CHO`, `SM_TT_TUAN_TRA`) đều không chứa `"_DANH_TRAIN"`, nên GUI không xoay chiêu đánh khi thu thập.
- **`src/KL3DAuto.GUI/MainForm.cs:5871-5883`**: `IdleWhitelistPrefixes` hiện chỉ có `"SM_CHO_15_PHUT"` cho Sư Môn, chưa có `"SM_TT_"` hay `"SM_TT_CHO"`.
  - Bình thường `SM_TT_CHO` chỉ chờ ~8 s (< ngưỡng tối thiểu `AlarmIdleMin = 3` phút), còn `SM_TT_DI_MAP`, `SM_TT_TOI`, `SM_TT_TUAN_TRA` đổi toạ độ nên không kêu báo động đứng im.
  - Tuy nhiên nếu `KL3D_ActionState()` kẹt `8` hoặc `KL3D_TripperActive` trả `"BUSY"`/`"ERR"`/`"OFF"` kéo dài `>= 3` phút tại cùng một chỗ, báo động đứng im có thể kêu.
  - **Đề xuất:** nếu muốn miễn trừ trong `IdleWhitelistPrefixes`, nên thêm `"SM_TT_CHO"` (chỉ miễn lúc đang chờ thu thập, vẫn bắt được kẹt thật khi đi map/tuần tra) — hoặc `"SM_TT_"` nếu muốn bỏ qua toàn bộ trạng thái thu thập. Chưa sửa `MainForm.cs` theo đúng yêu cầu brief.

## 4. Tự kiểm cú pháp Lua 5.0.1 (thủ công, không chạy terminal)

- Không dùng `#` lấy độ dài (dùng `table.getn`, `string.len`).
- Không dùng toán tử `%` (chỉ có pattern `%s`/`%d` và format `%d`/`%.1f`).
- Không dùng `string.gmatch` / `string.match` (chỉ `string.find`, `string.sub`, `string.gsub`, `string.len`, `string.byte`, `string.format`).
- Không dùng `...`, `select()`, `s:method()`, biến `L[`.
- Không dùng backslash `\` trong chuỗi (`VASCII` dùng khoá số nguyên).
- Các khối `if`/`for`/`while`/`function` trong phần sửa đã rà khớp `end`.
- Chưa biên dịch bằng `LuaPlus.dll` và chưa chạy thử trong game (brief cấm chạy terminal).

## 5. CÂU HỎI CHO CLAUDE

1. **Biên dịch & kiểm thử trong game**: Cần chạy kiểm cú pháp bằng `LuaPlus.dll` (Lua 5.0.1) cho `lua/modules/mod_su_mon.lua`, sau đó chạy thật Q loại 6 (như mẫu `script=229007 v6=40003022` ở Núi Võ Đương) để lấy log `[SM] R map=12 ...` và xác nhận `d0` có đúng là mã phân biệt loại điểm thu thập trong `KL3D_ListTrippers` hay nằm ở `d1..d7`.
2. **Trùng chữ `IdleWhitelistPrefixes`**: Có muốn thêm `"SM_TT_CHO"` (an toàn hơn) hay `"SM_TT_"` vào `src/KL3DAuto.GUI/MainForm.cs:5871-5883` trong đợt tiếp theo không?
3. **Bền vững `GatherType` / `GatherBad`**: Hiện `ModSuMon.GatherType` / `GatherBad` lưu trong RAM (sống qua các Q cùng phiên, mất khi thoát game / nạp lại Auto). Khi có log thật xác nhận `d0`, có nên điền bảng cứng hoặc lưu file không?
4. **Dùng `AutoRunToTarget` hay `GAutoAdapter.MoveTo` khi `bestD > 2.5`**: Hiện ưu tiên `AutoRunToTarget(best.x, best.y, targetMap)` (giống `LootBoxStep`, tránh `RideFirst` và kẹt tracked của `MoveTo`), dự phòng `GAutoAdapter.MoveTo` nếu thiếu `AutoRunToTarget`. Nếu trên map phái có vật cản làm `AutoRunToTarget` đứng yên thì 15 s sau `sid` vẫn vào `qs.gBadSid` — có cần chuyển sang `GAutoAdapter.MoveTo` để có chống kẹt chủ động không?
5. **Chính xác `CountBagByDefId(v6)`**: Khi nhặt đủ 1 điểm thu thập trên Núi Võ Đương, cần xác nhận món vào túi tăng ngay trong vòng 8 s (không phải vào bảng "Vật phẩm" `LootPacket_Env` chờ `PickAllItem` như bọc rơi). Nếu game mở bảng `LootPacket_Env` sau thanh thu thập giống khoáng/dược/trồng trọt thì cần thêm bước `KL3DUI.PickAll()`.
