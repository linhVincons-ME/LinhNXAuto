# SPEC 46n: Q3 Tô Châu tự ra khỏi phó bản sau khi giết boss

- Ngày: 2026-12-18. Yêu cầu: Sandy 16:55: "sau khi ăn boss và đã nhặt bọc (nếu có), thì đi ra ngoài map, lại tự động trả nhận Q. Hiện tại tôi phải đi ra bằng tay."
- Phân tích: Claude (chỉ đọc). Code: agy.

## 1. Hiện trạng
- `lua/modules/mod_q12_to_chau.lua`, chế độ mặc định `NHAN_TRA` (`StepNhanTra`): chỉ trả / nhận Q ở Tô Châu (scene 1).
- Mục B0: không ở Tô Châu, scene lạ hoặc 79/80/81 thì trả `Q12_TRONG_PB_CHO` và **không làm gì**. Vì vậy giết boss xong nhân vật đứng yên trong phó bản, Sandy phải tự chạy ra.
- `StepDemo` cũ cũng không có đoạn ra phó bản.
- Log 18/12 11:02-11:11: Q3 XONG khoảng 2 phút một vòng (2 nhân vật), mỗi vòng Sandy chạy ra tay.

## 2. Phó bản Q3 (đọc script server TLBB cùng gốc, `Public/Data/Script/event/xunhuan/field_fastness.lua` = 050102)
| Mục | Giá trị |
|---|---|
| Tên Q | Sào huyệt của phỉ, mission 1262, script 50102, NPC Tiền Hoành Vũ (Tô Châu 62,162) |
| Bản đồ phó bản | `yewai.scn` (Dã ngoại sơn trại). `SceneInfo.ini` [scene48] `clientres=80` → **client thấy scene 80** (khớp iAuto `Class513.Int32_3 = 80`) |
| Điểm vào | (11,24) |
| Mục tiêu | giết 1 quái id 4130 (thủ lĩnh phỉ, group 0). Giết xong server đặt Q **hoàn thành** cho cả đội (`SetMissionByIndex(..., 0, 1)`) |
| Cổng ra | `Public/Scene/yewai_area.ini`: vùng `left=8 top=19 right=13 bottom=24`, script 050105 (`fastness_exit.lua`): bước vào vùng là `TransferFunc` về Tô Châu **(60,161)** |
| Tự đẩy ra | Không: giết boss không bật cờ rời (param 4). Phó bản chỉ đóng khi hết 30 phút hoặc không còn người. Phải tự đi vào cổng. |
| Client có map | `Scene.axp` có `yewai` (cùng tên). |

=> Cách ra **như người chơi**: chạy tới giữa vùng cổng (10,21) trong scene 80. Không cần gọi hàm lạ, không gửi gói.
iAuto cũng ra bằng cách "đi tới NPC 63,163 map 1" qua dịch vụ đường đi trên web của nó (không chép được), tức là chạy vào cổng.

## 3. Hành vi mới (chỉ Q3, chỉ khi ô Q3 đang tích)
Trong B0 của `StepNhanTra`, trước khi trả `Q12_TRONG_PB_CHO`:
1. Điều kiện: `ui.GetScene() == 80` và có Q3 trong sổ (`FindMissionFor(missions,"Q3")`) ở trạng thái **XONG** (`m.done`). Q3 chưa xong / không có Q3 / scene khác: giữ nguyên như cũ (đứng chờ).
2. Nhân vật chết: trả `Q12_Q3_PB_CHET`, không làm gì.
3. **Nhặt bọc**: từ lúc thấy XONG, chờ ít nhất 3 s (bọc rơi), rồi trong tối đa 20 s: còn bọc trong bán kính `C.BanKinh` (15) thì gọi `KL3DUI.LootBoxStep(C.BanKinh, nowMs)` rồi `KL3DUI.PickAll()`; hết bọc 2 lần kiểm liên tiếp (cách nhau ≥1 s) hoặc quá 20 s thì đi luôn. Trả `Q12_Q3_PB_NHAT`.
4. **Ra**: `KL3DUI.SetAutoTrain(false)` một lần, rồi `GAutoAdapter.MoveTo(10, 21, 80, nowMs, 1)`. Trả `Q12_Q3_PB_RA`.
   - Tới nơi (ARRIVED) mà 8 s sau vẫn ở scene 80: tính 1 lần hỏng, đi ra ngoài vùng tới (11,28) rồi lại vào (10,21) (đi vào vùng mới kích hoạt `OnEnterArea`).
   - Hỏng 3 lần hoặc quá 2 phút kể từ lúc bắt đầu ra: `Stop("Q3_KHONG_RA_DUOC_PB")` (module dừng, bỏ tích như các lỗi dừng khác), log rõ vị trí hiện tại.
5. Ra tới Tô Châu (scene 1): xoá trạng thái ra-phó-bản; luồng B2 (trả) / B3 (nhận, đếm vòng, đủ vòng thì dừng) chạy như hiện có.
6. Log (qua `Log` của module, tiền tố "Q1/Q2/Q3 Tô Châu:"), mỗi việc 1 lần:
   - "Q3 xong trong phó bản tại (x,y), nhặt bọc rồi ra cổng (10,21)."
   - "Q3 nhặt bọc xong / hết 20 s, đi ra cổng."
   - "Q3 tới cổng nhưng chưa ra (lần n/3), thử lại."
   - "Q3 đã ra khỏi phó bản, về Tô Châu."
7. Không thêm ô GUI. Không đổi `StepDemo`, không đổi Q1/Q2.

## 4. Kiểm tra
1. luac LuaPlus.dll: `mod_q12_to_chau.lua` sạch.
2. Giả lập: (a) scene 80 Q3 đang làm → đứng chờ như cũ; (b) Q3 xong, có bọc → nhặt rồi ra; (c) không bọc → chờ 3 s rồi ra; (d) bọc không nhặt được → hết 20 s rồi ra; (e) tới cổng không đổi map 3 lần → Q12_DUNG; (f) quá 2 phút → Q12_DUNG; (g) ra tới Tô Châu → trạng thái xoá, B2 chạy; (h) chết → không làm gì; (i) ô Q3 tắt → không ra.
3. Build GUI file riêng (không đổi C# thì vẫn build để chắc).
4. Sandy thử: ô Q3 + Tự trả + Tự nhận, vào phó bản, giết boss, xem log 4 dòng ở mục 3.6. Nếu toạ độ cổng ở Kiếm Long khác, log "tới cổng nhưng chưa ra" sẽ hiện: gửi lại vị trí cổng thật.

## 5. Rủi ro
- Toạ độ cổng lấy từ server TLBB gốc, Kiếm Long có thể đổi. Có thoát kẹt (3 lần / 2 phút) nên không lặp vô hạn.
- Nhân vật khác trong đội chưa nhặt xong: mỗi nhân vật tự xét, không chờ nhau.
