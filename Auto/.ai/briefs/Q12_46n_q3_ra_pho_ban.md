# Brief agy 46n: Q3 Tô Châu tự ra khỏi phó bản

Đọc kỹ SUA_LOI/2026-12-18_SPEC_46N_Q3_TU_RA_MAP.md (mục 3 là yêu cầu). CHỈ sửa:
- lua/modules/mod_q12_to_chau.lua
- SUA_LOI/THAY_DOI_VA_SUA_LOI.md (thêm mục 46n ở cuối, cùng kiểu các mục 46i-46m)

## Việc
1. Viết hàm local `StepQ3RaPhoBan(st, nowMs)` đặt TRƯỚC `StepNhanTra`, trả chuỗi trạng thái hoặc nil (nil = không áp dụng, B0 làm như cũ).
   - Chỉ chạy khi `C.Q3` và `U().GetScene() == 80`. Ngược lại: `st.q3pb = nil` và trả nil.
   - `local m = FindMissionFor(Q.ReadMissions(), "Q3")`; `m == nil or not m.done` → `st.q3pb = nil`, trả nil.
   - `U().IsDead()` → trả "Q12_Q3_PB_CHET".
   - Trạng thái lưu trong `st.q3pb = { at=, phase="NHAT"|"RA", noBox=, lastBoxAt=, raAt=, arriveAt=, fails=, nudge= }`.
   - Phase NHAT: như spec 3.3. Đếm bọc bằng `KL3D_ListTrippers()` (pcall, type check; mục kiểu "sid,I,x,y,..." cách nhau ";" — xem cách `KL3DUI.LootBoxStep` trong lua/kl3d_ui_helpers.lua phân tích chuỗi) trong bán kính `C.BanKinh`. Có bọc: gọi `KL3DUI.LootBoxStep(C.BanKinh, nowMs)` rồi `KL3DUI.PickAll()` (pcall cả hai). Không có hàm KL3D_ListTrippers thì coi như không bọc.
   - Phase RA: như spec 3.4. Dùng `GAutoAdapter.MoveTo(x, y, 80, nowMs, 1)`; giá trị thứ 2 là trạng thái ("ARRIVED" khi tới). Lần thử lại đi (11,28) trước rồi (10,21).
   - Dừng: `return Stop("Q3_KHONG_RA_DUOC_PB")` (Stop đã có; nó reset State).
   - Log đúng các câu spec 3.6, mỗi câu 1 lần cho mỗi vòng. Chuỗi tiếng Việt có dấu trong file này đang dùng theo cách nào thì dùng y như vậy (xem các Log hiện có).
2. Trong B0 của `StepNhanTra`, ngay trong `if not inToChau then`, SAU dòng `st.q = nil st.pending = nil st.activeOp = nil`, gọi `local r = StepQ3RaPhoBan(st, nowMs)`; `if r then return r end`. Chú ý: không để `SetIdleWait` (nextCheckAt +2 s) chặn bước ra; kiểm tra xem `nextCheckAt` có đang làm StepNhanTra bỏ qua tick không, nếu có thì đảm bảo khi `st.q3pb` đang chạy vẫn được gọi mỗi tick.
3. Khi ở Tô Châu (`inToChau`) mà `st.q3pb ~= nil`: log "Q3 đã ra khỏi phó bản, về Tô Châu." rồi `st.q3pb = nil`, chạy tiếp như cũ.
4. Lua 5.0.1: KHÔNG dùng #, %, gmatch/match, ..., s:method(), backslash trong chuỗi, biến tên L theo sau [. Dùng table.getn, string.find, string.sub, math.mod.
5. KHÔNG đổi StepDemo, Q1/Q2, GUI, file khác. KHÔNG chạy lệnh terminal.

Ghi báo cáo ngắn vào .ai/briefs/Q12_46n_bao_cao.md: đã sửa gì, dòng nào, câu hỏi nếu có.
