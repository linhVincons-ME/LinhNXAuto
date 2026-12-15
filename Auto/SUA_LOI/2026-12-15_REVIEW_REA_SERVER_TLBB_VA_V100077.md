# REVIEW: REA server TLBB gốc + REA KL3D v100077 + code agy sửa sáng 15/12

- Ngày: 2026-12-15. Người hỏi: Sandy. Phân tích: Claude (chỉ đọc, KHÔNG sửa code). Người code: agy.
- Máy: DESKTOP-FMINO1B, `D:\DevV2\Auto_Free\Auto_free_mk_123456\Auto`, nhánh `wip/may-cty-2026-12-13`, HEAD `9d9752d` (merge origin/main lúc 07:38 15/12).
- Nguồn đã đọc:
  - REA server: `D:\DevV2\Auto_Free\TLBB Onlie\tlbb.tar\tlbb\tlbb\REA_Analysis\*` (6 file .md/.json/.txt).
  - Đối chiếu trực tiếp dữ liệu server: `Public\Data\Script.dat`, `Script\event\xunhuan\boundary_between_song_and_liao.lua`, `bamboo_forest.lua`, `field_fastness.lua`, `relation_qianhongyu.lua`, `event_chengxiongdatu.lua`, `Public\Config\CommonItem.txt`.
  - REA KL3D mới: `Auto\REA\KiemLong\SUMMARY_KiemLong.md` mục 3, `kl3d_v100077_rvas.json`, `kl3d_v100077_new_strings.txt`, 2 file danh sách axp.
  - Code: so file đang có trên đĩa với blob trong commit `9d9752d` (đọc thẳng từ `.git\objects`), và log `bin\logs\Auto_2026-12-12..15.log`.

## 0. Tóm tắt

