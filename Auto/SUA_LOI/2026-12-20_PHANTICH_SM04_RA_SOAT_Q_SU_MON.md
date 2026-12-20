# SM-04: Rà soát toàn bộ Q Sư Môn (20/12/2026) — CHỈ PHÂN TÍCH, chờ Sandy chốt

Yêu cầu Sandy (20:01): rà lại toàn bộ Q môn phái của Kiếm Long Auto, so với iAuto và GAuto; chỗ chưa rõ rà theo 2 auto đó trước, rồi mới đưa phương án và hỏi.

## Nguồn đã đọc
- **Auto hiện tại:**
  - `lua/modules/mod_su_mon.lua` (SM-02 + 46y..46y-4, 2164 dòng): `ClassifyQuest` 825, `Accept` 844, `ReturnQuest` 932, `WorkType1` 988, `WorkType2` 1088, `WorkType3` 1138, `WorkFuBen` 1196, `WorkType5` 1277, `WorkType6` 1535, `WorkType8/9/0` 1973-2017, `Work` 2019, `Step` 2066;
  - `NormalizeScene` 784, `SERVER_SCENE` 66, `HVD_SCENE` 78.
- **iAuto:**
  - `Class106.method_428` (32649-33191);
  - bảng NPC giao Q `dictionary_2` (41895);
  - tên phái `Class501.Dictionary_0`, tên map (`Class501` dòng 848-1182);
  - `method_402` (dùng vật phẩm Q), `Class512.method_39/50/53`.
- **GAuto:**
  - `TLBB.db` bảng **Map**: cột `MapIDforLUA` = số map của server, tức số trong `_INFOAIM` của sổ Q (74 dòng khác số client);
  - chuỗi `gauto_crack_strings.txt` (dòng 8862 "Hủy nhiệm vụ tìm đồ ở môn phái… 5 phút sau tự nhận lại", 9116, 10419);
  - GAuto/GAutoFree không có mã Sư Môn đọc được, chỉ có tên lớp `NVQSuMon`/`NhiemVuSuMon`.
- **Log thật** `bin/logs/Auto_2026-12-20.log`: 9 Q của ZzHàNhizZ (Tinh Túc, script 229007).
  - 6 lần loại 6 (Khôi Giáp Thất Lạc tại Mộ Dung) → 1 lần trả xong (12:46).
  - Loại 4 hủy (10:07), loại 2 hủy (12:47), loại 3 hủy (12:57).

## 1. Phát hiện quan trọng nhất: số map trong sổ Q là số SERVER
- iAuto bảng NPC giao Q có thêm 5 phái: 32 Mộ Dung (69,125, **284**), 37 Đường Môn (100,64, **615**), 53 Quỷ Cốc (96,98, 678), 54 Đào Hoa (160,72, 731), 55 Tuyệt Tình (245,191, 824).
- Log Kiếm Long ghi Mộ Dung Thùy `_INFOAIM69,109,284`. Vậy `_INFOAIM` trong Kiếm Long dùng **cùng số server với iAuto**, còn client Kiếm Long đánh số khác.
- GAuto `Map.MapIDforLUA` chính là bảng đổi server → client. Ví dụ:
  - Huyền Vũ Đảo 112 → **39**;
  - Thánh Thú Sơn 201 → **158**;
  - Mộ Dung Sơn Trang 284 → 195 (nhưng chạy thật vào **435**);
  - Đường Gia Bảo 615 → 521;
  - Quỷ Cốc 678 → 587;
  - Đào Hoa Đảo 731 → 1124;
  - Thảo Liệu Trường 199 → 156; Miêu Nhân Động 200 → 157.
