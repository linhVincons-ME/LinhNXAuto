# Báo cáo agy 46n: Q3 Tô Châu tự ra khỏi phó bản

## Đã sửa
1. **`lua/modules/mod_q12_to_chau.lua`**
   - **Dòng 537–561:** Thêm hàm local `CountLootBoxesInRadius(ui, rad)` đọc `KL3D_ListTrippers()` (bọc `pcall`, kiểm tra `type`), tách từng mục `sid,I,x,y,...` theo `;` và đếm bọc loại `I` trong bán kính `rad` (`C.BanKinh`). Không có `KL3D_ListTrippers` thì trả `0`.
   - **Dòng 563–683:** Thêm hàm local `StepQ3RaPhoBan(st, nowMs)` đặt trước `StepNhanTra`:
     - Chỉ chạy khi `C.Q3` bật, `U().GetScene() == 80`, và `FindMissionFor(Q.ReadMissions(), "Q3")` có `m.done == true`; ngược lại đặt `st.q3pb = nil` và trả `nil`.
     - Chết (`ui.IsDead()`) → trả `"Q12_Q3_PB_CHET"`.
     - Khởi tạo `st.q3pb = { at, phase="NHAT", noBox=0, lastBoxAt, raAt, arriveAt, fails=0, nudge=false }` và log `"Q3 xong trong phó bản tại (x,y), nhặt bọc rồi ra cổng (10,21)."`.
     - Phase `NHAT`: chờ ít nhất 3 s; còn bọc trong bán kính `C.BanKinh` thì gọi `KL3DUI.LootBoxStep(rad, nowMs)` rồi `KL3DUI.PickAll()` (bọc `pcall`); hết bọc 2 lần liên tiếp cách nhau `>= 1 s` hoặc quá 20 s thì log `"Q3 nhặt bọc xong / hết 20 s, đi ra cổng."`, gọi `KL3DUI.SetAutoTrain(false)` 1 lần và chuyển sang phase `RA`. Trả `"Q12_Q3_PB_NHAT"`.
     - Phase `RA`: quá 2 phút từ `raAt` → log vị trí + `return Stop("Q3_KHONG_RA_DUOC_PB")`. Gọi `GAutoAdapter.MoveTo(tx, ty, 80, nowMs, 1)` với `(10,21)` (hoặc `(11,28)` khi `nudge == true`). Tới `(10,21)` (`"ARRIVED"`) mà 8 s sau vẫn ở scene 80 → tăng `fails`; lần 1–2 log `"Q3 tới cổng nhưng chưa ra (lần n/3), thử lại."` và bật `nudge = true` (đi `(11,28)` rồi quay lại `(10,21)`); lần 3 log rõ vị trí hiện tại + `return Stop("Q3_KHONG_RA_DUOC_PB")`. Trả `"Q12_Q3_PB_RA"`.
   - **Dòng 703–707:** Trong B0 của `StepNhanTra` (`if not inToChau then`, ngay sau `st.q = nil st.pending = nil st.activeOp = nil`), gọi `StepQ3RaPhoBan(st, nowMs)`; nếu có kết quả thì đặt `st.nextCheckAt = 0` và `return r` (B0 chạy trước khối kiểm tra `st.nextCheckAt`, không bị `SetIdleWait` chặn).
   - **Dòng 720–724:** Khi đã về Tô Châu (`inToChau`) và `st.q3pb ~= nil`: log `"Q3 đã ra khỏi phó bản, về Tô Châu."`, đặt `st.q3pb = nil` và `st.nextCheckAt = 0` để luồng B1/B2 chạy ngay.
   - Đã rà soát chuẩn Lua 5.0.1 (không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, `\` trong chuỗi, `L[`). Không sửa `StepDemo`, Q1/Q2, GUI hay file khác.

2. **`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`**
   - **Dòng 2886–2898:** Thêm mục `### 46n.` ở cuối file theo cùng định dạng mục 46i–46m.

## Câu hỏi / Lưu ý
- Không chạy lệnh terminal theo yêu cầu brief (chưa chạy `luac` / giả lập / build).
- Không có câu hỏi mở; sẵn sàng cho bước review và chạy thử giả lập 9 ca theo spec mục 4.
