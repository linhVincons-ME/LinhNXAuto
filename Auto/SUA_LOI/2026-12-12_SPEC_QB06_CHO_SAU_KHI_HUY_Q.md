# SPEC cho agy: Q bang – sau khi hủy Q, game ẩn dòng nhận Q một lúc => Auto đừng coi là hết lượt (QB-06)
Claude phân tích 12/12. agy code. Changelog mục mới **45e (QB-06)**. Tuân thủ Lua 5.0.1 (không `#`, không `%`, không `string.gmatch/match`, không `s:method()`).
Chỉ sửa `lua/modules/mod_q_bang.lua` (+ changelog + `KL3DUI.Version` nếu file đó đang giữ version). Không đụng module khác.

## Bằng chứng (bin/logs/Auto_2026-12-12.log, nhân vật ZzHàNhizZ)
Lặp 3 lần giống hệt: 11:14:58 Khuếch Trương (NPC Đông Phù Dung), 11:38:52 Khuếch Trương, 13:29:12 Thương Nghiệp (NPC Mộc Dịch).
1. Nhận được Q tìm nguyên liệu, ô "Hủy Q Bang Nguyên Liệu" bật => `Tim()` gọi `Abandon(... "nguyên liệu")`.
2. 1–4 s sau `Cycle()` nói lại NPC: dòng "Nhiệm vụ khuếch trương" đã bị game ẩn; `ClickName` trúng dòng khác => hội thoại chỉ còn
   `#{City_Expand_Mission_Help}` hoặc "Chức năng này sắp được thực hiện".
3. `CountMiss` ×3 (~20 s) => `st.out[chu]=true` => mọi chữ đã tick đều out => `Stop("HET_LUOT")`.
4. Sau lần hủy 11:14:59, tới 11:17:40 nhân vật đã có lại Q Khuếch Trương => thời gian ẩn < ~3 phút (con số chính xác ở script server, client không có).
Lỗi chung cho MỌI NPC Q bang (cả 8 chữ dùng chung `CountMiss`, gọi từ `Cycle` ~dòng 943 và `QuocPhong` ~dòng 1502).
Phụ: 11:14:58 và 11:14:59 gửi lệnh hủy 2 lần cho cùng 1 Q (bước sau sổ Q chưa kịp cập nhật).

## Sửa
### Q1. Ghi giờ hủy theo chữ
- Trong `Abandon(list, pred, why)` (~dòng 1124): với mỗi Q bị hủy, tìm chữ `c` trong `ModQBang.CHU` có `MissionOf(c, { m }) ~= nil`;
  đặt `st.huyAt = st.huyAt or {}`, `st.huyAt[c.id] = st.stepAt or 0` (st.stepAt = nowMs của bước hiện tại, xem `StepInner`).
  Đồng thời `st.tries[c.id] = 0` (lượt hụt đếm lại từ đầu sau khi hủy).
- Áp dụng cho cả 3 chỗ gọi: nguyên liệu (~1275), Binh 600032 (~1487), Q hỏng (~2323).

### Q2. Chống hủy lặp
- Trong `Abandon`: giữ `st.huyIdAt[m.id]` (hoặc theo `m.idx` khi id <= 0). Nếu cùng Q đã gửi hủy trong 5 s gần nhất thì bỏ qua (không gửi lại, không log "hủy Q").

### Q3. Trong thời gian chờ sau khi hủy: không tính nhận hụt
- Hằng số cấu hình: `if C.ChoSauHuyMs == nil then C.ChoSauHuyMs = 300000 end` (5 phút) và `C.ChoSauHuyThuLaiMs` = 30000 (30 s). Khai báo cạnh các `C.*` đầu file.
- Hàm `local function DangChoHuy(chu, nowMs)`: trả true nếu `st.huyAt[chu.id]` có và `nowMs - huyAt < C.ChoSauHuyMs` (nowMs < huyAt cũng coi là hết chờ, xoá mốc).
- Ở `Cycle` và nhánh None của `QuocPhong`, TRƯỚC `CountMiss`: nếu không có Q (`not m`) và `DangChoHuy(chu, nowMs)`:
  - Nếu có chữ khác đã tick, chưa out, không đang chờ hủy => để vòng chọn chữ (xem Q4) làm chữ đó trước; ở đây chỉ cần trả trạng thái.
  - Nếu chưa tới lượt thử lại (`nowMs - (st.huyTry[chu.id] or 0) < C.ChoSauHuyThuLaiMs`) => trả `"CHO_SAU_HUY_" .. số giây còn lại` (KHÔNG queue gì, đứng yên trong thành, tắt auto-train như hiện tại).
  - Tới lượt thử lại => `st.huyTry[chu.id] = nowMs`, chạy tiếp hàng đợi nói NPC/nhận như bình thường nhưng KHÔNG gọi `CountMiss`.
  - Log 1 lần khi bắt đầu chờ: `"Q bang: chữ X vừa hủy Q - game ẩn dòng nhận Q, chờ tối đa N s rồi nhận lại (không tính hụt)."`