- **Lỗi đang có:** `NormalizeScene` (784) xét `KLMapGraph.Known[sc]` TRƯỚC bảng server. Số server 112/199/200/201 trùng số client khác (112 = Nha Môn, 201 = Tát Mã Nhĩ Hãn trong Tiên nhân chỉ lộ). Q đi Huyền Vũ Đảo / Thánh Thú Sơn vì thế sẽ bị đưa nhầm tới Nha Môn / Tát Mã Nhĩ Hãn.
- **Lỗi đang có:** `ModSuMon.HVD_SCENE = 112` (78). Trong client Kiếm Long, 112 là Nha Môn. Huyền Vũ Đảo client = 39 (GAuto). Nhánh bắt thú loại 5 vì thế không bao giờ nhận ra đã ở trên đảo.

## 2. So sánh từng loại Q

| Loại (v1) | iAuto (method_428) | Auto hiện tại | Log thật KL | Kết luận |
|---|---|---|---|---|
| Nhận / Trả | NPC `dictionary_2`, bấm dòng "nhiệm vụ sư môn"; xong → trả, Q pet `Exchange:AddPet` + `MissionReply_Accept_Clicked` | Accept 844 / ReturnQuest 932, cùng cách; có bắt "60 lần", "15 phút" | Nhận OK, trả loại 6 OK (12:46) | Đúng. Thiếu NPC giao Q của phái mới (Mộ Dung, Đường Môn, …): nhân vật phái mới sẽ dừng `KHONG_RO_MON_PHAI` |
| 1 Tìm vật / mua | "có thể mua tại" → tới `_INFOAIM`, nói NPC bán, `NpcShop:BulkBuyItem(id,1)`; tiền < 10.000 → hủy | WorkType1: cùng cách | Chưa gặp | Giống iAuto. Chưa chạy thật |
| 2 Đưa thư | "đã lâu không gặp" → nói NPC trùng tên, bấm "nhiệm vụ sư môn" (TalkToNhanNV), không làm gì thêm | WorkType2: bấm dòng script phái + Continue/Complete, 3 lần rồi hủy | **Hỏng** 12:47: Tất Thăng (90,208, LD) có dòng `229007 Nhiệm vụ sư môn`, bấm 3 lần không xong, hủy | Món đưa là `v7=40004508` "Khôi Giáp Thất Lạc tại Mộ Dung", server phát khi nhận. Code **không kiểm món có trong túi** và **không log hộp thoại sau khi bấm**, nên chưa biết vì sao hỏng |
| 3 Dùng vật phẩm tại vùng | "tưới nước"/"công cụ vẽ vật thực": tới `_INFOAIM` rồi dùng vật phẩm Q trong túi (method_402, theo mã ảnh TaskTools*) | WorkType3: **lấy món và vùng của phái mình** (bảng SECT: item 40003034, area[v2]) | **Hỏng** 12:57: memo "dùng **Thời quang cơ**, khu vực Đại quan - Thánh Hiền Thư tại **Tiêu Diêu** `_INFOAIM48,56,14`", v2=23. Auto tìm 40003034 (món Tinh Túc), không có → hủy | Kiếm Long: món theo **tên trong memo** (`#Y…#W` sau "dùng"), vùng theo **`_INFOAIM`** (có thể ở phái khác), v2 không phải 1..4. Phải theo memo như iAuto |
| 4 Phó bản phái | "PhuBan": nói NPC trùng tên, bấm dòng script chứa 8898/888 hoặc dòng loại 10, rồi `QuestFrameAcceptClicked` | WorkFuBen: dòng loại 10 / script phó bản; phái khác chuyển sang WorkType8 | **Hỏng** 10:07 (trước 46y-3): đi nhầm NPC phó bản Tinh Túc. 46y-3 đã đổi 284 → 435, chưa chạy lại | Phái khác (435) không có trong SECT nên `fbScript=-1`, chỉ dò chữ. Thêm dự phòng như iAuto: script chứa "8898"/"888" |
| 5 Bắt thú | `_INFOAIM` scene server 112/201 → tới điểm (≤10 ô), tìm quái trùng tên, cách ≤3 dùng kỹ năng 1 lên nó; tùy chọn bỏ Q Huyền Vũ Đảo | WorkType5: qua Vân Hàm Nhi (183,155) rồi chờ scene **112** | Chưa gặp | **Sai số map** (mục 1). Theo iAuto: đi thẳng `_INFOAIM` (đổi 112→39, 201→158); vào đảo qua Vân Hàm Nhi là cách đi đường (GAutoAdapter có thể tự lo nếu biết map 39) |
| 6 Thu thập 5 món | TimDo: tìm đối tượng tên món, lại gần, bấm (gather) 15 s rồi bỏ, không thấy thì đi điểm ngẫu nhiên | WorkType6: điểm GrowPoint (bảng GATHER_GP 27 món 9 phái), chống kẹt 46y-4 | **OK** 12:46, 5 Khôi Giáp ở 435, mã điểm `d0=803` | Thiếu mã điểm của món phái mới trong `GATHER_GP` (Mộ Dung 40004508 = 803, học được khi chạy) |
| 7 Khai quang | Như mục "còn lại": nói NPC trùng tên, bấm script chứa 8898 | WorkType2 (dòng script phái) | Chưa gặp | Thêm dự phòng 8898 |
| 8 Phó bản phái khác | Như loại 4 | WorkType8 | Chưa gặp | Như loại 4 |
| 9 Diệt quái | Còn lại: không có NPC trùng tên thì `method_307` đánh quanh điểm | WorkType9 `KLQuest.Fight` quanh `_INFOAIM` | Chưa gặp | Giống. Cần đổi số map server (mục 1) |
| 0 Q khó ("có thể dùng kỹ năng") | Về NPC, lần đầu bấm `#{TJQQ_90428_1}` → `#{INTERFACE_XML_557}`; cấp ≥150 bấm "đồng môn tương trợ" → "đồng ý"; còn lại hủy | WorkType0: chỉ cấp ≥150 | Chưa gặp | Thiếu bước TJQQ / INTERFACE_XML_557 và "đồng ý" |

