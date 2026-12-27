# PHÂN TÍCH: Tính năng iAuto / GAuto đã có mà LinhNXAuto chưa có hoặc chưa hoàn thiện

- Ngày: 2026-12-26. Người hỏi: Sandy. Phân tích: Claude. Kiểm tra chéo: agy (xem mục 9).
- Phạm vi: chỉ đọc mã và viết báo cáo, **không sửa code**. Chờ Sandy duyệt rồi mới ra SPEC.
- Trạng thái kiểm chứng: mọi kết luận dưới đây lấy từ đọc mã. **Chưa thử mục nào trong game.**
- Thay cho phần còn lỗi thời của `2026-12-18_PHANTICH_SO_SANH_IAUTO_KIEMLONG.md` và `PhanTich/LO_TRINH_PHAT_TRIEN_LINHNXAUTO.md`.

## 1. Kết luận nhanh

1. Phần LinhNXAuto thua xa nhất là **vật phẩm**. GAuto chạy trọn vòng đầy túi, về thành, bán rác, mua thuốc, quay lại bãi; iAuto có thêm sửa đồ và cất kho. LinhNXAuto mới có bước "về thành"; các bước sau đòi người chơi tự mở cửa hàng hoặc thương khố.
2. Trong lúc rà, thấy **5 chỗ có thể làm mất đồ thật** ở phần nhặt, hủy, bán và tự ăn thuốc hiện tại (mục 3). Nên sửa trước khi thêm tính năng mới.
3. Phần tiện ích thiếu đáng kể: đặt lịch theo giờ, nhận và đóng băng x2, dùng thuốc x2, báo động sắp hết máu, thoát game theo điều kiện, điểm danh.
4. Phần nhiệm vụ: đa số ô đang khóa là do Kiếm Long chưa mở NPC hoặc cổng vào, không phải do thiếu code. Không nên làm các ô này lúc này.
5. Đề xuất làm theo 5 đợt ở mục 7. Đợt 1 và 2 có giá trị cao nhất.

## 2. Nguồn đã rà

| Bản | Nguồn | Mức độ đọc được |
|---|---|---|
| iAuto | `E:\TLBB\Lauto\LAuto\src\iAuto` (`Class106.cs` 53.561 dòng, `Class214/516`, `Setting`, `Univer`, `Enum17`) | Đủ mã, tên hàm bị làm rối |
| GAutoFree 2.4.3.5 | `E:\PHCT\GAUTOFREE\Release\GAuto_Auto_None.exe`, dịch ngược ra thư mục tạm | Đủ mã, tên hàm rõ (`AutoAccount.cs` 36.812 dòng) |
| GAuto 2.5.3.2 | `REA/GAuto` (danh sách kiểu và chuỗi) | **Chỉ có tên**, bị làm rối. So chuỗi với bản Free chỉ dôi ra vài nút của khung đặt lịch, chế đồ và `cboxResetOutGame`; không thấy tên tính năng vật phẩm mới. Không kết luận được phần logic |
| LinhNXAuto | `src/KL3DAuto.Gui`, `src/KL3DAuto.Core`, `lua/` (cây làm việc 26/12) và nhánh PB-01 | Đủ mã |
| Client Kiếm Long | `REA/KiemLong` (API Lua, danh sách giao diện, chuỗi) | Có tên hàm **không** có nghĩa là server cho dùng; phải dò trong game |

Bỏ qua phần bản quyền, nạp tiền, chat riêng, vượt captcha, giả máy của các bản kia.

## 3. Lỗi vật phẩm hiện có, nên sửa trước (nhóm A)

