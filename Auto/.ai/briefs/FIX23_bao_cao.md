# Báo cáo thực hiện FIX-23: Q1/Q2/Q3 Tô Châu tự bỏ tích khi đủ số vòng

Ngày: 25/12/2026
Spec: `SUA_LOI/2026-12-25_SPEC_FIX23_Q123_BO_TICH_KHI_DU_VONG.md`

## Phạm vi chỉnh sửa
Chỉ sửa 2 file trong `.ai/fix23/`:
- `.ai/fix23/mod_q12_to_chau.lua`
- `.ai/fix23/MainForm.cs`

Không đụng `lua/`, `src/`, `bin/`, không chạy terminal, không dùng git.

## Chi tiết thay đổi

### A. Lua (`.ai/fix23/mod_q12_to_chau.lua`)
1. **Đếm lúc trả xong (`C.DemTra`):**
   - Đầu file (dòng 25): thêm `if C.DemTra == nil then C.DemTra = false end`.
   - Trong `StepNhanTra`, nhánh `p.kind == "TRA"` khi trả xong (dòng 1024-1033): nếu `C.DemTra == true` thì tăng ngay `C.Dem1`/`C.Dem2`/`C.Dem3` theo `p.q` thêm 1 trước khi trả `"Q12_<Q>_DA_TRA"`. Nếu `C.DemTra` không bật (GUI cũ) thì không tăng.
   - Bổ sung tỷ số `x/y` (`GetDem(p.q)/SoVong`) vào câu log `"đã trả ..."`.
2. **Bỏ tích từng ô khi đủ số vòng:**
   - Ngay sau vòng lặp B1 và trước B2 (dòng 1132-1143): duyệt `qName` theo `ModQ12.ORDER`; nếu `C[qName]` đang bật, `states[qName] == "KHONG_CO"` và `IsDuVong(qName)` thì ghi log `<Qx>: đã đủ <Dem>/<SoVong> vòng hôm nay, bỏ tích. Muốn chạy thêm thì tăng số vòng rồi tích lại.`, đặt `C[qName] = false`, `st.activeOp = nil`, `st.nextCheckAt = 0`, trả `"Q12_XONG_" .. qName`.
   - Áp dụng cả khi tắt `"Tự nhận Q"`; không bỏ tích khi Q đang làm (`DANG_LAM`), chờ trả (`XONG`) hoặc thất bại (`THAT_BAI`).
3. **Không nhận nhầm Q khác:**
   - Đầu file sau khi khởi tạo `ModQ12.IDS` (dòng 36-43): nếu `ModQ12.IDS[qName]` trùng `ModQ12.SERVER[other].script` của Q khác thì đặt lại về `ModQ12.SERVER[qName].script`.
   - `TalkToNpcNhanTra` (dòng 250-256): khi hộp thoại NPC đang mở nhưng nhân vật không ở `n.scene` hoặc khoảng cách tới `(n.x, n.y)` > 8 ô (hoặc tọa độ nil) thì gọi `ui.NpcClose()` và đi tiếp như chưa mở thay vì trả `"OPEN"`.
   - `ClickReturnOption` và `ClickAcceptOption` (dòng 469-473, 490-494): nhánh dự phòng theo `ModQ12.KEYS1` bỏ qua dòng có `IsQ12Script(xsc)` mà `xsc ~= n.script`.
   - Nhánh `p.kind == "NHAN"` (dòng 1052-1061): nếu `newM.id` trùng `ModQ12.SERVER[k].script` của Q khác `p.q` thì ghi log `"nhận nhầm <k> ..."`, không ghi `ModQ12.IDS[p.q]`, đặt `st.lastState[k] = MissionState(newM)`, `st.lastReturnedQ = nil`, `st.pending = nil`, `st.nextCheckAt = 0`, trả `"Q12_" .. k .. "_NHAN_NHAM"`.

### B. C# (`.ai/fix23/MainForm.cs`)
1. **Cấu hình `ModQ12`** (`BuildModuleConfigLua`, dòng 6086): thêm `c.DemTra = true;` vào chuỗi Lua cấu hình `ModQ12`.
2. **Đếm lúc trả xong** (dòng 5797-5799): đổi 3 nhánh `Q12_Q1_DA_NHAN` / `Q12_Q2_DA_NHAN` / `Q12_Q3_DA_NHAN` sang `Q12_Q1_DA_TRA` / `Q12_Q2_DA_TRA` / `Q12_Q3_DA_TRA`, giữ nguyên `IncrementQ12Dem`.
3. **Bỏ tích đúng từng ô** (dòng 5800-5802): thêm xử lý `Q12_XONG_Q1`, `Q12_XONG_Q2`, `Q12_XONG_Q3` gọi `StopQuestBox` cho đúng `_cboxQ1` / `_cboxQ2` / `_cboxQ3` với lý do `"đủ số vòng"` và lệnh tắt riêng `ModQ12.Config.Qx = false`.
4. **Tooltip ô số vòng** (dòng 1326-1328): cập nhật tooltip cho `_numQ12SoVong` và `lblQ12Vong` thành `"Số vòng mỗi Q mỗi ngày (server cho 10). Trả đủ số vòng thì tự bỏ tích ô Q đó."`.

## Kiểm tra tuân thủ
- **Lua 5.0.1:** Không dùng `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, dấu `\` trong chuỗi.
- **C# .NET 4.0:** Không dùng `?.`, `$""`, `nameof`.
- **Chưa rõ / Câu hỏi cho Claude:** Không có (spec rõ ràng, không vướng điểm mơ hồ).
