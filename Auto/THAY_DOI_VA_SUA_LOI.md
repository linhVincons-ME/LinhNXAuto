# KiemLongAuto: thay đổi và lỗi đã sửa (01/12/2026)

Bản gốc trước khi sửa được giữ ở `_backup_truoc_khi_sua/`.

Nguyên tắc port:
- Chức năng có ở cả GAuto lẫn GAutoFree thì làm theo GAutoFree.
- Chức năng chỉ GAuto có thì lấy từ GAuto.
- Tính năng tự chế (nút Hồi phục, Hủy ngay, Nga My, Pet CS/HT/AOE, thanh nhanh…) giữ nguyên hành vi.
- Không chép mã gốc của GAuto, không đưa phần bản quyền hay crack vào. Mọi logic đều viết lại bằng Lua API của Kiếm Long.

## 1. Lỗi đã sửa

### Kết nối game (KL3DMemory.cs, dllmain.cpp)
| # | Lỗi | Hậu quả | Cách sửa |
|---|-----|---------|----------|
| 1 | `QueryLua` không xóa `__KL3D_OUT` trước khi chạy | Đọc lại kết quả của lệnh trước. Log "Tự hồi phục" lặp lại dù không dùng thuốc | Luôn chạy `__KL3D_OUT=nil` trước mỗi truy vấn |
| 2 | Dùng `SendMessage` đồng bộ | Game đơ hoặc đang load map thì Auto treo theo, không bấm được gì | Đổi sang `SendMessageTimeout` (3 giây, ABORTIFHUNG) và không ghi đè buffer khi lệnh trước còn chờ |
| 3 | Lệnh dài hơn 32.760 byte bị cắt cụt mà không báo | Lỗi cú pháp Lua trong game | Báo lỗi rõ ràng. File lớn được chia nhỏ, ghép lại trong game rồi gọi `loadstring` |
| 4 | Đọc file Lua dạng UTF-8 rồi đổi sang ANSI | Từ khóa tiếng Việt bị mất dấu nên không khớp được tên thuốc | File được gửi nguyên byte, giống như `dofile` |
| 5 | Core chỉ chờ cửa sổ game 5 giây nhưng vẫn tạo FileMapping | Auto tưởng đã tiêm xong trong khi WndProc chưa được móc. Mọi lệnh bị nuốt im lặng | Chờ tối đa 120 giây và chỉ tạo mapping sau khi móc thành công. Chỉ móc cửa sổ của đúng PID |
| 6 | `CreateRemoteThread` chạy lại mỗi 180ms khi Core chưa sẵn sàng, và không giải phóng bộ nhớ | Spam luồng và rò rỉ bộ nhớ trong game | Chỉ thử lại sau 5 giây, có `VirtualFreeEx` |
| 7 | `Process.MainModule` có thể ném ngoại lệ, và handle của game đã tắt vẫn được giữ | Auto sập hoặc gắn nhầm vào tiến trình đã chết | Bọc try/catch, kiểm tra `GetExitCodeProcess`, giải phóng đối tượng Process |
| 8 | Game tắt rồi mở lại (đổi PID) mà cờ "đã nạp Lua" vẫn còn | Lua không được nạp lại vào game mới | Theo dõi PID. Khi PID đổi thì nạp lại toàn bộ |
| 9 | Ngoại lệ trong Timer không được bắt | Sập cả Auto | Bọc try/catch và ghi ra log |