### A1. Lọc nhặt có thể hủy nhầm đồ đang có trong túi. Mức: CAO
- `kl3d_ui_helpers.lua:2063` `AutoLoot`: khi chọn "Nhặt hết trừ" hoặc "Theo danh sách", Auto ghi nhớ các ô đang trống **kể cả khi không có bọc nào mở**.
- `kl3d_ui_helpers.lua:2136` `ApplyLootFilter`: 3 nhịp sau, mọi món xuất hiện ở các ô đó mà không qua bộ lọc đều bị hủy. Code không phân biệt món từ bọc với món từ nguồn khác.
- Vì vậy, đồ đến trong khoảng đó có thể bị hủy: thuốc Auto vừa mua ở Shop Điểm Tặng, thưởng nhiệm vụ, đồ giao dịch, đồ lấy từ kho. Nếu "Tự sắp xếp tay nải" (`MainForm.cs:6516`) dồn đồ cũ vào ô trống đúng lúc đó, đồ cũ cũng bị coi là đồ mới.
- Chọn "Theo danh sách" mà để danh sách rỗng thì mọi món mới đều bị hủy.
- agy truy vết lại nhịp chạy và xác nhận: cửa sổ này chiếm 3 trên 6 nhịp; tự mua thuốc (`MainForm.cs:6158`) và module nhiệm vụ (`:6280`) đều có thể chạy lọt vào.
- Hướng sửa: chỉ chụp ô trống ngay trước khi nhặt một bọc đang mở; so theo mã món thay vì theo ô; hoãn lọc khi vừa mua, sắp xếp, nhận thưởng; danh sách rỗng thì không hủy gì.

### A2. "Hủy trang bị dỏm" không kiểm tra món có phải trang bị không. Mức: CAO, cần dò
- `kl3d_ui_helpers.lua:2164` `DiscardItems` hủy mọi ô có `GetItemQuality(i) == 0`, không kiểm tra loại, cấp, khóa, số dòng hay số sao.
- Chưa biết hàm này trả gì cho thuốc, đạo cụ. Nếu trả 0 thì thuốc cũng bị hủy. Cần đọc thử giá trị trong game, không hủy.
- "Giữ VK" chỉ dò chữ kiếm, đao, cung, thương trong tên; vũ khí loại khác (bổng, phiến, hoàn, nỏ...) không được giữ.
- GAuto làm chặt hơn: chỉ xét loại trang bị, chờ có thông tin món, giữ đồ quý theo mã và theo tên (`VatPhamQuy`, `AutoAccount.cs:6731`), giữ khi số dòng ≥ N hoặc số sao ≥ M (`CleanUpInventory`, `:5368`, xét dòng/sao ở `:5418-5422`). iAuto có "Hủy khi số dòng < N và số sao < M".

### A3. Danh sách so khớp theo một phần tên, không có danh sách bảo vệ. Mức: TRUNG BÌNH
- `MatchAny` (`kl3d_ui_helpers.lua:367`) chỉ cần tên **chứa** chữ trong danh sách. Ghi "Thạch" là hủy hoặc bán mọi món có chữ "Thạch".
- Hủy và bán tự động không ghi log đã mất món gì (`MainForm.cs:6149`, `:6155`).
- iAuto so theo danh sách tên và tách riêng món khóa, không khóa (`method_449`, `Class106.cs`; dùng ở `:34468`, `:34489`).
- Hướng sửa: mặc định khớp đúng tên, dùng dấu `*` khi muốn khớp một phần; thêm danh sách "Không bao giờ hủy/bán"; ghi log tên và số lượng.

### A4. Tự ăn thuốc và dùng đồ theo giờ khi cửa hàng đang mở có thể thành BÁN đồ. Mức: CAO
- `AutoEat` (`kl3d_ui_helpers.lua:1111`) và `UseItemByName` (`:2954`) "bấm dùng" món trong túi mà không kiểm tra cửa hàng NPC hoặc thương khố đang mở.
- Chính `SellItems` (`:2192`) bán đồ bằng cách bấm dùng món khi cửa hàng mở. Vì vậy máu thấp đúng lúc cửa hàng mở thì cả chồng thuốc có thể bị bán, hoặc bị cất vào kho nếu kho mở.
- `VerifyUse` (`:931`) thấy món biến mất lại coi là "dùng thuốc thành công".
- Hướng sửa: không tự dùng món khi cửa hàng, thương khố, giao dịch hoặc sạp đang mở. `SellItems` và `BankStoreItems` phải kiểm tra cửa sổ còn mở trước **từng món**, vì đóng giữa chừng thì lệnh bán hoặc cất biến thành lệnh dùng.

