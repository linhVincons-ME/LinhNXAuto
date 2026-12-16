# SPEC BTD-4: Tàng Bảo Đồ tự ngắt (45x)

Sandy duyệt "Sửa cả 2" ngày 15/12/2026. Chỉ sửa `lua/modules/mod_tang_bao_do.lua` và thêm mục `### 45x. [BTD-4]` vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không chạy lệnh terminal. Lua 5.0.1: không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, không `\` trong chuỗi; hàm mới gắn vào `ModTangBaoDo._Ten`. Không trạng thái nào ngoài `Stop` được bắt đầu bằng `BTD_DUNG`. Giữ nguyên mọi thứ không nêu dưới đây, gồm việc dừng khi gặp câu hỏi chống treo máy.

## 1. Báo hết tiền sai
Log 15/12 16:12:15 và 16:48:35: `không đủ 1000 tiền (hiện có 0)` ngay khi đang chuyển map vào Tô Châu, trong khi nhân vật vẫn có tiền.
- Chỉ kiểm tiền khi đang ở Tô Châu (`Q.InScene(1)`), cách Ngô Giới không quá 6 ô và scene không đổi ít nhất 3 s. Chưa tới thì cứ đi tiếp, không kiểm.
- Tiền < 1000: đặt `st.poorSince`, trả `BTD_KIEM_TIEN`, không nói NPC. Thiếu liên tục đủ 10 s mới log MONEY và MONEY_JZ rồi `Stop("HET_TIEN")`. Đọc được >= 1000 hoặc nil thì xoá `poorSince` và làm tiếp. Đồng hồ lùi thì đếm lại.
- Log giá trị đọc được một lần khi bắt đầu đếm.
- Kiểm túi đầy (`DAY_TUI`) cũng chỉ làm khi đã tới cạnh Ngô Giới như trên.

## 2. Sau khi dùng Trừng ác lệnh
Server (`event_chengxiongdatu.lua`): `OnUseItem` xoá lệnh ngay khi dùng thành công, gọi quái cách nhân vật 2 ô, quái sống 20 phút. Log 16:16:39 đến 16:18:46: đứng yên 120 s rồi tìm lệnh thứ hai, dừng `KHONG_CO_LENH`.
- Bỏ nhánh 120 s "dùng lại lần 2" và `Stop("KHONG_THAY_QUAI")`. Thời gian tìm tối đa 1200000 ms tính từ lúc dùng lệnh (`ModTangBaoDo.TIM_QUAI_MS`).
- Nếu sau khi dùng mà lệnh VẪN còn trong túi quá 5 s và chưa thấy quái mới: lần dùng đó chưa thành công, đi lại đúng điểm và dùng lại (cách nhau ít nhất 5 s).
- Tìm quái theo thứ tự: con đã khoá (`spawnedSid`) còn sống ở bất kỳ đâu trong danh sách; quái mới (không có trong `mobsBefore`) trong 40 ô quanh điểm dùng lệnh; sau 30 s vẫn không thấy thì bỏ lọc `mobsBefore` và để `FightStep` đánh quanh điểm trong bán kính cấu hình. Quái khoá ở xa hơn bán kính thì đánh với tâm là vị trí con đó. Con khoá biến mất khỏi danh sách thì bỏ khoá và tìm lại.
- Không thấy con nào thì đi quanh điểm: 4 điểm cách tâm 10 ô và tâm, mỗi điểm tối đa 15 s; không đứng yên.
- Đang ở map khác (chết rồi hồi sinh): đi lại điểm Q, không tính là lỗi.
- Mỗi 30 s log một dòng: số quái trong 40 ô quanh điểm và tối đa 8 con `tên(sid,x,y,hp,mới/cũ)`, vị trí nhân vật, số giây đã tìm.
- Không có lệnh trong túi sau 3 lần thử mà Q vẫn dở: coi như lệnh đã dùng (tắt/mở lại Auto), đặt `cmdUsedAt = nowMs`, `mobsBefore = nil`, vào chế độ tìm quái. Không `Stop("KHONG_CO_LENH")` nữa.

## 3. Quá 20 phút chưa xong, hoặc Q hỏng
- `ui.MissionAbandon(ModTangBaoDo.SCRIPT_TRUNG_HUNG)`, log lý do, chờ Q rời sổ; thử lại mỗi 5 s. Quá 60 s vẫn còn Q thì `Stop("KHONG_HUY_DUOC_Q")`. Chỉ huỷ Q 229020. Trạng thái `BTD_HUY_Q`.
- Nhánh `m.fail` hiện `Stop("Q_THAT_BAI")` cũng đổi sang huỷ rồi nhận lại.
- Luật server: huỷ xong không nhận lại được tới mốc 15 phút kế tiếp của đồng hồ (`Abandon_Necessary` / `CheckAccept_Necessary`). Vì vậy ghi `st.huyAt = nowMs`; trong 960000 ms sau đó nhận hụt KHÔNG tăng `acceptMiss` và không dừng: đứng chờ cạnh Ngô Giới, trả `BTD_CHO_NHAN_LAI_<giây>s`, nói NPC thử lại mỗi 60 s. Nhận được thì xoá `huyAt`. Hết 960 s thì về luật 3 lần cũ.
- Số vòng `rounds` giữ nguyên khi huỷ. Nhận Q mới tốn thêm 1000 tiền.

## Kiểm
Claude chạy mô phỏng. Cuối cùng in: đã sửa dòng nào, "CÂU HỎI CHO CLAUDE".

## Bổ sung vòng 2 (16/12, sau khi Claude chạy mô phỏng: 17/18 ca đạt)

Ca trượt M2: đứng sẵn cạnh Ngô Giới, hết tiền thật. Trong 3 giây đầu (scene chưa đủ ổn định) `_NearNgoGioiStable` trả false, code rơi xuống `TalkToNgoGioi` và bấm nhận Q trước khi kiểm tiền.

Chỉ sửa một chỗ trong `StepQNgoGioi` của `mod_tang_bao_do.lua`, nhánh chưa có Q, ngay ở khối kiểm tiền: nếu đang ở Tô Châu, cách Ngô Giới không quá 6 ô nhưng scene chưa ổn định đủ 3 s thì đóng hội thoại nếu đang mở và trả `BTD_CHO_ON_DINH`, không nói NPC. Đủ 3 s thì kiểm tiền, kiểm túi rồi mới nói NPC như hiện tại. Còn xa hơn 6 ô hoặc ở map khác thì vẫn đi tiếp như hiện tại. Không sửa chỗ nào khác. Ghi thêm một dòng vào mục 45x của `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