### Lua và logic
| # | Lỗi | Cách sửa |
|---|-----|----------|
| 10 | `gauto_specs_data.lua` không được nạp vào game | Nạp tự động. Tìm đường liên map, RunFastTN, tọa độ Khoáng Dược và Ác Tặc/Ác Bá giờ đã có dữ liệu |
| 11 | RunFastTN dùng khóa `[0] =` cho cả 10 dòng nên chỉ còn 1 dòng (lỗi trong `Export-GAutoSpecs.ps1`) | Sửa cả file dữ liệu lẫn script xuất |
| 12 | 3 module Thương nhân, KNS, AT/AB chỉ là khung rỗng | Viết đầy đủ (xem phần 2) |
| 13 | `KL3DAuto.Step` chạy cả 3 module cùng lúc | Các module tranh nhau lệnh di chuyển. Giờ chỉ chạy 1 module theo thứ tự ưu tiên |
| 14 | Đánh quái gọi `AutoHit(1)` mỗi 2,7 giây và không bao giờ tắt | Chỉ bật khi auto-train của game đang tắt. Tắt khi bỏ tích "Đánh quái", tạm dừng nhân vật hoặc đóng Auto |
| 15 | Cooldown tính theo số tick | Đổi "Tốc độ" hoặc "Làm nhẹ" làm sai thời gian ăn thuốc và buff. Giờ tính bằng mili-giây thật |
| 16 | "Tốc độ" và "Làm nhẹ" ghi đè nhau | Chu kỳ = theo Tốc độ (mặc định 8 = 180ms). Làm nhẹ nhân đôi |
| 17 | Nút "Bán" gọi `RecycleShop_EnterSell` (sạp thu mua người chơi) và bỏ qua danh sách bán | Bán đúng các món trong danh sách khi cửa hàng NPC đang mở |
| 18 | Chuỗi gửi vào Lua chỉ xóa dấu `'` | Tên chứa `\` hoặc xuống dòng làm hỏng lệnh. Giờ escape đầy đủ |
| 19 | Đường dẫn cứng `D:\DevV2\...` | Tự tìm thư mục `lua` cạnh `bin`, trong `bin`, hoặc trong `BinRelease\AutoLua` |
| 20 | `SafeStr` trả 2 giá trị (`string.gsub`) | Chỉ trả chuỗi |
| 21 | Phím tắt Ctrl+O và Ctrl+M chỉ ghi trên menu, không hoạt động | Đã gắn phím tắt thật |

## 2. Chức năng đã nối hoặc port mới

| Chức năng | Nguồn | Trạng thái |
|-----------|-------|------------|
| Lưu và nạp toàn bộ cấu hình (`bin\KL3DAuto.ini`) | GAutoFree AutoSettings | Mới |
| Đánh quanh điểm: Bán kính, tâm Map/X/Y, tự chạy về bãi khi ra khỏi bán kính | GAutoFree DANHQUANHDIEM / LENLAIBAITRAIN | Mới |
| Xoay vòng F1-F10, tôn trọng menu "Sử dụng skill F1" | GAutoFree | Đã nối |
| Nhặt hết / Theo danh sách / Nhặt hết trừ | GAutoFree NhatItemModes | Mới. Game chỉ có `PickAllItem`, nên Auto nhặt cả bọc rồi bỏ những món mới vào túi mà không qua bộ lọc |
| Bán theo danh sách (tự động hoặc bấm nút) | GAutoFree SELLING_NPC | Mới |
| Túi đầy: ngưng N phút, hoặc về thành | GAutoFree / GAuto VETHANH | Mới |
| Sau khi chết: Treo / Out game / Lên bãi, Thoát xác sau N giây | GAuto AfterDeathSettings | Mới |
| Thu pet khi chọn lại "Không xuất" | GAutoFree PetActions | Mới |
| Nga My: D.sách (chỉ buff người trong danh sách), danh sách phụ được buff trước, tự chọn bản thân làm mục tiêu | GAutoFree NgaMyBuffModes | Đã nối |
| Theo sau: theo tên (giữ nguyên) và theo đội trưởng (đồng ý theo đội) | GAutoFree | Đã nối |
| Mời đội: mời mục tiêu đang chọn | Tự chế | Đã nối |
| Tự rao chat: thêm ô nội dung và số giây | GAutoFree | Mới |
| Di chuyển liên map theo `auto_paths` (BFS), qua cổng portal hoặc cổng NPC, phát hiện kẹt | GAuto MOVE_LONG_PATH | Mới |
| Thương nhân: chạy Thành mình ↔ Thành thường N lượt; nút ĐI / Dừng / VỀ / Hướng nào / Xóa dữ liệu; Fix kẹt thành; Tự nhận phiếu; khinh công RunFastTN | GAuto THUONGNHAN | Mới |
| Khoáng + Dược (tuần tra các điểm của bản đồ đang chọn), Đứng im | GAuto KHAIKHOANG_HAIDUOC | Mới |
| Ác Tặc / Ác Bá: tuần tra các điểm ATAB và bật auto-train tại mỗi điểm | GAuto ATAB | Mới |
| Thuốc theo ID trong TLBB.db (HPItem/MPItem) | GAuto | Mới (cần chạy lại script xuất dữ liệu) |
| Bảng mã chữ **VISCII** (mặc định) | Mới | Đã xác định từ tên vật phẩm thật: Kiếm Long dùng VISCII. Log hiện đúng tiếng Việt có dấu. Danh sách nhặt/hủy/bán gõ tiếng Việt có dấu giờ khớp được với tên trong game. Từ khóa thuốc, kỹ năng (Cộng Sinh, Huyết Tế, Thanh Tâm, Phật Quang…) được đổi sang VISCII khi nạp vào game |

## 3. Chưa làm được (đã khóa trên giao diện, có ghi chú khi rê chuột)

Các mục sau cần dữ liệu NPC, hội thoại hoặc API mà Kiếm Long chưa mở, hoặc chưa có trong bản phân tích:
- Tab Nhiệm vụ: Đặt lịch, Auto PK, Trừng Ác, Luyện Kim, Tàng Kinh Các, Quest Sư Môn, Đoạt Bảo Rương, Q1/Q2, YTO, Linh Thú, Nhặt tuyết…
- Trồng trọt: không có API ô ruộng.
- Mua đồ ở NPC, Thương nhân "Mua theo chỉ định": không có dữ liệu TNItem hoặc cửa hàng.
- Tự vệ khi PK, chế độ ->Key / ->Tên / Gom / Only pet / KS: auto-train có sẵn của game tự chọn quái.
- Nhiều cửa sổ game cùng lúc trong một Auto: Bridge đã liệt kê được các PID (`EnumerateGameProcessIds`), nhưng giao diện vẫn điều khiển 1 nhân vật.

## 4. Lưu ý khi dùng
- **Phải chạy lại `Build_Auto.bat`**: các file trong `bin\` vẫn là bản cũ, còn `Mo_Auto.bat` chỉ build khi chưa có exe.
- Một số hàm game được gọi có kiểm tra tồn tại trước (`Pet:Go_Relax`, `Player:SendReliveMessage_OutGhost`, `Talk:SendChatMessage`, `InviteTeam`, `SendAgreeTeamFollow`, `QuestFrameOptionClicked`). Tên các hàm này lấy theo engine gốc nhưng chưa được kiểm chứng trên Kiếm Long. Hàm nào không có thì Auto bỏ qua, không làm crash game.
- Đã kiểm tra: build C# (cả GUI lẫn Bridge) không lỗi; kiểm tra cú pháp dllmain.cpp; chạy thử Lua trên giả lập API (ăn thuốc, lọc nhặt, đánh trong bán kính, chết và thoát xác, Thương nhân, Ác Tặc, nạp file chia nhỏ). Chưa chạy thử trong game thật.

## 5. Cập nhật sau khi chạy thử (17:30 01/12)
- Tìm nút giao diện trong cả các bảng `*_Env`, không chỉ trong `_G`. Không thấy nút thì gọi thẳng `act:DoSubAction()` hoặc `act:DoAction()`.
- Log dùng thuốc ghi kèm cách đã dùng, ví dụ `[act:DoSubAction]` hoặc `[nut ...:Sub]`. Bấm "Hồi phục" sẽ luôn in thêm dòng "Chẩn đoán".
- Thức ăn pet: chỉ so theo tên (thêm "Trách Mãnh") và theo mã vật phẩm. Không còn so phần mô tả.
- Bản cũ có từ khóa viết theo TCVN3 ("huyÕt", "khÝ"), không khớp với tên vật phẩm VISCII của game. Đã bỏ.

## 6. Tự dò cách dùng thuốc (17:45 01/12)
- Log chạy thử cho thấy bảng mã VISCII đã hiện đúng, nhưng cách cũ (gắn tạm vật phẩm vào một nút túi đồ rồi gọi `DoSubAction`) không làm thay đổi máu/mana.
- Auto giờ thử lần lượt 5 cách: nút túi đồ đang chứa đúng vật phẩm (`goc:DoAction`, `goc:DoSubAction`), nút gắn tạm (`tam:DoAction`, `tam:DoSubAction`) và `Packet_Use_Clicked`.
- Sau mỗi lần dùng 1,5 giây, Auto kiểm tra số lượng vật phẩm có giảm hoặc HP/MP có tăng không. Cách có tác dụng được giữ lại và log ghi "Đã tìm được cách dùng thuốc có tác dụng". Cách không có tác dụng bị bỏ qua. Nếu cách đã chọn 3 lần liền không tác dụng thì Auto dò lại.
- Dòng "Chẩn đoán" có thêm `Pk=` (nút túi đồ nào đang chứa vật phẩm nào) và `Cach=` (cách đang dùng).

## 7. Thương nhân viết lại theo GAutoFree (18:00 01/12)

Nguồn đã đọc: `GAuto_Auto_None.exe` của GAutoFree (hàm `AutoAccount.RunningTrade`, `RefreshTNMenu`, `CallTalkNPC`, `CallBuyTN`, `CallSellTN`) và `GAuto Crack.exe` của GAuto (cùng thuật toán, tên bị làm rối). Hai bản giống nhau về chu trình nên làm theo GAutoFree. Chỉ đọc hành vi, không chép mã và không dùng phần bản quyền.

### Chu trình của GAutoFree
1. Bắt buộc nhập **ID bản đồ thành bang mình** và **thành bang bạn** (không phải thành thường). Thiếu thì báo và dừng.
2. Kiểm tra **Ngân phiếu** (vật phẩm 40002000) trong túi. Chưa có thì về thành mình, tới NPC thương nhân tại **(149, 56)**, chọn dòng nhận phiếu (script 805012, lựa chọn 2). Không bật "Tự nhận phiếu" thì dừng.
3. Đứng cạnh NPC (≤ 3 ô): mở cửa hàng (lựa chọn 5), **bán** hàng có lãi, rồi **mua** (3 cái mỗi lần) đến khi hết tiền phiếu hoặc hết món hợp.
   - Tự chọn: món có chênh lệch giá giữa 2 thành cao nhất theo lịch sử. Chưa có lịch sử thì mua món đắt nhất còn mua được.
   - Theo chỉ định: chỉ mua món đã chọn của thành đó, giá ≥ mức "giá cao hơn" (nếu tích); sau mỗi lần mua, mức này nâng lên bằng giá vừa mua.
4. Đổi chiều đi/về. Về thành mình mà tiền phiếu ≥ mức cần thì trả phiếu (lựa chọn 3), cộng 1 lượt. Đủ số lượt thì dừng.
5. "Chỉ chạy": chỉ chạy qua lại, không nhận phiếu, không mua bán.

### Đã làm trong KiemLongAuto
- `lua/modules/mod_thuong_nhan.lua` viết lại theo chu trình trên. Ghi nhớ giá từng món ở từng thành để tính chênh lệch, ghi nơi mua để không bán lại hàng ở chính thành vừa mua. Dừng mua khi số hàng trong túi không tăng (hết tiền hoặc túi đầy).
- Giao diện tab Thương nhân: ô "ID bản đồ" cho 2 thành bang (-1 = chưa nhập), chọn món theo bảng TNItem (120 món), "Giá cao hơn" kèm số tiền, "Chỉ chạy", tọa độ NPC X/Y (mặc định 149, 56). "Mua theo chỉ định" đã mở lại.
- Túi đầy "về thành" giờ về Lạc Dương, không dùng nhầm ID thành bang.

### Phần còn phụ thuộc dữ liệu trong game
GAutoFree gọi thẳng hàm C++ của game qua tinydll (nhận phiếu, mua, bán, đọc giá). Kiếm Long chỉ mở Lua, nên Auto làm bằng cách:
- Mở hội thoại bằng `TalkToNpc`, chọn dòng theo script 805012 hoặc theo chữ ("nhận ngân phiếu", "mua bán", "giao ngân phiếu"...), bấm bằng `QuestFrameOptionClicked`.
- Đọc hàng trong cửa hàng bằng `EnumAction(i, "boothitem")`, mua bằng cách bấm vào món, bán bằng cách dùng hàng trong túi khi cửa hàng đang mở.
- Đọc tiền phiếu từ mô tả của ngân phiếu (2 số đầu tiên). Chưa đọc được thì Auto **không tự trả phiếu** và báo trong game.
Dòng "Chẩn đoán" (bấm Hồi phục) có thêm các mục `Dong` (dòng hội thoại), `ShopMo`, `Ban` (hàng trong cửa hàng) và `Tui` (ngân phiếu, hàng trong túi kèm mô tả) để chỉnh các bước này theo game thật.

## 8. Rà soát Trồng trọt và Khai khoáng / Hái dược theo GAutoFree (02/12)

Nguồn đã đọc: `GAuto_Auto_None.exe` của GAutoFree (`E:\PHCT\GAUTOFREE\Release`, dịch ngược bằng dnSpy): `AutoAccount.TrongTrot`, `TrongTrotAction`, `ThuHoachAction`, `CheckThuHoach`, `KhaiKhoangHaiDuoc`, `DiTimBauVat`. GAutoFree có đủ hai tính năng này nên chỉ làm theo GAutoFree, không lấy thêm từ GAuto. Chỉ đọc hành vi rồi viết lại, không chép mã.

### Cách GAutoFree làm
- **Trồng trọt** chạy song song với chế độ chính, cứ 3 giây kiểm tra một lần. Mỗi lúc chỉ có **một vụ**: gieo ở NPC 1 thì bỏ cờ NPC 2, và ngược lại. Lúc gieo, nó nói chuyện với Người Rơm, chọn menu Sớm (254) hoặc Muộn (255) của script 714xxx, rồi chọn giống cây theo chỉ số Sớm/Muộn. Script tùy bản đồ: Lạc Dương 714021, Tô Châu 714093, Đại Lý 714057, Lâu Lan 714201, Thúc Hà 714129.
- Cây chín sau 305 giây (Sớm) hoặc 4205 giây (Muộn). Quá 300 giây sau giờ chín mà chưa thu thì coi như mất vụ và trồng lại. Lúc thu hoạch, nó tới cách Người Rơm khoảng 1,5 ô, "thọc" tối đa 4 bọc nông sản trong vòng 3 ô, rồi nhặt hết. Nếu bỏ tích "Thu hoạch" thì bỏ qua vụ đã chín và gieo tiếp.
- **Khai khoáng / Hái dược** đi lần lượt các điểm KhoangDuoc của bản đồ đã chọn, bắt đầu từ một điểm ngẫu nhiên (riêng Thái Hồ bắt đầu từ điểm thứ 8). Trong vòng 50 ô, nó tìm bọc gần nhất: khoáng là loại 1–15, dược là loại 101–126, có thêm bộ lọc dược (Quế Tâm, Đương Qui, Hương Phụ, Thương Thuật). Nó chạy tới, xuống ngựa, thọc bọc, chờ thanh thu thập chạy xong rồi nhặt đồ. Bọc đã lấy thì ghi nhớ để không quay lại.

### Lỗi đã sửa
| # | Tệp | Lỗi | Cách sửa |
|---|-----|-----|----------|
| 1 | `mod_ky_nang_song.lua` | Trồng trọt gieo cả 2 NPC cùng lúc. Nếu game chỉ cho một vụ thì NPC 2 nhận câu "đã trồng" và bị đánh dấu là đang trồng, dù không có cây. Sau đó Auto cứ chờ thu một vụ không có. Hành vi này cũng trái với ghi chú "xen kẽ 2 NPC". | Giờ chỉ giữ một vụ như GAutoFree. Thu hoạch xong hoặc mất vụ thì chuyển sang NPC còn lại (nếu đã cài), nên 2 NPC được dùng xen kẽ. |
| 2 | `mod_ky_nang_song.lua` | Không có giới hạn thời gian thu hoạch. Nếu không tìm thấy dòng "thu hoạch", Auto đứng ở trạng thái `TT_THU_x` mãi mãi. | Thêm hạn 300 giây sau giờ chín như `CheckThuHoach`. Quá hạn thì ghi log, bỏ vụ đó và trồng lại. |
| 3 | `mod_ky_nang_song.lua` | Khi thu hoạch, Auto bấm dòng hội thoại theo cột icon `r[3]`, còn lúc gieo lại bấm theo số thứ tự dòng `i`. | Thu hoạch giờ cũng bấm theo `i`. Trước và sau khi thu đều gọi `PickAllItem` để nhặt nông sản rơi ra. |
| 4 | `mod_ky_nang_song.lua` | Dòng nào có chữ "trồng" hoặc "trong" cũng được coi là đã gieo, và việc kiểm tra này đứng trước menu Sớm/Muộn. Vì vậy bấm menu cấp 1 có thể bị tính nhầm là đã gieo. Chỉ số giống cây (`som`/`muon`) cũng có thể trùng với dòng của script khác. | Thứ tự chọn mới: tên cây, rồi chỉ số giống thuộc script 714xxx, rồi menu Sớm (254) / Muộn (255) (không tính là đã gieo), rồi chữ "trồng", rồi theo vị trí như cũ. |
| 5 | `mod_ky_nang_song.lua` | `FindCropSpec` so gần đúng và lấy kết quả khớp đầu tiên. | Ưu tiên tên trùng hẳn, giống GAutoFree so `DisplayName ==`. |
| 6 | `mod_ky_nang_song.lua` | Khi NPC chưa có tên, Auto gọi `TalkToNpc()` không tham số. Hàm C++ thiếu tham số có thể làm lỗi vượt qua `pcall`. | Bỏ lời gọi này. Auto nhắc trong game: "chọn Người Rơm rồi bấm Lấy 1/2". |
| 7 | `mod_ky_nang_song.lua` | Tích cả Trồng trọt và Khoáng + Dược thì Khai khoáng không bao giờ chạy, vì Trồng trọt luôn được ưu tiên. Lúc chờ cây chín (5 hoặc 70 phút), Auto chỉ đứng yên. Ngoài ra, khi chờ, Auto vẫn ép nhân vật về bản đồ trồng trọt. | Như GAutoFree, Trồng trọt giờ chạy song song: lúc chờ cây chín thì đi Khai khoáng/Hái dược (nếu đang bật). Auto chỉ về bản đồ trồng trọt khi có việc gieo hoặc thu. Cột T.Thái hiện dạng `TT_DOI_xxs+KNS_...`. |
| 8 | `MainForm.cs` (`BuildModuleConfigLua`) | `c.Enabled` của Kỹ năng sống được bật cả khi chỉ tích Trồng trọt. Kết hợp với sửa lỗi 7, Auto sẽ tự đi khai khoáng dù người dùng không bật. | `c.Enabled` giờ chỉ theo ô "Khoáng + Dược". Trồng trọt đã có cờ riêng `c.TrongTrot`. |
| 9 | `mod_ky_nang_song.lua` | Đổi bản đồ khoáng/dược nhưng vòng tuần tra vẫn giữ số điểm của bản đồ cũ, và luôn bắt đầu từ điểm 1. | Đổi bản đồ thì lập lại vòng tuần tra, bắt đầu từ điểm ngẫu nhiên (Thái Hồ: điểm 8) như GAutoFree. |

Giữ nguyên các phần tự làm: Đứng im ở điểm gần nhất, thời gian dừng 8 giây mỗi điểm, mở hội thoại bằng `SetAutoRunTargetNPCName`, log `NPC Options`, nút Lấy NPC, Reset.

### Phần GAutoFree không làm lại được trên Kiếm Long
- **Thọc bọc khoáng, dược và nông sản**: GAutoFree đọc danh sách bọc (loại, ID, tọa độ) trong bộ nhớ, rồi gửi lệnh thọc bọc qua `tinydll`. Trong 1.250 hàm Lua của Kiếm Long (`REA/KiemLong/kl3d_lua_apis.txt`) không có hàm nào liệt kê hoặc thu thập bọc. Vì vậy Khai khoáng/Hái dược vẫn chỉ đi tuần các điểm rồi nhặt đồ (`PickAllItem`), không tự đào hoặc hái. Cũng vì thế mà chưa phân biệt được Khai khoáng với Hái dược, chưa có bộ lọc dược, và chưa nhớ được bọc đã lấy. Muốn làm được, Bridge phải đọc danh sách đối tượng trong `CObjectManager` và tìm được hàm thu thập trong game. Việc này chưa có trong bản phân tích REA.
- **Thu hoạch bằng bọc nông sản**: thay bằng chọn dòng "thu hoạch" trong hội thoại Người Rơm, cộng nhặt đồ. Nếu Kiếm Long chỉ cho thu hoạch bằng cách bấm vào cây, Auto sẽ không thu được, nhưng sau 300 giây quá hạn sẽ tự trồng lại chứ không bị kẹt.
- **Đánh quái hoặc luyện công trong lúc chờ cây chín**: phần đánh quái nằm ở C# và đang tắt mỗi khi một module chạy. Chưa nối.
