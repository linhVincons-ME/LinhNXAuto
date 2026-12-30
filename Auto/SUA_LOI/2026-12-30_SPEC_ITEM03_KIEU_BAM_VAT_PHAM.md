# SPEC ITEM-03 (30/12/2026): Tách kiểu bấm vật phẩm nhiệm vụ, chiêu không mượn ô Tay nải

## 1. Nguyên nhân (log 28 đến 30/12)
- `KL3DUI._useMethod` / `_useConfirmed` dùng chung cho thuốc, thức ăn pet và vật phẩm nhiệm vụ. `VerifyUse` không đo máu pet nên cho pet ăn xong là đổi kiểu cho tất cả, rồi kẹt ở `tam:DoSubAction`.
- ZzTiểuLinhzZ, 29/12 đến 08:50 30/12: 28 vòng Trừng ác lệnh bắt đầu bằng `tam:DoSubAction` đều không ra quái ở lần bấm đầu (11 vòng huỷ Q); 28 vòng còn lại ra quái ngay. Sư Môn loại 3 (30/12 00:36 đến 02:16): 9 lượt, 36 lần bấm đều hỏng, cùng kiểu kẹt đó.
- `FindAndCastSkill` gắn chiêu vào nút mượn từ `GetAnyActionButton()` (ưu tiên nút `Packet`) và không trả lại. Ảnh game 08:57: ô 5 tab Nh.Vụ hiện hồi chiêu "3m" giống phím F9 và game báo chưa hồi kỹ năng.

## 2. Đã biết về Tay nải (thử trong game 26/11, ghi chú KLAuto; phần suy ra ghi rõ)
- Ô: `Packet_Env["Packet_Space_Line<L>_Row<R>_button"]`, L = 1..7, R = 1..8. Ô thứ k (gốc 0): L = floor(k/8)+1, R = k mod 8 + 1.
- `GetActionItem()` trả action id, -1 là trống. Túi đóng vẫn bấm được. Ô hiện theo tab đang chọn.
- Suy ra: tab 0 = ô túi 0..55, tab 1 = 56..111, tab 2 = 112..167 (Trừng ác lệnh ở ô 116 = ô 5 tab Nh.Vụ).
- CẤM gọi `CallScriptString` và `Packet_ChangeTabIndex`: mã lỗi bên trong làm văng game, pcall không bắt được.

## 3. Phạm vi file
Chỉ sửa: `lua/kl3d_ui_helpers.lua`, `lua/modules/mod_tang_bao_do.lua` (tối thiểu), `tests/`, `SUA_LOI/README.md`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
KHÔNG sửa: `mod_q_bang.lua`, `mod_su_mon.lua`, `kl3d_auto_main.lua`, `gauto_adapter.lua`, Core, Gui, bin.
Chữ ký cũ `ActivateBagItem(act, slot)` -> `ok, how` phải chạy đúng khi các file trên gọi như cũ.

## 4. Yêu cầu

### 4.1. Trạng thái theo loại
- `ActivateBagItem(act, slot, kind)`: kind = `"THUOC"` (hp, mp), `"PET"`, còn lại hoặc nil = `"Q"`. `TryUseBagMedicine` truyền kind của nó.
- `THUOC` và `PET` mỗi loại một bảng riêng `{method, confirmed, fails}`; giữ cách dò 5 kiểu như cũ nhưng không đụng bảng khác.
- Khi nạp file, đặt nil các khoá cũ `_useMethod`, `_useConfirmed`, `_useFails` (còn sót trong game từ bản trước) và tạo lại `_pendingUse`. Bảng mới nạp lại file cũng tạo mới. `DiagBank` đọc bảng mới.
- `RightClickBagItem` (Thương nhân) giữ nguyên hành vi.

### 4.2. Loại Q
- Trạng thái theo mã vật phẩm (defId, không đọc được thì action id). Mã mới, hoặc quá 60 s kể từ lần bấm trước, thì bắt đầu lại từ `DoAction`.
- Thứ tự: `DoAction` -> `DoSubAction` -> `Packet_Use_Clicked`. Với `DoAction`/`DoSubAction`: có nút Tay nải đang gắn đúng vật phẩm thì bấm nút đó ("goc"), không thì mượn nút ("tam") như cũ. `Packet_Use_Clicked` chỉ được dùng khi có nút gắn đúng vật phẩm, không thì bỏ qua kiểu này.
- act = 5 hoặc 8 (đọc `KL3D_ActionState`) lúc gọi: không bấm, trả `false, "DANG_NIEM"`, không tính lần hụt.
- Coi là ĂN khi, sau lần bấm: act thành 5 hoặc 8; hoặc món ở ô đó mất/đổi; hoặc số lượng giảm; hoặc khung hội thoại NPC trước đó đóng nay mở; hoặc module gọi `KL3DUI.MarkUseWorked()`. ĂN thì fails = 0, giữ kiểu.
- HỤT: đã qua >= 1500 ms từ lần bấm mà không có dấu hiệu nào, xét khi bấm lần kế. Gọi lại trước 1500 ms: không bấm, trả `false, "CHO_KET_QUA"`.
- 2 lần hụt thì sang kiểu kế. Hết các kiểu thì trả `false, "CHO_10S"` trong 10 s rồi quay lại `DoAction`.
- Thời gian lấy từ một hàm cục bộ (GetTickCount, os.clock, os.time như `HiddenSleepProbe`), cho test thay bằng `KL3DUI._NowMs`. Đồng hồ lùi thì đặt lại mốc, không kẹt.
- `KL3DUI.UseWatch()` (bọc pcall): theo dõi act/ô/hội thoại sau lần bấm, và làm việc trả nút ở 4.4, 4.5. Gọi ở đầu `GetStatusString` (GUI gọi định kỳ).
- `mod_tang_bao_do.lua`: khi ghi "quái Q ... đã được gọi ra" thì gọi `ui.MarkUseWorked()` nếu có. Khi `ActivateBagItem` trả false vì chờ/niệm thì không tăng `cmdUseCount` và không ghi `[DIAG]`; `cmdLastUseAt` cũng không đổi.