## 3. Các lỗi / thiếu khác
1. **Hủy Q rồi chờ**:
   - Thực tế: hủy 12:47:11, nhận lại 12:57:18, tức khoảng 10 phút. GAuto ghi "5 phút sau tự nhận lại".
   - Code chờ tối đa 16 phút, thử lại mỗi 60 s: dùng được, không cần sửa.
2. **Đếm vòng** chỉ nằm trong RAM game (đã ghi ở SM-03). Tắt game thì mất. Đề xuất GUI lưu theo nhân vật và ngày.
3. **Số vòng tối đa/ngày**:
   - server TLBB "1 ngày chỉ có thể làm 60 lần";
   - iAuto và GAuto không ghi số;
   - GUI `_numSMSoVong` Max 60.
   - Kiếm Long chưa xác nhận (câu hỏi 1).
4. **Trạng thái `SM_TT_*`** (thu thập) chưa có trong `IdleWhitelistPrefixes` (MainForm 6020). Đứng nhặt lâu có thể bị coi là đứng yên rồi dừng.
5. **Core** (ghi từ thread Sư Môn):
   - Lỗi SEH thoát qua `lua_pcall` làm rò `nCcalls` → "C stack overflow", toạ độ (0,0) tới khi tắt game.
   - Đề xuất lưu/khôi phục `nCcalls`, `ci`, `base`, `top` quanh `g_luaDoString`. Chưa làm.
6. **Log thiếu**: loại 2/7 không log hộp thoại sau khi bấm dòng Q, nên không chẩn đoán được lỗi 12:47.

## 4. Phương án sửa đề xuất (chờ chốt)
- **A. Số map server → client**:
  - Bảng `ModSuMon.SERVER_SCENE` lấy từ GAuto `Map.MapIDforLUA` (74 dòng), ghi đè 284 → 435 theo thực tế.
  - `NormalizeScene` tra bảng này **trước** `KLMapGraph.Known`. Số server 0..35 giữ nguyên.
  - `HVD_SCENE = 39`.
