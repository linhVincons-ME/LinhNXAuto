# Tách biệt các tài khoản trong KiemLongAuto: nguyên nhân, cách các Auto khác làm, đề xuất

Ngày 04/12/2026. **Sandy đã duyệt (14:11) và mình đã làm.** Xem mục 7 và mục 18 trong `THAY_DOI_VA_SUA_LOI.md`.

Sandy báo (14:04): đăng nhập 2 tài khoản, thao tác ở tài khoản 2 thì tài khoản 1 cũng đổi theo.

---

## 1. Hiện trạng: phần nào đã tách, phần nào chưa

**Đã tách đúng:**
- Mỗi cửa sổ game là một `AccountContext` riêng (`AccountContext.cs`), theo PID. Mỗi `AccountContext` có:
  - bộ đọc bộ nhớ và kênh gửi Lua riêng: `KL3DMemory`, vùng nhớ chung `KL3DAuto_Lua_<pid>`;
  - cờ nạp Lua riêng, trạng thái riêng (HP, túi, chết, đánh…);
  - bộ cấu hình riêng `Settings`.
- Phần Lua chạy trong từng game, nên trạng thái Trồng trọt, Thương nhân, Đào khoáng mặc nhiên đã riêng từng tài khoản.
- Tệp `KL3DAuto.ini` đã có khu `[Char:<tên nhân vật>]` cho từng nhân vật.
- Hai tệp chung trong %TEMP% là cố ý dùng chung: "bọc đang lấy" và "điểm mỏ đã học" (để các tài khoản không tranh bọc).

**Chưa tách:** chỉ có **một bộ ô điều khiển** trên giao diện, dùng chung cho mọi tài khoản. Cách đồng bộ giữa bộ ô này và `Settings` của từng tài khoản có những lỗ sau.

## 2. Nguyên nhân cụ thể (đọc trong `src/KL3DAuto.Gui/MainForm.cs`)

| # | Chỗ | Lỗi | Hậu quả |
|---|---|---|---|
| R1 | `TickCore`, lúc nhận nhân vật lần đầu: nhân vật **chưa có hồ sơ** thì chạy `ReadUiToDict(acc.Settings)` | Tài khoản mới **chép nguyên cấu hình đang hiện trên màn hình**, tức cấu hình của tài khoản đang xem. Chép luôn cả NPC Lấy 1/2, ô Trồng trọt, Khoáng, map, tọa độ đánh… | Tài khoản 2 làm y hệt tài khoản 1: tới cùng Người Rơm, cùng bãi. Đây là lỗi đã gặp ở mục 10 THAY_DOI (ZzTiểuLinhzZ chạy Trồng trọt với NPC sai). |
| R2 | `ReadConfigForAccount`: `acc == ActiveAccount` **hoặc** `acc.Settings.Count == 0` thì lấy cấu hình từ màn hình | Giống R1, và **mỗi nhịp** (`ReadUiToDict(acc.Settings)` cho tài khoản đang xem) toàn bộ màn hình bị ghi đè vào tài khoản đang chọn | Bất cứ ô nào trên màn hình còn giữ giá trị của tài khoản khác đều bị ghi vào tài khoản đang chọn |
| R3 | `ApplyDictToUi` (lúc đổi dòng) chỉ đặt những ô **có trong hồ sơ**. ComboBox có giá trị không còn trong danh sách thì bỏ qua. RadioButton chỉ đặt khi giá trị = "1". | Ô thiếu trong hồ sơ vẫn giữ **giá trị của tài khoản xem trước đó**. R2 lập tức ghi giá trị đó vào tài khoản mới chọn. | Chuyển từ acc 1 sang acc 2 là acc 2 nhận một phần cấu hình của acc 1. Hồ sơ cũ thiếu ô mới thêm (ví dụ ô Cây, Lọc dược), nên lỗi này xảy ra thường xuyên. |
| R4 | Dòng **đang chọn** (bôi xanh) và ô **tích** là hai thứ khác nhau. Bấm ô tích không đổi dòng chọn. Lúc mở Auto, `_selectedPid` = game đầu tiên nhưng không bôi dòng nào. `ActiveAccount` không tìm thấy PID thì lấy `_accounts[0]`. | Người dùng tưởng đang chỉnh acc 2 (vừa tích), nhưng thực ra đang chỉnh acc 1 | Bấm Lấy 1/2, Reset, Dò bọc, 1:1/Gom, Nhặt/Pet/Theo đều đi vào acc 1 (`ExecSafeLua` dùng `ActiveAccount`) |
| R5 | `SaveSettings` ghi phần **chung** của `.ini` = màn hình lúc tắt. `LoadSettings` áp phần chung lên màn hình. | Phần chung là cấu hình của tài khoản xem cuối cùng. Nhân vật mới (R1) lại chép từ đó. | Lây chéo giữa các lần mở Auto |
| R6 | Khóa trong `.ini` là **đường dẫn theo số thứ tự ô** (`/5TabControl/4TabPage/0Panel/1GroupBox/3ComboBox`) | Thêm hoặc bớt một ô trên giao diện là các số sau nó lệch, giá trị nạp nhầm sang ô khác. Trong `KL3DAuto.ini` đang có cả `.../0Panel/...` lẫn `.../12Panel/...` cho cùng một ô. | Cấu hình "tự đổi" sau mỗi lần cập nhật Auto. Không phải lây giữa tài khoản, nhưng dễ nhầm là lây. |
| R7 | Các mục trong menu (Sử dụng skill F1, Chế độ nhẹ, Tự xác nhận, Hiện log) được lưu trong hồ sơ từng tài khoản, nhưng là ô dùng chung trên thanh menu | Đổi ở acc 2 thì R2/R3 làm lây sang acc khác | Lây chéo |

