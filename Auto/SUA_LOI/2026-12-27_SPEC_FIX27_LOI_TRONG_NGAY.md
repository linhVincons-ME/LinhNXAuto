# SPEC FIX-27: sửa các lỗi ngày 27/12/2026

Ngày 27/12/2026. Changelog: mục 47j. Sandy duyệt "Viết spec và giao agy code" trên BẢN SAO (`wt_fix27`, đã gồm Q3-01). Chưa duyệt: sửa thư mục gốc, thay Auto đang chạy, commit, push, tắt/mở Auto hay game.
Số dòng là gần đúng, đọc code thật trước khi sửa. Không chắc thì chọn hướng an toàn và ghi vào báo cáo.

## F1. Thương nhân đếm thiếu lượt (`lua/modules/mod_thuong_nhan.lua`)
Bằng chứng: 27/12 12:30:17 phiếu 326428/350000 của một nhân vật được trả NGOÀI Auto (log game có dấu trả phiếu, giống 15 lần Auto trả). Auto chỉ cộng `todayTurns` trong `TraPhieu` nên đếm 7/8, sau đó NPC không đưa phiếu thứ 9 và Auto báo lỗi `TN_DUNG_NHAN_PHIEU_THAT_BAI`.
- F1.1 Dấu hiệu đã trả ngoài Auto = có cú bấm dòng "Hoàn trả ngân phiếu" (script 805012, lựa chọn 3) qua hàm toàn cục `QuestFrameOptionClicked(dòng, script, lựa chọn)` mà KHÔNG phải do `TraPhieu` bấm. Bọc hàm này theo đúng cách `KL3DUI.HookSysMsg` (kl3d_ui_helpers.lua ~3753): gọi nguyên hàm gốc, trả nguyên giá trị, đủ tham số, bọc MỘT lần kể cả khi Lua nạp lại (cờ giữ qua nạp lại, code mới vẫn được gọi). Lỗi trong phần ghi dấu không được cản cú bấm.
- F1.2 Lúc bấm: phải đang có phiếu và đang ở thành mình. Ghi `st.traTay = { at = os.time(), cash = ... }` và lưu file trạng thái theo nhân vật.
- F1.3 Ở Step, trước đoạn nhận phiếu: có `traTay` cùng ngày, chưa quá 10 phút, và phiếu không còn (hai lần đọc liên tiếp cách >= 1 giây, cùng map, thành mình, túi đọc được) hoặc tiền trên phiếu nhỏ hơn lúc bấm => cộng `doneTurns/sessionTurns/todayTurns` đúng 1, đặt lại trạng thái như nhánh xong của `TraPhieu`, log "phiếu được trả ngoài Auto, tính 1 lượt (hôm nay n/8)", xoá `traTay`, SaveState. Phiếu vẫn còn sau 10 giây thì xoá `traTay`, không cộng. Trong lúc chờ hai lần đọc thì chưa nhận phiếu mới.
- F1.4 Phiếu đang có rồi mất mà không có dấu hiệu: log MỘT lần "phiếu mất, chưa rõ lý do, không tính lượt" (kèm tiền lần cuối), KHÔNG cộng. Phải đọc lại hai lần cách >= 1 giây, và bỏ qua lúc đổi map / túi chưa đọc được / đang có `st.tra`.
- F1.5 Mỗi phiếu chỉ cộng một lần: `TraPhieu` xong thì xoá `traTay`; nạp lại Lua hay mở lại Auto không cộng lại. Sang ngày mới thì bỏ `traTay` cũ.
- F1.6 `_NhanRoundFail` đủ 3 vòng: chỉ khi lý do là "bấm 5 lần không có phiếu" VÀ `todayTurns >= 7` thì trả `TN_DUNG_CO_THE_HET_LUOT` và log "có thể đã hết lượt hôm nay (đếm được n/8)". Trạng thái này chứa `_HET_LUOT` nên `ShouldReportModuleStop` không báo lỗi; vẫn bỏ tích như mọi `TN_DUNG`. Các Step sau phải trả đúng trạng thái đó (hiện `nhanFailStop` luôn trả NHAN_PHIEU_THAT_BAI). Đếm thấp hơn 7 hoặc lý do khác: giữ báo lỗi như cũ. KHÔNG dùng `TN_XONG` vì chưa chắc chắn và `TN_XONG` kéo theo tự thoát game.

