# SPEC QB-13: Q bang "Tìm/mua" đi vào Tiền Trang (Thương hội) thay vì tới đúng thành ghi trong Q

- Ngày: 2026-12-14. Người báo: Sandy. Phân tích: Claude. Người code: agy.
- Code đối chiếu: `D:\DevV2\...\Auto\lua\modules\mod_q_bang.lua` (150152 byte, 13/12 18:xx, nhánh wip/may-cty-2026-12-13).
- Mục changelog đề xuất: **45n (QB-13)** (45f/45g đã giữ cho việc trên máy E:, 45h–45m đã dùng).

## 1. Hiện tượng

Sandy: Q bang có những Q kiểu "ra Tô Châu hoặc Lạc Dương mua khoáng, mua ..." nhưng Auto lại vào Thương hội
(nay là Tiền Trang Lạc Dương: Kim Lục Gia (205,172) → Tôn Tiến Bảo → "Thương điếm nguyên liệu") thay vì đi tới đúng thành.

## 2. Luồng hiện tại (đã đọc code)

| Bước | Chỗ code | Việc làm |
|---|---|---|
| Đọc sổ Q | `ReadMissions` dòng 130–140 | Chỉ lấy `DataPool:GetPlayerMission_Memo(i)`, **không đọc** `GetPlayerMission_Description` / `GetPlayerMission_StrList` |
| Tìm toạ độ | `ParseAim` dòng 188 | Chỉ nhận `_INFOAIMx,y,scene` trong **memo** |
| Có INFOAIM + "mua" | `BuyAtAim` dòng 1517, mọi chữ | Đi tới NPC ở toạ độ INFOAIM (kể cả Tô Châu scene 1), mở shop, mua đúng món `#Y..#` |
| Không INFOAIM, bắt đầu "Tìm" | `Tim` dòng 1610 | **Luôn** về Lạc Dương → Tiền Trang → Tôn Tiến Bảo, lật 11 trang. Không đọc tên thành/NPC trong Q |
| Khuếch Trương "Tìm" | `H.KhuyechTruong` dòng 1783 | `StartsAny(low, {"tìm","đáp đúng"})` gọi `Tim` **kể cả khi có aim** (các chữ khác đều có `not aim`) |

Log 13/12 cho thấy:
- Q có INFOAIM ("Tìm #YNgân Khoáng Thạch#W(Có thể đến chỗ #GLạc Dương Thành-Tiệm Cầm Đồ-#RHà Sinh Tài#W#{_INFOAIM95,152,0,..} để mua)") → `MUA_NPC_AIM`, mua đúng chỗ (09:33:55). Nhánh này chạy tốt.
- Q **không** INFOAIM ("Tìm #YHoàn Hảo Thương Cán#W, giao cho Mã Ứng Hùng...", "Tìm 2 cái #YHoàn Hảo Hàn Vân#W...") → `VAO_TIEN_TRANG` / `TIM_TON_TIEN_BAO`. Lời NPC khi nhận Q: "Nơi đây đang nghiên cứu các loại **khoáng thạch**, hiện đang thiếu #Y...". Đây là dạng "mua khoáng" Sandy nói.
- Log máy D: 12–14/12 **không có** Q nào mà memo ghi tên Tô Châu kèm "mua" mà không có INFOAIM. Vậy thông tin "ra Tô Châu/Lạc Dương" nằm ở chỗ Auto không đọc (mô tả Q đầy đủ), hoặc ở log máy E:.

## 3. Nguyên nhân

1. **Chính (gần chắc chắn):** `Tim()` viết cứng một điểm mua (Tiền Trang Lạc Dương), giống iAuto viết cứng "Thương hội 65,40,224". Auto không bao giờ đọc thành/NPC bán trong Q, nên Q nào không có INFOAIM trong memo đều bị đưa vào Tiền Trang.
2. **Nghi vấn, cần xác nhận:** memo (`GetPlayerMission_Memo`) chỉ là dòng mục tiêu rút gọn. Chỗ ghi "đến Tô Châu/Lạc Dương mua" có thể nằm trong `GetPlayerMission_Description(i)` hoặc `GetPlayerMission_StrList(i, k)` (khung chi tiết Q trong game). Auto chưa đọc 2 hàm này.
3. **Phụ:** `H.KhuyechTruong` dòng 1783 thiếu `not aim`, nên Q "Tìm ..." có INFOAIM mà không có chữ "mua" vẫn bị đưa vào Tiền Trang.