R1, R2 và R3 là nguyên nhân chính. R4 làm người dùng thấy như đang thao tác acc 2 mà acc 1 đổi.

## 3. Các Auto khác tách tài khoản thế nào

| Auto | Cách làm |
|---|---|
| **GAutoFree** | Mỗi game là một `AutoAccount`, có **đối tượng `AutoSettings` riêng** và luồng chạy riêng. Tài khoản mới được tạo với `new AutoSettings()` (mặc định), **không chép từ màn hình**. Mỗi ô trên giao diện có sự kiện riêng, đổi ô là ghi **ngay** vào `CurrentAuto.Settings` (tài khoản đang chọn), ví dụ `cboxKhaiKhoang_CheckedChanged`. Chọn dòng khác thì `CurrentAuto` đổi và màn hình vẽ lại theo tài khoản đó. Cấu hình lưu trong **SQLite, mỗi nhân vật một bảng** (theo mã nhân vật trong game), khóa là **tên thuộc tính** chứ không phải vị trí ô. Lệnh từ menu chuột phải chạy trên **mọi dòng đang chọn** (`GetCurrentAccounts`), nên chọn nhiều dòng để làm chung là có chủ ý. |
| **GAuto** (Full) | Mã bị làm rối, nhưng cùng bộ công cụ với GAutoFree, nên cách làm theo tài khoản gần như giống. |
| **iAuto / LAuto** | Mỗi nhân vật là một `Class106` có trạng thái và cấu hình riêng (`Class264_0`). Danh sách tính năng (`List_5`) gắn theo từng nhân vật. Lệnh "cả đội" duyệt danh sách nhân vật (`List_21`) một cách rõ ràng. |
| **KLAuto** | Giao diện gắn theo client đang chọn. Khi đang chạy một việc trên client đó thì khóa các nút của client đó (spec T6.F2). Không thấy chỗ chép cấu hình từ màn hình sang client khác. |

Điểm chung: **cấu hình nằm trong đối tượng của từng tài khoản**; màn hình chỉ là cửa sổ nhìn vào tài khoản đang chọn; tài khoản mới nhận **mặc định**; lưu theo **tên khóa cố định**.

## 4. Đề xuất cho KiemLongAuto

1. **Cấu hình chỉ đi một chiều theo thao tác của người dùng.**
   - Bỏ việc ghi cả màn hình vào tài khoản mỗi nhịp (R2).
   - Mỗi ô khi người dùng đổi thì ghi vào **tài khoản đang chọn**, giống GAutoFree. Làm một lần cho mọi ô qua sự kiện chung `CheckedChanged` / `ValueChanged` / `SelectedIndexChanged` / `TextChanged`, có cờ chặn lúc đang nạp.
   - Vòng chạy chỉ đọc `acc.Settings`, không bao giờ đọc màn hình.
2. **Tài khoản mới = mặc định** (R1, R5): nhân vật chưa có hồ sơ thì nhận bộ mặc định. Thêm nút "Chép cấu hình từ…" để chủ động chép từ tài khoản khác (chờ Sandy chọn, câu hỏi 1).
3. **Đổi dòng thì đưa màn hình về mặc định trước, rồi mới áp hồ sơ** (R3). Ô thiếu trong hồ sơ hiện giá trị mặc định, không giữ giá trị của tài khoản trước.
4. **Rõ ràng đang chỉnh ai** (R4):
   - Luôn có đúng một dòng được chọn, bôi đậm.
   - Ghi trên khung cấu hình dòng "Đang chỉnh: <tên> (PID)".
   - Chưa chọn dòng nào thì khóa khung cấu hình.
   - Bỏ cách tự lấy `_accounts[0]`.
5. **Mọi nút hành động** (Lấy 1/2, Reset, Dò bọc, 1:1, Gom, Mời đội, Nhặt/Pet/Theo/Skills nhanh, Đóng cài đặt) chỉ gửi tới tài khoản đang chọn. Log ghi kèm tên nhân vật. Nếu Sandy muốn (câu hỏi 3), chọn nhiều dòng thì áp cho tất cả các dòng chọn, như GAutoFree.
6. **Khóa lưu cố định** (R6):
   - Đặt `Name` cho từng ô (ví dụ `tt.plant`, `tt.npc1.x`).
   - `.ini` lưu theo tên đó, mỗi nhân vật một khu `[Char:<tên>]`.
   - Khi nạp, nếu gặp khóa kiểu cũ (đường dẫn số) thì đổi sang tên mới theo bảng ánh xạ, rồi lưu lại theo kiểu mới.
   - Sao lưu `KL3DAuto.ini` thành `KL3DAuto.ini.bak` trước lần lưu đầu.