## F2. Tự đăng nhập lại khi game đang cập nhật (`GLogin.cs`, `LoginProfiles.cs`)
Bằng chứng: 07:25:48 mở Launcher, 07:26:11 Auto tự mở game, 07:26:47 file `(version)` mới ghi xong; game treo (AppHangB1).
- F2.1 Thêm hàm kiểm có `Launcher.exe` của ĐÚNG thư mục game (`GameFolder.Root`) đang chạy. Lấy đường dẫn bằng `QueryFullProcessImageName` với `PROCESS_QUERY_LIMITED_INFORMATION`. Launcher của phần mềm khác thì bỏ qua. Không đọc được đường dẫn: coi là đang chạy.
- F2.2 Chỉ áp cho lần mở game do Auto TỰ làm (đăng nhập lại, "Game đã tắt, mở lại"). Người dùng tự bấm Đăng nhập thì giữ như cũ. Chặn cả ở `TickPlaying` trước `r.Relogs++` lẫn ngay trước `LaunchGame()` trong `TickWaitGame`. Game còn sống (rớt về màn đăng nhập, không phải mở game mới) thì không chặn.
- F2.3 Kiểm mỗi 2 giây. Log một lần khi bắt đầu chờ và một lần khi hết chờ. Launcher tắt thì chờ thêm 8 giây rồi mở. Lúc chờ không trừ lượt `Relogs`, không để `PhaseSince`/hạn 120 giây chạy hết.
- F2.4 Chờ tối đa 10 phút: hết giờ thì `Stop(r, ...)` với lý do rõ và báo bằng dòng báo động (thêm callback nếu cần, theo cách `OnDisconnected`). Không bao giờ tắt launcher.

## F3. Báo động nhầm khi người dùng đóng game (`MainForm.cs`)
- F3.1 Khi PID mất (TickCore ~5306-5327): chưa báo động ngay. Giữ thông tin cần để báo trong `PendingGameExit`, quyết định ngay khi có mã thoát (không chờ tra nhật ký Windows); không có mã sau 5 giây hoặc `Dying == null` thì báo động như cũ.
- F3.2 Không báo động CHỈ KHI đủ cả: mã thoát 0; nhân vật chưa mất trước khi game thoát (`NotInGameSince` trống); và thấy kết nối TCP ESTABLISHED của chính PID đó trong 10 giây cuối trước khi thoát. Khi đó log "game đã đóng" và không ghi GAME_TAT vào file lỗi. Mọi trường hợp khác, kể cả không đọc được bảng TCP: báo động "MẤT KẾT NỐI" và ghi lỗi như cũ, đúng một lần.
- F3.3 Bảng TCP: `GetExtendedTcpTable` (iphlpapi, IPv4, theo PID), đọc một lần cho mọi game, mỗi 3 giây, chỉ đọc. Lỗi thì coi như không có dữ liệu.
- F3.4 Giữ nguyên: thoát bằng menu / Auto tự đóng / `DisconnectAlarmed` không báo; `gameConChay = true` báo như cũ; đóng Auto (OnFormClosed) không được ném lỗi; điều kiện tự đăng nhập lại và SAFE-02 KHÔNG đổi.

## F4. Thương nhân mua hụt (`mod_thuong_nhan.lua` ~1860-1920)
- F4.1 Mỗi lần hụt ghi một dòng: món, giá, tiền phiếu, số ô túi thương nhân trống, số lượng cửa hàng đọc được, `buyMiss`, câu game báo từ lúc bấm mua tới lúc xác nhận (`KL3DUI._lastSysMsg`, so theo `at`; đọc TRƯỚC khi `ReopenShop` xoá). Câu game đã ở bảng mã game, đừng đổi mã hai lần. Không có câu thì ghi "không có".
- F4.2 Hụt liên tiếp từ lần 3: đóng cửa hàng và chờ 5, 10, 20, rồi trần 30 giây trước khi mở lại, trả `TN_CHO_MUA_LAI`. Mua được thì về bình thường. Không đổi món, lộ trình, hay nhánh sau 10 lần. Chờ không được chặn trả phiếu, bán hàng, dừng hay đổi map; phải tự hết nếu đồng hồ tick lùi.

## F5. Tàng Bảo Đồ (`mod_tang_bao_do.lua` ~1816 và ~1970): CHỈ thêm log
Mỗi lần dùng Trừng ác lệnh ghi một dòng: lần thứ, map hiện tại và map Q, toạ độ Q yêu cầu, toạ độ thật (một chữ số lẻ), khoảng cách, v5, kết quả `okUse`; và một dòng câu game báo trong 2 giây sau đó (không có thì ghi "không có"). Không đổi thứ tự, thời gian, giá trị trả về hay `State` điều khiển.

## Ràng buộc chung
Lua 5.0.1 theo mục 4 CLAUDE.md; dữ liệu theo từng nhân vật; log không có tên đăng nhập hay mật khẩu; không đổi Q3-01 và module khác; giữ bảng mã và kiểu xuống dòng của file.

## Kiểm
Giả lập: trả tay được cộng 1; bấm trả nhưng phiếu còn thì không cộng; phiếu mất không dấu hiệu, đổi map, túi lỗi thì không cộng; nạp lại không cộng đôi; 7/8 và 3/8 khi NPC từ chối; hụt 1-12 lần và mua lại được; F5 không đổi giá trị trả về. C#: đóng bình thường im lặng, rớt mạng thật / mã khác 0 / không có mã vẫn báo.