- Hết `C.ChoSauHuyMs` mà vẫn không có Q => xoá `st.huyAt[chu.id]`, từ đó `CountMiss` chạy như cũ (hụt 2 lần thật mới out).
- Khi đọc được Q của chữ đó trong sổ (nhánh `if m then st.tries[chu.id] = 0`) => xoá `st.huyAt[chu.id]`, `st.huyTry[chu.id]`, log "nhận lại Q sau khi hủy (sau N s)".

### Q4. Chọn chữ & điều kiện dừng HET_LUOT (~dòng 2300–2306)
- Vòng chọn chữ: ưu tiên chữ đầu tiên (theo `OrderedChu`) chưa out và KHÔNG đang chờ hủy; nếu không có thì lấy chữ đầu tiên chưa out (đang chờ hủy) để Q3 xử lý chờ.
  Lưu ý: chỉ chuyển chữ khi chữ đang chờ không có Q trong sổ; chữ đang có Q dở thì vẫn làm như cũ.
- `Stop("HET_LUOT")` chỉ khi mọi chữ đã tick đều out (giữ nguyên) – nhờ Q3 chữ đang chờ hủy sẽ không bị out sớm.
- `ModQBang.ResetTam()` giữ thêm `huyAt` (như `out`); `ModQBang.Reset()` xoá hết như cũ.
- Dòng chẩn đoán ~2170 (`thu_tu=`) thêm hậu tố `(cho_huy Ns)` cho chữ đang chờ.

### Q5. Xây Dựng: bang không có công trình
- Log 08:12: Trịnh Vô Danh trả "Trong bang hình như không có xây dựng cái gì" => Q Xây Dựng không nhận được do trạng thái bang, không phải hết lượt.
- Trong `Cycle` (dòng `LogOptions("sau khi bam dong Q ...")`), nếu `chu.id == "XayDung"` và hội thoại có cụm (so bằng `U().GL`) "không có xây dựng" =>
  `st.out[chu.id] = true`, log `"Q bang: Xây Dựng - bang không có công trình đang xây, bỏ chữ này."`, đặt cờ `st.outLyDo[chu.id] = "XAY_DUNG_BANG_KHONG_CO_CONG_TRINH"`.
- Khi mọi chữ out: nếu toàn bộ chữ out đều có cùng 1 `outLyDo` thì `Stop(lý do đó)` thay vì `HET_LUOT` (để người dùng biết nguyên nhân thật). Còn lại giữ `HET_LUOT`.

## Không làm
- Không tự hủy Q ở chỗ mới; không đổi luồng trả/nhận Q đang chạy được.
- Không đổi chốt 15 phút cùng 1 Q (chỉ sửa chú thích dòng ~2344: "hủy Q bang thì game ẩn dòng nhận Q vài phút").

## Kiểm thử (Claude sẽ tự kiểm sau khi agy xong)
1. Quét cú pháp Lua 5.0 (không `#`, `%`, `gmatch`, `:match`, `goto`...), cân `end`.
2. Đọc diff: mọi đường gọi `CountMiss` đã chặn khi `DangChoHuy`; Abandon ghi `huyAt` cho cả 3 lý do; không còn hủy lặp trong 5 s.
3. Chạy thật Hà Nhi bật "Hủy Q Bang Nguyên Liệu": log có "chờ ... rồi nhận lại", sau ≤ 5 phút có "nhận lại Q sau khi hủy", không còn `QB_DUNG_HET_LUOT` ngay sau khi hủy.

## Changelog
Thêm mục `### 45e. [QB-06] Q bang: chờ rồi nhận lại sau khi hủy Q (game ẩn dòng nhận Q), chống hủy lặp, lý do dừng Xây Dựng (SUA_LOI/2026-12-12_SPEC_QB06_CHO_SAU_KHI_HUY_Q.md, 12/12/2026)` vào `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, ghi nguyên nhân + các thay đổi.

## Nếu vướng
Ghi vào cuối báo cáo mục **"CÂU HỎI CHO CLAUDE"**, không tự sửa ngoài phạm vi spec.
