# Đặc tả cho agy: Hà Nhi "đi đi lại" mãi ở Võ Đương (11/12/2026 21:42 → 22:10+)

## Log (`bin\logs\Auto_2026-12-11.log`, ZzHàNhizZ)
- 21:41:53: dịch trạm Tô Châu (Lý Thừa Phong) đưa nhân vật sang **map 12 Núi Võ Đương**, Q Khuếch Trương 600026 "tìm Trương Huyền Tố (77,85)".
- 21:42:09 → 22:10:36: **"Ket tai (171,121) map 12 -> dich (77,85)"** lặp liên tục. Có 8 lần "Ket han … sau 12 lan" (21:43:50, 21:46:06, … 22:09:26).
  - Sau mỗi lần KET_HAN, nhánh R3 chờ 30 s rồi thử lại 12 cách đi vòng (`thu cach 1..6`: (77,85), (142,116), (77,121), (142,85), (142,125)…). Đây là cảnh "đi đi lại" Sandy thấy.
  - `act=2` (game báo đang chạy) và `cuoi=1` (đang cưỡi), nhưng **toạ độ đọc được không đổi suốt gần 30 phút**.
- 21:58:05: chốt Q bang "chạy tới NPC quá 12 phút, bỏ lượt" dừng Q. 22:07 Sandy xoá trạng thái, Auto lặp lại y hệt.

## Nguyên nhân
1. **Nhân vật không rời được (171,121)**, dù game nhận lệnh chạy (`act=2`). Có 2 khả năng, chưa phân biệt được từ log:
   - (a) server kéo nhân vật về chỗ cũ (lệch vị trí sau dịch trạm, hoặc vướng địa hình);
   - (b) `Player:GetPos()` trả toạ độ cũ.
2. **Auto không có điểm dừng cho kẹt cứng cùng map.** R3 (thử lại sau 30 s) đúng cho kẹt tạm, nhưng kẹt cứng thì lặp vô hạn. `Patrol.Step` đã có `KET_CUNG` (44k), còn `MoveTo` cùng map (Q bang, KLQuest, Thương nhân) thì chưa.

## Sửa (`lua/gauto_adapter.lua` + `lua/modules/mod_q_bang.lua`)

### 1. `MoveTo` cùng map: phát hiện kẹt cứng
- Khi trả `KET_HAN`, lưu `mv.ketPos = {x, y}` và tăng `mv.ketRounds` (chỉ tăng khi vị trí hiện tại cách `mv.ketPos` < 3 ô).
- Reset `ketRounds` khi `ARRIVED`, khi đổi `destKey`, hoặc khi nhân vật đã dịch ra xa `ketPos` ≥ 3 ô.
- Khi `ketRounds >= 2`, tức 2 vòng KET_HAN khoảng 5 phút mà vẫn đứng nguyên chỗ:
  - **không** thử lại sau 30 s nữa;
  - trả `false, "KET_CUNG"`;
  - ghi log 1 lần mỗi 60 s: `Nhân vật kẹt cứng tại (x,y) map m (act=…, cưỡi=…), đã thử 24 cách. Hãy kéo ra bằng tay hoặc thoát vào lại.`

### 2. Thử thoát trước khi báo kẹt cứng (ở vòng KET_HAN đầu tiên)
- Đang cưỡi (`cuoi=1`) thì **xuống ngựa** (`GAutoAdapter.Ride(false, nowMs)`) rồi mới cho vòng thử lại. Đặt `RideDist = 0` cho đích này để vòng sau không lên ngựa lại.
- Ghi chẩn đoán 1 lần: so `Player:GetPos()` với toạ độ đọc từ Core (`KL3D_ListNpcs` có chính mình hay không; nếu không có thì bỏ qua). Mục đích là phân biệt (a) và (b) ở trên.

### 3. Q bang xử lý `KET_CUNG`
- Ở mọi chỗ gọi `MoveTo` trong `mod_q_bang.lua` (`TalkAt` dòng ~340, `MOVE` step), khi nhận `KET_CUNG` thì dừng Q bang ngay bằng `Stop("KET_CUNG tai (x,y) map m")`. Không chờ chốt 12–15 phút.
- Không tự huỷ Q: Q vẫn còn làm được sau khi Sandy kéo nhân vật ra.
- `kl_quest.lua` (`TalkAt` / `TalkAtRaw`) và Thương nhân `GoNpc`: trả trạng thái `KET_CUNG` lên module, module dừng giống hệt.

### 4. Changelog
Ghi mục mới vào `THAY_DOI_VA_SUA_LOI.md` và nâng `KL3DUI.Version`.

## Kiểm tra
- `luac -p` và luật Lua 5.0. Chỉ sửa Lua nên không cần build; Auto tự nạp lại.
- Dựng lại tình huống ở map 12 (171,121): sau khoảng 5 phút log phải có "kẹt cứng" và Q bang **DỪNG**, không còn "đi đi lại".
