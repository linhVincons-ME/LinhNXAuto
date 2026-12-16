# SPEC QB-16: Q bang hội tự đóng (45w)

Sandy duyệt sửa cả 5 phần ngày 15/12/2026. Log 12/12 đến 15/12 có 19 lần tự đóng, chỉ 3 lần đúng.

Chỉ sửa `lua/modules/mod_q_bang.lua` và thêm mục `### 45w. [QB-16]` vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không sửa C#/C++, không chạy lệnh terminal. Lua 5.0.1: không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, không `\` trong chuỗi; hàm mới gắn vào `ModQBang._Ten` để không thêm local/upvalue (giới hạn 32 upvalue mỗi hàm). Giữ nguyên mọi hành vi không nêu dưới đây, gồm các `Stop(...)` của Q mua đồ, Tuần La và đệ tử Khuếch Trương.

## 1. Q "Thông báo cho <NPC>" là Q nói chuyện
Lỗi thật 15/12 16:11: memo `Thông báo cho #WLạc Dương #RHà Sinh Tài#W #{_INFOAIM95,152,0,Hà Sinh Tài} Đương phố đại sư mau chóng Trả lại số nợ.` (id 600020, sub `THU_NO`) bị `H.ThuongNghiep` đưa vào `BuyAtAim` vì có `95,152`, trả `MUA_AIM_KHONG_DOC_DUOC_TEN_MON` suốt 15 phút.
- `H.ThuongNghiep`: đưa nhánh "thông báo" (và `m.sub == "THU_NO"` có aim) lên ĐẦU hàm, trước mọi nhánh mua; giữ nguyên cách gọi `TalkR(chu, memo, aim, nowMs, { 10 }, false, true)`. Trong nhánh này bỏ việc đứng yên `CO_SO_SACH`.
- Nhánh `95,152` và mọi nhánh `HasAny(low, { "hà sinh tài" })` của các chữ: chỉ mua khi memo có tên món `#Y...#`. Không có tên món mà có aim thì `TalkR(chu, memo, aim, nowMs)`.
- Memo bắt đầu bằng "thông báo", "báo cho", "đưa thư", "lấy thư" không bao giờ vào nhánh mua ở bất kỳ chữ nào.

## 2. Tích lại ô Q bang thì xoá "hết lượt" cũ
- `Stop(why)` ghi `st.stoppedAt = st.stepAt` và `st.stoppedWhy = why`. Mọi đường dừng đều qua `Stop`.
- Đầu `StepInner`, khi `C.Enabled` và có `st.stoppedWhy`: nếu chưa quá 1000 ms từ lúc dừng thì trả lại `"QB_DUNG_" .. st.stoppedWhy`; ngược lại là người chơi vừa tích lại: xoá `out`, `outLyDo`, `tries`, `rest`, `stuck`, `stoppedAt`, `stoppedWhy`, ghi log "Q bang: tích lại - xoá hết lượt cũ". GIỮ `huyAt`, `cityScene`, `citySpawn`.
- Lưu ý `st.stepAt` bị đặt nil khi `C.Enabled` = false và `nowMs` có thể quay lại từ đầu khi mở lại Auto: giá trị nil hoặc lùi thì coi là đã quá 1000 ms.

## 3. Chỉ coi là hết lượt khi game nói rõ
- Câu thật của game: `Xin lỗi, nhiệm vụ hôm nay của các hạ đã hoàn thành 50 lần, chắc chắn rất mệt rồi, ...`. Ở bước sau khi bấm dòng Q (cả `Cycle` và `QuocPhong`): dòng có "nhiệm vụ hôm nay" VÀ "đã hoàn thành" VÀ "lần" thì `st.out[chu.id] = true`, `st.outLyDo[chu.id] = "DU_LUOT_HOM_NAY"`, log nguyên câu, đóng hội thoại, `"STOP"`. Giữ luật "không có xây dựng" của chữ Xây Dựng.
- `CountMiss` KHÔNG đặt `out` nữa. Hụt quá 2 lần: `st.rest[chu.id] = nowMs`, `tries` về 0, log "nhận hụt 2 lần, game chưa báo đủ lượt - nghỉ 5 phút rồi thử lại", trả trạng thái để vòng sau chọn chữ khác. Hết 5 phút thì xoá `rest` và thử lại.
- Luật server (`ecity_mission.lua`: `DoAbandon` ghi `GetQuarterTime()`, nhận lại chỉ được khi mốc khác): huỷ Q xong bị khoá tới mốc 15 phút kế tiếp của đồng hồ (:00, :15, :30, :45). Đổi mặc định `ChoSauHuyMs` từ 300000 thành 960000 và `ChoSauHuyThuLaiMs` thành 60000. Nếu nơi nào khác đặt giá trị này thì sửa theo. Trong lúc chờ thì làm chữ khác; mọi chữ còn lại đều đang chờ/nghỉ thì ĐỨNG CHỜ trong thành bang (trả `QB_CHO_NHAN_LAI_<giây>s`, log tối đa 5 phút một lần), không dừng Q bang.

