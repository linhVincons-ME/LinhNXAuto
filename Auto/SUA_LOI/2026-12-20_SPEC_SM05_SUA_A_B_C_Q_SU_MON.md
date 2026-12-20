# SM-05 (47c): Sửa A + B + C Q Sư Môn theo SM-04 (20/12/2026)

Sandy chốt SM-04 (20:11):
1. Tối đa 60 Q/ngày.
2. Loại 2 "Khôi Giáp Thất Lạc tại Mộ Dung" không được phát sẵn: sang Mộ Dung nhặt rồi mới đưa.
3. "Thời quang cơ": tự tra.
4. Chỉ có nhân vật Tinh Túc; Q hay sang phái khác: sang phái đó, nhặt theo điểm có sẵn.
5. Bắt thú: ô sát Quest Sư Môn, nhãn rõ, màu vàng (đang thử), tích thì đi bắt, không tích thì hủy.
6. Làm A, B, C trước.

## Tra cứu thêm (GAuto TLBB.db)
- Bảng **ItemNV** (vật phẩm Q nhặt + mã điểm GrowPoint + phái), 33 món. Ngoài 27 món đã có trong `GATHER_GP` còn:
  - Mộ Dung: 40004508 Khôi Giáp Thất Lạc **803**, 40004509 Thuẫn Bài Thất Lạc **804**, 40004510 Binh Khí Thất Lạc **805**.
  - Đường Môn: 40004680 Vân Trấm Linh **833**, 40004681 Thanh Đồng **834**, 40004682 Hàn Tuyết Đoàn Thạch **835**.
  - Khớp log 12:45: điểm `d0=803` cho Khôi Giáp ở map 435.
- Bảng **AllItem**: **40003026 = "Thời Quang Cơ"** (Đạo cụ nhiệm vụ) = món loại 3 của **Tiêu Dao** trong `ModSuMon.SECT[8].item`.
  - Q 12:57 (Tinh Túc được giao "dùng Thời quang cơ ở Tiêu Diêu `_INFOAIM48,56,14`") là loại 3 của **phái Tiêu Dao**.
  - Điểm (48,56) nằm trong vùng 3 `{37,46,59,66}` của Tiêu Dao.
  - Server TLBB phát món loại 3 lúc nhận Q (event_shimen).
  - Auto hủy vì tìm món của Tinh Túc (40003034) thay vì 40003026.
  - → Món **được phát khi nhận**, không phải mua.

