# SPEC BTD-3: Q Tàng Bảo Đồ ở Ngô Giới (Tô Châu) + mở Bảo tàng đồ

- Ngày: 2026-12-15. Sandy: "làm nhiệm vụ kiếm bảo tàng đồ ở Tô Châu, cụ thể là Ngô Giới". Phân tích: Claude. Code: agy.
- File: `lua/modules/mod_tang_bao_do.lua` (+ `kl3d_ui_helpers.lua`, `MainForm.cs` nếu cần). Gốc `main` 2910b43.
- Nguồn server: `obj/suzhou/osuzhou_wujie.lua` (001058), `event/xunhuan/event_chengxiongdatu.lua` (229020), `obj/item/cangbaotu.lua` (300022), `Config/CommonItem.txt`.

## 1. Server nói gì
- **Ngô Giới** (吴玠, Tô Châu, script NPC 001058) chỉ có 1 sự kiện: **229020 "Trừng hung đả đồ"** (mission 1200). REA cũ ghi "Trình Thanh Sương Đại Lý" là NPC khác cũng có Q này; ta dùng Ngô Giới.
- Menu Ngô Giới: `001058/10` loại 11 = "Giới thiệu nhiệm vụ trừng hung" (**không bấm**), `229020/-1` loại **3** = nhận Q (chưa có Q), loại **4** = đang có Q (trả/xem).
- **Nhận Q:** bấm dòng 229020 ⇒ server **tự nhận luôn** (không có khung Accept), trừ **1000** tiền (bạc + giao tử), cấp ≥ 30, tối đa **50 lần/ngày**. Phát **Trừng ác lệnh 40004000** vào túi. Không đủ tiền / túi đầy ⇒ không nhận.
- Biến Q (đọc được ở client bằng `DataPool:GetPlayerMission_Variable(i, k)`): k=0 xong(1)/chưa(0), k=2 **scene**, k=3 **x**, k=4 **z**, k=5 bán kính r (lúc mới nhận). Server cũng gửi "AskTheWay" (chỉ đường) tới (scene,x,z).
- **Tới điểm**: cùng scene và cách (x,z) ≤ r ⇒ **dùng Trừng ác lệnh 40004000** ⇒ sinh 1 quái có tên ngẫu nhiên ngay cạnh (sống 20 phút). Sai chỗ ⇒ game báo "Ngươi chỉ tới <map> của [x,z] mới có thể sử dụng lệnh trừng ác này".
- **Giết quái** ⇒ k0 = 1 (xong). Tỉ lệ rơi **Bảo tàng đồ 30000000** vào bọc xác = 25% + cấp×0.2% (5 lượt đầu ngày ×2). Phải **nhặt bọc**.
- Server gọi `LuaFnSendGuajiQuestion` sau mỗi lần giết: **câu hỏi chống treo máy**. Xem câu hỏi Sandy Q-B1.
- **Trả Q:** về Ngô Giới, dòng 229020 loại 4 ⇒ `QuestFrameMissionContinue` ⇒ `QuestFrameMissionComplete` ⇒ nhận 4000 giao tử.
- **Bảo tàng đồ 30000000** (CommonItem: "Bảo tàng đồ", dùng chuột phải để tới 1 địa điểm) có toạ độ trong tham số vật phẩm: byte 1 scene, 3 x, 5 z, 7 r (`GetBagItemParam`). Dùng đúng chỗ ⇒ ngẫu nhiên: tiền, đồ, quái "Đạo Mộ Tiểu Tặc" (sống 60 phút), hoặc cổng phó bản kho báu (229021, cần đội ≥ 3).
- Item khác: **30505205 = Năng kim danh thiếp (KHÔNG phải bản đồ)**.

## 2. Thiết kế module (2 phần, cùng ô "Tàng Bảo Đồ")
Thêm `C.CheDo`: `"Q_NGO_GIOI"` (mặc định mới) hoặc `"MO_BAN_DO"` (vòng cũ BTD-2). Ô GUI giữ nguyên tên, bỏ chữ "(demo)" khi test xong; thêm ô `NumericUpDown _numBTDSoVong` (1–50, mặc định 10) vào **cuối** nhóm cha của `_cboxBTD`, và ô tích `_cboxBTDMoBanDo` "Mở BTĐ nhặt được" (mặc định bật) cũng ở cuối.