### 4.3. Thức ăn pet
- Trước khi bấm ghi máu %, độ vui, số lượng của pet; giá trị KHÔNG đọc được ghi nil (không dùng mặc định 100).
- ĂN: số lượng giảm, món mất, máu tăng > 0.5 hoặc độ vui tăng.
- HỤT chỉ khi số lượng đọc được cả trước và sau, không đổi, và máu lẫn độ vui đọc được không tăng. Còn lại: không kết luận, không đổi kiểu. 3 lần HỤT liên tiếp mới đổi kiểu của PET.

### 4.4. Kiểm tra nút trước khi bấm vật phẩm Q
- Ngay trước khi bấm, `GetActionItem()` của nút phải bằng action id của vật phẩm. Khác thì KHÔNG bấm nút đó.
- Sửa ô: đoán tab đang hiện bằng cách đếm số ô khớp với từng tab (chọn tab duy nhất có nhiều ô khớp nhất, >= 1). Ô nào khác action đúng của ô túi thì `SetActionItem(id đúng)`, ô túi trống thì `SetActionItem(-1)`. Không đoán được tab thì không sửa ô.
- Sửa xong đọc lại rồi mới bấm. Ghi log 1 dòng: ô, action cũ, action đúng.
- Mượn nút Tay nải cho vật phẩm ("tam"): gắn, đọc lại đúng id mới bấm; trả ô về đúng ở lần `UseWatch` kế, không trả ngay (chưa chắc game đã xử lý xong lệnh bấm).
- Nút không có `GetActionItem` thì bỏ qua bước đọc lại.

### 4.5. Chiêu và buff
- KHÔNG BAO GIỜ gắn hay bấm nút có tên/bảng chứa `Packet`, kể cả `_cachedBtn` cũ. Áp dụng cho `FindAndCastSkill`, `ToggleMount`, `CastAnDon`. Khi nạp file, xoá `_cachedBtn`, `_cachedBtnName`.
- Thứ tự: (1) nút không thuộc Tay nải đang gắn sẵn đúng chiêu thì bấm luôn, không gắn gì; (2) mượn `CommonSkill_Env.CommonSkill_Skill1`; (3) nút `MainMenuBar`; không có thì trả false.
- Mượn thì nhớ action cũ, trả lại ở lần `UseWatch` kế hoặc ngay trước lần mượn sau, chỉ khi nút vẫn mang action đã mượn. Nút trống thì trả về -1. Không đọc được action cũ thì không trả.
- Giữ kết quả trả về hiện nay ("act:DoAction", "tam:DoAction"...), thêm "nut:DoAction" cho (1). Danh sách nút được nhớ tạm tối đa 60 s để khỏi quét mỗi chiêu.

### 4.6. Log
Qua `GAutoAdapter.Log` nếu có (chuỗi UTF-8 theo cách file đang làm). Chỉ khi hụt, đổi kiểu, hết kiểu, sửa ô: loại, mã, ô, kiểu bấm, act trước/sau, tên nút.

## 5. Lua 5.0.1
Không `#`, toán tử `%`, `gmatch`/`match`, `...`, `s:method()` trên chuỗi, dấu `\` trong chuỗi; không biến tên `L` đứng trước `[`. Hàm cục bộ phải khai báo trước khi dùng. Chú ý giới hạn 200 biến cục bộ mỗi file.

## 6. Test: `tests/lua/unit/t_item03.lua`, thêm vào `tests/run_tests.py`
Mock riêng trong file: 56 ô Tay nải theo tab, `CommonSkill_Env`, `MainMenuBar_Env`, đồng hồ giả. `DoAction` dùng được món, `DoSubAction` không làm gì. Sửa `mock.lua`/`boot.lua`/`t_ui_helpers.lua` cho khớp trạng thái mới, không giảm số phép thử.
1. Pet ăn / thuốc hụt nhiều lần: kiểu của Q vẫn DoAction.
2. Khoá cũ `_useMethod = 4`, `_useConfirmed = true` còn sót trước khi nạp: Q vẫn dùng được ngay lần đầu.
3. 2 lần hụt đổi kiểu; 1 lần thì chưa.
4. Hết kiểu: chờ đủ 10 s mới bấm lại, bắt đầu từ DoAction.
5. act 5 và 8: không bấm, không tính hụt. Từng dấu hiệu ĂN giữ nguyên kiểu.
6. Pet: máu tăng = ăn; không đọc được = không đổi kiểu; 3 lần hụt mới đổi.
7. Tung chiêu: action của mọi ô Tay nải không đổi, kể cả khi `_cachedBtn` cũ là ô Tay nải. Chỉ có nút Tay nải thì trả false.
8. Nút mượn được trả lại sau `UseWatch`; chiêu có sẵn trên thanh thì không gắn nút nào.
9. Ô Tay nải đang mang kỹ năng: không bấm kỹ năng đó, ô được khôi phục rồi vật phẩm mới được dùng.
10. Gọi 2 tham số như `mod_su_mon`, `mod_q_bang`, `gauto_adapter` đang gọi vẫn dùng được.
Test 1, 2, 7, 9 phải HỎNG trên mã cũ.