## A. Số map server → client
1. `ModSuMon.SERVER_SCENE`: thay khối khai báo (dòng ~66-68) bằng bảng dưới (lấy từ GAuto `Map.MapIDforLUA`, 74 dòng; 284 ghi đè = 435 theo chạy thật). Giữ dòng `ModSuMon.SERVER_SCENE = ModSuMon.SERVER_SCENE or {}`, rồi gán từng khoá (để bảng học thêm lúc chạy vẫn còn):
```lua
local SRV = {
    [112] = 39, -- Huyền Vũ Đảo
    [166] = 123, -- Bảo Tàng Động Tầng 1
    [169] = 126, -- Bảo Tàng Động Tầng 2
    [191] = 148, -- Bảo Tàng Động Tầng 3
    [192] = 149, -- Bảo Tàng Động Tầng 4
    [193] = 150, -- Bảo Tàng Động Tầng 5
    [199] = 156, -- Thảo Liệu Trường
    [200] = 157, -- Miêu Nhân Động
    [201] = 158, -- Thánh Thú Sơn
    [202] = 159, -- Yến Vương Cổ Mộ Tầng 1
    [203] = 160, -- Yến Vương Cổ Mộ Tầng 2
    [204] = 161, -- Yến Vương Cổ Mộ Tầng 3
    [205] = 162, -- Yến Vương Cổ Mộ Tầng 4
    [206] = 163, -- Yến Vương Cổ Mộ Tầng 5
    [207] = 164, -- Yến Vương Cổ Mộ Tầng 6
    [208] = 165, -- Yến Vương Cổ Mộ Tầng 7
    [209] = 166, -- Yến Vương Cổ Mộ Tầng 8
    [210] = 167, -- Yến Vương Cổ Mộ Tầng 9
    [211] = 168, -- Bến Tàu Sơn Động
    [212] = 169, -- Kiếm Gia
    [213] = 170, -- Ma Nhai Động
    [214] = 171, -- Dã Nhân Câu
    [215] = 172, -- Ôn Tuyền Động
    [216] = 173, -- Hoàng Long Động
    [217] = 174, -- Thủy Kính Hồ
    [218] = 175, -- Tiên Vương Phần
    [219] = 176, -- Thiên Khanh Thụ Động
    [220] = 177, -- Đào Hoa Nguyên
    [221] = 178, -- Hải Tặc Động
    [222] = 179, -- Tuyết Lang Hồ
    [229] = 188, -- Ngân Ngai Tuyết Nguyên
    [235] = 415, -- Diêm Hồ
    [237] = 517, -- Bạch sa diêm khanh
    [244] = 423, -- Hỏa Diệm Sơn
    [245] = 424, -- Cao Xương
    [246] = 186, -- Lâu Lan
    [247] = 425, -- Tháp Lý Mộc
    [248] = 433, -- Côn Lôn Sơn
    [249] = 431, -- Đại Uyển
    [250] = 201, -- Tát Mã Nhĩ Hãn
    [251] = 519, -- Hỏa Diệm Cốc
    [252] = 520, -- Cao Xương Mê Cung
    [253] = 427, -- Tháp Khắc Lạp Mã Can
    [254] = 434, -- Côn Lôn Phúc Địa
    [255] = 432, -- Hãn Huyết Lĩnh
    [256] = 202, -- Thánh hỏa cung
    [260] = 420, -- Thúc Hà Cổ Trấn
    [262] = 400, -- Tần Hoàng Địa Cung T1
    [263] = 401, -- Tần Hoàng Địa Cung T2
    [264] = 402, -- Tần Hoàng Địa Cung T3
    [283] = 445, -- Thanh Nguyên Sơn Động
    [284] = 435, -- Mộ Dung Sơn Trang
    [292] = 203, -- Tần Hoàng Địa Cung T4
    [295] = 475, -- Thông Thiên Tháp Địa Cung
    [296] = 476, -- Thông Thiên Tháp Tầng 1
    [297] = 477, -- Thông Thiên Tháp Tầng 2
    [298] = 478, -- Thông Thiên Tháp Tầng 3
    [299] = 479, -- Thông Thiên Tháp Đỉnh Tháp
    [569] = 465, -- Lâm Hải Khê Cốc
    [573] = 466, -- Mạc Nam Thanh Nguyên
    [574] = 467, -- Vong Xuyên Hoa Hải
    [575] = 468, -- Thiên Kỳ Nam Hoài
    [580] = 480, -- Phụng Minh Trấn
    [581] = 472, -- Quân Thiên Thành
    [582] = 473, -- La Phù Thành
    [583] = 474, -- Triều Kinh Thành
    [611] = 496, -- Huyền Hải
    [612] = 497, -- Đại Côn Di Hài
    [613] = 498, -- Thủy Nguyệt Động Thiên
    [615] = 521, -- Đường Gia Bảo
    [678] = 587, -- Quỷ Cốc
    [731] = 1124, -- Đào Hoa Đảo
    [755] = 4511, -- Biện Kinh
    [762] = 5006, -- Kim Lăng
}
for k, v in pairs(SRV) do ModSuMon.SERVER_SCENE[k] = v end
```
2. `NormalizeScene` (784): thứ tự mới:
   - `sc == nil or sc < 0` → sect;
   - **`SERVER_SCENE[sc]` trước**;
   - rồi `KLMapGraph.Known[sc]`;
   - rồi theo tên phái trong memo.
3. `ModSuMon.HVD_SCENE = 39` (Huyền Vũ Đảo client; server 112). Sửa chú thích.
4. Kiểm tất cả chỗ dùng `aim.scene` / `Q.ParseAim` đều đi qua `NormalizeScene`: WorkType1 qua FilterAims, WorkType2, WorkType9, WorkType8, Work loại 4, loại 5 (mới). Chỗ nào chưa thì thêm.

## B. Loại 3 theo chữ Q (iAuto: tới `_INFOAIM` rồi dùng vật phẩm Q)
`WorkType3`:
1. `aim = Q.ParseAim(m.memo)`, `aim.scene = NormalizeScene(...)`.
   - Phái đích: `tInfo = SECT_BY_SC[aim.scene]`.
   - Không có aim hoặc không có tInfo thì dùng phái mình như cũ.