| # | Mục | Kết luận |
|---|---|---|
| 1 | REA server: Script ID Q bang 6000xx | **Đúng, đã kiểm chứng bằng log game KL** (600024, 600025, 600046, 714093, 805009/805013 khớp Script.dat). Dữ liệu server này dùng được cho KL. |
| 2 | REA server: "Q Tô Châu = Tân Tam Hoàn 050220–050222" | **SAI.** Q1/Q2/Q3 Tô Châu (Tiền Hoành Vũ 62,162 / Hoa Kiếm Ảnh 251,108) là **050100 / 050101 / 050102**, mission **1260 / 1261 / 1262**. Tân Tam Hoàn là chuỗi khác (Hoàng Kim Chi Liên, Lâu Lan). |
| 3 | REA server: BTD "thưởng Bảo Tàng Đồ 30000000" | **Ngược.** 30000000 = *Bảo tàng đồ*, rơi từ quái mục tiêu (`g_NeedItemId`, `AddMonsterDropItem`). 40004000 = *Trừng ác lệnh* (lệnh bài Q). 30505205 = *Năng kim danh thiếp* (đồ bang), **không phải bản đồ**. |
| 4 | Code agy: cập nhật RVA v100077 | Vô hại nhưng gần như không có tác dụng: 3/5 hằng số không được dùng; ô thật sự dùng (`GlobalSlot.oldRva`) lại không sửa. RTTI vẫn chạy đúng trên v100077 (log 07:42 "RTTI 0x6727C0"). Core.dll/Gui.exe **chưa build lại** sau khi sửa. |
| 5 | Code agy: `mod_q_bang` thêm `missionId`/`scriptIds` | Dữ liệu đúng nhưng **chưa dùng ở đâu** (code chết). Có giá trị nếu nối vào bộ lọc dòng Q (đề xuất QB-14). |
| 6 | Code agy: `mod_q12_to_chau` thêm `TAN_TAM_HOAN` | **Sai chuỗi Q** (xem #2) và chưa dùng. Phải thay. Kèm 1 lỗi logic cũ: thiếu dòng nhận ⇒ đánh dấu hết lượt sai. |
| 7 | Code agy: `mod_tang_bao_do` lọc theo item ID | Hướng đúng (dùng `BagItemDefId`), nhưng `MAP_ITEM_IDS` chứa 30505205 sai. |
| 8 | Quy trình | Sửa không có SPEC trong SUA_LOI; changelog ghi vào file mới `Auto\THAY_DOI_VA_SUA_LOI.md` mục "21" thay vì `SUA_LOI\THAY_DOI_VA_SUA_LOI.md` (đang ở 45n). Trái CLAUDE.md quy tắc 6–7. Chưa commit. |

---

## 1. Kiểm chứng REA server với game Kiếm Long

Log game KL (DataPool `GetNPCEventList` và sổ Q `GetPlayerMission_Display(i,7)`) cho thấy script ID **trùng Script.dat của server gốc**:

| ID thấy trong game KL | Script.dat server | Ý nghĩa |
|---|---|---|
| 600024 "Lấy thư kết giao đưa cho …" (log 12/12) | `ecity_0501contacthero.lua` | Khuếch Trương: liên lạc hào kiệt ✓ |
| 600025 "Chỉ điểm tất cả đệ tử bang…" | `ecity_0502directprentice.lua` | Khuếch Trương: chỉ điểm đệ tử ✓ |
| 600046/4 `#{BHSJ_081014_05}` | `guild_collect.lua` | Dòng thu thập bang, **không có trong REA của agy** |
| 714093 / 714021 / 714057 (trồng trọt) | `osuzhou_/oluoyang_/odali_zhongzhipai1.lua` | Biển trồng trọt Tô Châu / Lạc Dương / Đại Lý ✓ |
| 805009 / 805012 / 805013 (Q bang đang chặn) | `pc_guilddirector`, `city0_building5`, `pc_expandofficer` | Dòng chức năng bang ✓ (bộ chặn QB-09 đúng) |

⇒ **Kết luận:** server KL dùng cùng bộ script với bản TLBB này. Có thể tra cứu ID/opt/mission/điều kiện trực tiếp từ `Public\Data\Script\*.lua` thay vì đoán theo chữ. Mã chữ trong server là TCVN3 (đọc bằng `iconv -f gbk` sẽ lẫn), cần đọc ID số là chính.

REA của agy còn thiếu: `600045 ecity_spy.lua`, `600046..600049 guild_collect*.lua` (dải 600xxx nhưng không phải Q bang 8 chữ). Bộ lọc `IsQuestLine` hiện nhận **mọi** 600000–600999 có `opt == -1` hoặc loại 3/10, nên 6000 45–49 có thể lọt nếu game hiện ở dạng đó.

---

## 2. Q1/Q2/Q3 Tô Châu: dữ liệu đúng từ server (thay cho `TAN_TAM_HOAN`)

| Q | Script | MissionId | NPC (server) | Toạ độ | Tên Q (server, TCVN3) | Phó bản | Vật phẩm |
|---|---|---|---|---|---|---|---|
| Q1 | **050100** `boundary_between_song_and_liao.lua` | **1260** | Tiền Hoành Vũ | Tô Châu 62,162 | "Một tên cũng không thể thoát" | `songliao.nav` | Dạ Đặc Lệnh Bài 40004315 |
| Q2 | **050101** `bamboo_forest.lua` | **1261** | Hoa Kiếm Ảnh (tên server mã hoá lẫn, có thể là Hoa Kiếm Vũ) | Tô Châu 251,108 | "Trừ hại" | `zhulin.nav` | 40004315, Thư của Hoa Kiếm Vũ 40004316 |
| Q3 | **050102** `field_fastness.lua` | **1262** | Tiền Hoành Vũ | Tô Châu 62,162 | "Sào huyệt của phỉ" | `yewai.nav` | 40004316 |

Toạ độ 62,162 và 251,108 **khớp đúng** toạ độ đang dùng trong `ModQ12.NPC` ⇒ đây là chuỗi Sandy đang chạy. `050106 relation_qianhongyu.lua` chỉ là dòng "Nhận danh hiệu" (opt 7/8) của Tiền Hoành Vũ, **không bao giờ bấm**.

Luật server quan trọng cho Q12 (đọc từ `x0501xx_OnEnumerate / CheckAccept / OnDefaultEvent`):
1. **Dòng Q chỉ hiện khi không giữ Q khác trong dải mission 1260–1269** (`CheckConflictMission`). Đang giữ Q1 thì NPC **không hiện** dòng Q2/Q3, và ngược lại.
2. Dòng Q: `AddNumText(script, tên, loại 4, opt 1)`. Dòng vào phó bản: `AddNumText(script, "Thẳng tiến biên cương"/"Thẳng tiến rừng trúc"/"Đến sơn trại phỉ tặc", loại 10, opt 2)`.
   - opt 1 khi chưa có Q ⇒ mở khung nhận (`DispatchMissionInfo`) ⇒ `QuestFrameAcceptClicked`.
   - opt 1 khi đã có Q xong ⇒ khung trả (`DispatchMissionDemandInfo`) ⇒ Continue/Complete.
   - opt 1 khi chưa xong ⇒ hiện lại menu có dòng opt 2 (vào phó bản). **opt 2 = vào phó bản, chế độ NHAN_TRA tuyệt đối không bấm.**
3. Mỗi Q tối đa **10 lượt/ngày** (`g_TakeTimes = 10`), hết lượt game báo "Số lần nhận nhiệm vụ … hôm nay đã vượt quá 10 lần".
4. Bỏ Q xong phải chờ **15–30 phút** mới nhận lại ("Sau khi từ bỏ nhiệm vụ 30 phút, mới có thể nhận lại nữa").
5. Phó bản cần đội ≥ 3 người, cấp ≥ 30.

### Đánh giá code `mod_q12_to_chau.lua` (Q12-03 agy)
- `ModQ12.TAN_TAM_HOAN` (dòng 27–32): **sai chuỗi** (050220–222 / 1256–1258 / Hoàng Kim Chi Liên). Không được tham chiếu ở đâu nên chưa gây lỗi, nhưng sẽ dẫn sai người đọc sau.
- **Lỗi logic có sẵn từ Q12-02 (nặng hơn):** `StepNhanTra` bước B3 (khoảng dòng 556–580): `ClickAcceptOption` không thấy dòng ⇒ `st.hetLuot[qName] = true` ⇒ có thể `Stop("Q12_HET_LUOT")`. Theo luật 1 ở trên, khi đang giữ Q1 (chưa xong) và bật cả Q2, dòng Q2 **không hiện** ⇒ Auto đánh dấu Q2 hết lượt sai và có thể dừng sai.
- `ModQ12.IDS` đang để "học id" bằng chữ. Sổ Q của KL trả `id = GetPlayerMission_Display(i,7)` = **script id** (log Q bang: `8:600025:-:…`). Có thể gán sẵn `IDS = {Q1=50100, Q2=50101, Q3=50102}` thay vì đoán theo chữ (cần 1 lần kiểm tra trong game, xem câu hỏi Q3).

### Đề xuất Q12-03 (giao agy)
1. Xoá `TAN_TAM_HOAN`, thay bằng bảng đúng: `{ Q1 = {script=50100, mission=1260}, Q2 = {script=50101, mission=1261}, Q3 = {script=50102, mission=1262} }`, ghi chú nguồn Script.dat.
2. Gán sẵn `ModQ12.IDS` = 50100/50101/50102; giữ đường học theo chữ làm dự phòng, và ghi log 1 lần `id` đọc được trong sổ Q để xác nhận.
3. Bấm dòng theo **(script, opt)**: nhận/trả = `(5010x, 1)`; cấm tuyệt đối `(5010x, 2)` và loại 10. Chữ chỉ là dự phòng.
4. Sửa B3: trước khi kết luận "không có dòng nhận", kiểm tra sổ Q có đang giữ Q nào khác của 5010x không:
   - có ⇒ trạng thái `Q12_<Q>_CHO_Q_KHAC` (không đánh dấu hết lượt);
   - không ⇒ mới coi là lỗi/hết lượt.
   Hết lượt chỉ đánh dấu khi bắt được thông báo "vượt quá 10 lần" (hoặc sau N lần liên tiếp không thấy dòng mà sổ Q trống), giống cách QB-06 xử lý thời gian chờ sau khi hủy Q.
5. Thứ tự Q: vì chỉ giữ được 1 Q tại 1 thời điểm, khi bật nhiều Q phải "trả xong Q đang giữ ⇒ mới nhận Q kế"; không nhận song song.

---

## 3. Tàng Bảo Đồ / Trừng Hung Đả Đồ

Server `event_chengxiongdatu.lua` (229020, mission 1200, NPC `odali_chengxiong.lua` ở Đại Lý):
- `g_MissionItem = 40004000` = *Trừng ác lệnh* (CommonItem: lệnh bài do quan phủ Tô Châu phát).
- `g_NeedItemId = 30000000` = *Bảo tàng đồ* ("dùng chuột phải để đến 1 địa điểm"), rơi vào xác quái mục tiêu qua `AddMonsterDropItem`.
- `g_scenePosInfoList`: danh sách scene + vùng (x,z,r) theo cấp, ví dụ Nhạn Nam scene 18 cấp 30–45. Dùng được để đoán nơi quái/đào.
- `300022 cangbaotu.lua` = script dùng bản đồ; `715031` rương; `807000/807001` quái sinh ra khi đào; `229021` phó bản kho báu (≥ 3 người).

### Đánh giá `mod_tang_bao_do.lua` (BTD-2 agy)
- `IsMapItem` dùng `ui.BagItemDefId` (có sẵn trong `kl3d_ui_helpers.lua:701`, Lua `PlayerPackage:GetItemTableIndex`) ⇒ đúng hướng, chạy được.
- `MAP_ITEM_IDS = {30000000, 30505205}`: **bỏ 30505205** (Năng kim danh thiếp). Giữ 30000000.
- `SCRIPT_TRUNG_HUNG/MISSION_TRUNG_HUNG/SCRIPT_KHO_BAU` chưa dùng; chỉ giữ nếu sắp làm phần nhận Q.
- Ưu tiên DLL: `KL3D_BagItemParam(bag)` của Core đã trả `OK|defId|…` ⇒ đề xuất `BagItemDefId` gọi Core trước, Lua sau (đúng quy tắc tiêm DLL; Thương nhân đang dựa cùng hàm Lua nên đổi chung có lợi).
- Chưa có bằng chứng trong log KL rằng 30000000 còn đúng tên "Bảo tàng đồ" trong KL. Cần đối chiếu `commonitem.txt` trong `Config.axp` v100077 (agy đã liệt kê nhưng chưa trích).

---

## 4. Q bang: dùng `scriptIds` agy vừa thêm (đề xuất QB-14)

Bảng `missionId`/`scriptIds` trong `ModQBang` (dòng 52–68) khớp Script.dat. Nhưng:
- `missionId` (1105–1112) **client không đọc được** (sổ Q trả script id), nên chỉ để làm chú thích.
- `scriptIds` chưa được dùng. Đề xuất:
  1. `IsQuestLine(o, chu)`: khi `chu.scriptIds` có, chỉ nhận dòng 600xxx thuộc đúng nhánh, thay vì mọi 600000–600999. Chặn tường minh 600045–600049.
  2. Phân loại Q con theo `m.id` trong sổ Q thay vì đọc chữ memo: ví dụ Khuếch Trương 600024 = đưa thư, 600025 = chỉ điểm đệ tử, 600026 = cứu gia quyến, 600027 = thu thập bảo thạch; Công Trình 600003 tìm khoáng, 600004 diệt tặc (phó bản Khoáng trường), 600005 giao vũ khí, 600006 thu thập (40003090–40003104). Như vậy hết phụ thuộc mã chữ VISCII/TCVN3.
  3. QuocPhong đang có cả `scriptIds` và `ids` (trùng nghĩa): gộp làm một.

---

## 5. REA KL3D v100077 và RVA

- RTTI là đường chính và **vẫn chạy** trên v100077: log 15/12 07:42 "Đọc nhân vật qua CObjectManager: RTTI 0x6727C0". Không cần đuổi RVA mỗi bản vá.
- Agy sửa các hằng `RVA_*` nhưng:
  - `dllmain.cpp`: `RVA_OBJECT_MANAGER` (dòng 60) và `RVA_SCRIPT_SYSTEM` (dòng 25) **không được dùng**; RVA thật sự dùng làm gợi ý là `g_gsObjMgr.oldRva = 0x0026F7C0` và `g_gsScript.oldRva = 0x002820E0` (dòng 186–187) **vẫn là bản cũ**. Đề xuất: cho `GlobalSlot` dùng chính hằng số có tên (một chỗ sửa), hoặc xoá hằng chết. Không gấp.
  - Bin: `KL3DAuto.Core.dll` và `Gui.exe` build 07:39, `dllmain.cpp` sửa 07:59 ⇒ **bin không khớp nguồn**. Bridge.exe build lại 07:59 (khớp).
- Chuỗi mới đáng chú ý:
  - `SHORTCUT_F11F12 apply_hide_other`: game có sẵn ẩn người chơi khác. Có thể dùng thay/kèm "Ẩn game" để nhẹ máy khi treo nhiều acc (cần dò hàm, đúng quy tắc DLL).
  - Bộ **crash dump + đo bộ nhớ** (`stack[%02u] = %p %s+0x%Ix`, `private_bytes`, `largest_free_region`, `Module: %s`): game tự ghi stack khi sập, trong đó sẽ có tên module `KL3DAuto.Core.dll` nếu sập trong code Auto. Liên quan lỗi sập do rò bộ nhớ ảo 12/12: file dump này giúp biết sập do game hay do Auto. Cần biết dump lưu ở đâu và có gửi về server không (câu hỏi Q5).

---

## 6. Phần REA không áp dụng cho Auto

`BAO_MAT_VA_VAN_HANH_SERVER.md` và `BAO_MAT_CHUYEN_SAU_KINH_TE_VA_DUPE.md` là kiểm toán để **vận hành server** (GM list, mật khẩu DB, debug_hook, dupe). Không dùng cho LinhNXAuto. Không đề xuất dựa vào các hàm `AllowableScriptFunc` "không kiểm tra khoảng cách" để gọi từ xa trên server thật của Kiếm Long: đó là lợi dụng lỗi server, rủi ro khoá acc, và trái hướng "gọi đúng hàm game như người chơi" của dự án.

---

## 7. Việc giao agy (thứ tự đề xuất, chờ Sandy duyệt)

| Mã | Việc | File | Ưu tiên |
|---|---|---|---|
| PROC-01 | Gộp mục "21" vào `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` thành 45o, xoá `Auto/THAY_DOI_VA_SUA_LOI.md`; build lại Core + Gui; không commit khi Sandy chưa bảo | changelog, bin | Cao |
| Q12-03 | Mục 2: bảng 050100–102, IDS gán sẵn, bấm theo (script,opt), sửa hết lượt sai khi đang giữ Q khác | `mod_q12_to_chau.lua` | Cao |
| BTD-2a | Bỏ 30505205; `BagItemDefId` gọi `KL3D_BagItemParam` trước | `mod_tang_bao_do.lua`, `kl3d_ui_helpers.lua` | Trung bình |
| QB-14 | Dùng `scriptIds` lọc dòng và phân loại Q con theo id | `mod_q_bang.lua` | Trung bình |
| RVA-01 | `GlobalSlot.oldRva` dùng hằng có tên; xoá hằng chết | `dllmain.cpp`, `KL3DMemory.cs` | Thấp |
| REA-02 | Trích `commonitem.txt` từ `Config.axp` v100077, đối chiếu 30000000/40004000/40004315/40004316/40002000 với server | `REA/KiemLong` | Trung bình |

Test sau khi agy làm (Claude check):
- Lua 5.0.1: biên dịch trong game (io.open + loadstring), không `#`, `%`, `gmatch`.
- Q12: kịch bản giữ Q1 chưa xong + bật Q2 ⇒ phải ra `CHO_Q_KHAC`, không `HET_LUOT`; log 1 lần `id` sổ Q = 50100/50101/50102.
- BTD: bỏ 1 Năng kim danh thiếp vào túi ⇒ không được nhận là bản đồ.
- Bin: thời gian sửa Core.dll ≥ thời gian sửa `dllmain.cpp`.