### A5. Tự ăn thuốc nhận dạng theo cả phần mô tả. Mức: TRUNG BÌNH, cần dò
- `TryUseBagMedicine` (`:976`) so từ khóa rất rộng như "huyết", "sinh lực", "nội lực" với cả tên lẫn mô tả món. Trang bị hoặc đan quý có chữ đó trong mô tả có thể bị dùng hoặc mặc nhầm. Danh sách thức ăn pet có chữ "linh thú".
- Hướng sửa: ưu tiên mã món và loại món; bỏ so mô tả; cho người chơi chọn món được phép ăn.

## 4. Tính năng vật phẩm còn thiếu (nhóm B)

Cột "Khả thi": **Cao** là đã có phần lớn đường đi hoặc hàm; **Vừa** là phải dò trong game trước.

| Mã | Tính năng | iAuto | GAuto | LinhNXAuto hiện tại | Khả thi trên Kiếm Long |
|---|---|---|---|---|---|
| B1 | **Đầy túi: về thành, bán, sửa, mua, quay lại bãi** | `method_465` `:34330` (bán theo DS), `method_229` `:21561` (đi tới NPC bán) | `ThungDo_MuaBanItem` `:5468`, `BackToTrainSpot` | Chỉ gọi `GoToMap` (`MainForm.cs:6269`); về tới thành thì đứng đó tới khi túi hết đầy | Cao: đã có đi lại, nói chuyện NPC, `KL3D_ShopSell` |
| B2 | **Tự bán theo danh sách** | Có, tách món khóa | Có | Chỉ bán khi người chơi tự mở cửa hàng; bằng cách dùng món (`:2192`) dù Core đã có gói bán của game | Cao |
| B3 | **Mua đồ ở NPC theo danh sách và số lượng** | DS "Mua", Mua 100 Kim Sang Dược | `ListItemToBuy`, NPC dược và NPC thú | Nút "Mua đồ" báo chưa hỗ trợ (`MainForm.cs:1032`); chỉ mua 3 món ở Shop Điểm Tặng | Cao: có `KL3D_ShopBuy`; cần đọc danh sách hàng của NPC |
| B4 | **Về thành khi hết thuốc, hết thức ăn pet, máu/khí thấp** | Trị liệu khi hết máu/khí (`:14591`), mua đồ sau khi chết | `cboxVeThanhHetMau/HetBNM/HetThucAn` `:6652-6681` | Không có | Cao, dùng chung B1 |
| B5 | **Tự đi sửa trang bị theo độ bền** | `method_264` `:23381`, "Độ bền N" | Không có | Chỉ sửa khi có cửa hàng đang mở (`AutoRepairAll` `:3004`) | Cao: có `GetItemDur`, `RepairAll`; cần toạ độ NPC sửa |
| B6 | **Trị liệu NPC khi đang chạy việc, sau khi chết** | Có | `cboxDuY` `:5537` | Chỉ khi rảnh, đang ở 3 thành, máu/khí < 65% (`MainForm.cs:6529`) | Cao, đã có 3 NPC |
| B7 | **Cất đồ vào thương khố khi đầy** | `method_451` `:33780` | Không có cất khi đầy; chỉ dùng kho khi chế đồ (`:8256`) | Chỉ cất tay khi kho đang mở (`BankStoreItems` `:4336`), đếm mà chưa kiểm tra món đã vào kho | Vừa: SAFE-05 mới xong bước dò |
| B8 | **Lấy đồ, cất/lấy vàng thương khố** | `method_446` `:33620`, `method_164` `:17663` | Không thấy | Không có | Vừa: client có `SaveMoneyToBank`, `GetMoneyFromBank` |
| B9 | **Dùng đồ theo danh sách, tách món khóa** | `method_466`, DS "Dùng" có [Locked] | `ListItemToUse` theo giây (`:31253`) | Có "Tên:Phút", không phân biệt khóa, không xét hiệu ứng còn hay hết | Cao: có `GetItemBindStatus` |
| B10 | **Tự dùng x2 / x4 kinh nghiệm** | Có | `:29738`, `:29764` | Ô khóa: chưa có danh sách món. Tạm dùng được bằng "Tên:60" | Cao khi có tên món thật |
| B11 | **Mở hộp, rương thưởng** | Hộp Thần Binh, Rương Phụ Bản | Theo DS dùng | Có mở BTĐ; hộp khác chỉ qua "Dùng item theo thời gian" | Cao, gộp vào B9 |
| B12 | **Chỉ nhặt đúng món cần** | "Chỉ Nhặt" | Có: lọc theo danh sách rồi nhặt từng món (`NhatBoc` `:35815`, `CallPickItemPacket` `:36591`) | Nhặt hết rồi hủy | Vừa: game mới thấy `PickAllItem`; cần dò giao diện `lootpacket` và gói nhặt. Làm được thì hết hẳn A1 |
| B13 | **Gộp, tách chồng** | Sắp xếp, tách (`:4339`) | `JoinMyItem` `:16015`, `CallSplitItemPacket` `:9828` | Có sắp xếp (`PackUpPacket`), chưa tách | Cao (`SplitItem`), nhu cầu thấp |
| B14 | **Giám định trang bị** | Ctrl + / (`:39687`) | Không có; ô "giám định" của GAuto chỉ đọc chỉ số đồ trong túi | Không có | Vừa: client có giao diện `identify`; cần biết phí và món tiêu hao |
| B15 | **Treo shop / bày sạp theo bảng giá** | `method_21` `:4654`, DS "Treo Shop" | Không thấy | Không có | Vừa: client có `stallsale`, `ReferItemPrice`. Sai giá là mất tiền |
| B16 | **Tự mặc đồ cấp thấp vào ô trống** | `:4038`, "Tự trang bị đồ cấp ≤ N" | Không thấy | Không có | Vừa, chỉ có ích khi cày nhân vật mới |
| B17 | **Không tự nhặt trong phó bản** | "Không tự nhặt phó bản" | Không thấy | Tự nhặt ở mọi bản đồ, chỉ Q bang có lúc tạm ngưng | Cao, việc nhỏ |