2. Món:
   - `tInfo.items` (Thiên Sơn): chọn theo vùng chứa điểm;
   - không thì `tInfo.item`;
   - dự phòng: món có tên trong memo (`#Y…#W` ngay sau chữ "dùng") qua `ModQBang._FindItemAllBags(nil, tên)` nếu hàm nhận tên; kiểm chữ ký hàm trước.
3. Vùng: vùng của `tInfo.area` có chứa (aim.x, aim.y); không có thì vùng có tâm gần điểm nhất. Không có bảng vùng thì đứng tại aim (≤2 ô).
4. Không có món trong túi:
   - log `"loại 3: không có <tên> (id=..) trong túi; Q do phái <tên> giao, món phát khi nhận"`;
   - liệt kê 10 món đầu túi nếu có hàm sẵn, không thì bỏ;
   - rồi `AbandonOrStop` (không dùng AbandonSM thẳng).
5. Đi tới tâm vùng ở `aim.scene` (đi liên phái qua GAutoAdapter.MoveTo / dịch trạm 46y-2), xuống ngựa, dùng món, chờ 3 s, `v0=1` → trả (giữ logic cũ).

## C. Loại 2 (và 7): nhặt món trước khi đưa
1. Thêm 6 dòng ItemNV vào `ModSuMon.GATHER_GP`:
   - `[40004508]={gp=803,sc=435}`, `[40004509]={gp=804,sc=435}`, `[40004510]={gp=805,sc=435}`;
   - `[40004680]={gp=833,sc=521}`, `[40004681]={gp=834,sc=521}`, `[40004682]={gp=835,sc=521}`.
2. Tách phần nhặt của `WorkType6` thành hàm dùng chung `GatherItems(sect, m, defId, need, nowMs)`:
   - trả `"DONE"` khi đủ `need`, ngược lại trả chuỗi trạng thái `SM_TT_*` như cũ;
   - toàn bộ máy trạng thái nhặt / chống kẹt 46y-4 giữ nguyên, chỉ thay `5` bằng `need` và `m.v6` bằng `defId`;
   - map đích: `ResolveGatherMap(memo, sect, gp.sc)` như cũ;
   - quá 20 phút không tăng → AbandonOrStop như cũ.
   - `WorkType6` gọi `GatherItems(sect, m, tonumber(m.v6), 5, nowMs)`, `"DONE"` → `ReturnQuest`.
3. `WorkType2` (loại 2):
   - `defId = tonumber(m.v7)`. Nếu `defId > 0` và `CountBagByDefId(defId) < 1`:
     - log 1 lần `"loại 2: chưa có <tên> (id) trong túi, đi nhặt trước"`;
     - trả `GatherItems(sect, m, defId, 1, nowMs)` khi chưa DONE.
   - Có món rồi mới đi tới NPC nhận như cũ.
   - Loại 7 giữ như cũ (không kiểm v7).
4. Sau khi bấm dòng Q ở NPC nhận (loại 2/7): bước Queue đầu log `"sau bấm dòng Q: " .. Q.OptionsText()` khi hộp thoại còn mở, rồi Continue/Complete như cũ.
5. Loại 2/7 thêm dự phòng bấm dòng như iAuto: thứ tự `script == SCRIPT[sect]` → `tostring(script)` chứa "8898" → chữ "nhiệm vụ sư môn". `ClickScriptOrKeys` hiện có thể giữ, thêm 1 lần `ClickWhereOpt` cho 8898 trước khi dò chữ.

## Loại 5 (theo câu 5, chỉ phần cần cho A)
- `WorkType5`:
  - `aim = Q.ParseAim(memo)` đổi map. Có aim thì đích = aim (scene thường 39), không thì `HVD_SCENE`.
  - Chưa ở scene đích: `GAutoAdapter.MoveTo(aim.x, aim.y, aimSc, …)`. Nếu trả về lỗi không có đường ("KHONG_DUONG" hoặc tương đương) thì mới đi Vân Hàm Nhi như cũ.
  - Trong scene đích: tìm quái trùng tên trong 10 ô quanh aim (iAuto ≤10 ô ở đảo), còn lại như cũ.
- Ô GUI xem 47b.

## Số vòng
- `C.SoVong` mặc định Lua: nếu nil thì 60. GUI mặc định 60 (47b).

## Phạm vi
- `lua/modules/mod_su_mon.lua` (`VER = "SM-05 (20/12)"`).
- Không sửa Core, không build, không commit.
- Lua 5.0.1 theo CLAUDE.md.