## 4. Phó bản đánh quái: tìm quái sót
Lỗi thật: 14/12 10:23-10:32 (Khoáng trường) và 12/12 (Chợ phiên) đứng đổi qua lại điểm cũ, `khong_quai=60s`, trong khi Q chưa xong.
Áp dụng trong `InstanceFight`, nhánh "2 bên" và nhánh không có điểm, mọi chữ trừ `isKT` và hộ tống 600009. Giữ cách đánh hiện tại khi còn quái.
- Không còn quái quanh điểm liên tục 20 s và Q chưa xong: bật quét `P.sweep`.
- Ưu tiên: danh sách quái đang thấy (`GetMobList`, lọc giống `PbMobsNear`) còn con sống ở bất kỳ đâu thì chạy tới con gần nhất, đánh bằng `Fight` bán kính 15. Một con quá 25 s không tới được hoặc không mất máu thì bỏ qua con đó 60 s.
- Không thấy con nào: đi lưới điểm cách nhau 12 ô, từ 8 tới (kích thước map - 8), theo `P.mapW`/`P.mapH` (thiếu thì 64), luôn chọn điểm chưa đi gần nhất. Cách điểm 5 ô là coi như đã tới. Kẹt (`stuckCount` >= 3) hoặc quá 15 s thì bỏ điểm đó và `ResetStuck`.
- Trên đường gặp quái trong 15 ô thì đánh trước, xong đi tiếp. Đi hết lưới mà Q chưa xong thì tắt quét, về tuần tra cũ; 20 s nữa không có quái lại quét tiếp.
- Log: bắt đầu quét, thấy quái sót (tên, toạ độ), quét xong.
- Trạng thái: `PB_QUET_DI`, khi đánh giữ nguyên trạng thái `DANH...` của `Fight`.

## 5. Một Q kẹt quá 15 phút thì chuyển chữ
- Thay `Stop("QUA_15_PHUT_CUNG_1_Q...")`: log "Q bang: kẹt quá 15 phút ở <chữ> (id, trạng thái cuối, memo) - chuyển chữ khác", đặt `st.stuck[chu.id] = m.memo`, dọn hàng đợi và trạng thái Q. Không huỷ Q, không bỏ tích.
- Chọn chữ: bỏ qua chữ đang `stuck`. Q của chữ đó đổi memo, đã XONG, đã hỏng hoặc không còn trong sổ thì xoá `stuck`.
- Đang ở phó bản lúc bị kẹt: đặt `st.leaveStuck`, gọi `LeaveInstance` tới khi ra ngoài, KHÔNG chạy `InstanceFight` bằng chữ khác. Ra ngoài thì xoá cờ.
- Chỉ dừng cả Q bang khi mọi chữ đã chọn đều `out` hoặc `stuck`. Có chữ `stuck` thì lý do là `TAT_CA_CHU_KET_HOAC_HET_LUOT`, log từng chữ và lý do; nếu tất cả là `out` thì giữ `HET_LUOT` / lý do chung như cũ. Còn chữ đang chờ/nghỉ thì chờ, không dừng.
- `ResetTam` giữ thêm `rest` và `stuck`.

## Kiểm
Claude chạy mô phỏng. Cuối cùng agy in: đã sửa dòng nào, "CÂU HỎI CHO CLAUDE".

## Vòng 2 (Claude soát, mô phỏng 63/64; chỉ sửa đúng các điểm này)
Trả lời câu hỏi: (1) giữ nguyên 30 s của `LeaveInstance`; (2) đúng ý.

1. **Đổi bản khi game đang mở.** `ModQBang.Config` và `ModQBang.State` còn trong game khi nạp Lua mới, nên `if C.ChoSauHuyMs == nil` không đổi được giá trị cũ. Ngay sau hai dòng đặt mặc định: nếu `C.ChoSauHuyMs == 300000` thì đặt 960000, nếu `C.ChoSauHuyThuLaiMs == 30000` thì đặt 60000. Sau dòng `ModQBang.State = ModQBang.State or {}`: nếu `ModQBang.Config.QbStateVer ~= 16` thì xoá `out`, `outLyDo`, `tries` của State một lần rồi đặt `QbStateVer = 16`.
2. **Con đánh không chết, ngoài lúc quét (ca D5).** Hiện `cntPt > 0 or cntMe > 0` xoá `noMobSince` nên một con không mất máu làm nhân vật đứng mãi. Sửa: theo dõi tổng máu và số con của quái quanh điểm và quanh nhân vật; cả hai không đổi liên tục 40 s trong lúc nhân vật đứng trong bán kính điểm thì bật quét và đưa các sid đó vào danh sách bỏ qua. Máu không đọc được (nil hoặc âm) thì không áp dụng luật này.
3. **Danh sách bỏ qua khi quét.** `GetMobList` có thể lẫn NPC đứng yên; bỏ qua 60 s rồi quay lại khiến 3 NPC là lặp mãi, không bao giờ đi lưới. Đổi: `skipSid` chuyển sang `P.sweepSkip` (giữ suốt lần vào phó bản này), lưu máu lúc bỏ qua và không hết hạn theo thời gian; chỉ bỏ khỏi danh sách khi máu của con đó thấp hơn máu đã lưu. Không xoá khi quét xong hay bắt đầu quét mới. Khi đếm quái để quyết định bật quét cũng không tính các sid này.
4. **Không ra được phó bản khi kẹt.** Khi `st.leaveStuck` mà `LeaveInstance` trả về dừng `KHONG_RA_DUOC_PHO_BAN` thì KHÔNG dừng Q bang: kiểm trước khi gọi `Stop` (truyền cờ hoặc tách điều kiện, để `stoppedWhy` không bị đặt), log "không ra được phó bản - đánh tiếp", xoá `leaveStuck`, `stuck` của chữ đó và `st.pb`, đặt `memoAt = nowMs` để đánh tiếp thêm 15 phút. Đường `LeaveInstance` bình thường (Q đã xong) giữ nguyên `Stop`.
5. **H.XayDung**: memo có tiền tố nói chuyện (`_IsTalkPrefixMemo`) và có aim thì `TalkR(chu, memo, aim, nowMs, { 10 })`, trước `AimNpcOrFight`.

Cập nhật mục 45w cho khớp.