Vòng `Q_NGO_GIOI` (mỗi bước 1 trạng thái `BTD_...`):
1. **Kiểm sổ Q**: tìm Q có `id == 229020` (sổ Q trả script id). Không có ⇒ bước 2; có và k0 = 1 ⇒ bước 6; có và k0 = 0 ⇒ bước 3.
2. **Nhận Q**: đếm vòng ≥ `SoVong` ⇒ sang phần mở bản đồ (nếu bật) rồi `Stop("DU_VONG")`. Tiền < 1000 ⇒ `Stop("HET_TIEN")`. Túi đầy ⇒ `Stop("DAY_TUI")`. Đi tới Ngô Giới ở Tô Châu (scene 1): tìm bằng Core `KL3D_FindNpc("Ngô Giới")` (ưu tiên DLL), không thấy thì Tiên nhân chỉ lộ; **log toạ độ tìm được 1 lần** để ghi cứng sau. Nói chuyện, bấm dòng `script == 229020` (không bấm 001058/10). Chờ ≤ 5 s thấy Q 229020 trong sổ Q ⇒ `BTD_DA_NHAN`. Không thấy dòng ⇒ log toàn bộ dòng, thử lại 2 lần rồi `Stop("KHONG_NHAN_DUOC")`.
3. **Đọc điểm**: `Variable(i,2/3/4/5)` ⇒ scene, x, z, r. Không đọc được (0 hoặc lỗi) ⇒ tìm `_INFOAIM` trong memo; vẫn không có ⇒ `Stop("KHONG_DOC_DUOC_DIEM")` kèm log memo + 6 biến.
4. **Đi tới** (scene, x, z) bằng `GAutoAdapter.MoveTo`, tới khi cách ≤ min(r, 3) ô; xuống ngựa.
5. **Dùng Trừng ác lệnh**: tìm ô túi có defId 40004000 (`BagItemDefId`) ⇒ `ActivateBagItem`. Sau 2 s, đánh quanh chỗ đứng bằng module đánh có sẵn (`FightStep`, như BTD-2/Q bang, theo cài đặt đánh của nhân vật), chỉ đánh quái mới sinh (dùng `KL3D_ListMobs` lấy quái gần nhất xuất hiện sau khi dùng lệnh). Tối đa 120 s. Q chuyển k0 = 1 ⇒ nhặt bọc 3 lần cách 1.5 s ⇒ bước 6. Hết 120 s chưa xong ⇒ dùng lệnh lại 1 lần; vẫn không ⇒ `Stop("KHONG_THAY_QUAI")`.
6. **Trả Q**: về Ngô Giới, bấm dòng 229020 ⇒ Continue(1) ⇒ Complete(0). Q biến mất khỏi sổ ⇒ vòng +1 (`BTD_DA_TRA`), về bước 1.

Phần `MO_BAN_DO` (chạy khi bật `_cboxBTDMoBanDo`, sau khi đủ vòng hoặc khi chọn chế độ này):
- Giữ vòng BTD-2 nhưng **đọc toạ độ từ vật phẩm qua Core** thay vì mô tả: gọi `KL3D_BagItemRaw(ô)` với bản đồ 30000000, log `hex` 1 lần, đối chiếu với toạ độ hiện trên tooltip để chốt offset (server: byte 1/3/5/7 của vùng tham số). Chưa chốt được offset thì dùng `ParseDesc` như cũ.
- `MAP_ITEM_IDS = { [30000000] = true }` (**bỏ 30505205**).
- Khi gặp cổng phó bản kho báu (229021): không vào (cần đội ≥ 3), log và mở bản đồ kế.

## 3. Ưu tiên DLL
- `BagItemDefId`: gọi Core `KL3D_BagItemParam(ô)` trước (trả `OK|defId|...`), Lua `PlayerPackage:GetItemTableIndex` sau.
- Tìm NPC/quái: `KL3D_FindNpc`, `KL3D_ListMobs`. Dùng vật phẩm: hàm dùng vật phẩm hiện có (`ActivateBagItem`).

## 4. Check test (Claude)
- Mock sổ Q: không Q ⇒ NHAN; Q k0=0 có biến điểm ⇒ DI/DUNG_LENH; k0=1 ⇒ TRA; Dem ≥ SoVong ⇒ dừng đúng mã.
- Túi có Năng kim danh thiếp 30505205 ⇒ không coi là bản đồ.
- Trong game (Sandy chạy 1 nhân vật cấp ≥ 30, ≥ 1000 tiền): log toạ độ Ngô Giới, log 6 biến Q, 1 vòng nhận → dùng lệnh → giết → trả trọn vẹn.