- **B. Loại 3**:
  - Lấy tên món từ memo (`#Y…#W` sau chữ "dùng") và điểm từ `_INFOAIM`. Bảng SECT chỉ là dự phòng khi memo không có.
  - Tìm món theo tên (`ModQBang._FindItemAllBags(nil, tên)` / `KL3DUI.UseItemByName`).
  - Đi tới điểm (đổi số map), xuống ngựa, dùng món. Chờ 3 s, `v0=1` thì trả.
  - Không có món trong túi → xem câu hỏi 3.
- **C. Loại 2 / 7**:
  - Trước khi đi: kiểm món `v7` trong túi. Không có → log + hủy ngay (không đi vòng thành).
  - Sau khi bấm dòng: log hộp thoại cấp 2.
  - Thêm dự phòng dòng script chứa "8898" như iAuto.
- **D. Loại 4 / 8 phái khác**: thêm dòng script chứa "8898"/"888" vào dò dòng phó bản. Log mọi dòng khi không khớp (đã có).
- **E. Loại 5**:
  - Đi thẳng theo `_INFOAIM` (sau A), tìm quái trùng tên trong 10 ô quanh điểm, dùng kỹ năng 1 như iAuto.
  - Vân Hàm Nhi chỉ dùng khi GAutoAdapter không tìm được đường tới map 39.
- **F. Loại 0**: thêm bước TJQQ_90428_1 → INTERFACE_XML_557 lần đầu, và "đồng ý" sau "đồng môn tương trợ".
- **G. Phái mới**:
  - Thêm NPC giao Q Mộ Dung (iAuto: 69,125 server 284 → client 435). Các phái khác chờ toạ độ (câu hỏi 4).
  - `MENPAI_MAP` cần mã MEMPAI Kiếm Long của các phái này.
- **H. `GATHER_GP`**: thêm `[40004508] = { gp = 803, sc = 435 }` (log 12:45).
- **I. GUI**:
  - `SM_TT_` vào `IdleWhitelistPrefixes`;
  - số vòng lưu theo nhân vật + ngày;
  - mặc định số vòng = tối đa/ngày (câu hỏi 1).
- **J. Core nCcalls** (mục 3.5): làm riêng, cần build Core.

## 5. Câu hỏi cho Sandy (chỉ những gì iAuto / GAuto / log không có)
1. Kiếm Long 1 ngày làm tối đa bao nhiêu Q Sư Môn? Server gốc là 60; iAuto/GAuto không ghi.
2. Loại 2 lúc 12:47 (đưa "Khôi Giáp Thất Lạc tại Mộ Dung" cho Tất Thăng ở Lạc Dương):
   - Khi nhận Q, túi có được phát món đó không?
   - Hay phải tự đi Mộ Dung nhặt 1 cái rồi mới đưa?
3. Loại 3 lúc 12:57 ("dùng Thời quang cơ" ở Tiêu Diêu):
   - "Thời quang cơ" có được phát vào túi khi nhận Q không?
   - Nếu không thì mua ở đâu?
4. Bạn có nhân vật phái mới (Mộ Dung, Đường Môn, Côn Luân, Vạn Kiếm Cốc, Ác Nhân Cốc, Mạn Đà) cần chạy Sư Môn không?
   - Nếu có, cho tôi tên và toạ độ NPC giao Q của các phái đó.
   - iAuto chỉ có Mộ Dung (69,125) và Đường Môn (100,64).
5. Loại 5 bắt thú:
   - Giữ mặc định "hủy Q bắt thú" như iAuto?
   - Hay bật đi bắt sau khi sửa số map đảo (39)?
6. Thứ tự làm: A + B + C trước (3 lỗi đã thấy trong log), rồi D–I, Core (J) sau. Được không?