## 4. Sửa

### 4.1 Bước chẩn đoán (làm trước, chỉ thêm log)
Trong `ReadMissions`, với mỗi Q bang (id 600000–600099), đọc thêm và **ghi log 1 lần khi memo đổi**:
```lua
local okD, desc = pcall(function() return DataPool:GetPlayerMission_Description(i) end)
-- StrList: thử k = 0..7, dừng khi nil/rỗng
```
Log: `Q bang: chi tiết Q <id>: desc=<...> | str0=<...> | str1=<...>`. Lưu vào `m.desc` (chuỗi nối các phần). Gọi qua `pcall`, hàm trả nil thì bỏ qua (Lua 5.0: không dùng `#`, dùng `table.getn`).

### 4.2 Tìm điểm mua theo thứ tự ưu tiên (hàm mới `FindBuyPoint(m)`)
1. `ParseAim(m.memo)` có và Q có chữ "mua" → `BuyAtAim` (giữ như cũ).
2. `ParseAim(m.desc)` (INFOAIM trong mô tả đầy đủ) → `BuyAtAim(m.desc, aimDesc, nowMs)`.
3. Có mẫu `#G<Thành> Thành-<Tiệm>-#R<NPC>#W` hoặc tên thành ("Tô Châu", "Lạc Dương", "Đại Lý") + `#R<NPC>#W` trong memo/desc, nhưng không có toạ độ → bảng `ModQBang.BUY_NPC` (tên NPC → {x, y, scene}), lấp dần từ log. Không có trong bảng thì đi tới thành (scene 0/1/2) rồi `U().NpcFind(tên NPC)` qua Core (`KL3D_FindNpc`) để lấy toạ độ, rồi `BuyAtAim`.
4. Không có thông tin gì → `Tim()` (Tiền Trang) như cũ.
Log rõ nhánh đã chọn: `Q bang: mua đồ Q <món> - nguồn=memo_aim|desc_aim|ten_thanh|tien_trang`.

### 4.3 Sửa Khuếch Trương (dòng 1783)
```lua
if (StartsAny(low, { "tìm" }) and not aim) or StartsAny(low, { "đáp đúng" }) then return Tim(chu, m, list, nowMs) end
```
giống các chữ Phát Triển/Kỹ Thuật.

### 4.4 Tiền Trang không có món
Hiện chỉ ghi log "Tôn Tiến Bảo không có món của Q" rồi lần sau lại vào. Đếm số lần trượt theo memo; trượt 2 lần → nếu bật `C.HuyNguyenLieu` thì hủy Q, không thì `Stop("TIM_KHONG_CO_MON(<món>)")` để không chạy vòng mãi.

## 5. Theo quy tắc DLL
Đọc sổ Q và mô tả Q đều gọi `DataPool` trong game (Lua chạy trong tiến trình qua KL3DAuto.Core), toạ độ NPC lấy bằng `KL3D_FindNpc` của Core. Không điều khiển từ ngoài. Chưa cần hàm Core mới.

## 6. Kiểm tra
- Mock Lua 5.0.1: memo có INFOAIM Tô Châu (scene 1) → `MUA_NPC_AIM`; memo không aim + desc có INFOAIM → `MUA_NPC_AIM` với scene trong desc; không có gì → `VAO_TIEN_TRANG`; Khuếch Trương "Tìm ... #{_INFOAIM..}" không "mua" → không vào `Tim`.
- Trong game: nhận Q Công Trình 600003 / Khuếch Trương 600027, xem log "chi tiết Q" để xác nhận thông tin thành nằm ở đâu, rồi xem nhân vật đi đúng thành.

## 7. Câu hỏi cho Sandy
- Gửi giúp 1 ảnh khung chi tiết Q (hoặc chép nguyên văn) của Q "ra Tô Châu/Lạc Dương mua khoáng", và tên chữ (Công/Trường/Lật/Thư/Nha...). Nếu Q đó có trong log máy E: thì chỉ cần giờ.