## 5. Tính năng tiện ích còn thiếu (nhóm C)

| Mã | Tính năng | iAuto | GAuto | LinhNXAuto hiện tại | Khả thi, ghi chú |
|---|---|---|---|---|---|
| C1 | **Đặt lịch theo giờ** (giờ bắt đầu, kết thúc, việc) | `method_265` `:23418`, có cả thoát game, tắt máy | `ListScheduler` `:29103` | Ô "Đặt lịch" khóa; chỉ có giờ cố định trong vài module và chạy lại 00:05 | Cao, phần lớn nằm ở GUI |
| C2 | **Nhận x2 và đóng băng x2 ở NPC** | `method_278` `:24199`, `method_279` `:24249` | `NhanX2EXP` `:26460` | Không có | Vừa: cần toạ độ và dòng thoại NPC "Lĩnh 2 lần kinh nghiệm" |
| C3 | **Báo động sắp hết máu** | Có | Không thấy | Có mất kết nối, tử vong, đứng im; thiếu máu thấp | Cao, việc nhỏ |
| C4 | **Thoát game theo điều kiện**: đạt cấp, online N giờ, đầy túi | `:14424-14450` | Hẹn giờ tắt | Chỉ khi xong Sư Môn / Thương nhân, khi chết, khi đứng im | Cao, việc nhỏ |
| C5 | **Điểm danh, nhận lễ bao** | `DiemDanh`, `NhanLeBao` | `NhanLeBao` `:27966` | Không có | Vừa: client có giao diện `monthlysign`; cần xem server có mở không |
| C6 | **Báo động câu hỏi xác minh** (chỉ báo, không trả lời) | Có phần tự trả lời, không lấy | Báo và thoát game | Ô khóa | Vừa: phải gặp khung câu hỏi thật để nhận dạng |
| C7 | **Báo động bị PK, thoát khi bị PK máu thấp** | Có | Báo động `:28391`, thoát game `:30092`, tự vệ theo danh sách người vừa đánh mình `:30120` | Ô khóa: chưa có cách đọc người tấn công | Vừa, cần dò Core. Bản rẻ hơn: báo khi máu tụt nhanh mà không đánh quái |
| C8 | **Nâng tâm pháp tới cấp chọn** | `method_482` `:35632` | Không thấy | Không có | Vừa: có `SkillStudy_Do`, hàm xem giá. Tốn vàng và kinh nghiệm nên phải có mức trần |
| C9 | **Cộng điểm pet** | Có | `CallAddPetPoint` `:10521` | Không có | Cao: client có `Add_Attribute`. Không hoàn tác, mặc định tắt |
| C10 | **Nhận hồi sinh tại chỗ, tự rời Địa Phủ về thành đã chọn** | `:8914`, `:14772` | `CallHoiSinh`, `CallThoatXac` `:29560` | Chỉ chờ N giây rồi thoát xác (`HandleDeath` `:2654`); không bấm nhận khi đồng đội cứu | Cao: client có `SendReliveMessage_Relive`; cần dò lối ra Địa Phủ |
| C11 | **Mở mật khẩu cấp 2** | Có | `CallMoPass2` `:11213` | Ô khóa, đang chờ Sandy quyết | Vừa: có `unlockminorpassword`. Liên quan bảo mật, xem câu hỏi ở mục 8 |
| C12 | **Chờ đủ đội rồi mới vào phó bản** | "Phụ bản đủ người" | Chờ PT | Có mời đội, triệu tập; chưa có điều kiện chờ chung | Cao. Phối hợp với PB-01 đang làm |
| C13 | **Buff đồng đội cho phái khác Nga My** | Tuyệt Tình, Quỷ Cốc | `BuffHoTro` | Buff Nga My đầy đủ; buff hỗ trợ khác chỉ theo chu kỳ | Vừa: cần mã kỹ năng từng phái |
| C14 | **Tắt âm game, giới hạn CPU** | Có | Không thấy | Không có | Cao, không đụng vào game |
| C15 | **Phím tắt toàn cục tự chọn** | Nhiều phím | `frmHotKeys` | Mới có phím ẩn/hiện game đăng ký toàn cục (`MainForm.cs:8789`), chưa cho tự chọn | Cao, nhu cầu thấp |
| C16 | **Chăm pet tách máu và độ vui, chọn loại thức ăn** | `:23872` | `CallPlayMyPet` `:8835` | Gộp chung một danh sách, mốc vui cố định 60; ô chọn loại thức ăn chưa có tác dụng (`MainForm.cs:2022`) | Cao: client có hàm Pet `Feed`, `Dome` |
| C17 | **Lệnh cho cả đội theo sau, nhường trưởng nhóm, rời đội** | Có | Có | Tự đồng ý theo sau; chưa có lệnh bắt cả đội theo | Cao: có `TeamFrame_AskTeamFollow` |
| C18 | **Ẩn khung chat, ẩn tên và danh hiệu, tự xuống ngựa khi rảnh** | Có | Một phần (ẩn game) | Chưa có; ẩn tên đang khóa. Giảm RAM thì đã có khi ẩn game (`TrimGameMemory` `MainForm.cs:8085`), bản nén định kỳ đã bỏ vì gây khựng (`:5760`) | Vừa |