7. **Mục trong menu** (R7): chung cho cả Auto hay riêng từng nhân vật, chờ Sandy chọn (câu hỏi 4). Đề xuất: chung (Chế độ nhẹ, Hiện log), riêng (Sử dụng skill F1).

### Tệp / hàm phải sửa
- `MainForm.cs`:
  - `ReadUiToDict` / `ApplyDictToUi`: khóa theo tên, đặt mặc định trước khi áp.
  - `CollectControls`: lấy `Name`.
  - `ReadConfigForAccount`: chỉ đọc `acc.Settings`.
  - `TickCore`: nhân vật mới nhận mặc định.
  - `SwitchSelectedAccount`, `ActiveAccount`, `_lvChars` (chọn dòng, nhãn "Đang chỉnh").
  - Thêm sự kiện chung ghi vào tài khoản đang chọn.
  - `SaveSettings` / `LoadSettings`: khu chung chỉ giữ thiết lập của Auto; chuyển khóa cũ sang khóa mới.
  - Nút "Chép cấu hình từ…".
- `AccountContext.cs`: thêm `Defaults()` và cờ "đã có hồ sơ".
- Lua: không cần sửa.

### Rủi ro khi chuyển
- Khóa cũ không ánh xạ được thì ô đó về mặc định. Bảng ánh xạ phải làm cho mọi ô và có thử. Phải sao lưu `.ini` trước.
- Hồ sơ đang lưu của từng nhân vật có thể đã bị lây từ trước (R1/R3). Sau khi sửa, Sandy nên xem lại từng nhân vật một lần.
- Thay đổi lớn ở GUI: phải tắt Auto rồi mở lại. Game và Lua không bị ảnh hưởng.

## 5. Kế hoạch thử
1. Mở 2 game (A, B). Chọn A, tích Trồng trọt, NPC 1 = X. Chọn B: ô Trồng trọt **không** tích, NPC 1 trống.
2. Ở B đổi map đánh, tích Khoáng. Quay lại A: map và Khoáng của A giữ nguyên.
3. Đang chọn A, tích ô vuông của B: nhãn "Đang chỉnh" vẫn là A (hoặc chuyển sang B, tùy câu hỏi 2). Bấm Lấy 1: chỉ A đổi.
4. Bấm 1:1 / Gom / Nhặt nhanh ở B: chỉ B đổi (xem log có tên B).
5. Tắt Auto, mở lại: A và B giữ đúng cấu hình. Nhân vật C mới đăng nhập nhận mặc định.
6. Dùng `KL3DAuto.ini` cũ (có khóa số): mở Auto, các ô của A/B hiện đúng; `.ini.bak` được tạo.
7. Chạy song song: A Trồng trọt, B Đào khoáng trong 15 phút, không lẫn việc.

## 6. Câu hỏi cho Sandy
1. Nhân vật mới (chưa có cấu hình) nên nhận **mặc định trống**, hay **chép từ nhân vật đang xem** (có nút "Chép cấu hình từ…" để chép khi cần)?
2. Bấm ô vuông (bật/tạm dừng) ở một dòng có đồng thời **chọn dòng đó để chỉnh** không?
3. Có cần **chọn nhiều dòng để áp chung** một thao tác (như GAutoFree) không?
4. Các mục trên menu (Sử dụng skill F1, Chế độ nhẹ, Tự xác nhận, Hiện log): chung cho cả Auto hay riêng từng nhân vật?
5. Bạn kể giúp một thao tác cụ thể bị lây (bấm gì ở acc 2, acc 1 đổi gì) để mình đối chiếu với R1–R7.

## 7. Sandy trả lời (14:11) và đã làm
1. Nhân vật mới: **mặc định trống** (có nút "Chép cấu hình từ…").
2. Tích ô vuông: **chọn luôn dòng đó**.
3. Chọn nhiều dòng để áp chung: **có** (giữ Ctrl).
4. Mục menu: **dùng chung** cả Auto.
5. Ca bị lây: Trồng trọt, đặt tọa độ ở tài khoản 2 thì tài khoản 1 đổi theo. Do R2 + R4: tọa độ ghi vào màn hình, rồi cả màn hình bị chép vào tài khoản đang chọn (có thể vẫn là tài khoản 1 vì tích ô không đổi dòng chọn). Bản mới: tọa độ chỉ ghi vào nhân vật vừa đọc.
6. Đồng ý.

Đã làm đúng mục 4 (trừ "khóa khung khi chưa chọn dòng": thay bằng luôn giữ một dòng được chọn). Chi tiết và kết quả thử: mục 18 `THAY_DOI_VA_SUA_LOI.md`.
