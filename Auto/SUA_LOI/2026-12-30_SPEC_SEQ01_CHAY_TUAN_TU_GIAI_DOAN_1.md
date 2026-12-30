# SPEC SEQ-01 giai đoạn 1 (30/12/2026): Auto chạy tuần tự nhiều nhiệm vụ

Sandy duyệt giai đoạn 1 ngày 30/12/2026. Mục đánh dấu **[ĐỐI CHIẾU]** là chỗ Claude sửa so với bản duyệt sau khi đọc code thật.

Lua game là 5.0.1: không `#`, toán tử `%`, `string.gmatch`/`match`, `select`, `...`, `s:method()` trên chuỗi, dấu `\` trong chuỗi; không biến tên `L` đứng trước `[`. Hàm cục bộ khai báo trước khi dùng. Tối đa 32 upvalue mỗi hàm.

## Phạm vi
CÓ: ô bật "Chạy tuần tự", bảng xếp thứ tự, giữ một việc tới khi xong, đổi việc an toàn, việc nền xuống cuối.
KHÔNG: tạm nhường khi chờ, nhớ tiến độ ngày, làm lại danh sách sau 00:05, thoát game khi hết chuỗi, đặt lịch.
Ô tắt (mặc định): `KL3DAuto.Step` chạy y hệt bây giờ, kể cả `PickDungeon`, bù giờ, cấu hình di chuyển, chữ trạng thái và log.

File được sửa: `lua/kl3d_auto_main.lua`, `lua/kl3d_ui_helpers.lua` (chỉ `ResetTamThoi`), `src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`, `tests/`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. KHÔNG sửa module, `kl_quest.lua`, Core, Bridge, bin.

## A. lua/kl3d_auto_main.lua
**A1.** Bảng `SEQ_JOBS`: mã, hàm đang bật, hàm Step, hàm đặt cấu hình di chuyển.
- Việc thường: `ATAB` (Ác Tặc + Ác Bá), `KC`, `TC`, `QB`, `TN`, `CD`, `SM`, `Q12` (Q1/Q2/Q3), `BTD` (cả Mở BTĐ), `LT`. Việc nền: `KNS` (Enabled / KhaiKhoang / HaiDuoc / TrongTrot), `CP`.
- Cấu hình di chuyển lấy nguyên từ các nhánh if/elseif trong `Step`; tách thành MỘT hàm theo mã, hai chế độ dùng chung, không chép hai bản. TN: không đặt gì thêm (đúng như bây giờ). QB và BTD có phần riêng, giữ nguyên. Trừng Ác, Chính tuyến chỉ có ở chế độ cũ, vẫn dùng chung hàm.
- `Step` của module gọi qua bảng module lúc chạy (`ModQBang.Step(nowMs)`), không giữ sẵn hàm, để nạp lại Lua và test thay hàm được.

**A2.** `KL3DAuto.Seq = KL3DAuto.Seq or {}` với `on, order, cur`. GUI gửi `on` và `order`. Chuẩn hoá: mã lạ bỏ, mã trùng lấy lần đầu, mã thiếu thêm cuối theo thứ tự mặc định, việc nền luôn sau việc thường. `order` nil, rỗng hay sai kiểu không lỗi. Mặc định: ATAB, KC, TC, QB, TN, SM, Q12, LT, BTD, CD, KNS, CP.

**A3.** `KL3DAuto.PickSeq(nowMs)` trả `mã, lý do` hoặc `nil, trạng thái SEQ_*`.
- `cur` còn bật: giữ, kể cả khi đổi thứ tự, tích thêm, hay đang nạp map. Ngoại lệ: `cur` là việc nền và có việc thường đang bật thì chuyển khi qua được A4; chưa qua được A4 thì `cur` chạy tiếp.
- `cur` trống hoặc đã tắt: chọn mới khi qua được A4, ưu tiên (a) việc đang bật là chủ phó bản hiện tại; (b) TN nếu bật và `ModThuongNhan.DangCamPhieu(nowMs)`; (c) theo order.

**A4. Điểm an toàn.**
- `KLQuest.IsRealMap(scene)` nil: trả `SEQ_CHO_NAP_MAP`.
- `false`: tìm chủ phó bản (A4b). Không có chủ: không gọi Step nào, trả `SEQ_CHO_RA_PHO_BAN`, log 1 lần mỗi đợt.
- `true`: chọn bình thường.
- **[ĐỐI CHIẾU]** Thành bang: `IsRealMap` đã trả true cho 205..312 và 597..704 (có 279, 295, 297), không cần loại trừ thêm.
- **[ĐỐI CHIẾU]** Tiền Trang (scene 181) là map thật nhưng không có trong `KLMapGraph.Scenes`, `IsRealMap` trả false. Phải coi là map thật: `ModQBang.BANK_SCENES[scene]` đúng, hoặc tên map có "tiền trang" (so bằng `KLQuest.HasKey`).
- Thiếu `KLQuest`/`IsRealMap`: coi là map thật.

**A4b. Chủ phó bản. [ĐỐI CHIẾU]** `KLQuest.InstPeek` chỉ biết AT / AB / KC / TC, không nhận phó bản của Q3, Q bang, Sư Môn. Vì vậy xét theo thứ tự, chỉ xét việc đang bật, mỗi phép đọc bọc pcall, chỉ đọc không sửa State của module:
1. AT, AB, KC, TC: chỉ nhận chắc chắn khi State của module có `instScene == scene` (đang ở trong) qua `InstPeek`.
2. Q12: `Config.Q3` bật và `ModQ12.IsQ3Map(KL3DUI)` trả true.
3. SM: `ModSuMon.State.lastFbScene == scene`, hoặc `ModSuMon.State.qState.fbIn == scene`, hoặc tên map khớp một `keys` trong `ModSuMon.FB_EXIT_BY_NAME`.
4. QB: `ModQBang.State.pb.scene == scene`, hoặc tên map khớp `ModQBang.INST_NAME_KEYS`.
5. AT, AB, KC, TC: `InstPeek` nhận theo tên (trường hợp nạp lại Lua).
6. LT: `KLQuest.InScene(ModLinhThu.SCENE)`.
7. QB nếu bật: nhận mọi phó bản còn lại (Q bang vào phó bản có tên và số thay đổi; module tự đánh hoặc tự rời).
Nhờ thứ tự này, trong phó bản Q3 thì Q12 được chọn dù QB xếp trên.
- Cầm phiếu mà TN tắt: không chặn, log cảnh báo 1 lần mỗi đợt cầm phiếu (chỉ kiểm lúc chọn việc mới).

**A5.** Khi `cur` bị thôi (đổi việc hoặc đã tắt) dọn dẹp đúng 1 lần, ngay cả khi việc kế còn phải chờ A4: `KL3DUI.SetAutoTrain(false)`, đóng hộp NPC nếu mở, `GAutoAdapter.StopMove()`, `GAutoAdapter.QuenKet()`, `KL3DAuto._ketDuong = nil`. Từng lệnh bọc pcall. Không gọi Reset của module. Log `[SEQ] Xong/dừng <cũ> -> chạy <mới>` khi việc mới bắt đầu; lần chọn đầu tiên log `[SEQ] Chạy <mới>` và không dọn dẹp.

**A6.** Chết, `DEAD_CHO_XAC_NHAN`, GHOST, NmGate, đặt lại `GAutoAdapter.Config` đầu nhịp, `CanhKetDuong`, `_nmModAt` giữ nguyên ở cả hai chế độ. Chế độ tuần tự không dùng `PickDungeon` và không bù giờ; lúc chuyển từ tắt sang bật thì xoá `_pbStartAt`, `_pbLogState`, `_pbPrevSet`, `_pbPrevPick`, `_pbPrevReason`. Lúc chuyển từ bật sang tắt thì xoá `cur` và các cờ log của Seq.

**A7.** Không việc nào bật: trả `SEQ_HET_VIEC`, log 1 lần. **[ĐỐI CHIẾU]** GUI không gọi `Step` khi mọi ô đều bỏ tích (`AnyModuleOn` false), nên thêm `KL3DAuto.SeqHetViec()`: nếu còn `cur` thì dọn dẹp A5, xoá `cur`, log 1 lần; gọi lại không làm gì. Nếu thiếu, `cur` cũ còn lại và tích lại ô đó sẽ được giữ lượt sai.

**A8.** Chết đã xác nhận: trả như cũ.

`KL3DUI.ResetTamThoi` xoá thêm `KL3DAuto.Seq.cur` và các cờ log của Seq, giữ `on`, `order`.

## B. GUI
**B1.** Hàng đầu tab Nhiệm vụ (y = 6): `_cboxSeqOn` "Chạy tuần tự" ở x = 225, mặc định tắt; nút "Thứ tự chạy..." bên phải, trong bề ngang 420, không đè "Đặt lịch" (24) và "Auto PK" (140). Thêm vào CUỐI `tab` (sau mọi ô cũ). Có tooltip.
**B2.** Bảng (Form không chặn cửa sổ chính, mở lần hai thì đưa ra trước): STT, tên việc, trạng thái (Không tích / Chờ / Đang làm / Xong / Lỗi: lý do), nút Lên / Xuống / Mặc định. Nhóm việc nền ở dưới, không kéo lên trên việc thường; ghi rõ chỉ việc nền đầu tiên đang bật được chạy. Bảng theo nhân vật đang chọn, tự làm mới khoảng 1 giây khi đang mở; đổi nhân vật thì đổi theo. "Đang làm" đọc từ `KL3DAuto.Seq.cur`, chỉ hỏi Lua khi bảng đang mở.
**B3.** `_txtSeqOrder` ẩn, làm như `_txtQBOrder`, lưu riêng từng nhân vật. Hàm tĩnh thuần `SeqOrderList(string)` chuẩn hoá giống A2 và `SeqMove(order, mã, hướng)` để test.
**B4.** `BuildModuleConfigLua` gửi `KL3DAuto.Seq.on` và `order`; không ghi đè `cur`.
**B5.** Kết thúc việc vẫn bỏ tích qua `StopQBang` / `StopQuestBox`. Lưu lý do gần nhất từng mã việc trong `AccountContext`: `ShouldReportModuleStop(why)` false là Xong, true là Lỗi. **[ĐỐI CHIẾU]** `CD_XONG`, `TN_XONG`, `Q12_XONG` đã là Xong; `SM_DUNG_HET_LUOT_NGAY`, `SM_DUNG_DU_VONG` cũng đã là Xong. Việc có nhiều ô (ATAB, Q12, BTD, KNS): chỉ hiện Xong/Lỗi khi không còn ô nào của việc đó được tích; trong các ô đã dừng có ô Lỗi thì hiện Lỗi. Tích lại ô nào thì xoá lý do của ô đó, về Chờ.
**B6.** Chỉ khi chạy tuần tự:
- Trạng thái `TN_THIEU_ID` liên tục 30 giây: bỏ tích Thương nhân qua `StopQuestBox` với lý do `TN_DUNG_THIEU_ID`, `ReportError("MODULE_DUNG", ...)`, báo động; chuỗi đi tiếp. Kết quả rỗng không làm mất mốc; trạng thái khác thì đếm lại.
- Chết đã xác nhận: báo động như cũ, rồi Tạm dừng auto của nhân vật (`IsAutoEnabled = false`, bỏ tích dòng nhân vật như `StopActiveModulesForIdle` làm, dừng đánh), giữ tích các việc còn lại; riêng Q bang vẫn bỏ tích theo luật cũ. Làm 1 lần mỗi lần chết. Log 1 dòng cho người dùng biết phải bật lại bằng tay.
- `SEQ_CHO_RA_PHO_BAN` hoặc `SEQ_CHO_NAP_MAP` liên tục quá 60 giây: báo động 1 lần mỗi đợt.
**B7.** `SEQ_CHO_*` và `SEQ_HET_VIEC` thêm vào `IdleWhitelistPrefixes`.
**B8.** `ResetTempMemory` xoá `Seq.cur` nhờ `ResetTamThoi` ở phần A.
**B9. [ĐỐI CHIẾU]** Khi chạy tuần tự và `AnyModuleOn` vừa chuyển từ có sang không, GUI gọi `KL3DAuto.SeqHetViec()` 1 lần.

Quyết định của B5, B6, B9 viết thành hàm tĩnh thuần để `GuiTests.cs` kiểm được.

## C. Test bắt buộc
Lua: `tests/lua/pb01/t_seq01.lua`, thêm vào `it` trong `tests/run_tests.py` với số phép thử đúng.
1. Ô tắt: mọi tổ hợp 2 việc chọn giống bản trước (bảng ưu tiên cũ ghi trong test), cấu hình di chuyển từng việc giống bản trước.
2. SM xếp trước QB thì SM chạy trước.
3. QB đang chạy, tích ATAB xếp trên: QB vẫn chạy tới khi tắt.
4. Việc tắt cờ thì nhịp sau chạy việc kế, dọn dẹp A5 đúng 1 lần, module không bị Reset.
5. KNS + SM: SM chạy trước dù order đặt KNS đầu; đang KNS mà tích SM thì chuyển sang SM.
6. Cầm phiếu và TN bật: TN trước QB khi chọn mới. Cầm phiếu mà TN tắt: việc khác vẫn chạy, log 1 lần.
7. Trong phó bản Q3: Q12 được chọn dù QB xếp trên. Phó bản của QB, của SM, của KC: đúng chủ được chọn. Phó bản không ai nhận: `SEQ_CHO_RA_PHO_BAN`, không gọi Step nào, log 1 lần.
8. Ở thành bang (279, 295, 297) đổi QB sang TN được. Ở Tiền Trang 181 đổi QB sang SM được.
9. Đang nạp map: `cur` còn bật thì giữ; `cur` đã tắt thì `SEQ_CHO_NAP_MAP`, nạp xong mới chọn.
10. Order nil, rỗng, sai kiểu, mã lạ, mã trùng không lỗi.
11. Hết việc: `SEQ_HET_VIEC`; `SeqHetViec()` dọn 1 lần, tích lại thì chọn theo order.
12. Bật/tắt chế độ giữa chừng: trạng thái `_pb*` sạch, không bù giờ sai.
GUI (`tests/gui/GuiTests.cs`, tên `GUI-SEQ-01`...): chuẩn hoá và chuyển vị trí order, việc nền không vượt lên; lệnh Lua gửi đúng `on`/`order`; hai nhân vật thứ tự khác nhau không ảnh hưởng nhau; Xong/Lỗi/Chờ kể cả việc nhiều ô; TN_THIEU_ID 30 giây; chết khi chạy tuần tự thì tạm dừng và các ô còn lại vẫn tích; ô tắt thì không tạm dừng; báo động 60 giây 1 lần; miễn đứng im. Tăng `it_nhat` của "CSHARP don vi" theo số mới.

## D. Giới hạn đã biết
- Việc đang chờ (`QB_CHO_THU_LAI`, `QB_CHO_MON`, `SM_CHO_THU_LAI`, `Q12_*_CHO_30P`, `Q12_*_THAT_BAI_CHO_TAY`) vẫn giữ lượt, để giai đoạn 2.
- Tạm dừng rồi bật lại (hoặc dọn bộ nhớ tạm) xoá `cur`, nên Auto chọn lại từ đầu theo A3.
- Sau khi tạm dừng vì chết, các tuỳ chọn sau khi chết (thoát xác sau N giây, nhận hồi sinh, về bãi) không chạy tiếp, vì `HandleDeath` chỉ chạy khi auto đang bật.
- Map thật khác không có trong sơ đồ (một số tầng Yến Vương Cổ Mộ) bị coi là phó bản: chuỗi đợi và báo động sau 60 giây.
