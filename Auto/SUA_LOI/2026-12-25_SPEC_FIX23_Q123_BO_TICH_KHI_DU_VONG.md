# SPEC FIX-23: Q1/Q2/Q3 Tô Châu tự bỏ tích khi đủ số vòng

Ngày 25/12/2026. Sandy: "sau khi hoàn thành đủ số vòng Q (số nhập ở ô Tự trả), auto cần bỏ tích ra". Claude viết spec + review, agy viết code.

## Nguyên nhân
1. `Stop("Q12_DU_VONG")` chỉ chạy khi MỌI ô đang tích đều đủ vòng. Ô đủ trước vẫn giữ tích.
2. Số vòng đếm lúc NHẬN Q (`_DA_NHAN`), không phải lúc trả xong.
3. 25/12 02:03:25: đang nhận Q3 nhưng còn đứng cạnh Hoa Kiếm Vũ, hộp thoại của ông này mở => nhận nhầm Q2 (50101), đếm cho Q3 và ghi `IDS.Q3 = 50101`.

## Quy tắc
CHỈ sửa `.ai/fix23/mod_q12_to_chau.lua` và `.ai/fix23/MainForm.cs`, báo cáo ở `.ai/briefs/FIX23_bao_cao.md`. KHÔNG đụng `lua/`, `src/`, `bin/`; không chạy terminal, không git. Lua 5.0.1 (không `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, `\` trong chuỗi). C# .NET 4.0 (không `?.`, `$""`, `nameof`). Chỉ sửa đúng mục dưới. Chưa rõ thì ghi "CÂU HỎI CHO CLAUDE".

## A. Lua — `StepNhanTra`
1. **Đếm lúc trả xong.** Chỗ `Log("đã trả ...")` / `return tag .. "DA_TRA"`: nếu `C.DemTra == true` thì tăng `C.Dem1/2/3` của `p.q` thêm 1 ngay (để nhịp sau không nhận dư một vòng trước khi GUI đẩy cấu hình). Thêm "x/y" vào câu log. Không có `C.DemTra` (GUI cũ) thì không tăng. Khởi tạo đầu file: `if C.DemTra == nil then C.DemTra = false end`.
2. **Bỏ tích từng ô.** Ngay sau vòng lặp B1 (đã có `states`), trước B2: với từng `qName` theo `ModQ12.ORDER`, nếu `C[qName]`, `states[qName] == "KHONG_CO"` và `IsDuVong(qName)`: ghi log `Qx: đã đủ <Dem>/<SoVong> vòng hôm nay, bỏ tích. Muốn chạy thêm thì tăng số vòng rồi tích lại.`, đặt `C[qName] = false`, xoá `st.activeOp`, `st.nextCheckAt = 0`, `return "Q12_XONG_" .. qName`. Áp dụng cả khi tắt "Tự nhận Q". Q đang làm hoặc chờ trả thì KHÔNG bỏ tích.
3. **Không nhận nhầm Q khác.**
   - `TalkToNpcNhanTra`: hộp đang mở mà nhân vật không ở `n.scene` hoặc cách (n.x, n.y) > 8 ô thì `ui.NpcClose()` rồi đi tiếp như chưa mở, không trả `"OPEN"`.
   - `ClickAcceptOption` và `ClickReturnOption`: nhánh dự phòng theo `KEYS1` bỏ qua dòng có `IsQ12Script(x.script)` mà khác `n.script`.
   - Nhánh `p.kind == "NHAN"`: nếu `newM.id` là script (`ModQ12.SERVER[k].script`) của Q khác `p.q`: ghi log "nhận nhầm Qk", KHÔNG ghi `ModQ12.IDS[p.q]`, `st.pending = nil`, `st.nextCheckAt = 0`, đặt `st.lastState[k]`, trả `"Q12_" .. k .. "_NHAN_NHAM"`.
   - Đầu file, sau khi đặt `IDS`: nếu `IDS.Qx` bằng script của Q khác thì đặt lại về script của chính nó.

## B. `MainForm.cs`
1. Chuỗi cấu hình ModQ12 (dòng ~6082): thêm `c.DemTra = true;`.
2. Đổi 3 dòng `Q12_Qx_DA_NHAN` thành `Q12_Qx_DA_TRA` (đếm lúc trả xong). `IncrementQ12Dem` giữ nguyên.
3. Thêm: `st == "Q12_XONG_Q1"` thì `StopQuestBox(acc, _cboxQ1, "ModQ12", "Q1 Tô Châu", "đủ số vòng", "ModQ12.Config.Q1 = false")`; tương tự Q2, Q3. Chỉ bỏ tích đúng ô đó.
4. Tooltip ô số vòng: "Số vòng mỗi Q mỗi ngày (server cho 10). Trả đủ số vòng thì tự bỏ tích ô Q đó."