## 6. Nhiệm vụ và phần không nên làm

**Nhiệm vụ.** Các ô đang khóa (Luyện Kim, Tụ Bảo Bồn, Bách Hoa Duyên, Tu Dưỡng Con, Tàng Kinh Các, Phụng Hoàng, Cầu Nguyện, Đoạt Bảo Rương, Phiêu Miễu Phong, Lâu Lan Tầm Bảo, Yến Tử Ô, Nhặt tuyết, Tân Thủ) đã ghi lý do ở `MainForm.cs` ~1296: chưa thấy NPC hoặc cổng vào trên Kiếm Long. Rà lần này không có bằng chứng mới để đổi kết luận đó. Việc còn dở trong tầm tay là Cầu Phúc, Linh Thú (demo), và ba phó bản đang làm ở PB-01. Càn quét phó bản của iAuto dựa vào script riêng của server TLBB; chưa thấy dấu hiệu Kiếm Long có.

**Không nên làm:**

| Nhóm | Lý do |
|---|---|
| Cường hóa, tăng sao, đục, khảm, tôi luyện, chế trang bị, tháo/đeo | Tiêu hao, không hoàn tác |
| Gom, chia đồ, vàng, KNB giữa các nhân vật | Lỗi là mất tài sản, không hoàn tác |
| Mua bằng KNB | Tốn tiền thật |
| Auto PK, tuyên chiến | Rủi ro khóa tài khoản |
| Vượt captcha, giả máy, tạo nhân vật hàng loạt | Trái quy tắc dự án |
| Nạp tiền, chat, hộp thư, cập nhật của iAuto/GAuto | Phần bản quyền riêng |

**Phần LinhNXAuto đã ngang hoặc hơn:** Thương nhân, Q Bang 8 chữ, Sư Môn, Buff Nga My, Chế Dược, Trồng trọt, Thời trang, tự đăng nhập lại và chạy tiếp, gom log lỗi, chia màn hình, danh sách ưu tiên/bỏ qua quái.

## 7. Đề xuất thứ tự làm (chờ duyệt)

| Đợt | Gồm | Vì sao | Rủi ro |
|---|---|---|---|
| **1. Chặn mất đồ** | A1 tới A5, B17 | Đang có trong bản hiện hành | Thấp, chỉ làm Auto hủy ít đi |
| **2. Vòng về thành** | B1, B2, B3, B4, B5, B6, C10 | Giúp treo máy dài mà không phải canh | Vừa: bán nhầm. Cần A3, A4 xong trước |
| **3. Lịch và cảnh báo** | C1, C3, C4, C14 | Chủ yếu ở GUI, ít phụ thuộc game | Thấp |
| **4. Thương khố và kinh nghiệm** | B7, B8, B9, B10, B11, C2, C5 | Có ích nhưng phải dò NPC, hàm trước | Vừa |
| **5. Tùy nhu cầu** | B12 tới B16, C6 tới C9, C11 tới C13, C15 tới C18 | Nhu cầu thấp hơn hoặc cần dò nhiều | Tùy mục |

Hướng kỹ thuật chung theo quy tắc dự án: bán và mua qua gói của game trong Core (`KL3D_ShopSell`, `KL3D_ShopBuy` đã có); đọc loại món, khóa, độ bền, chất lượng bằng hàm của game; món nào chưa có hàm trong Core mới dùng Lua và ghi rõ lý do. Mỗi thao tác hủy, bán, cất phải kiểm tra lại túi sau khi làm và ghi log.

Cần Sandy hỗ trợ trong game khi tới đợt tương ứng: đứng cạnh NPC bán đồ, NPC sửa, NPC x2 và thương khố để Auto ghi lại tên, toạ độ, dòng thoại; đọc thử chất lượng của vài món thuốc và trang bị (chỉ đọc).

## 8. Câu cần Sandy quyết

1. Duyệt đợt 1 và 2 để ra SPEC cho agy không? Đây là đề xuất của báo cáo.
2. Mật khẩu cấp 2 (C11): có cho Auto lưu mật khẩu, mã hóa như L-Login, hay để người chơi tự mở? Đề xuất: tự mở.

## 9. Kết quả kiểm tra chéo với agy

Hai lượt chạy độc lập, chỉ đọc: một lượt soát từng mục của bản nháp, một lượt tự lập danh sách mà không được mở báo cáo này.

- **Thống nhất:** A1, A2, A3, vòng về thành là khoảng trống lớn nhất, và toàn bộ mục 6.
- **agy sửa đúng, đã kiểm lại trong mã và sửa báo cáo:** B5 (GAuto không sửa trang bị), B11 (iAuto "Hợp" Điển Tịch là ghép, không phải mở hộp), B12 (GAuto có nhặt từng món), B13, B14 (GAuto chỉ đọc chỉ số), C7, C15. Mục "cộng điểm nhân vật theo tỉ lệ" bị bỏ vì danh sách "Point" của iAuto là bảng sửa toạ độ; LinhNXAuto đã làm tốt hơn ở điểm này.
- **agy tìm thêm, đã kiểm lại và đưa vào:** A4, A5, B16, B17, C10, C16, C17, C18.
- **Khác nhau về mức ưu tiên:** agy xếp treo shop (B15) giá trị cao và gom đồ giữa nhân vật giá trị vừa. Báo cáo để B15 ở đợt 5 và không đề xuất gom đồ, vì sai giá hoặc lỗi giao dịch là mất tài sản, không hoàn tác.
- **Vòng chốt:** agy đọc lại bản đã sửa, còn một điểm chưa đạt là C18 (LinhNXAuto đã có giảm RAM khi ẩn game). Đã sửa, agy xác nhận: **KẾT LUẬN: OK**. Hai bên thống nhất toàn bộ báo cáo.
