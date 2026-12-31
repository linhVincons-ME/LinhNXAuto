# KiemLongAuto: thay đổi và lỗi đã sửa (01/12/2026)

Bản gốc trước khi sửa được giữ ở `_backup_truoc_khi_sua/`.

**Nguyên tắc dự án (Sandy, 05/12 01:23):**
- Mọi chức năng ưu tiên chạy qua **Core.dll**: gọi hàm của chính game trên luồng game.
- Địa chỉ hàm dò bằng RTTI hoặc mẫu byte, phải kiểm tra trước khi dùng. Không khớp thì tự tắt và ghi log lý do.
- Chỉ khi game không có hàm phù hợp mới dùng Lua/UI, và phải ghi rõ chỗ nào làm như vậy.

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

## 9. Thọc bọc khoáng, dược và nông sản bằng bộ nhớ game (02/12)

### Cách GAutoFree làm
`tinydll.dll` được tiêm vào client TLBB. Nó đọc các bọc (ID, x, y, loại, chủ) và đẩy sang Auto qua bộ nhớ chia sẻ. Khi cần thu, Auto gửi `PostMessage(WM_THOCBOC, bocID)` và tinydll gọi hàm thu thập của game. Các địa chỉ này viết cho TLBB nên không dùng được cho Kiếm Long. Phần làm lại theo GAutoFree là cách chọn bọc:
- Khoáng là loại 1–15, dược là loại 101–126.
- Bộ lọc dược: Quế Tâm 118, Đương Qui 117, Hương Phụ 119, Thương Thuật 112.
- Chỉ xét bọc trong vòng 50 ô.
- Trạng thái 8 nghĩa là đang thu. Thu xong thì nhặt đồ và ghi nhớ bọc đã lấy.
- Khi thu hoạch, thọc tối đa 4 bọc trong vòng 3 ô quanh Người Rơm.

### Đã tìm trong KL3DClient.exe (bản 1.0.0.3)
- `CTripperObject_Resource` là bọc tài nguyên. Ô vtable[22] trả về 3, ô vtable[25] `Tripper_Active` là hàm thu thập của game: nó tự kiểm tra kỹ năng sống, tự bỏ qua khi nhân vật đang thu (trạng thái +0x148 = 8), rồi gửi gói `CGUseAbility`. `CTripperObject_ItemBox` (vtable[22] trả về 2) là rương đồ.
- Danh sách đối tượng nằm ở `CObjectManager` (0x66F7C0) + 0x58, là cây std::map theo server ID (nút: +0xD isnil, +0x10 khóa, +0x14 đối tượng). Đã duyệt thử bằng cách chỉ đọc trên game đang chạy.
- Tọa độ của đối tượng ở +0x44 / +0x4C, đã là tọa độ bản đồ (xem mục 10: bản đầu chia 1,6 là sai). Con trỏ bản ghi GrowPoint ở +0x100, trong bản ghi: +0xC là mã kỹ năng sống (7 = khai khoáng, 8 = hái dược theo `Tripper_GetCursor`).

### Đã làm
- `src/KL3DAuto.Core/dllmain.cpp`: đăng ký 3 hàm Lua, chạy trên luồng game.
  - `KL3D_ListTrippers()` trả về danh sách bọc theo dạng `id,loại(R/I),x,y,kỹ năng,d1..d8;` cùng một chuỗi trạng thái.
  - `KL3D_TripperActive(id)` trả về `OK`, `BUSY`, `NOTFOUND`, `BADTYPE`, `OFF` hoặc `ERR`.
  - `KL3D_ActionState()`.
  - Vtable được dò qua RTTI. Ô GetType được kiểm tra đúng `mov eax,3; ret` trước khi dùng. Nếu sai, tính năng tự tắt (`TAT: ...`). Mọi thao tác đọc bộ nhớ hoặc gọi hàm đều nằm trong `__try/__except`.
- `lua/modules/mod_ky_nang_song.lua`:
  - Khai khoáng / Hái dược: có bọc hợp lệ trong vòng 50 ô thì chạy tới (≤ 3 ô), gọi thu, chờ trạng thái 8 kết thúc (tối đa 12 giây, thử lại tối đa 3 lần), rồi `PickAllItem` và nhớ bọc đó trong 10 phút. Không có bọc thì đi tuần các điểm như cũ (giữ Đứng im và thời gian dừng 8 giây).
  - Ô "Khai khoáng" và "Hái dược" giờ tách riêng. Chỉ tích "Khoáng + Dược" thì thu cả hai loại.
  - Phân loại bọc: ưu tiên theo mã kỹ năng (7/8). Bộ lọc dược so theo mã loại ở ô `d[C.TypeField]` (mặc định d1).
  - Trồng trọt: khi cây chín, thọc tối đa 4 bọc trong vòng 3 ô quanh Người Rơm. Không thấy bọc nào thì quay về cách chọn dòng "thu hoạch".
- `MainForm.cs`: thêm ô chọn "Lọc dược" (`c.HerbType`) và nút "Dò bọc quanh đây" (in danh sách bọc kèm mọi ô d1..d8 ra log).

### Cần làm / cần thử
- **Core.dll mới chỉ build được khi tắt hết game.** Tắt game, chạy `Build_Auto.bat`, mở lại game. Khi Core là bản cũ, nút Dò bọc báo `Core=NOAPI` và Auto vẫn đi tuần như trước.
- Đứng gần vài điểm khoáng và dược, bấm "Dò bọc", gửi lại log để xác nhận:
  - mã kỹ năng có đúng là 7/8 không;
  - ô d nào chứa mã loại (1–15 / 101–126) để chỉnh `C.TypeField` cho bộ lọc dược.
- Kiểm tra lúc đang cưỡi ngựa có thu được không. GAutoFree xuống ngựa trước khi thu, còn Kiếm Long chưa có hàm xuống ngựa trong Lua.
- Thu hoạch: kiểm tra bọc nông sản có phải `CTripperObject_Resource` không (bấm "Dò bọc" cạnh ruộng đã chín).

## 10. Trồng trọt tự mở Người Rơm, tự đóng hộp, sửa thu hoạch (04/12)

### Lỗi tìm thấy
- **Phải bấm tay vào Người Rơm.** Bản trước chỉ gọi `SetAutoRunTargetNPCName(tên)`, hàm này không mở hội thoại. Nút "Lấy 1/2" lại lấy tọa độ nhân vật, và khi chưa chọn NPC thì lấy luôn tên nhân vật. Trong `LoiDuLieu.txt`, tài khoản ZzTiểuLinhzZ lưu NPC = "ZzTiểuLinhzZ (64,39)".
- **Hộp thông báo trên tài khoản thứ 2.** "Lấy 1/2" và cấu hình luôn áp vào nhân vật đang **chọn** trong danh sách, chứ không phải nhân vật đang chạy. Lúc 15:02 nhân vật đang chọn là ZzTiểuLinhzZ, và khi được bật nó chạy Trồng trọt với NPC sai. Tài khoản đang tạm dừng (bỏ tích) không chạy module nào.
- **Không thu hoạch.**
  - Core chia tọa độ bọc cho 1,6. Đo trên game, tọa độ thô +0x44/+0x4C đã đúng là tọa độ bản đồ: Người Rơm ở 148.4, 272.5 = (149, 272). Vì vậy không bọc nào nằm trong 3 ô quanh Người Rơm.
  - Đo bộ nhớ ruộng đang chạy: cây **chín** có mã kỹ năng 10 (script 711002), cây **đang lớn** có mã -1 (711001). Mỗi Người Rơm có 4 cây, cách NPC khoảng 1,7–1,9 ô.
- Còn sót mã gỡ lỗi: ghi `bin\kl3d_dump_QE_*.luac` (đường dẫn cứng), `DoConfirm()` mỗi 2,5 giây tại điểm khoáng, và gọi `QuestFrameOptionClicked(idx)` thiếu tham số (hàm của game bắt buộc 3 số).

### Đã sửa
- `src/KL3DAuto.Core/dllmain.cpp`:
  - Bỏ phép chia 1,6.
  - Thêm 3 hàm Lua chạy trên luồng game:
    - `KL3D_FindNpc(tên, x, y, bán_kính)` tìm `CObject_PlayerNPC` (vtable dò qua RTTI) theo tên và gần tọa độ nhất.
    - `KL3D_NpcByClientId(GetCurrentSelect())` trả về tên và tọa độ thật của NPC đang chọn.
    - `KL3D_TalkNpc(serverId)` gọi đúng hàm của game `FUN_0043e6c0`. Đây là hàm game tự dựng và gửi `CGCharDefaultEvent`, giống lúc người chơi bấm NPC. Hàm có 1 tham số, `ret 4`, không dùng ECX.
  - Trước khi dùng, Core so 55 byte đầu hàm, `ret 4` và chuỗi "CGCharDefaultEvent". Nếu sai thì tự tắt (`TAT: ...`).
  - Chỉ gọi khi nhân vật đứng trong vòng 3,5 ô của NPC. Mọi thao tác nằm trong `__try`.
- `lua/modules/mod_ky_nang_song.lua`:
  - Tự chạy tới tọa độ thật của Người Rơm rồi tự mở hội thoại, không cần bấm tay.
  - Nếu không thấy Người Rơm cạnh tọa độ đã lưu thì không làm gì và ghi log nhắc "Lấy" lại. Vì vậy nhân vật khác ruộng sẽ không mở hộp.
  - Gieo xong hoặc thu xong thì tự đóng hộp (`CloseMissionFrame`) trong 20 giây. Hội thoại không có dòng phù hợp cũng được đóng.
  - Đọc thẳng cây quanh Người Rơm (≤ 3 ô) mỗi 2 giây khi đứng gần ruộng (≤ 30 ô):
    - có cây chín thì thu ngay, không cần chờ đồng hồ;
    - cây đang lớn thì không trồng đè;
    - không còn cây thì trồng lại.
  - Thu hoạch thọc tối đa 4 bọc chín bằng hàm thu thập của game, rồi `PickAllItem`. Không thọc được mới thử dòng "thu hoạch" trong hội thoại.
  - Đã bỏ: dump `Quest_Env`, `DoConfirm` định kỳ, `QuestFrameOptionClicked` 1 tham số, `SetAutoRunTargetNPCName`.
- `MainForm.cs`: "Lấy 1/2" chỉ nhận khi đang chọn một NPC, lưu tên và tọa độ thật của NPC, và ghi tên nhân vật vào log.

### Cần thử
1. Mở game. Chọn đúng nhân vật trong danh sách Auto, bấm chọn Người Rơm trong game, rồi bấm "Lấy 1" (và "Lấy 2" nếu dùng 2 ruộng). Log phải hiện `[tên nhân vật] Trồng trọt NPC 1: Đạo Thảo Nhân (149, 272)`.
2. Chỉ tích nhân vật cần trồng và bật Trồng trọt. Auto phải tự chạy tới, tự mở hội thoại, chọn Sớm/Muộn và giống cây, rồi tự đóng hộp "bắt đầu trồng trọt".
3. Khi cây chín (khoảng 5 phút với Sớm), Auto phải tự thọc 4 cây rồi trồng lại. Nếu không thu được, gửi lại log: trạng thái `TT_THU_..._BOC_...` cho biết lý do. Ví dụ nhân vật chưa có kỹ năng mã 10 thì game báo "Yeu cau ky nang song".
4. Nếu log báo `TT_..._MO_CORE_CU`, nghĩa là game vẫn dùng Core.dll cũ. Tắt game rồi mở lại.

## 11. Thương nhân: mở NPC và mua hàng bằng hàm của game (04/12)

### Lỗi tìm thấy
- `OpenDialog` gọi `TalkToNpc` với tham số đoán (tên, `GetNearestNpc()`), thậm chí không có tham số.
- `QuestFrameOptionClicked(i)` chỉ truyền 1 tham số. Trong KL3DClient.exe, hàm này (0x4B5210) kiểm tra đủ 3 số và báo lỗi C++ nếu thiếu.
- Mua hàng bằng cách bấm nút giao diện 3 lần liên tiếp.

### Đọc từ KL3DClient.exe
- `City:DoCityShop(ô)` (0x50ADD0) nhận đúng 1 tham số số, ô đếm từ 1 (tối đa 40). Hàm chỉ gửi khi:
  - cửa hàng đã mở (+0xBFCC ≠ 0),
  - ô có hàng (+0xBCA8 + 0x14·ô > 0) và còn số lượng (+0xBCB8 ≠ 0),
  - không có lệnh mua đang chờ (+0xBFC8 ≠ 0xFF).
  Mỗi lần gửi là 1 yêu cầu mua. Số lượng do game tự đặt (1, hoặc 3 khi `bid` = 3).
- `City:GetCityShopInfo` hỗ trợ các khóa "bid", "total", "price", "tprice", "contribute".
- Bảng `City` không có hàm bán. Bán hàng vẫn dùng đường dùng vật phẩm trong túi của game (`ActivateBagItem`) khi cửa hàng đang mở, như cũ.

### Đã sửa
- `lua/kl3d_ui_helpers.lua` có thêm API NPC dùng chung (Trồng trọt và Thương nhân cùng dùng):
  - `KL3DUI.NpcFind(tên, x, y, r)` và `KL3DUI.NpcTalk(npc, nowMs, khóa)` gọi Core.dll (mục 10).
  - `KL3DUI.NpcOptions()` liệt kê các dòng hội thoại.
  - `KL3DUI.NpcClick(dòng, script, lựa chọn)` luôn truyền đủ 3 số.
  - `KL3DUI.NpcClose()`.
- `lua/modules/mod_thuong_nhan.lua`:
  - Tự tìm NPC cạnh (NpcX, NpcY) và mở hội thoại bằng hàm của game.
  - Chọn dòng theo script 805012 và lựa chọn: 2 nhận phiếu, 5 mở cửa hàng, 3 trả phiếu. **Không bao giờ** bấm lựa chọn 7 hoặc dòng có chữ "quá hạn".
  - Mua hàng thành thị bằng `City:DoCityShop(ô)`, mỗi 1,2 giây 1 lệnh để chờ server trả lời.
- `lua/modules/mod_ky_nang_song.lua`: Trồng trọt dùng chung API trên. Bỏ hàm dự phòng `QuestOption_Clicked` (tham số đoán).
- Hồi phục: giữ nguyên.

### Cần thử
- Bật Thương nhân ở thành mình, đứng xa NPC. Auto phải tự chạy tới NPC, tự mở hội thoại, nhận phiếu (lựa chọn 2), rồi mở cửa hàng (lựa chọn 5).
- Trong cửa hàng, Auto phải mua được hàng. Mỗi 1,2 giây có 1 lệnh mua.
- Khi đủ tiền, Auto phải trả phiếu (lựa chọn 3).
- Gửi log nếu hàng trong túi không bán được.

## 12. Sửa nút "Lấy 1/2" báo "chưa chọn Người Rơm" (04/12 07:51)

### Lỗi
Ảnh chụp của Sandy: khung mục tiêu đang là "Đạo Thảo Nhân" và hội thoại của NPC đang mở, nhưng "Lấy 1" vẫn báo chưa chọn. Đọc bộ nhớ game (PID 3048) cho thấy:
- `GetCurrentSelect()` (biến 0x68323C) bằng **0** dù đang chọn NPC. Đây không phải mục tiêu trên khung.
- Mục tiêu chính thật nằm ở `CObjectManager + 0xA8`. Ô vtable[21] của CObjectManager là `mov eax,[ecx+0xA8]; ret` (GetMainTarget). Con trỏ ở đó trỏ đúng Người Rơm (sid 136) cách nhân vật 0,5 ô.

### Đã sửa
- **Core.dll** có thêm `KL3D_MainTargetNpc()`. Hàm kiểm tra đúng byte của GetMainTarget rồi mới đọc +0xA8. Đối tượng phải còn trong danh sách và đúng là NPC thì mới trả về tên và tọa độ.
- **`ModKyNangSong.GetTargetNpcInfo`** dò lần lượt:
  1. mục tiêu chính;
  2. `GetCurrentSelect`;
  3. tên NPC của hội thoại đang mở hoặc tên mục tiêu, rồi tìm NPC trùng tên gần nhân vật nhất (≤ 12 ô);
  4. NPC gần nhất trong 3 ô.

  Kết quả luôn lưu tọa độ của chính NPC, và log ghi rõ nguồn dò được.
- Bước 3 và 4 chạy được ngay với Core.dll đang nằm trong game. Lua tự nạp lại khi file thay đổi, nên không cần tắt game. Bước 1 cần Core.dll mới, tức phải tắt game rồi chạy Build_Auto.bat.
- **MainForm.cs:** log ghi nguồn dò được. Nếu Core cũ thì nhắc tắt game và mở lại.

## 13. Game cập nhật làm Core tự tắt; hộp "Đóng" trống (04/12 08:00)

### Đo trực tiếp trên game đang chạy (PID 3048)
- `KL3DClient.exe` được bộ cập nhật ghi đè lúc **01:19 ngày 04/12**: cùng kích thước, nhưng sha256 mới là `7710bd5d…`, khác bản `e2697223…` đã phân tích.
  - Hàm gửi `CGCharDefaultEvent` dời từ 0x43E6C0 sang **0x43E4A0**.
  - Lớp đối tượng, vtable, các địa chỉ dữ liệu và ô `Tripper_Active` không đổi.
- Core.dll thấy byte không khớp nên tự tắt phần NPC (`TAT: ham CGCharDefaultEvent khong dung ban game`) và không gọi bừa, đúng như thiết kế. Hệ quả: `KL3D_FindNpc` trả rỗng, và bản Lua trước chỉ thử bộ nhớ nên "Lấy" báo không tìm thấy.
- Gọi thử trên game: `Target:GetDialogNpcName()` trả về "Đạo Thảo Nhân". `GetCurrentSelect()` trả về 0.
- **Hộp "Đóng" trống:**
  - `ShowSystemInfo` của Kiếm Long mở hộp thông báo (sự kiện giao diện 0x110), không phải dòng chữ hệ thống.
  - Mỗi lần nạp lại Lua, `kl3d_auto_main.lua` gọi `GAutoAdapter.Log("KL3DAuto Ready")`, và hàm này gọi `ShowSystemInfo`.

### Đã sửa
- **Core.dll:**
  - Không còn ghi cứng địa chỉ hàm. Core dò hàm gửi `CGCharDefaultEvent` theo mẫu byte, bỏ qua các ô địa chỉ.
  - Vtable gói lấy qua RTTI. Hàm phải có `push "CGCharDefaultEvent"` và `ret 4`, và phải ra đúng 1 hàm. Đã thử mẫu trên exe mới: ra đúng 0x43E4A0.
  - Nếu không tìm thấy, chỉ tắt phần mở hội thoại. Phần tìm NPC vẫn chạy.
  - Thêm kiểm tra ô `Tripper_Active` phải dựng gói `CGUseAbility` trước khi dùng.
- **Lua "Lấy":** khi Core không đọc được NPC, Auto lấy tên từ hội thoại đang mở. Tọa độ tạm là vị trí nhân vật đang đứng sát Người Rơm (nguồn `core_cu`). Đã chạy thử trên game: `Đạo Thảo Nhân|160|55|1|core_cu`.
- **Bỏ mọi hộp thông báo do Auto tạo ra:**
  - `GAutoAdapter.Log` và `KL3DUI.Notify` không gọi `ShowSystemInfo` nữa. Dòng log được xếp hàng, và GUI đọc qua `GAutoAdapter.PopLog()`.
  - Bridge không bật hộp thông báo khi nạp Lua lỗi.
  - Nút "Lấy tọa độ" chỉ ghi log.

## 14. Thu hoạch: chạm cây → "Nhặt hết" → trồng lại, dừng khi hết lệnh (04/12 08:45)

### Lỗi tìm thấy (đo trên game, PID 3996, Tô Châu 163,54)
- Auto gọi `PickAllItem()` toàn cục để nhặt, nhưng bản game này **không có** hàm đó (nil). Vì vậy Auto chạm cây xong, thanh "Gặt" chạy, bảng "Vật phẩm" (Đại Mễ) hiện ra rồi nằm đó, không nhặt.
  - Hàm thật của nút "Nhặt hết" là `PlayerPackage:PickAllItem()` (không tham số). Đã gọi thử trên game: bảng "Vật phẩm" đóng, Đại Mễ trong túi tăng từ 34 lên 37.
  - Lỗi này cũng làm hỏng nhặt đồ khi đánh quái (`KL3DUI.AutoLoot`), đã sửa luôn.
- Auto đóng hộp bằng `CloseMissionFrame()` toàn cục, cũng **không có** trong game. `DataPool:CloseMissionFrame` có, nhưng gọi thử không đóng hộp. Cách đóng đúng là hàm `Quest_Close` của game: `Quest_Env.this:Hide()`. Đã thử trên game: hộp "Các hạ bắt đầu trồng trọt" đóng.
- `GetNPCEventList_Num` vẫn trả số dòng cũ sau khi hộp đã đóng, nên Auto tưởng hộp còn mở. Giờ Auto xem khung có đang hiện không: `Quest_Env.this:IsVisible()`.
- Khi Người Rơm đang có cây, hộp chỉ có "Các hạ bắt đầu trồng trọt". Bản cũ coi đó là "vừa gieo" nên đếm sai số lần gieo (lên tới 9 dù chỉ có 1 vụ). Giờ Auto coi đó là "đang có cây, chờ chín", không đếm.
- Dòng dự phòng "thu hoạch trong hội thoại" khớp nhầm chữ "Trồng loại … thu hoạch sớm" (dòng gieo). Đã bỏ: thu hoạch trong game là chạm vào cây, không qua hội thoại (Sandy thử 30/11).

### Đo trên game: cây ở ruộng Tô Châu
- Mỗi lần gieo có **4 cây** (vật thể tài nguyên) quanh Người Rơm, cách 1,2–2,4 ô.
  - Đang lớn: mã kỹ năng -1, script 711001.
  - Chín: game thay bằng 4 vật thể mới, mã kỹ năng 10, script 711002.
- Cây đang lớn **không hiện ngay** sau khi gieo (08:25–08:28 chưa có, 08:32 đã có). Gieo 08:27:45, chín 08:35:20, tức khoảng **7,5 phút** (GAutoFree tính 305 giây cho vụ Sớm).
- Chạm cây chín → thanh "Gặt" (~6,5 s, trạng thái nhân vật 8) → bảng "Vật phẩm". Cây **chỉ biến mất sau khi nhặt hết**; chưa nhặt thì cây vẫn còn.
- Thời gian cây chín tự mất khi không thu: **chưa đo được** (lần này Auto thu ngay). Auto dùng mốc của GAutoFree (300 giây sau giờ chín), nhưng ưu tiên đọc bộ nhớ: thấy cây chín là thu ngay; cây đã thấy mà tự biến mất thì trồng bù.

### Luật mới và nguồn
| Luật | Nguồn |
|---|---|
| Kiểm ruộng mỗi 2–3 giây, giữ 1 vụ một lúc, xen kẽ NPC 1 / NPC 2 | GAutoFree `TrongTrot` (mỗi 3 s), `TrongTrotAction` |
| Chạy tới Người Rơm, chạm tối đa 4 cây chín trong vòng 3 ô | GAutoFree `ThuHoachAction` (≤ 1,5 ô tới NPC, bọc ≤ 3 ô, tối đa 4) |
| Mỗi cây: chạm → chờ thanh thu thập xong → "Nhặt hết" → chờ ~1 s | GAutoFree `ThuHoachAction` (Sleep 6500 → PickAllItems → Sleep 1000). Ở đây không chờ cứng 6,5 s mà đọc trạng thái nhân vật 8 trong bộ nhớ |
| Nhặt lại mỗi ~0,9 s tới khi bảng "Vật phẩm" đóng; 5 s vẫn mở thì báo "túi đầy?" | Đo trên game (bảng đóng sau khi nhặt < 1 s) |
| Chín sau 305 s (Sớm) / 4 205 s (Muộn); quá 300 s sau giờ chín thì coi như mất vụ | GAutoFree `CheckThuHoach` (chỉ dùng làm mốc quay lại ruộng) |
| Thấy cây chín trong bộ nhớ là thu ngay, không chờ đồng hồ | Đo trên game (mã kỹ năng 10 / script 711002) |
| Cây đã thấy mà tự biến mất, hoặc quá giờ chín 2 phút vẫn không có cây → trồng bù ngay | Yêu cầu Sandy 04/12; đo trên game (cây hiện trễ vài phút) |
| Gieo: menu 254 Sớm / 255 Muộn, rồi chọn giống theo tên hoặc SomIndex/MuonIndex | GAutoFree `TrongTrotAction`; bảng giống trong `TLBB.db` / `TrongTrot.json` |
| Sau khi gieo, đọc câu trả lời của game rồi đóng hộp | Đo trên game (hộp "Các hạ bắt đầu trồng trọt") |
| Mỗi lần gieo tốn ~5 hoạt lực; hoạt lực < 5 thì dừng | Ghi chép KLAuto `T6.F3` (đo 28/11). Nhân vật hiện có 390/390 |
| Dừng Trồng trọt khi game báo câu có "hết / không đủ / không thể / giới hạn / tối đa / ngày mai…", hoặc 3 lần gieo liên tiếp không ra cây | Yêu cầu Sandy 04/12. Câu "hết lệnh" thật của game **chưa thấy**, nên Auto ghi nguyên câu game trả lời vào log |
| Người Rơm không mở hội thoại sau 8 lần nói chuyện → chờ 30 s (sang NPC còn lại nếu có); 3 vòng liền như vậy → dừng | Đo trên game (xem dưới) |
| Cây chín chạm không được 2 vòng → bỏ ô đó (có thể là cây của người khác) | Đo trên game: ruộng Tô Châu dùng chung, bộ nhớ không ghi chủ cây |
| Nhặt lỗi (bảng "Vật phẩm" không mở hoặc không đóng, cây còn trên ruộng) → chờ cây tự mất, mất là trồng lại ngay và ghi log thời gian cây tồn tại; quá 6 phút cây vẫn còn → chạm + nhặt lại; đứng xa ruộng thì 6 phút quay lại một lần | Yêu cầu Sandy 04/12 08:21 ("lỗi không tự nhặt hết thì sau bao lâu cây biến mất thì tự trồng lại"); đo trên game: cây chỉ mất khi đã nhặt hoặc tự hết hạn |
| Xuống ngựa trước khi gieo / thu | GAutoFree (`CallXuongNgua`). **Chưa làm**: chưa tìm được hàm xuống ngựa an toàn |

- GAuto bản Full (`GAuto_Auto_Full\GAuto.exe`) bị mã hoá cả tên hàm lẫn chuỗi nên không đọc được thuật toán. GAutoFree là bản đọc được của cùng bộ công cụ.
- Tài liệu khác đã đọc: `E:\TLBB\KLAuto\docs\specs\T6.H-harvest.md`, `T6.F3-farm-plots.md`, `T6-life-farming-mining.md` (thu hoạch là chạm cây, 4 cây, nhặt bằng bảng "Vật phẩm", hoạt lực) và `E:\TLBB\iAuto.x64\BaoCao_PhanTich_iAuto.md` (không có phần trồng trọt).

### Còn mở: sau khi thu, Người Rơm không trả lời
- 08:38 Auto thu xong 4 cây, rồi gửi lệnh nói chuyện (hàm `CGCharDefaultEvent` của game) với **cả 2** Người Rơm (sid 116 và 115). Game gửi đi bình thường, nhưng server **không mở hội thoại**. Đã thử cả sau 2 phút không gửi gì: vẫn không mở.
- Cùng lúc đó, người chơi khác (KhocVoLe) vẫn gieo được ở Người Rơm 116. Vậy server chỉ không trả lời nhân vật này. Có thể đây chính là "hết lệnh", nhưng game không hiện câu nào trong hộp hội thoại.
- Auto xử lý: không mở được 8 lần thì chờ 30 giây; 3 vòng liền thì **dừng Trồng trọt** và ghi log "Nguoi Rom khong tra loi 3 vong lien (het lenh?)". Bấm Reset Trồng trọt để chạy lại.
- Cần Sandy: tự bấm chuột vào Người Rơm xem game báo gì (hộp hội thoại hoặc tab **Hệ thống** ở khung chat). Có câu đó thì Auto nhận đúng câu đó, dừng ngay, không phải chờ 3 phút.
- Ruộng Tô Châu dùng chung: bộ nhớ của cây không có trường chủ sở hữu (đã so mọi ô 4 byte của cây với nhân vật mình và 2 người chơi khác). Auto chỉ theo dõi ô mình vừa gieo. Nếu cây chín ở đó chạm không được thì bỏ.

### File đã sửa
- `lua/kl3d_ui_helpers.lua` (bản `TN-11`):
  - `KL3DUI.PickAll()` gọi `PlayerPackage:PickAllItem()`.
  - `KL3DUI.LootOpen()` đọc bảng "Vật phẩm" (`LootPacket_Env`).
  - `KL3DUI.NpcClose()` gọi `Quest_Env.this:Hide()`.
  - `KL3DUI.NpcDialogOpen()` đọc khung hội thoại có đang hiện không.
  - `AutoLoot` (nhặt đồ khi đánh quái) dùng `KL3DUI.PickAll()`.
- `lua/modules/mod_ky_nang_song.lua`:
  - `StepGather` có thêm bước nhặt sau thanh thu thập. Khai khoáng và Hái dược cũng được nhặt đúng.
  - Viết lại `StepTrongTrot` theo bảng luật trên.
  - Log mới: "chin n cay (sau x giay)", "thu hoach NPC i xong: n cay, nhat m boc", "khong con cay … => trong bu ngay", "DUNG - …".
  - Nút Reset Trồng trọt xoá cả trạng thái "đã dừng".

## 15. Auto tự mở Người Rơm đúng cách, tự chọn Người Rơm gần nhất (04/12 09:15)

### Lỗi tìm thấy
- Sandy bấm tay vào Người Rơm thì hội thoại mở, còn Auto gọi thì không. Nguyên nhân: Auto gửi nhầm loại mã NPC.
- Game có 2 bảng đối tượng:
  - `+0x58` theo **mã phía client** (ví dụ 115, 116; cũng là mã `Player:GetNearestNpc()` trả về);
  - `+0x60` theo **mã server** (ví dụ 82, 83).

  Mục 10 ghi ngược hai bảng này.
- Khi người chơi bấm NPC, game tự chọn NPC làm mục tiêu, chạy tới gần, rồi gửi `CGCharDefaultEvent` với **mã server** (đọc mã ở 0x43ED36 / 0x411A50). Core gửi mã phía client nên server không hiểu và không trả lời.
- Các lần "gieo được" trước đây thật ra là hộp do Sandy tự bấm mở, Auto chỉ bấm dòng bên trong.
- `Player:TalkToNpc(mã client)` (0x4F3040 → 0x40E970) là đúng đường cú bấm chuột:
  - chọn mục tiêu (`CGameInterface` ô 14);
  - bật bộ tự chạy tới NPC;
  - gửi lệnh mở hội thoại với mã server.

  Đã thử trên game với Người Rơm 116: hộp mở ngay, có 2 dòng 714093/254 và 255. Đóng rồi gọi lại vẫn mở.
- Không dùng `SetMainTargetFromList(mã, ...)`. Hàm này nhận mã server, và nếu sai thì game báo "Không thể khóa mục tiêu này".
- `AutoRunToTarget` / `SetAutoRunTargetNPCName` chỉ chạy tới nơi, không mở hội thoại.

### Đã sửa (chỉ Lua)
- `KL3DUI.NpcTalk` gọi `Player:TalkToNpc(mã client)` thay cho `KL3D_TalkNpc`. Trồng trọt và Thương nhân đều dùng hàm này.
- Không cần bấm "Lấy 1 / Lấy 2" nữa:
  - Chưa cài NPC thì Auto tự tìm Người Rơm gần nhân vật nhất (trong 40 ô, đọc bộ nhớ), tự chạy tới, mở hội thoại, gieo.
  - Thu xong thì gieo lại đúng ô đó.
  - Ô tự chọn mà đang có cây của người khác (hộp chỉ có "Các hạ bắt đầu trồng trọt") thì Auto đánh dấu bận 5 phút và chọn ô khác.
- Nhặt lỗi (yêu cầu Sandy 08:42): xem bảng ở mục 14 (chờ cây tự mất rồi trồng lại, ghi thời gian cây tồn tại).
- `KL3D_TalkNpc` trong Core.dll để nguyên nhưng không còn dùng. Lần build sau nên sửa cho gửi mã server, hoặc bỏ.
- Ruộng dùng chung (thấy trên game 04/12: người chơi khác gieo liên tục ở cùng Người Rơm): trước đây cứ thấy cây "đang lớn" là Auto chờ thêm 30 giây, nên chờ mãi theo cây của người khác. Nay nếu đã quá (thời gian lớn + 5 phút thu + 2 phút) kể từ lúc gieo mà chỉ còn cây đang lớn thì coi như cây của mình đã mất và gieo lại.

## 16. Trồng bù khi Người Rơm còn "giữ ô", và hiện cấp cây (04/12)

### Thấy trên game
- Ảnh Sandy 08:24: cây đã tự mất, nhưng nói chuyện với Người Rơm vẫn chỉ ra "Các hạ bắt đầu trồng trọt" (không có dòng gieo). Ô vẫn bị giữ một lúc sau khi cây mất. Nếu Auto đứng chờ ở đó thì mất lượt trồng.
- Ruộng Tô Châu dùng chung. Cây của người khác (đang lớn / đã chín) nằm sát cùng Người Rơm, và bộ nhớ game không ghi ai là chủ cây.
- Đã chạy trọn 1 vụ (09:15–09:20): chín 4 cây sau 301 giây, chạm 4 cây, nhặt 4 bọc, gieo lại ngay (lần 16). Hộp hội thoại do Auto tự mở.

### Tham khảo thuật toán các tool khác
| Tool | Cách làm | Dùng lại ở đây |
|---|---|---|
| GAutoFree `TrongTrot` / `TrongTrotAction` / `CheckThuHoach` / `ThuHoachAction` | Kiểm mỗi 3 giây. Giữ 1 vụ. **Xen kẽ NPC 1 ↔ NPC 2**: thu xong NPC 1 thì gieo NPC 2 và ngược lại. Quá giờ chín + 300 giây thì bỏ vụ. Thu: tới ≤ 1,5 ô, chạm ≤ 4 bọc trong 3 ô, chờ 6,5 s, Nhặt hết, chờ 1 s. Không có xử lý "ô bận" hay "hết lệnh" | Xen kẽ NPC sau mỗi vụ; ô bận thì sang NPC khác |
| iAuto (`Lauto\LAuto\src\iAuto\Class106.method_104`) | Mỗi 2 giây: có vật thể tài nguyên trong 4,5 ô thì chạm. Không thì nói chuyện với **Người Rơm gần nhất** và chọn cây. Không giữ NPC cố định | Tự tìm Người Rơm trống gần nhất (mục 15) |
| KLAuto `T6.F4` | Ô không mở được dòng gieo trong 8 giây thì coi là bận, bỏ qua 5 phút, thử ô khác. Không tăng bộ đếm lỗi | Bận thì bỏ qua 5 phút, không tính là lỗi |
| GAuto Full | Mã bị làm rối, không đọc được. Bảng `TrongTrot(Name, Cap, Som, Muon)` trong `TLBB.db` | Cấp cây cho ô "Cây" |

### Đã sửa
- `mod_ky_nang_song.lua`:
  - Người Rơm trả lời "Các hạ bắt đầu trồng trọt" (bận) khi Auto muốn gieo: đánh dấu bận 5 phút và đóng hộp. Sau đó:
    - nếu NPC 2 được cài, sang NPC 2;
    - nếu không, tự chọn Người Rơm trống gần nhất làm NPC 2 tạm và gieo bù ngay. Nhật ký: "NPC 1 dang ban (chua tra o), gieo bu o Nguoi Rom trong gan nhat (x, y)".
  - Không còn đứng chờ ở ô bận.
  - Xong một vụ (thu xong / cây mất / quá giờ) thì lượt sau gieo ở NPC còn lại nếu NPC đó trống, như GAutoFree.
  - Reset Trồng trọt xoá NPC tạm và danh sách ô bận.
- `MainForm.cs`: ô "Cây" hiện "Tên (Cấp N)". Cấp lấy từ bảng `TrongTrot` của GAuto/GAutoFree (`TLBB.db`, giống `lua/gauto_specs_data.lua`).
  - Cấu hình vẫn lưu tên cây (`#Gạo`), nên `KL3DAuto.ini` cũ vẫn nạp đúng. Lua nhận tên cây như trước.
  - Đối chiếu trên game: hội thoại gieo của nhân vật hiện ra Tiểu Mạch (Lúa mì, cấp 1), Đại Mễ (Gạo, cấp 2), Trữ Ma (cấp 1), khớp bảng.
  - Các cấp khác chưa kiểm trên game. Chưa đọc được cấp kỹ năng Trồng trọt của nhân vật bằng Lua: `Player:GetAbilityInfo` không trả kết quả.
- Phải tắt Auto rồi mở lại mới thấy ô "Cây" mới. File GUI cũ đang chạy đã được đổi tên thành `bin\KL3DAuto.Gui.old.exe`, xoá được sau khi tắt.

## 17. Đào khoáng / hái dược: hoàn thiện theo hướng đã duyệt (04/12, Sandy duyệt 13:43)

Phân tích và lý do chọn hướng: `PHAN_TICH_DAO_KHOANG.md`. Chỉ sửa Lua (`lua/modules/mod_ky_nang_song.lua`), không build lại Core.

| Việc | Cách làm | Nguồn |
|---|---|---|
| Chỉ tài khoản đã học mới đào | Đọc `EnumAction(i, "life")`: `GetDefineID()` 7 là Khai khoáng, 8 là Hái dược (đo trên game: ZzHàNhizZ có 7). Chưa học thì bỏ loại đó và ghi log 5 phút một lần. | Sandy 13:43 |
| Xuống ngựa trước khi chạm | Gỡ buff có tên biểu tượng chứa "ride" / "thaiicons" / "horse" / "mount" bằng `Player:DispelBuffByIndex`. Gỡ xong chờ một nhịp rồi mới chạm. | GAutoFree `CallXuongNgua`, cách làm Lua của iAuto (`method_366`) |
| Túi đầy | `KL3DUI.BagUsage()` đầy, hoặc Nhặt hết lỗi 2 lần liền ⇒ dừng đào, ghi "TUI DAY", T.Thái hiện `KNS_TUI_DAY`. Dọn túi thì tự đào tiếp. | Sandy 13:43 |
| Tinh lực / hoạt lực | Mỗi lần thu, đo ENERGY / VIGOR trước và sau để biết mỗi lần tốn bao nhiêu. Còn ít hơn mức đó thì chờ (log mỗi phút, T.Thái `KNS_CHO_TINH_LUC`), hồi đủ thì đào tiếp. | Sandy 13:43 |
| Bọc chạm không được (quá cấp, người khác đang thu, đang cưỡi ngựa) | Chạm 3 lần không lên thanh thu ⇒ bỏ bọc 10 phút. Thêm: ưu tiên bọc **chưa thử** (bọc đã thử bị cộng 30 ô khi so khoảng cách). 4 bọc liền không thu được ⇒ ghi log kèm mã kỹ năng / loại của bọc. | GAutoFree `PickedBocList` + `KDCD`; iAuto `list_32`, `List_9` |
| Nhiều tài khoản cùng bãi | Mỗi tài khoản ghi bọc đang nhắm vào `%TEMP%\KL3DAuto_BocDangLay.txt` (hạn 25 giây). Tài khoản khác bỏ qua bọc đó. | Sandy 13:43 |
| Tự học điểm mỏ | Thấy bọc khoáng/dược hợp lệ thì ghi điểm (gộp điểm cách nhau < 10 ô, tối đa 40 điểm mỗi map) vào `%TEMP%\KL3DAuto_DiemKhoang.txt`. Đi tuần = điểm GAuto + điểm đã học. Map chưa có điểm nào thì đứng quét bọc tại chỗ. | Đề xuất trong phân tích |

Giữ nguyên: chọn bọc gần nhất trong 50 ô, khoáng loại 1–15 / dược 101–126 (hoặc mã kỹ năng 7/8), lọc dược, chạm bằng `Tripper_Active` của game, chờ trạng thái 8, Nhặt hết tới khi bảng "Vật phẩm" đóng, đi tuần bắt đầu ngẫu nhiên.

### Lỗi gặp khi làm (ghi lại để tránh)
- Lua của Kiếm Long **không nhận biến tên `L` đứng trước `[`**: `L[1] = 2` báo lỗi cú pháp, đổi tên khác (`LP`) thì chạy. Có lẽ game sửa bộ đọc mã cho chữ `L[...]`.
- Đường gửi Lua của Auto biến chuỗi có hai dấu gạch chéo ngược thành một. Chuỗi chỉ gồm gạch chéo ngược sẽ hỏng cả tệp. Trong mã dùng `string.char(92)` thay cho chuỗi gạch chéo ngược.
- Hai lỗi trên làm bản đầu không nạp được (Auto giữ bản cũ). Đã sửa. Mình đã kiểm biên dịch bằng `loadstring` ngay trong game và nạp thử: `KD-1 dao khoang (04/12)`.

### Cần thử ở bãi mỏ
1. Đứng cạnh vài mỏ / cây dược, bấm "Dò bọc quanh đây", gửi log: xem mã kỹ năng (7/8?) và ô d nào là loại.
2. Tích "Khoáng + Dược" (hoặc chỉ "Khai khoáng"), để Auto chạm 1 mỏ: xem log, T.Thái, đồ vào túi.
3. Đang cưỡi ngựa thì để Auto đào: xem có dòng "xuong ngua" không.
4. Đào vài lần: log sẽ cho biết mỗi lần tốn bao nhiêu tinh lực khi hết.

## 18. Tách cấu hình từng tài khoản (04/12, Sandy duyệt 14:11)

Lỗi: đăng nhập 2 tài khoản, chỉnh ở tài khoản 2 (ví dụ đặt tọa độ NPC Trồng trọt) thì tài khoản 1 cũng đổi. Nguyên nhân và cách các Auto khác làm: xem `PHAN_TICH_TACH_TAI_KHOAN.md`. Chỉ sửa GUI (`src/KL3DAuto.Gui/MainForm.cs`), không đụng Lua.

| Việc | Cách làm | Theo |
|---|---|---|
| Đổi ô nào ghi ô đó | Mỗi ô (tích, số, chọn, chữ) có sự kiện riêng: người dùng đổi thì chỉ ghi ô đó vào **(các) dòng đang chọn**. Bỏ việc chép cả màn hình vào tài khoản mỗi nhịp. | GAutoFree `CurrentAuto.Settings` |
| Vòng chạy | Mỗi tài khoản chỉ đọc hồ sơ của chính nó (`acc.Settings`), không đọc màn hình. Pet (Xuất / Cộng sinh / Huyết tế) cũng đọc theo hồ sơ, nên tài khoản không đang xem vẫn xuất pet đúng. | |
| Nhân vật mới | Nhận cấu hình **mặc định**, không chép từ màn hình. Nút **"Chép cấu hình từ…"** (cạnh nhãn "Đang chỉnh") cho chép từ nhân vật đang mở, hồ sơ đã lưu, hoặc đặt lại mặc định; có hỏi xác nhận. | Sandy câu 1 |
| Đổi dòng | Màn hình về mặc định trước, rồi mới hiện hồ sơ của nhân vật đó. Ô thiếu trong hồ sơ hiện mặc định, không giữ giá trị của nhân vật trước. | |
| Rõ đang chỉnh ai | Nhãn **"Đang chỉnh: <tên>"** dưới danh sách nhân vật. Luôn có ít nhất 1 dòng được chọn. Nhân vật đang chỉnh thoát game thì tự chuyển sang dòng đầu. | |
| Tích ô vuông | Tích/bỏ tích ở dòng nào thì **chọn luôn dòng đó** để chỉnh (nếu dòng đó chưa nằm trong vùng chọn). | Sandy câu 2 |
| Chọn nhiều dòng | Giữ **Ctrl** bấm nhiều dòng: nhãn chuyển màu cam "Đang chỉnh N NV: A, B". Mọi ô đổi và các nút (1:1, Gom, Key, Tên, Mời đội, Triệu tập, bật/tắt nhanh Nhặt/Pet/Theo/Skills, Reset Trồng trọt, Reset điểm, ĐI/Dừng/VỀ/Xóa Thương nhân, Lên bãi) áp cho tất cả dòng chọn. Log ghi tên các nhân vật bị áp. Màn hình hiện hồ sơ của dòng bấm cuối. | Sandy câu 3, GAutoFree |
| Lấy tọa độ / Lấy NPC 1/2 | Đọc từ game của dòng đang chỉnh và **chỉ ghi vào chính nhân vật đó**, kể cả khi đang chọn nhiều dòng. | Ca Sandy báo |
| Lên bãi | Mỗi nhân vật chạy tới bãi trong hồ sơ riêng của nó. | |
| Mục menu | Sử dụng skill F1, Làm nhẹ, Tự đồng ý chuyển cảnh, Hiện log: **dùng chung** cả Auto. Tốc độ, Bảng mã, Thư mục game cũng dùng chung. | Sandy câu 4 |
| Lưu `.ini` | Khóa theo **tên ô** (`ui.cboxTrongTrot`, `ui.numTTNpc1X`…), mỗi nhân vật một khu `[Char:<tên>]`, khu chung chỉ giữ ô dùng chung (`ini.version=2`). Tự lưu khoảng 30 giây một lần khi có thay đổi, và khi nhân vật thoát game. | |
| Chuyển `.ini` cũ | Lần đầu mở bản mới: sao lưu `KL3DAuto.ini.bak`, đổi khóa kiểu cũ (đường dẫn số) sang tên ô cho từng hồ sơ nhân vật (cả kiểu bố cục khi khung K.N.Sống đang mở). Khu chung cũ (cấu hình của tài khoản xem cuối) bỏ, chỉ giữ ô dùng chung. | |

Đã thử bằng chương trình thử riêng (dựng form thật, nạp `.ini` cũ của Sandy, giả 2 tài khoản A, B):
- `.ini` cũ chuyển đúng: 2 hồ sơ, giữ map 279, tọa độ bãi 264/405, HP 20, MP 5, thành Thương nhân 295/279…
- Chọn B: nhãn "Đang chỉnh: AccMoi", màn hình về mặc định của B. Đặt NPC 1 = 321 và tích Trồng trọt ở B: chỉ B đổi, A giữ 0.
- Tích ô vuông của A: chọn luôn A, màn hình hiện A.
- Chọn cả A và B, tích Khai khoáng: cả hai đổi.
- Cấu hình chạy: A NPC1X = 0, B = 321.

Lưu ý:
- Hai hồ sơ cũ (ZzHàNhizZ, ZzTiểuLinhzZ) **giống hệt nhau** vì đã bị lây từ trước (lỗi R1). Sau khi mở bản mới, xem lại từng nhân vật một lần.
- Ô Nhóm số và ô "Tự theo" trong bảng [+] không lưu riêng: "Tự theo" chỉ là lối tắt của ô Theo sau.
- Phải tắt Auto rồi mở lại. Auto đang chạy là `bin\KL3DAuto.Gui.old.exe` (bản cũ); `bin\KL3DAuto.Gui.exe` là bản mới.

## 19. Đào khoáng đi ngựa, bỏ khựa khi tới điểm, Thương nhân, Mở thêm game (05/12)

### 19.1 Lên ngựa khi điểm kế tiếp ở xa
- Thú cưỡi là kỹ năng "Triệu Hồi Thú Cưỡi" (DefineID 21; GAutoFree cũng dùng action 21). Auto bấm nút của kỹ năng này trên thanh kỹ năng chung (`CommonSkill_Env`, gọi `DoAction()` của chính game), không gửi gói tin.
  - Đã thử trên ZzHàNhizZ: lên ngựa mất ~2,5 s, tốc chạy 4 -> 6,8. Xuống ngựa tức thì.
  - Nếu ra lệnh chạy trong lúc đang gọi ngựa thì game huỷ việc gọi ngựa, nên Auto đứng chờ gọi xong rồi mới chạy.
- Hàm mới:
  - `KL3DUI.IsMounted / MountButton / ToggleMount` trong `kl3d_ui_helpers.lua`.
  - `GAutoAdapter.Ride(want)` trong `gauto_adapter.lua`. Gọi hỏng 2 lần thì nghỉ 2 phút rồi đi bộ.
- Đào khoáng / hái dược (`KD-2`):
  - Bọc hoặc điểm tuần tra **xa hơn N ô** thì lên ngựa rồi chạy; gần hơn thì đi bộ.
  - Tới cạnh bọc thì tự xuống ngựa rồi bọc.
- Thương nhân (`TN-12`): đoạn đường khác bản đồ hoặc xa hơn N ô cũng lên ngựa. Đang cầm phiếu mà game không cho gọi ngựa thì đi bộ đến hết chuyến.
- GUI, tab Kỹ năng sống, nhóm Khai khoáng:
  - Có thêm ô **"Ngựa khi xa > [25]"**, lưu riêng cho từng nhân vật.
  - Bỏ tích thì luôn đi bộ.

### 19.2 Vì sao tới điểm thì khựa lại lâu (đã sửa)
Đối chiếu với GAutoFree (`DiTimBauVat`) và iAuto:

| Nguyên nhân | Trước | Sau (giống GAutoFree) |
|---|---|---|
| Đứng chờ ở mỗi điểm tuần tra | `DwellMs` = 8000 (8 s) | 1,5 s |
| Ngưỡng "đã tới" | 2 ô. Game hay dừng cách 2–3 ô, nên Auto chờ hết 4,5 s mới coi là kẹt | 5 ô với điểm tuần tra |
| Tới bọc | Phải đứng sát (≤3 ô) mới bọc | Trong 6 ô là bọc luôn, game tự đi nốt. Bọc lại lần 2 thì vào 2,5 ô |
| Nhịp bọc | 1,5 s/lần | 0,6 s/lần |
| Nhịp module của GUI | 5 tick (~0,9 s) | 3 tick (~0,5 s) |

Trồng trọt vẫn giữ cách cũ (đứng sát ô mới làm).

### 19.3 Thương nhân
- **Đi bản đồ Bang (279/295) qua NPC cổng:**
  - Lỗi cũ: Auto bấm lựa chọn khi hộp thoại chưa mở, và truyền thiếu tham số, nên không bao giờ qua cổng.
  - Cách mới: mở hội thoại NPC, chờ 0,8 s, bấm đúng dòng (đủ 3 tham số của game), rồi xác nhận.
- **Đọc tiền ngân phiếu:**
  - Bỏ mã màu `#{..}`, `#c......` và `#a`.
  - Gộp số có dấu chấm hoặc phẩy ngăn cách nghìn.
  - Ghi một dòng log "Thuong nhan: mo ta ngan phieu = ..." để soát nếu đọc sai.
- **Mua và bán:**
  - Mua vẫn dùng `City:DoCityShop(slot)` của game.
  - Không tìm thấy hàm Lua nào để bán. Đã dò `City`, `CityShop_Env` và `PlayerPackage`.
    - GAutoFree bán bằng gói tin tự tạo. Cách đó trái quy tắc, nên không làm.
    - Bán vẫn qua đường chuột phải vật phẩm trong túi (khi cửa hàng đang mở). Cách này **chưa xác minh được**, cần Sandy chạy thử một chuyến.
- Lựa chọn NPC vẫn như cũ: 2 nhận phiếu, 5 mở cửa hàng, 3 trả phiếu. Không dùng 7.

### 19.4 "Mở thêm game" sau khi game cập nhật
- **Nguyên nhân:**
  - Ô thư mục vẫn là `D:\AI\KiemLong3DFULL` (đường dẫn cũ). Game mới nằm ở `C:\Users\linhSandy\Downloads\KiemLong3DFULL`.
  - Auto chạy exe không kèm tham số `-fl` và không đặt thư mục làm việc.
  - Không thấy file thì Auto im lặng, không báo gì.
- **Sửa:**
  - Có game đang chạy: Auto đọc đúng đường dẫn exe và tham số của nó qua WMI, tự sửa ô thư mục, rồi mở thêm cửa sổ y hệt (cùng `-fl`, WorkingDirectory = `BinRelease`).
  - Không có game nào chạy: tìm `KL3DClient.exe` trong `<thư mục>\BinRelease\` hoặc ngay trong thư mục.
  - Không thấy thì hiện thông báo.
- `Build_Auto.bat` thêm `/r:System.Management.dll`.

### Cần thử
1. Tắt Auto, mở lại `bin\KL3DAuto.Gui.exe`. Bản tách tài khoản trước đã đổi tên thành `KL3DAuto.Gui.tach.exe`. Không cần tắt game: Core không đổi, Lua đã nạp sẵn (`KD-2`, `TN-12`).
2. Khai khoáng:
   - Bọc xa thì nhân vật lên ngựa, bọc gần thì đi bộ.
   - Tới điểm tuần tra không còn đứng ~8 s.
3. Thương nhân: chạy một chuyến. Xem log dòng mô tả ngân phiếu, xem có bán được không, và xem có qua cổng Bang không.
4. Tiện ích, Mở thêm game: một cửa sổ mới mở được, và ô thư mục tự đổi sang thư mục game hiện tại.

## 20. Thương nhân bán bằng gói tin, bỏ ngựa; tự chọn thư mục game (05/12, Sandy chọn 01:11)

### 20.1 Bán bằng gói tin (Sandy chấp nhận rủi ro tài khoản)
- Hàm bán của game là `Booth_SellItem` (KL3DClient 0x4ABC30, bản 05/12). Hàm này dựng gói `CGShopSell` (mã 0x230, 6 byte) với 3 trường: ô túi (byte), ID NPC cửa hàng (uint), số hiệu cửa hàng (byte).
  - Trước khi gửi, game tự chặn nhiều trường hợp ở máy khách: "shop currency can not sell" (loại tiền 3/5/6/7), "rule sale failed", "shop cannot buy". Hàng thương nhân bị chặn ở đây, nên chuột phải không bán được.
  - GAutoFree bán bằng gói tự tạo (`WM_TNSELLITEM`).
- Core mới: hàm Lua `KL3D_ShopSell(ô_túi)`.
  - Gói được dựng **bằng chính đối tượng gói của game**: vtable `CGShopSell` lấy qua RTTI, hàm dựng và hàm hủy của game, cùng nội dung gói như `Booth_SellItem`.
  - Gói được gửi qua `CNetManager::SendPacket` của game, trên luồng game. Không ghi byte thô ra socket.
  - Mọi địa chỉ đều dò từ thân `Booth_SellItem` theo mẫu 247 byte (bỏ qua ô địa chỉ). Khi dò, Core kiểm tra:
    - khớp đúng 1 chỗ;
    - vtable khớp;
    - chuỗi log "Booth_SellItem send" khớp;
    - `GetPacketSize` = 6;
    - hàm `Write` đúng thứ tự trường.
  - Sai bất kỳ điểm nào thì Core trả `OFF` kèm lý do, và Thương nhân tự chuyển sang bán bằng chuột phải (có log).
  - Đã kiểm tra mẫu trên exe hiện tại: khớp 1 chỗ (0x4ABE3D). Các địa chỉ dò ra (data pool 0x682050, NetManager 0x696B20, SendPacket 0x553500) trùng với mã game.
  - Chỉ gửi khi cửa hàng đang mở (data pool báo có NPC cửa hàng). Không có thì trả `NO_SHOP`.
- `mod_thuong_nhan.lua` lên `TN-13`: `SellOne()` gọi `KL3D_ShopSell`. Khi `OFF`, hoặc khi Core cũ chưa có hàm, thì bán bằng chuột phải như cũ.
- GUI, nhóm "Chạy Thương Nhân": có thêm ô **"Bán bằng gói tin"**.
  - Mặc định bật, lưu riêng từng nhân vật. Tooltip có ghi rủi ro.
  - Bỏ tích thì bán bằng chuột phải.

### 20.2 Thương nhân không lên ngựa
- Bỏ toàn bộ phần gọi ngựa trong `mod_thuong_nhan.lua` (bỏ `RideLong` và `noRide`). GUI không gửi `UseMount`/`MountDist` cho Thương nhân nữa.
- Khai khoáng vẫn giữ quy tắc ngựa ở mục 19.

### 20.3 Thư mục game do người dùng chọn
- Ô "Thư mục Kiếm Long" ở tab Tiện ích có thêm nút **...** để chọn thư mục. Có thể gõ tay; menu "Chọn lại đường dẫn" vẫn dùng được. Giá trị mặc định không còn là `D:\AI\...`.
- Mở thêm game:
  - Dùng **đúng thư mục trong ô**, tìm `BinRelease\KL3DClient.exe` hoặc `KL3DClient.exe`.
  - Ô trống thì điền theo game đang chạy.
  - Ô sai thì báo và gợi ý thư mục game đang chạy. **Không tự ghi đè.**
- Tham số `-fl` lấy theo game đang chạy (nếu cùng exe), không thì dùng `-fl`. WorkingDirectory = thư mục exe.

### Cần thử
1. **Tắt cả 2 game**, rồi tắt và mở lại Auto. `bin\KL3DAuto.Core.dll` đã là bản mới; bản cũ đổi tên thành `KL3DAuto.Core.prev.dll`, xóa được khi game đã tắt. Mở game lại, chờ Auto gắn vào.
2. Thương nhân:
   - Nhân vật chạy bộ suốt chuyến.
   - Ở cửa hàng, log có dòng "Thương nhân: bán bằng gói tin (OK|...)" và hàng biến khỏi túi, tiền phiếu tăng.
   - Nếu log báo "Core không dùng được bán gói tin (...)" thì gửi lại dòng đó.
3. Tab Tiện ích: chọn thư mục bằng nút ..., rồi bấm Mở thêm game. Ô thư mục không bị tự đổi.

## 21. Q Bang hội 8 chữ (DEMO theo iAuto) + phím ẩn/hiện game (05/12, Sandy trả lời 13 câu lúc 02:15)

Phân tích chi tiết: `PHAN_TICH_Q_BANG_HOI.md`. Mục nào Sandy trả lời "tham khảo iAuto" đều là **demo**: GUI ghi "(demo)", sau này chỉnh lại khi dò được dữ liệu Kiếm Long.

### 21.1 Module `lua/modules/mod_q_bang.lua` (QB-1)
- Làm cả 8 chữ, thứ tự tự do: chữ đang giữ Q làm trước, rồi lần lượt các chữ đã tích còn lượt.
  - Nha: Xây Dựng, Nghiên Cứu
  - Trường: Khuếch Trương
  - Thương: Thương Nghiệp
  - Công: Công Trình
  - Thư: Kỹ Thuật
  - Lật: Phát Triển
  - Binh: Quốc Phòng (theo mã 600031/32/33/34/44)
- Đọc sổ nhiệm vụ: `DataPool:GetPlayerMission_Memo/Display/Variable`, khớp chữ theo tên hoặc `MS_CL_xx`. Đã thử trên ZzHàNhizZ: nhận ra Q Xây Dựng 600038, đích 120,71 scene 33.
- Vào thành bang (demo):
  - Qua NPC bang ở Lạc Dương, Tô Châu và Đại Lý (toạ độ iAuto, thử toạ độ chính rồi toạ độ phụ).
  - Bấm dòng "Vào thành" / `BHCS_090219_07`.
  - Scene thành bang tự ghi nhớ sau khi vào. Ô "Scene thành bang" cho điền tay.
- Nhận / trả ở NPC từng chữ (demo): theo chu trình iAuto.
  - Bấm dòng chữ, rồi dòng loại 1.
  - `QuestFrameMissionContinue` / `QuestFrameMissionComplete`.
  - Nhận lại Q, rồi `QuestFrameAcceptClicked`.
  - Quốc Phòng làm theo nhánh riêng: dòng loại 2/3.
- Q đang làm: tách dạng theo chữ đầu câu, như iAuto.
  - Lấy / Đem / Đến / Mật thư…: nói chuyện với NPC `#R..#W` tại `INFOAIM`.
  - Từ… / Tiêu diệt tất cả: đánh tại điểm.
  - Có `INFOAIM` mà không có NPC: đánh quanh điểm.
  - Thương hội: Thông báo / Sổ Sách / Mộc Dịch.
  - Quốc Phòng 600031: dùng Tuần La Lệnh, đọc `[x,y]`.
  - Hộ tống: demo.
- Đánh quái dùng auto-train của game (`KL3DUI.FightStep`, bán kính 15 quanh điểm), theo cấu hình đánh hiện tại của nhân vật.
- Tự dừng và **tự bỏ tích Q bang** khi:
  - chết;
  - hết lượt (mỗi chữ thử nhận 2 lần không được thì coi là hết);
  - 15 phút cùng một Q;
  - gặp việc chưa làm được.
- **Chưa làm (TODO, Sandy 05/12):** mua đồ ở **Hà Sinh Tài** (Lạc Dương 95,152). Gặp Q loại này thì dừng, báo tên món (`QB_DUNG_CAN_MUA_HA_SINH_TAI(...)`). Trong code có `C.MuaHaSinhTai = false`.
- Demo, làm tay:
  - "Tìm…" / "Đáp đúng": mở Thương hội (65,40 scene 224, dòng 181000/4) rồi dừng, chưa tự mua.
  - "Chỉ điểm đệ tử": dừng.
- Hủy Q Binh 600032 (iAuto Boolean_81): tuỳ chọn, mặc định tắt.
- Đường Core / Lua theo nguyên tắc dự án:
  - Tìm NPC dùng Core `KL3D_FindNpc`.
  - Phần mở hội thoại, bấm dòng, nhận/trả, đọc sổ nhiệm vụ còn là **Lua của game**, vì hiện chưa có hàm C++ dò được tương ứng. `KL3D_TalkNpc` gửi mã client nhưng server không trả lời.
  - Khi đúng được cách làm trên Kiếm Long, sẽ dò gói `CGEventRequest` / `CGMission*` cho Core giống `KL3D_ShopSell`.
- `kl3d_auto_main.lua`: thứ tự ưu tiên module mới là **Q bang hội** > Thương nhân > Kỹ năng sống > Ác Tặc/Ác Bá. Chết khi Q bang đang bật thì trả `QB_DUNG_CHET`.

### 21.2 GUI
- Tab Nhiệm vụ có dòng cuối **"Q Bang hội (demo)"** và nút **+** để mở bảng cài đặt:
  - 8 ô chữ, mặc định tích cả 8.
  - "Hủy Q Binh 600032 (demo)".
  - "Scene thành bang (-1 = tự học)".
  - Nút "Xem Q bang" in ra log Q đang giữ, không thao tác gì.
  - Nút "Reset".
- Cài riêng từng nhân vật. Ô mới thêm ở cuối tab nên `.ini` cũ không bị lệch.
- Module báo `QB_DUNG_*` hoặc nhân vật chết thì GUI bỏ tích Q bang của đúng nhân vật đó và ghi log.

### 21.3 Ẩn / hiện game
- **Ctrl+PageDown** (giống iAuto): ẩn/hiện game của các dòng đang chọn. Không chọn dòng nào thì áp cho mọi game.
  - Còn game nào đang hiện thì ẩn hết. Tất cả đã ẩn thì hiện lại.
  - Phím tắt toàn cục, dùng được cả khi Auto không ở trên cùng.
- **Nháy đúp một dòng nhân vật**: ẩn/hiện game của nhân vật đó. Nháy đúp không còn đảo ô tích bật/tạm dừng auto.
- Cột "Ẩn" cập nhật theo trạng thái.

### Cần thử
1. Tắt Auto cũ, mở lại `bin\KL3DAuto.Gui.exe`. Bản cũ đã đổi tên thành `KL3DAuto.Gui.prev2.exe`. Core không đổi ở lần này. Nếu chưa khởi động lại game sau mục 20 thì vẫn phải khởi động lại game để dùng Core bán gói tin.
2. Nháy đúp dòng nhân vật: game ẩn/hiện, ô tích không đổi. Ctrl+PageDown: ẩn/hiện các game đang chọn.
3. Q bang trên ZzHàNhizZ:
   1. Tab Nhiệm vụ, bấm **+** ở dòng Q Bang hội, bấm "Xem Q bang". Log phải hiện `XayDung:id=600038:aim=120,71,33`.
   2. Tích "Q Bang hội (demo)" và theo dõi log và cột T.Thái.
   3. Nếu kẹt ở bước vào thành hoặc ở NPC chữ, gửi lại dòng log và T.Thái để chỉnh toạ độ hoặc lời thoại.

## 22. Đổi tên thành LinhNXAuto + logo riêng (05/12, Sandy 02:37)
- Tiêu đề cửa sổ là **LinhNXAuto**. Đổi luôn dòng log khởi động, hộp "Về chương trình", thông báo "Mua giờ", dòng đầu file cấu hình Lua sinh ra và tin nhắn hệ thống trong game (`[LinhNXAuto] ...`).
- Logo thiết kế riêng: ô bo góc nền xanh đêm chuyển sang ngọc, viền vàng, chữ **LN** trắng và một thanh kiếm vàng chéo phía sau. Ở cỡ 16/24 chỉ giữ chữ "L" để còn nhìn rõ.
  - Script tạo logo: `tools\make_logo.ps1`, dùng PowerShell + System.Drawing, chạy lại được.
  - `src\LinhNXAuto.ico`: đủ cỡ 16, 24, 32, 48, 64, 128, 256.
  - `src\LinhNXAuto.png`: ảnh gốc 512 px.
  - `bin\LinhNXAuto_logo.png`: ảnh xem trước 256 px.
- Logo hiện ở:
  - icon của exe (`/win32icon`), dùng cho Explorer và taskbar;
  - icon cửa sổ (`Form.Icon`, nạp từ resource nhúng `/resource:LinhNXAuto.ico` nên thanh tiêu đề và taskbar đều nét);
  - hộp "Về chương trình" (logo lớn).
- `Build_Auto.bat` có thêm `/win32icon` và `/resource` khi build GUI.
- Tên file exe vẫn là `KL3DAuto.Gui.exe`, để không lệch shortcut và đường dẫn cũ.
- Cần tắt Auto và mở lại để thấy tên và logo mới.

## 23. Sửa lỗi: game đã vào nhân vật mà Auto vẫn hiện "(Chọn NV)", HP 0%, T.Thái "Login" (05/12, Sandy 07:43)

### Nguyên nhân
- `KL3DClient.exe` đã được cập nhật: file ghi ngày 05/12 01:00, MD5 `ECB45082…`.
- Bản mới dời các biến toàn cục thêm **+0x1000**:
  - `CObjectManager*` từ `0x66F7C0` sang `0x6707C0`;
  - `CScriptSystem*` từ `0x6820E0` sang `0x6830E0`.
- Bridge (GUI) và Core đều **ghi cứng** địa chỉ cũ, nên:
  - GUI đọc ra rác (`0x526D6574`, là chữ "temR"), không thấy PlayerMySelf, hiện "(Chọn NV)" / "Login";
  - vì không thấy nhân vật nên GUI **không tiêm Core**, không nạp KL3DUI (log thiếu dòng "Đã nạp KL3DUI");
  - Core cũ, nếu được tiêm, cũng không chạy Lua được vì đọc sai `CScriptSystem`.
- Các offset bên trong không đổi: +0x3C PlayerMySelf, +0x11C, +0x08, HP +0x3C, tên +0x08. Các hàm dò bằng mẫu byte (bán gói tin `KL3D_ShopSell`, bọc, NPC) vẫn đúng.
- Không liên quan tới lần đổi tên / logo hay phần tách tài khoản.

### Sửa (theo nguyên tắc: dò bằng RTTI, không ghi cứng)
- **Bridge** (`KL3DMemory.cs`):
  - Dò biến `CObjectManager*` bằng RTTI. Tìm vtable `.?AVCObjectManager@@`, rồi quét section ghi được của exe tìm con trỏ tới đối tượng mang vtable đó. Có nhiều kết quả thì lấy biến gần RVA cũ nhất.
  - Kiểm tra lại vtable mỗi lần đọc; sai thì dò lại.
  - PlayerMySelf phải mang vtable `.?AVCObject_PlayerMySelf@@` mới được dùng.
  - Không có RTTI thì dùng RVA cũ.
  - Lần dò đầu mất khoảng 25 ms mỗi game.
- **Core** (`dllmain.cpp`): `ObjMgr()` và `CScriptSystem` dùng cùng cách dò (`ResolveGlobal`, `FindGlobalByVtable`), có `__try`, thử lại sau 2 s nếu game chưa tạo đối tượng.
- GUI ghi log mỗi game một lần: `[PID …] Đọc nhân vật qua CObjectManager: RTTI 0x6707C0.`

### Đã thử trên 2 game đang chạy
- Bridge mới đọc đúng: ZzTiểuLinhzZ HP 96%, ZzHàNhizZ HP 100%.
- Core mới tiêm vào PID 9672:
  - chạy Lua được;
  - `KL3D_ShopSell` khởi tạo OK (fn 004AC2FD, vt 00607870);
  - `KL3D_FindNpc` tìm thấy NPC gần;
  - kiểm tra biên dịch các file Lua đều OK.
- PID 7432 đã lỡ nạp **Core cũ** khi thử (Core cũ không chạy Lua trên bản game mới), nên **game ZzHàNhizZ (PID 7432) phải tắt và mở lại**.

### Cần làm
1. Tắt Auto, mở lại `bin\KL3DAuto.Gui.exe` (bản cũ đổi tên thành `KL3DAuto.Gui.prev.exe`).
2. Tắt và mở lại game của ZzHàNhizZ (PID 7432). Game ZzTiểuLinhzZ (PID 9672) giữ nguyên, Core mới đã nạp.
3. Core cũ đổi tên thành `KL3DAuto.Core.prev.dll`, xoá được khi PID 7432 đã tắt.
- 07:59: PID 7432 chưa mở lại nên vẫn báo "Lỗi nạp kl3d_ui_helpers.lua". Tôi đã nạp thêm Core mới (bản sao tên khác `KL3DAuto.Core.v2.dll` trong thư mục tạm) vào game đó. Core mới móc WndProc chồng lên Core cũ và dùng chung vùng nhớ, Lua chạy lại được, KL3DUI đã nạp. Lần mở game sau chỉ còn Core mới.

## 24. File cập nhật một chạm `Update_Auto.bat` (05/12, Sandy 08:40)
- `Update_Auto.bat`: tự chép mình sang `%TEMP%` rồi chạy bản sao, để `git pull` ghi đè file này giữa chừng cũng không hỏng.
- Các bước:
  1. `git fetch`, in ra danh sách commit và file mới.
  2. Nếu có mã nguồn sửa mà chưa commit thì hỏi Y/N. Y thì cất tạm bằng `git stash`, xong việc tự `git stash pop`. N thì dừng, không đụng gì.
  3. Đóng Auto bình thường để Auto tự lưu cấu hình. Sau 15 giây chưa đóng thì nhờ đóng tay, không ép tắt.
  4. Sao lưu `KL3DAuto.Gui.prev.exe`, `KL3DAuto.Core.prev.dll`, `KL3DAuto.Bridge.prev.exe`. Dọn các file thừa `.old`, `.tach`, `.prev2`, `.cu*.dll` (file đang bị khoá thì để lại).
     - Core đang bị game giữ thì đổi tên thành `KL3DAuto.Core.cuNNNN.dll` (game vẫn chạy bình thường) và lấy lại bản trong git, để cập nhật và build không bị chặn.
  5. `git pull --ff-only origin main`: không ép, không `reset --hard`. Không fast-forward được thì dừng và báo lỗi.
  6. Chạy `Build_Auto.bat`. Build lỗi thì dùng exe/dll có sẵn trong git. Xong thì mở lại Auto và in tóm tắt. Nếu Core bị game giữ thì nhắc tắt rồi mở lại game.
- `bin\KL3DAuto.ini` luôn được giữ nguyên: lưu tạm trước khi pull, chép trả lại sau khi pull.
- `Update_Auto.bat /thu`: chỉ xem có gì mới, không thay đổi gì.
- Đã thử trên máy này mà không động tới Auto và game đang chạy:
  - chạy `/thu` trên kho thật;
  - chạy cập nhật thật trên một bản clone lùi 1 commit, có sửa `.lua` chưa commit, `.ini` có sửa riêng, và Core bị giữ khoá.
  - Kết quả: pull fast-forward OK, stash rồi pop OK, `.ini` giữ nguyên, Core đổi tên OK, build OK.

## 25. Đổi nhân vật trong cùng một cửa sổ game thì hồ sơ đi theo đúng nhân vật (05/12, Sandy 10:15)

### Lỗi
- Trong cùng một cửa sổ game: vào nhân vật A (cấu hình trồng trọt), đăng xuất, rồi vào nhân vật B (cấu hình khai khoáng). B lại chạy theo cấu hình của A.
- Nguyên nhân:
  - Hồ sơ chỉ được nạp **một lần** cho mỗi cửa sổ game (PID), ở lần đầu đọc được tên nhân vật.
  - Khi đổi sang nhân vật B, Auto vẫn giữ cấu hình của A.
  - Lúc lưu, Auto lấy cấu hình đó ghi đè vào hồ sơ của B, theo tên đang đọc được. Những gì đã chỉnh cho A trước khi đăng xuất thì mất.

### Sửa
- Mỗi cửa sổ game ghi nhớ **nhân vật đang sở hữu cấu hình** (`ProfileCharName`). Hồ sơ luôn được lưu theo tên này, kể cả lúc đang ở màn hình chọn nhân vật.
- Khi đọc được tên nhân vật khác (`SwitchProfile`):
  - cất hồ sơ của nhân vật cũ;
  - nạp hồ sơ riêng của nhân vật mới, chưa có thì dùng cấu hình **mặc định**;
  - xoá trạng thái chạy của nhân vật cũ: tắt auto-train, reset Thương nhân / Kỹ năng sống / Q bang, đẩy lại cấu hình module;
  - nếu đang chọn dòng đó thì giao diện hiện cấu hình mới.
- Log: `[PID …] Đổi nhân vật A -> B: đã cất hồ sơ A, nạp hồ sơ riêng của B`.
- Ô tích bật / tạm dừng auto của dòng vẫn giữ theo cửa sổ game.

### Cần làm
- Tắt Auto, mở lại `bin\KL3DAuto.Gui.exe`. Bản cũ đổi tên thành `KL3DAuto.Gui.prev.exe`.
- Hồ sơ nào đã bị bản cũ ghi đè (B mang cấu hình của A) thì chỉnh lại một lần. Từ giờ Auto giữ riêng từng nhân vật.
- Nhãn "Đang chỉnh": lúc đang ở màn hình chọn nhân vật thì hiện "Đang chỉnh: A (đã thoát nhân vật)", để biết thay đổi lúc đó vẫn lưu vào hồ sơ của A.
- Đã build bằng `Build_Auto.bat`: Core, Bridge và GUI đều OK.

## 26. Đọc log Q bang (LoiDuLieu.txt 05/12 10:16) + sửa log Q bang bị lỗi chữ và quá ít (05/12, Sandy)
(Mục 25 "hồ sơ riêng theo nhân vật" làm ở máy E:, đã gộp vào ngay trên.)

### Log cho thấy gì (ZzHàNhizZ, PID 8876)
- 10:16:14 "Xem Q bang": `scene=0 city=false missions=9 XayDung:id=600038:aim=120,71,33`.
  - Đang ở Lạc Dương (scene 0), sổ có 9 Q, chỉ 1 Q khớp chữ: **Xây Dựng** id 600038, chưa xong, mục tiêu (120,71) scene 33.
- 10:16:07 và 10:16:17 bấm "Xoá trạng thái" 2 lần. Dòng do Lua ghi ra lúc 10:16:24 bị lỗi chữ: `ẢỔÃặ xoÃắ tráỨắng thÃắi`.
- Sau 10:16:24 **không còn dòng Q bang nào** tới lúc log dừng (10:19). Không có lỗi Lua, không có `QB_DUNG_*`.
  Module chỉ báo trạng thái ra cột T.Thái, không ghi log, nên log không cho biết Q bang đã đi tới bước nào.
- `bin\KL3DAuto.ini` mục `[Char:ZzHàNhizZ]`: `cboxQBang=0` (Q bang đang TẮT khi lưu), chữ 0 (Xây Dựng) có tích.
  Không có dòng "Q bang hội: DỪNG" nên Q bang không bị Auto tự bỏ tích → Q bang gần như chưa chạy thật (tắt tay hoặc chưa tích).

### Nguyên nhân
1. Lỗi chữ: GUI đọc hàng log Lua (`GAutoAdapter.PopLog`) theo VISCII (`KL3DMemory.LuaEncoding`), còn chữ có dấu
   trong `mod_q_bang.lua` là UTF-8 → `mod_q_bang.lua:28` ghi thẳng UTF-8 nên mọi log Q bang có dấu đều hỏng
   (các module khác ghi không dấu nên không bị).
2. Thiếu log: `ModQBang.Step` không ghi log khi đổi bước, nên không chẩn đoán được từ LoiDuLieu.txt.

### Sửa (`lua/modules/mod_q_bang.lua`, chỉ Lua, không cần build; Auto tự nạp lại khi file Lua đổi)
- `Log(msg, raw)`: phần chữ viết trong file đổi sang mã game bằng `KL3DUI.ToGame`; phần lấy từ game (memo, tên NPC, lý do dừng) ghi thẳng.
- `ModQBang.Step` bọc `StepInner`: ghi `Q bang: <trạng thái>` mỗi khi trạng thái đổi (bỏ `QB_THAO_TAC`, tối đa 1 dòng / 3 s, `QB_DUNG_*` luôn ghi).
- Khi gặp Q mới (memo đổi) ghi: `Q bang: Q <tên chữ> (id …): <nội dung Q>`.
- Chưa kiểm tra biên dịch trong game (máy này không có Lua 5.0); Auto sẽ báo lỗi nạp nếu sai.

### Sandy cần thử
1. Auto đang mở thì để nguyên (tự nạp lại Lua); nếu không thấy dòng "Phát hiện file Lua thay đổi" thì tắt/mở lại Auto.
2. Tab Nhiệm vụ → + Q Bang hội: tích chữ **Xây Dựng** (Q đang giữ là Xây Dựng), tích "Q Bang hội (demo)".
3. Chạy 2–3 phút rồi gửi lại `bin\LoiDuLieu.txt`: giờ sẽ có dòng `Q bang: Q Xây Dựng (id 600038): …` và các bước `Q bang: QB_XayDung_…`.

## 27. Q Bang hội QB-2: danh sách chữ có thứ tự + từng Q làm theo iAuto (05/12, Sandy 10:28 "chọn list giống iAuto, chức năng từng Q y chang")
Phân tích nguồn: `REA/iAuto/QBang_iAuto.md` (iAuto `Class106.method_7..14`). Chỉ viết lại hành vi, không chép code.

### GUI (tab Nhiệm vụ → dòng "Q Bang hội (theo iAuto)" → nút +)
- 8 chữ xếp thành **danh sách dọc** (giống menu "Q Bang" của iAuto), mỗi dòng có ô tick và nút **▲ ▼** đổi thứ tự.
  Thứ tự lưu riêng từng nhân vật trong ô ẩn `ui.txtQBOrder` (mặc định theo menu iAuto: Xây Dựng, Nghiên Cứu, Khuếch Trương, Thương Nghiệp, Công Trình, Kỹ Thuật, Phát Triển, Quốc Phòng).
- Ô mới (thêm ở cuối khung, theo quy tắc 5):
  - **"Hủy Q Bang Nguyên Liệu (Tìm / Đáp đúng)"** = ô cùng tên của iAuto.
  - **"Tự mua đồ Q (Thương hội, Hà Sinh Tài) như iAuto"** (mặc định tích, tốn tiền; bỏ tích thì gặp Q mua đồ sẽ dừng).
  - Ô cũ đổi chữ thành "Hủy Q Binh Môn Phái (600032)".
- Khung cài đặt có thanh cuộn.

### Lua `lua/modules/mod_q_bang.lua` (QB-2, viết lại)
- Chạy chữ đầu tiên trong danh sách còn lượt; nhận hụt 2 lần thì coi hết lượt, sang chữ dưới (iAuto không tự chuyển).
- Khung chung như iAuto: Done/None → về NPC chữ (trong thành bang) → tên Q (ưu tiên dòng loại 1/3/4) → loại 1 → Continue(1; Công Trình 0) → Complete(0) → nói lại → tên Q → loại 1 (Thương Nghiệp 2 lần) → Accept.
- Từng chữ làm đúng nhánh của iAuto (bảng ở `REA/iAuto/QBang_iAuto.md` mục 3.3), gồm cả phần trước đây còn thiếu:
  - Xây Dựng "Tìm" về NPC Nha (không đi Thương hội); dạng INFOAIM: có NPC trong 3 ô quanh điểm thì nói, không thì đánh.
  - Công Trình "diệt … tất cả" / Kỹ Thuật "Tiêu diệt tất cả", "Thư Các" → về NPC chữ bấm hết (không đánh).
  - Nghiên Cứu: Q kết thúc ",501", "đầu mối/manh mối" → dùng vật phẩm `TaskTools7_15`; "Tìm" có toạ độ → `TaskTools7_11`. Xây Dựng / Thương Nghiệp dùng `TaskTools7_10` (nhận theo tên icon `GetIconName`).
  - Tìm / Đáp đúng: hủy Q (nếu tích ô hủy) hoặc lật 11 trang Thương hội (65,40 scene 224, dòng 181000/4), mua món có tên trong Q.
  - Hà Sinh Tài (95,152 Lạc Dương): mua món `#Y..#` trong shop NPC (`EnumAction(i,"boothitem")` + `ClickAction`).
  - Thương Nghiệp: "Thông báo", "Sổ Sách" xong khi túi có "Sổ Sách"; "Mục Dịch" → Mộc Dịch bấm hết.
  - Quốc Phòng: Done bấm loại 2 rồi 3 (Continue 1, Complete 1); None bấm mọi dòng loại 1 rồi 3, **không** Accept; 600031 đọc toạ độ `[a,b,c]` lấy b,c (hoặc `[x,y]`) trong thành bang, tới đó dùng Tuần La Lệnh lần nữa rồi đánh; 600032 loại 10/2, 600033 loại 2, 600034 loại 10, 600044 đánh.
  - Q thất bại (biến 0 = 2) bị hủy khi tích 1 trong 2 ô hủy (như iAuto).
  - Phó bản riêng của Q (scene TLBB 124–155 theo iAuto) chỉ áp dụng khi đúng chữ đang làm: đánh / đi điểm / nói NPC.
- Log: mỗi bước ghi `Q bang: QB_<chữ>_<bước>`; "Xem Q bang" in thêm `thu_tu=...`.
- `lua/kl3d_ui_helpers.lua` `KL3DUI.NpcOptions`: thêm trường `t` = loại dòng dạng số (cột 3 của `GetNPCEventList_Item`, VD `id|6|714021|254` → 6).
  Trước đây Q bang so loại dòng với `kind` (là chữ "id"/"text") nên **mọi lệnh bấm theo loại đều không chạy**.

### Build / kiểm tra
- GUI build bằng đúng lệnh csc của `Build_Auto.bat` (Auto đang mở nên build ra thư mục tạm rồi chép vào): OK, 0 lỗi.
  Bản cũ đổi tên `bin\KL3DAuto.Gui.prev.exe`. Core/Bridge không đổi.
- Lua: chưa chạy được trong game (máy này không có Lua 5.0); đã soát cân khối `function/if/for/end`, ngoặc, không dùng `#`/`%`.
- **Chưa thử trong game.** Phần cần dò trên Kiếm Long: loại dòng (cột 3) có khớp số 1/2/3/10 của iAuto không; toạ độ NPC chữ; scene phó bản; tên icon `TaskTools7_*`; cách mua ở Thương hội (scene 224).

### Sandy cần làm
1. Tắt Auto, mở lại `bin\KL3DAuto.Gui.exe`.
2. Tab Nhiệm vụ → + ở dòng "Q Bang hội (theo iAuto)": tick chữ, dùng ▲▼ xếp thứ tự, chọn 2 ô hủy / tự mua.
3. Tích "Q Bang hội (theo iAuto)", chạy vài phút, gửi lại `bin\LoiDuLieu.txt` (có dòng `Q bang: ...` cho từng bước).

## 28. Q bang dừng QB_DUNG_QUA_15_PHUT_CUNG_1_Q + Q đánh quái dùng module đánh quái + tự nhặt mở bọc (05/12, Sandy 11:01)
### Chẩn đoán
- Q kẹt: Xây Dựng (id 600038, vòng 2) "Mai Lĩnh Sơn Hoa Viên Sơn Việt Tư Tế [120,71] đã cướp Hoàng Lê Mộc ... đoạt lại", điều kiện 0/1. INFOAIM = (120,71) scene 33.
- `bin\LoiDuLieu.txt` chỉ được ghi khi bấm menu "Xuất file lỗi" (MainForm.ExportLogFile) nên trên máy chưa có dòng 10:45–11:01; chẩn đoán từ code + ảnh sổ Q.
- Nguyên nhân gốc: `mod_q_bang.lua` AimNpcOrFight (bản QB-2) theo iAuto "có NPC trong 3 ô quanh điểm thì nói chuyện". iAuto tách NPC (Class506.IEnumerable_0) và quái (List_1), còn `KL3D_FindNpc` của Core trả mọi `CObject_PlayerNPC` — cả quái Q "Sơn Việt Tư Tế". Auto tắt đánh, mở hội thoại với quái → không bao giờ mở → hàng đợi chờ 150×0,4 s rồi "bỏ lượt", lặp lại mãi, không đánh → 15 phút cùng nội dung Q → dừng.
### Sửa
- `mod_q_bang.lua`:
  - `ModQBang.FIGHT_KEYS` (cướp, đoạt lại, tiêu diệt, đánh bại, trừng trị, giết, dạy dỗ, thu phục): Q có các chữ này → đánh luôn, không nói chuyện.
  - Nói chuyện ở điểm 2 lần không mở được hội thoại (`st.aimTalk`, reset khi nội dung Q đổi) → coi là quái, chuyển sang đánh.
  - `Fight`: dùng `KL3DUI.FightStep` (module đánh quái) với tâm = điểm Q, bán kính = bán kính đánh của nhân vật (`c.BanKinh`, 0 → 15). Tới bãi thì mỗi 3 s bấm vào đối tượng gần điểm Q bằng `Player:TalkToNpc(sid)` (đường bấm chuột của game: quái thì đánh) để đánh đúng mục tiêu, và `PlayerPackage:PickAllItem`.
  - Dừng 15 phút ghi rõ chữ + id; vẫn KHÔNG tự hủy (hủy Q bang thì 15 phút không nhận lại được).
- `MainForm.cs`: Q bang đang `..._DANH_TRAIN` → bật xoay kỹ năng F theo cấu hình đánh quái của nhân vật (SkillOnOff, SkillDelay, ô F). Trước đây chế độ module bỏ qua nhánh đánh quái nên Q bang đánh không ra kỹ năng. Ăn máu/mana, pet, tự nhặt vốn chạy chung trước nhánh module.
- Lý do dùng Lua (quy tắc 1): Core chưa có hàm "đánh đối tượng"; `Player:TalkToNpc` là hàm game gửi CGCharDefaultEvent. Việc tiếp: dò hàm chọn mục tiêu/tấn công trong Core.
### Tự nhặt vật phẩm
- Mặc định ô "Tự nhặt vật phẩm" = tích (hồ sơ/nhân vật chưa có key), "Nhặt hết" và phạm vi 30 vốn là mặc định. Cấu hình đã lưu không bị ghi đè.
- Trước đây `KL3DUI.AutoLoot` chỉ gọi `PlayerPackage:PickAllItem()` — chỉ nhặt khi bảng "Vật phẩm" đã mở; ô phạm vi 30 không được dùng. Nay: bảng chưa mở thì tìm bọc quái rơi `CTripperObject_ItemBox` trong phạm vi bằng Core `KL3D_ListTrippers`, chạy tới (AutoRunToTarget), mở bằng Core `KL3D_TripperActive` (vtable Tripper_Active của game, kiểm tra RTTI/GetType trước), rồi PickAllItem. Mỗi bọc thử tối đa 2 lần / 20 s. Đang nhặt thì FightStep trả "NHAT" và tạm dừng đánh tối đa 4 s. Log: "Tự nhặt: mở bọc => OK/BUSY/NOTFOUND...".
- Chạy cả khi đánh quái thường và Q bang (cùng bước 5 của vòng lặp GUI).
### Kiểm tra
- Lua: kiểm tra cân khối (không có trình dịch Lua trên máy); cần Auto nạp lại trong game để xác nhận biên dịch.
- GUI: csc build OK, chép vào bin (bản cũ: bin\KL3DAuto.Gui.prev.exe).

### 28b. Dừng ngay khi mở lại Auto (Sandy 11:20)
- Log: vừa "KL3DAuto Ready" đã "QB_DUNG_QUA_15_PHUT_CUNG_1_Q(XayDung id 600038)".
- Nguyên nhân: `ModQBang.State` là biến Lua trong game, sống qua lần tắt/mở Auto; mốc `memoAt` của phiên trước (≈10:5x) vẫn còn, nội dung Q không đổi nên vừa chạy đã thấy > 15 phút.
- Sửa `mod_q_bang.lua`: khi nạp lại module xoá `stepAt/memoAt/q`; Q bang tắt thì xoá `stepAt`; bước đầu tiên sau khi bật lại (hoặc > 30 s không chạy) đếm lại 15 phút; `Stop` xoá `memoAt/lastMemo`. Mốc 15 phút chỉ tính trong phiên đang chạy, đổi nội dung Q vẫn đếm lại.
- `KL3DUI.Version` = "QB-3 / Q danh quai + tu nhat bo boc (05/12)" để log nạp thấy đúng bản.

## 29. Kẹt map, lộ trình theo iAuto, lên/xuống ngựa cho Q bang + Khai khoáng, nhãn "Q Bang hội (demo)" (05/12, Sandy 11:30)
### Lộ trình iAuto (src\iAuto\Class106.cs method_324 ~26627–27300, method_365/366 ~30693)
- Khác bản đồ: (1) có vật phẩm dịch chuyển (định vị phù / thổ độn châu / địa linh châu) cho map đích thì xuống ngựa rồi dùng; (2) chưa cưỡi và có thú cưỡi thì gọi ngựa rồi THOÁT (không chạy khi đang niệm); (3) `AutoRunToTargetEx(x,y,scene)` — để game tự tìm đường liên map.
- Cùng bản đồ: xa > ngưỡng (mặc định 20) mà chưa cưỡi thì gọi ngựa trước; rồi `AutoRunToTarget(x,y)`; có bảng "điểm sửa" (Settings/Point: toạ độ hay kẹt → toạ độ khác) và dãy điểm trung gian riêng cho vài map; đang theo sau thì `Player:StopFollow()`.
- Tới nơi: bước có "DownRide" thì xuống ngựa (gỡ buff Ride/ThaiIcons) trước khi nói chuyện.
### Mình khác
- `GAutoAdapter.MoveTo` đi liên map chỉ theo cổng trong dữ liệu GAuto (BFS). Cổng sai với Kiếm Long thì cứ chạy lại đúng điểm cổng mãi → kẹt map. Kẹt chỉ gửi lại cùng lệnh, không đi vòng, không log.
- MoveTo không lên ngựa: chỉ Khai khoáng có `RideIfFar` khi tuần tra trong map; đi xa / đổi map (Khai khoáng ra bãi, Q bang về thành, đi tới NPC, tới bãi Q) đều đi bộ.
### Sửa
- `gauto_adapter.lua` MoveTo:
  - `Config.RideDist` > 0: khác bản đồ hoặc xa hơn N ô thì lên ngựa trước, đang niệm thì không ra lệnh chạy (trạng thái `LEN_NGUA`).
  - Kẹt (đứng yên 4,5 s): log "Ket tai (x,y) map ... lan n"; lần 2–3 đi vòng 1 điểm lệch 6 ô (`DI_VONG`); trên đường cổng dữ liệu từ lần 4 nhờ auto-path liên map của game (`AUTO_PATH_GAME`, như AutoRunToTargetEx của iAuto).
  - `Ride` ghi log "Len ngua => OK", "Xuong ngua => OK", "Len ngua => loi: ..." (hết thời gian chờ / không bấm được kỹ năng + lý do).
- `kl3d_auto_main.lua`: Q bang và Kỹ năng sống đặt `RideDist` theo ô "Ngựa khi xa > [N]" (tab Kỹ năng sống, nhóm Khai khoáng); Thương nhân, Ác Tặc = 0 (Thương nhân vẫn đi bộ như mục 20.2).
- `mod_q_bang.lua`: tới NPC thì xuống ngựa trước khi nói (`XUONG_NGUA`); tới bãi Q thì xuống ngựa rồi mới đánh (`DANH_XUONG_NGUA`).
- `MainForm.cs`: nhãn ô về "Q Bang hội (demo)". Build OK, chép vào bin.
- `KL3DUI.Version` = "QB-4 / ngua + chong ket map (05/12)".
### Chưa làm
- Dùng vật phẩm dịch chuyển như iAuto; bảng "điểm sửa" toạ độ hay kẹt (cần toạ độ kẹt thật của Kiếm Long từ log "Ket tai").

### 29b. Log 11:35 + "chạy maps linh tinh" (Sandy 11:36)
- Log: nạp đúng QB-4. Q bang (Xây Dựng, bãi Q map 33 Mai Lĩnh (120,71)) đi theo lộ trình dữ liệu GAuto 0 Lạc Dương -xa phu (235,322)-> 1 Tô Châu -> 30 Tây Hồ -> 32 Võ Di -> 33 Mai Lĩnh. Kẹt ở Lạc Dương (256,247) rồi (247,261) trên đường tới xa phu, 4 lần → bước "lần 4 nhờ auto-path game" (29) chạy lung tung. Không có dòng ngựa vì lý do lỗi cũ của phiên trước còn giữ trong game nên không ghi lại.
- Sửa:
  - `gauto_adapter.lua`: bỏ "lần 4 nhờ auto-path game"; kẹt lần 4 trên lộ trình cổng → trạng thái `KET_LO_TRINH`. Ghi log lộ trình đang dùng ("Lo trinh (du lieu GAuto): ...") và mỗi lần đổi map ("Doi map: A -> B (dich map C)"). Nạp lại thì xoá khoá ngựa/lý do lỗi cũ.
  - `kl3d_ui_helpers.lua` FightStep: trả `LENBAI_<trạng thái MoveTo>` để Q bang biết đang kẹt lộ trình.
  - `mod_q_bang.lua`: gặp `KET_LO_TRINH` thì dừng Q bang, log map + toạ độ kẹt; nạp lại thì xoá trạng thái log cũ.
  - Version "QB-5 / khong chay map linh tinh (05/12)".
- Cần Sandy: đường đúng từ Lạc Dương tới Mai Lĩnh (Sơn Hoa Viên) trong Kiếm Long, toạ độ xa phu Lạc Dương.

## 30. Đi liên map tự làm (Core.dll + Tiên Nhân Chỉ Lộ + NPC dịch chuyển) — bước 1: dò dữ liệu (05/12, Sandy 14:45)
- Sandy: "Sử dụng map. Core.dll và mình tự làm 1 hàm đi sang các map, dựa trên tiên nhân chỉ lộ và các npc di chuyển".
- `kl3d_auto_main.lua`: thêm `KL3DAuto.MapProbe()` CHỈ ĐỌC, chạy 1 lần mỗi lần nạp (`_mapProbeVer`), ghi `%TEMP%\kl3d_map_probe.txt` + dump bytecode các hàm giao diện bản đồ (`%TEMP%\kl3d_dump_*.luac`).
- Kết quả:
  - `GetCurrentSceneNameById(id)` trả tên ~640 scene; số scene Kiếm Long trùng TLBB (0 Lạc Dương, 1 Tô Châu, 2 Đại Lý, 30 Tây Hồ, 32 Võ Di, 33 Mai Lĩnh, 158 Thánh Thú Sơn…).
  - Giao diện tìm đường của game: `AutoSearch_*` = ô nhập x,y; `SceneMap_GotoDirectly` = `AutoRunToTarget` trong map; `LargeMap` chỉ xem. Không có hàm đi liên map (không có `AutoRunToTargetEx`). `GetAutoSearchScene*` không có ở toàn cục.
  - Không thấy giao diện/hàm tên "Tiên Nhân Chỉ Lộ" → nhiều khả năng là NPC; đã hỏi Sandy chỗ đứng + hội thoại.
- Core (`dllmain.cpp`): thêm `KL3D_ListNpcs()` ("sid,x,y,tên;…" mọi CObject_PlayerNPC trong map) và `KL3D_ListTransports()` ("sid,x,y;…" mọi `CTripperObject_Transport`, vtable dò RTTI, không thấy thì trả rỗng + lý do). Chỉ đọc bảng đối tượng. Build OK, chép `bin\KL3DAuto.Core.dll` (bản cũ `KL3DAuto.Core.prev.dll`); **có hiệu lực sau khi tắt/mở lại game**.
- Bước sau (chờ Sandy cho thông tin Tiên Nhân Chỉ Lộ): bảng đồ thị map Kiếm Long, hàm đi liên map, chế độ "Ghi lộ trình", nối Q bang + Khai khoáng.

## 30b. Dữ liệu "Tiên nhân chỉ lộ" = sơ đồ map của game (05/12, Sandy 15:00)
- Sandy: "Xem dữ liệu đằng sau cái này, xem có liên quan giữa các map không để xây dựng sơ đồ rồi tiêm vào đi thẳng tới luôn, để ý cả map thế giới nữa".
- Cửa sổ Tiên nhân chỉ lộ (AutoSearch) lấy dữ liệu từ `DataPool:GetAutoSearch*` (gọi kiểu phương thức `DataPool:…`):
  - `GetAutoSearchSceneStartEnd(sceneId)` → (đầu, cuối) chỉ số dòng của scene.
  - `GetAutoSearchSceneItem(sceneId, j)` (j từ 1) → (idx, x, y, tên, phụ, loại, ưu tiên, ?). Dòng "Bản đồ: X" loại "Vận chuyển" = cổng sang map X.
  - Có cho MỌI scene, không chỉ map đang đứng → dựng được đồ thị toàn bộ.
- Bản đồ thế giới (LargeMap / `MetaTable_Control_WorldMapWindow.InitWorldMap/UpdateWorldMap`) là control C++, Lua chỉ bật/tắt; không lộ quan hệ giữa các map.
- `kl3d_auto_main.lua`: thêm `KL3DAuto.MapGraphDump()` CHỈ ĐỌC (`_mapProbeVer` = 5), ghi `%TEMP%\kl_map_graph_raw.txt`.
- Lỗi lần 1: chuỗi `"\n"` bị script sửa thành xuống dòng thật nên `kl3d_auto_main.lua` không biên dịch được từ 14:53; bản đang chạy trong game vẫn là bản 14:50. Đã sửa bằng `string.char(10)`. Thêm `strchk.py` để dò chuỗi bị xuống dòng.
- Kết quả xuất lúc 17:39 (Sandy bấm "Hướng nào?"): 128 scene có dữ liệu, 2374 dòng; bản thô ở `bin\kl_map_graph_raw.txt`.

## 31. Sơ đồ map Kiếm Long + đi thẳng liên map theo Tiên nhân chỉ lộ (05/12, Sandy 17:23)
- Sandy: "Hãy dựng sơ đồ và báo số map, số cổng, kèm cách đi thẳng tới map, để phục vụ những task vụ cần di chuyển".
- `lua/kl_map_graph.lua` (sinh tự động từ dữ liệu game):
  - `KLMapGraph.Scenes`: tên scene.
  - `KLMapGraph.Known`: 55 scene thế giới có dữ liệu.
  - `KLMapGraph.Gates`: 102 cổng có hướng, mỗi cổng ghi scene, x, y, scene đích, nối 67 scene.
  - `KLMapGraph.Npcs`: 27 NPC vận chuyển, chưa biết đích nên chưa dùng.
  - Bản cho người đọc ở `REA/KiemLong/SoDoMap.md`.
- `gauto_adapter.lua`:
  - `Config.UseKLGraph` và hàm `GAutoAdapter.GetEdges()`. Khi bật: BFS theo cổng Tiên nhân chỉ lộ. GAuto chỉ bổ sung cổng NPC (vào thành bang) và cạnh của scene mà Tiên nhân chỉ lộ không có.
  - Log khi đổi hop: "Di map: A -> B qua cong (x,y)". Log "Lo trinh (so do Tien nhan chi lo)".
  - Đổi map sai dự tính thì cảnh báo rồi BFS lại.
  - Tới cổng thì bước hẳn vào điểm cổng. Kẹt lần 4 thì trả `KET_LO_TRINH`.
  - Không có đường thì trả `KET_LO_TRINH_KHONG_CO_DUONG`, đứng yên, không nhờ auto-path game.
- `kl3d_auto_main.lua`:
  - Q bang và Kỹ năng sống (Khai khoáng, Hái dược, Trồng trọt) bật `UseKLGraph`. Thương nhân và Ác tặc giữ dữ liệu GAuto.
  - Tắt tự xuất lại dữ liệu; muốn xuất lại thì đặt `KL3DAuto.DumpMapGraphNow = true`.
- `MainForm.cs`: nạp thêm `kl_map_graph.lua` sau `gauto_specs_data.lua`. Đã build và chép `bin\KL3DAuto.Gui.exe`; bản cũ đổi tên thành `KL3DAuto.Gui.prev.exe`. **Cần tắt/mở lại Auto** để nạp sơ đồ; chưa mở lại thì vẫn chạy theo dữ liệu GAuto như cũ.
- Chưa làm: tìm đích của xa phu/NPC vận chuyển (mở hội thoại, đọc dòng, lưu cache).

## 32. G-Login "Quản lý profile": phân tích và đề xuất, chưa code (06/12, Sandy)
- Gộp code máy E: (mục 25) với origin/main b917b52. Không xung đột code; trong file này chỉ đặt mục 25 lên trước mục 26.
- Viết `PHAN_TICH_G_LOGIN.md`, gồm:
  - hiện trạng menu G-Login;
  - Launcher.exe / `LoginServer.txt` / `Accounts\System.cfg` của Kiếm Long;
  - cách GAutoFree và iAuto làm;
  - các hàm `GameProduceLogin` / `CGamePro_Login` của game;
  - thiết kế form, file `bin\KL3DAuto.accounts` (mật khẩu mã hoá DPAPI), tự đăng nhập qua Core.dll, đăng nhập lại khi rớt mạng;
  - câu hỏi cho Sandy.
- `.gitignore`: thêm `KL3DAuto.accounts`, `KL3DAuto.accounts.*` (không bao giờ commit file tài khoản).

## 33. G-Login: quản lý profile + tự đăng nhập + đăng nhập lại khi rớt mạng (06/12, Sandy)
Sandy chốt 7 câu (06/12):
- chọn nhân vật theo tên, không thấy tên thì theo số;
- nút Update chỉ mở Launcher.exe;
- đăng nhập lại: tích riêng từng dòng, đợi 30 giây, tối đa 5 lần;
- dùng chung thư mục game;
- vào game xong không tự bật auto;
- chưa chia nhóm;
- dùng DPAPI.

### Dò trong game (chỉ đọc, trên 1 client thứ 3 do Auto mở rồi đóng lại)
- `GameProduceLogin` là userdata, các hàm nằm ở metatable:
  - `GetServerAreaCount()` = 2, `GetServerAreaName(0..)`;
  - `GetAreaLoginServerInfo(cụm, server)` trả tên server (vd "2GVN"), chỉ số tính từ 0;
  - `SelectLoginServer(0,0)` chuyển sang màn nhập tài khoản;
  - `GetRoleCount`, `GetRoleInfo(i)` (trả tên trước).
- Màn hình nhận biết bằng `LoginSelectServer_Env`, `LoginLogOn_Env`, `LoginSelectRole_Env`, `LoginSelectServerQuest_Env`, `LoginCreateRole_Env` (`.this:IsVisible()`).
- Ô nhập là `LoginLogOn_Env.LogOn_ID` / `LogOn_PassWord`, nút đăng nhập gọi `LogOn_CheckAccount()`. Vào game: `SelectRole_SelectRoleN()` + `SelectRole_EnterGame()`.
- Script đăng nhập của game bị khoá (`source = "=(protected)"`), nên không biết chắc tham số của `GameProduceLogin:CheckAccount`. Vì vậy đi đúng đường nút bấm của game; game tự dựng gói và gửi.

### Làm
- **Core.dll**: thêm `KL3D_TakeSecret()`.
  - Mật khẩu nằm ở 256 byte cuối vùng nhớ chung, Lua đọc đúng 1 lần, Core xoá ngay và xoá lại sau mỗi lệnh.
  - Mật khẩu không bao giờ nằm trong chuỗi lệnh Lua, nên không lộ ra thông báo lỗi hay `Client.log`.
- **Bridge** (`KL3DMemory`):
  - `QueryLuaWithSecret`.
  - Sửa lỗi buffer kẹt "Game đang bận" mãi khi lệnh gửi lúc game đang tải bị mất: bận liên tục quá 15 giây thì xoá.
- **`lua/kl3d_glogin.lua`** (`KL3DLogin`): `State`, `SelectServer`, `Login`, `Roles`, `Enter`, `BackToServer`.
- **`GLogin.cs`**: máy trạng thái cho từng profile.
  1. Lấy game đang ở màn đăng nhập mà chưa profile nào dùng. Không có thì mở game mới (thư mục + tham số như "Mở thêm game", các game mở cách nhau 20 giây).
  2. Chờ game tải 10 giây, gắn Core, nạp `kl3d_glogin.lua`, kiểm tra Core mới.
  3. Chọn server, nhập tài khoản (tối đa 2 lần), chọn nhân vật theo tên hoặc số, rồi vào game.
  - Hộp thông báo của game có chữ mật khẩu / khoá / xác minh / phiên bản thì dừng hẳn.
  - Rớt mạng (dòng có tích): đợi 30 giây rồi đăng nhập lại, tối đa 5 lần liền; chơi ổn 10 phút thì xoá đếm.
  - Kẹt ngoài màn đăng nhập quá 45 giây thì gọi `ExitToSelectServer` 1 lần.
- **Form Quản lý profile**:
  - không chặn cửa sổ chính;
  - cột: Tên gợi nhớ / Tài khoản / Server / Nhân vật / Login lại / Trạng thái;
  - nút: Thêm, Sửa, Xoá, ▲▼, Đăng nhập, Đăng nhập tất cả, Dừng, Mở Update client.
- Cột T.Thái của dòng nhân vật ở màn đăng nhập hiện "GL: …".
- Vào game bằng G-Login thì dòng nhân vật để **Tạm dừng**. Hồ sơ riêng tự nạp theo tên (mục 25).
- Menu G-Login có thêm "Mở Update client (Launcher.exe)". Nếu còn game mở từ cùng thư mục thì cảnh báo trước.

### Đã thử
Client mới do test tự mở, không dùng tài khoản thật:
- mở game → gắn Core → nạp Lua → chọn "Cụm 2GVN / 2GVN S1" → tới màn nhập tài khoản. Dừng ở đây.
- `KL3D_TakeSecret`: lần 1 trả đúng dữ liệu thử, lần 2 rỗng.
- Lưu/đọc `KL3DAuto.accounts`: file không chứa mật khẩu rõ, giải mã đúng.

### Chưa thử được
- Nhập tài khoản thật, chọn nhân vật, đăng nhập lại: Sandy cần thử (xem báo cáo).
- Game mở **trước** bản này đang dùng Core cũ (thiếu `KL3D_TakeSecret`). G-Login báo "Tắt game này, mở lại".

## 34. Menu Tiện ích giống GAutoFree (06/12, Sandy)
- Đọc menu GAutoFree 2.4.3.8 từ IL + resources của `GAuto_Auto_None.exe` (chỉ đọc, không chạy, không đụng phần license).
- Menu Tiện ích của GAutoFree gồm:
  - Mở thêm game (Ctrl+O)
  - Mở thêm nhiều game... (Ctrl+Shift+O)
  - Chọn lại đường dẫn Game.exe
  - | Ẩn auto
  - Ẩn danh hiệu, tên pet (Ctrl+Delete)
  - | Dự đoán tốc độ train (tích sẵn)
  - | Tắt máy khi thoát hết game
  - Thu gọn/mở rộng auto (Ctrl+M)
  - Thu khung tài khoản (Ctrl+Shift+G)
- LinhNXAuto giờ cùng tên, thứ tự, phím tắt. Thêm mới:
  - **Mở thêm nhiều game...**: hỏi số game (1–10) và số giây giãn cách (mặc định 20), mở lần lượt. Bấm lại để dừng.
  - **Dự đoán tốc độ train**: đọc `Player:GetData("EXP"/"NEEDEXP")` của game 15 giây/lần. Thanh trạng thái hiện "Train ~X EXP/giờ, lên cấp ~HhMM".
  - **Tắt máy khi thoát hết game**: game cuối tắt thì đếm ngược 60 giây, có nút Huỷ, rồi `shutdown /s /t 0`. Dùng 1 lần tự bỏ tích.
  - **Thu khung tài khoản**: danh sách nhân vật còn tiêu đề + 1 dòng. Có lưu vào .ini.
- **Ẩn danh hiệu, tên pet**: để **mờ**, có tooltip.
  - Chưa tìm được hàm game gọi qua Core. Trong exe chỉ thấy phím F11/F12 bật/tắt tên người chơi.
  - Trước đây ô này tích được nhưng không làm gì.
- "Chọn lại đường dẫn KL3DClient.exe" giữ tên exe của Kiếm Long, khác GAutoFree.
- Menu bật hiện tooltip.

## 35. Kiểm kê tab Nhiệm vụ: bảng PHAN_TICH_NHIEM_VU.md, chưa code (06/12, Sandy)

- Thêm `PHAN_TICH_NHIEM_VU.md`: 23 mục với các cột trạng thái hiện tại, nguồn tham chiếu (GAutoFree → GAuto → iAuto), NPC/scene trong Kiếm Long, "Kiếm Long đã mở chưa", độ khó, đề xuất. Kèm thứ tự làm và 9 câu hỏi.
- Nguồn kiểm tra (chỉ đọc):
  - Dữ liệu Tiên nhân chỉ lộ `bin/kl_map_graph_raw.txt`, giải mã VISCII.
  - Probe `GetCurrentSceneNameById` 0..600 và nhật ký nhiệm vụ `DataPool:GetPlayerMission_*` trên game đang chạy.
  - GAuto TLBB.db: các bảng PhuBanRaVao, ItemNV, phubanpp.
- Kết quả:
  - Mở: Ác Tặc, Ác Bá, Trừng Ác, Lv28–40, Quest Sư Môn, Kỳ Cuộc, Luyện Kim/Xây Dựng (theo bang).
  - Chưa chắc: Linh Thú, Tàng Bảo Đồ, Tàng Kinh Các, Cầu Phúc, Q1/Q2 Tô Châu, YTO.
  - Chưa mở: Tụ Bảo Bồn, Bách Hoa Duyên, Tu Dưỡng Con, PHLM, Cầu Nguyện, Đoạt Bảo Rương, Phiêu Miễu Phong, LL Tầm Bảo.
- Chưa sửa code hay GUI. Chờ Sandy duyệt rồi làm từng mục.

## 36. Ác Tặc / Ác Bá theo dữ liệu Kiếm Long + Trừng Ác (demo) (06/12, Sandy)

Đây là mục 1 và 2 trong thứ tự ở `PHAN_TICH_NHIEM_VU.md`. Chưa thử chạy thật trên Kiếm Long. Tôi chỉ kiểm biên dịch Lua trong game (io.open + loadstring) và thử các hàm đọc trong sandbox (setfenv), không chạy module trên nhân vật.

**Kiểm lại điểm tuần tra theo Kiếm Long** (dữ liệu Tiên nhân chỉ lộ):
- Ác Bá = phó bản môn phái, scene 182–190. Mỗi scene có 1 cổng ra trùng toạ độ "Exit" của bảng GAuto PhuBanRaVao và 3 điểm quái.
  - Ví dụ: 183 Cái Bang có Phục Cừu / Cường Tráng / Tinh Tráng Ác Hầu; 189 Tinh Túc có Mộc / Thủy / Hỏa Vương Tri Thù.
- NPC vào phó bản đứng ở map phái, khớp toạ độ GAuto: Huyền Chứng (Thiếu Lâm 98,145), Trương Toàn Tường (Cái Bang 95,120), Thạc Cang (Minh Giáo 95,161), Tiêu Thiên Dật (Võ Đang 100,181), Hộ tự trưởng lão (Thiên Long 99,142), Công Dã Tử Trưởng (Tiêu Dao 44,125), Liễu Tam Muội (Nga My 94,147), Thiên Toàn Tử (Tinh Túc 100,143), Đặng Bà (Thiên Sơn 96,148).
- Bỏ các điểm GAuto không có trên Kiếm Long: map 521 (Đường Gia Bảo; trên KL 521 là "Lôi đài"), 1101, 195 (Mộ Dung, không có NPC vào).
- Ác Tặc: các điểm GAuto nằm ở map 48, trên Kiếm Long là "Dã ngoại trại phỉ". Tiên nhân chỉ lộ không có cổng hay NPC vào map này.

**`lua/modules/mod_ac_tac_ac_ba.lua`** (viết lại, "ATAB-2"):
- Trong phó bản:
  - Nhận ra phó bản qua id 182–190, id GAuto 139–147, hoặc tên scene trùng tên map phái.
  - Tuần tra 3 điểm quái của Kiếm Long, mỗi điểm bật auto-train DwellMs. Phái nào không có điểm KL thì lấy điểm ATAB của GAuto cho phái đó.
- Ngoài phó bản:
  - Chọn phái của nhân vật theo `Player:GetData("MEMPAI")`, hoặc map phái đang đứng.
  - Đi liên map bằng sơ đồ Tiên nhân chỉ lộ tới NPC vào phó bản, xuống ngựa, mở hội thoại.
  - Bấm dòng theo script GAuto (`<phái>035`, ví dụ 9035), nếu không có thì dòng có chữ "ác bá" / "phó bản". Chờ đổi scene tối đa 12 s.
  - Không có dòng khớp: ghi các dòng hội thoại ra log, chờ 60 s rồi thử lại. Bấm rồi mà không vào được: chờ 30 s rồi thử lại.
- Ác Tặc: chỉ tuần tra khi đang ở map 48; ở ngoài thì đứng yên, trạng thái `ATAB_AT_CHUA_VAO_TRAI_PHI`. Bản cũ cố tìm đường tới map 48 nên kẹt lộ trình.
- Khi đang đứng đánh, trạng thái là `ATAB_*_DANH_TRAIN`, để GUI bật xoay kỹ năng F như Q bang.

**`lua/modules/mod_trung_ac.lua`** (mới, "TA-1 demo"):
- NPC: Phó Kiếp Sinh "Tận sức trừ ác", Đại Lý (50,175).
- Vòng làm:
  1. Chưa có Q: tới NPC (đi liên map bằng sơ đồ), bấm dòng có chữ "trừ ác" / "trừng ác" / "tận sức", rồi Nhận. Q mới xuất hiện trong sổ thì nhớ mã Q (Display 7).
  2. Đang làm: đọc `_INFOAIMx,y,scene` và tên mục tiêu `#R..#W` trong sổ Q. Định dạng này tôi đã xác nhận trên sổ Q của Kiếm Long, ví dụ `#{_INFOAIM275,49,2,Hoàng Mi Tăng}`. Tới điểm, đánh bằng module chung `KL3DUI.FightStep` (bán kính lấy từ tab Đánh quái, mặc định 15), bấm vào mục tiêu bằng `Player:TalkToNpc`, nhặt bọc.
  3. Q xong (biến 0 = 1): về NPC, bấm dòng tên Q, rồi Continue và Complete.
- Dừng (`TA_DUNG_*`) khi: nhận hụt 2 lần, Q thất bại, hoặc NPC không có dòng Trừng Ác. Khi dừng, các dòng hội thoại được ghi ra log.
- Sổ Q không có toạ độ (memo dạng `#{Mis_...}`): ghi memo ra log một lần rồi đứng yên.

**`kl3d_auto_main.lua`**:
- Thứ tự ưu tiên: Q bang > Thương nhân > Kỹ năng sống > **Trừng Ác** > Ác Tặc/Ác Bá.
- Trừng Ác và Ác Tặc/Ác Bá dùng sơ đồ Tiên nhân chỉ lộ (`UseKLGraph`) và ngựa khi đi xa (ô "Ngựa khi xa > N").

**`MainForm.cs`**:
- Bật ô "Trừng Ác (demo)": bỏ khỏi danh sách khoá; đổi chữ trên ô; dời ô "Lv28 - 40" sang x=158 cho đủ chỗ.
- Đổi chữ ô Ác Bá thành "Ác Bá (demo)". Khoá lưu .ini theo tên field nên đổi chữ không ảnh hưởng.
- Cập nhật tooltip Ác Tặc / Ác Bá / Trừng Ác.
- Thêm `TrungAc` vào cấu hình nhân vật và `AnyModuleOn`. Đẩy `ModTrungAc.Config.Enabled` / `BanKinh` xuống game. Nạp thêm `modules\mod_trung_ac.lua`.
- `TA_DUNG_*` thì bỏ tích Trừng Ác của đúng nhân vật đó (`StopTrungAc`).
- Xoay kỹ năng F bật khi trạng thái `TA_*` / `ATAB_*` có `_DANH_TRAIN`.

**Build**:
- Build GUI OK. Bản đang chạy đổi tên thành `bin\KL3DAuto.Gui.prev.exe`; bản prev cũ hơn chuyển ra thư mục tạm.
- **Cần tắt / mở lại Auto** để nạp exe và Lua mới.
- Core và Bridge không đổi. Không commit.

## 37. Quest Sư Môn (demo) + Kỳ Cuộc (demo), hàm nhiệm vụ dùng chung (06/12, Sandy)

Đây là mục 3 và 4 trong thứ tự ở `PHAN_TICH_NHIEM_VU.md`. Chưa thử chạy trên nhân vật.

Phần đã kiểm:
- Lua biên dịch trong game (io.open + loadstring).
- Thử các hàm đọc trong sandbox (setfenv), không chạy module trên nhân vật:
  - đọc sổ Q: 18 Q;
  - phái Nga My → map 15;
  - đọc điểm `_INFOAIM275,49,2` và mục tiêu "Hoàng Mi Tăng";
  - nhận scene 44 theo tên;
  - tìm đường 24 → 2.

**`lua/modules/kl_quest.lua`** (mới, `KLQuest`) gom các hàm dùng chung cho Q:
- `ReadMissions` (DataPool), `Snapshot` / `NewMission` (nhận ra Q vừa nhận), `ParseAim`, `Between` (bỏ khoảng trắng 2 đầu; memo KL có dạng "#R Hoàng Mi Tăng#W").
- Hàng đợi thao tác cách ~1 s.
- `TalkAt` / `TalkAtRaw`: đi liên map, xuống ngựa, tìm NPC qua Core, mở hội thoại.
- `ClickQuest`: chọn dòng theo tên Q hoặc theo nhóm từ khoá. `OptionsText`: ghi các dòng ra log.
- `Fight`: module đánh chung, bấm vào đúng mục tiêu bằng `Player:TalkToNpc`, nhặt bọc.
- `MySectMap` (MEMPAI → map phái), `InScene` (so id hoặc tên scene).

**`lua/modules/mod_su_mon.lua`** (mới, "SM-1 demo"):
- NPC giao Q theo phái, dữ liệu Tiên nhân chỉ lộ:
  - Tuệ Phương (Thiếu Lâm 96,82), Hồng Thông (Cái Bang 92,77), Lâm Nham (Minh Giáo 98,105)
  - Trương Trung Hành (Võ Đang 78,95), Bản Phàm (Thiên Long 95,88), Tần Quán (Tiêu Dao 119,152)
  - Mãnh Long (Nga My 95,86), Vương Ngạn (Tinh Túc 96,92), Phù Mẫn Nghi (Thiên Sơn 95,60)
- Nhận Q: bấm dòng theo thứ tự "sư môn" → "nhiệm vụ môn phái / nhiệm vụ phái" → "nhiệm vụ". Có cấp 2 thì bấm tiếp, rồi bấm Nhận.
  - Nhớ mã Q trong `ModSuMon.Mem`, giữ qua lần nạp lại file.
- Làm Q: đọc `_INFOAIM` trong sổ Q.
  - Q dạng đánh (có chữ cướp / tiêu diệt / đánh bại…), hoặc ở điểm không có NPC, hoặc nói 2 lần không xong: đánh quanh điểm.
  - Còn lại: nói với NPC ở điểm, bấm dòng tên Q, bấm hết các dòng (như iAuto), rồi Continue / Complete.
  - Không có toạ độ: ghi memo ra log một lần, đứng yên.
- Q xong: về NPC phái, bấm dòng tên Q, Continue, Complete.
- Dừng (`SM_DUNG_*`) khi: không rõ phái, nhận hụt 2 lần, Q thất bại, hoặc NPC không có dòng Q. Các dòng hội thoại được ghi ra log.
- Chưa làm: Q thu thập vật phẩm "tản mát" (bảng ItemNV của GAuto). Hiện các Q này đi theo nhánh đánh + nhặt bọc; nếu không xong thì cần log thật.

**`lua/modules/mod_ky_cuoc.lua`** (mới, "KC-1 demo"):
- Người tiếp dẫn kỳ cuộc: Vương Tích Tân (Lạc Dương 271,88), Trương Dịch Quốc (Tô Châu 174,147), Lưu Trọng Phủ (Đại Lý 274,95). Chọn NPC ở cùng thành, không thì NPC ít cổng nhất theo sơ đồ.
- Bấm dòng "kỳ cuộc / trân long", cấp 2 thì bấm thêm "tiến vào / vào". Chờ vào scene 44 tối đa 12 s.
- Không vào được: ghi dòng trước và sau khi bấm ra log, rồi DỪNG (`KC_DUNG_CHUA_VAO_DUOC`). Có thể do chưa tới giờ hoặc cần tổ đội; giờ mở và tổ đội chờ Sandy trả lời Q6.
- Trong scene 44: bật auto đánh quanh chỗ đứng, nhặt bọc.
- Bị đưa ra ngoài thì DỪNG (`KC_DUNG_DA_RA_KHOI_KY_CUOC`).

**`kl3d_auto_main.lua`**:
- Thứ tự ưu tiên: Q bang > Thương nhân > Kỹ năng sống > **Kỳ Cuộc** > Trừng Ác > **Sư Môn** > Ác Tặc/Ác Bá.
- Kỳ Cuộc và Sư Môn đi liên map theo sơ đồ Tiên nhân chỉ lộ.

**`mod_trung_ac.lua`**: `Between` bỏ khoảng trắng 2 đầu tên mục tiêu.

**`MainForm.cs`**:
- Bật ô "Quest Sư Môn (demo)" và "Kỳ Cuộc (demo)". Dời ô "Cầu Phúc" sang x=172 cho đủ chỗ. Thêm tooltip.
- Thêm `QSM`, `KyCuoc` vào cấu hình nhân vật và `AnyModuleOn`. Đẩy `Config.Enabled` / `BanKinh` xuống game.
- Nạp thêm `kl_quest.lua`, `mod_su_mon.lua`, `mod_ky_cuoc.lua`.
- `StopTrungAc` đổi thành `StopQuestBox` dùng chung: `TA_DUNG_*`, `SM_DUNG_*`, `KC_DUNG_*` bỏ tích đúng ô của đúng nhân vật.
- Xoay kỹ năng F khi trạng thái `SM_*` / `KC_*` có `_DANH_TRAIN`.

**Build**:
- Build GUI OK, đã chép vào `bin\KL3DAuto.Gui.exe`.
- **Cần tắt / mở lại Auto** để nạp.
- Core và Bridge không đổi. Không commit.

## 38. Tab Tiện ích làm lại theo GAutoFree (06/12, Sandy)

Sandy: "Check lại tiện ích, cần giống với GautoFree". Tab Tiện ích dựng lại theo thứ tự nhóm của tabTienIch trong GAutoFree. Nhóm có nút thu/mở giống GAutoFree (cao 19 khi thu).

| Nhóm | Đã làm | Tắt (lý do ghi ở tooltip) |
|---|---|---|
| Tự rao chat | Ô tự rao ở tiêu đề nhóm, đếm ngược lần rao tới, số lần đã rao. Nội dung nhiều dòng (gửi gộp 1 dòng), chọn kênh (Thế giới = `scene`, Gần = `near`; Bang/Liên Minh `guild`/`league` là demo), nút Gửi ngay, Xóa | "Lấy" (lấy chữ từ khung chat game), "Nội dung lưu" |
| Tùy chọn | Tự lên cấp tới level N (demo: đủ EXP thì gọi `AskLevelUp` của game, 30 s/lần), Ẩn/hiện cửa sổ game, hẹn giờ tắt máy (giờ:phút + nút Shutdown, tới giờ đếm ngược 60 s có nút Huỷ), Reset giờ online, Skill chạy nhanh (khinh công phái khi đi đường dài, `KL3DAuto.RunFast`), Tự bấm bảng đồng ý chuyển cảnh (đồng bộ với menu) | Mật khẩu cấp 2 (không lưu pass 2), tự ăn x2/x4, các mục GAuto chưa có hàm tương ứng |
| Tốc độ train | EXP/giờ, EXP đã nhận từ lúc Reset, tổng EXP, thời gian dự kiến lên cấp; chọn cách tính; nút Reset. Luôn tính cho nhân vật đang chọn (menu "Dự đoán tốc độ train" chỉ bật/tắt chữ ở thanh trạng thái) | |
| Về thành | Chọn thành quay về: Lạc Dương / Tô Châu / Đại Lý (thay hằng số cũ = Lạc Dương) | Lâu Lan / Phụng Minh / Thúc Hà (Kiếm Long chưa mở) |
| Hỗ trợ tổ đội | | Toàn bộ tắt, chờ Sandy chọn cách tự nhận mời tổ đội |
| Sau khi chết | Giữ như cũ | |
| Khác (LinhNXAuto) | Thư mục game, đồng bộ, bảng mã (các ô cũ của tab) | |

Bỏ hẳn: "Quảng bá GAuto", "VIP PM", "Support" (của riêng GAuto).

Mã:
- `MainForm.cs`:
  - BuildTabTienIch viết lại.
  - Thêm TiGroup, TiRelayout, ChatChannel, SendChatNow, ToggleShutdownAt, UpdateTienIchLabels và ComboIdx.
  - Cấu hình theo nhân vật: ChatChannel, TuUpLevel, UpLevel, ChayNhanh, VeThanhCity.
  - ShutdownCountdown(why).
  - Bỏ hằng VeThanhMapId.
  - Ô Ẩn/hiện game không lưu vào .ini (trạng thái thật ở acc.GameHidden).
- `AccountContext.cs`: OnlineSince, TrainResetAt, ExpGainReset, ExpGainTotal, NeedExp, CurExp, ChatCount, Level, LevelUpAt.
- `kl3d_auto_main.lua`: các nhánh module dùng `UseRunFast = KL3DAuto.RunFast`.

Build GUI OK, đã chép vào `bin\KL3DAuto.Gui.exe`. Cần tắt và mở lại Auto. Không đụng KL3DAuto.ini. Không commit.

## 39. Tab Nhiệm vụ: đối chiếu với GAutoFree, làm các mục còn thiếu (06/12, Sandy)

Sandy: "Check các mục trên với các auto, mục nào chưa tiến hành làm thì tham chiếu và tiêm chính xác".

Cách đối chiếu:
- Đọc chuỗi và lời gọi trong từng hàm `NhiemVu*` của GAutoFree (`GAuto_Auto_None.exe`, chỉ đọc IL, không chạy). Công cụ là StrDump ở scratchpad.
- Đọc chú thích tooltip `lang*` của GAutoFree.
- So với NPC và scene trong Tiên nhân chỉ lộ của Kiếm Long.

| Mục | GAutoFree làm gì | Kiếm Long | Kết quả |
|---|---|---|---|
| Linh Thú | "tìm Linh Thú để vào đánh", đếm vòng Dã Trư | Dã Trư ở Nha Môn 112 (127,254). Nha Môn không có cổng, vào qua Thân Tình "Người chỉ đạo Trân Thú" ở Đại Lý (256,127) | **Làm (demo)**: `mod_linh_thu.lua` |
| Lv28-40 | Chính tuyến chia 3 phần: đánh cờ, Ác tặc, Ác bá (1 mình) | Có Kỳ Cuộc, Ác Tặc, Ác Bá | **Làm (demo)**: `mod_chinh_tuyen.lua`. Đọc sổ Q rồi gọi Kỳ Cuộc / Ác Bá, hoặc đánh tại điểm Q; Q xong thì về điểm trả |
| Mở Tàng Bảo Đồ | Dùng bản đồ, tới chỗ đào, đánh quái, nhặt chìa khóa | Có Bảo Tàng Động. Chưa biết server có rơi bản đồ không | **Làm (demo)**: `mod_tang_bao_do.lua`. Đọc toạ độ trong mô tả vật phẩm (`act:GetDesc()`, đã thử trong game), dùng vật phẩm, đánh 40 s, nhặt |
| Xây Dựng | Q bang "tìm thủ lĩnh... đoạt lại" | Q bang 8 chữ có sẵn | **Làm**: ô Xây Dựng = Q bang chỉ chữ Xây Dựng |
| Cầu Phúc | Thả quả cầu chúc phúc, đi lại gần, nhặt bọc | Kỳ Phúc Thiên Quan, Đại Lý (180,180) | **Làm (demo)**: `mod_cau_phuc.lua` |
| Q1 / Q2 Tô Châu | Q1 là Tiền Hoành Vũ; Q2 lùa 80 gấu và đánh boss; tổ đội | Tô Châu có Tiền Hoành Vũ (62,162) và Hoa Kiếm Vũ (251,108), chức danh "Nhiệm vụ liên hoàn phó bản" | **Làm (demo)**: `mod_q12_to_chau.lua`, phần nhận và vào; phó bản thì auto đánh, Q thì theo điểm. Phần mua giờ / gia hạn GG không làm |
| Luyện Kim | Q bang, nộp nguyên liệu | Không thấy NPC (thành bang không có trong Tiên nhân chỉ lộ) | Khóa, tooltip ghi lý do |
| Tàng Kinh Các | Tìm "Thiếu Lâm Vân Du Võ Tăng" để vào, đánh Ác Tăng | Không có Võ Tăng. Scene 183/185 là phó bản môn phái | Khóa |
| YTO | Thái Hồ, khinh công lên tàu, đánh Mộ Dung Phục | Scene 37/69 chỉ có tên, không có cổng hay NPC | Khóa |
| PHLM | Phụng Hoàng Cổ Thành, Mô Kim Hiệu Úy | Không có | Khóa |
| PMP / LL Tầm Bảo | Lâu Lan | Lâu Lan 186 là phó bản phái, NPC tầm bảo nằm ở scene lạ | Khóa |
| Tụ Bảo Bồn, Bách Hoa Duyên, Tu Dưỡng Con, Cầu Nguyện, Đoạt Bảo Rương | | Không có NPC | Khóa |

Mã:
- `kl_quest.lua` thêm các hàm:
  - `EnterVia`: tới NPC, bấm dòng cấp 1 và cấp 2, Nhận, chờ vào. Không vào được thì ghi các dòng ra log.
  - `FindBagItem` / `UseBagItem`: dùng vật phẩm bằng hàm dùng vật phẩm của game.
  - `FollowAim`: theo điểm trong sổ Q, nói với NPC hoặc đánh, rồi trả.
- `mod_ky_cuoc.lua`, `mod_ac_tac_ac_ba.lua`: `Step(nowMs, force)` để Lv28-40 gọi được khi ô của chúng không tích.
- `kl3d_auto_main.lua`: thứ tự ưu tiên … > Sư Môn > Lv28-40 > Q1/Q2 > Cầu Phúc > Linh Thú > Tàng Bảo Đồ > Ác Tặc/Ác Bá.
- `MainForm.cs`:
  - Mở 7 ô. Ô khóa có tooltip ghi lý do theo GAutoFree.
  - Cấu hình theo nhân vật: LinhThu, TanThu, BTD, XayDung, CauPhuc, Q1, Q2.
  - Module báo `LT_/CP_/BTD_/CT_/Q12_DUNG_*` thì bỏ tích ô đó. Q bang dừng thì bỏ tích cả ô Xây Dựng.
  - Cột trạng thái `*_DANH_TRAIN` bật xoay skill.
  - "Cầu Nguyện" dời sang x=290 để không đè chữ "Cầu Phúc (demo)".

Kiểm tra:
- Biên dịch Lua trong game (io.open + loadstring): 9 file OK.
- Thử trong sandbox: đọc sổ Q OK (18 Q, chưa có Q đánh cờ / ác tặc / ác bá). Mô tả vật phẩm đọc được bằng `act:GetDesc()`.
- Chưa chạy thật trên nhân vật nào.

Build GUI OK, đã chép vào `bin\KL3DAuto.Gui.exe`. Cần tắt và mở lại Auto. Không đụng KL3DAuto.ini. Không commit.

## 40. Q bang không đi nhận Q: sửa đường vào thành bang (06/12, Sandy "rà lại cảnh Q bang, hiện chưa đi nhận Q")

Nguyên nhân (đọc trong game, 2 nhân vật đang mở; Q bang đang tắt):
- Nhân vật chưa có Q bang thì module phải vào thành bang qua NPC bang. Bảng `GATE` dùng **toạ độ TLBB trước** (Lạc Dương 237,236; Tô Châu 322,264; Đại Lý 179,121). Trên Kiếm Long không có NPC bang ở đó.
- Không thấy "Phạm Thuần Nhân", module lại nói với **NPC bất kỳ** trong 6 ô. Hộp mở nhưng không có dòng "Vào thành", nên nó đóng hộp và lặp lại mãi. Nó chỉ đổi sang toạ độ dự phòng khi hoàn toàn không có NPC nào, nên không bao giờ tới đúng NPC.
- Tiên nhân chỉ lộ của Kiếm Long khớp bộ toạ độ "máy chủ loại 2" của iAuto (`Class106.cs:41819`): Lạc Dương (140,95) Phạm Thuần Nhân "Quản lý bang hội", Tô Châu (224,184) Phạm Thuần Tuý, Đại Lý (182,118) Phạm Thuần Lễ.

Sửa `lua/modules/mod_q_bang.lua` (QB-3):
- `GATE`: toạ độ Kiếm Long trước, TLBB làm dự phòng.
- `GoCity`: chỉ nói với NPC đúng tên. Không thấy thì ghi NPC quanh điểm và đổi toạ độ. Hộp mở mà không có dòng vào thành thì ghi các dòng hội thoại. Thất bại 4 lần thì dừng `QB_DUNG_KHONG_VAO_DUOC_THANH_BANG` thay vì lặp mãi.
- Map ngoài 3 thành: về thành gần theo vùng (`HOME_OF`: vùng Đại Lý 24–29 → Đại Lý, vùng Tô Châu 4, 30–33 → Tô Châu, còn lại → Lạc Dương).
- Dòng vào thành nhận thêm: "về thành bang", "về bang", "đến thành bang", "dịch chuyển".
- NPC giao Q của chữ (toạ độ iAuto) không thấy: ghi NPC trong 40 ô rồi dừng `QB_DUNG_KHONG_THAY_NPC_GIAO_Q_<chữ>`, thay vì chờ 60 s, đếm "nhận hụt" và bỏ chữ.
- Hàng đợi: lúc đang chạy tới NPC không tính vào giới hạn chờ 60 s (giới hạn riêng 4 phút).

Kiểm tra: biên dịch Lua trong game (`loadstring`) OK. **Chưa chạy thật**: toạ độ NPC 8 chữ trong thành bang và tên dòng "Vào thành" của Kiếm Long vẫn là dữ liệu iAuto; nếu sai thì log `Q bang: ... NPC quanh ...` / `... các dòng hội thoại ...` sẽ cho dữ liệu đúng để chỉnh.
Cần tắt và mở lại Auto để nạp. Không đụng GUI, Core, KL3DAuto.ini.

## 41. Q bang: đi tới toạ độ Q qua dịch trạm 3 thành, ra khỏi thành bang, dùng phù (06/12, Sandy "Q có tọa độ khi bấm vào sẽ tới tận nơi; về bang nhận trả Q đi qua 1 trong 3 thành, dùng NPC dịch trạm, trừ khi là thương nhân; ưu tiên dùng phù")

Ví dụ Sandy: đang ở Lạc Dương, Q "Sơn Việt Tư Tế [120,71]" (Mai Lĩnh) → tìm tới NPC dịch trạm sang Tô Châu rồi chạy tiếp.

Dữ liệu (Tiên nhân chỉ lộ, `bin\kl_map_graph_raw.txt`, chức danh "Ông chủ dịch trạm"):
- Lạc Dương: Xa Truyền Nghĩa (120,196), Ngô Đức Xương (139,182)
- Tô Châu: Xa Truyền An (240,158), Lý Thừa Phong (111,160). Bỏ Đặng Mậu (dịch trạm Thiết Tượng Phố).
- Đại Lý: Xa Truyền Chí (250,103), Thôi Phùng Cửu (241,137)
- Ông nào đi thành nào: **chưa xác nhận**, Auto tự thử (dưới đây).

`lua/gauto_adapter.lua`:
- `GAutoAdapter.DICH_TRAM`, `CITY_NAME`; `GetEdges` thêm 6 cạnh `dt` giữa 0/1/2 khi `Config.UseDichTram` và **không phải thương nhân** (`IsTrader()` = có Ngân phiếu 40002000 trong túi, đọc tối đa 1 lần/3 s). Cạnh `dt` đặt sau cổng Tiên nhân chỉ lộ: cùng số bước thì ưu tiên cổng.
- `UseDichTram`: chạy tới ông gần nhất (hoặc ông lần trước đi được), xuống ngựa, nói chuyện, bấm dòng có tên thành đích (có thể qua 1–2 menu "dịch trạm / đi xe / vận chuyển…"), `DoConfirm`, chờ đổi map 10 s. Không có dòng → log các dòng hội thoại, thử ông kia; cả 2 hỏng → bỏ cạnh đó, BFS lại qua cổng. Đi được thì nhớ ông đó (`_dt.good`). Mở lại Auto thì thử lại cạnh từng hỏng.
- `LeaveScene` (móc cho module): MoveTo khác map gọi trước khi tìm đường. Q bang dùng để ra khỏi thành bang.
- Phù: bảng `GAutoAdapter.PHU` ({ name, to = scene | "BANG" }), **đang trống, chờ Sandy cho tên phù**. `TryPhu` dùng phù khi nó rút ngắn đường ≥ 2 bước; `UsePhuTo(to)` cho module gọi; dùng 12 s không đổi map thì bỏ phù đó 5 phút. Thương nhân không dùng phù.
- Kiểm tra offline (lua5.1, sơ đồ thật): Lạc Dương→Mai Lĩnh = 0→1 (dịch trạm)→30→32→33 (trước: 6 cổng qua Tung Sơn, Thái Hồ); Tô Châu→Nhĩ Hải = 1→2 (dịch trạm)→24; Mai Lĩnh→Lạc Dương = 33→32→30→1→0 (dịch trạm).

`lua/modules/mod_q_bang.lua` (QB-6):
- `NearestCity`: về bang qua thành ít bước nhất (đã tính dịch trạm), thay cho bảng vùng `HOME_OF` (chỉ còn dùng khi hoà).
- `CityToward` + `ExitCity`: ở thành bang mà Q ở map khác → ra thành chính gần đích nhất. Trước đây **không có bước ra thành bang** (sơ đồ không có thành bang nên MoveTo báo không có đường). Thứ tự: phù → NPC `ModQBang.CITY_EXIT` (chưa biết, để trống) → NPC tên "Phạm Thuần…/quản lý bang/dịch chuyển" → NPC gần điểm vào thành ≤ 25 ô. Bấm dòng có tên thành muốn tới, không có thì thành chính bất kỳ, hoặc mở menu "rời thành / trở về / dịch chuyển". Không ra được → dừng `QB_DUNG_KHONG_RA_DUOC_THANH_BANG` kèm log NPC + dòng hội thoại. **DEMO**: NPC ra thành của Kiếm Long chưa xác nhận.
- `GoCity`: dùng phù `to = "BANG"` trước nếu có.
- Bước trong hàng đợi đang đi liên map trả `MOVE` (trước trả `WAIT`, bị cắt sau 60 s); giới hạn chạy tới NPC nâng 4 → 12 phút.
- Cấu hình: `C.DichTram`, `C.DungPhu` (mặc định bật; chưa có ô GUI).

`lua/kl3d_auto_main.lua`: Q bang bật `UseDichTram`/`UsePhu` theo cấu hình; module khác tắt.

Đường đi: hội thoại dịch trạm/ra thành dùng hàm game qua Lua (`Player:TalkToNpc`, `QuestFrameOptionClicked`) như các bước NPC khác của Q bang, vì Core chưa dò hàm C++ gửi lựa chọn hội thoại.
Kiểm tra: `luac -p` OK 3 file. **Chưa kiểm tra biên dịch trong game, chưa chạy thật.** Lua tự nạp lại khi file đổi. Không đụng GUI, Core, KL3DAuto.ini. Không commit.

### 41b. QB-7 theo trả lời của Sandy (06/12 21:55)
- Dịch trạm đúng ông: Lạc Dương **Ngô Đức Xương** (139,182), Tô Châu **Lý Thừa Phong** (111,160), Đại Lý **Thôi Phùng Cửu** (241,137). Dòng "Thành Thị - X": chọn dòng ngắn nhất có tên thành, bỏ "Thiết Tượng Phô", "Cửu Châu Thương Hộ", "môn phái".
- **Xa phu** (Xa Truyền Nghĩa / An / Chí: map xa, tốn tiền): tuỳ chọn `ModQBang.Config.XaPhu` (mặc định tắt, **chưa có ô GUI**). Bật thì ở thành chính, đường còn ≥ 3 bước, Auto đọc hội thoại xa phu 1 lần, dòng có tên map trong sơ đồ thành cạnh `xp` (đặt sau cổng và dịch trạm). Log "Xa phu ... di duoc map ... | cac dong: ..." để điền tay `GAutoAdapter.XA_PHU_DEST` nếu cần.
- **Thương nhân**: ngoài Ngân phiếu, xem buff "Thương Nhân" (`Player:GetBuffNumber` / `GetBuffToolTipsByIndex` / `GetBuffIconNameByIndex`). Log khi vào/ra trạng thái. Chưa thử trong game xem buff đọc được không.
- **Ra thành bang**: Trịnh Vô Danh (chữ Nha) → "Trở về thành thị" → thành gần đích nhất. Toạ độ lấy theo danh sách NPC trong map. Bấm menu theo thứ tự từ khoá để không bấm nhầm "Xây dựng thành thị". Trịnh Vô Danh cũng là NPC giao Q Xây Dựng / Nghiên Cứu (`npc` của 2 chữ này).
- `TalkAt`: cùng map mà NPC đúng tên không ở toạ độ ghi sẵn thì tìm theo tên trong cả map rồi đi tới.
- **Đường của game làm dự phòng** (`Config.GameRouteFallback`, Q bang bật qua `C.DuongGame`): lộ trình Auto kẹt (lần 4) hoặc không có đường thì gọi `AutoRunToTarget(x,y,scene)` của game (như bấm toạ độ Q); đổi map là quay lại lộ trình Auto; đứng yên ~13 s hoặc 5 phút cùng map thì thôi, báo `KET_LO_TRINH`.
- Định Vị Phù: để sau (Sandy); bảng `PHU` vẫn trống.
- `luac -p` OK; lộ trình offline như 41. Chưa chạy thật.

### 41c. Sửa "tích Q bang không có gì xảy ra" (nghi) + NPC môn phái (06/12 22:04–22:22, Sandy)
- Nghi nguyên nhân: QB-7 gọi `Player:GetBuffNumber/GetBuffToolTipsByIndex` mỗi nhịp (kiểm tra buff Thương Nhân), hàm chưa thử, có thể làm sập lệnh Lua. Bọc bằng file đánh dấu `%TEMP%\kl3d_buff_guard.txt` (B trước, X sau): lần nào sập thì tự tắt kiểm tra buff, chỉ xem Ngân phiếu. Chưa có log xác nhận.
- Sửa lỗi: cạnh xa phu `xp` trước đây không được xử lý trong MoveTo (chỉ `dt`), nay dùng chung `UseDichTram`.
- NPC vận chuyển 9 môn phái (Tiên nhân chỉ lộ; ảnh Ô Lão Đại có "Thành Thị - Đại Lý / Lạc Dương / Tô Châu"): cạnh `mp` môn phái → 3 thành. Chiều thành → môn phái: dịch trạm, menu "Đi đến các môn phái" rồi dòng có tên phái (`MON_PHAI[].short`, đoán: Thiếu Lâm, Cái Bang, Minh Giáo, Võ Đang, Thiên Long, Tiêu Dao, Nga My, Tinh Túc, Thiên Sơn); sai thì log các dòng và bỏ cạnh.
- Ví dụ offline: Thiên Sơn → Mai Lĩnh = 17→1 (NPC phái)→30→32→33; Lạc Dương → Thiếu Lâm = 0→9 (dịch trạm); Nga My → Nhĩ Hải = 15→2→24.

### 41d. Log 22:24 (Sandy "đọc file loidulieu để fix")
- Q bang đã chạy (QB-7 nạp OK): Q Xây Dựng ở Mai Lĩnh (230,250); lộ trình Thiên Sơn →(Ô Lão Đại)→ Tô Châu → Tây Hồ → Võ Di → Mai Lĩnh đúng như thiết kế.
- Lỗi 1: nhân vật đứng yên ở Thiên Sơn (150,200) khi chạy tới Ô Lão Đại (90,120), kẹt 3 lần (bản cũ 22:23 cũng kẹt đúng chỗ này khi đi cổng). Sửa `Detour`: kẹt lần 1 đi từng đoạn 15 ô thẳng về đích (trước: gửi lại cùng lệnh), lần 2–3 lệch trái/phải; áp cho cả đi trong map, tới cổng, tới NPC dịch trạm. Kẹt lần 4 tới NPC → bỏ cạnh, đi cổng; cổng cũng kẹt → thử đường của game.
- Lỗi 2: log tên NPC/map bị vỡ chữ ("ÃỢ LÃặo...") vì ghi chữ UTF-8 thẳng vào log (GUI đọc VISCII). Thêm `GN()` đổi sang mã game cho mọi tên trong log của gauto_adapter.

### 41e. Ngựa khi đánh Q (06/12 22:29, Sandy "tới nơi chưa tự xuống ngựa để đánh quái, đánh xong chạy tới điểm tiếp theo cũng không lên ngựa lại")
- `mod_q_bang.lua` `Fight`: vào bán kính đánh mà đang cưỡi => tắt auto đánh, xuống ngựa, xong mới gọi FightStep (trước: FightStep bật auto đánh ngay rồi mới xuống ngựa, game đang đánh nên hay hỏng). Rời bãi thì tắt auto đánh.
- `gauto_adapter.lua` `Ride(true)`: tắt auto đánh trước khi gọi ngựa; gọi hỏng 2 lần thì chỉ đi bộ 30 s (trước 2 phút).
- Lên ngựa lại vẫn theo ô "Ngựa khi xa > 25" (cả 2 nhân vật đang bật): điểm tiếp theo cùng map gần hơn 25 ô thì đi bộ; khác map luôn gọi ngựa.

### 41f. Log 22:25–22:32: không qua được NPC dịch trạm (Sandy "hiện không dịch chuyển qua các NPC được")
- Tốt: Thiên Sơn kẹt 4 lần → bỏ Ô Lão Đại → cổng kẹt → **đường của game** đưa sang Tô Châu (22:25:49), rồi đi tiếp Tây Hồ → Võ Di → Mai Lĩnh, đánh Lưu Khấu, Q chuyển sang "Nhuế Phúc Tường" Lạc Dương; lộ trình về Tô Châu → dịch trạm Lý Thừa Phong (111,160) → Lạc Dương đúng.
- Lỗi: tới Lý Thừa Phong thì "Xuong ngua => loi: khong bam duoc ky nang thu cuoi (KHONG_THAY_NUT)" ở ZzHàNhizZ, sau đó không có dòng hội thoại nào (không mở được hội thoại khi đang cưỡi). Lúc 22:28 tới bãi cũng không xuống ngựa được vì lỗi này.
- Sửa:
  - `kl3d_ui_helpers.lua` `MountButton`: tìm nút kỹ năng thú cưỡi trong 60 ô (trước 20).
  - `gauto_adapter.lua` `Ride(false)`: không bấm được nút thì gỡ buff cưỡi (icon "Ride"/"ThaiIcons") bằng `Player:DispelBuffByIndex` như iAuto; gọi hàm buff có bảo vệ B/X (`%TEMP%\kl3d_buff_guard.txt`), sập 1 lần thì tự tắt.
  - Log từng bước dịch trạm khi đổi ("Dich tram dt1>0: DT_MO_OK / DT_CHO_HOI_THOAI / ...") vì bước này chạy trong hàng đợi Q bang nên trước không thấy trên log.

### 41g. Sandy 22:36: NPC dịch chuyển không cần xuống ngựa; chỉ ô Thương nhân mới bỏ qua dịch trạm
- Bỏ bước xuống ngựa trước khi nói với NPC dịch trạm / xa phu / NPC môn phái (`UseDichTram`), NPC ra thành bang (`ExitCity`) và NPC vào thành bang (`GoCity`). NPC giao Q và bãi đánh vẫn xuống ngựa.
- `IsTrader()` = chỉ khi tích ô Thương nhân (`ModThuongNhan.Config.Enabled`). Bỏ kiểm tra buff Thương Nhân và Ngân phiếu.

### 41h. Log 22:36 (trước 41g): xuống ngựa ở Lý Thừa Phong xong MoveTo lại gọi ngựa ngay
- Log: gỡ buff cưỡi OK ("RideHeader2_3") → "DT_MO_OK" (đã gửi nói chuyện) → 7 s sau "Len ngua" (MoveTo khác map luôn gọi ngựa trước) → hội thoại không mở. Lên ngựa của ZzHàNhizZ hỏng vì không có nút kỹ năng thú cưỡi (KHONG_THAY_NUT).
- Sửa `MoveTo`: không gọi ngựa khi hội thoại NPC đang mở hoặc khi cách NPC dịch chuyển của bước kế ≤ 12 ô. `UseDichTram`: nói 4 lần mà hội thoại không mở thì ghi log (kèm sid NPC) và bỏ NPC đó.

### 41i. Sandy 22:40 "có mở hội thoại, xong lại đóng" ở dịch trạm
- Nguyên nhân: `TalkAt` (bước "nói với NPC Q" trong hàng đợi Q bang) coi BẤT KỲ hộp hội thoại nào đang mở là của NPC Q. Đi tới Nhuế Phúc Tường (Lạc Dương) qua dịch trạm Lý Thừa Phong: MoveTo mở hộp dịch trạm, nhịp sau hàng đợi tưởng là hộp của Nhuế Phúc Tường, bấm dòng Q rồi đóng hộp, lặp lại.
- Sửa `mod_q_bang.lua` `TalkAt`: chỉ coi là "OPEN" khi đã đứng ở chỗ NPC Q; đang đi thì để MoveTo xử lý hộp dịch trạm.
- `gauto_adapter.lua`: nạp lại thì xoá trạng thái log dịch trạm cũ để dòng "Dich tram ..." luôn được ghi.

### 41j. Log 22:40–22:43: nói với Lý Thừa Phong 4 lần "không mở được hội thoại" (Sandy: hộp có mở rồi đóng; bấm tay thì đi luôn, không xác nhận)
- Nguyên nhân: `NpcDialogOpen()` (xem khung Quest_Env) báo hộp chưa mở dù hộp đã hiện; Auto nói lại lần nữa => hộp đóng.
- Sửa `UseDichTram`: đã nói thì chờ tối đa 8 s, không nói lại; trong lúc đó danh sách dòng của game có dòng là coi như hộp đang mở và đọc dòng (log "Dich tram: hop hoi thoai mo nhung khung Quest_Env bao an").
- `GetEdges`: bỏ cổng NPC của dữ liệu GAuto (TLBB) ở 3 thành chính khi dùng sơ đồ Kiếm Long (log: sau khi bỏ dịch trạm Auto chạy tới "xa phu (318,224)" Tô Châu không có thật).

### 41k. Sandy 22:49 "chạy trả nhiệm vụ thì cứ lên ngựa"
- `kl3d_auto_main.lua`: Q bang gọi ngựa cho mọi quãng chạy > 8 ô (trước: theo ô "Ngựa khi xa > 25" của Khai khoáng). Tắt bằng `ModQBang.Config.LuonCuoi = false`.
- `mod_q_bang.lua` `TalkAt`: nói với NPC nhận/trả Q không xuống ngựa nữa. Chỉ xuống ngựa khi đánh quái.
- Lưu ý: 41i/41j trước đó chép vào máy bị dính bản cũ (công cụ chép đọc file quá sớm); đã chép lại 22:47 và kiểm tra kích thước file.

### 41l. Q bang: bước trả Q dùng chung cho mọi NPC (06/12 22:5x)
- Sandy: "đã bấm vào NPC rồi => còn bước trả nhiệm vụ", "đồng bộ với tất cả các NPC q bang khác".
- Bản cũ trả Q bấm mù (tên Q -> loại 1 -> Continue -> Complete, mỗi bước 1 s, không kiểm tra, không log).
- Mới: `TurnIn(chu)` trong mod_q_bang.lua, dùng cho cả Cycle (7 chữ) và Quốc Phòng:
  ghi các dòng hội thoại, bấm dòng Q, Continue(cont), Complete(0), Complete(1), Complete(), DoConfirm;
  xem sổ Q mỗi giây, Q hết cờ XONG / rời sổ => trả xong rồi nói lại để nhận Q mới; chưa được thì nói lại NPC, tối đa 25 s rồi ghi log.
- Lần đầu ghi tên hàm Quest*/Mission* của game và khung *_Env đang hiện (để dò nếu Kiếm Long dùng hàm khác).
- ClickName: ưu tiên dòng có "nhiệm vụ" (ảnh Trịnh Vô Danh: "Xây dựng nhiệm vụ" vs "Xây dựng thành thị"), bỏ dòng có "thành thị".
- QB_VER = QB-8.

### 41m. Đi trong cùng map khi kẹt: xoay vòng 6 cách + log (06/12 23:0x)
- Log 22:58-23:01: thành bang 295 kẹt ở (166,91) -> Trịnh Vô Danh (100,55) 74 lần, đi vòng lần 1-3 cũng đứng yên => lệnh chạy không có tác dụng (nghi thành bang không nằm trong dữ liệu tìm đường liên map nên AutoRunToTarget(x,y,scene) bị bỏ qua).
- gauto_adapter.lua MoveTo (cùng map): mỗi lần kẹt thử lần lượt (1) AutoRunToTarget(x,y) 2 tham số, (2) đoạn 15 ô 2 tham số, (3) đoạn 15 ô có scene, (4) chữ L (đích x, đang y), (5) chữ L (đang x, đích y), (6) lùi 10 ô; lặp lại.
- Ghi log "thu cach k: AutoRunToTarget(...) => ok/loi" và có hộp hội thoại đang mở hay không (từ lần 2 thì đóng hộp).
- Sau khi đã thử cách 1 thì các lệnh chạy sau tới cùng đích dùng 2 tham số.

### 41n. Thành bang: đổi hệ số toạ độ (06/12 23:0x) - nguyên nhân thật của "tới nơi mà không bấm NPC"
- Sandy 23:03: nhân vật ĐÃ đứng đúng chỗ Trịnh Vô Danh nhưng không bấm NPC. Log báo "kẹt tại (166,91) -> (100,55)": 166/100 = 91/55 ≈ 1.66.
  Ở thành bang 295 (Nhạn môn 4) game hiện toạ độ và AutoRunToTarget dùng đơn vị = vị trí/1.6/1.66, còn Auto đọc vị trí/1.6 => tưởng chưa tới, không bao giờ nói chuyện NPC.
- kl3d_ui_helpers.lua: KL3DUI.SCENE_SCALE / SceneScale / RawToMap / MapToRaw. GetPos, NpcFind (vào/ra), bọc (LootBoxStep) đổi theo hệ số map. Mặc định 1, scene 295 = 1.66.
- mod_q_bang.lua: SceneScaleHook = 1.66 cho mọi scene thành bang (InCity) => đồng bộ mọi NPC chữ; NpcAnywhere / LogNpcsNear / ListNpcs đổi toạ độ Core theo hệ số.
- gauto_adapter.lua MoveTo: kẹt lần 2+ mà vị trí/đích cùng tỉ lệ (lệch < 3%) thì tự học hệ số map đó, ghi log "Hoc he so toa do map ...".
- Cách xoay vòng 6 kiểu chạy ở 41m vẫn giữ (chỉ dùng khi kẹt thật).

### 41o. Q bang: ghi sổ Q + dòng hội thoại sau khi bấm dòng Q (06/12 23:1x)
- Log 23:06 (sau 41n): hết "kẹt" (đã tới đúng chỗ Trịnh Vô Danh) nhưng trạng thái là QB_XayDung_NHAN = Auto KHÔNG thấy Q Xây dựng trong sổ, nên đi nhánh nhận Q chứ không trả Q.
- ReadMissions: ghi "so Q (Num=.., doc duoc ..): idx:mã:XONG/-:tên | ..." mỗi khi sổ thay đổi, để biết tên/mã Q bang thật và đọc sổ có đúng không.
- Cycle: sau khi bấm dòng Q ghi các dòng hội thoại; nhánh không thấy Q vẫn thử Tiếp / Hoàn thành trước khi Nhận.

### 41p. Q bang: nhớ thành bang khi bật lại Auto (06/12 23:2x)
- Log 23:19 (Sandy): sổ Q đọc đúng (8 Q, không có Q bang) => nhận Q là đúng, nhưng trạng thái QB_XayDung_VE_VE_THANH_NO_PATH.
  Nguyên nhân: bật lại Auto thì State bị xoá mất cityScene => đứng trong thành bang 295 mà InCity() = false, nên đi "về thành" từ 295 (không có đường) và hệ số toạ độ 1.66 (41n) cũng không áp dụng => nhân vật đứng yên.
- mod_q_bang.lua: ModQBang.CITY_SCENES (ngoài State, mặc định {295}), thêm scene mỗi lần vào thành; InCity nhận cả ID thành bang mình/bạn ở cấu hình Thương nhân.
- Log nói chuyện NPC (tên, sid, toạ độ, kết quả); bỏ gọi DataPool:GetPlayerMission_Num() không tham số.

### 41q. Q bang: không bấm mù dòng chức năng thành + log từng bước hàng đợi (06/12 23:2x)
- Log 23:21: 23:21:19 đang ở thành bang 295 đi nhận Q, 15 s sau đã ở Lạc Dương (138,92). Nghi bước "bấm dòng loại 1" mù (iAuto/TLBB) trúng "Trở về thành thị" của Trịnh Vô Danh.
- ClickKind / ClickAllKind / ClickAll bỏ qua dòng có "thành thị", "trở về", "rời khỏi", "rời bang", "giải tán", "cống hiến", "tin nhắn", "thương nghiệp", "thăng cấp".
- RunQueue ghi "Q bang: buoc i/n=kết quả [di toi x,y map s trạng thái | o NPC x,y]" mỗi khi đổi, để biết đứng ở bước nào.

### 41r. Sửa 41n: chỉ đổi hệ số cho vị trí nhân vật, không đổi toạ độ NPC của Core (06/12 23:2x)
- Log 23:26: bước 1 chạy qua lại giữa (100,55) và (60,32). (60,32) = toạ độ Trịnh Vô Danh từ Core chia 1.66 => toạ độ NPC của Core (KL3D_FindNpc / KL3D_ListNpcs / bọc) ĐÃ đúng đơn vị game hiện; chỉ Player:GetPos() ở thành bang là lớn hơn 1.66 lần.
- kl3d_ui_helpers.lua: NpcFind và LootBoxStep trả lại toạ độ Core như cũ; GetPos vẫn đổi hệ số. mod_q_bang.lua: NpcAnywhere / LogNpcsNear / ListNpcs dùng toạ độ Core như cũ.

### 41s. Ra thành bang: dòng "Trở về thành thị" là mã chuỗi #{BHCS_090226_10} (06/12 23:3x)
- Log 23:28: ĐÃ NHẬN được Q Xây dựng (600036, đi Đại Lý gặp Tiểu Thoa 248,172) - chạy tới, mở hội thoại, nhận Q đúng.
  Nhưng ra thành bang báo "không có dòng ra thành": danh sách dòng của Trịnh Vô Danh trả "#{BHCS_090226_10}" (script 805009, lựa chọn 29) thay cho chữ "Trở về thành thị" => không khớp từ khoá, Auto dừng.
- mod_q_bang.lua ExitCity: tìm dòng có mã BHCS_090226_10 hoặc script/lựa chọn 805009/29 (ModQBang.EXIT_OPT) trước, rồi mới tới từ khoá.

### 41t. Lên ngựa khi bảng kỹ năng chung chưa gắn thú cưỡi (06/12 23:3x)
- Sandy 23:34: Q Xây dựng đã HOÀN THÀNH (ảnh sổ Q), nhưng bước cuối về bang không lên ngựa.
- Log cũ của ZzHàNhizZ luôn "Len ngua => loi ... KHONG_THAY_NUT aid=14504" => các ô CommonSkill_Skill chưa gắn kỹ năng thú cưỡi, Auto đi bộ.
- kl3d_ui_helpers.lua ToggleMount: không có ô nào gắn thì gắn tạm kỹ năng thú cưỡi (aid) vào CommonSkill_Skill1 (hoặc nút hành động bất kỳ) rồi DoAction - cách "nút gắn tạm" đã dùng cho vật phẩm.

### 41u. Q bang: phó bản (Công địa) - đánh rồi chờ game đưa ra (06/12 23:5x)
- Log 23:44: trả Q Xây dựng OK, nhận Q mới 600039 (giết Thiết Quyền Bá Vương), bấm "Vào công trường" => vào Công địa. Auto tưởng ở ngoài thành bang, đi "về thành" => NO_PATH, đứng yên.
- Sandy 23:53: Công địa - tới (31,26), giết 10 quái + 1 boss; diệt hết thì 15 s sau game tự đưa ra.
- mod_q_bang.lua: InInstance(scene) = không phải 3 thành / thành bang và không có đường về Lạc Dương trong sơ đồ. Q chưa xong => InstanceFight (đi lại giữa (13,28) và (48,31), mỗi điểm đánh 25 s, bán kính 20); Q xong => chờ 30 s cho game đưa ra, quá thì nói NPC gần nhất bấm dòng rời/trở về, hết NPC thì dừng và ghi log NPC.
- Sandy 23:56 "cần xuống ngựa để đánh quái": InstanceFight đang cưỡi thì tắt auto đánh, xuống ngựa trước (PB_XUONG_NGUA_*); khi chạy giữa 2 điểm đặt tạm GAutoAdapter.Config.RideDist = 0 để MoveTo trong FightStep đi bộ, không gọi ngựa lại.

### 41v. Hệ số toạ độ Công địa (scene 100) = 5 (06/12 23:5x)
- Log 23:56: Công địa là scene 100; đứng đúng (31,26) trên minimap mà Auto đọc (155,130) => kẹt 7 lần, không vào được bán kính đánh.
- kl3d_ui_helpers.lua: KL3DUI.SCENE_SCALE[100] = 5. gauto_adapter.lua: tự học hệ số nhận tỉ lệ tới 8 (trước chỉ tới 3).
- Công địa: đánh (13,28) rồi (48,31), mỗi bên 25 s, rồi ra giữa (31,26) chờ đánh boss; chờ 90 s chưa xong thì đánh lại 2 bên (Sandy 23:58).

### 41w. Công địa đổi điểm kiểu iAuto (07/12 00:2x)
- Công địa đổi điểm kiểu iAuto: 3 s không còn quái hoặc tối đa 60 s/điểm; giữa 60 s không có quái thì đánh lại 2 bên (Sandy chọn 07/12 00:23, đối chiếu iAuto Class106 method_10/423/424).
- mod_q_bang.lua: PbMobsNear(x, y, r) đếm quái quanh điểm bằng KL3D_ListNpcs (Core, mọi CObject_PlayerNPC, không có cờ thù địch) trừ pet của mình (Pet:GetName) và ModQBang.PB_SKIP_NAMES. Mỗi lần đổi điểm ghi lý do (het quai 3s / qua 60s).
- Thay 3 điểm (2 bên + giữa) bằng 5 điểm vòng của iAuto, bắt đầu từ điểm gần nhất (Sandy 00:27): (13,29) (32,34) (48,34) (32,20) (40,18), toạ độ minimap (GetPos đã chia hệ số scene 100 = 5, không nhân thêm), bán kính 15, hết vòng thì "quay lại điểm" đầu.

### 41x. Công địa đứng yên + nghi crash, chữ Trường không ra thành, con lăn Q bang, log ra file (08/12 07:2x)
- Log game 08/12 (Client.log / Fairy.log): game khởi động lại lúc 07:15:51 khi đang ở Công địa (tài nguyên "gongdi", PathLib scene 153, lưới 8x8 ô 8 = map 64 ô); vào lại vẫn ở Công địa và nhân vật đứng yên không đánh.
- Nguyên nhân đứng yên: ID scene của phó bản là ô máy chủ cấp động (06/12 vào được 100, lần khác số khác) mà hệ số toạ độ 5 ghi cứng SCENE_SCALE[100] => vào ô khác thì GetPos đọc gấp 5 lần (VD (155,130)), luôn "ngoài bán kính", tắt auto đánh, đi mãi không tới. ID trùng một map thường trong sơ đồ (VD 112 Nha Môn) thì còn không nhận ra là phó bản.
- Nghi crash: lúc kẹt, MoveTo thử AutoRunToTarget tới điểm lệch tính từ toạ độ sai, ra ngoài map (log 06/12: (155,26), (143,120) trong map 64 ô) => bộ tìm đường của game đọc ngoài lưới.
- kl3d_ui_helpers.lua: bỏ SCENE_SCALE[100]; hệ số theo TÊN map (KL3DUI.SCALE_BY_NAME: "công địa"/"công trường" = 5); KL3DUI.SceneName(), KL3DUI.SetSceneScale(sc, f) nhớ kèm tên map, vào map khác cùng ID thì tự bỏ hệ số cũ.
- gauto_adapter.lua: tự học hệ số dùng SetSceneScale; điểm đi vòng / thử khi kẹt kẹp trong biên map (NormalizeCoords + GetSceneSize).
- mod_q_bang.lua: InInstance còn so tên map đang hiện với tên theo ID (GetCurrentSceneNameById, bỏ số cuối) và từ khoá Công địa; cache theo ID + tên. PB_POINT.XayDung.scale = 5: vào phó bản mà chưa có hệ số thì đặt cho scene đó; ghi log tên map / GetSceneSize / hệ số khi vào.
- Log 07:21 (Sandy "chữ Trường không di chuyển"): Q Khuếch Trương 600024 đi Tô Châu (259,132), đứng ở chữ Trường (148,95) => KHONG_RA_DUOC_THANH_BANG vì CITY_EXIT chỉ có tên Trịnh Vô Danh, đứng xa nên không có ông trong danh sách đối tượng. Thêm toạ độ (100,55) vào ModQBang.CITY_EXIT: Auto chạy về chữ Nha rồi bấm "Trở về thành thị".
- MainForm.cs: khung Q bang mở rộng dùng WheelScrollPanel (rê chuột vào thì nhận focus để con lăn cuộn khung; chiều cao co theo tab). Mỗi dòng log GUI ghi thêm ra bin\logs\Auto_yyyy-MM-dd.log (giữ 7 ngày) để crash vẫn còn log. Cần build lại (Build_Auto.bat); phần Lua tự nạp lại.

### 41y. Q chữ Thương: vào phó bản + điểm đánh theo iAuto ở phó bản ID động (08/12 07:3x)
- Sandy 07:29 "chữ Thương không vào phó bản; toạ độ, map theo chuẩn, toạ độ đánh quái theo iAuto, nhớ nhân hệ số". (Chưa có log của lần này.)
- iAuto Class106.method_14 (Thương Nghiệp): Q "Thông báo ..." có INFOAIM => tới NPC #R..#W, bấm tên Q + loại 1; trong phó bản (TLBB scene 124) thì đánh, 2 s không có gì đánh thì đi (27,27).
- mod_q_bang.lua:
  - Thương "Thông báo": bấm thêm dòng loại 10 (dòng vào phó bản Kiếm Long, như "Vào công trường" 600039/1) và ghi log các dòng hội thoại của NPC đó.
  - Bảng SPECIAL (ID scene TLBB 124-155) chỉ dùng khi đang ở phó bản (148-150... là map thường của Kiếm Long).
  - PB_POINT thêm điểm iAuto: Thương (27,27), Công (34,24)/(30,27), Thư (31,21)/(31,41), Nghiên Cứu (49,48). Toạ độ minimap; GetPos đã chia hệ số.
  - Phó bản chưa biết hệ số: đoán 1.66 / 5 / 8 theo GetSceneSize (hệ số nhỏ nhất đưa vị trí vào trong map), ghi log tên map / kích thước / hệ số; sai thì MoveTo tự học khi kẹt.
- Sửa sót 41x: khối đặt hệ số khi vào phó bản (PB_POINT.scale) trước đó chưa vào file, nay đã có.

### 42. Chuyển sang `Auto_V2` di động hoàn toàn + Củng cố nền tảng Mục 1 (09/12/2026)
- **Bỏ toàn bộ đường dẫn cố định (di động sang thư mục/máy khác):**
  - `lua/kl3d_ui_helpers.lua`: `GuardDir()` bỏ đường dẫn cứng `D:\DevV2\Auto_Free\...`, dùng `KL3DUI.DumpDir` (GUI tự truyền theo `AppDomain.CurrentDomain.BaseDirectory`), dự phòng `%TEMP%` bằng `string.char(92)`.
  - `src/KL3DAuto.Gui/MainForm.cs`: bỏ fallback cứng `Auto_Free` trong `FindLuaDir()`; truyền `KL3DUI.DumpDir` vào Lua sau khi nạp `kl3d_ui_helpers.lua`.
  - `Build_Auto.bat`: dùng `%SystemRoot%` cho `csc.exe` và tự dò `vcvars32.bat` qua `vswhere.exe` + quét VS 2022/2019/2017.
  - `tools/Export-GAutoSpecs.ps1`: tự dò `TLBB.db` và xuất `lua\gauto_specs_data.lua` theo `$PSScriptRoot`.
  - `tools/ExtractKLR1.cpp`: bỏ đường dẫn cứng game/Downloads, nhận tham số `<thu_muc_game> [thu_muc_xuat]` hoặc biến `KL3D_GAME_DIR`.
  - Khởi tạo git (`main`) kèm `.gitignore` bảo vệ `KL3DAuto.accounts*`, `bin/KL3DAuto.ini*`, `bin/logs/`, file tạm/build.
- **Mục 1 — Củng cố nền tảng `Core.dll`, `KL3DMemory.cs` và lõi Lua:**
  - `src/KL3DAuto.Core/dllmain.cpp`:
    - `InitThread`: ưu tiên `FindWindowExA("WuXiaShiJie WndClass")` lọc đúng `myPid` trước, chỉ dự phòng đọc `RVA_MAIN_HWND` qua `SafeReadDword` (có SEH) + kiểm tra `wpid == myPid` để tránh lệch/crash khi game cập nhật.
    - `TalkNpcSafe` (`KL3D_TalkNpc`): sửa lỗi mục 15 (gửi nhầm Client ID từ `+0x58` thay vì Server ID) bằng cách tra ngược Server ID của đối tượng trong bảng `+0x60` (`VisitFindKeyByObj`), không thấy thì trả `"NO_SVRID"`.
  - `src/KL3DAuto.Bridge/KL3DMemory.cs`: đổi biến kiểm tra con trỏ heap khi dò RTTI từ `int` sang `uint` để không bỏ sót địa chỉ `>= 0x80000000` (`/LARGEADDRESSAWARE`).
  - `lua/kl3d_auto_main.lua`: đặt lại `GAutoAdapter.Config.StuckTimeoutMs = 4500` đầu mỗi tick (tránh rò rỉ mức 2500ms từ Thương nhân sang module khác).
  - `lua/modules/mod_ky_nang_song.lua`: bỏ đoạn gọi thẳng `Player:GetBuffNumber`/`DispelBuffByIndex` không có bảo vệ trong `Dismount()`, chuyển hẳn sang `GAutoAdapter.Ride(false)` (đã có `BuffGuarded`).
- **Kiểm tra:** `Build_Auto.bat` biên dịch thành công 3/3 (`Core.dll`, `Bridge.exe`, `Gui.exe`); kiểm tra tĩnh Lua 5.0.1 đạt 0 lỗi.

### 42b. Sửa lỗi không đánh quái / không xuống ngựa ở Công địa & Thị tập (09/12/2026)
- **Nguyên nhân từ log thực tế (`Auto_2026-12-09.log` 15:10, 15:16, 15:20, 15:23):**
  1. **Công địa (`scene 37/93`):** `InstanceFight` & `Fight` gọi `GAutoAdapter.Ride(false)` rồi trả về luôn mà không kiểm `== "CASTING"` (dễ kẹt `PB_XUONG_NGUA_READY` hoặc bỏ rơi `castUntil`); `IssueRun` gọi `AutoRunToTarget(x,y,scene)` 3 tham số bị game bỏ qua ở map phụ bản (phải chờ chống kẹt > 6s vì `FightStep` kìm `lenbai` 3s); `Fight` dùng `NpcFind("", aim.x, aim.y, 6)` không lọc Pet của mình (log 14:59:33 bấm nhầm `Thái Cổ Long Hồn Bảo Bảo`).
  2. **Thị tập (`scene 70`, Q `600036` sinh Q con `600037`):** dòng `1641` có điều kiện `and not (aim0 and aim0.scene ~= scene)`. Vì Q chính `600036` vẫn giữ `_INFOAIM128,98,0` (Lạc Dương map 0), Auto bỏ qua `InstanceFight`, cố chạy về map 0 dẫn đến lên ngựa (`LEN_NGUA`) và kẹt `KET_LO_TRINH`.
  3. `MainForm.cs` bọc `pcall(KL3DAuto.Step, now)` không bắt lỗi nên nuốt im lỗi Lua nếu phát sinh.
- **Sửa:**
  - `lua/modules/mod_q_bang.lua`:
    - Bỏ `and not (aim0 and aim0.scene ~= scene)` khi `InInstance(scene)` đúng; nhận diện Q con `600037` xong để chuyển `LeaveInstance`.
    - `InstanceFight` & `Fight`: chỉ chờ khi `GAutoAdapter.Ride(false) == "CASTING"`, đã xuống ngựa thì gọi chốt `Ride(false)` để xóa `castUntil` ngay.
    - Thêm `FindNearestMob(x, y, r)` (dùng `ListNpcs()`, loại `Pet:GetName(0..9)` + `PB_SKIP_NAMES`), dùng trong `Fight` với bán kính `C.BanKinh` thay cho `NpcFind(..., 6)`.
    - Để khối đoán hệ số theo `GetSceneSize` tự chọn `1 / 1.66 / 5 / 8` cho phó bản chưa có trong `SCALE_BY_NAME` (như Thị tập), đồng thời log số quái dò thấy khi vào phó bản.
  - `lua/gauto_adapter.lua`: trong `IssueRun`, khi chạy cùng map ở phụ bản/thành bang (`SceneScale > 1` hoặc ngoài `KLMapGraph.Known`) gọi thẳng `AutoRunToTarget(x, y)` 2 tham số.
  - `lua/kl3d_ui_helpers.lua`: giảm kìm `lenbai` trong `FightStep` từ `3000ms` xuống `1000ms`.
  - `src/KL3DAuto.Gui/MainForm.cs`: bắt `ok, err` từ `pcall(KL3DAuto.Step)` và ghi log `LUA_ERR:...` (cần mở lại Auto sau khi build mới để áp dụng phần C#; phần Lua đã tự hot-reload).

### 42c. Mục 2 — Đưa 4 tùy chọn di chuyển Q Bang hội lên GUI (09/12/2026)
- `src/KL3DAuto.Gui/MainForm.cs`:
  - Thêm 4 ô vào **CUỐI** `_pnlQBDetail` (tuân thủ Quy tắc 5, không lệch thứ tự `.ini` v1; tự lưu theo nhân vật qua `ui.cboxQBDichTram`, `ui.cboxQBDungPhu`, `ui.cboxQBXaPhu`, `ui.cboxQBLuonCuoi`):
    - `Dịch trạm 3 thành` (mặc định bật)
    - `Luôn cưỡi ngựa (>8 ô)` (mặc định bật)
    - `Dùng phù dịch chuyển` (mặc định bật)
    - `Dùng Xa phu (tốn tiền)` (mặc định tắt)
  - Nối đầy đủ qua `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict` (mặc định giữ đúng hành vi cũ cho hồ sơ `.ini` chưa có khóa) và `BuildModuleConfigLua` (`ModQBang.Config.DichTram/DungPhu/XaPhu/LuonCuoi`).
- `lua/kl3d_auto_main.lua`: sửa điều kiện `LuonCuoi` để khi người dùng bỏ tích "Luôn cưỡi ngựa" trên Q bang thì `rideDist = 0` thật sự (không bị kéo lại thành 8 bởi ô ngựa của Khai khoáng).
- `lua/modules/mod_q_bang.lua`: khai báo mặc định `if C.LuonCuoi == nil then C.LuonCuoi = true end`.
- **Kiểm tra:** `csc.exe` (x86) biên dịch 0 lỗi (GUI đang mở PID 8244 nên cần đóng Auto rồi chạy `Build_Auto.bat` để cập nhật `KL3DAuto.Gui.exe`); kiểm tra tĩnh Lua 5.0.1 đạt 0 lỗi.

### 42d. Mục 3A — Bổ sung `KL3D_ShopBuy` (`CGShopBuy`) bằng RTTI & mẫu byte trong `Core.dll` (09/12/2026)
- `src/KL3DAuto.Core/dllmain.cpp`:
  - Thêm hàm Lua native `KL3D_ShopBuy(slot [, count])` (trả `"OK|npc|serial|slot|count" | "NO_SHOP" | "BADARG" | "OFF" | "ERR"`, kèm trạng thái dò).
  - Tuân thủ Quy tắc 1 & 2 (`CLAUDE.md`): dựng đối tượng `CGShopBuy` của chính game (size `0x1C`, dùng `CDataPool` / `CNetManager` / `ctor` / `SendPacket` / `dtor` đã kiểm ở `SellInit`), xác minh độc lập 7 lớp trước khi chạy: RTTI `.?AVCGShopBuy@Packets@@`, `GetPacketID == 0x87`, `GetPacketSize == 0x12` (18 byte), và 5 mẫu byte ghi trường trong `CGShopBuy::Write` (`+0x08` slot, `+0x09` serial, `+0x0C` npcId, `+0x10` 8B guid, `+0x18` count). Sai bất kỳ kiểm tra nào -> tự tắt (`TAT: ...`).
- **Kiểm tra:** MSVC x86 `/W3 /O2 /LD /MT` đạt **0 lỗi, 0 cảnh báo**; đối chiếu trực tiếp trên `KL3DClient.exe` (08/12/2026) khớp 100% (`vt=0x607088`, `Write=0x5a59f0`, 5 mẫu byte tại `+10/+21/+34/+47/+60`). Cần đóng game + chạy `Build_Auto.bat` để nạp bản `KL3DAuto.Core.dll` mới.

### 42e. Mục 3A-2 — Nối `KL3D_ShopBuy` vào Q bang + Bổ sung `KL3D_EventRequest` (`CGEventRequest`) trong `Core.dll` (09/12/2026)
- `lua/modules/mod_q_bang.lua`:
  - `BuyBooth(matchFn)` (dùng chung cho Hà Sinh Tài và Thương hội): ưu tiên gọi `KL3D_ShopBuy(tostring(i), "1")` qua `Core.dll` (Quy tắc 1 & 2), nếu chưa có hàm / trả `OFF` / `NO_SHOP` thì dự phòng sang `U().ClickAction(act, "Sub")`.
- `src/KL3DAuto.Core/dllmain.cpp`:
  - Thêm hàm Lua native `KL3D_EventRequest(npcCid, scriptId [, exIndex, eventType])` dựng đối tượng gói `CGEventRequest` của chính game và gửi qua `CNetManager::SendPacket`:
    - Tra ngược `npcServerId` thật từ bảng `+0x60` theo `npcCid` (`+0x58`), trả `"NO_SVRID"` nếu không thấy.
    - 6 lớp kiểm tra an toàn trước khi dùng: `SellInit()`, RTTI `.?AVCGEventRequest@Packets@@`, `GetPacketID == 0x48`, `GetPacketSize == 0x10` (16 byte), và 4 mẫu byte ghi 4 trường DWORD trong `CGEventRequest::Write` (`+0x08` scriptId, `+0x0C` eventType, `+0x10` npcServerId, `+0x14` exIndex).
    - Bọc SEH `__try/__except`, sai kiểm tra thì tự tắt (`TAT: ...`).
- **Kiểm tra:** MSVC x86 `/W3 /O2 /LD /MT` đạt **0 lỗi, 0 cảnh báo**; đối chiếu trực tiếp trên `KL3DClient.exe` khớp 100% (`vt=0x5f9e38`, `Write=0x59dde0`, 4 mẫu byte tại `+10/+21/+34/+47`); Lua 5.0.1 đạt 0 lỗi.

### 42f. Sửa triệt để lỗi `error in error handling` & `Ket tai (0,0)` trong `ToGame` / `GL` (09/12/2026)
- **Nguyên nhân gốc (xác minh từ log `Auto_2026-12-09.log` 16:03:08):**
  - `Q bang: lỗi thao tác buoc 1 [TG_ToGame] error in error handling` — xảy ra ngay tại `U().ToGame(chu.npc)` bên trong `pcall` lồng nhau (`pcall(KL3DAuto.Step)` -> `pcall(f, nowMs)` -> `string.gsub(..., function)`).
  - Trong LuaPlus 5.0.1 của `KL3DClient.exe`, callback C→Lua của `string.gsub(..., function)` bên trong `pcall` lồng nhau làm hỏng luôn `ToGame` và `GL` (kéo theo `KL3DUI.GetPos()` -> `SceneScale()` -> `GL(ToGame(...))` lỗi, gây `Ket tai (0,0)` và `LENBAI_ERR`).
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`: viết lại hoàn toàn `ToGame(s)` và `GL(s)` bằng vòng lặp thuần Lua (`string.byte`/`string.sub`/`table.concat`) kèm cache 500 mục, **loại bỏ 100% callback `string.gsub(..., function)`** trong toàn bộ codebase.
  - `lua/modules/mod_q_bang.lua`: giữ thẻ định vị `qStep` và giới hạn chống spam log lỗi (3s/lần) trong `RunQueue`.
  - `lua/gauto_adapter.lua`: ghi log nếu `GetPos()` gặp lỗi trong `GetPlayerInfo()`.

### 42g. Sửa triệt để lỗi CRASH GAME (`C stack overflow` do `Pet:GetName(i)`) + Báo lỗi SEH + Hoàn tất Mục 3A-3 (09/12/2026)
- **Nguyên nhân gốc crash game & không đánh quái trong Công địa (xác minh từ log `Auto_2026-12-09.log` 16:07:51–16:09:27):**
  - Trong `lua/modules/mod_q_bang.lua`, cả `PbMobsNear` (dòng 1334) và `FindNearestMob` (dòng 853) đều chạy vòng lặp `for i = 0, 9 do Pet:GetName(i)` **không giới hạn theo `Pet:GetPet_Count()`**.
  - Khi gọi `Pet:GetName(i)` cho ô pet trống (`i >= Pet:GetPet_Count()`), C++ của `KL3DClient.exe` đọc con trỏ `NULL` phát sinh **ngoại lệ SEH (`Access Violation`)**.
  - `ExecuteSharedLua` trong `KL3DAuto.Core.dll` bắt SEH (`__except`) nên game không sập ngay ở nhịp đầu, nhưng:
    1. Ngắt ngang `KL3DAuto.Step` **trước khi chạy `Fight()` / `AutoHit(1)`** -> nhân vật xuống ngựa xong đứng yên không đánh quái trong Công địa (log thiếu hẳn dòng `vào phó bản scene ... quái dò thấy=...` ở 16:07:51).
    2. Nhảy khỏi `lua_pcall` qua Windows SEH **không giảm bộ đếm `L->nCcalls`** của Lua 5.0.1. Mỗi nhịp (~540ms) rò `+2..+3` vào `L->nCcalls`; sau ~37 giây (16:07:52 → 16:08:29) chạm ngưỡng `LUAI_MAXCCALLS (200)`, gây bão `Lỗi Lua Step: C stack overflow` rồi **crash `KL3DClient.exe`** lúc 16:09:27 (`PID=25768`).
- **Sửa lỗi crash & không đánh quái:**
  - `lua/modules/mod_q_bang.lua`:
    - Thay thế hoàn toàn 2 vòng lặp `Pet:GetName(i)` bằng hàm dùng chung `BuildMobSkipSet()`: giới hạn chặt `0 .. math.min(Pet:GetPet_Count(), 10) - 1` và dùng `Pet:GetPetList_Appoint(i)` (API đã chứng minh an toàn ở `kl3d_ui_helpers.lua:868`).
    - Tự động thêm NPC thân thiện `"KiếmKhách Bang Chúng"` (đứng cạnh nhân vật trong Công địa) vào `ModQBang.PB_SKIP_NAMES` để không nhắm nhầm NPC thân thiện khi đánh quái.
  - `src/KL3DAuto.Core/dllmain.cpp`:
    - `ExecuteSharedLua`: ghi `"SEH_ERR:0x%08lX"` vào `RESULT_OFFSET` khi `__except` bắt ngoại lệ C++ thay vì nuốt im lặng.
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - Ghi log `CANH BAO C++ SEH trong Lua Step: ...` ngay lập tức nếu nhận `SEH_ERR:` từ Core.
- **Hoàn tất Mục 3A-3 (4 gói nhiệm vụ native trong `KL3DAuto.Core.dll`):**
  - Thêm `KL3D_MissionAbandon` (`CGMissionAbandon`, ID `0xB3`, 4B), `KL3D_MissionAccept` (`CGMissionAccept`, ID `0x264`, 12B), `KL3D_MissionContinue` (`CGMissionContinue`, ID `0x35`, 12B), `KL3D_MissionSubmit` (`CGMissionSubmit`, ID `0x102`, 16B) kèm kiểm tra RTTI + PacketID + PacketSize + mẫu byte `Write`.
  - Sửa `CodeReturnsConst(void* fn, BYTE value)` → `DWORD value` để không cắt cụt PacketID > 255 (`0x264`, `0x102`).
- **Kiểm tra:**
  - MSVC x86 `/W3 /O2 /LD /MT`: biên dịch trực tiếp vào `bin\KL3DAuto.Core.dll` đạt **0 lỗi, 0 cảnh báo**.
  - Đối chiếu byte trên `KL3DClient.exe` (08/12/2026): **4/4 gói Mission khớp 100%** (`vt=0x5FE9C0 / 0x5FE930 / 0x5FE954 / 0x5FE978`).
  - `csc.exe` (x86) kiểm tra `KL3DAuto.Gui.exe`: **0 lỗi** (GUI đang mở nên cần đóng Auto rồi chạy `Build_Auto.bat` nếu muốn nạp thêm log `SEH_ERR` ở GUI; còn bản sửa Lua `mod_q_bang.lua` đã **tự hot-reload ngay trong 3 giây**, và `KL3DAuto.Core.dll` mới sẽ có hiệu lực cho các cửa sổ game mở mới).
  - Kiểm tra tĩnh Lua 5.0.1 trên `mod_q_bang.lua`: **0 lỗi**.

### 42h. Mục 3B — Gộp `mod_trung_ac.lua` dùng chung `KLQuest` + Tự học tọa độ cổng `KL3D_ListTransports` & bảng điểm tránh kẹt `POINT_OVERRIDES` (09/12/2026)
- `lua/modules/kl_quest.lua`:
  - Sửa `KLQuest.Fight`: khi đang cưỡi ngựa và tới bãi đánh (`out == "TRAIN"`), chỉ dừng chờ khi `GAutoAdapter.Ride(false, nowMs) == "CASTING"` (không kẹt vòng lặp nếu `Ride(false)` trả `"READY"`), đồng bộ cho cả 7 module nhiệm vụ dùng `KLQuest`.
- `lua/modules/mod_trung_ac.lua` (`TA-2 KLQuest`):
  - Viết gọn từ 277 dòng xuống 132 dòng bằng cách dùng chung toàn bộ hàm của `KLQuest` (`ReadMissions`, `Snapshot`, `NewMission`, `ById`, `ParseAim`, `Queue`, `RunQueue`, `TalkAt`, `OptionsText`, `ClickQuest`, `Fight`, `HasKey`, `Call`, `Log`).
- `src/KL3DAuto.Gui/MainForm.cs`:
  - Đặt `modules\kl_quest.lua` nạp ngay trước `modules\mod_trung_ac.lua` trong danh sách bootstrap Lua.
- `lua/gauto_adapter.lua`:
  - Thêm bảng điểm tránh kẹt kiểu `Settings/Point` của iAuto: `GAutoAdapter.POINT_OVERRIDES`, `AddPointOverride(sceneId, x, y, toX, toY, r, note)`, `ResolvePointOverride(sceneId, x, y)` — áp dụng tự động cho cả đích cùng map lẫn cổng liên map, ghi log 1 lần khi chuyển hướng.
  - Thêm tự học tọa độ cổng thật qua `Core.dll`: `GAutoAdapter.ListTransports(sceneId, nowMs)` (cache 10 giây/map) và `GAutoAdapter.SnapTransport(sceneId, toSceneId, gx, gy, maxDist, nowMs)` — khi tới gần cổng (`<= 25` ô) hoặc kẹt tại cổng, tự dò `CTripperObject_Transport` thật trong bán kính 18 ô, cập nhật tọa độ chính xác, ghi cache theo cặp `from>to` và ghi log `Hoc toa do cong that map ...`.
- **Kiểm tra:** Kiểm tra tĩnh Lua 5.0.1 cả 3 file (`kl_quest.lua`, `mod_trung_ac.lua`, `gauto_adapter.lua`) đạt **0 lỗi**; `csc.exe` kiểm tra `KL3DAuto.Gui.exe` đạt **0 lỗi**. Bản sửa Lua tự hot-reload ngay trong 3 giây.

### 42i. Mục 3C — Bọc 5 gói native `Core.dll` + Lọc pet/tìm quái dùng chung + Nối `CGMissionAbandon` vào Q bang & `KLQuest` (09/12/2026)
- `lua/kl3d_ui_helpers.lua`:
  - Thêm `KL3DUI.MyPetNames()`, `KL3DUI.ListNpcs()`, `KL3DUI.FindNearestMob(x, y, r, extraSkip)` dùng chung toàn dự án (giới hạn chặt theo `Pet:GetPet_Count()` + `Pet:GetPetList_Appoint(i)`, loại bỏ nguy cơ crash SEH và tránh bấm nhầm pet).
  - Thêm 5 hàm bọc chuẩn cho gói native trong `Core.dll`: `KL3DUI.MissionAbandon`, `KL3DUI.EventRequest`, `KL3DUI.MissionAccept`, `KL3DUI.MissionContinue`, `KL3DUI.MissionSubmit` (trả `ok, res, status`).
- `lua/modules/mod_q_bang.lua`:
  - `Abandon(...)`: ưu tiên gọi `KL3DUI.MissionAbandon(m.id)` (`CGMissionAbandon` qua `Core.dll`, hủy trực tiếp không cần hộp xác nhận), chỉ dự phòng sang `DataPool:Mission_Abnegate_Popup` + `MessageBox_Self_OK_Clicked` nếu Core chưa sẵn sàng.
  - `BuildMobSkipSet()` gọi dùng chung `KL3DUI.MyPetNames()`.
- `lua/modules/kl_quest.lua`:
  - Thêm `KLQuest.Abandon(m)` (ưu tiên `Core.dll`, dự phòng UI).
  - `KLQuest.Fight`: khi không thấy mục tiêu theo tên `#R..#W`, ưu tiên dùng `KL3DUI.FindNearestMob` (bỏ qua pet của mình) trước khi dự phòng `NpcFind("", ...)` — áp dụng đồng thời cho cả 7 module nhiệm vụ.
- **Kiểm tra:** Quét tĩnh Lua 5.0.1 toàn bộ 18 tệp `.lua` trong `lua/` và `lua/modules/` đạt **18/18 PASS (0 lỗi, 0 `Pet:GetName`, 0 `gsub(..., function)`)**.

### 42j. Sửa lỗi đứng yên trong Thị tập (`scene 65`) do hàng đợi `st.q` cũ chạy tranh `InstanceFight` (09/12/2026)
- **Nguyên nhân (từ log `Auto_2026-12-09.log` 17:17:20–17:17:36):**
  - Sau khi nói xong với `Vương Thẩm Chi` ở Tô Châu (map 1), trong 1 giây chờ server chuyển vào **Thị tập (`scene 65`)**, `ModQBang.Step` kịp xếp hàng đợi mới `TalkR(106,109, map 1)`.
  - Khi đã sang `scene 65`, `RunQueue(nowMs)` chạy trước nhánh `InInstance(scene)` nên cứ cố tìm đường từ map 65 về map 1 (`KET_LO_TRINH_KHONG_CO_DUONG`), không bao giờ xuống ngựa và đánh quái.
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - `Queue()` lưu lại `st.qScene = U().GetScene()`.
  - Trong `ModQBang.Step`, ngay trước `RunQueue(nowMs)`: nếu `st.q` đang chạy mà `InInstance(scene)` đúng và `not InInstance(st.qScene)` (vừa dịch chuyển từ map ngoài vào phó bản), lập tức hủy `st.q = nil` và ghi log để rơi thẳng vào `InstanceFight` (xuống ngựa + đánh quái).
  - Đồng bộ bản sửa sang cả worktree `v2` (`Auto_free_mk_123456_v2\Auto\lua\modules\mod_q_bang.lua`).

### 42k. Rà soát & cân đối toàn bộ giao diện GUI (hết co, hết lệch cuộn, hết thanh cuộn ngang khi bấm `+`/`-`) (09/12/2026)
- `src/KL3DAuto.Gui/MainForm.cs` (giữ nguyên toàn bộ tên biến & thứ tự control — tuân thủ Quy tắc 5):
  - **Nới rộng nhẹ cửa sổ chính `+24px` (`418` → `442`, khung nội dung `408/410` → `434`)**: giúp vùng khả dụng trong mọi `TabPage` (kể cả khi thanh cuộn dọc ~17px xuất hiện) đạt `~409px`, lớn hơn mọi `GroupBox` (`398px`) → **loại bỏ hoàn toàn thanh cuộn ngang và tình trạng cắt mép phải** ở `Tiện ích`, `Q Bang`, `Kỹ năng sống`.
  - **Cân đối thanh tiêu đề nhân vật**: `_btnCopyCfg` rộng `106px` (hiện đủ chữ `"Chép cấu hình từ…"` không bị cắt), `_lblEditing` rộng `276px`, `_btnCollapseToggle` tại `x=418`; `RelayoutForm()` bọc `SuspendLayout`/`ResumeLayout(true)` và đồng bộ luôn `_lblEditing.Top` + `_btnCopyCfg.Top` khi thu gọn khung tài khoản (`Ctrl+Shift+G`).
  - **Sửa `TiGroup` & `TiRelayout()` (tab `Tiện ích`)**:
    - Bọc `SuspendLayout`/`ResumeLayout(true)`, tính đúng `AutoScrollPosition.Y` khi đang cuộn xuống mà bấm `+`/`-` (không còn nhảy/chồng GroupBox).
    - Đặt `AutoScrollMinSize = new Size(0, y + 6)` (chiều rộng `0` để không bao giờ sinh thanh cuộn ngang).
    - Nâng chiều cao thu gọn `19` → `22px`, nút `+`/`-` tại `(4, 0)` cỡ `18×18`, đồng thời ẩn các control con bên trong khi thu gọn (chỉ giữ tiêu đề + `_cboxAutoChat`/`_lblNextChat` ở khung chat).
  - **Cân đối `_pnlKnsDetail` & `_pnlQBDetail` (tab `Nhiệm vụ`)**: dùng chung `WheelScrollPanel` rộng `418px`, `AutoScrollMinSize` chiều rộng `0`, tự đóng khung kia khi mở chéo, nút `+` căn đều tại `x=396`, hàng nhiệm vụ rộng `420px`.
- **Kiểm tra:** Biên dịch sạch `KL3DAuto.Gui.exe` trong worktree `v2` (`Auto_free_mk_123456_v2\Auto\bin\KL3DAuto.Gui.exe`) đạt **0 lỗi**.

### 42l. Mở khóa tự mua HP / MP / Thức ăn pet tại chỗ từ Shop Điểm Tặng (`Tiệm Tạp Hóa`) (09/12/2026)
- `lua/kl3d_ui_helpers.lua`:
  - Thêm `KL3DUI.AutoBuyZengDian(hpMin, mpMin, buyPetFood, nowMs)`: đếm số lượng trong túi (mặc định mua `Kim Đan Hồ Lô` 5 ĐT, `Ngọc Dịch Bảo Bình` 5 ĐT, `Trân Thú Tư Bổ Đan` 3 ĐT), kiểm tra `Player:GetData("ZENGDIAN")`, mở `YuanbaoShop` → tab `Shop Điểm Tặng` → `Tiệm Tạp Hóa`, so đúng **tên món** trong `EnumAction(i, "boothitem")` rồi mua 1 cái bằng gói native `KL3D_ShopBuy` (`CGShopBuy`, dự phòng `ClickAction` + `OnBuyConfrimed`/`DoConfirm`), sau đó đóng shop. Không mua khi chết, túi đầy hoặc đang mở hội thoại NPC.
- `src/KL3DAuto.Gui/MainForm.cs`:
  - Mở khóa 5 control trong nhóm **Về thành** (`_cboxBuyHpMp`, `_numBuyHpMin`, `_numBuyMpMin`, `_cboxBuyPetFood`, `_cboBuyPetFood`, giữ nguyên thứ tự ô — Quy tắc 5), nối vào `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict` và gọi định kỳ trong `TickCore` (nhịp `% 35 == 7`).
- **Kiểm tra:** Kiểm tra tĩnh Lua 5.0.1 `PASS`; biên dịch 3/3 trong worktree `v2` (`Auto_free_mk_123456_v2\Auto\bin`) đạt **0 lỗi**.

### 42m. Q Bang mua nguyên liệu: lộ trình Tiền Trang Lạc Dương (`Kim Lục Gia`) → `Tôn Tiến Bảo` (`Thương điếm nguyên liệu`) → thoát Tiền Trang (09/12/2026)
- `lua/modules/mod_q_bang.lua`:
  - Thêm `ModQBang.BANK_SCENES`, `InBank(scene)` và loại `InBank(scene)` khỏi `InInstance(scene)` để vào Tiền Trang không bị nhầm là phó bản đánh quái (`InstanceFight`).
  - Cập nhật `ModQBang.SHOP_TIM` sang dữ liệu Kiếm Long thật: vào Tiền Trang qua **`Kim Lục Gia` (`205, 172` Lạc Dương `scene 0`)**, tìm **`Tôn Tiến Bảo`** theo tên trong bán kính rộng.
  - Cập nhật `Tim()`:
    1. Chưa ở Tiền Trang → tự ra thành bang (nếu cần), về Lạc Dương `(205, 172)` gặp `Kim Lục Gia`, bấm dòng vào Tiền Trang và tự ghi nhớ `sceneId` Tiền Trang.
    2. Trong Tiền Trang → nói với `Tôn Tiến Bảo`, bấm **`"Thương điếm nguyên liệu"`** (dự phòng `script 181000/4`), lật `1..11` trang cửa hàng, khớp đúng tên vật phẩm trong mô tả Q và mua 1 cái qua gói native `KL3D_ShopBuy` (dự phòng `ClickAction`).
  - Thêm `ExitBank(nowMs)` móc vào `GAutoAdapter.LeaveScene`: mua xong khi đi về Lạc Dương/Thành Bang tự đi cổng thoát (`KL3D_ListTransports`) hoặc NPC ra ngoài.
- **Kiểm tra:** Kiểm tra tĩnh Lua 5.0.1 `PASS` (0 lỗi); đã đồng bộ sang worktree `v2`.

### 42n. Sửa lỗi `VE_THANH_NO_PATH` khi rời Tiền Trang (`map 181`) & chống mua lặp 2 lần ở Tôn Tiến Bảo (09/12/2026)
- **Nguyên nhân (từ log `Auto_2026-12-09.log` 17:51:55–17:52:12):**
  - `GoCity()` gọi `GAutoAdapter.GoToMap(home)` từ Tiền Trang (`map 181`), nhưng `GoToMap` không chạy `LeaveScene` nên trả `NO_PATH` ngay (`QB_CongTrinh_VE_VE_THANH_NO_PATH`).
  - Ngay sau khi mua `Phá Tổn Song Côn` (trang 3), server mất ~0,5 giây để cập nhật Q sang `XONG`, khiến `Tim()` chạy thêm 1 vòng và mua thành 2 cái.
- **Sửa:**
  - `lua/modules/mod_q_bang.lua`:
    - `ModQBang.BANK_SCENES[181] = true` (xác minh Tiền Trang Lạc Dương = `map 181`).
    - Đầu `GoCity()`: nếu `InBank(scene)` đúng thì gọi thẳng `ExitBank(nowMs)` đi cổng thoát về Lạc Dương trước rồi mới vào thành bang.
    - `Tim()`: ghi `st.timBoughtAt` / `st.timBoughtMemo` khi mua xong và chờ 4 giây (`CHO_CAP_NHAT_Q`) để không bao giờ mua lặp 2 cái.
  - `lua/kl3d_ui_helpers.lua`: thêm sẵn `KL3DUI.SCENE_SCALE[181] = 2.5` và `{ k = "tiền trang", f = 2.5 }` (đo từ log 17:51:38) để không cần kẹt 2 lần tự học hệ số trong Tiền Trang.
- **Kiểm tra:** Kiểm tra tĩnh Lua 5.0.1 cả 2 file `PASS` (0 lỗi); đã đồng bộ sang worktree `v2`.

### 42o. Sửa treo bước thoát Tiền Trang (`map 181`) khi `ExitBank` bấm nhầm vào `Tôn Tiến Bảo` (09/12/2026)
- **Nguyên nhân (log `Auto_2026-12-09.log` 17:58:05):** Tiền Trang `map 181` không có cổng `CTripperObject_Transport`, nên `ExitBank` rơi về `NpcFind("", px, py, 25)` và mở lại đúng `Tôn Tiến Bảo` đang đứng cạnh nhân vật → lặp vô hạn ở `QB_CongTrinh_VE_RA_TIEN_TRANG_NOI_NPC_RA`.
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - Lưu tọa độ cửa vào `st.bankSpawn` khi vừa vào Tiền Trang.
  - `ExitBank()`: bỏ qua `Tôn Tiến Bảo`, bỏ qua pet của mình (`KL3DUI.MyPetNames()`), ghi danh sách đen `st.bankBadExit[sid]` nếu NPC nào mở ra không có dòng rời Tiền Trang; ưu tiên NPC cửa ra (`Kim Lục Gia / Tiếp ứng / Lạc Dương / Truyền tống / Cửa`) hoặc NPC gần `bankSpawn` nhất; tự ghi log toàn bộ danh sách NPC + tọa độ trong Tiền Trang `map 181` 1 lần để đối chiếu.
- **Kiểm tra:** Lua 5.0.1 `PASS` (0 lỗi), đã kiểm tra lexical scope (`ListNpcs`, `KL3DUI.MyPetNames`) và đồng bộ sang worktree `v2`.

### 42p. Gắn cố định NPC thoát Tiền Trang `Châu Hoa Vinh (62, 62)` → `Trở về Lạc Dương` (09/12/2026)
- `lua/modules/mod_q_bang.lua`: cập nhật `ModQBang.SHOP_TIM` (`exitNpc = "Châu Hoa Vinh"`, `exitX = 62`, `exitY = 62`) và ưu tiên tuyệt đối `Châu Hoa Vinh` trong `ExitBank()` (đi thẳng tới `(62, 62)` bấm `"Trở về Lạc Dương"`). Đồng bộ sang worktree `v2`.

### 42q. Sửa `QB_CongTrinh_KHONG_RO_DANG` cho Q mua đồ có sẵn NPC `INFOAIM` (`BuyAtAim`) + log chẩn đoán dòng ra thành bang (09/12/2026)
- **Nguyên nhân (log `18:12:03`):** Q Công Trình `600003` dạng `"Tìm #YHàn Thiết Khoáng Thạch#W (Có thể đến chỗ #GTô Châu Thành-Chợ Đông-#RChúc Tam Niệm#W#{_INFOAIM237,168,1,Chúc Tam Niệm} để mua)"` vừa bắt đầu bằng `"Tìm"` vừa có `aim` nên lọt khỏi điều kiện `and not aim` của `Tim()` và rơi vào `KHONG_RO_DANG`.
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - Thêm `BuyAtAim(rawMemo, aim, nowMs)` và nối vào cả 7 chữ (`XayDung`, `NghienCuu`, `CongTrinh`, `PhatTrien`, `KhuyechTruong`, `KyThuat`, `ThuongNghiep`): tách tên món `#Y..#` và NPC `#R..#W`, chạy tới `aim`, mở shop, mua đúng 1 cái qua `BuyBooth` (`KL3D_ShopBuy`), chờ 4 giây chống mua lặp rồi về trả Q.
  - Trong `ExitCity()`: nếu muốn ra Đại Lý / Tô Châu mà không thấy dòng khớp tên thành trong menu `Trịnh Vô Danh`, ghi log toàn bộ các dòng hội thoại để kiểm tra cách ra thẳng Đại Lý/Tô Châu không vòng qua Lạc Dương.
- **Kiểm tra:** Lua 5.0.1 `PASS` (0 lỗi); đã đồng bộ sang worktree `v2`.

### 42r. Ra thẳng Tô Châu (`805009/27`) / Đại Lý (`805009/28`) từ Thành Bang + Hỗ trợ NPC mở thẳng shop (`Chúc Tam Niệm`) (09/12/2026)
- **Nguyên nhân (log `18:15:45` & `18:16:26`):**
  - Menu `Trịnh Vô Danh (805009/29)` trả 3 thành: `805009/11` (*Quay về Lạc Dương*), `805009/27` (`#{BHCS_090219_02}` = **Tô Châu**) và `805009/28` (`#{BHCS_090219_03}` = **Đại Lý**). Do 2 thành sau còn ở dạng mã chuỗi chưa dịch, `ExitCity` không khớp chữ và luôn rơi về Lạc Dương → tốn thời gian đi dịch trạm vòng.
  - `Chúc Tam Niệm` (Tô Châu `237, 168`) mở thẳng cửa hàng (`boothitem`) không qua `Quest_Env` nên `TalkAt` chờ `NpcDialogOpen()` mãi.
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - `ExitCity`: khớp trực tiếp theo `(script=805009, opt=11/27/28)` và thẻ `BHCS_090219_02` / `BHCS_090219_03` → từ thành bang ra **thẳng Đại Lý** (đi Thạch Lâm/Nhĩ Hải...) hoặc **thẳng Tô Châu** (đi Tây Hồ/Võ Di/Mai Lĩnh...), không vòng qua Lạc Dương nữa!
  - Thêm `BoothOpen()` trong `BuyAtAim`: nhận ngay khi shop `boothitem` mở thẳng, bỏ qua bước bấm dòng hội thoại, mua đúng 1 cái qua `KL3D_ShopBuy` rồi gọi `CloseShop()` + `NpcClose()`.
- **Kiểm tra:** Lua 5.0.1 `PASS` (0 lỗi); đã đồng bộ sang worktree `v2`.

### 42s. Sửa triệt để ngoại lệ C++ SEH `0xE06D7363` do gọi `CloseShop()` (09/12/2026)
- **Nguyên nhân (bắt trực tiếp nhờ `SEH_ERR` ở log `18:18:38`–`18:19:06`):** sau khi `BuyAtAim` mua thành công `Hàn Thiết Khoáng Thạch`, bước `4/4` gọi `U().Fn("CloseShop")` (trúng `PlayerShop:CloseShop` / `NpcShop:CloseShop` không tham số) khiến `KL3DClient.exe` ném ngoại lệ C++ `0xE06D7363` lặp liên tục mỗi nhịp.
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`: thêm `KL3DUI.ShopClose()` ẩn khung `Shop_Env` / `NpcShop_Env` / `CityShop_Env` bằng `env.this:Hide()` (cùng cách an toàn tuyệt đối như `KL3DUI.NpcClose()`).
  - `lua/modules/mod_q_bang.lua` và `lua/modules/mod_thuong_nhan.lua`: loại bỏ 100% lời gọi `CloseShop()`, thay bằng `KL3DUI.ShopClose()`.
- **Kiểm tra:** Lua 5.0.1 `PASS` cả 3 file (0 lỗi, 0 `CloseShop`); đã đồng bộ sang worktree `v2`.

### 42t. Sửa `ExitBank`: chạy thẳng tới `Châu Hoa Vinh (62, 62)` trước thay vì bấm thử NPC gần `Tôn Tiến Bảo` (09/12/2026)
- **Nguyên nhân (log `18:32:30`–`18:33:49`):** khi đứng ở `Tôn Tiến Bảo (65, 40)` cách `Châu Hoa Vinh (62, 62)` 22 ô, `Châu Hoa Vinh` chưa nằm trong AOI nên `ExitBank` đi bấm thử `Tiền phu nhân`, `Mạc Tầm`, `Hổ Bảo Bảo` đứng gần đó rồi kẹt.
- **Sửa (`lua/modules/mod_q_bang.lua`):** `ExitBank()` luôn tìm trực tiếp `Châu Hoa Vinh` quanh `(62, 62)`; chưa thấy và cách `(62, 62) > 4` ô thì chạy thẳng tới `(62, 62)` rồi nói chuyện bấm `"Trở về Lạc Dương"`.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đã đồng bộ sang worktree `v2`.

### 42u. Đảo đúng mã dịch chuyển thành thị của `Trịnh Vô Danh`: `805009/27` = Đại Lý, `805009/28` = Tô Châu (09/12/2026)
- Xác minh thực tế từ log `18:35:48`: bấm `805009/28` (`#{BHCS_090219_03}`) đưa ra **Tô Châu (`map 1`)**, nên `805009/27` (`#{BHCS_090219_02}`) là **Đại Lý (`map 2`)**.
- Đã đảo đúng trong `ExitCity()` của `lua/modules/mod_q_bang.lua` và đồng bộ sang worktree `v2`.

### 42v. Tự cho pet ăn khi độ vui vẻ (`Pet:GetHappy`) `< 60` + bổ sung `"tư bổ đan"` vào `PET_KEYS` (09/12/2026)
- `lua/kl3d_ui_helpers.lua`:
  - Xác minh hàm `Pet:GetHappy(i)` trong `KL3DClient.exe`; thêm `PetHappy(i)` (chỉ gọi khi `i = ActivePetIndex() >= 0`, luôn trong biên `Pet:GetPet_Count()`).
  - Thêm `"tư bổ đan"`, `"khẩu lương"`, `"thức ăn"` vào `PET_KEYS` (khớp đúng `Trân Thú Tư Bổ Đan` mua từ Shop Điểm Tặng).
  - Trong `KL3DUI.AutoEat`: ngoài ngưỡng máu pet (`petHpThresh`), tự cho pet ăn khi độ vui vẻ `< 60` (cooldown 5 giây, ghi log `PET_VUI(<số>):...`). Chạy độc lập ở mọi chế độ (Q bang, Khai khoáng, Hái dược, Thương nhân…).
- **Kiểm tra:** Lua 5.0.1 `PASS` (0 lỗi).

### 42w. Bổ sung cổng đi bộ RA khỏi thành bang `(100, 157)` cho toàn bộ thành bang `290..312` + log `NO_PATH` Thương nhân (10/12/2026)
- **Nguyên nhân:** trong `lua/gauto_specs_data.lua`, các thành bang (`290..312`, gồm `295`) chỉ có cạnh 1 chiều đi VÀO qua NPC ở map ngoài, không có cạnh đi RA, nên khi Thương nhân vào thành bang xong thì `FindPathBetweenMaps(295, đích)` trả `NO_PATH` và đứng yên không log.
- **Sửa:**
  - `lua/gauto_adapter.lua` (`GetEdges`): tự động sinh cạnh đi RA cho mọi thành bang `290..312` từ cổng đi bộ phía Nam `(100, 157)` (`gatetype = "kl"`, hỗ trợ `SnapTransport` và bước hẳn vào cổng) ra đúng map ngoài tương ứng (vd `295 → 18 Nhạn Nam`).
  - `lua/modules/mod_thuong_nhan.lua` (`GoNpc`): ghi log cảnh báo mỗi 10 giây khi `GoToMap` trả `NO_PATH`.
- **Kiểm tra:** Lua 5.0.1 `PASS` (0 lỗi); đã đồng bộ sang worktree `v2`.

### 42x. Sửa lệch 1 dòng khi bấm cổng NPC vào thành bang (`UseNpcGate`) + mở rộng cạnh ra `(100, 157)` cho toàn bộ thành bang `205..312` & `597..704` (10/12/2026)
- **Nguyên nhân (log `08:13:56`–`08:13:57`):**
  1. `KL3DUI.NpcOptions()` trả về cả dòng lời chào (`kind == "str"`) ở vị trí 1; `UseNpcGate` không lọc `kind == "id"` nên khi muốn vào `295` (`npcmenuindex1 = 1` → nút bấm #2) lại bấm trúng nút bấm #1 (`277`).
  2. Điều kiện sinh cạnh ra `(100, 157)` ở `42w` chỉ phủ `290..312`, bỏ sót dải thành bang `205..289` (gồm `277`) và `597..704`.
- **Sửa (`lua/gauto_adapter.lua`):**
  - `UseNpcGate`: lọc riêng danh sách dòng bấm được (`kind == "id"`) rồi chọn theo `npcmenuindex1 + 1`, đồng thời ghi rõ tên nút bấm ra log.
  - `GetEdges`: mở rộng tự sinh cạnh ra `(100, 157)` cho toàn bộ thành bang `(205..312)` và `(597..704)` có `npcmenuindex1` trong `0..3`.
- **Kiểm tra:** đã đồng bộ sang worktree `v2`, auto tự hot-reload vào game.

### 42y. Nâng cấp Thương nhân `TN-14`: đọc tồn kho `City:EnumCityShop`, vét cạn tiền ngân phiếu, fallback mức trả phiếu theo cấp & nhịp mua 600ms (10/12/2026)
- Tham khảo hành vi từ `Class106.method_471` của iAuto (xác minh `City:EnumCityShop` có sẵn trong `KL3DClient.exe`), kết hợp với lịch sử chênh lệch giá `HistSpread` của GAutoFree trong `lua/modules/mod_thuong_nhan.lua`:
  1. `CityShopEntry(slot1)` dùng `City:EnumCityShop(slot1)` lấy chính xác số lượng tồn kho (`amount = stock`, `0` = hết hàng) để bỏ qua món hết hàng ngay; ghi log danh sách hàng + giá + tồn kho 1 lần mỗi thành để dễ kiểm tra.
  2. `PickBuy`: ưu tiên món còn hàng (`amount > 0`), đủ tiền (`price <= cash`) có `HistSpread > 0` cao nhất; nếu chưa có lịch sử hoặc món ưu tiên hết hàng / vượt tiền thừa thì tự hạ xuống mua món đắt nhất còn lại `<= cash` để vét sạch tiền trên ngân phiếu.
  3. `NoteMoney`: bổ sung `NoteNeedByLevel()` (`<55: 25v`, `55+: 35v`, `70+: 45v`, `85+: 55v`, `100+: 60v`) làm fallback nếu mô tả phiếu chỉ đọc được 1 số.
  4. Rút nhịp giao dịch `Every("trade")` từ `1200ms` xuống `600ms`.
- **Kiểm tra:** Lua 5.0.1 `PASS` (0 lỗi); đã đồng bộ sang worktree `v2`.

### 42z. Sửa `FindNote()` và `GoodsInBag()` quét đủ 90 ô (`0..89`) để đọc Ngân phiếu & Hàng thương nhân ở ngăn Nhiệm vụ (10/12/2026)
- **Nguyên nhân (log `08:28:50`–`08:29:17`):** `BagMax()` (`GetBaseBag_MaxNum()`) chỉ trả 30 ô của ngăn Đạo cụ (`0..29`), trong khi Ngân phiếu (`40002000`) và Hàng thương nhân (`20400001..20400999`) nằm ở ngăn Nhiệm vụ (`60..89`), khiến `FindNote()` không thấy phiếu dù đã nhận thành công và bấm nhận lặp lại mỗi 3 giây.
- **Sửa (`lua/modules/mod_thuong_nhan.lua`):** thêm `TradeBagMax()` (`>= 90` ô) cho cả `FindNote()` và `GoodsInBag()`, gọi thêm `DoConfirm()` sau khi bấm nhận phiếu, và ghi log ô tìm thấy ngân phiếu 1 lần (`thay ngan phieu o slot ...`).
- **Kiểm tra:** đã đồng bộ sang worktree `v2`, auto tự hot-reload vào game.

### 43. Sửa Thương nhân gọi đúng `City:DoCityShop(slot)`, nâng quét túi `0..149` (ngăn Nhiệm vụ từ slot `116`) & chặn Dịch trạm ở 3 thành chính (10/12/2026)
- **Nguyên nhân (log `08:32:04`–`08:32:06`):**
  1. `BuyGoods` gọi `U().Fn("DoCityShop")` thiếu `self = City` → không gửi được lệnh mua, đóng shop chạy đi ngay mà chưa mua hàng.
  2. Ngân phiếu ở Kiếm Long nằm ở `slot 116` (`def=40002000`), nên ngăn Nhiệm vụ/Thương nhân trải từ `116..145` (quét `120` ô sẽ sót hàng từ slot `120` trở đi).
  3. Lộ trình Thương nhân vẫn lọt cổng NPC Dịch trạm `0(235,322)->1` của `gauto_specs_data.lua` do điều kiện `tlbbCityNpc` chưa kiểm tra `GAutoAdapter.IsTrader()`.
- **Sửa:**
  - `lua/modules/mod_thuong_nhan.lua`: gọi trực tiếp `pcall(City.DoCityShop, City, slot1)` kèm log mỗi lần mua; nâng `TradeBagMax()` lên `150` ô; thêm chẩn đoán 1 lần các method trên `act` của Ngân phiếu để tìm hàm đọc tiền phiếu.
  - `lua/gauto_adapter.lua`: mở rộng `tlbbCityNpc` chặn cổng NPC Dịch trạm ở 3 thành chính khi `GAutoAdapter.IsTrader()` bật để Thương nhân đi bộ 100% qua cổng map thường.
- **Kiểm tra:** đã đồng bộ sang worktree `v2`, auto tự hot-reload vào game.

### 43a. Sửa `ShopOpen()` kiểm tra `CityShop_Env.this:IsVisible()` thay vì cache `City:EnumCityShop` (10/12/2026)
- **Nguyên nhân (log `08:36:38`–`08:36:41`):** `City:EnumCityShop(1)` và `EnumAction(0, "cityshop")` vẫn trả dữ liệu hàng cũ trong RAM sau khi đóng Hiệu buôn, làm `ShopOpen()` trả `true` dù cửa sổ Hiệu buôn đang đóng (`+0xBFCC == 0`) → Auto bỏ qua bước nói chuyện NPC mở *Cửa hàng thương nhân* và gọi `City:DoCityShop(1)` bị client bỏ qua.
- **Sửa (`lua/modules/mod_thuong_nhan.lua`):** `ShopOpen()` kiểm tra trực tiếp `CityShop_Env.this:IsVisible()`; đồng thời xóa `st.tradedAt` khi nạp lại Lua và bắt buộc giao dịch khi đứng trong thành mà túi chưa có hàng.
- **Kiểm tra:** đã đồng bộ sang worktree `v2`, auto tự hot-reload vào game.

### 43b. Đổi nhãn hiển thị `G-Login` → `L-Login` trên giao diện, hộp thoại và log (10/12/2026)
- Đổi toàn bộ chuỗi hiển thị `"G-Login"` sang `"L-Login"` trong `src/KL3DAuto.Gui/MainForm.cs` (menu trên cùng, tooltip, log lỗi), `src/KL3DAuto.Gui/GLogin.cs` (tiêu đề cửa sổ, `MessageBox`, log thao tác profile), và `src/KL3DAuto.Gui/LoginProfiles.cs` (header file, log mở Update client).
- Giữ nguyên tên file lưu tài khoản (`KL3DAuto.accounts`) và các trường nội bộ để không mất danh sách tài khoản đã lưu.

### 43c. Bật sơ đồ Kiếm Long thật (`UseKLGraph = true`) cho Thương nhân & chặn toàn bộ cổng NPC truyền tống ngoài cổng thành bang (10/12/2026)
- **Nguyên nhân (log `08:39:52`):** Thương nhân để `UseKLGraph = false` nên dùng tọa độ Lạc Dương 512×512 của TLBB cũ (`0(85,257)->8`) thay vì Kiếm Long 3D (`kl_map_graph.lua`: `0(159,287)->3 Tung Sơn`), đồng thời lọt cổng NPC Môn phái `17(90,120)->1`.
- **Sửa:**
  - `lua/modules/mod_thuong_nhan.lua`: bật `GAutoAdapter.Config.UseKLGraph = true`.
  - `lua/gauto_adapter.lua`: khi `GAutoAdapter.IsTrader()` bật, chặn toàn bộ cạnh `gatetype == "npc"` không phải cổng vào thành bang (`isGuildCity`), và đưa cờ `"TN"` vào cache key của `GetEdges()`.
- **Kết quả tuyến chuẩn:** `295(100,157) → 18 → 0(159,287) → 3 Tung Sơn → 4 Thái Hồ → 1 Tô Châu → 30 Tây Hồ(39,139) → 225` (100% đường bộ).

### 43d. Tự hạ trần giá (`st.maxAfford`) vét cạn tiền lẻ trên Ngân phiếu ngay cả khi chưa đọc được `cash` (10/12/2026)
- **Nguyên nhân:** ở chế độ Tự chọn, khi mua món đắt nhất (`Lương Thực 7140`) được 4 cái thì hết tiền cho mức `7140`; do `cash == nil`, Auto bấm hụt 2 lần rồi đóng shop bỏ qua tiền lẻ thay vì mua món rẻ hơn (`Chỉ Tản 6000` / `Chỉ Trương 4600` / `Sơ Thái 4000`).
- **Sửa (`lua/modules/mod_thuong_nhan.lua`):** khi một lần gọi `DoCityShop` không làm tăng số hàng trong túi, tự đặt `st.maxAfford = st.lastBuyPrice - 1` để `PickBuy` lập tức chuyển sang mua món rẻ hơn còn lại cho tới khi vét sạch tiền phiếu hoặc đầy túi.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đã đồng bộ sang worktree `v2`.

### 43e. Thêm `KL3D_BagItemParam(slot)` trong `Core.dll` (đọc tiền Ngân phiếu & giá mua/bán thực tế), chờ bán max giá giống iAuto (`> 3.0x`) & hệ số `1.66` cho toàn bộ thành bang (10/12/2026)
- **Xác minh byte trong `KL3DClient.exe`:**
  - `CDataPool::UserBag_GetItem(slot)` = `vtable[33]` (`+0x84`) trên `g_sellPoolPtr`; `tObject_Item::GetIdTable()` = `vtable[21]` (`+0x54`).
  - `CObject_Item::GetItemParamValue` (`0x59EAA0`) đọc `int32` tại `[item+0x4C]` (`param0`) và `[item+0x50]` (`param1`): Ngân phiếu (`cash`, `need`), Hàng thương nhân (`buyPrice`, `sellPrice`).
- **Sửa:**
  - `src/KL3DAuto.Core/dllmain.cpp`: thêm & đăng ký `KL3D_BagItemParam(slot)` trả `"OK|defId|p0|p1"` (bọc `__try/__except`).
  - `lua/modules/mod_thuong_nhan.lua` (`TN-15`): `NoteMoney()` đọc trực tiếp `cash / need` qua `KL3D_BagItemParam`; `SellGoods()` kiểm tra `sellPrice / buyPrice > C.SellRatio` (mặc định `3.0` giống iAuto), chưa đạt max giá thì đứng chờ `TN_CHO_GIA` và ghi log tỉ lệ giá thực tế mỗi 15 giây.
  - `lua/kl3d_ui_helpers.lua`: `KL3DUI.SceneScale(sc)` áp hệ số `1.66` cho toàn bộ dải thành bang `(205..312)` và `(597..704)` (khắc phục lỗi đứng lệch NPC `(149,56)` ở thành `225`).
- **Kiểm tra:** biên dịch `KL3DAuto.Core.dll` MSVC x86 `0` lỗi; Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43f. Sửa lỗi L-Login `attempt to call method 'GetText' (a nil value)` khi đăng nhập (10/12/2026)
- **Nguyên nhân (log `08:55:19`, `08:55:39`):** gọi `LogOn_CheckAccount()` (script bảo vệ của `LoginLogOn_Env`) ngoài môi trường UI gây lỗi `(protected):0: attempt to call method 'GetText' (a nil value)`.
- **Xác minh byte trong `KL3DClient.exe` (`0x004D7320`):** `GameProduceLogin:CheckAccount(user, password)` nhận đúng 2 tham số string (`user`, `password`) và gọi thẳng `CGamePro_Login::CheckAccount`.
- **Sửa (`lua/kl3d_glogin.lua`):** `KL3DLogin.Login(user)` lấy mật khẩu một lần qua `KL3D_TakeSecret()`, gọi trực tiếp `GameProduceLogin:CheckAccount(user, p)` rồi xóa `p = nil`.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đã đồng bộ sang worktree `v2`.

### 43g. Tránh tuyến qua Kính Hồ (`map 5`, khu PK) khi chạy Thương nhân (10/12/2026)
- **Nguyên nhân:** từ Tô Châu (`1`) về Nhạn Nam (`18`), tuyến qua Kính Hồ (`1→5→199→19→18`) và tuyến an toàn qua Lạc Dương (`1→4→3→0→18`) đều bằng 4 bước; trong `kl_map_graph.lua`, cạnh `1→5` đứng trước `1→4` nên BFS chọn đi qua Kính Hồ.
- **Sửa:**
  - `lua/kl_map_graph.lua`: đảo `1 → 4 Thái Hồ` lên trước `1 → 5 Kính Hồ`.
  - `lua/gauto_adapter.lua`: khi `GAutoAdapter.IsTrader()` bật, chặn cạnh đi vào Kính Hồ (`g[4] == 5`) để Thương nhân luôn đi đường an toàn qua `Tô Châu → Thái Hồ → Tung Sơn → Lạc Dương → Nhạn Nam`.
- **Kiểm tra:** đã đồng bộ sang worktree `v2`, auto tự hot-reload vào game.

### 43h. Thương nhân `TN-16`: lưu/khôi phục chiều đi-về bền vững, suy luận từ túi đồ, tìm NPC linh hoạt & đủ bộ mã mở shop iAuto (10/12/2026)
- `lua/modules/mod_thuong_nhan.lua`:
  1. **Lưu & khôi phục trạng thái bền vững (`SaveState` / `LoadState`):** lưu `mode`, `doneTurns`, `origin` (món nào mua ở thành nào) và `cityGoods` (danh sách hàng đặc sản của từng thành) ra file riêng theo tên nhân vật (`%TEMP%/kl3d_tn_<ten>.txt`), tự nạp lại khi out game vào lại hoặc tắt/bật Auto.
  2. **Suy luận chiều đi/về (`InferMode`):** tự suy ra `GO` / `BACK` dựa trên: thiếu phiếu hoặc đủ tiền trả phiếu → `BACK`; đối chiếu hàng đang cầm trong túi với `origin` / `cityGoods` (hàng thành mình → `GO`, hàng thành bạn → `BACK`); thành đang đứng; và chiều đã lưu.
  3. **Tìm NPC linh hoạt (`FindTradeNpc` + `GoNpc`):** tìm NPC Thương nhân theo tên (`Tiền Vi Nhất` / `Thương Nhân` / `Chưởng Quỹ`) bán kính 18 ô quanh `(NpcX, NpcY)` rồi chạy sát tới đúng tọa độ NPC trước khi mở hội thoại (giống iAuto).
  4. **Đủ bộ mã hội thoại iAuto:** Nhận phiếu (`2, 192`), Mở Hiệu buôn (`5, 22024`, `"cửa hàng thương nhân"`), Trả phiếu (`3, 193`), luôn chặn `"quá hạn"` (`7`).
  5. **Không đổi chiều mù khi kẹt mở shop:** ghi log chẩn đoán vị trí + danh sách dòng hội thoại NPC hiện tại rồi đóng mở lại thay vì bỏ hàng chạy về tay không.
- **Kiểm tra:** Lua 5.0.1 `PASS` (0 lỗi, 0 backslash); đã đồng bộ sang worktree `v2`.

### 43i. Thương nhân `TN-17`: nâng cấp `PickBuy` theo bảng giá vàng 3 tầng iAuto + ngưỡng trả FULL phiếu theo cấp + tự đóng bảng chào mừng (10/12/2026)
- **Xác minh từ ảnh thực tế Kiếm Long 3D (`Nhạn môn 4`, cấp 69):**
  - Ô 1 (*Lương Thực*): giá Thấp = `4900`, Trung = `7140`, Cao = `9450` — khớp 100% bảng giá vàng của iAuto (`Class106.cs:34885`).
  - Ngân phiếu cấp 69: mức tối thiểu `15 vàng` (`150000`), mức FULL phiếu `35 vàng` (`350000`).
- **Sửa (`lua/modules/mod_thuong_nhan.lua`):**
  - `PickBuy`: ưu tiên Tầng 1 các món thuộc bảng giá vàng iAuto (`4900, 7140, 9450, 7350, 9800, 12250, 14175, 14280, 14700, 17010, 17850, 18900, 21420, 23625, 28350`) để mua đúng *Lương Thực* ở đáy `4900` thay vì mua nhầm *Sơ Thái* đỉnh `6250`; sau đó mới tới `HistSpread` và vét tiền lẻ `maxAfford`.
  - `NoteMoney`: luôn dùng mức FULL phiếu theo cấp (`NoteNeedByLevel()`, cấp 69 = `350000`) để không trả phiếu non ở mức `150000`.
  - `OpenDialog`: tự đóng ngay hộp thoại chỉ toàn dòng `text` (bảng chào mừng lúc mới vào game) thay vì chờ 15s.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ sang worktree `v2`.

### 43j. Sửa `OpenDialog` kiểm tra `NpcDialogOpen()` thực tế & sửa `KL3D_BagItemParam` đọc `_ITEM*` qua `vtable[47]` (`+0xBC`) (10/12/2026)
- **Nguyên nhân:**
  1. `GetNPCEventList_Num()` giữ cache hội thoại NPC cũ (`30030` ở Tây Hồ) sau khi đóng, khiến `OpenDialog()` ở `225` tưởng hội thoại đã mở và không nói chuyện với `Tiền Vi Nhất`.
  2. `BagItemParamSafe` đọc trực tiếp `[item+0x4C]` trên `tObject_Item*` (ra `0|0`) thay vì gọi `vtable[47]` (`+0xBC`, xác minh từ `0x548640` trong `KL3DClient.exe`) để lấy con trỏ `_ITEM*` trước rồi mới đọc `[_ITEM+0x4C]` (`param0`) và `[_ITEM+0x50]` (`param1`).
- **Sửa:**
  - `lua/modules/mod_thuong_nhan.lua`: `OpenDialog()` kiểm tra `KL3DUI.NpcDialogOpen()` thực sự hiển thị và có dòng `SCRIPT_TN (805012)`; đã live-verify ở `09:39:26` mở Hiệu buôn `225`, mua đúng bảng giá vàng (`Đại Mễ 14175 → Lương Thực 9450 → Chỉ Trương 3600`) và chạy về theo đường an toàn `225→30→1→4→3→0→18→295`.
  - `src/KL3DAuto.Core/dllmain.cpp`: thêm `VF_ITEM_EXTRA = 0xBC / 4` (47) trong `BagItemParamSafe`.
- **Kiểm tra:** biên dịch `KL3DAuto.Core.dll` MSVC x86 `0` lỗi / `0` cảnh báo; đồng bộ worktree `v2`.

### 43k. Sửa `SellOne` fallback sang `ActivateBagItem` khi `KL3D_ShopSell` trả `NO_SHOP` ở Hiệu buôn thành thị (10/12/2026)
- **Nguyên nhân (log `09:39:26`):** `KL3D_ShopSell` kiểm tra shop NPC thường (`Booth`), nên khi mở Hiệu buôn thành thị (`CityShop_Env`) trả về `"NO_SHOP"`, mà `SellOne` lại `return false` ngay thay vì chuyển sang `KL3DUI.ActivateBagItem(g.act, g.slot)` (chuột phải bán như iAuto).
- **Sửa (`lua/modules/mod_thuong_nhan.lua`):** khi `KL3D_ShopSell` trả `"NO_SHOP"` (hoặc lỗi khác), rơi thẳng xuống `U().ActivateBagItem(g.act, g.slot)` để bán; đồng thời nâng giới hạn `st.sellRounds` từ `4` lên `25` để bán hết khi cầm 12–20 bao hàng.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43l. Sửa Dịch trạm môn phái (`990010/<opt>`) & Sửa phó bản Tháp Lâm / Q Khuếch Trương (gọi NPC đệ tử mở đợt quái + bỏ fallback nhắm nhầm pet) (10/12/2026)
- **Nguyên nhân:**
  1. Log `10:39:21`: Dịch trạm `mp0>9` (Ngô Đức Xương → Thiếu Lâm) chuyển mã tên `"Thiếu Lâm"` bị sai thành `"ThiáỨƯu LÃằm"` (không khớp dòng `2:990010/2:Môn Phái - Thiếu Lâm`) → bỏ Dịch trạm, đi bộ qua Tung Sơn.
  2. Log `10:40:54`–`10:41:25`: vào Tháp Lâm (`scene 48`, Q Khuếch Trương) quái chưa ra (`quái dò thấy = 0`) vì chưa nói với NPC `"đệ tử"` bấm dòng loại `10` (cơ chế iAuto `Class106.method_12` trước đó chỉ gán cho scene TLBB `142..150`); đồng thời dòng fallback `NpcFind("", ...)` trong `Fight()` không lọc pet nên nhắm đánh nhầm pet `Xí Nga Biến Dị`.
- **Sửa:**
  - `lua/gauto_adapter.lua`: gắn mã `dtOpt` (`990010/<opt>`) chuẩn từ log cho toàn bộ 9 môn phái (Tinh Túc `0`, Tiêu Diêu `1`, Thiếu Lâm `2`, Thiên Sơn `3`, Thiên Long `4`, Nga Mi `5`, Võ Đương `6`, Minh Giáo `7`, Cái Bang `8`) và ưu tiên bấm theo `script == 990010 and opt == hop.dtOpt`.
  - `lua/modules/mod_q_bang.lua`: bỏ fallback `NpcFind("", ...)` trong `Fight()`; lọc bỏ NPC `"đệ tử"` trong `FindNearestMob()`; trong `InstanceFight()`, khi đang làm Q `KhuyechTruong` tự động tìm NPC `"đệ tử"` (bán kính 35 ô), nói chuyện & bấm dòng loại `10` định kỳ 10 giây (nếu không thấy đệ tử sẽ ghi danh sách NPC quanh đó ra log).
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43m. Phó bản Khuếch Trương (Tháp Lâm): tuần tra tìm đệ tử + bám sát hộ tống `Đệ tử của Thiếu Lâm` bảo kê (10/12/2026)
- `lua/modules/mod_q_bang.lua`:
  - Thêm `ModQBang.PB_POINT.KhuyechTruong` (`(32,32)`, `(24,24)`, `(40,24)`, `(32,42)`) để chạy từ cửa vào `(28,52)` vào giữa bản đồ tìm đệ tử.
  - Tìm NPC đệ tử qua `ListNpcs()` + `U().GL()` (không phân biệt hoa/thường `Đ`/`đ`, bắt đúng `"Đệ tử của Thiếu Lâm"`).
  - Khi đã thấy `escortNpc`, bám sát tọa độ di chuyển của đệ tử (`rad = 12`) để hộ tống bảo kê đánh quái quanh đệ tử; khi quanh đệ tử hết quái mới nói chuyện bấm dòng loại `10` (mỗi 10s).
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43n. Thương nhân `TN-18`: tách rõ Chiều ĐI / Chiều VỀ, đếm lượt ngày (max 8) + lượt đợt riêng từng account & thu gọn UI tab Thương nhân (10/12/2026)
- **`lua/modules/mod_thuong_nhan.lua`:**
  - Tách bạch luồng **Chiều ĐI (`GO`)** (nhận phiếu → mua full phiếu thành mình → sang thành bạn → bán hết max giá `> 3.0x` → mua full phiếu thành bạn → sang `BACK`) và **Chiều VỀ (`BACK`)** (về thành mình → bán hết max giá `> 3.0x` → full phiếu theo cấp thì trả phiếu; chưa full thì thử mua hàng đi thêm vòng, nếu không mua thêm được mà đạt mức tối thiểu thì trả phiếu).
  - Thêm `StartGo()`, `StartBack()`, `GuiInfo()`, đếm riêng `todayTurns` (lưu kèm ngày `YYYY-MM-DD`, tối đa `8/8` ngày) và `sessionTurns` (dừng khi đủ số lượt chọn trong đợt); dừng Auto giữ nguyên chiều đang chạy; chờ max giá vô thời hạn (refresh Hiệu buôn mỗi 60s để nhận chu kỳ giá mới).
- **`src/KL3DAuto.Gui/MainForm.cs`:**
  - Thu gọn ô `Chạy [8] lượt` (`Width = 34`, `Minimum = 1`, `Maximum = 8`).
  - Thêm `_lblTNHomNay` (`Hôm nay: X/8`) và `_lblTNChieu` (`Chiều: ĐI/VỀ | Đợt: X/Y`) ở cuối `grpTN`, cập nhật riêng theo account đang chọn (`RefreshThuongNhanGuiInfo`).
  - Nút **`ĐI`** gọi `StartGo()` + tự bật chạy; nút **`VỀ`** gọi `StartBack()` + tự bật chạy; nút **`Dừng`** tắt chạy giữ nguyên chiều; tự dừng khi nhận `TN_XONG` / `TN_XONG_NGAY`.
- **Kiểm tra:** biên dịch `KL3DAuto.Gui.exe` `0` lỗi; Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43o. Thương nhân: bấm nút `ĐI` / `VỀ` tự động tích bật auto tổng cho nhân vật đang chọn (10/12/2026)
- **Nguyên nhân:** Sau khi đăng nhập bằng L-Login, nhân vật mặc định ở trạng thái `Tạm dừng` (ô tích bên trái tên nhân vật chưa chọn). Khi bấm nút **`ĐI`** hoặc **`VỀ`** trên tab Thương nhân mà quên tích ô đó, `TickAccount` bỏ qua vòng `Step` khiến nhân vật đứng yên.
- **Sửa (`src/KL3DAuto.Gui/MainForm.cs`):** thêm `EnableActiveAccountAuto()` gọi trong `btnDi.Click` và `btnVe.Click` để tự động tích ô bật auto của nhân vật đang chọn trên `_lvChars` nếu đang Tạm dừng.
- **Kiểm tra:** biên dịch `KL3DAuto.Gui.exe` `0` lỗi; đồng bộ worktree `v2`.

### 43p. Bật Dịch trạm NPC cho Khai khoáng / Hái dược / Trồng trọt và các module đi map (10/12/2026)
- **Nguyên nhân (log `15:03:21`):** Trong `lua/kl3d_auto_main.lua`, `GAutoAdapter.Config.UseDichTram` mặc định là `false` và chỉ được bật cho `ModQBang`. Khi `ZzTiểuLinhzZ` chạy Khai khoáng từ Tô Châu (`1`) sang Nhạn Nam (`18`), nhân vật phải chạy bộ vòng 4 map (`1 → 4 → 3 → 0 → 18`) thay vì đi Dịch trạm Tô Châu → Lạc Dương (`1 → 0 → 18`).
- **Sửa (`lua/kl3d_auto_main.lua`):** bật `GAutoAdapter.Config.UseDichTram = true` cho `ModKyNangSong` và toàn bộ các module đi map khác (riêng `ModThuongNhan` vẫn tắt vì cầm ngân phiếu không dịch chuyển được, `ModQBang` giữ theo ô cấu hình riêng).
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43q. Sửa báo nhầm "chưa học Khai khoáng / Hái dược" ngay sau khi chuyển map (10/12/2026)
- **Nguyên nhân (log `15:06:11`):** Ngay sau khi `ZzTiểuLinhzZ` chuyển map `0 → 18`, `GetActionNum("life")` tạm thời trả về `0`. `HasLifeSkill(7)` trả `false` và bị cache 30 giây vào `_hasMine`, khiến Auto tưởng nhầm nhân vật chưa học nghề.
- **Sửa (`lua/modules/mod_ky_nang_song.lua`):** `HasLifeSkill()` trả `nil` khi `GetActionNum("life") <= 0` (chưa nạp xong danh sách kỹ năng sống) và chỉ khóa/cảnh báo khi chắc chắn `== false`.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43r. Nâng cấp toàn diện tab Kỹ năng: bảng tự nạp & ưu tiên kiểu iAuto + khối Buff hỗ trợ định kỳ kiểu GAuto (10/12/2026)
- **`lua/kl3d_ui_helpers.lua`:**
  - Mở rộng `FindAndCastSkill` quét tới `GetActionNum("skill")` (tối đa 120) thay vì giới hạn 40 ô.
  - Thêm `KL3DUI.ListSkills()` đọc toàn bộ kỹ năng nhân vật đã học (`EnumAction(i, "skill")`), trả `defId~tên|...`.
  - Thêm `KL3DUI.CastSkillKey(key)` (hỗ trợ cả `S:<defId>` gọi thẳng không cần kéo ra thanh phím và `F:1..10`) và `KL3DUI.CastBuffKey(key)` (bỏ qua khi đang chết, đang mở hội thoại NPC hoặc Hiệu buôn; tuyệt đối không gọi `Player:GetBuffNumber()` tránh crash).
- **`src/KL3DAuto.Gui/AccountContext.cs` & `src/KL3DAuto.Gui/MainForm.cs`:**
  - Thiết kế lại tab **Kỹ năng** cố định cân đối (không co giật):
    1. **Khối Đánh quái**: nút `Nạp từ game` (tự động nạp 1 lần khi gắn nhân vật mới), bảng `ListView` (`Tên kỹ năng | Delay (s) | Nguồn`), nút `▲`/`▼` đổi thứ tự ưu tiên, ô đặt Delay riêng cho từng chiêu và ô Nhịp tung chiêu chung (`ms`).
    2. **Khối Buff hỗ trợ định kỳ**: nối logic thật cho `_cboxBuffHoTro`, chọn chiêu từ danh sách skill đã nạp của nhân vật (hoặc `F1..F10`), nhập chu kỳ (giây), bấm `Thêm`/`Xóa`, chạy độc lập không lẫn vòng đánh quái (tự tạm dừng khi chết hoặc đang chạy Thương nhân).
    3. **Khối Tự vệ / PK**: giữ khóa (chưa mở API trên Kiếm Long).
  - Lưu riêng `list.attackSkills` và `list.buffSkills` theo từng nhân vật trong `KL3DAuto.ini` (tương thích ngược hồ sơ cũ `F1..F5`).
  - **Tung chiêu thông minh (`CastNextAttackSkill`)**: ưu tiên tung chiêu có `Delay > 0` đã hết hồi từ trên xuống, bỏ qua chiêu đang hồi không mất nhịp, xoay vòng đều các chiêu `Delay = 0s`; mở rộng áp dụng cho **toàn bộ module đánh quái** (Train, Q Bang, Xây dựng, Trừng Ác, Sư Môn, Kỳ Cuộc, Ác Tặc/Ác Bá, Linh Thú, Tàng Bảo Đồ, Q1/Q2).
- **Kiểm tra:** biên dịch `KL3DAuto.Gui.exe` `0` lỗi; Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43s. Nâng cấp tab Tổng hợp (Gói 1) & xóa các mục Kiếm Long chưa hỗ trợ (10/12/2026)
- **`lua/kl3d_ui_helpers.lua`:**
  - `KL3DUI.FightStep(..., targetName, tamDanh, onlyPet)`: hỗ trợ chế độ đánh `->Tên` (tìm đúng quái khớp tên trong phạm vi `Tâm đánh` qua `KL3DUI.NpcFind` + `Player:TalkToNpc`) và `Only pet` (không bật auto đánh nhân vật, chỉ để Pet đánh/AOE).
  - `KL3DUI.RunNgaMyBuff(..., uuTienBoc)`: hỗ trợ `Ư.tiên bọc` — quét toàn bộ thành viên tổ đội hợp lệ trong phạm vi và chọn người có `%HP` thấp nhất để buff trước.
- **`src/KL3DAuto.Gui/MainForm.cs`:**
  - Xóa khỏi giao diện tab **Tổng hợp** và thanh điều khiển nhanh các mục Kiếm Long chưa mở API: `KS`, `Gom` + số lượng, `->Key`, `Q.đoàn`, ô khoảng cách theo sau chưa dùng.
  - Cân đối lại toàn bộ tab **Tổng hợp** rộng đồng bộ `416 px`, nới rộng ô `Map` (`114 px`) với danh sách 33 bản đồ thực tế của Kiếm Long 3D (bỏ `186 - Lâu Lan`), đặt mặc định `Bán kính = 25`.
  - Nối đầy đủ `OnlyPet`, `DanhTheoTen`, `TargetName`, `TamDanhVal`, `NMUuTienBoc` vào cấu hình từng nhân vật và vòng chạy `TickAccount`.
- **Kiểm tra:** biên dịch `KL3DAuto.Gui.exe` `0` lỗi; Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43t. Chuyển chữ màu vàng đậm cho toàn bộ các mục chưa triển khai trên giao diện (10/12/2026)
- **`src/KL3DAuto.Gui/MainForm.cs`:**
  - Cập nhật `Off()` dùng `PendingTextColor = Color.FromArgb(195, 135, 0)` (vàng đậm dễ đọc), đặt `AutoCheck = false` / `ReadOnly = true` thay cho `Enabled = false` để WinForms hiển thị đúng màu chữ vàng (không bị ghi đè xám hệ thống) mà vẫn không thể tích/sửa nhầm.
  - Áp dụng đồng bộ trên toàn bộ giao diện: Menu (`Ẩn danh hiệu, tên pet`), tab Kỹ năng (`Tự vệ / PK`), tab Vật phẩm (`Mua đồ`, `Dùng item theo thời gian`), 14 mục khóa ở tab Nhiệm vụ và toàn bộ các mục chưa làm ở tab Tiện ích (Tổ đội, x2/x4, Pass 2, Báo động...).
- **Kiểm tra:** biên dịch `KL3DAuto.Gui.exe` `0` lỗi; đồng bộ worktree `v2`.

### 43u. Triển khai Đợt 1 tính năng mới: Tổ đội (1 & 2), Nga My (1 & 2), Dùng item theo thời gian & Tự thu Pet theo cấp (10/12/2026)
- **`lua/kl3d_ui_helpers.lua`:**
  - `KL3DUI.EnsurePet(targetIdx, maxPetLevel)`: đọc `Pet:GetLevel()` — nếu pet đang xuất đạt cấp `>= maxPetLevel` thì tự gọi `RecallPet()`, không xuất lại.
  - `KL3DUI.RunNgaMyBuff(..., uuTienBoc, reviveOn)`: bổ sung tự hồi sinh đồng đội tử vong (`hpRatio <= 0` → `SetMainTargetFromList` + tung `Khởi Tử Hồi Sinh`, cooldown 6s).
  - `KL3DUI.RunTeamHelper(...)`: tự đồng ý/từ chối lời mời tổ đội (`DataPool:GetInviteTeamCount`, `Player:AgreeJoinTeam`/`RejectJoinTeam`), tự duyệt đơn xin vào PT khi là đội trưởng (`SendAgreeJoinTeam_Apply`/`SendRejectJoinTeam_Apply`) theo Level & danh sách trắng/đen, và tự lập đội (`Player:CreateTeamSelf`) + mời các acc cùng máy (`InviteTeam`).
  - `KL3DUI.UseItemByName(itemName)`: tìm vật phẩm theo tên trong túi và bấm dùng qua `KL3DUI.ActivateBagItem`.
- **`src/KL3DAuto.Gui/AccountContext.cs` & `src/KL3DAuto.Gui/MainForm.cs`:**
  - Tab **Tổng hợp**: thêm ô `Tự thu Pet khi đạt cấp >=` trong khung Pet; thêm `Tự hồi sinh đồng đội` và `Ưu tiên acc cùng máy` trong khung Buff Nga My.
  - Tab **Vật phẩm**: mở khóa và nối thật `Dùng item theo thời gian` + nút `DS` (`Tên vật phẩm:Số phút`, lưu riêng `list.timedItems`).
  - Tab **Tiện ích**: mở khóa và nối thật toàn bộ khung **Hỗ trợ tổ đội** (`Level >=`, `Đồng ý lời mời` + DS, `Cho vào pt` + DS, `D. sách cấm pt` + DS, và `Tự lập đội & mời các acc cùng máy`).
- **Kiểm tra:** biên dịch `KL3DAuto.Gui.exe` `0` lỗi; Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43v. Triển khai Đợt 2 (Tự sửa đồ, Tự cộng điểm tiềm năng, xuống ngựa phó bản) & Nâng cấp Ẩn game kiểu iAuto (chống tự hiện lại + giảm GPU/RAM) (10/12/2026)
- **`lua/kl3d_ui_helpers.lua`:**
  - Thêm `KL3DUI.AutoRepairAll(nowMs)` (`NpcShop:RepairAll()` khi `IsNpcShopOpen()`) và `KL3DUI.AutoAddStats(statIdx, nowMs)` (`Player:GetData("POINT_REMAIN")` + `Player:SendAskManualAttr(...)` — đã xác minh trực tiếp trong binary `KL3DClient.exe`).
- **`lua/modules/mod_q12_to_chau.lua`, `mod_ky_cuoc.lua`, `mod_tang_bao_do.lua`:**
  - Bổ sung tự xuống ngựa (`GAutoAdapter.Ride(false, nowMs)`) trước khi gọi `FightStep` đánh quái trong phó bản/sự kiện (tránh kẹt trên ngựa không đánh quái).
- **`src/KL3DAuto.Gui/MainForm.cs`:**
  - Tab **Vật phẩm**: thêm `Tự sửa trang bị khi mở shop`.
  - Tab **Tiện ích (Khác)**: thêm `Tự cộng điểm tiềm năng` (Thể lực / Cường lực / Nội lực / Trí lực / Thân pháp).
  - **Ẩn game kiểu iAuto (`ToggleGameWindow` + watchdog ở đầu `TickAccount`):** thu nhỏ `SW_SHOWMINNOACTIVE (7)` trước rồi mới `SW_HIDE (0)` để Direct3D giảm tải GPU/CPU, kết hợp `SetProcessWorkingSetSize(h, -1, -1)` nén RAM định kỳ; tự kiểm tra `IsWindowVisible()` mỗi ~1.5s và ẩn lại ngay nếu game tự bật hiện khi đổi map/reset D3D; khi hiện lại gọi `SW_SHOW (5)` + `SW_RESTORE (9)`.
- **Kiểm tra:** biên dịch `KL3DAuto.Gui.exe` `0` lỗi; Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43w. Sửa lỗi đứng yên trong phó bản Tháp Lâm / Khuếch Trương (`PB_DANH_TRAIN` deadlock bán kính `rad=8` vs `C.BanKinh=15`) (10/12/2026)
- **Nguyên nhân (log `16:25:05`–`16:25:08`):** `PB_POINT.KhuyechTruong` đặt `rad = 8` nhưng `InstanceFight` chỉ nâng chứ không hạ `C.BanKinh` (`15`) xuống `rad`, còn `Fight()` không đọc `aim.rad`. Nhân vật ở `(28, 52)` cách điểm `(16, 48)` `12.6` ô: `FightStep` thấy `12.6 <= 15` nên đứng yên trả `TRAIN`, còn `InstanceFight` thấy `12.6 > 8` nên không bao giờ đếm 3s chuyển điểm tìm đệ tử.
- **Sửa (`lua/modules/mod_q_bang.lua`):** `Fight()` ưu tiên dùng `aim.rad` nếu có, và `InstanceFight` gán trực tiếp `C.BanKinh = rad` trước khi gọi `Fight()`.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43x. Phó bản Khuếch Trương (Tháp Lâm): cấm gọi ngựa xuyên suốt phó bản & đồng bộ bán kính 15 quanh đệ tử (10/12/2026)
- **Nguyên nhân (log `16:27:59`–`16:28:06`):** Nhánh hộ tống đệ tử (`escortNpc`) trả về trước đoạn đặt `GAutoAdapter.Config.RideDist = 0`, khiến nhân vật tự lên ngựa trong phó bản rồi bị quái đánh ngắt không xuống ngựa được; bán kính dò quái (`15`) cũng lệch bán kính đánh (`12`).
- **Sửa (`lua/modules/mod_q_bang.lua`):** đặt `RideDist = 0` và kiểm tra xuống ngựa ngay đầu `InstanceFight` (phục hồi trước mọi `return`), đồng bộ bán kính đánh quanh đệ tử = `15`.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43y. Sửa `PbMobsNear` đếm nhầm `Đệ tử của Thiếu Lâm` là quái khiến không bấm vào NPC đệ tử (10/12/2026)
- **Nguyên nhân (log `16:31:48`):** `PbMobsNear()` chưa lọc bỏ NPC chứa `"đệ tử"` như `FindNearestMob()`, nên `PbMobsNear(escortNpc.x, escortNpc.y, 15)` luôn trả `>= 1` (đếm chính `Đệ tử của Thiếu Lâm`) → điều kiện `mobNear == 0` để chạy tới bấm vào đệ tử không bao giờ xảy ra.
- **Sửa (`lua/modules/mod_q_bang.lua`):** lọc bỏ NPC chứa `"đệ tử"` trong `PbMobsNear()`.
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 43z. Sửa `InInstance(scene)` so nhầm tên map hiện tại cho `st.qScene` gây kẹt `KHONG_CO_DUONG` ở Cái Bang Tửu Diếu (10/12/2026)
- **Nguyên nhân (log `16:55:14`):** Khi vừa bước vào phó bản `Cái Bang Tửu Diếu (scene 57)`, dòng `if st.q and InInstance(57) and not InInstance(10)` gọi `InInstance(10)`. Do `InInstance` luôn đọc `U().SceneName()` (tên map đang đứng `"Cái Bang Tửu Diếu"`) so với `GetCurrentSceneNameById(10)` (`"Cái Bang Tổng Đà"`), nó kết luận nhầm `scene 10` cũng là phó bản → không hủy hàng đợi cũ `MOVE(91,98, map 10)` → kẹt `KET_LO_TRINH_KHONG_CO_DUONG`.
- **Sửa (`lua/modules/mod_q_bang.lua`):** `InInstance(scene)` chỉ so sánh `U().SceneName()` khi `scene == U().GetScene()`; với `scene` khác chỉ kiểm tra đường về Lạc Dương (`FindPathBetweenMaps(scene, 0)`).
- **Kiểm tra:** Lua 5.0.1 `PASS`; đồng bộ worktree `v2`.

### 44a. [L1] Cảnh báo Thương nhân đang tích "Chỉ chạy" & xử lý `KET_HAN` khi tới NPC (10/12/2026)
- **Nguyên nhân:** Khi tích ô `"Chỉ chạy"` (`cboxTNRunOnly=1`), Thương nhân bỏ qua toàn bộ bước Lĩnh phiếu, mua bán và Trả phiếu, dễ gây hiểu nhầm là lỗi không chạy lộ trình.
- **Sửa:**
  - `lua/modules/mod_thuong_nhan.lua`: nâng `TN_VER` lên `TN-19`; trong `ModThuongNhan.Step` cảnh báo mỗi 60s khi `cfg.RunOnly` đang bật; trong `GoNpc` bắt trạng thái `KET_HAN` từ `MoveTo` để dừng đi vòng và ghi log 30s/lần.
  - `src/KL3DAuto.Gui/MainForm.cs`: nút `ĐI` và `VỀ` gọi `LogT` cảnh báo ngay nếu `_cboxTNRunOnly.Checked` đang bật.

### 44b. [L2] Khai khoáng / Hái dược & Trồng trọt bỏ bọc / Người Rơm không tới được (10/12/2026)
- **Nguyên nhân:** `ModKyNangSong.StepGather` gọi `GAutoAdapter.MoveTo` nhưng bỏ qua trạng thái trả về, không `MarkTaken` bọc bị kẹt địa hình nên đứng kẹt hàng giờ tại một bọc.
- **Sửa (`lua/modules/mod_ky_nang_song.lua`):**
  - Theo dõi `G.stuck[TakenKey(t)]` và `G.goSince` cho cả nhánh Khoáng/Dược (`opts.touch`) lẫn nhánh thu hoạch Trồng trọt (`dTarget > 3.0`): khi `mvs == "KET_HAN"`, số lần kẹt `>= 6`, hoặc đi cùng 1 bọc `>= 60s` thì `MarkTaken`, xóa `G.cur`, nhả `Claim`, ghi log bỏ bọc và trả `"BO_BOC_KET"`.
  - Áp dụng cơ chế tương tự cho đoạn chạy tới Người Rơm trong `StepTrongTrot`: khi kẹt `>= 6` lần / `KET_HAN` / quá 60s thì ghi log, loại `tt.auto` vào `tt.autoBad` hoặc chuyển sang NPC còn lại (nếu có) và trả `"TT_KET_NPC..."`.

### 44c. [L3] Q bang phó bản Khuếch Trương bỏ điểm tuần tra không tới được (10/12/2026)
- **Nguyên nhân:** Vòng `InstanceFight` chưa có timeout khi chưa tới điểm nên kẹt đến hết 15 phút; ngoài ra Q Khuếch Trương có nhiều phó bản khác nhau với scene ID động (đã chỉnh lại cách lọc theo **tên** map ở mục 44h).
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - Trong nhánh chưa tới điểm (`else` của `Dist <= rad`), theo dõi `P.goSince` và `GAutoAdapter._mv.stuckCount`: quá 45s hoặc `stuckCount >= 6` thì bỏ điểm, chuyển sang điểm kế (hoặc đánh quanh chỗ vào nếu chỉ có 1 điểm), ghi log và đặt lại `P.goSince = nil`, `ResetStuck()`.

### 44d. [L4] `GAutoAdapter.MoveTo` giới hạn số lần đi vòng cùng map (`MaxStuck` → `KET_HAN`) (10/12/2026)
- **Nguyên nhân:** `MoveTo` cùng map tăng `mv.stuckCount` không giới hạn và luôn trả `true, "DI_VONG"`, khiến các module không biết đích bị kẹt hẳn.
- **Sửa (`lua/gauto_adapter.lua`):**
  - Thêm `GAutoAdapter.Config.MaxStuck = 12` (mặc định ~1 phút; `<= 0` giữ hành vi cũ).
  - Khi `mv.stuckCount >= MaxStuck` thì ghi log 1 lần cho đích đó (`mv.ketLogged`) và trả `false, "KET_HAN"`; reset `stuckCount` và `ketLogged` khi đổi đích hoặc `ARRIVED`.

### 44e. [L5] Sửa lỗi font log Q bang khi ra thành bang (10/12/2026)
- **Nguyên nhân:** `mod_q_bang.lua` dòng 613 đặt các chuỗi UTF-8 (`"thành đích="`, tên thành, `", dòng: "`) vào tham số `raw` của `Log()` nên không được chuyển sang mã VISCII của game.
- **Sửa (`lua/modules/mod_q_bang.lua`):** Chuyển toàn bộ phần chữ UTF-8 qua `KL3DUI.ToGame(...)`, chỉ giữ nguyên `c.name` và `pick.text` (vốn đã là VISCII của game) rồi gọi `GAutoAdapter.Log`.

### 44f. [L6] Cập nhật chuỗi phiên bản `KL3DUI.Version` (10/12/2026)
- **Sửa (`lua/kl3d_ui_helpers.lua`):** Cập nhật `KL3DUI.Version = "44f / dong bo review L1-L7 (10/12)"` thay cho bản cũ `05/12`.

### 44g. [L7] Tách `PoolInit()` độc lập khỏi `SellInit()` cho `KL3D_BagItemParam` (10/12/2026)
- **Nguyên nhân:** `Lua_KL3D_BagItemParam` trước đây đòi hỏi `g_sellInit == 1`, nên nếu mẫu byte `CGShopSell` lệch khi game cập nhật thì hàm đọc tiền ngân phiếu cũng trả `OFF`.
- **Sửa (`src/KL3DAuto.Core/dllmain.cpp`):**
  - Thêm `g_gsDataPool` (dò `CDataPool` / `tDataPool` qua RTTI + `ResolveGlobal`) và `PoolInit()` (ưu tiên RTTI, dự phòng `g_sellPoolPtr` từ `SellInit()`). Chặn `ResolveGlobalSafe` trả `base + 0` khi `oldRva == 0` và không thấy RTTI.
  - `BagItemParamSafe` / `Lua_KL3D_BagItemParam` dùng `PoolInit()` và `g_poolPtr`, không còn phụ thuộc `g_sellInit == 1`.
- **Kiểm tra:**
  - Biên dịch thử `dllmain.cpp` bằng MSVC 2019 (`cl /O2 /LD /MT`): **0 lỗi**.
  - `Build_Auto.bat`: `KL3DAuto.Bridge.exe` build **0 lỗi**; `KL3DAuto.Gui.exe` biên dịch **0 lỗi C#** nhưng chưa ghi đè được `bin\KL3DAuto.Gui.exe` (`CS0016`) và `bin\KL3DAuto.Core.dll` đang bị game/Auto đang mở giữ khóa — cần tắt Auto (và tắt game nếu muốn cập nhật `Core.dll`) rồi chạy lại `Build_Auto.bat`.

### 44h. [R1] Q Khuếch Trương: chọn bộ điểm tuần tra theo tên map ("Trường võ"), không lọc theo scene ID (11/12/2026)
- **Nguyên nhân:** Phó bản Q Khuếch Trương có scene ID động (log thực tế: "Trường võ" vào scene 58/79/48, còn "Ngũ Thần Động" vào scene 54). Lọc theo ID `48/53` tắt nhầm bộ điểm khi vào lại "Trường võ".
- **Sửa (`lua/modules/mod_q_bang.lua`):** So `U().SceneName()` chứa `"Trường võ"` (qua `U().GL(U().ToGame("Trường võ"))`) mới dùng `PB_POINT.KhuyechTruong`; các phó bản khác (vd "Ngũ Thần Động") đánh quanh vị trí vào (`P.x, P.y`, `rad = 30`). Giữ nguyên cơ chế bỏ điểm không tới được (45s / `stuckCount >= 6`).

### 44i. [R2] Trồng trọt: sửa lỗi đánh dấu nhầm Người Rơm & chống lặp log khi kẹt (11/12/2026)
- **Sửa (`lua/modules/mod_ky_nang_song.lua`):**
  - Chỉ đánh dấu `tt.autoBad` khi `npc.auto` là true, và phân biệt đúng `tt.auto` (NPC 1) / `tt.auto2` (NPC 2) thay vì kiểm tra `if tt.auto`.
  - Bọc dòng log `"bo chay toi Nguoi Rom"` bằng `Every("tt_ket_" .. targetIdx, nowMs, 30000)` và gọi `GAutoAdapter.ResetStuck()` khi chuyển NPC.

### 44j. [R3] `GAutoAdapter.MoveTo`: tự thử lại sau 30s khi `KET_HAN` & thêm `ResetStuck()` (11/12/2026)
- **Nguyên nhân:** `stuckCount` chỉ reset khi đổi đích hoặc `ARRIVED`, khiến các module giữ nguyên đích (Q bang đi tới NPC, `KLQuest.TalkAt`, Thương nhân `GoNpc`, Trồng trọt NPC cài tay) bị kẹt `KET_HAN` vĩnh viễn.
- **Sửa (`lua/gauto_adapter.lua`):**
  - Thêm `GAutoAdapter.ResetStuck()` để module chủ động xóa trạng thái kẹt khi đổi kế hoạch.
  - Ghi `mv.ketAt = nowMs` khi vào `KET_HAN`; sau 30s tự reset `stuckCount/ketLogged/ketAt` để thử thêm 1 vòng đi vòng (12 lần). Reset `ketAt` khi đổi đích hoặc `ARRIVED`.

### 44k. [R4] Vòng tuần tra `Patrol.Step`: bỏ điểm `KET_HAN` & phát hiện `KET_CUNG` dừng tuần tra (11/12/2026)
- **Nguyên nhân:** Kẹt tại `(105,268)` map 18 xảy ra ở vòng tuần tra điểm (`GAutoAdapter.Patrol.Step`), không chỉ lúc chạy tới bọc; `Patrol.Step` trước đây không bỏ điểm khi nhận `KET_HAN`.
- **Sửa:**
  - `lua/gauto_adapter.lua`: trong `Patrol.Step`, khi gặp `KET_HAN` thì ghi log bỏ điểm, tăng `st.idx`, gọi `ResetStuck()` và trả `"BO_DIEM_KET"`. Nếu 3 điểm liên tiếp `KET_HAN` từ cùng một vị trí (lệch `< 3` ô) thì đánh dấu `st.ketCung = true`, ghi log 60s/lần `"Nhân vật kẹt cứng tại (x,y) map m, hãy kéo ra bằng tay."` và trả `"KET_CUNG"` (tự hồi phục nếu người chơi kéo nhân vật ra `>= 3` ô hoặc đổi map).
  - `lua/modules/mod_ky_nang_song.lua`: bỏ qua gọi ngựa `RideIfFar` và dừng tuần tra trả `"KNS_KET_CUNG"` khi `Patrol.ketCung` đang bật; cập nhật `KL3DUI.Version = "44k / review lan 2 R1-R4 (11/12)"`.

### 44l. Pop-up "Hướng nào?" chi tiết từng bước & ép chế độ Thương nhân khi tính lộ trình (11/12/2026)
- **Nguyên nhân:** Nút `"Hướng nào?"` trước đây chỉ in 1 dòng gộp ra log (`DescribePath`), khó đọc và khi Thương nhân chưa bật thì tính nhầm đường dùng NPC truyền tống / không bật `UseKLGraph`.
- **Sửa:**
  - `lua/gauto_adapter.lua`:
    - Thêm cờ `GAutoAdapter._forceTrader` ngay đầu `GAutoAdapter.IsTrader()`.
    - Thêm `GAutoAdapter.DescribePathEx(fromId, toId, asTrader)` (giữ nguyên `DescribePath` cũ): tạm bật `_forceTrader` và `Config.UseKLGraph = true` khi `asTrader = true`, gọi `FindPathBetweenMaps` trong `pcall` rồi khôi phục cờ; trả `"BAD" | "SAME" | "NO_PATH"` hoặc từng bước ngăn bằng `string.char(10)` dạng 9 trường `stt|mapid|mapname|kieu|ghichu|x|y|tomapid|tomapname` (đổi UTF-8 sang mã game qua `GN` / `KL3DUI.ToGame`).
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - `btnHuong.Click` gọi `ShowThuongNhanPathPopup`: mở `Form` riêng (`668x440`, `FixedDialog`, `CenterParent`) gồm tab **Chiều ĐI**, **Chiều VỀ**, và **Từ chỗ đang đứng** (khi không đứng ở thành mình/thành bạn, đích theo chiều từ `ModThuongNhan.GuiInfo()`).
    - Mỗi tab có `ListView` 6 cột (`Bước | Đang ở map | Cách đi | Tọa độ cổng/NPC | Sang map | Ghi chú`), dòng `Tổng: N bước`, nút **Sao chép** (copy toàn bộ lộ trình vào Clipboard) và **Đóng**; vẫn `AppendLog` tóm tắt số bước.
  - `lua/kl3d_ui_helpers.lua`: cập nhật `KL3DUI.Version = "44l / pop-up Huong nao + R1-R4 (11/12)"`.
- **Kiểm tra:** Lua 5.0.1 `PASS`; biên dịch thử `KL3DAuto.Gui.exe` bằng `csc.exe`: **0 lỗi** (file `bin\KL3DAuto.Gui.exe` đang bị Auto chạy giữ khóa nên cần tắt Auto rồi chạy lại `Build_Auto.bat`).

### 44m. Thương nhân (TN-20): chẩn đoán mở shop, chờ 4s giữa các lần bấm & dừng sau 3 vòng khi thành bạn không mở cửa hàng (11/12/2026)
- **Nguyên nhân (log 00:15–00:16, xác nhận bấm tay 00:20):** Tại thành bạn `279`, server từ chối mở cửa hàng thương nhân cho nhân vật này (kể cả bấm tay), khiến Auto lặp vô hạn `[DIAG] Khong mo duoc shop` mỗi 16s.
- **Sửa (`lua/modules/mod_thuong_nhan.lua`):**
  - Nâng `TN_VER` lên `"TN-20 chan doan mo shop + dung sau 3 vong (11/12)"`.
  - **Chẩn đoán mở shop:** sau khi `TalkOption(OPTS_SHOP, ...)` bấm thành công, chờ 1,5s (`st.shopClickAt`) rồi ghi 1 lần mỗi thành `[DIAG_SHOP]` gồm kết quả click, trạng thái hiện của `CityShop_Env`, `NpcShop_Env`, `Shop_Env`, `Quest_Env`, `IsNpcShopOpen()`, có item ở `CityShopEntry(1)` / `boothitem`, và `IsMounted()`.
  - **`ShopOpen()` phòng hờ:** kiểm tra đủ `CityShop_Env`, `NpcShop_Env`, `Shop_Env`, `IsNpcShopOpen()` và trả kèm loại khung (`"city"` / `"npc"`).
  - **Chống bấm đè:** tăng khoảng cách bấm dòng mở shop từ 2,5s lên **4s**.
  - **Dừng sau 3 vòng (~45s):** ghi log rõ `"Thương nhân: thành bạn <id> không mở cửa hàng cho mình, hãy đổi thành bạn."` kèm chẩn đoán, **giữ nguyên chiều ĐI** (không tự quay về khi còn hàng), trả `"TN_KHONG_MO_SHOP_DUNG"`. Tự chạy lại ngay khi người dùng đổi ID thành bạn hoặc bấm **ĐI** / **VỀ**.
- **Kiểm tra:** Lua 5.0.1 `PASS` (chỉ sửa Lua, game tự nạp lại không cần build).

### 44n. [KK-01] Đào khoáng bị kẹt dưới vực: chặn học hệ số sai, vệt đường thoát kẹt & danh sách đen bọc 30 phút (11/12/2026)
- **Nguyên nhân (log 11/12, ZzTiểuLinhzZ, map 18 Nhạn Nam):** Mỏ nằm trên vực khiến nhân vật chạy xuống dưới vực, chạm không thu được rồi mọi lệnh `AutoRunToTarget` sau đó đều trả `ok` nhưng nhân vật đứng yên; đồng thời `MoveTo` học nhầm hệ số tọa độ map 18 = `0.632` làm lệch toàn bộ tọa độ đọc sau đó.
- **Lý do làm bằng Lua (quy tắc 1):** Di chuyển hiện đã dùng hàm của chính game `AutoRunToTarget`; `Core.dll` chưa có hàm đi thẳng (click-move) và việc dò hàm đó cần thử trực tiếp trên game, để bước sau.
- **Sửa:**
  - `lua/gauto_adapter.lua`:
    - **Chặn học hệ số sai (`MoveTo`):** bỏ qua nếu `f < 0.95`; làm tròn `f = 1` nếu `0.95 <= f <= 1.05`.
    - **Vệt đường đi & thoát kẹt:** thêm `GAutoAdapter._trail`, `TrailRecord(nowMs)` (ghi tối đa 12 điểm cách nhau `>= 4` ô mỗi 3s, gọi đầu `MoveTo`) và `Unstick(nowMs)` (ghi log chẩn đoán, xuống ngựa bằng `Ride(false)` không gọi `Ride(true)`, lùi theo vệt từ mới tới cũ từng đoạn `<= 4` ô bằng `AutoRunToTarget` 2 tham số, hết vệt thì thử 8 hướng `0°..315°`, luật đổi vị trí `>= 1.5` ô / `4500ms`, cách điểm bắt đầu `>= 8` ô là `UNSTICK_OK`).
    - **`Patrol.Step`:** thêm cờ `st.unsticking` chạy `Unstick` trước khi vào `st.ketCung` khi `ketRun >= 3`; khi `st.ketCung` đang bật thì cứ mỗi `120000ms` thử lại `Unstick` 1 lần.
    - **Log chẩn đoán (`MoveTo`):** thêm `act=%s cuoi=%d` vào dòng log `"Ket tai (...)"`.
  - `lua/modules/mod_ky_nang_song.lua`:
    - Nâng `KD_VER` lên `"KD-3 vuc + thoat ket (11/12)"`.
    - Thêm danh sách đen dài hạn `Gather.bad` theo tọa độ `scene:x:y` (`BAD_TTL_MS = 1800000` / 30 phút), lưu file `%TEMP%\KL3DAuto_BocKhongToi.txt` (`BadLoad`/`BadSave`/`IsBad`/`MarkBad`), lọc bỏ trong `StepGather`.
    - Theo dõi tiến độ `G.goBest`/`G.goBestAt`: nếu khoảng cách không giảm `>= 1` ô trong `6000ms` khi `dTarget < 15` thì `MarkBad(..., "khong lai gan duoc (vuc?)")` và trả `"BO_BOC_KET"`.
    - Hạ ngưỡng kẹt trong `CheckMoveStuck` từ `sc >= 6` xuống `sc >= 2` và gọi `MarkBad`; thêm `MarkBad(..., "cham 3 lan khong thu duoc")` tại nhánh `BOC_KHONG_THU_DUOC`.
    - Thêm `ModKyNangSong._noRideUntil` (chặn `RideIfFar` trong `8000ms` sau `BO_BOC_KET` / `BOC_KHONG_THU_DUOC`).
    - Khi `Patrol.unsticking` đang bật, `StepKhoangDuoc` bỏ qua `StepGather` và gọi thẳng `GAutoAdapter.Patrol.Step`.
  - `lua/kl3d_ui_helpers.lua`: cập nhật `KL3DUI.Version = "44n / KK-01 dao khoang ket vuc (11/12)"`.
- **Chỉnh sau review (KK-01b):**
  - `lua/gauto_adapter.lua`: thêm `GAutoAdapter._noRideUntil` chặn gọi ngựa trong `RideFirst` (đặt 8s khi `Unstick` bắt đầu / `UNSTICK_OK`, đồng bộ từ `mod_ky_nang_song.lua`).
  - `lua/modules/mod_ky_nang_song.lua`: giới hạn `IsBad`/`MarkBad`/`goBest`/`sc >= 2`/`_noRideUntil` trong `StepGather` chỉ cho Khoáng/Dược (`opts.touch`, Trồng trọt giữ `sc >= 6` + log cũ); `StepKhoangDuoc` bỏ qua `StepGather` cả khi `P.ketCung`.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, `%` ngoài `string.format`, `gmatch`/`match`, `...`, `select`, `:` trên chuỗi, `L[`, dấu `\` trong chuỗi; mọi lời gọi hàm game bọc `pcall`). Chưa chạy lệnh terminal kiểm tra biên dịch theo yêu cầu brief.

### 44o. [QB-01] Q Khuếch Trương: tuần tra 5 điểm cho mọi phó bản trừ danh sách loại trừ (`PB_KT_NO_PATROL`) (11/12/2026)
- **Nguyên nhân (hồi quy của 44h, log 11/12 ZzTiểuLinhzZ):** Mục 44h chỉ bật `PB_POINT.KhuyechTruong` khi tên map chứa `"Trường võ"`, khiến các phó bản Khuếch Trương khác như `"Cái Bang Tửu Diếu"` rơi vào nhánh đánh quanh chỗ vào (`P.x, P.y, rad=30`) và đứng yên 15 phút không đi tìm NPC đệ tử.
- **Sửa:**
  - `lua/modules/mod_q_bang.lua`:
    - Thêm `ModQBang.PB_KT_NO_PATROL = ModQBang.PB_KT_NO_PATROL or { "Ngũ Thần Động" }` ngay cạnh `ModQBang.PB_POINT.KhuyechTruong` (danh sách phó bản Khuếch Trương không dùng bộ điểm tuần tra).
    - Trong `InstanceFight`: đổi điều kiện chọn `wantCfg` cho `chu.id == "KhuyechTruong"` sang tuần tra 5 điểm mặc định cho mọi phó bản, chỉ đặt `wantCfg = nil` khi tên map khớp tên trong `PB_KT_NO_PATROL` (so bằng `U().GL(U().ToGame(ten))` + `string.find(..., 1, true)`). Giữ nguyên `P.cfgDisabled` và cơ chế bỏ điểm không tới được.
    - Ghi log 1 lần khi chọn cấu hình: `"Q bang: phó bản Khuếch Trương - <tên map>: tuần tra 5 điểm tìm đệ tử"` hoặc `"đánh quanh chỗ vào (danh sách loại trừ)"` qua hàm `Log` sẵn có (giữ nguyên mã VISCII cho tên map và chuyển `U().ToGame` cho phần chữ tiếng Việt phía sau).
    - Cập nhật comment phía trên khối chọn `wantCfg`.
  - `lua/kl3d_ui_helpers.lua`: cập nhật `KL3DUI.Version = "44o / QB-01 Khuech Truong tuan tra moi pho ban (11/12)"`.
- **Kiểm tra:** Đã rà soát thủ công đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, `%`, `gmatch`/`match`, `...`, `select`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không chạy lệnh terminal theo yêu cầu brief.

### 44p. [QB-02] Q Khuếch Trương: nhớ vị trí đệ tử 30 giây tránh chạy đi chạy lại giữa map (11/12/2026)
- **Nguyên nhân (log 09:32:54–09:33:22, Cái Bang Tửu Diếu, sau QB-01):** Trong `InstanceFight`, `escortNpc` chỉ đọc từ `ListNpcs()` của chu kỳ hiện tại. Khi danh sách NPC chập chờn / đệ tử lúc thấy lúc không, trạng thái đổi liên tục mỗi ~3,5s giữa `PB_DETU_DI` (chạy tới đệ tử) và `PB_DANH_LENBAI_MOVING` (chạy về điểm tuần tra `(48,48)`), khiến nhân vật chạy qua lại giữa map.
- **Sửa:**
  - `lua/modules/mod_q_bang.lua`: trong `InstanceFight` (khối `if chu and chu.id == "KhuyechTruong" then`):
    - Khi thấy `escortNpc` trong `ListNpcs()`: bật cờ cục bộ `liveDetu = true`; nếu `P.detuSeen` trước đó là `nil` thì ghi log `"Q bang: phó bản Khuếch Trương - thấy đệ tử <tên> tại (x,y)"` (dùng `Log`, tên giữ nguyên mã game); lưu `P.detuSeen = { x, y, name, sid, at = nowMs }`.
    - Khi chu kỳ hiện tại không thấy nhưng `P.detuSeen` còn trong 30s (`nowMs - P.detuSeen.at <= 30000`, nếu `nowMs < at` thì đặt lại `at = nowMs`): dùng `escortNpc = P.detuSeen` và tính `bd = U().Dist(pxD, pyD, escortNpc.x, escortNpc.y)` để tiếp tục tiến về phía đệ tử thay vì quay về điểm tuần tra.
    - Chặn gọi `NpcTalk` từ vị trí nhớ: nhánh `PB_DETU_NOI` chỉ chạy khi `liveDetu` là `true`; nếu không thấy thật mà `bd <= 4` thì rơi xuống nhánh hộ tống gọi `Fight({ x, y, scene, rad = 15 })`.
    - Quá 30s không thấy lại: xóa `P.detuSeen = nil`, ghi log `"Q bang: phó bản Khuếch Trương - mất dấu đệ tử, tuần tra tiếp"` và quay lại tuần tra điểm như cũ.
    - Kiểm tra lại nhánh `if escortNpc then ... return r end` đứng trước phần tuần tra điểm: không cần đổi.
  - `lua/kl3d_ui_helpers.lua`: cập nhật `KL3DUI.Version = "44p / QB-02 nho vi tri de tu (11/12)"`.
- **Kiểm tra:** Đã rà soát thủ công đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, `%`, `gmatch`/`match`, `...`, `select`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không chạy lệnh terminal theo yêu cầu brief.

### 44q. [QB-03] Q Khuếch Trương: hộ tống đệ tử ra cửa theo `sid`, tránh cửa phó bản & luôn hủy Q hỏng (11/12/2026)
- **Nguyên nhân (log 09:52–09:54, Ngũ Thần Động, xác nhận Sandy 11/12):** Sau khi nói chuyện, đệ tử tự đi ra cửa nhưng biến mất khỏi `ListNpcs()` (có thể do tên rỗng hoặc đổi trạng thái), sau 30s mất dấu nhân vật quay về đánh quanh chỗ vào (ngay cửa) khiến nhân vật đi qua cửa ra khỏi phó bản khi đệ tử còn sống => Q hỏng (`600026 HONG`). Sau khi Q hỏng, Auto không hủy Q vì khối hủy Q thất bại đang bị giới hạn bởi `C.HuyNguyenLieu or C.HuyQP600032`, dẫn đến lặp nói chuyện Đinh Xuân Thu 18 phút.
- **Sửa:**
  - `lua/modules/mod_q_bang.lua`:
    - **Bám đệ tử theo `sid`:** thêm `ListNpcsRaw()` cạnh `ListNpcs()` (giữ cả đối tượng tên rỗng `name = ""`). Trong `InstanceFight` khối Khuếch Trương, khi đã có `P.detuSeen.sid`, duyệt `ListNpcsRaw()` tìm đúng `sid` trước (giữ lại `P.detuSeen.name` nếu tên đọc ra rỗng, đặt `liveDetu = true`), không thấy mới tìm theo tên `"đệ tử"` qua `ListNpcs()`.
    - **Chế độ hộ tống sau khi nói chuyện:** nhánh `PB_DETU_NOI` đặt `P.detuTalkAt = nowMs` (chỉ lần đầu) và ghi log `"Q bang: phó bản Khuếch Trương - bắt đầu hộ tống đệ tử ra cửa"`. Khi `P.detuTalkAt` đã có: không gọi lại `NpcTalk`; đếm quái quanh đệ tử trong bán kính 12 (`PbMobsNear`); có quái thì `Fight` bán kính 10 quanh vị trí an toàn; không quái và cách đệ tử > 5 ô thì tắt auto đánh + `MoveTo` trả `"PB_HOTONG_DI"`; không quái và trong 5 ô thì tắt auto đánh trả `"PB_HOTONG_CHO"`. Khi mất dấu trong chế độ hộ tống, giữ vị trí nhớ tới 120s (thay vì 30s) và ở lần chuyển đầu từ thấy sang không thấy (`P.detuWasLive`) gọi 1 lần `LogNpcsNear("hộ tống - không thấy đệ tử", x, y, 30)` với tọa độ nhớ làm tròn.
    - **Tránh đi vào cửa phó bản khi Q chưa xong:** thêm hàm cục bộ `AwayFromDoor(P, x, y, minD)` (cửa = `(P.x, P.y)`, nếu gần cửa `< minD` thì đẩy ra cách cửa đúng `minD` trên đường thẳng từ cửa qua `(x,y)`, trùng cửa thì đẩy theo hướng tới `(32,32)`). Mọi đích `MoveTo` và tâm `Fight` của Khuếch Trương trong `InstanceFight` đều đi qua `AwayFromDoor(P, ..., 8)`; riêng nhánh đánh quanh chỗ vào đổi tâm thành `AwayFromDoor(P, P.x, P.y, 10)` (bán kính giữ 30). Các Q khác giữ nguyên.
    - **Log chẩn đoán hộ tống:** mỗi 5s (`P.hotongLogAt`) khi `P.detuTalkAt` đã có, ghi log `"Q bang: hộ tống - tôi (x,y) đệ tử (x,y) sid=.. thật/nhớ, cửa (x,y), quái quanh đệ tử=n"` (tọa độ làm tròn).
    - **Luôn hủy Q hỏng:** bỏ điều kiện `(C.HuyNguyenLieu or C.HuyQP600032)` ở khối hủy Q thất bại trong `StepInner`, giữ chống lặp 5s (`st.failAt`), thêm log `"Q bang: Q hỏng - hủy rồi làm Q bang tiếp: "` + tên Q trước khi gọi `Abandon` và comment lý do theo yêu cầu Sandy 11/12. Kiểm tra luồng sau hủy khi đang trong phó bản: `m` không còn => tự đi vào `LeaveInstance(nowMs)` (không sửa `LeaveInstance`).
  - `lua/kl3d_ui_helpers.lua`: cập nhật `KL3DUI.Version = "44q / QB-03 ho tong de tu + huy Q hong (11/12)"`.
- **Chỉnh sau review (QB-03b):** trong `StepInner` (`lua/modules/mod_q_bang.lua`), khối hủy Q hỏng chỉ hủy Q thuộc Q bang (có `c` trong `ModQBang.CHU` sao cho `MissionOf(c, { m }) ~= nil`), gọi `Abandon({ m }, function() return false end, "thất bại")` để chỉ hủy đúng Q đó và bỏ qua Q hỏng ngoài Q bang (không hủy, không log).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, `%`, `gmatch`/`match`, `...`, `select`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không chạy lệnh terminal theo yêu cầu brief.

### 44r. [TN-21] Thương nhân: tách chuột phải bán Hiệu buôn thành thị, xác nhận bán thật & dừng không đổi chiều khi kẹt bán (11/12/2026)
- **Nguyên nhân (log ZzTiểuLinhzZ 11:10:53–11:11:21, thành bạn 225, Hiệu buôn thành thị):** `KL3D_ShopSell` trả `NO_SHOP` nên `SellOne` fallback sang `ActivateBagItem`, dùng chung `KL3DUI._useMethod` đang xoay vòng 5 cách của Tự hồi phục (có thể rơi vào cách không phải chuột phải). `ActivateBagItem` vẫn trả `true` khi gọi không lỗi nên `SellGoods` log lặp `"bán MAX ..."` 100 lần (4 ô x 25 vòng), hết `sellRounds < 25` thì bỏ bước bán và tự đổi sang Chiều VỀ dù hàng chưa bán.
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`:
    - Cập nhật `KL3DUI.Version = "44r / TN-21 ban hieu buon thanh thi (11/12)"`.
    - Thêm `KL3DUI.RightClickBagItem(act, slotIdx, m)` ngay sau `ActivateBagItem`: chỉ nhận `m = 2` (`goc:DoSubAction`) hoặc `m = 4` (`tam:DoSubAction`), gọi `RunUseMethod(m, act, itemId)` và trả `ok, USE_METHODS[m]`, hoàn toàn không đọc/ghi `KL3DUI._useMethod`, `_useConfirmed`, `_useFails`.
  - `lua/modules/mod_thuong_nhan.lua`:
    - `SellOne(g)`: nhánh fallback sau gói tin gọi `KL3DUI.RightClickBagItem(g.act, g.slot, st.sellM or 2)` (giữ `U().ActivateBagItem` nếu chưa có hàm mới; giữ nguyên nhánh gói tin).
    - `SellGoods`: xác nhận bán thật ở nhánh `ratio > SellRatio` bằng `st.sellTry` / `st.sellTryDef` / `st.sellTryNum` và `st.sellLogged` (chỉ log `"bán MAX ..."` lần đầu mỗi ô). Khi một ô đã thử bán biến mất / đổi `def` / giảm số lượng thì đặt `st.sellSwitch = 0`, giữ `st.sellM` và log 1 lần `"Thương nhân: bán được bằng ..."`. Khi một ô vẫn còn nguyên `def` với `st.sellTry[slot] >= 3` thì đảo `st.sellM` (`2 -> 4 -> 2`), đặt lại `st.sellTry = {}`, log 1 lần `"Thương nhân: bán ô N chưa được (cách X) - thử cách Y"`; sau `st.sellSwitch >= 2` lần đổi không có ô nào biến mất thì đặt `st.sellStuck = true`.
    - Bước A trong `ModThuongNhan.Step`: nếu `st.sellStuck` hoặc `st.sellRounds >= 25` mà kiểm tra lại `BagItemParam` vẫn còn hàng `ratio > SellRatio` (`HasMaxPriceGoods()`) thì đóng shop (`U().ShopClose`), ghi log `"Thương nhân: được giá nhưng KHÔNG bán được hàng (đã thử chuột phải 2 cách) - DỪNG để bán tay, không đổi chiều."`, lưu `st.sellStoppedScene` / `st.sellStoppedFriend` và trả `"TN_KHONG_BAN_DUOC_DUNG"` (tương tự cơ chế dừng `st.shopStoppedScene` -> `"TN_KHONG_MO_SHOP_DUNG"`), không sang Bước B/C và không đổi `st.mode`.
    - Thêm `ResetSellState(st)` reset `st.sellRounds`, `st.sellTry`, `st.sellTryDef`, `st.sellTryNum`, `st.sellLogged`, `st.sellSwitch`, `st.sellStuck` tại mọi chỗ rời shop / đổi chiều / trả phiếu / `StartGo` / `StartBack` (và xóa `st.sellStoppedScene` / `st.sellStoppedFriend` khi đổi thành bạn hoặc bấm ĐI/VỀ).
- **Chỉnh sau review (TN-21b):** đổi `ModThuongNhan.TN_VER = "TN-21 ban hieu buon thanh thi (11/12)"` và trong `SellGoods` (`lua/modules/mod_thuong_nhan.lua`) đặt `st.sellRounds = 0` khi `anyConfirmed` để tránh chạm mốc 25 vòng dừng nhầm khi túi nhiều ô bán chậm.
- **Cập nhật (44s / TN-21c):** mở rộng `KL3DUI.RightClickBagItem` nhận đủ 5 cách `1..5` (mặc định `1` = `goc:DoAction`) và xuất `KL3DUI.USE_METHODS`; `mod_thuong_nhan.lua` (`TN_VER = "TN-21c ban thu 5 cach (11/12)"`) xoay vòng `1 -> 2 -> 3 -> 4 -> 5 -> 1`, dừng sau 5 lần đổi cách (`"đã thử 5 cách kích hoạt"`), và lưu/khôi phục `st.sellM` bền vững qua `SaveState()`/`LoadState()` sau khi xác nhận bán được (không xóa `st.sellM` trong `ResetSellState`).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, `%` toán tử, `gmatch`/`match`, `...`, `select`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không chạy lệnh terminal theo yêu cầu brief.

### 44t. [NM-01] Buff máu Nga My: bổ sung chiêu Hồi Thiên Thuật (411) / Trị Liệu (245), luôn chọn bản thân & thêm log (11/12/2026)
- **Nguyên nhân (ZzTiểuLinhzZ, 11/12):** `KL3DUI.RunNgaMyBuff` chỉ tìm chiêu hồi máu bằng `NM_HEAL_KEYS = { "thanh tâm", "thanh tam", "tĩnh tâm" }` nên không khớp chiêu hồi máu thực tế của Nga My (411 "Hồi Thiên Thuật", 245 "Trị Liệu Sơ Cấp"), luôn trả `false` và không có log chẩn đoán. Ngoài ra, hồi máu bản thân khi tắt "Chọn mục tiêu" (`cboxNMChonMucTieu=0`) không gọi `SelectMyselfAsTarget` nên có thể nhắm nhầm quái đang đánh.
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`:
    - Cập nhật `KL3DUI.Version = "44t / NM-01 buff mau Nga My (11/12)"`.
    - Thêm từ khóa `NM_HTT_KEYS`, `NM_TL_KEYS` và hàm cục bộ `CastNmHeal()` ngay trên `KL3DUI.RunNgaMyBuff`: thử lần lượt `FindAndCastSkill(NM_HTT_KEYS, 411)` ("Hồi Thiên Thuật"), `FindAndCastSkill(NM_TL_KEYS, 245)` ("Trị Liệu"), rồi `FindAndCastSkill(NM_HEAL_KEYS)` ("Thanh Tâm"), trả `true, tên` ở nhánh đầu tiên thành công. Đổi cả 3 chỗ gọi `FindAndCastSkill(NM_HEAL_KEYS)` trong `RunNgaMyBuff` (bản thân, pet, tổ đội) sang `CastNmHeal()` (giữ nguyên `FindAndCastSkill`).
    - Hồi máu bản thân: luôn gọi `SelectMyselfAsTarget` (nếu là hàm) trước khi cast bất kể `selectTarget`; pet và tổ đội giữ nguyên theo `selectTarget`. Cập nhật thêm `bestHp = pct` ở nhánh `not uuTienBoc` để ghi đúng `%HP` tổ đội khi log.
    - Thêm `LogNmHeal` và `LogNmMiss` (dùng `Notify`, chuyển tiếng Việt UTF-8 sang VISCII qua `ToGame`, giữ nguyên mã VISCII tên thành viên tổ đội từ game): ghi tối đa 1 dòng/10s (`"nmlog"`) khi cast được (`"Buff Nga My: <tên chiêu> cho <bản thân|pet|tổ đội: tên> (HP x%)"`) và tối đa 1 dòng/60s (`"nmmiss"`) khi cần hồi mà không dùng được chiêu nào.
- **Cập nhật (44u / NM-01b):** `KL3DUI.Version = "44u / NM-01b Xung Hu Duong Khi (11/12)"`; bỏ hẳn Hồi Thiên Thuật / Trị Liệu (`NM_HTT_KEYS`, `NM_TL_KEYS`), đổi thứ tự `CastNmHeal()` sang ưu tiên Thanh Tâm (`NM_HEAL_KEYS`) rồi Xung Hư Dưỡng Khí (`NM_XHDK_KEYS`, id `407`), và cập nhật câu log `LogNmMiss` thành `"(Thanh Tâm / Xung Hư Dưỡng Khí)"`.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, `%` toán tử, `gmatch`/`match`, `...`, `select`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không chạy lệnh terminal theo yêu cầu brief.

### 44v. [NM-02] Ô chọn chiêu buff máu Nga My cho từng nhân vật (11/12/2026)
- **Mục tiêu (Sandy chọn 11/12):** Cho phép chọn riêng chiêu hồi máu Nga My theo từng nhân vật trong hộp "Buff Nga My" (tương tự ô nhập mã chiêu buff của GAuto), mặc định giữ `"Tự động"` (Thanh Tâm nếu đã học, không thì Xung Hư Dưỡng Khí id `407`).
- **Sửa:**
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - Khai báo `private ComboBox _cboNMSkill;` cạnh các ô Nga My khác (tự động gắn khóa lưu riêng từng nhân vật `ui.cboNMSkill` qua `BuildControlKeyIndex`).
    - Thêm `_cboNMSkill` (`DropDownList`, vị trí `(312, 86)`, `Width = 96`, `DropDownWidth = 240`, `BackColor = blueBg`, không nhãn, không đổi chiều cao `grpNM` / `_tabMain`) vào CUỐI mảng `grpNM.Controls.AddRange(...)` (giữ nguyên thứ tự ô `.ini` cũ); mục 0 cố định là `"Tự động"`, gắn tooltip hướng dẫn.
    - Trong `RefreshSkillListsUi()`: bọc `_suppressUiSync = true`, đọc mục ưu tiên từ `ActiveAccount.Settings` (mẫu `PetPref`), đổ lại `_cboNMSkill` gồm `"Tự động"` và các mục `"<id> - <tên>"` lọc từ `S:<id>` trong `list.attackSkills` (bỏ `F:`), giữ lại mục đang chọn (khớp nguyên chuỗi hoặc theo id), không còn thì về mục 0.
    - Thêm `NMSkillId` vào `AccountRuntimeConfig`, đọc qua `TNItemId(_cboNMSkill)` trong `ReadConfigFromUi` và `ParseMapComboId(GetS(map, _cboNMSkill), 0)` trong `ReadConfigFromDict` (giữ nguyên id đã lưu kể cả khi chưa nạp danh sách kỹ năng).
    - Truyền thêm tham số thứ 17 `cfg.NMSkillId` ở cuối lời gọi `KL3DUI.RunNgaMyBuff`.
  - `lua/kl3d_ui_helpers.lua`:
    - Cập nhật `KL3DUI.Version = "44v / NM-02 chon chieu buff Nga My (11/12)"`.
    - `KL3DUI.RunNgaMyBuff(..., reviveOn, skillId)`: thêm tham số cuối `skillId` và truyền vào cả 3 chỗ gọi `CastNmHeal(skillId)` (bản thân, pet, tổ đội).
    - `CastNmHeal(skillId)`: nếu `tonumber(skillId) > 0` thì thử trước `FindAndCastSkill(nil, id)`, thành công trả `true, "chiêu #" .. tostring(id)` (UTF-8, giữ nguyên `LogNmHeal`); không được thì rơi về thứ tự tự động Thanh Tâm > Xung Hư Dưỡng Khí (`407`).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ phần C# và Lua 5.0.1 (không dùng `#`, toán tử `%`, `gmatch`/`match`, `...`, `select`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không chạy lệnh terminal theo yêu cầu brief.

### 44w. [QB-04] Q Khuếch Trương: tách chế độ hộ tống khỏi Q chỉ điểm nhiều đệ tử, khoá hệ số toạ độ phó bản & chờ chuyển map khi danh sách NPC rỗng (11/12/2026)
- **Nguyên nhân (log ZzHàNhizZ 11/12):**
  1. Q Khuếch Trương `id 600025` ("Chỉ điểm tất cả đệ tử bang này trong trận", map "Trường võ") có nhiều đệ tử cần nói chuyện từng người, nhưng QB-03 bật chế độ hộ tống (`P.detuTalkAt`) và bám `sid` của đệ tử đầu tiên sau lần nói đầu tiên => không nói thêm đệ tử khác, kẹt tới quá 15 phút (`16:39:34`).
  2. Lúc `16:38:48`, `GAutoAdapter.MoveTo` khi kẹt trong phó bản đã tự học đè `"Hoc he so toa do map 59 = 3.394"` lên hệ số 5 mà `InstanceFight` đã đoán theo `GetSceneSize`, khiến vị trí khớp giả với đích.
  3. Lúc `17:13:23`, ngay khi game đang chuyển map vào trận nên `ListNpcs()` rỗng hoàn toàn, `TalkGiver` dừng ngay `KHONG_THAY_NPC_GIAO_Q_KhuyechTruong (scene 295)`.
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`:
    - Cập nhật `KL3DUI.Version = "44w / QB-04 chi diem de tu + khoa he so PB (11/12)"`.
    - Thêm `KL3DUI._scaleLocked`, `KL3DUI.LockSceneScale(sc)` và `KL3DUI.IsSceneScaleLocked(sc)` (lưu tên map hiện tại khi khoá để tự mở khoá nếu ID scene phó bản được tái sử dụng cho map khác; đồng thời xoá khoá trong `SceneScale` khi tên map đổi).
  - `lua/gauto_adapter.lua`:
    - Trong `GAutoAdapter.MoveTo`: trước khi tự học hệ số toạ độ, nếu `KL3DUI.IsSceneScaleLocked(p.SceneID)` là `true` thì bỏ qua (không học, không log `"Hoc he so toa do"`), chỉ ghi 1 dòng log mỗi scene `"Khong hoc he so map %d: da khoa (pho ban)"` (`GAutoAdapter._scaleLockLogged`).
  - `lua/modules/mod_q_bang.lua`:
    - `InstanceFight(chu, nowMs, m)`: nhận thêm tham số `m` từ chỗ gọi trong `StepInner`.
    - Khoá hệ số phó bản: sau đoạn chọn/đoán hệ số theo `GetSceneSize` (kể cả khi đã có hệ số hoặc giữ hệ số 1 vì vị trí nằm trong kích thước map), gọi `U().LockSceneScale(scene)`.
    - Tách Q cứu viện (`rescueQ = isKT and m and (m.id == 600026 or HasAny(U().GL(m.memo or ""), { "cứu viện" }))`): chỉ khi `rescueQ` mới bám `sid` qua `ListNpcsRaw`, bật `P.detuTalkAt` hộ tống, giữ nhớ 120s và log hộ tống mỗi 5s.
    - Khi không phải `rescueQ` (vd 600025 chỉ điểm): không đặt `P.detuTalkAt`, không bám `sid`, giữ nhớ vị trí 30s; lưu `P.talked[sid] = nowMs` khi nói chuyện, bỏ qua đệ tử có `P.talked[sid]` trong 60s gần đây (nếu mọi đệ tử thấy được đều đã nói trong 60s thì chọn người gần nhất); giữ nhịp nói 10s (`st.detuAt`) và điều kiện `mobNear == 0`; log nói NPC đệ tử kèm `sid` và tổng số người đã nói (`"đã nói N người"`). Giữ nguyên `AwayFromDoor` cho mọi Q Khuếch Trương.
    - `TalkGiver`: khi `TalkAt` trả `"KHONG_THAY_NPC"` mà `table.getn(ListNpcs()) == 0`, coi như đang chuyển map và trả `"WAIT"` tối đa 15s liên tục theo `st0.noNpcSince`; quá 15s vẫn rỗng hoặc danh sách có NPC nhưng không thấy NPC giao Q mới ghi `LogNpcsNear`, đặt `noGiver` và trả `"STOP"`. Reset `noNpcSince` khi `OPEN` / trạng thái khác / tạo `Queue` mới / nạp lại module.
- **Chỉnh sau review (QB-04b):** trong `InstanceFight` (`lua/modules/mod_q_bang.lua`), trước khi tính `scalePicked`, nếu `KL3DUI.SCENE_SCALE_NAME[scene]` có giá trị (hệ số động tự học / đặt bằng `SetSceneScale`) thì xoá `SCENE_SCALE[scene]`, `SCENE_SCALE_NAME[scene]`, `_scaleLocked[scene]` và ghi log bỏ hệ số cũ để đoán lại từ đầu (không đụng hệ số cố định và `SCALE_BY_NAME`).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ các đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, toán tử `%`, `gmatch`/`match`, `...`, `select`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không chạy lệnh terminal theo yêu cầu brief.


### 44x. [MV-02] Chống kẹt cứng cùng map (`KET_CUNG`) + xuống ngựa thử thoát (`SPEC_KET_CUNG_CUNG_MAP.md`, 11/12/2026)
- **Nguyên nhân (log ZzHàNhizZ 11/12, map 12 Võ Đương):** `MoveTo` cùng map lặp vô hạn vòng `KET_HAN` -> chờ 30s -> thử lại 12 cách đi vòng khi toạ độ đứng yên tại `(171,121)` suốt gần 30 phút.
- **Sửa:**
  - `lua/gauto_adapter.lua`:
    - Lưu `mv.ketPos` và đếm `mv.ketRounds` mỗi lần vào `KET_HAN` ở trong bán kính `< 3` ô; reset khi `ARRIVED`, đổi `destKey`, hoặc dịch xa `ketPos >= 3` ô.
    - Vòng `KET_HAN` đầu tiên: nếu đang cưỡi thì gọi `GAutoAdapter.Ride(false, nowMs)` và đặt `mv.noRideDest = destKey` (không lên ngựa lại cho đích này); ghi log chẩn đoán 1 lần so `Player:GetPos()` với Core `KL3D_ListNpcs`.
    - Từ `mv.ketRounds >= 2`: không thử lại sau 30s nữa, trả `false, "KET_CUNG"`, ghi log 1 lần/60s yêu cầu kéo tay hoặc thoát vào lại.
  - `lua/modules/mod_q_bang.lua`, `lua/modules/kl_quest.lua`, `lua/modules/mod_thuong_nhan.lua`, `src/KL3DAuto.Gui/MainForm.cs`:
    - Dừng Q bang ngay (`Stop("KET_CUNG ...")`, không huỷ Q) khi `TalkAt` / `RunQueue` / `InstanceFight` nhận `KET_CUNG`; `KLQuest.TalkAt`/`TalkAtRaw`/`EnterVia`/`FollowAim` và Thương nhân `GoNpc`/`Step` trả `KET_CUNG` / `TN_DUNG_KET_CUNG` để dừng tương tự.

### 44y. [MEM-01] Dọn bộ nhớ tạm khi Bắt đầu/Dừng + thử nói chuyện NPC khi kẹt lần đầu (`SPEC_RESET_BO_NHO_TAM.md`, 11/12/2026)
- **Nguyên nhân:** Trạng thái tạm Lua sống trong VM của game nên tắt/bật Auto không xoá được; hệ số toạ độ tự học sai bị giữ tới khi tắt game; nhân vật đứng cạnh NPC nhưng toạ độ đọc lệch vẫn đi vòng mãi.
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`:
    - Tách bảng `KL3DUI.SCENE_SCALE` (mặc định: 295, 181) khỏi `KL3DUI.SCENE_SCALE_LEARNED` (tự học/khoá); thêm `KL3DUI.ClearSceneScaleLearned(sc)` và `KL3DUI.SceneScaleInfo(sc)`.
    - Thêm `KL3DUI.ResetTamThoi(why)` (mỗi lệnh bọc `pcall`): dọn `_mv`, `_trail`, `_unstick`, `_tpCache`, `_gate`, `_ride`, `_dt.bad`, `_phu.fail`, `_gameRoute`, `SCENE_SCALE_LEARNED`, Patrol, `ModQBang.ResetTam()`, `ModKyNangSong.ResetKhoangDuoc()`, `ModKyNangSong.ResetTrongTrot()`, `ModThuongNhan.ResetTam()`; giữ nguyên lượt ngày (`ModQBang.State.out`, `ModThuongNhan` phiếu/lượt/giá) và `_learnedGates`/`_xp.learned`/`CITY_SCENES`; log `"Đã dọn bộ nhớ tạm (<why>)"`.
  - `lua/modules/mod_q_bang.lua` & `lua/modules/mod_thuong_nhan.lua`: thêm `ResetTam()` chỉ dọn bước tạm, giữ lượt ngày và thành bang đã học.
  - `lua/gauto_adapter.lua`:
    - Thêm tham số tùy chọn `npcName` cho `MoveTo`: ở lần kẹt đầu tiên (`stuckCount == 1`), thử `NpcFind(npcName, nx, ny, 6)` + `NpcTalk`; nếu hộp thoại mở trong ~3s thì coi như `ARRIVED`, `ResetStuck()` và log `"Đứng gần NPC (theo game) dù toạ độ đọc lệch, nói chuyện luôn"`.
    - Log chẩn đoán `KET_HAN` lần đầu (raw `Player:GetPos()`, `SceneScaleInfo`, `act`, `cuoi`, `NpcFind`).
    - Nếu map dùng hệ số tự học mà `KET_HAN` 2 lần liên tiếp cùng map thì xoá hệ số học đó và thử lại với `1.0`.
  - `src/KL3DAuto.Gui/MainForm.cs`: gọi `KL3DUI.ResetTamThoi` khi tích/bỏ tích Bắt đầu/Dừng nhân vật, bấm `Dừng` Thương nhân, và lần nạp Lua đầu tiên trong phiên GUI; thêm nút `"Dọn bộ nhớ tạm"` ở cuối nhóm `Khác (LinhNXAuto)`.

### 44z. [HIDE-01 / QB-05] Ẩn game không thu nhỏ, log ẩn/hiện, đo game ngủ khi ẩn & Ngũ Thần Động tuần tra sau 60s (`SPEC_AN_GAME_Q_BANG.md`, 11/12/2026)
- **Nguyên nhân:** Ẩn game kiểu cũ thu nhỏ (`ShowWindow(7)`) + ẩn (`ShowWindow(0)`) kèm nén RAM mỗi 160 tick nghi làm Direct3D giảm/ngừng nhịp cập nhật khi chạy Q bang; phó bản Ngũ Thần Động có đệ tử (17,20) nhưng bị loại khỏi tuần tra.
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`: cập nhật `KL3DUI.Version = "44z / reset bo nho tam + ket cung + an game + NTD (11/12)"`; thêm `KL3DUI.HiddenSleepProbe()` trả `gameTickMs|x|y|act`.
  - `src/KL3DAuto.Gui/AccountContext.cs` & `src/KL3DAuto.Gui/MainForm.cs`:
    - Log `"[Tên] Ẩn game"` / `"[Tên] Hiện game"` mỗi lần đổi trạng thái ẩn/hiện (kể cả khi ép ẩn lại).
    - Khi `acc.GameHidden`, cứ 30s gọi `KL3DUI.HiddenSleepProbe()` để log `game tick` so với thời gian thực, độ dịch vị trí, `act`; cảnh báo `"Game ngủ khi ẩn"` nếu game tick `< 50%` thực hoặc `act=2` đứng yên 2 lần liên tiếp.
    - Thêm checkbox cuối nhóm Tùy chọn (tab Tiện ích, mặc định bật): `"Ẩn game kiểu không thu nhỏ (giữ game chạy đủ nhịp)"` — dời cửa sổ ra `(-32000, -32000)` + `WS_EX_TOOLWINDOW` thay vì `ShowWindow(7)`, khôi phục vị trí/kiểu cũ khi hiện lại hoặc đóng Auto; giữ kiểu cũ khi bỏ tích.
    - Bỏ nén RAM định kỳ mỗi 160 tick trong `TickAccount`, chỉ nén 1 lần lúc ẩn.
  - `lua/modules/mod_q_bang.lua`: phó bản trong `PB_KT_NO_PATROL` (Ngũ Thần Động) vẫn đánh quanh chỗ vào trước, nhưng nếu sau 60s chưa thấy đệ tử thì chuyển sang tuần tra 5 điểm `KhuyechTruong` nhân theo kích thước map (64x64 -> 16/32/48), thấy đệ tử thì nói chuyện/hộ tống như Trường võ.

### 44z1. [REVIEW-3] Giữ ruộng đã trồng khi dọn bộ nhớ tạm, sửa đo "Game ngủ khi ẩn" & gọn log chẩn đoán (11/12/2026)
- **Sửa theo `REVIEW_LAN3_CHO_AGY.md`:**
  - **R5-1 (`lua/modules/mod_ky_nang_song.lua`, `lua/kl3d_ui_helpers.lua`):** thêm `ModKyNangSong.ResetTrongTrotTam()` chỉ xoá `tt.last`, `tt.stopped`, `tt.hv`, `tt.verify`, `tt.fails=0`, `tt.talkTries=0`, `tt.noReply=0`, `tt.pauseUntil`, `Gather.cur=nil` và **giữ nguyên `slots` (ruộng đang trồng) + `activeIdx`**. `KL3DUI.ResetTamThoi` gọi `ResetTrongTrotTam()` thay cho `ResetTrongTrot()` (nút Reset riêng của Trồng trọt giữ nguyên). Nâng `KL3DUI.Version = "44z1 / giu ruong trong trot + sua do game ngu (11/12)"`.
  - **R5-2 (`src/KL3DAuto.Gui/MainForm.cs`):** bỏ điều kiện báo sai `dGame < dReal / 2` (vì `os.clock()` là thời gian CPU, không phải đồng hồ vòng lặp game); chỉ báo `"Game ngủ khi ẩn"` khi `act=2` mà vị trí không đổi 2 lần liên tiếp; đổi nhãn log thành `"Ẩn: cpu +X ms / thực +Y ms, ..."`.
  - **R5-3 (`lua/gauto_adapter.lua`):** bỏ đoạn đọc `CoreSelf` thừa trong log chẩn đoán `KET_HAN`.

### 45a. [MV-03] Đọc vị trí nhân vật từ Core (`KL3D_SelfPos`) cho bản đồ cố định + nói chuyện dịch trạm khi kẹt + thử `VE_GATE` trước khi dừng (`SUA_LOI/2026-12-11_SPEC_MAP12_TOA_DO_DONG_BANG.md`, 11/12/2026)
- **Nguyên nhân (log map 12 Núi Võ Đương 10–11/12):** Ở bản đồ môn phái, `Player:GetPos()/1.6` bị lệch khác tỉ lệ theo từng trục (`X × 2.22`, `Y × 1.42`: đứng cạnh Mạc Thái Xung `(101,136)` đọc `(224,194)`, cạnh Trương Huyền Tố `(77,85)` đọc `(171,121)`). Auto tưởng còn xa ~130 ô, ra lệnh chạy tại chỗ rồi báo kẹt / bỏ dịch trạm / `QB_DUNG_KET_LO_TRINH`.
- **Sửa:**
  - **M1 (`src/KL3DAuto.Core/dllmain.cpp`):** thêm hàm Lua `KL3D_SelfPos()` đọc trực tiếp `fvPosition` (`OFF_OBJ_POS_X 0x44`, `OFF_OBJ_POS_Z 0x4C`) của `PlayerMySelf` (`CObjectManager + 0x3C`) trong khối `__try` (cùng hệ toạ độ với `KL3D_FindNpc`/`KL3D_ListNpcs`), trả `"x|z"` (lỗi trả `""`), đăng ký trong `RegisterTripperFunctions`.
  - **M2 (`lua/kl3d_ui_helpers.lua`):** nâng `KL3DUI.Version = "45a / MV-03 Core KL3D_SelfPos + DT early talk + VE_GATE (11/12)"`. `KL3DUI.GetPos()` dùng trực tiếp `KL3D_SelfPos()` cho mọi bản đồ cố định (`KLMapGraph.Scenes` và thành bang, trừ phó bản bị khoá hệ số / `SCALE_BY_NAME`); phó bản giữ cách cũ; lần đầu vào mỗi map ghi 1 dòng log so sánh `"Map X: GetPos cu (a,b) / Core (c,d)"`. Fallback về cách cũ nếu Core chưa có `KL3D_SelfPos`.
  - **M3 (`lua/gauto_adapter.lua`):** ở nhánh `UseDichTram` (dịch trạm/xa phu/NPC môn phái) và cổng NPC, khi kẹt lần 1 (`stuckCount == 1`) gọi `NpcFind(..., 6)` + `NpcTalk`; hộp thoại mở trong 3s thì đi tiếp bước bấm dòng dịch chuyển.
  - **M4 (`lua/modules/mod_q_bang.lua`):** khi `ModQBang.Step` gặp `KET_LO_TRINH` ngoài thành bang, xoá cạnh hỏng và thử về thành bang qua `GoCity` (`VE_GATE` / phù) 1 lần trước khi `Stop("KET_LO_TRINH")`.

### 45a1. [REVIEW-4] So tên map tránh phó bản trùng ID & bỏ tự học hệ số khi đang dùng Core (`SUA_LOI/2026-12-11_REVIEW_LAN4_45A.md`, 11/12/2026)
- **R6-1 (`lua/kl3d_ui_helpers.lua`):** trong `IsFixedSceneForCorePos(sc)`, khi `sc == KL3DUI.GetScene()` và có `GetCurrentSceneNameById`, so sánh tên map hiện tại với `GetCurrentSceneNameById(sc)` (bỏ số cuối như `InInstance`); khác tên => coi là phó bản (`false`), tránh dùng nhầm toạ độ Core trong vài nhịp đầu trước khi Q bang khoá hệ số. Thêm `KL3DUI.UsingCorePos(sc)`. Nâng `KL3DUI.Version = "45a1 / MV-03b so ten map PB + bo hoc he so khi dung Core (11/12)"`.
- **R6-2 (`lua/gauto_adapter.lua`):** trong `GAutoAdapter.MoveTo`, bỏ qua khối tự học hệ số toạ độ (`Hoc he so toa do`) khi `KL3DUI.UsingCorePos(p.SceneID)` là `true`.
- **Changelog:** gộp mục `45a` + `45a1` vào `SUA_LOI\THAY_DOI_VA_SUA_LOI.md` và xoá file lẻ ở thư mục gốc.

### 45b. [NM-03] Chẩn đoán buff Nga My (danh sách chiêu + lỗi DoAction), loại hẳn Hồi Thiên Thuật & log Phật Quang (`SUA_LOI/2026-12-11_SPEC_BUFF_NGA_MY_KHONG_HOI.md`, 11/12/2026)
- **Nguyên nhân:** Tiểu Linh có Xung Hư Dưỡng Khí nhưng chế độ "Tự động" báo không tìm thấy/không dùng được chiêu hồi; cần biết chính xác ID/tên chiêu và lỗi `DoAction` nếu có. Loại trừ hẳn Hồi Thiên Thuật (411).
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`:
    - Nâng `KL3DUI.Version = "45b / NM-03 chan doan buff Nga My + loai Hoi Thien Thuat (11/12)"`.
    - **N1 (`LogNmMiss`):** ghi thêm 1 dòng danh sách toàn bộ `EnumAction(i, "skill")` (`"Buff Nga My: chiêu đang có: <id>-<tên>, ..."`, tối đa 600 ký tự, ≤ 1 lần/10 phút, khoá `"nmskills"`).
    - **N2 (`CastNmHeal`):** loại trừ hẳn `id == 411`; nếu chiêu đã chọn (`id > 0`) không dùng được thì log ≤ 1 lần/60s (`"Buff Nga My: chiêu #id đã chọn không dùng được..."`).
    - **N4 (`FindAndCastSkill`, `NM_XHDK_KEYS`):** thêm từ khoá ngắn `"dưỡng khí"`, `"duong khi"`; khi khớp chiêu từ `CastNmHeal`/`P.Quang` mà `DoAction()` ném lỗi thì log ≤ 1 lần/60s (`"Buff Nga My: thấy <id>-<tên> nhưng DoAction lỗi: <err>"`).
    - **N5 (`RunNgaMyBuff`):** thêm log khi tung thành công `"Buff Nga My: Phật Quang Phổ Chiếu"` và log ≤ 1 lần/60s khi tích P.Quang mà không tìm thấy/không dùng được chiêu.
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - **N3 (`RefreshSkillListsUi`):** lọc bỏ Hồi Thiên Thuật (`id == 411` hoặc tên chứa `"hồi thiên"`/`"hoi thien"`) khỏi ô chọn `_cboNMSkill`.

### 45b1. [NM-03b / N6] Bấm chiêu Nga My qua `tam:DoAction` khi `act` không có `DoAction` + log cách đã dùng (`SUA_LOI/2026-12-11_SPEC_BUFF_NGA_MY_KHONG_HOI.md`, 12/12/2026)
- **Nguyên nhân (log 45b 00:05–00:14):** Tiểu Linh có `407-Xung Hư Dưỡng Khí` và `406-Phật Quang Phổ Chiếu`, nhưng `EnumAction(i, "skill")` trả về đối tượng ActionItem không có trực tiếp `act.DoAction`, nên `FindAndCastSkill` trả `false` im lặng.
- **Sửa (`lua/kl3d_ui_helpers.lua`):**
  - Nâng `KL3DUI.Version = "45b1 / NM-03b N6 cast chieu qua tam:DoAction + log cach dung (12/12)"`.
  - Trong `FindAndCastSkill`: khi `hit` mà không có `act.DoAction`, log ≤ 1 lần/60s `"Buff Nga My: thấy <id>-<tên> nhưng không có DoAction (kiểu ...)"`, rồi thử lần lượt `act:DoSubAction()`, `tam:DoAction` (`GetAnyActionButton():SetActionItem(actId)` + `DoAction()`), `tam:DoSubAction`; trả về `(ok, via)`.
  - `CastNmHeal` và `RunNgaMyBuff` (P.Quang) ghi kèm `[<via>]` trong dòng log khi tung chiêu thành công, và log thất bại (≤ 1 lần/60s) nếu mọi cách đều không bấm được.

### 45c. [TN-22] Thương nhân: xác nhận mua thật & tự đóng/mở lại cửa hàng khi nội dung thay đổi (`SUA_LOI/2026-12-12_SPEC_TN_MO_LAI_SHOP_KHI_DOI_NOI_DUNG.md`, 12/12/2026)
- **Nguyên nhân:** `BuyGoods` ghi log `"mua ..."` ngay khi gọi `City:DoCityShop`, không kiểm tra hàng có vào túi thật không; khi cửa sổ cửa hàng vẫn mở nhưng game đã đổi chu kỳ/nội dung cửa hàng, Auto bấm trên trang cũ bị server bỏ qua mà không mở lại cửa hàng.
- **Sửa:**
  - **T1 (`lua/modules/mod_thuong_nhan.lua`):** trước khi mua lưu `st.pendingBuy` (`count` hàng trong túi + `cash` ngân phiếu); sau ~900 ms kiểm tra lại `goodsNow > count` hoặc `cash < pb.cash` mới ghi log `"Thương nhân: mua ..."` và lưu `origin`/`buyFloor`.
  - **T2 (`lua/modules/mod_thuong_nhan.lua`):** khi mua hụt (còn đủ tiền) hoặc bán hụt (`sellNeedReopen`), đóng cửa hàng (`ShopClose`) + đóng hội thoại (`NpcClose`), log `"Thương nhân: nội dung cửa hàng thay đổi (...) -> mở lại cửa hàng (lần k/10)"` và gọi lại `TalkOption(OPTS_SHOP, KEY_SHOP)` để mở lại trang mới (tối đa 10 lần liên tiếp, cách ≥ 1 s; quá 10 lần đi bước kế, không kẹt).
  - **T3 (`lua/kl3d_ui_helpers.lua`):** nâng `KL3DUI.Version = "45c / TN-22 xac nhan mua that + mo lai shop khi doi noi dung (12/12)"`; bọc nhẹ `PushDebugMessage` / `ShowSystemInfo` / `ShowSystemTipInfo` ghi câu cuối vào `KL3DUI._lastSysMsg`, thêm `KL3DUI.HasRecentSysMsg("thay đổi", 5)` để kích hoạt mở lại cửa hàng ngay nếu bắt được thông báo từ game.
- **Chỉnh sau review (45c1 / TN-22b):** xoá `KL3DUI._lastSysMsg.text = ""` ngay khi xử lý thông báo `"thay đổi"` và trong `ReopenShop` (`lua/modules/mod_thuong_nhan.lua`) để tránh một thông báo làm mở lại cửa hàng nhiều lần liên tiếp (kể cả khi `os.time` không có). Nâng `KL3DUI.Version = "45c1 / TN-22b xoa _lastSysMsg sau khi mo lai shop (12/12)"`.

### 45d. [KK-02] Khai khoáng: thoát kẹt trạng thái thu thập (`act=8`) & tự vệ khi bị đánh lúc đứng yên (`SUA_LOI/2026-12-12_SPEC_KK02_KET_THU_THAP_VA_BI_DANH_TREN_NGUA.md`, 12/12/2026)
- **Nguyên nhân (log Tiểu Linh, Nhạn Nam map 18, chiều 11/12):**
  - Bị quái đánh khi đang cưỡi: gọi xuống ngựa bị ngắt do đang chiến đấu, `AutoRunToTarget` bị bỏ qua ~8 phút; Khai khoáng không có bước tự vệ đánh trả.
  - Kẹt trong trạng thái thu thập (`KL3D_ActionState() == 8`) suốt 14 phút sau khi `StepGather` bỏ bọc quá giờ (`GATHER_MAX_MS = 12 s`), mọi lệnh chạy bị game bỏ qua và `GAutoAdapter.Ride(true)` cố ý bỏ qua khi `act == 8`.
- **Sửa:**
  - `lua/modules/mod_ky_nang_song.lua`:
    - **KK-02a (`GatherStateWatch`):** gọi ở đầu `StepKhoangDuoc` (sau chuyển map). Chỉ can thiệp khi `act == 8` kéo dài ≥ 20 s (không đổi luồng thu bình thường ≤ 9 s); mỗi 5 s thử lần lượt 3 bước ngắt: (1) huỷ bọc + `PickAll()` nếu bảng "Vật phẩm" mở, (2) bấm thẳng `KL3DUI.ToggleMount()` (không qua `GAutoAdapter.Ride`), (3) bật `KL3DUI.SetAutoTrain(true)` trong 4 s rồi tắt. Nếu vẫn `act == 8` thì ghi log 1 lần/60 s và thử lại sau 2 phút; suốt lúc kẹt trả `KNS_KET_THU_THAP` để không dồn lệnh chạy / không báo `KET_CUNG` sai. Khi thoát `act ~= 8`, đặt `_noRideUntil = nowMs + 8000` (cả `ModKyNangSong` và `GAutoAdapter`) và gọi `GAutoAdapter.ResetStuck()`.
    - **KK-02b (`DefendWatch`):** gọi sau `GatherStateWatch`. Lưu mẫu `{ at, hp, x, y }` mỗi 1 s (tối đa 12 mẫu) từ `GAutoAdapter.GetPlayerInfo()`. Khi trong 10 s máu giảm ≥ 3 điểm phần trăm, đứng yên `< 1,5` ô suốt 6 s, `act ~= 8`, chưa vào thanh thu và không trong 60 s chờ: huỷ bọc, chặn lên ngựa 20 s, bật `KL3DUI.SetAutoTrain(true)` và trả `KNS_TU_VE`. Kết thúc khi máu không giảm 8 s, đủ 45 s (chuyển sang `Patrol.unsticking = true`, `GAutoAdapter._unstick = nil`), hoặc chết: tắt `SetAutoTrain(false)`, `ResetStuck()`, nhặt đồ nếu bảng mở, giữ `_noRideUntil` 8 s và chờ 60 s.
    - Tắt `KL3DUI.SetAutoTrain(false)` và dọn trạng thái `_def` / `_st8` trong `ResetKhoangDuoc()` và khi Khai khoáng bị tắt trong `ModKyNangSong.Step`.
  - `lua/kl3d_ui_helpers.lua`: nâng `KL3DUI.Version = "45d / KK-02 ket thu thap + tu ve khi bi danh (12/12)"`.
- **Ghi chú kiến trúc (không dùng Core.dll) & việc còn mở:**
  - Mọi thao tác đều gọi hàm có sẵn của chính game (`KL3D_ActionState`, `KL3DUI.ToggleMount`, `KL3DUI.SetAutoTrain` = `AutoHit`, `PickAll`) qua `pcall`, không thêm hàm vào `KL3DAuto.Core.dll` vì chưa dò được hàm "dừng hành động" của `CAI_MySelf`.
  - **Còn mở:** nếu bước ngắt bằng `ToggleMount` / `AutoHit` vẫn không ngắt được trạng thái `act == 8` trong game, bước tiếp theo sẽ là dò hàm dừng hành động của `CAI_MySelf` trong `KL3DAuto.Core.dll`.

### 45e. [QB-06] Q bang: chờ rồi nhận lại sau khi hủy Q (game ẩn dòng nhận Q), chống hủy lặp, lý do dừng Xây Dựng (SUA_LOI/2026-12-12_SPEC_QB06_CHO_SAU_KHI_HUY_Q.md, 12/12/2026)
- **Nguyên nhân (log ZzHàNhizZ 12/12: Khuếch Trương 11:14, 11:38; Thương Nghiệp 13:29; Xây Dựng 08:12):**
  1. Sau khi hủy Q bang (nguyên liệu, Binh 600032, Q hỏng), máy chủ game tạm ẩn dòng nhận Q ở NPC vài phút (< ~3 phút). Auto nói lại NPC ngay sau 1–4 s, `ClickName` bấm nhầm dòng khác, `CountMiss` ×3 (~20 s) rồi đánh dấu `st.out[chu] = true` và dừng `QB_DUNG_HET_LUOT` dù còn lượt.
  2. Khi sổ Q chưa kịp cập nhật ở bước kế tiếp, `Abandon` gửi lệnh hủy 2 lần liên tiếp cho cùng 1 Q.
  3. Chữ Xây Dựng gặp câu `"Trong bang hình như không có xây dựng cái gì"` từ Trịnh Vô Danh (bang không có công trình đang xây) nhưng bị tính như hết lượt (`HET_LUOT`).
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - **Cấu hình:** thêm `C.ChoSauHuyMs = 300000` (5 phút) và `C.ChoSauHuyThuLaiMs = 30000` (30 s).
  - **Q1 & Q2 (`Abandon`):** lưu `st.huyIdAt[m.id]` (hoặc `"idx_" .. m.idx` khi `id <= 0`) để bỏ qua hủy lặp cùng 1 Q trong 5 s; với mỗi Q bị hủy (áp dụng chung cho cả 3 chỗ gọi: nguyên liệu, Binh 600032, Q hỏng), tìm chữ `c` khớp `MissionOf(c, { m })`, ghi `st.huyAt[c.id] = now`, `st.huyTry[c.id] = now`, reset `st.tries[c.id] = 0` và xoá cờ log chờ cũ.
  - **Q3 (`DangChoHuy`, `CheckChoHuyOrMiss`, `Cycle`, `QuocPhong`, `StepInner`):**
    - Trong thời gian `DangChoHuy(chu, nowMs)`, trước `CountMiss` ở cả `Cycle` và nhánh `not m` của `QuocPhong`: log 1 lần `"Q bang: chữ ... vừa hủy Q - game ẩn dòng nhận Q, chờ tối đa N s rồi nhận lại (không tính hụt)."`; chưa tới lượt thử lại (`< C.ChoSauHuyThuLaiMs`) thì trả `"CHO_SAU_HUY_<N>s"` (đứng yên trong thành, không queue); tới lượt thử lại thì cập nhật `st.huyTry[chu.id] = nowMs` và chạy hàng đợi nhận Q mà KHÔNG gọi `CountMiss`.
    - Hết `C.ChoSauHuyMs` (hoặc `nowMs < huyAt`) thì xoá `st.huyAt[chu.id]` để `CountMiss` chạy bình thường trở lại.
    - Khi đọc lại được Q của chữ đó trong sổ (và không phải Q cũ vừa gửi hủy `< 5 s` chưa kịp biến mất): xoá `st.huyAt`/`st.huyTry`/`st.huyLogAt` và log `"nhận lại Q sau khi hủy (sau N s)"`.
  - **Q4 (chọn chữ, `ResetTam`, `Scan`):** vòng chọn chữ ưu tiên chữ đang có Q trong sổ, tiếp theo là chữ đầu tiên chưa `out` và không đang chờ hủy, cuối cùng mới lấy chữ chưa `out` đang chờ hủy; `ModQBang.ResetTam()` giữ thêm `huyAt` (và `outLyDo`); `ModQBang.Scan()` thêm hậu tố `(cho_huy Ns)` ở `thu_tu=`. Sửa chú thích chốt 15 phút (`StepInner`).
  - **Q5 (Xây Dựng):** trong `Cycle` sau bước bấm dòng Q, nếu `chu.id == "XayDung"` và hội thoại có cụm `"không có xây dựng"` (so qua `U().GL`) thì đặt `st.out[chu.id] = true`, `st.outLyDo[chu.id] = "XAY_DUNG_BANG_KHONG_CO_CONG_TRINH"`, log rõ và đóng hội thoại (`"STOP"`). Khi mọi chữ đã tick đều `out`, nếu toàn bộ có cùng 1 `outLyDo` thì `Stop(lý do đó)` thay vì `HET_LUOT`.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, `%` toán tử, `gmatch`/`match`, `...`, `s:method()`, `L[`, dấu `\` trong chuỗi, `goto`), cân `if/for/function/end`. Không chạy lệnh terminal theo yêu cầu.

### 45f. [QB-09] Q bang: chặn bấm nhầm dòng chức năng bang ở NPC giao Q & tự ẩn khung tin tức bang (`SUA_LOI/2026-12-12_SPEC_QB09_BAM_NHAM_TIN_TUC_BANG.md`, 12/12/2026)
- **Nguyên nhân (log 11–12/12 Hà Nhi ở Trịnh Vô Danh, Đông Phù Dung):** Khi menu NPC giao Q không có dòng Q (hết lượt, đọc sổ sai, hộp chưa đổi trang), các bước bấm mù (`ClickName` nhánh dự phòng không có `"nhiệm vụ"`, `ClickKind(1)`, `ClickAllKind(1|3)`, `ClickAll()`) bấm vào dòng chức năng bang (`805009`/`805013`/`600046/4`, "Xây dựng hiện tại", "Nghiên cứu", `#{BHSJ_081014_05}`, "Tạo đại cờ"...) làm tự mở cửa sổ "Tin tức tỉ mỉ Bang Hội".
- **Sửa (theo mục CHỐT CỦA SANDY S1–S5):**
  - `lua/kl3d_ui_helpers.lua`: mở `KL3DUI.EnvVisible = EnvVisible` ngay sau định nghĩa `EnvVisible` (S4); giữ nguyên `KL3DUI.Version` (45g, S5).
  - `lua/modules/mod_q_bang.lua`:
    - **S3 (`SafeOpt`):** chỉ thêm chặn script `805009`/`805012`/`805013` và chữ bắt đầu bằng `#{` (áp dụng chung cho cả phó bản / NPC điểm); không thêm từ khoá mới vào `SafeOpt`, không sửa `ClickName` cũ (S1).
    - **Q1 (`QB_BLOCK_WORDS`, `IsBlockedByQ1`, `IsQuestLine`):** bộ lọc riêng cho NPC giao Q — chặn script `805009`/`805013`/`805012`/`181000`/`18032`, chặn `#{` ngoài dải `600000–600999`, chặn danh sách từ chức năng bang; chỉ nhận khi thuộc dải `600000–600999` với `opt == -1` hoặc `t` là `3`/`10` (loại `600046/4` loại 6), HOẶC có `"nhiệm vụ"` kèm khớp `chu.keys`/`chu.ms`, HOẶC loại `10` khi đang làm Khuếch Trương.
    - **Q2 & S2 (`IsGiverMainMenu`, `HasAnyQuestLine`, `SkipMainMenuIfNoQuest`, `ClickNameQ`, `ClickKindQ`, `ClickAllKindQ`, `ClickAllQ`):** chỉ đổi đúng 4 chỗ ở NPC giao Q trong thành (`TurnIn`, `Cycle`, `GiverAll`, nhánh None của `QuocPhong`). Đang ở menu chính (còn script `805009`/`805013`/`805012` hoặc dòng loại `6`/`7`/`11`) mà không có dòng Q nào => không bấm, log Q3, đóng hộp và trả `"STOP"` để `CountMiss` tính hụt.
    - **Q3 (`LogGiverMenuOnce`, `LogBlockedOpt`, `LogBlockedInMenu`):** ghi log menu NPC giao Q 1 lần/NPC/phiên khi `TalkGiver` mở hộp; ghi log khi bỏ qua menu chính không có dòng Q; ghi 1 lần các dòng chức năng bị chặn bởi Q1.
    - **Q4 (`HideGuildInfoIfOpen`):** gọi trong `StepInner` khi Q bang bật — quét `_G` đúng 1 lần mỗi phiên (`st.guildEnvScanned`) để dò các bảng `*_Env` có `"guild"` + (`"detail"`/`"info"`), nếu `KL3DUI.EnvVisible` là `true` thì log tên khung 1 lần và ẩn bằng `env.this:Hide()`, không bấm nút nào.

### 45g. [CLEAN-01] Dọn code debug cũ và hàm/biến thừa (`SUA_LOI/2026-12-12_SPEC_CLEAN01_DON_CODE_THUA.md`, 12/12/2026)
- **Mục tiêu:** xoá các hàm/biến không còn ai gọi, gỡ bộ chẩn đoán cũ khỏi nút "Hồi phục" và Q bang, chuyển 2 log chẩn đoán sang chú thích. Không thay đổi hành vi chức năng.
- **Phần 1 (nhóm A — xoá hàm/biến không ai gọi):**
  - **A1 (`lua/kl3d_auto_main.lua`):** xoá `KL3DAuto.MapProbe()` và khối chú thích liên quan (giữ `KL3DAuto.MapGraphDump` và `DumpMapGraphNow`).
  - **A2 (`lua/kl3d_ui_helpers.lua`):** xoá `KL3DUI.MapToRaw(x, y)` (giữ `RawToMap`).
  - **A3 (`lua/gauto_adapter.lua`):** xoá `GAutoAdapter.HasBuff(key)`.
  - **A4 (`lua/gauto_adapter.lua`):** xoá `GAutoAdapter.AddPointOverride(...)` (giữ `POINT_OVERRIDES`, `ResolvePointOverride`).
  - **A5 (`lua/gauto_adapter.lua`):** xoá `GAutoAdapter.DescribePath(...)` (giữ `DescribePathEx`).
  - **A6 (`lua/modules/mod_thuong_nhan.lua`):** xoá `ModThuongNhan.GoHome()` (giữ `StartBack`).
  - **A7 (`lua/modules/mod_thuong_nhan.lua`):** xoá `local function NearNpc()` (giữ `GoNpc`).
  - **A8 (`lua/modules/mod_ky_nang_song.lua`):** xoá `local function NextNpc(idx)` (giữ `HasNpc`, `GetNpcCfg`).
  - **A9 (`lua/modules/kl_quest.lua`):** xoá `KLQuest.Abandon(m)` (giữ `KLQuest.ById`, `KLQuest.ParseAim`, và `local function Abandon` trong `mod_q_bang.lua`).
  - **A10 (`src/KL3DAuto.Bridge/KL3DMemory.cs`):** xoá khai báo P/Invoke `FindWindow` (giữ `FindWindowEx`).
  - **A11 (`src/KL3DAuto.Bridge/KL3DMemory.cs`):** xoá `SendKey(int virtualKey)` cùng các khai báo không còn dùng `PostMessage`, `MapVirtualKey`, `WM_KEYDOWN`, `WM_KEYUP`.
  - **A12 (`src/KL3DAuto.Bridge/KL3DMemory.cs`):** xoá `RVA_SCENE_MANAGER`, `RVA_SCRIPT_SYSTEM`, `RVA_WORLD_MANAGER`, `RVA_MAIN_HWND` (giữ `RVA_OBJECT_MANAGER`).
  - **A13 (`src/KL3DAuto.Gui/GLogin.cs`):** xoá `ProfileNameForPid(int pid)` (giữ `StatusForPid`).
  - **A14 (`src/KL3DAuto.Gui/MainForm.cs`):** xoá `ParseSelectedMapId()` (giữ `ParseMapComboId`).
  - **A15 (`src/KL3DAuto.Gui/MainForm.cs`):** xoá trường `_grpQBChu` và dòng gán `_grpQBChu = grp;` (giữ biến cục bộ `grp`).
- **Phần 2 (B3 — gỡ bộ chẩn đoán khỏi nút "Hồi phục"):**
  - `src/KL3DAuto.Gui/MainForm.cs` (`TriggerManualHeal`): giữ phần gọi `KL3DUI.AutoEat` và log kết quả dùng thuốc; xoá đoạn gọi `DebugBagSummary` / `DiagPartial` và log `"Chẩn đoán: ..."`.
  - `lua/kl3d_ui_helpers.lua`: xoá `ActPriceOf`, `TN_PAT`, `MatchPat`, `KL3DUI.DebugTN`, `KL3DUI.DiagPartial`, `KL3DUI.DebugNpc`, `KL3DUI.DebugBagSummary`, `GuardBegin`, `GuardEnd`; bỏ `G_sf` khỏi `GuardCall` và khai báo `local G_bad = nil`; cập nhật chú thích phía trên `G_bad`; giữ nguyên `GuardDir`, `GuardLoadBad`, `GuardCall`, `CallAll`, `ScanButtons`, `FindActionButtons`, `IsActionButton`, `SafeStr`, `BagItemName`, `BagItemDefId`, `KL3DUI._fnOwner`. Nâng `KL3DUI.Version = "45g / CLEAN-01 don code thua (12/12)"`.
- **Phần 3 (B4 — xoá `DiagQuestApi`):**
  - `lua/modules/mod_q_bang.lua`: xoá `local function DiagQuestApi()`, lời gọi `DiagQuestApi()` trong `TurnIn`, và dòng chú thích mô tả nó.
- **Phần 4 (comment log chẩn đoán, không xoá):**
  - **C1 (`lua/modules/mod_thuong_nhan.lua`):** chuyển khối log `Thuong nhan [DIAG] KL3D_BagItemParam` trong `BagItemParam` sang chú thích với ghi chú bật lại.
  - **C4 (`lua/kl3d_ui_helpers.lua`):** chuyển khối log `Map N: GetPos cu / Core` trong `KL3DUI.GetPos` sang chú thích với ghi chú bật lại (giữ `KL3DUI._posCmpLogged` và dòng reset).

### 45h. [QB-10] Phó bản Khoáng trường: đoán hệ số toạ độ từ Core `KL3D_SelfPos`, thêm `khoáng trường = 5` & lưới an toàn mở khoá học lại (`SUA_LOI/2026-12-13_SPEC_QB10_HE_SO_PHO_BAN_KHOANG_TRUONG.md`, 13/12/2026)
- **Nguyên nhân (log ZzHàNhizZ 13/12, Q Công Trình 600004, phó bản Khoáng trường scene 38 64×64):**
  1. `InstanceFight` đoán hệ số nhỏ nhất trong `{1.66, 5, 8}` làm `rx/f <= w` nên chọn nhầm `1.66` thay vì `5` (dù Core `KL3D_SelfPos` trả `(17,15)` so với `Player:GetPos()/1.6 = (85,75)` tỉ lệ đúng `5`), rồi `LockSceneScale(38)` khoá luôn hệ số sai.
  2. `KL3DUI.SCALE_BY_NAME` thiếu `"khoáng trường"`.
  3. `GAutoAdapter.MoveTo` khi kẹt (toạ độ đọc gấp 3 lần đích) bị `IsSceneScaleLocked` chặn không cho học lại hệ số → nhân vật đứng đúng điểm nhưng Auto tưởng cách ~84 ô nên chạy vòng giữa `(34,24)` ↔ `(30,27)` không đánh quái.
- **Sửa:**
  - **4.1 (`lua/modules/mod_q_bang.lua` — `InstanceFight`):** khi scene chưa có hệ số (`SceneScale == 1`), trước luật cũ đọc `KL3D_SelfPos()` (bọc `pcall`, kiểm tra `type(KL3D_SelfPos) == "function"`), tính `fx = rx/cx`, `fy = ry/cy`, chọn `f` gần nhất trong `{1, 1.66, 5, 8}` nếu cả hai lệch `<= 10%` (`f ~= 1` thì `SetSceneScale`, log `"QB-10 he so tu Core: rx/cx=<fx> ry/cy=<fy> -> <f>"`); không có Core hoặc không khớp 10% thì log `"QB-10 doan he so khong co Core, co the sai"` (kèm `fx, fy` nếu có) rồi giữ luật cũ; sau đó `LockSceneScale` như cũ. Xoá `GAutoAdapter._qb10Relearned[scene]` khi tạo `st.pb` mới.
  - **4.2 (`lua/kl3d_ui_helpers.lua`):** thêm `{ k = "khoáng trường", f = 5 }` vào `KL3DUI.SCALE_BY_NAME` kèm đoạn chèn bổ sung khi nạp lại Lua nóng; xoá `GAutoAdapter._qb10Relearned = {}` trong `KL3DUI.ResetTamThoi`; nâng `KL3DUI.Version = "45h / QB-10 he so pho ban Khoang truong (13/12)"`.
  - **4.3 (`lua/gauto_adapter.lua` — `MoveTo`):** thêm lưới an toàn khi scene đã khoá hệ số và kẹt `>= 3` lần liên tiếp cùng một đích với tỉ lệ `k = (p.X/nx + p.Y/ny)/2` ổn định (`|p.X/nx - k| <= 0.05`, `|p.Y/ny - k| <= 0.05`, `k < 0.9` hoặc `k > 1.1`, 3 lần liền chênh nhau `<= 0.05`): mở khoá và học lại **1 lần/scene** (`GAutoAdapter._qb10Relearned[scene] = true`), `ClearSceneScaleLearned` → `SetSceneScale(scene, fNew)` → `LockSceneScale(scene)` → `ResetStuck()`, log `"QB-10 mo khoa hoc lai he so map <X>: <cu> -> <moi> (ti le <k>)"`, trả `true, "HOC_TOA_DO"`. Lần thứ 2 cùng scene giữ hành vi cũ (`"Khong hoc he so ... da khoa"`). Reset trạng thái theo dõi trong `ResetStuck`/`TrackStuck` và xoá cờ `_qb10Relearned` khi đổi scene (`OnSceneChanged` / `TrackStuck`).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, toán tử `%`, `gmatch`/`match`, `select`, `...`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không sửa C#/C++, không chạy lệnh terminal theo yêu cầu.

### 45i. [QB-11] Q bang đánh quái bấm nhầm NPC thân thiện (Lương A Bà, Thạch Lâm): lọc theo tên quái `#R..#W` trong Q + tự loại NPC bấm nhầm (`SUA_LOI/2026-12-13_SPEC_QB11_BAM_NHAM_NPC_KHI_DANH_QUAI.md`, 13/12/2026)
- **Nguyên nhân (log ZzHàNhizZ 13/12, Q Công Trình 600006, Thạch Lâm 49,55):**
  1. `KL3D_ListNpcs` trả mọi `CObject_PlayerNPC` (cả NPC lẫn quái, chưa có cờ thù địch), nên `FindNearestMob` chọn con gần nhất bất kỳ và bấm `Player:TalkToNpc` liên tục vào NPC thân thiện **Lương A Bà** (~60% lượt).
  2. Tên quái đích có sẵn trong nội dung Q (`#RHiệt Nham Thạch Nhân#W`) nhưng `ParseAim` / `Fight` không dùng.
  3. Chưa có cơ chế tự loại đối tượng bấm nhầm mở hội thoại; đóng hội thoại xong 2 s sau lại bấm tiếp cùng NPC.
- **Sửa:**
  - `lua/modules/mod_q_bang.lua`:
    - **3a (`StepInner`):** ngay sau `local aim = ParseAim(m.memo)`, tách `nm = Between(m.memo, "#R", "#W")`; nếu không rỗng và `string.len(nm) <= 40` thì gán `aim.name = nm` (dài hơn hoặc rỗng giữ `nil` như cũ).
    - **3b (`FindNearestMob`):** thêm tham số tùy chọn `want`, so khớp chứa không phân biệt hoa thường (`string.find(lowN, wantKey, 1, true) ~= nil`). Có `want` mà không có quái khớp thì trả `nil` để đứng chờ quái hồi, không bấm NPC khác; không có `want` (phó bản) giữ hành vi cũ.
    - **3c (`Fight`):** truyền `aim.name` vào cả hai lệnh `FindNearestMob(px, py, bk, aim.name)` và `FindNearestMob(aim.x, aim.y, bk, aim.name)`.
    - **3d (`Fight`, `BuildMobSkipSet`, `StepInner`):** đầu khối `if out == "TRAIN"` (trước khi chọn mục tiêu mới và trước `NpcClose`), nếu `st.lastMob` và `U().NpcDialogOpen()` thì thêm `st.lastMob` vào `st.badMob`, ghi log 1 lần `"Q bang: bỏ NPC (không phải quái): <tên>"` và xoá `st.lastMob`; sau `Player:TalkToNpc(npc.sid)` gán `st.lastMob = npc.name`. `BuildMobSkipSet` bỏ qua các tên trong `ModQBang.State.badMob`. Xoá `st.badMob = nil st.lastMob = nil` khi đổi Q (`m.memo ~= st.lastMemo`); `Reset()` / `ResetTam()` tự xoá do không giữ 2 trường này.
  - `lua/kl3d_ui_helpers.lua`: nâng `KL3DUI.Version = "45i / QB-11 loc ten quai, bo NPC bam nham (13/12)"`.
- **Ghi chú kiến trúc (quy tắc 1 `CLAUDE.md`):** chưa làm mục 3e (Core chưa có offset đọc cờ phe/thù địch của `CObject_PlayerNPC`); việc chọn mục tiêu vẫn dùng `KL3D_ListNpcs` của Core và `Player:TalkToNpc` của game, Lua chỉ thêm lọc theo tên quái trong Q và tự loại NPC bấm nhầm.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không dùng `#`, toán tử `%`, `gmatch`/`match`, `select`, `...`, `s:method()`, `L[`, dấu `\` trong chuỗi). Không sửa C#/C++, không làm mục 3e, không chạy lệnh terminal theo yêu cầu.

### 45j. [TN-23] Thương nhân: đồ mua thêm (tiền lẻ) ngưỡng theo shop + bán kèm hàng chính + trả phiếu có xác nhận (`SUA_LOI/2026-12-13_SPEC_TN23_DO_MUA_THEM_BAN_KEM.md`, 13/12/2026)
- **Nguyên nhân:**
  1. Bảng giá mua gộp chung LV1/LV2 và tầng vét tiền lẻ trộn lẫn với hàng chính; khi nâng cấp shop hoặc mua thêm món lẻ (vd Sơ Thái 5100 ở thành bạn LV2), món mua thêm không được đánh dấu riêng nên gây đứng chờ max giá x3 dù hàng chính đã bán xong.
  2. Trả phiếu cũ (`TN-21c`) đòi `st.mode == "BACK"` và túi rỗng (`table.getn(goodsInBag) == 0`), gây lặp vô hạn `TN_DU_PHIEU_TRA` khi phiếu đã đầy nhưng túi còn hàng không lãi; đồng thời bấm mù và đếm lượt ngay không xác nhận phiếu đã đổi.
- **Sửa (`lua/modules/mod_thuong_nhan.lua`):**
  - **2.1 (Hằng số & trạng thái):** nâng `ModThuongNhan.TN_VER = "TN-23 do mua them + tra phieu (13/12)"`; tách `IAUTO_BUY_PRICES` (comment giữ lại) thành `BUY_PRICES_LV1` (thành nhà, có `4900`) và `BUY_PRICES_LV2` (thành bạn, không có `4900`); thêm `LE_FALLBACK`, `LE_MSG_KEYS`; thêm `st.extra`, `st.mainBought`, `st.mainSoldHere`, `st.leMode`, `st.leStage`, `st.shopTh`, `st.tra`, `st.traFailStop`, `st.nhanPending`, `st.nhanTry`, `st.nhanFailStop`. `ResetSellState` giữ nguyên `st.extra`; `ResetTam`/`StartGo`/`StartBack` xoá `st.tra`, `st.traFailStop`, `st.nhanPending`, `st.nhanTry`, `st.nhanFailStop`.
  - **2.2 (`ShopThresholds`):** tính `giaMin` / `giaChinhMin` động theo các ô còn hàng của shop đang mở (`scene == C.HomeCityMapId` → LV1, ngược lại LV2), cache vào `st.shopTh` (xoá khi `ReopenShop`), log `"TN-23 gia la <gia> tai <map>"` cho giá ngoài bảng, dự phòng `LE_FALLBACK` + log `"TN-23 dung nguong du phong"` khi quét shop lỗi, log `"TN-23 shop <map> giaMin=.. giaChinhMin=.. tien=.."`.
  - **2.3 (`PickBuy` & xác nhận mua, áp dụng `BuyMode == 0`):** tách 2 bước: bước 1 mua chính (tầng 1 `lvTbl`, tầng 2 `HistSpread > 0` ngoài `lvTbl`), chuyển sang bước 2 tiền lẻ (`st.leMode = true`, log `"TN-23 sang buoc tien le (...)"`) khi `cash < giaChinhMin`, hết hàng chính hoặc bắt được câu báo `LE_MSG_KEYS`; bước 2 theo `st.leStage` (`0` = `giaMin`, `1` = mức giá kế tiếp, `2` = vét món đắt nhất `<= cap`; ưu tiên def chưa có trong túi; fallback dùng `LE_FALLBACK.prio`). Lưu `extra = (it.isExtra == true)` trong `st.pendingBuy`; khi xác nhận mua thật, đánh dấu `st.extra[def]` (nếu không phải `st.mainBought[def]`, log `"TN-23 danh dau do mua them ..."`) và món vừa chính vừa thêm thì coi là hàng chính (`st.mainBought[def] = true`, xoá `st.extra[def]` cùng thành).
  - **2.4 (`SellGoods`):** dọn `st.extra` các def không còn trong túi ở đầu hàm; hàng chính bán max đặt `st.mainSoldHere = true`, lãi `< x3` đặt `waiting = true` + `mainWaiting = true`; đồ mua thêm không bao giờ gây `waiting`, đạt `> x3` bán ngay (`"TN-23 ban do mua them dat max ..."`), chưa đạt và `ex.city ~= here` đưa vào `kem` để bán kèm hết (kể cả khi lỗ, log `"TN-23 ban kem do mua them ..."`) khi `st.mainSoldHere and not mainWaiting`.
  - **2.6 (`TraPhieu` & Bước 1 nhận phiếu):** thêm máy trạng thái `TraPhieu(nowMs, cash, fullNeed, why)` tối đa 5 lần nghỉ `>= 1333 ms`, kiểm tra lại túi (`FindNote() == nil` hoặc `newCash < cash0`) mới đếm lượt và log `"TN-23 tra/nhan lan i/5 ket qua OK ..."`, thất bại 5 lần log `"TN-23 TRA_PHIEU_THAT_BAI ..."` và dừng (`st.traFailStop = true`). Áp dụng cho E.2 đầy trước bán (bỏ điều kiện `BACK` và túi rỗng, log `"TN-23 tra phieu day truoc ban ..."`), `canSubmitFallback` (`TN_TRA_PHIEU_MIN`), và E.4 đầy sau bán (bỏ `BACK`, log `"TN-23 tra phieu day sau ban ..."`). Bước 1 nhận phiếu thêm xác nhận phiếu mới (`"TN-23 nhan phieu moi cash=.."`, dọn `st.extra` theo S7 chỉ xoá def không còn trong túi) và dừng `"TN_NHAN_PHIEU_THAT_BAI"` sau 5 lần chọn nhận không ra phiếu.
  - **2.7 (`SaveState`/`LoadState`):** lưu/nạp dòng `extra=def:qty:city:buyP,...` bằng `string.gfind` (Lua 5.0.1).
  - **2.8 (`ModThuongNhan._T`):** xuất `ShopThresholds`, `PickBuy`, `SellGoods`, `TraPhieu`, `SaveState`, `LoadState`, `BUY_PRICES_LV1`, `BUY_PRICES_LV2` ở cuối file cho harness test.
  - **Sửa sau check test lần 1 (Phần 3 — F1, F2):**
    - **F1 (`TraPhieu` & Bước 1 nhận phiếu):** chỉ tính vào giới hạn 5 lần (`st.tra.lan` / `st.nhanTry`) khi đã bấm được dòng (`TalkOption` trả `true`). Lần không bấm được đếm riêng (`st.tra.miss` / `st.nhanMiss`, reset trong `ResetTam`/`StartGo`/`StartBack` và khi nhận được phiếu); đạt `>= 10` mới dừng và log `"TN-23 TRA_PHIEU_THAT_BAI (khong bam duoc dong tra) ..."` / `"TN-23 NHAN_PHIEU_THAT_BAI (khong bam duoc dong nhan)"`. Bước kiểm tra kết quả (phiếu mất / tiền giảm) vẫn chạy trước mỗi lần thử trong `TraPhieu`.
    - **F2 (`Step`, `ResetSellState`, `TraPhieu`):** đánh dấu `st.soldHomeVisit = true` khi `SellGoods` trả `sold > 0` tại `scene == home`; khối E.2 dựa vào `st.soldHomeVisit` để log đúng `"TN-23 tra phieu day sau ban ..."` và `why = "sau_ban"` (ngược lại giữ `"truoc ban"` / `"truoc_ban"`). Xoá `st.soldHomeVisit` trong `ResetSellState` và khi `TraPhieu` thành công.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, giữ nguyên các log chẩn đoán cũ). Không sửa C#/C++, không chạy lệnh terminal, không commit theo yêu cầu.

### 45l. [QB-12] Đợt 1 (chỉ Lua): tăng tốc đổi mục tiêu, lọc tên dự phòng 10s, tắt nhặt đồ và chế độ đứng chờ (`stay`) trong phó bản Q bang (`SUA_LOI/2026-12-13_SPEC_QB12_TANG_TOC_DANH_PHO_BAN.md`, 13/12/2026)
- **Nguyên nhân (log Khoáng trường scene 66, chữ Công Trình 13/12):**
  - **N1:** `Fight` chỉ chọn/bấm mục tiêu tối đa 1 lần / 2 s (`nowMs - st.fightAt >= 2000`), quái chết xong vẫn phải chờ hết 2 s mới đổi mục tiêu.
  - **N4:** `InstanceFight` gọi `Fight` không truyền tên quái `#R..#W` trong memo Q nên không lọc tên quái trong phó bản.
  - **N5:** `Fight` gọi `PickAll` mỗi lần bấm mục tiêu và `FightStep` tạm dừng đánh tới 4 s khi `_lootBusyUntil` còn hạn (nhặt bọc trong phó bản).
  - **N6:** `PB_POINT.CongTrinh` có 2 điểm cách nhau ~5 ô nhưng `PB_IDLE_MS = 3000` khiến Auto chạy qua lại mỗi ~4 s (`het quai 3s`), cắt nhịp tự đánh dù quái tự kéo tới.
- **Sửa (đợt 1 chỉ Lua — chưa làm mục 3.1 Core `KL3D_ListMobs` trong `dllmain.cpp` và mục 3.3 nhịp tick trong `MainForm.cs`):**
  - `lua/modules/mod_q_bang.lua`:
    - **3.2 dự phòng (`ListMobs`, `GetMobList`, `IsMobDead`, `IsBadSid`, `PbSwitchReason`, `FindNearestMob`, `PbMobsNear`, `Fight`, `ResetPbFightState`):**
      - Thêm `ListMobs()` dò `type(KL3D_ListMobs) == "function"` (định dạng dự kiến `sid,x,y,hp,flag,tên;...`), chưa có Core mới thì trả `nil` (`hp = -1`) và tự chạy bản dự phòng qua `ListNpcs()`.
      - `FindNearestMob` và `PbMobsNear` bỏ qua `sid` đang trong `st.badSid` còn hạn (hết hạn tự xoá) và bỏ qua quái chết (`hp == 0` / `flag ~= 0` khi có `KL3D_ListMobs`).
      - Trong `Fight`, chỉ khi `aim.pb == true`: thay chu kỳ cứng 2000 ms bằng `PbSwitchReason` (yêu cầu `>= 300 ms` từ lần bấm trước): (a) `st.lastSid == nil`, (b) `st.lastSid` không còn trong danh sách hoặc đã chết, (c) `KL3D_MainTargetNpc()` trả chuỗi rỗng (không so `sid`, chỉ log lần đầu `"QB-12 sid lastSid=.. maintarget=.."` để kiểm tra hệ ID), (d) khi `hp >= 0` mà không giảm trong 4 s thì thêm `st.badSid[sid] = nowMs + 30000` (bỏ qua khi `hp = -1`), trần dự phòng `"t"` ở `>= 2000 ms`. Lưu `st.lastSid`, `st.lastMob`, `st.fightAt`. Ngoài phó bản (`not aim.pb`) giữ nguyên hoàn toàn hành vi cũ (2000 ms, `PickAll`, `NpcClose`, QB-11 `badMob`).
      - Reset `st.lastSid`, `st.badSid`, theo dõi HP/tên và bộ đếm thống kê (`ResetPbFightState`) khi đổi Q (`m.memo ~= st.lastMemo`) và khi tạo `st.pb` mới.
    - **3.4 lọc tên trong phó bản (`InstanceFight`, `Fight`):** `InstanceFight` truyền `pb = true, name = pbName` (`Between(m.memo, "#R", "#W")`, `<= 40` ký tự, bỏ qua với `KhuyechTruong`; các nhánh đệ tử/hộ tống chỉ thêm `pb = true`). Trong `Fight` khi `aim.pb` và có `aim.name`, tìm khớp tên trước; không có liên tục 10 s thì log 1 lần `"QB-12 10s khong co quai ten <name>, danh quai bat ky"` và tìm không lọc tên (vẫn bỏ skip set/đệ tử/`badMob`/`badSid`); có con khớp lại thì xoá mốc 10 s.
    - **3.5 tắt nhặt đồ trong phó bản (`InstanceFight`, `Fight`):** `Fight` khi `aim.pb` không gọi `PickAll`; mỗi lần chạy `InstanceFight` đặt `KL3DUI._qbNoLootUntil = nowMs + 3000`.
    - **3.6 chế độ `stay` (`CalcPbStay`, `InstanceFight`):** khi nạp `P.cfg`, bật `P.stay = true` nếu `cfg.stay == true`, chỉ có 1 điểm, hoặc mọi cặp điểm trong `cfg.pts` cách nhau `<= 10` ô, log 1 lần `"QB-12 pho ban stay=<true/false> (<so diem> diem)"`. Khi `P.stay`: không đổi điểm vì `het quai 3s` hay `qua 60s`, chỉ đổi khi `PbMobsNear == 0` liên tục `PB_WAIT_IDLE_MS` (60 s, log `stay het quai 60s`). Khi không `stay`: điều kiện `het quai 3s` đòi thêm nhân vật đứng yên `> 2 s` (`P.lastPx`, `P.lastPy`, `P.stillSince`, dịch `> 0.5` ô thì reset); giữ nguyên `qua 60s` và nhánh bỏ điểm không tới được (`goSince 45 s` / `stuckCnt >= 6`).
    - **Log mục 5 (`Fight`, `InstanceFight`):** mỗi lần đổi mục tiêu trong phó bản ghi `"QB doi muc tieu ly do=<a|b|c|d|t> sau=<ms> tu lan bam truoc, sid=<sid>, ten=<ten>, hp=<hp>"`; mỗi 60 s trong phó bản ghi `"QB-12 thong ke 60s: doi=<n> tb=<ms> khong_quai=<s>s"` rồi reset bộ đếm.
  - `lua/kl3d_ui_helpers.lua`:
    - Chặn `KL3DUI.AutoLoot` và `KL3DUI.LootBoxStep` khi `KL3DUI._qbNoLootUntil` và `nowMs` hợp lệ (`nowMs < _qbNoLootUntil`; nếu `nowMs == nil` thì không chặn).
    - Trong `KL3DUI.FightStep`: bỏ qua `_lootBusyUntil` khi `_qbNoLootUntil` còn hạn.
    - Nâng `KL3DUI.Version = "45l / QB-12 doi muc tieu nhanh pho ban (13/12)"`.
- **Ghi chú kiến trúc (quy tắc 1 `CLAUDE.md`):** Core (`KL3DAuto.Core.dll`) chưa có hàm đọc HP và cờ chết của quái nên đợt 1 tạm xử lý ở Lua theo bản dự phòng (`KL3D_ListNpcs`, `KL3D_MainTargetNpc`, `Player:TalkToNpc`); đợt 3 sẽ bổ sung export `KL3D_ListMobs` trong Core để bật đủ điều kiện (b)(d) theo HP thật.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `select`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi; mọi lời gọi Core/game bọc `pcall` + kiểm `type == "function"`). Không sửa `.cpp`/`.cs`, không chạy lệnh terminal, không commit theo yêu cầu.
- Sửa nóng: `ipairs(GetMobList())` gây lỗi Lua 5.0 (ipairs 2 tham số) -> GetMobList trả 1 giá trị.
- **Đợt 2 (GUI — mục 3.3):**
  - `src/KL3DAuto.Gui/MainForm.cs:4020-4025`: đổi điều kiện gọi `KL3DAuto.Step` sang `acc.LuaBootstrapped && (_tickCount % 3 == 0 || qbPbFast)` với `qbPbFast = !string.IsNullOrEmpty(acc.ModuleStatus) && acc.ModuleStatus.StartsWith("QB_") && acc.ModuleStatus.Contains("_PB_DANH")` để chạy mỗi tick (~180 ms) khi đang đánh quái trong phó bản Q bang; giữ nguyên Chế độ nhẹ (nhân đôi Interval) và mọi trạng thái khác.
- **Đợt 3 (Core + Lua — mục 3.1 & 3.2):**
  - `src/KL3DAuto.Core/dllmain.cpp:1348-1522, 1595`: thêm export `KL3D_ListMobs()` (đăng ký trong `RegisterTripperFunctions`, giữ nguyên `KL3D_ListNpcs` và `KL3D_BagItemRaw`), dùng bộ đệm riêng `g_mobOut[32768]`, trả 2 giá trị: chuỗi `sid,x,y,hp,flag,tên;` cho mọi `CObject_PlayerNPC` trong server map và chuỗi trạng thái (`OK hp=+0x11C/+0x08/+0x3C` hoặc `HP_TAT: ...`).
    - **Cách dò động (1 lần trong `__try`, không ghi cứng địa chỉ/offset):** (1) tìm chuỗi `"GetHPPercent\0"` (byte trước là 0) trong ảnh exe → VA; (2) quét section thực thi tìm `68 <VA>` có 13 byte ngay trước là `C7 00 <fn> 6A 01 68 <thunk>` (`fn` nằm trong ảnh exe); (3) trong `0xA0` byte đầu của `fn` tìm mẫu `8B 86 ?? ?? ?? ?? 83 EC 08 8B 75 08 8B 40 ?? F3 0F 10 40 ??` (chấp nhận biến thể `D9 40 ??` thay cho `F3 0F 10 40 ??`) để lấy `offCharData`, `offInner`, `offHp`; (4) kiểm tra chéo `offCharData == OFF_OBJ_CHARDATA` (`0x11C`) và `offInner == OFF_CHARDATA_INNER` (`0x08`). Không tìm thấy / lệch offset → tắt phần máu (`hp = -1`, `flag = 0`, trạng thái `HP_TAT: ...`), vẫn trả danh sách quái.
    - **Quy đổi HP:** đọc `float f` trong `__try`; `f` trong `[0, 1.001]` → `(int)(f*100+0.5)`, `(1.001, 100.5]` → `(int)(f+0.5)`, khác/NaN/lỗi đọc → `-1`; `flag = 1` nếu `hp == 0`, ngược lại `0`.
  - `lua/modules/mod_q_bang.lua:1084-1103, 1132-1151, 1175-1238, 1278-1378`:
    - `ListMobs()` giữ nguyên trả 1 giá trị (`GetMobList()` vẫn trả 1 giá trị) và lưu trạng thái thứ 2 của `KL3D_ListMobs()` vào `st._lastListMobsStatus` để log 1 lần trong phó bản (`QB-12 ListMobs trang thai: ...`).
    - `PbSwitchReason`: thêm lý do `c2` sau bước (b) — đọc `KL3D_MainTargetNpc()` (`pcall`), tách `sid` bằng `string.find(mtRaw, "^(%-?%d+)|")`; nếu khác `st.lastSid` và con đó còn sống, có trong `mobList`, không `badSid`, không trong `BuildMobSkipSet()`, tên không chứa `"đệ tử"` → trả `"c2", elapsed, mtSid` (`adoptSid`); ngược lại trả `"c2", elapsed` để chọn lại con gần nhất.
    - `Fight` nhánh `aim.pb`: khi có `adoptSid` thì không bấm `TalkToNpc`, cập nhật luôn `st.lastSid`, `st.lastMob`, `st.fightAt`, reset theo dõi HP cho sid mới, cộng thống kê và log `QB doi muc tieu ly do=c2 (game tu chon) ...`. Thêm log chẩn đoán tối đa 1 lần / 10 s: `QB-12 kiem tra HP: sid=.. core=.. target=..` (so sánh HP từ `KL3D_ListMobs` với `Target:GetHPPercent()` trong `pcall`). Không đổi gì ngoài phó bản; rà soát thủ công chuẩn Lua 5.0.1.
  - **Lưu ý triển khai Core:** phải **tắt game + tắt Auto**, chạy `Build_Auto.bat`, rồi mở lại game thì `KL3DAuto.Core.dll` mới (`KL3D_ListMobs`) mới có tác dụng.

### 45k. [XP-01] Xa phu chọn dòng cố định theo iAuto, bỏ bước "học", không bấm Lâu Lan (`SUA_LOI/2026-12-13_SPEC_XP01_XA_PHU_THEO_IAUTO.md`, 13/12/2026)
- **Nguyên nhân:** `XA_PHU_DEST` trống nên `LearnXaPhu` phải nói chuyện NPC rồi dò tên map theo chuỗi con trên toàn bộ `KLMapGraph.Scenes` để "học" cạnh `xp`. Bước học không chờ hộp thoại (dễ nói lặp làm đóng hộp rồi lặng lẽ bỏ Xa phu sau 3 lần), dò chuỗi con dễ nhận nhầm map, và có nguy cơ bấm nhầm dòng **Lâu Lan** (điểm riêng bản Kiếm Long, Sandy yêu cầu không bao giờ bấm).
- **Sửa (`lua/gauto_adapter.lua`):**
  - **Hằng số & trạng thái (`XA_PHU_LINES`, `XA_PHU_SKIP`, `_xp`):** thêm `GAutoAdapter.XA_PHU_LINES = { "Nam Hải", "Nam Chiêu", "Trường Bạch Sơn" }` và `GAutoAdapter.XA_PHU_SKIP = { "Lâu Lan" }` cạnh bảng `XA_PHU`; giữ `_xp` với `logged` (ghi log 1 lần/thành) và `missLogged` (ghi log 1 lần/tên map không thấy), chú thích bỏ dòng khởi tạo `_xp.learned` cũ.
  - **Tiện ích & log (`XpTrim`, `XpIsMainCity`, `XpIsSkipUtf8`, `XpIsSkipText`, `DtLogOptions`):** thêm hàm trim, kiểm tra 3 thành chính (`0/1/2`) và kiểm tra danh sách bỏ qua `XA_PHU_SKIP`; mở rộng `DtLogOptions(tag, perLine, optsArg)` giữ nguyên hành vi cũ khi gọi 1 tham số và hỗ trợ in từng dòng dạng `Xa phu <NPC>: dong <i> '<text>' script=<s> opt=<o>` khi `perLine = true`.
  - **`GAutoAdapter.XaPhuDest(city)`:** bỏ đọc `_xp.learned` (chú thích lại), tìm scene trong `KLMapGraph.Scenes` có tên **bằng đúng** (sau trim) từng tên trong `XA_PHU_LINES`; bỏ qua 3 thành chính (`0/1/2`) và các tên trong `XA_PHU_SKIP`; không tìm thấy tên nào thì log 1 lần `"Xa phu: khong tim thay map '<ten>' trong KLMapGraph"`. Vẫn cộng `XA_PHU_DEST[city]` điền tay (nếu có) nhưng cũng loại 3 thành chính và `XA_PHU_SKIP`. Cạnh `xp` trong `GetEdges` dùng trực tiếp `XaPhuDest` mới (giữ thứ tự sau cổng và dịch trạm).
  - **Bỏ bước học (`MoveTo`, `LearnXaPhu`):** chú thích toàn bộ hàm `GAutoAdapter.LearnXaPhu` và đoạn gọi trong `GAutoAdapter.MoveTo` kèm ghi chú `-- bo theo XP-01 45k, thay bang XA_PHU_LINES`.
  - **`GAutoAdapter.UseDichTram(hop, p, nowMs)` (nhánh `hop.gatetype == "xp"`):**
    - Lần đầu mở hộp Xa phu ở mỗi thành (khi có dòng): ghi log 1 lần từng dòng qua `DtLogOptions("Xa phu " .. GN(c.name), true, opts)`.
    - Chọn dòng có text sau khi trim **bằng đúng** tên map đích (`DtLow(XpTrim(o.text)) == DtLow(XpTrim(GN(rawDest)))`); mọi dòng chứa tên trong `XA_PHU_SKIP` không bao giờ được bấm kể cả khi khớp; không dò chuỗi con, không chọn theo vị trí, không bấm menu con `DT_MENU_KEYS`.
    - Giữ nguyên không xuống ngựa khi nói chuyện, chờ hộp thoại 8 s, `DoConfirm`, chờ đổi map 10 s, 2 lần không đổi map → `DtNext` và bỏ cạnh như cũ.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `select('#')`/`...`, không `s:method()`, dùng `table.getn`/`string.gsub`/`string.find`/`string.len`, khớp đủ `function`/`if`/`for`/`end`). Claude kiểm tra 13/12: cú pháp trên Lua 5.0.1 của game OK, mock 10/10 ca (XaPhuDest 3 thành ra 22/28/34; loại Lâu Lan + thành chính trong XA_PHU_DEST; đích Nam Chiêu bấm dòng 5; dòng có dấu cách thừa vẫn khớp; Lâu Lan không bấm; Nam Hải không khớp "Nam Hải Cổ Đảo"; log script/opt). Còn chờ (6 dòng như spec: đích "Nam Chiêu" bấm dòng 5, đích "Lâu Lan" không bấm và bỏ cạnh, đích "Nam Hải" không khớp "Nam Hải Cổ Đảo") và kiểm tra trong game thật (bật ô Xa phu, chạy Q bang đi vùng Nam Hải/Nam Chiêu/Trường Bạch Sơn).

### 45m. [PHU-01] Định Vị Phù: đọc map + tọa độ trực tiếp từ vật phẩm qua Core `KL3D_BagItemRaw`, quét túi tự động & bật cho Tàng Bảo Đồ (`SUA_LOI/2026-12-13_SPEC_PHU01_DINH_VI_PHU_DOC_TU_VAT_PHAM.md`, 13/12/2026)
- **Nguyên nhân:**
  1. Bảng `GAutoAdapter.PHU` trống và `PlayerPackage:GetItemName`/`GetItemDesc` là `nil` trong bản game hiện tại nên `TryPhu` luôn thoát (`0` lần dùng phù dù ô "Dùng phù dịch chuyển" mặc định BẬT).
  2. Dữ liệu Định Vị Phù (map tại `extra+0x50`, X tại `+0x52`, Y tại `+0x54`, trạng thái/số lần tại `+0x4C..+0x4F`) nằm ngay trong vùng nhớ `extra` của vật phẩm nhưng Core mới chỉ đọc `param0/param1` (`KL3D_BagItemParam`), chưa có hàm đọc đủ word `+0x54` và 64 byte chẩn đoán.
  3. `kl3d_auto_main.lua` mới chỉ bật `UsePhu` cho nhánh `ModQBang`, chưa bật cho `ModTangBaoDo`.
- **Sửa:**
  - `src/KL3DAuto.Core/dllmain.cpp`:
    - Thêm `BagItemRawSafe` + `Lua_KL3D_BagItemRaw` và đăng ký `KL3D_BagItemRaw` trong `RegisterTripperFunctions` (cạnh `KL3D_BagItemParam`, giữ nguyên `KL3D_BagItemParam`).
    - Dùng cùng đường lấy item (`PoolInit`, `VF_POOL_GETITEM`, `VF_ITEM_IDTABLE`, `VF_ITEM_EXTRA`), bọc `__try/__except`, trả `"EMPTY"` / `"NO_EXTRA"` / `"BADARG"` / `"OFF"` / `"ERR"` như hàm cũ; khi thành công trả `OK|<defId>|<p0>|map=<u16@0x50>|a=<u16@0x52>|b=<u16@0x54>|u8=<b4C>,<b4D>,<b4E>,<b4F>|hex=<64 byte extra+0x30..0x6F>` với bộ đệm `static char out[320]` (`sprintf_s`).
  - `lua/gauto_adapter.lua`:
    - Thêm `GAutoAdapter.PHU_DEFIDS` (khởi tạo `[30501022] = true`) và `GAutoAdapter._phu.unkLogged`; giữ nguyên bảng `GAutoAdapter.PHU` làm dự phòng.
    - Thêm `ParsePhuRaw`, `PhuIsOutOfCharges` (kèm `TODO PHU-01`: tạm coi hết lần khi cả 3 byte `4D, 4E, 4F` đều `= 0`, chờ xác nhận byte "còn" sau 1 lần dùng theo spec 4.2), `GAutoAdapter.ScanPhu(nowMs)`: chỉ chạy khi `type(KL3D_BagItemRaw) == "function"`, duyệt `0..(BagMax-1)` (chỉ gọi Core cho ô có vật phẩm khi có `BagAction`/`ActionId`), loại hoàn toàn phù trắng (`p0 == 0` hoặc `a == 0`), nhận phù có `defId` trong `PHU_DEFIDS`, log 1 lần `"Phu moi? defId=<d> idx=<i> map=<m> a=<a> b=<b> u8=<...>"` cho `defId` lạ giống bố cục (không tự dùng). Cache 30 s, làm mới khi đổi `SceneID` (`OnSceneChanged`) và ngay sau khi dùng phù; log `"Phu trong tui: ..."` 1 lần mỗi khi danh sách thay đổi.
    - Cập nhật `UsePhu(entry, nowMs, destScene)`, `UsePhuTo(to, nowMs)` và `TryPhu(p, destScene, path, nowMs, nx, ny)` (giữ bản cũ trong chú thích `-- PHU-01 45m`):
      - `TryPhu` nhận thêm `nx, ny` từ `MoveTo`; ưu tiên nguồn `ScanPhu` trước `GAutoAdapter.PHU`. Phù có `map == destScene` (và đang không ở `destScene`) dùng ngay không cần điều kiện chặng; phù map trung gian giữ điều kiện rút ngắn `>= 2` chặng; nhiều phù cùng map chọn `(x,y)` gần `(nx,ny)` nhất (không có `nx,ny` lấy phù đầu).
      - `UsePhu` gọi lại `KL3D_BagItemRaw(idx)` ngay trước khi kích hoạt để xác nhận túi chưa xê dịch và phù vẫn khớp `map`/còn lần/không trắng; khoá `fail` theo `"idx"..idx..":"..map` (12 s không đổi map bỏ 5 phút); log `"Dung phu idx=<i> map=<m> (<x>,<y>) -> dich <scene>"`.
      - `UsePhuTo(to, nowMs)` hỗ trợ cả `to` là số (dùng phù quét được) và `"BANG"` (giữ bảng `PHU`).
      - `OnSceneChanged` xoá cache quét phù (`scanAt`/`scanScene`) và xoá `usingAt` khi `pending` hoàn tất.
  - `lua/kl3d_auto_main.lua`:
    - Nhánh `ModTangBaoDo`: bật `GAutoAdapter.Config.UsePhu = (not ModQBang) or (not ModQBang.Config) or (ModQBang.Config.DungPhu ~= false)` (dùng chung ô "Dùng phù" ở khung Q bang). Các module khác giữ `UsePhu = false`; Thương nhân vẫn bị chặn bởi `IsTrader()`.
- **Kiểm tra:** Đã rà soát thủ công cú pháp C++ (`dllmain.cpp`) và chuẩn Lua 5.0.1 (`gauto_adapter.lua`, `kl3d_auto_main.lua`: không `#`, không toán tử `%`, không `gmatch`/`match`, không `s:method()`, cân khối `if/for/function/end`). Claude kiểm tra 13/12: cú pháp Lua 5.0.1 OK, mock 8/8 ca đúng (ScanPhu ra idx 1 map 1 + idx 2 map 0, bỏ phù trắng và defId lạ + log `Phu moi?`; Hàng Châu 2 -> Tô Châu chọn idx 1; chờ 12 s rồi khoá 5 phút; đang ở map đích không dùng; 2 phù cùng map chọn gần; phù hết lần bỏ qua). Core build 0 lỗi (bản thử ngoài bin; bin chưa ghi đè vì game đang mở). Lua mới tự bỏ qua khi Core cũ chưa có `KL3D_BagItemRaw`.

### 45o. [PROC-01] Cập nhật REA & RVA dự phòng `ClientVer=100077`, nối `GlobalSlot` (`RVA-01`), chuẩn hoá link REA & gộp changelog (`SUA_LOI/2026-12-15_SPEC_PROC01_GOP_CHANGELOG_VA_PHAN_TICH_SUA_15_12.md`, 15/12/2026)
- **Nguyên nhân:**
  1. Bản cập nhật game `KL3DClient.exe v100077` dịch toàn bộ 5 RVA tĩnh dự phòng `+0x3000` so với `v100059`; lần sửa sáng 15/12 đã đổi hằng `RVA_OBJECT_MANAGER` / `RVA_SCRIPT_SYSTEM` trong `dllmain.cpp` nhưng hai biến `GlobalSlot` thật sự dùng làm gợi ý dò vtable (`g_gsObjMgr`, `g_gsScript`) vẫn ghi cứng RVA cũ (`0x0026F7C0`, `0x002820E0`).
  2. Link tới 4 tệp dữ liệu REA trong `REA/KiemLong/SUMMARY_KiemLong.md` dùng đường dẫn tuyệt đối `file:///D:/DevV2/...` chỉ đúng ở máy công ty.
  3. Changelog sáng 15/12 ghi nhầm thành mục "21" trong file lẻ `Auto/THAY_DOI_VA_SUA_LOI.md` ở thư mục gốc thay vì changelog chính `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
- **Sửa:**
  - **Phân tích REA `KL3DClient.exe v100077`** (`2,613,760` B, SHA256 `69a1c40c2ee1098e2b21d9d1a51bd20adeabe52739068ce998514c1308808b65`, chuyển từ mục "21"):
    - Lưu đầy đủ artifact vào `REA/KiemLong/`: `kl3d_v100077_rvas.json`, `kl3d_v100077_new_strings.txt`, `config_axp_list_v100077.txt`, `interface_axp_list_v100077.txt` và cập nhật `SUMMARY_KiemLong.md`.
    - Toàn bộ 5 RVA tĩnh dự phòng dịch `+0x3000`: `RVA_OBJECT_MANAGER = 0x002727C0`, `RVA_SCENE_MANAGER = 0x00272698`, `RVA_SCRIPT_SYSTEM = 0x002850E0`, `RVA_WORLD_MANAGER = 0x00285108`, `RVA_MAIN_HWND = 0x00272620`.
    - Mẫu byte `SELL_PAT` của `KL3D_ShopSell` (`Booth_SellItem`) vẫn khớp duy nhất tại `0x004ac9ad`.
    - `Config.axp` (`1,611` mục) & `Interface.axp` (`740` mục): `commonitem.txt` tăng lên `4,276,527` B, `equipbase.txt` tăng lên `8,956,922` B.
    - `src/KL3DAuto.Bridge/KL3DMemory.cs`: giữ RVA dự phòng `RVA_OBJECT_MANAGER = 0x002727C0` đã cập nhật.
  - **RVA-01 (`src/KL3DAuto.Core/dllmain.cpp`):**
    - Trong khởi tạo `g_gsObjMgr` và `g_gsScript` (`GlobalSlot`): thay số cứng `0x0026F7C0` và `0x002820E0` bằng `RVA_OBJECT_MANAGER` (`0x002727C0`) và `RVA_SCRIPT_SYSTEM` (`0x002850E0`) làm gợi ý cho `FindGlobalByVtable` (chọn biến gần RVA nhất; RTTI vẫn là đường chính). Không thêm RVA mới.
  - **Chuẩn hoá link (`REA/KiemLong/SUMMARY_KiemLong.md`):**
    - Đổi 4 đường dẫn `file:///D:/DevV2/...` ở mục 3 sang đường dẫn tương đối (`kl3d_v100077_rvas.json`, `kl3d_v100077_new_strings.txt`, `config_axp_list_v100077.txt`, `interface_axp_list_v100077.txt`).
  - **Gộp changelog (`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`):**
    - Chuyển nội dung mục "21" từ `Auto/THAY_DOI_VA_SUA_LOI.md` sang mục `45o. [PROC-01]`; đã xoá (Claude, 15/12) file `Auto/THAY_DOI_VA_SUA_LOI.md`.
- **Kiểm tra:** Đã đọc lại toàn bộ `src/KL3DAuto.Core/dllmain.cpp` (không còn `0x0026F7C0` / `0x002820E0` trong code; `RVA_OBJECT_MANAGER` và `RVA_SCRIPT_SYSTEM` đều là `static const DWORD` khai báo trước `g_gsObjMgr`/`g_gsScript`) và `REA/KiemLong/SUMMARY_KiemLong.md` (không còn link `file:///D:/...`). Chưa build `KL3DAuto.Core.dll`, chưa chạy game kiểm tra log, chưa thao tác git; `Auto/THAY_DOI_VA_SUA_LOI.md` đã xoá (Claude, 15/12).

### 45p. [Q12-03] Q1/Q2/Q3 Tô Châu theo ID server (`50100–50102`), sửa hết lượt sai khi đang giữ Q khác & thêm ô nhập số vòng/ngày (`SUA_LOI/2026-12-15_SPEC_Q12_03_TO_CHAU_ID_SERVER_SO_VONG.md`, 15/12/2026)
- **Nguyên nhân:**
  1. `mod_q12_to_chau.lua` trước đây chứa bảng đối chiếu nhầm `ModQ12.TAN_TAM_HOAN` (`50220–50222` / `1256–1258`) thay vì ID server Q1/Q2/Q3 Tô Châu thật (`50100–50102` / `1260–1262`), chưa gán sẵn `ModQ12.IDS`, và chưa chặn tường minh `opt == 2` (vào phó bản) hoặc script `50106` (Nhận danh hiệu) trong `IsEnterOption`.
  2. Luật server chỉ cho giữ 1 Q trong dải `1260–1269` (`CheckConflictMission`): khi đang giữ Q1 thì NPC không hiện dòng Q2/Q3, khiến bản cũ ở B3 / `p.kind == "NHAN"` đánh dấu nhầm `hetLuot` rồi dừng `Q12_HET_LUOT`.
  3. Chưa có giới hạn số vòng/ngày theo yêu cầu Sandy (mặc định 5, ô điền tay 1–10) và bộ đếm riêng từng Q/nhân vật theo ngày.
- **Sửa:**
  - `lua/modules/mod_q12_to_chau.lua`:
    - **Bảng server & cấu hình:** xoá `ModQ12.TAN_TAM_HOAN`; thêm `ModQ12.SERVER` (`50100/1260`, `50101/1261`, `50102/1262`); nâng `ModQ12.VER = "Q12-03 ID server + so vong (15/12)"`; gán sẵn `ModQ12.IDS = { Q1 = 50100, Q2 = 50101, Q3 = 50102 }`; thêm `C.SoVong = 5`, `C.Dem1/Dem2/Dem3 = 0`, `HET_LUOT_KEYS` (`"vượt quá"`, `"ngày mai"`), `CHO_30P_KEYS` (`"30 phút"`); giữ `NPC.Q2` ưu tiên `"Hoa Kiếm Vũ"` (`"Hoa Kiếm Ảnh"` dự phòng) và bổ sung tên Q thật vào `qKeys` dự phòng.
    - **Học ID dự phòng (`FindMissionFor`, `StepNhanTra` nhánh `NHAN`):** `FindMissionFor` tìm theo `ModQ12.IDS[qName]` trước rồi rơi về `qKeys` dự phòng; khi nhận ra `newM` có `newM.id` khác `SERVER[p.q].script` thì log 1 lần `"Q12: id so Q khac server: Qx=<id>"` và dùng ID đọc được.
    - **Chọn dòng & chặn vào phó bản (`IsQ12Script`, `IsEnterOption`, `ClickAcceptOption`, `ClickReturnOption`):** `IsEnterOption` chặn tường minh `tonumber(o.opt) == 2` của script `50100/50101/50102` và script `50106`; `ClickAcceptOption` / `ClickReturnOption` ưu tiên chọn `tonumber(x.script) == n.script and tonumber(x.opt) == 1` trước tiên (chữ chỉ là dự phòng).
    - **Sửa hết lượt sai & luật 1 Q (`HasOtherQ12Mission`, `HasNpcOrSysMsg`, `HandleAcceptNoMission`, `StepNhanTra`):** kiểm tra `HasOtherQ12Mission` trước khi nhận ở B3 và trước khi đánh dấu `hetLuot` ở cả B3 lẫn `p.kind == "NHAN"` ⇒ trả `Q12_<Q>_CHO_Q_KHAC`, không đánh dấu hết lượt, không dừng. Lời `"30 phút"` ⇒ `Q12_<Q>_CHO_30P`, chờ 5 phút rồi thử lại, không dừng. Chỉ đánh dấu `hetLuot` khi có `"vượt quá"`/`"ngày mai"` (lời NPC hoặc tin hệ thống), hoặc sổ Q trống mà 3 lần liên tiếp không thấy dòng (cách nhau `>= 10 s`). Thứ tự nhận giữ `Q1 -> Q2 -> Q3`, bỏ qua Q đã đủ vòng.
    - **Giới hạn số vòng (`GetDem`, `IsDuVong`, `AllEnabledDuVong`, `AllEnabledOut`, `StepNhanTra`):** Q có `DemX >= SoVong` không nhận nữa (`Q12_<Q>_DU_VONG`), vẫn trả ở B2 nếu đang giữ Q `XONG`; khi tất cả Q đang tích đều đủ vòng và không còn Q để trả thì `Stop("Q12_DU_VONG")`.
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - **Giao diện (`BuildTabNhiemVu`):** đổi tooltip `_cboxQ2` thành `"Hoa Kiếm Vũ 251,108"`; thêm `_numQ12SoVong` (`Min=1, Max=10, Value=5, Width=40`) và nhãn `"vòng"` vào **CUỐI** `_cboxQ1.Parent.Controls` sau `_cboxQ12Tra` (quy tắc 5 `CLAUDE.md`, tự động lưu/nạp `ui.numQ12SoVong` theo nhân vật, `.ini` cũ mặc định `5`).
    - **Cấu hình & bộ đếm ngày (`AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict`, `ParseQ12Dem`, `IncrementQ12Dem`, `CopyConfigFrom`):** thêm `Q12SoVong`, `Q12Dem1/2/3`; lưu `Q12Dem` dạng `"yyyy-MM-dd|q1|q2|q3"` trong hồ sơ từng nhân vật (đổi ngày tự về `0`, không chép sang nhân vật khác khi dùng "Chép cấu hình từ…").
    - **Đồng bộ & dừng (`TickAccount`, `BuildModuleConfigLua`):** khi nhận `Q12_Q1_DA_NHAN` / `Q12_Q2_DA_NHAN` / `Q12_Q3_DA_NHAN` thì tăng `Q12Dem` tương ứng và gọi `SaveSettings()`; xử lý `Q12_DU_VONG` giống `Q12_DUNG`; đẩy thêm `c.SoVong`, `c.Dem1`, `c.Dem2`, `c.Dem3` xuống `ModQ12.Config`.
    - **Sửa sau review (BTD03b — `ResetToDefaults`, `SwitchProfile`):** `ResetToDefaults(acc, keepQ12Dem = true)` giữ lại giá trị `KeyQ12Dem` đang có của chính nhân vật để chép cấu hình (`CopyConfigFrom`) không làm mất bộ đếm vòng Q12 trong ngày; riêng `SwitchProfile` truyền `keepQ12Dem = false` để không mang bộ đếm sang nhân vật khác.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa trong `lua/modules/mod_q12_to_chau.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi) và `src/KL3DAuto.Gui/MainForm.cs` (khai báo, kiểu dữ liệu, cân ngoặc, thứ tự `Controls`). Chưa chạy lệnh terminal, chưa build `KL3DAuto.Gui.exe`, chưa chạy mock test và chưa thử trong game thật theo phạm vi brief (để Claude chạy mục 4 Check test).

### 45q. [BTD-3] Q Trừng hung đả đồ ở Ngô Giới (Tô Châu, `229020`) + mở Bảo tàng đồ (`30000000`) đọc qua Core (`SUA_LOI/2026-12-15_SPEC_BTD03_Q_TRUNG_HUNG_NGO_GIOI_TO_CHAU.md`, 15/12/2026)
- **Nguyên nhân:**
  1. `mod_tang_bao_do.lua` bản BTD-2 mới chỉ có vòng mở bản đồ sẵn trong túi, chưa có vòng làm Q Trừng hung đả đồ (`229020`, mission `1200`) tại Ngô Giới (Tô Châu, scene 1, script NPC `001058`) để tự kiếm Bảo tàng đồ (`30000000`).
  2. `MAP_ITEM_IDS` trước đây gộp nhầm `30505205` (Năng kim danh thiếp — không phải bản đồ) vào danh sách bản đồ.
  3. `KL3DUI.BagItemDefId` chưa ưu tiên gọi Core `KL3D_BagItemParam(ô)` trước `PlayerPackage:GetItemTableIndex`, và `MO_BAN_DO` chưa gọi `KL3D_BagItemRaw(ô)` để log `hex` đối chiếu offset toạ độ và chưa bỏ qua cổng phó bản kho báu (`229021`, cần đội ≥ 3).
- **Sửa:**
  - `lua/kl3d_ui_helpers.lua`:
    - **`BagItemDefId(act, i)`:** ưu tiên gọi Core `KL3D_BagItemParam(tostring(i))` trước (tách `^OK|(%-?%d+)|`), chỉ rơi về `PlayerPackage:GetItemTableIndex` / `GetItemTableIndex` / `act:GetDefineID()` khi Core không trả ID hợp lệ.
  - `lua/modules/mod_tang_bao_do.lua`:
    - **Cấu hình & hằng số:** nâng `ModTangBaoDo.VER = "BTD-3 Q Ngo Gioi + mo BTD (15/12)"`; thêm `C.CheDo = "Q_NGO_GIOI"` (mặc định mới; hỗ trợ `"MO_BAN_DO"`), `C.SoVong = 10`, `C.MoBanDo = true`; thêm `NPC_NGO_GIOI`, `ITEM_TRUNG_AC_LENH = 40004000`, `ITEM_BAO_TANG_DO = 30000000`; sửa `MAP_ITEM_IDS = { [30000000] = true }` (bỏ `30505205`); trong `IsMapItem`, khi có `def > 0` chỉ đối chiếu `MAP_ITEM_IDS` để không bao giờ nhận nhầm `30505205`.
    - **An toàn & tiện ích (`ReadPlayerMoney`, `IsBagFull`, `HasGuajiQuestion`, `ParseMobList`, `ListMobsCore`, `SnapshotMobSids`, `FindNewMob`, `FindBagItemByDefId`):** kiểm tra tổng tiền (`MONEY` + `MONEY_JZ`) < 1000 ⇒ `Stop("HET_TIEN")`, túi đầy ⇒ `Stop("DAY_TUI")`; nếu phát hiện khung câu hỏi chống treo máy (`AntiRobot_Env` / `GuajiQuestion_Env`) thì dừng ngay `Stop("CAU_HOI_TREO_MAY")` và báo người chơi (không tự trả lời hay né).
    - **Tìm Ngô Giới (`FindNgoGioiByAutoSearch`, `FindNgoGioiPos`, `TalkToNgoGioi`):** ưu tiên Core `KL3D_FindNpc` (qua `ui.NpcFind` / `ui.ListNpcs` khi ở Tô Châu scene 1), dự phòng Tiên nhân chỉ lộ (`DataPool:GetAutoSearchSceneStartEnd/Item(1)`), log toạ độ tìm được 1 lần (`LogNgoGioiPosOnce`).
    - **Vòng `Q_NGO_GIOI` (`FindTrungHungMission`, `ReadMissionVars`, `ParsePoint`, `IsIntroOption`, `ClickTrungHungOption`, `StepQNgoGioi`):**
      1. Kiểm sổ Q tìm `id == 229020`.
      2. Không có Q: nếu `rounds >= SoVong` ⇒ chuyển sang `StepMoBanDo` (nếu `C.MoBanDo` bật và có bản đồ) rồi `Stop("DU_VONG")`; ngược lại kiểm tiền/túi, nói chuyện Ngô Giới, bấm dòng `script == 229020` (chặn `001058/10` và loại `11`), chờ ≤ 5 s thấy Q 229020 ⇒ `BTD_DA_NHAN`; không thấy dòng/quá 5 s log toàn bộ dòng, thử lại 2 lần rồi `Stop("KHONG_NHAN_DUOC")`.
      3. Đọc điểm từ `Variable(i, 2/3/4/5)` (log 6 biến `v0..v5` 1 lần mỗi Q), dự phòng `_INFOAIM` trong memo; không có ⇒ log memo + 6 biến và `Stop("KHONG_DOC_DUOC_DIEM")`.
      4. Đi tới `(scene, x, z)` bằng `GAutoAdapter.MoveTo` tới cách `<= min(r, 3)` ô rồi xuống ngựa.
      5. Dùng Trừng ác lệnh `40004000` (`FindBagItemByDefId` → `ActivateBagItem`), chụp danh sách quái trước khi dùng qua `KL3D_ListMobs`, chờ 2 s, chỉ chọn và đánh quái mới sinh gần nhất (`FindNewMob` + `Player:TalkToNpc` + `FightStep`) tối đa 120 s; quá 120 s dùng lệnh lại 1 lần, vẫn không xong ⇒ `Stop("KHONG_THAY_QUAI")`. Q xong (`k0 = 1`) ⇒ nhặt bọc 3 lần cách 1.5 s (`LootBoxStep` + `PickAll`).
      6. Về Ngô Giới bấm dòng `229020` ⇒ `QuestFrameMissionContinue(1)` ⇒ `QuestFrameMissionComplete(0)`, Q mất khỏi sổ ⇒ `rounds + 1` (`BTD_DA_TRA`), quay lại bước 1.
    - **Phần `MO_BAN_DO` (`HasKhoBauPortalDialog`, `StepMoBanDo`):** gọi Core `KL3D_BagItemRaw(slot)` và log `hex` + mô tả 1 lần để đối chiếu chốt offset (tạm giữ `ParseDesc` như cũ cho tới khi chốt offset); gặp hội thoại cổng phó bản kho báu (`229021`) thì đóng, log và bỏ qua sang bản đồ kế. Xuất `ModTangBaoDo._T` cho mock test.
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - **Giao diện (`BuildTabNhiemVu`):** giữ nguyên tên `_cboxBTD` (`"Tàng Bảo Đồ (demo)"`); mở rộng chiều cao nhóm cha `_cboxBTD.Parent` thêm 24 px (`y += 24`) và thêm `lblBTDVong`, `_numBTDSoVong` (1–50, mặc định 10), `lblBTDVongUnit`, `_cboxBTDMoBanDo` (`"Mở BTĐ nhặt được"`, mặc định bật) vào **CUỐI** `_cboxBTD.Parent.Controls` (quy tắc 5 `CLAUDE.md`); cập nhật tooltip.
    - **Cấu hình & đồng bộ (`AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict`, `BuildModuleConfigLua`, `SwitchProfile`):** thêm `BTDSoVong` (mặc định 10), `BTDMoBanDo` (mặc định `true`), đẩy `c.SoVong` và `c.MoBanDo` xuống `ModTangBaoDo.Config`, và gọi `ModTangBaoDo.Reset` khi đổi nhân vật.
  - **Sửa sau review (BTD03b — `lua/modules/mod_tang_bao_do.lua`: `FindBagItemByDefId`, `StepQNgoGioi`, `NewState`):** `FindBagItemByDefId` quét tối thiểu 150 ô (như `TradeBagMax()`) để thấy Trừng ác lệnh (`40004000`) trong ngăn Nhiệm vụ và log 1 lần số ô tìm thấy (giữ nguyên `IsBagFull` / `FindMapInBag` / `CountMaps`); khi chưa thấy lệnh thì thử lại tối đa 3 lần cách 1.5 s (`BTD_CHO_LENH`) rồi mới `Stop("KHONG_CO_LENH")`.
  - **Sửa sau chạy thật (BTD03c — `lua/modules/mod_tang_bao_do.lua`: `TalkToNgoGioi`, `IsNgoGioiDialog`, `StepQNgoGioi`, `NewState`):** đổi `BTD_DUNG_LENH` / `BTD_DUNG_LENH_LAI` thành `BTD_XAI_LENH` / `BTD_XAI_LENH_LAI` để không trùng tiền tố `BTD_DUNG` của `Stop()` làm GUI tự tắt; `TalkToNgoGioi` chỉ trả `"OPEN"` khi đang ở Tô Châu (`Q.InScene(1)`) và cách Ngô Giới `<= 6` ô (ngoài phạm vi đó không đóng khung dịch trạm, tiếp tục `MoveTo`); khung mở gần Ngô Giới nhưng không có script `1058` lẫn `229020` thì đóng và nói lại (`BTD_SAI_NPC`), tối đa 5 lần không tính vào `acceptMiss` / `returnRetry`.
- **Kiểm tra:** Đã kiểm chứng tồn tại thật 4 hàm Core (`KL3D_FindNpc`, `KL3D_ListMobs`, `KL3D_BagItemParam`, `KL3D_BagItemRaw`) trong `src/KL3DAuto.Core/dllmain.cpp`. Đã rà soát thủ công `lua/modules/mod_tang_bao_do.lua` và `lua/kl3d_ui_helpers.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi) và `src/KL3DAuto.Gui/MainForm.cs` (khai báo, kiểu dữ liệu, thứ tự `Controls`, không đụng `bin/`). Chưa chạy lệnh terminal, chưa build `KL3DAuto.Gui.exe`, chưa chạy mock test và chưa thử trong game thật theo phạm vi brief (để Claude chạy mục 4 Check test và Sandy chốt offset `hex` bản đồ 30000000).

### 45r. [QB-14] Q bang lọc dòng 600xxx đúng nhánh, chặn `600045–600049` và phân loại Q con theo script ID (`SUA_LOI/2026-12-15_SPEC_QB14_LOC_DONG_Q_BANG_THEO_SCRIPT_ID.md`, 15/12/2026)
- **Nguyên nhân:**
  1. Bảng `ModQBang.CHU` đã có `scriptIds` đúng theo từng nhánh nhưng chưa được dùng; riêng `QuocPhong` có thêm trường `ids` trùng nghĩa và cả 8 mục giữ trường dữ liệu `missionId` mà client không đọc được.
  2. `IsQuestLine` nhận mọi dòng script `600000–600999` có `opt == -1` hoặc loại `3/10` bất kể nhánh, nên ở NPC chung nhiều nhánh (Trịnh Vô Danh: Xây Dựng + Nghiên Cứu) vẫn có thể nhận nhầm nhánh khác; các script không phải Q bang (`600045–600049`: gián điệp, thu thập bang) chưa bị chặn tường minh trong `IsBlockedByQ1`.
  3. Phân loại Q con đang dựa chủ yếu vào chữ trong `memo` (dễ lệch mã VISCII/TCVN3) thay vì dùng trực tiếp script ID đọc từ sổ Q (`DataPool:GetPlayerMission_Display(i, 7)`).
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - **`ModQBang.CHU`:** đổi `missionId` của cả 8 chữ thành chú thích cuối dòng (`-- missionId = ...`), không còn là trường dữ liệu; gộp `ids` của `QuocPhong` vào `scriptIds` (đã đủ `600030–600034, 600044`) và xoá trường `ids`.
  - **`HasScriptId`, `MissionOf`:** bỏ đọc `chu.ids`; kiểm tra khớp `m.id` trong `chu.scriptIds` trước cho mọi chữ (khi `m.id > 0`), vẫn giữ đường dò theo `chu.keys`/`chu.ms` làm dự phòng.
  - **`QB_NON_QUEST`, `IsBlockedByQ1`:** thêm bảng chặn `QB_NON_QUEST = { [600045]=true, [600046]=true, [600047]=true, [600048]=true, [600049]=true }` (gắn thêm `ModQBang.QB_NON_QUEST`); `IsBlockedByQ1` trả `true` cho các script ID này.
  - **`IsQuestLine(o, chu)`:** với dòng `sc` trong `600000–600999`, nếu `chu` có `chu.scriptIds` không rỗng thì trả `false` ngay khi `sc` không nằm trong `chu.scriptIds`; không có `chu` (hoặc không có `scriptIds`) thì giữ luật cũ (`op == -1 or k == 3 or k == 10`).
  - **`QB_SUB`, `ReadMissions`, `H.CongTrinh`, `H.PhatTrien`, `H.KhuyechTruong`, `H.KyThuat`, `QuocPhong`, `InstanceFight`:** thêm bảng 32 mã `QB_SUB` (gắn thêm `ModQBang.QB_SUB`). Khi `ReadMissions` đọc sổ Q, gán `m.sub = QB_SUB[id]` và log 1 lần `"Q bang: Q con <id>=<loai>"` (lưu cờ `st.subLogged[id]`, không phụ thuộc `memo`). Dùng `m.sub` trước khi đoán theo chữ ở các nhánh rõ ràng (`DIET_TAC_PB`, `GIAO_VU_KHI`, `HO_TONG`, `GIAO_CAY`, `DIET_SAU`, `GIAO_SACH`, `CHI_DIEM`, `CUU_GIA_QUYEN`, `DUA_THU`, `TUAN_LA`, `DANH_TRA`), giữ nguyên đường cũ theo chữ làm dự phòng và không viết lại logic từng loại Q con. Xuất `ModQBang._T` (`IsBlockedByQ1`, `IsQuestLine`, `MissionOf`, `ReadMissions`) cho mock test.
  - **Sửa sau review (QB14b — `H.KhuyechTruong`):** nhánh `m.sub == "DUA_THU" and aim` luôn gọi `TalkR(chu, memo, aim, nowMs)` (bỏ xét `KT_TALK_SCENES` trong nhánh này) để giữ đúng hành vi đường cũ cho Q 600024 trên mọi map kể cả map môn phái (`scene 9..17...`).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa trong `lua/modules/mod_q_bang.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi; cân đủ `if`/`for`/`function`/`end`; không còn tham chiếu `.ids` hay trường `missionId`). Chưa chạy lệnh terminal, chưa chạy mock test và chưa biên dịch/chạy thử trong game thật theo phạm vi brief (để Claude chạy mục 3 Check test).

### 45s. [Q12-02] Q1/Q2/Q3 Tô Châu: chỉ tự nhận Q và tự trả Q, có bước kiểm tra trạng thái sổ Q (`SUA_LOI/2026-12-14_SPEC_Q12_02_CHI_NHAN_TRA_Q_TO_CHAU.md`, 14/12/2026)
- **Ghi chú:** Ghi bổ sung vào changelog chính ngày 15/12/2026 (code đã có từ 14/12/2026); các điểm như gán sẵn ID server `50100–50102`, chọn dòng ưu tiên `opt == 1` / chặn tường minh `opt == 2` và script `50106`, sửa hết lượt sai theo luật chỉ giữ 1 Q, thêm giới hạn số vòng/ngày (`SoVong`) và tooltip Q2 đã được mục **45p (Q12-03)** thay đổi sau đó.
- **Nguyên nhân:**
  1. Bản `mod_q12_to_chau.lua` cũ (demo 06/12) luôn tự bấm dòng vào phó bản, bật auto đánh (`FightStep`) và theo điểm Q, không phù hợp cho nhân vật đi theo chủ nhóm (key dẫn đội làm phó bản).
  2. Chưa có Q3 (Tiền Hoành Vũ 62,162, script 50102), chưa nhận cả hai tên NPC Q2 (`Hoa Kiếm Vũ` / `Hoa Kiếm Ảnh`), chưa chọn dòng theo script id `50100/50101/50102`, và chưa kiểm tra trạng thái sổ Q (`KHONG_CO` / `DANG_LAM` / `XONG` / `THAT_BAI`) trước khi trả/nhận.
  3. Giao diện mới chỉ có 2 ô `Q1 Tô Châu (demo)` / `Q2 Tô Châu (demo)`, chưa có `Q3` và 2 ô bật/tắt `Tự nhận Q` / `Tự trả Q`.
- **Sửa:**
  - `lua/modules/mod_q12_to_chau.lua`:
    - **Cấu hình & dữ liệu (`ModQ12.Config`, `ModQ12.NPC`, `ModQ12.IDS`, `ModQ12.ORDER`, `ModQ12.FORBID_KEYS`):** nâng `ModQ12.VER = "Q12-02 nhan/tra Q To Chau (14/12)"`; thêm `C.Q3 = false`, `C.Nhan = true`, `C.Tra = true`, `C.CheDo = "NHAN_TRA"` (mặc định); giữ `C.BanKinh` cho chế độ `DEMO`. Bổ sung NPC `Q3` (Tiền Hoành Vũ 62,162, script `50102`), gắn script `50100`/`50101`/`50102` và danh sách tên không dấu (`tien hoanh vu`/`tien hong vu`, `hoa kiem vu`/`hoa kiem anh`) + `qKeys`.
    - **Khớp tên không dấu & NPC (`GetAccentMap`, `StripAccent`, `FindNpcFor`, `TalkToNpcNhanTra`, `FormatOptionsDetail`, `LogNpcOptionsOnce`):** bỏ dấu VISCII qua bảng `KL3DUI.ToGame` + `KL3DUI.GL`; tìm NPC bằng `KL3DUI.ListNpcs()` theo tên không dấu hoặc đứng trong 3 ô quanh toạ độ, dự phòng `KL3DUI.NpcFind` (cả 2 tên Q2 và bán kính 3 ô); đặt `GAutoAdapter.Config.RideDist = 0` để chỉ đi bộ trong Tô Châu; lần đầu mở hội thoại mỗi NPC (`TIEN`/`HOA`) ghi log đầy đủ mọi dòng `i:kind/t/script/opt text`.
    - **Chặn dòng vào phó bản (`IsEnterOption`, `ClickReturnOption`, `ClickAcceptOption`):** không bao giờ bấm dòng có `t == 10` / `kind == "10"` hoặc chứa `"tiến vào"` / `"vào phó bản"` / `"vào"`.
    - **Vòng mới `StepNhanTra` (chạy mặc định khi `C.CheDo ~= "DEMO"`):**
      - **B0 (vị trí):** không ở Tô Châu (`not KLQuest.InScene(1)`) thì xoá thao tác dở, KHÔNG bật `SetAutoTrain`, trả `Q12_TRONG_PB_CHO` (khi đang trong phó bản / scene ngoài `KLMapGraph.Known` hoặc scene 79/80/81) hoặc `Q12_KHONG_O_TO_CHAU_CHO`.
      - **B1 (kiểm tra sổ Q — `FindMissionFor`, `MissionState`):** đọc `KLQuest.ReadMissions()` cho từng Q đang tích, tra theo `ModQ12.IDS[Q]` (nếu đã học) hoặc `qKeys`; phân loại `KHONG_CO` / `DANG_LAM` / `XONG` / `THAT_BAI` và chỉ ghi log khi trạng thái đổi. `DANG_LAM` không làm gì (`Q12_CHO_CHU_NHOM`); `THAT_BAI` ghi log, KHÔNG tự hủy, trả `Q12_<Q>_THAT_BAI_CHO_TAY`. Nhịp chờ 2 s (`SetIdleWait`).
      - **B2 (trả Q):** khi `XONG` và `C.Tra`: nói NPC → bấm dòng tên Q (dự phòng script / `KEYS1`, loại dòng vào) → `QuestFrameMissionContinue(1)` → `QuestFrameMissionComplete(0)` → đóng → xác nhận trong 5 s Q đã mất hoặc không còn `done` thì log `"đã trả Q<n>"` và ưu tiên sang B3 nhận ngay tại cùng NPC. Thất bại thử lại tối đa 2 lần rồi `Stop("Q12_TRA_KHONG_DUOC_<Q>")` kèm log các dòng hội thoại.
      - **B3 (nhận Q):** khi `KHONG_CO`, `C.Nhan` và chưa `hetLuot`: `Snapshot` → nói NPC → bấm dòng theo `script` (`50100`/`50101`/`50102`), không có thì theo `KEYS1` (hỗ trợ bấm tiếp menu con cùng script nếu có, loại hẳn loại 10 / `"vào"`) → `QuestFrameAcceptClicked()` → đóng → xác nhận trong 5 s có `NewMission` thì học `ModQ12.IDS[Q]` và log `"đã nhận Q<n> (id=...)"`. Không có Q mới thì ghi log các dòng / lời NPC, đặt `st.hetLuot[Q] = true`; mọi Q đang tích đều hết lượt thì `Stop("Q12_HET_LUOT")`.
    - **Giữ vòng cũ (`PickQDemo`, `StepDemo`, `ModQ12.Step`):** giữ nguyên toàn bộ vòng demo 06/12 dưới `C.CheDo == "DEMO"`, không xoá.
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - Khai báo thêm `_cboxQ3`, `_cboxQ12Nhan`, `_cboxQ12Tra` (dòng 134); trên hàng Q1/Q2 (dòng 996–1001) đổi nhãn thành `Q1`, `Q2` và thêm `Q3`, `Tự nhận Q` (mặc định BẬT), `Tự trả Q` (mặc định BẬT) vào **cuối** nhóm cha `_cboxQ1.Parent.Controls` (đúng quy tắc 5, mỗi nhân vật lưu riêng qua `_controlKeys`).
    - Cập nhật tooltip cho 5 ô (dòng 1034–1039).
    - Thêm `Q3`, `Q12Nhan` (mặc định `true`), `Q12Tra` (mặc định `true`) vào `AccountRuntimeConfig` (kèm `AnyModuleOn`), `ReadConfigFromUi` và `ReadConfigFromDict`.
    - `StopQuestBox` khi `Q12_DUNG` bỏ tích cả `_cboxQ1`, `_cboxQ2`, `_cboxQ3` và tắt `ModQ12.Config.Q1/Q2/Q3` (dòng 4053–4059).
    - `BuildModuleConfigLua` đẩy `ModQ12.Config.Q1`, `Q2`, `Q3`, `Nhan`, `Tra`, `CheDo = "NHAN_TRA"` xuống Lua, bỏ `BanKinh` khỏi chế độ này (dòng 4189).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ `mod_q12_to_chau.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi; cân khối `if/for/function/end`) và kiểm tra cú pháp C# `MainForm.cs`. Không chạy lệnh terminal / không build theo yêu cầu; chờ Claude bổ sung `ModQ12.Config.Q3` ở `lua/kl3d_auto_main.lua:82` (xem mục bên dưới) rồi chạy mock và kiểm tra trong game.
- **[Q12-02b]** Đã sửa `lua/kl3d_auto_main.lua` dòng 82: bổ sung `or ModQ12.Config.Q3` vào điều kiện gọi `ModQ12.Step(nowMs)`.
- **[Q12-02c]** Đã sửa `lua/modules/mod_q12_to_chau.lua`: (1) bỏ `"liên hoàn"` khỏi `qKeys` của Q1/Q2/Q3; (2) thêm `MissionMatchesKeys` và chặn trong `FindMissionFor` không gán Q nếu khớp từ khoá > 1 ô Q đang tích (log 1 lần `Q12: Q <tên> khớp nhiều ô, chờ học id`); (3) học `ModQ12.IDS[p.q] = p.misId` khi B2 trả Q thành công; (4) thêm biến `LOGGED_SO_Q` (reset mỗi lần nạp lua) để log 1 dòng `Q12 so Q: id:tên:XONG/-` trong lần đầu `StepNhanTra` chạy ở Tô Châu.

### 45t. [UI-01] Gọn tab Nhiệm vụ: ẩn Trừng Ác & Xây Dựng, khoá Q Tân Thủ, bỏ chữ `(demo)` ở Tàng Bảo Đồ & Q Bang hội (`SUA_LOI/2026-12-15_SPEC_UI01_GON_TAB_NHIEM_VU.md`, 15/12/2026)
- **Nguyên nhân:**
  1. Trừng Ác (Phó Kiếp Sinh Đại Lý) và Tàng Bảo Đồ (Ngô Giới Tô Châu) cùng là Q `229020` "Trừng hung đả đồ" trên server nên bị trùng ô trên tab Nhiệm vụ.
  2. Xây Dựng đã là 1 chữ trong cài đặt Q Bang hội, để thêm ô riêng gây trùng lặp.
  3. Nhiệm vụ Lv28-40 không có trên bản Kiếm Long này.
  4. Tàng Bảo Đồ (BTD-3) và Q Bang hội đã hoàn thiện luồng chính nhưng nhãn vẫn còn chữ `(demo)`.
- **Sửa (`src/KL3DAuto.Gui/MainForm.cs` — chỉ GUI, không sửa Lua; giữ nguyên toàn bộ control, field và thứ tự `Controls` theo quy tắc 5 `CLAUDE.md`):**
  - **Trừng Ác (`_cboxTrungAc`, `BuildTabNhiemVu`, `ApplyAccountToUi`, `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict`, `BuildModuleConfigLua`):** đặt `Visible = false`, `Checked = false`, bỏ tooltip; ép `TrungAc = false` ở mọi đường đọc (màn hình, hồ sơ, `ApplyAccountToUi`, loại khỏi `AnyModuleOn`) và ép `ModTrungAc.Config.Enabled = false` khi đẩy cấu hình xuống Lua.
  - **Tàng Bảo Đồ (`_cboxBTD`, `BuildTabNhiemVu`):** đổi nhãn `"Tàng Bảo Đồ (demo)"` thành `"Tàng Bảo Đồ"`, cập nhật tooltip mô tả đầy đủ BTD-3 (nhận Q Trừng hung đả đồ `229020` ở Ngô Giới Tô Châu, mỗi vòng 1000 tiền, tới điểm dùng Trừng ác lệnh, giết quái, nhặt Bảo tàng đồ, về trả Q; ô vòng; ô `"Mở BTĐ nhặt được"`).
  - **Xây Dựng (`_cboxXayDung`, `BuildTabNhiemVu`, `ApplyAccountToUi`, `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict`, `TickAccount`, `BuildQBangLua`, `StopQBang`):** đặt `Visible = false`, `Checked = false`, bỏ tooltip; ép `XayDung = false` ở mọi đường đọc và `AnyModuleOn`; bỏ gộp `cfg.XayDung` trong `TickAccount` (chết), `BuildQBangLua` (`c.Enabled` và `c.Chu.XayDung`), và bỏ `StopQuestBox(..., _cboxXayDung, ...)` trong `StopQBang` (muốn chạy Xây Dựng thì chọn chữ Xây Dựng trong cài đặt Q Bang hội).
  - **Q Tân Thủ (`_cboxTanThu`, `BuildTabNhiemVu`, `ApplyAccountToUi`, `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict`, `BuildModuleConfigLua`):** đổi nhãn `"Lv28-40 (demo)"` thành `"Q Tân Thủ"`, thêm vào bảng `locked` dùng `Off(...)` (màu vàng, không tích được) với tooltip `"Q Tân Thủ (Lv28-40): chưa có trên bản Kiếm Long này."` (bỏ tooltip cũ), ép `TanThu = false` ở mọi đường đọc, `AnyModuleOn`, `ApplyAccountToUi` và đẩy `ModChinhTuyen.Config.Enabled = false`.
  - **Q Bang hội (`BuildQBangUi`, chú thích khai báo):** đổi nhãn `"Q Bang hội (demo)"` thành `"Q Bang hội"` và bỏ chữ `demo` ở chú thích khai báo field.
  - **Bố cục (chỉ đổi `Location`, giữ nguyên thứ tự `Controls`):** hàng Trừng Ác / Q Tân Thủ / Tàng Bảo Đồ đặt `"Q Tân Thủ"` ở `x=24`, `"Tàng Bảo Đồ"` ở `x=158` (hàng `BTĐ: [vòng] Mở BTĐ nhặt được` bên dưới giữ `x=158` căn thẳng theo); hàng Luyện Kim / Xây Dựng / Tụ Bảo Bồn dời `"Tụ Bảo Bồn"` sang `x=140`.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ các đoạn sửa trong `src/KL3DAuto.Gui/MainForm.cs` (cú pháp C#, giữ nguyên control/field và thứ tự `Controls` để không lệch `.ini` cũ, ép `false` ở mọi đường đọc kể cả khi hồ sơ cũ đang lưu `=1`). Chưa chạy lệnh terminal, chưa build `KL3DAuto.Gui.exe`, chưa kiểm tra giao diện / hồ sơ cũ thực tế theo phạm vi brief.

### 45u. [QB-15] Q bang: Q Binh 600031 Tuần La, hộ tống 600009, khoá quái theo Q ngoài phó bản, sửa kẹt hộ tống Q Trường 600026 và Q mua đồ (`SUA_LOI/2026-12-15_SPEC_QB15_TN24_QBINH_HOTONG_KHOAQUAI_THUONGNHAN.md` + `SUA_LOI/2026-12-15_SPEC_QB15_TN24_BO_SUNG.md`, 15/12/2026)
- **Nguyên nhân:**
  1. **QB-15a (Q Binh 600031 Tuần La):** `BagFind` chỉ quét ngăn Đạo cụ nên không thấy Tuần La Lệnh (`def 40004413`) ở ngăn Nhiệm vụ; chuỗi dừng từ hàm con bị gắn tiền tố `QB_QuocPhong_` nên GUI không nhận ra `QB_DUNG_`; đọc toạ độ chỉ xem `Options()`; khi dùng lệnh trong 5 ô chưa bấm dòng `300024/1`, chưa nhận diện gián điệp tên ngẫu nhiên bằng `sid` mới và dừng oan `THIEU_TUAN_LA_LENH` sau khi server xoá lệnh.
  2. **QB-15b (Phát Triển 600009 Hộ tống):** `InstanceFight` coi như Q đánh quái nên chạy về điểm vào gây kẹt; khi Q xong chưa nói NPC đích và `LeaveInstance` dừng oan `KHONG_RA_DUOC_PHO_BAN` mà không kiểm tra scene đã đổi ra khỏi phó bản chưa.
  3. **QB-15c (Khoá quái theo Q ngoài map):** `Fight` bật `AutoHit` đánh con gần nhất không lọc tên quái mục tiêu, và `StepInner` gắn `aim.name` cho cả `INFOAIM` có tên NPC thật thay vì chỉ khi đích là `-1`.
  4. **QB-15d (Q Trường 600026):** `InstanceFight` đặt `P.detuTalkAt` ngay sau khi gọi `NpcTalk` mà không xác nhận hộp thoại mở và đã bấm dòng `600026/2`, dẫn tới đệ tử đứng yên còn nhân vật trả `PB_HOTONG_CHO` tới hết 15 phút; điểm tuần tra KT chỉ scale trong nhánh `NO_PATROL`.
  5. **QB-15e (Q bang mua đồ):** không đếm món sẵn trong toàn túi; lấy nhầm người nhận hoặc bỏ sót người bán không có chữ `"mua"` / không toạ độ; tính "đã mua" ngay khi gửi lệnh không kiểm túi tăng nên mua lặp; không phân biệt "không mở được shop" với "không ai bán" và không dừng báo rõ khi lật hết trang không thấy hàng.
- **Sửa (`lua/modules/mod_q_bang.lua` — không sửa tệp Lua khác, không làm mục F):**
  - **QB-15a / A+ (`ModQBang.TUAN_LA_DEF`, `_UseBagSlot`, `_FindItemAllBags`, `BagFind`, `_ReadQuestWindowText`, `_ParseTuanLaCoords`, `_ResetQpState`, `_SnapshotNpcSids`, `_FindNewSpyNear`, `QuocPhong`, `ModQBang.Step`, `StepInner`):**
    - Quét toàn túi `0..254` an toàn (ưu tiên Core `KL3D_BagItemParam(ô)` tìm def `40004413`, bỏ qua ô `EMPTY`, không gọi hàm UI vượt `BagMax()` khi Core không báo `OK|`).
    - Đọc chữ cửa sổ nhiệm vụ (`Options()` trước, dự phòng `GetMissionInfo_Text` / `Quest_Env`), log lần đầu và log 8 biến Q `v0..v7` để chẩn đoán.
    - Tới `<= 4` ô chụp `st.qpBeforeSids`, dùng lệnh không đóng hộp thoại trước khi bấm dòng `300024/1` (dự phòng loại 10 script `300024` / chữ `"gián tế"`/`"gián điệp"`/`"bắt lại"`); chưa hiện sau 5 s thì dùng lại tối đa 3 lần rồi `Stop("TUAN_LA_KHONG_BAM_DUOC_DONG_BAT")`.
    - Nhận diện gián điệp theo `sid` mới cách điểm `<= 6` ô, lưu `st.qpSpy`, không dừng "thiếu lệnh" khi đã có `st.qpUsedAt`, đánh khoá đúng `lockSid`; mất dấu 60 s ⇒ `Stop("TUAN_LA_MAT_GIAN_DIEP")`.
    - Trong `ModQBang.Step`: chuẩn hoá mã dừng — nếu chuỗi chứa `"QB_DUNG_"` không ở đầu thì cắt lấy từ `"QB_DUNG_"` trở đi.
  - **QB-15b / B+ (`BuildMobSkipSet`, `_ParseHoTongMemo`, `_ScalePatrolPts`, `_StepHoTong600009`, `InstanceFight`, `LeaveInstance`, `StepInner`):**
    - Nhận dạng Phát Triển 600009 / `HO_TONG` / memo bắt đầu `"Hộ tống"`, tách tên thú (`#R..#W`) và NPC đích (sau `"đến gần"`), đưa vào `P.htSkip` để không đánh nhầm.
    - Chưa thấy thú thì tuần tra 5 điểm đã scale theo kích thước map (không chạy về điểm vào). Thấy thú: tới `<= 3` ô bấm chọn mục tiêu (bấm lại nếu 8 s chưa rời chỗ cũ quá 2 ô), bám theo giữ `<= 5` ô, chỉ đánh khi có quái quanh thú `<= 10` ô; không tự rời phó bản khi Q chưa xong.
    - Q xong (`LeaveInstance(nowMs, m)`): nói NPC đích 1 lần, thấy `"Nhiệm vụ hoàn thành"` chờ chuyển cảnh tối đa 15 s; kiểm tra lại scene đã đổi / không còn trong phó bản ở đầu hàm và ngay trước mọi nhánh `Stop("KHONG_RA_DUOC_PHO_BAN ...")`.
  - **QB-15c / C+ (`ParseAim`, `_ReadSelfHp`, `_FightLockOuter`, `Fight`, `StepInner`):**
    - `ParseAim` đọc thêm trường thứ 4 (`aim.target`); `StepInner` chỉ gán `aim.name` khi `aim.target == "-1"`.
    - Trong `Fight` nhánh ngoài phó bản (`not aim.pb`, giữ nguyên nhánh `aim.pb` và không gọi `FightStep(targetName)`): khi có `aim.lockSid` hoặc `aim.name`, đánh quái khớp trong bán kính và giữ chuỗi trả về chứa `"DANH_TRAIN"`, mỗi `>= 600 ms` đối chiếu `KL3D_MainTargetNpc()` để bấm lại đúng con khớp nếu game chuyển mục tiêu sai; không có con khớp thì tắt AutoHit, đứng/đi trong bãi và trả `"DANH_TIM_QUAI_Q"` (nếu HP giảm trong 3 s gần nhất cho bật AutoHit đánh trả tối đa 5 s); sau 60 s không thấy con khớp tên thì log 1 lần, bỏ khoá 60 s rồi khoá lại.
  - **QB-15d / D+ (`_KtDiagAndStuck`, `InstanceFight`):**
    - Scale bộ 5 điểm tuần tra KT theo kích thước map cho mọi phó bản KT (hệ số `= 1` khi `64x64`).
    - Với `rescueQ` (600026; giữ nguyên cách nói của 600025): tách `P.detuAskAt` (đã gọi `NpcTalk`) và `P.detuTalkAt` (chỉ đặt sau khi bấm đúng dòng `600026/2` hoặc loại 10 script `600026`); hộp thoại không có dòng đó thì log, đóng, nói lại. Log kết quả `NpcTalk(okt, why)` mỗi lần nói.
    - Trước khi nói lại tắt AutoHit, đóng hộp cũ, tới `<= 3` ô; đệ tử chưa rời chỗ quá 2 ô sau 8 s hoặc đã chạy rồi đứng lại `> 20 s` không có quái quanh đó ⇒ xoá `P.detuTalkAt` nói lại; quá 10 lần ⇒ `Stop("KT_DE_TU_KHONG_CHAY")`.
    - Khi chưa hộ tống mà có quái trong 30 ô ⇒ đánh con gần nhất (không áp dụng khi đang hộ tống). Log chẩn đoán mỗi 10 s trong phó bản KT và dừng `Stop("KT_DUNG_YEN")` nếu 3 phút không đổi vị trí và không đánh (tính cả `PB_HOTONG_CHO`).
  - **QB-15e / E+ (`_CountBagItemExact`, `BuyBooth`, `ModQBang.KNOWN_SELLERS`, `_ParseBuyQty`, `_SliceBeforeGiaoCho`, `_ParseBuySeller`, `_CheckMoneyAndBagForBuy`, `_ReturnWithEnoughItems`, `BuyAtAim`, `Tim`, `H.*`, `StepInner`):**
    - Đếm món trong toàn túi theo tên trùng khớp hoàn toàn + cộng số chồng (`ItemNum`), đọc số lượng cần từ memo (`"Tìm 2 cái #Y..."` ⇒ 2, mặc định 1); đủ món mà Q chưa `XONG` ⇒ đi trả bằng đường trả Q của chữ đó (3 lần không được ⇒ `Stop("DU_MON_MA_KHONG_TRA_DUOC <món>")`, không mua thêm); giữ nguyên dạng `"Đáp đúng"` không tính số món, giữ `C.HuyNguyenLieu` và `C.TuMua`.
    - Tách người bán chỉ từ đoạn `"đến chỗ ... #R<tên>#W"`, bảng `KNOWN_SELLERS` (`Hà Sinh Tài` 95,152 map 0; `Chúc Tam Niệm` 237,168 map 1) hoặc `INFOAIM` có chữ `"mua"` (bỏ phần sau `"giao cho"`/`"giao trả cho"`, giữ nguyên nhánh đánh của Xây Dựng/Nghiên Cứu khi có `INFOAIM` không có `"mua"`). Người bán lạ không toạ độ ⇒ tìm `NpcAnywhere` ở map đang đứng, không thấy ⇒ `Stop("KHONG_BIET_CHO_NGUOI_BAN <tên>")`.
    - `BuyBooth` trả thêm số ô đọc được và mua đủ số lượng cần trong 1 lượt; chỉ xác nhận đã mua khi số lượng trong túi tăng (tối đa 3 lần/món); kiểm tra hết tiền/túi đầy (`QB_DUNG_HET_TIEN` / `QB_DUNG_TUI_DAY`); phân biệt không mở được shop / không đọc được hàng (thử 3 lượt ⇒ `QB_DUNG_KHONG_MO_DUOC_SHOP`) với đã đọc hàng `>= 1` trang mà không có món (`QB_DUNG_KHONG_AI_BAN <tên món>`).
  - **Sửa sau soát (QB-15b — `lua/modules/mod_q_bang.lua`):**
    1. `_ReturnWithEnoughItems`: sửa lỗi cú pháp Lua (biểu thức `ClickKindQ(...) or ...` đứng một mình) sang `if` lồng nhau.
    2. Q Binh 600031 (đứng sẵn `<= 5` ô khi đọc toạ độ): chụp `st.qpBeforeSids` ngay trước mỗi lần dùng lệnh (kể cả lần đọc toạ độ); kiểm dòng `300024/1` trước khi kiểm `not slot`, và chờ (`TUAN_LA_CHO_DONG_BAT`) nếu vừa dùng lệnh (`st.tllAt` trong 5 s) mà lệnh biến mất; `_FindNewSpyNear` trả `nil` khi `beforeSids` là `nil`.
    3. Q Binh 600031 (đọc toạ độ): chờ tối đa 2500 ms cho chữ hiện rồi mới đóng hộp thoại; đếm số lần dùng lệnh đọc toạ độ (`st.qpReadCount`, xoá cùng `st.tllAt` trong `_ResetQpState`), quá 10 lần không đọc được ⇒ `Stop("TUAN_LA_KHONG_DOC_DUOC_TOA_DO")`.
    4. Q Trường 600026 (`InstanceFight`): hộp thoại mở nhưng danh sách dòng rỗng thì chờ tối đa 2000 ms (`P.detuEmptyAt` ⇒ `PB_DETU_CHO_DONG`), chưa tính sai dòng; sau khi sai dòng đặt giãn cách nói lại tối thiểu 2000 ms (`P.detuRetryAfter`); khi đệ tử đã chạy (`P.detuMoved = true`) đặt lại `P.detuRetry = 0`.
    5. Mua đồ (`BuyAtAim`): cắt khoảng trắng hai đầu cho `want` và tên món trong shop, chỉ mua món trùng khớp hoàn toàn (`tn == want`), bỏ hai nhánh `string.find` gần đúng.
    6. Mua đồ (`BuyAtAim`, `Tim`): đưa kiểm tra vừa mua trong 4 s (`CHO_CAP_NHAT_Q`) lên trước nhánh `have >= needQty` để server kịp báo XONG.
    7. Khôi phục đường Hà Sinh Tài cũ (`ModQBang._HstSeller`, `H.*`): `H.ThuongNghiep` có `"95,152"` trong memo ⇒ `BuyAtAim` với Hà Sinh Tài; trước `return "KHONG_RO_DANG"` ở các chữ (và trước `UseTool` cuối của `H.NghienCuu`) nếu `low` có `"hà sinh tài"` ⇒ `BuyAtAim` với Hà Sinh Tài.
    8. Đổi Q (`StepInner`, chỗ `m.memo ~= st.lastMemo`): sửa `st.retaliateUntil = nil` thành `st.retaliateStart = nil`.
    9. `[QB-15c]` `_ReturnWithEnoughItems`: chuyển tăng `st.buyTurnInTries` và log `"đi trả Q lần n"` vào đầu bước 1 của `steps` (chỉ đếm khi đã mở hội thoại NPC, kể cả khi `SkipMainMenuIfNoQuest` trả `"STOP"`), giữ kiểm tra `>= 3` ⇒ `Stop` ở đầu hàm và tiết lưu log `"đã đủ ... món, về trả Q"` tối đa 1 lần mỗi 30 s (`st.buyReturnLogAt`).
    10. `[QB-15d]` `_ParseHoTongMemo`: sửa tách tên thú khi memo thật không có `#W` sau `#R` (vd `Hộ tống #RÁp Tử Mê Thất đến gần TiếtNguyệt Nhi .`): lấy đoạn sau `#R` tới `#W` hoặc tới `"đến gần"` (chỗ nào đến trước), bỏ mã màu `#%a` và khoảng trắng hai đầu; nếu không có `#R` thì lấy đoạn giữa `"hộ tống"` và `"đến gần"` theo vị trí trên `lowRaw`.
    11. `[QB-15d]` `InstanceFight`: bổ sung hệ số `2.5` (phó bản 128x128 như Mục trường, quy luật `320 / bề rộng map`) vào cả hai danh sách ứng viên theo thứ tự tăng dần: `{ 1, 1.66, 2.5, 5, 8 }` (khớp Core) và `{ 1.66, 2.5, 5, 8 }` (đoán theo kích thước map).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa (kể cả QB-15b) trong `lua/modules/mod_q_bang.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không biến `L[`, không dấu `\` trong chuỗi; mọi hàm `local` khai báo trước chỗ dùng; gắn hàm mới vào bảng `ModQBang` để giữ giới hạn upvalue/local; cân đủ khối `if`/`for`/`function`/`end`). Chưa chạy lệnh terminal, chưa kiểm tra `luac` 5.0.1, chưa chạy mock test và chưa chạy thử trong game thật theo phạm vi brief.
> Claude đã kiểm (15/12, LuaPlus của game + mô phỏng): cú pháp đạt; mô phỏng Q bang 31/31 (bản trước 6/31); bộ mock cũ 54/54. Chưa thử trong game thật.

### 45v. [TN-24] Thương nhân: bán hết hàng mới trả phiếu, chờ hàng chính mãi, không bán lỗ & chuyến cuối mua vừa đủ (`SUA_LOI/2026-12-15_SPEC_QB15_TN24_QBINH_HOTONG_KHOAQUAI_THUONGNHAN.md` mục F + `SUA_LOI/2026-12-15_SPEC_QB15_TN24_BO_SUNG.md` mục F+, 15/12/2026)
- **Nguyên nhân:**
  1. Bước 3 (trả phiếu) chạy trước bước 4 (bán) và không yêu cầu túi rỗng (`canSubmitFull` ở TN-23 trả ngay `"tra phieu day truoc ban"`), khiến hàng thương nhân sót trong túi bị server xoá khi nhận phiếu mới.
  2. Khi hết gạo (hết hàng chính), `PickBuy` chuyển sang tầng 2 (`HistSpread`) hoặc bước tiền lẻ mua món bất kỳ (rau) tới hết tiền thay vì đứng chờ hàng chính như iAuto.
  3. Đồ mua thêm (`st.extra`, vd rau) áp luật TN-23 "không chờ giá, bán kèm lỗ khi có món chính bán được", dẫn đến cả túi rau thì không bao giờ bán hoặc bán lỗ; Sandy 15/12 đổi sang luật như iAuto (chờ giá mãi, không bán lỗ).
  4. Chuyến cuối tại thành bạn vẫn vét cạn tiền ngân phiếu thay vì chỉ mua vừa đủ để đạt mức đầy phiếu.
- **Sửa (`lua/modules/mod_thuong_nhan.lua` — nâng `ModThuongNhan.TN_VER = "TN-24 cho hang chinh + ban het moi tra (15/12)"`, giữ nguyên toàn bộ hàm xuất ở `ModThuongNhan._T`):**
  - **`ModThuongNhan.ItemOrigin`, `ModThuongNhan.EstFriendReturn` (gắn bảng module để không tăng upvalue cho `Step`, xuất thêm trong `ModThuongNhan._T`):**
    - `ItemOrigin(def, home, friend)`: xác định nơi mua món hàng theo `st.origin[def]`, dự phòng `st.cityGoods[home]` / `st.cityGoods[friend]`.
    - `EstFriendReturn(cash, home, friend)`: tính `tiền còn lại + tổng (giá mua × số lượng × C.SellRatio)` của hàng đang cầm mua ở thành bạn (ưu tiên `BagItemParam`, dự phòng `st.prices`).
  - **`SellGoods`:** áp dụng chung 1 luật cho mọi món (chính lẫn mua thêm, kể cả rau) khi có `BagItemParam`: `sellP / buyP > C.SellRatio` (3.0) thì bán; `sellP > buyP` (có lãi chưa đạt) thì `waiting = true` và lưu `st.waitPriceItem`; `sellP <= buyP` (không lãi) thì giữ mang theo, không bán. Bỏ hoàn toàn luật bán kèm lỗ (`kem`) của TN-23.
  - **`ShopThresholds`:** tính thêm `giaChinhAllMin` là giá món chính rẻ nhất thuộc `BUY_PRICES_LV1`/`BUY_PRICES_LV2` trên toàn bộ mặt hàng trong shop (kể cả món đã hết hàng `amount == 0`); chỉ khi shop không có bất kỳ giá nào trong bảng (`giaChinhAllMin == nil`) mới giữ cách cũ và log `"TN-23 gia la ..."`.
  - **`PickBuy(items, here, other, cash, fullNeed)` & `BuyGoods(here, other, cash, fullNeed)`:**
    - Chuyến cuối ở thành bạn (`not isHome` và `fullNeed > 0`): nếu `EstFriendReturn(cash, other, here) >= fullNeed` (bao gồm cả khi tiền đã đủ `fullNeed` và túi rỗng) thì đặt `st.enoughForFull = true` và trả `nil` để về trả phiếu ngay.
    - Chờ hàng chính: dùng `mainMin = th.giaChinhAllMin` (dự phòng `th.giaChinhMin`); chỉ sang `st.leMode` (tiền lẻ) khi có tin ngưỡng `LE_MSG_KEYS` hoặc `cash < mainMin` (hoặc shop toàn giá lạ). Khi `not th.fallback` và đủ tiền mua món chính (`cash >= mainMin`) mà không có món chính nào mua được (`bestGold == nil`) thì đặt `st.waitMainReason` (`"het hang chinh"` hoặc `"khong co hang chinh"`) và trả `nil`, không chọn tầng 2 `HistSpread` và không sang tiền lẻ.
  - **`InferMode`:** khi `cash >= need`, kiểm tra hàng trong túi trước; nếu chỉ còn hàng mua ở thành mình (`fromHome > 0 and fromFriend == 0`) thì khôi phục chiều `"GO"` để đi bán trước rồi về trả, ngược lại khôi phục `"BACK"`.
  - **`ModThuongNhan.Step` & `ResetSellState`:**
    - Bước 3 & nhánh sau bán ở `scene == home`: cả `canSubmitFull` và `canSubmitFallback` chỉ cho trả phiếu khi `GoodsInBag()` rỗng (`table.getn(...) == 0`); vẫn giữ nguyên nhánh dừng `TN_KHONG_BAN_DUOC_DUNG` khi `sellStuck`.
    - Về thành mình phiếu đã đầy mà còn hàng: nếu còn hàng mua ở thành bạn (chưa đạt giá hoặc chưa lãi) thì đứng chờ tại thành mình (`TN_CHO_GIA`), không trả phiếu, không mua thêm, mỗi 60 s đóng shop mở lại và log mỗi 5 phút `"Thương nhân: còn <món> chưa đạt giá, chưa trả phiếu"`; nếu chỉ còn hàng mua ở thành mình thì không mua thêm, đổi sang `"GO"` đi lại thành bạn bán hết rồi về trả.
    - Khi `st.waitMainReason` có giá trị: đứng chờ tại NPC, trả `"TN_CHO_HANG_CHINH"`, không đổi chiều, log mỗi 5 phút `"Thương nhân: chờ hàng chính ..."`, mỗi 60 s xoá `st.maxAfford`, `st.shopTh`, `st.leMode`, `st.leStage`, `st.noGain = 0`, `st.pendingBuy`, `st.shopLogged[scene]` và đóng shop mở lại (không tính vào giới hạn 10 lần của `ReopenShop`).
    - Khi `st.enoughForFull`: log đủ ước tính đầy phiếu và chuyển sang Bước C đổi chiều `"BACK"`.
    - `ResetSellState` dọn thêm `st.waitPriceItem`, `st.waitMainReason`, `st.waitMainSince`, `st.enoughForFull`.
  - **Sửa sau soát (TN-24b — `ModThuongNhan.Step`):** ở thành bạn (`scene == friend`), sau bước bán, nếu đọc lại `NoteMoney` thấy phiếu đã đầy (`cNow >= fNow`) mà túi còn hàng có `ModThuongNhan.ItemOrigin(g.def, home, friend) == home` thì đứng chờ tại thành bạn (`TN_CHO_GIA`), không mua, không đổi chiều, không bán lỗ, log mỗi 5 phút `"Thương nhân: còn <món> chưa đạt giá, chưa về trả phiếu"` và mỗi 60 s đóng shop mở lại (tránh vòng lặp qua lại khi giá bán ≤ giá mua).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa trong `lua/modules/mod_thuong_nhan.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi; cân đủ `if`/`for`/`function`/`end`; không tăng upvalue trong `Step`; giữ nguyên các hàm xuất trong `ModThuongNhan._T`). Chưa chạy lệnh terminal, chưa chạy `luac` 5.0.1, chưa thêm/chạy mock test (không sửa tệp Lua ngoài `mod_thuong_nhan.lua` theo brief) và chưa chạy thử trong game thật.
> Claude đã kiểm (15/12, LuaPlus của game + mô phỏng): cú pháp đạt; mô phỏng Thương nhân 15/15 (bản trước 4/15). Chưa thử trong game thật.
- **Bổ sung TN-25 (`.ai/briefs/TN25_chon_mon_theo_muc_gia.md` + `.ai/briefs/TN25b_cho_gao_len_gia.md`, 15/12/2026 — chọn món theo mức giá cao nhất, lượt về chờ giá thấp, giá lạ coi là mức giữa, 30 s mở lại shop, không mua tiền lẻ):**
  - **Mức giá & giá lạ (`ModThuongNhan.PRICE_LEVELS`, `ModThuongNhan.PeakSeen`, `UpdatePeakSeen`, `PriceKnown`, `PricePeak`, `PriceIsLow` — gắn bảng `ModThuongNhan` để không tăng upvalue cho `Step`):**
    - Khai báo 5 bộ 3 mức giá đã biết (`4900/7140/9450`, `7350/10710/14175`, `9800/14280/18900`, `12250/17850/23625`, `14700/21420/28350`) và `ModThuongNhan.PeakSeen` (ngoài `State`, không lưu file), cập nhật mỗi lần đọc shop (`ShopItems` và `PickBuy`).
    - `PricePeak(def, price)`: thuộc 1 bộ đã biết ⇒ trả mức cao (`lv[3]`); giá lạ (không nằm trong `PRICE_LEVELS`) ⇒ coi là mức giữa: `max(PeakSeen[def], math.floor(price * 9450 / 7140 + 0.5))`.
    - `PriceIsLow(price)`: `true` khi `price` là mức thấp (`lv[1]`) của 1 bộ đã biết; giá lạ ⇒ `false`.
    - Giá lạ trong `PickBuy`: log `"TN-25 gia la <giá> tai <scene>"` 1 lần mỗi giá mỗi lượt mở shop (xoá `st.strangePriceLogged` khi đóng/mở lại shop và trong `ResetSellState`).
  - **Chọn món (`PickBuy`, `BuyGoods`, `ModThuongNhan.TN_VER = "TN-25b chon mon theo muc gia + cho gia thap + 30s (15/12)"` — áp dụng cho `C.BuyMode == 0`, giữ nguyên `BuyMode == 1`, luật bán, TN-24b, `sellStuck`, lưu trạng thái và toàn bộ tên xuất trong `ModThuongNhan._T`):**
    - Bỏ hẳn `C.BackLowAction` và nhánh `"KE"`: món đích luôn là món có `PricePeak` cao nhất trên toàn bộ món trong shop (kể cả món hết hàng `amount == 0`); bằng nhau lấy giá hiện tại cao hơn (bằng cả hai ưu tiên món còn hàng). Log 1 lần mỗi lượt mở shop hoặc khi món đích đổi: `"TN-25 mon dich <tên> gia <p> (muc cao <peak>) tai <scene>"`.
    - Thứ tự xét trong `PickBuy`:
      1. Tiền đã đầy phiếu (`cash >= fullNeed`) và túi rỗng (`GoodsInBag()` rỗng) ⇒ đặt `st.enoughForFull = true`, trả `nil` để về trả phiếu (bỏ dừng mua sớm theo `EstFriendReturn`).
      2. `cash < giá món đích` (hoặc `cash == nil` và `st.maxAfford < giá`, hoặc tin hệ thống túi đầy / đạt ngưỡng / hạn mức) ⇒ trả `nil`, không chờ, giữ tiền đổi chiều đi luôn (không mua tiền lẻ).
      3. Lượt về (mua ở thành bạn, `not isHome`) và món đích đang ở mức thấp (`PriceIsLow(tPrice)`) ⇒ đứng chờ tại NPC tới khi giá lên mức giữa/cao (không mua món kế tiếp, không đi tay không): đặt `st.waitMainReason = "gia thap"`, `st.waitMainItem = target.name`, trả `nil`. Lượt đi (thành mình): không xét mức thấp, mua món đích ở mọi mức.
      4. Hết hàng (`amount <= 0`, hoặc `maxAfford < giá` / `"ngân phiếu không đủ"` khi `cash >= giá`) ⇒ đặt `st.waitMainReason = "het hang chinh"`, trả `nil` (chờ).
    - Bỏ mã tiền lẻ không còn dùng (`st.leMode`, `st.leStage`, `st.shopTh`, `LE_FALLBACK`, `HistSpread`); đặt `target.isExtra = false`; xuất thêm `PricePeak`, `PriceIsLow`, `PRICE_LEVELS`, `REOPEN_MS` trong `ModThuongNhan._T`.
  - **Chờ (`ModThuongNhan.REOPEN_MS = 30000`, `ModThuongNhan.Step`):**
    - Đổi toàn bộ 4 chỗ đóng/mở lại shop mỗi `60000 ms` (chờ giá bán, chờ giá tại thành mình/thành bạn khi phiếu đầy, chờ hàng chính / chờ giá thấp) sang `ModThuongNhan.REOPEN_MS` (`30000 ms`).
    - Khi `st.waitMainReason == "gia thap"`, log mỗi 5 phút (`300000 ms`): `"Thương nhân: chờ <tên món> lên giá (đang mức thấp)"`; các lý do khác giữ log chờ hàng chính.
  - **Kiểm tra (TN-25b):** Đã rà soát thủ công toàn bộ đoạn sửa trong `lua/modules/mod_thuong_nhan.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi; cân đủ `if`/`for`/`function`/`end`; không thêm upvalue cho `Step`; giữ nguyên các tên xuất trong `ModThuongNhan._T`). Chưa chạy lệnh terminal, chưa chạy `luac` 5.0.1, chưa chạy mock test và chưa thử trong game thật theo phạm vi brief.

> Claude đã kiểm TN-25 (15/12, LuaPlus của game + mô phỏng): cú pháp đạt; mô phỏng Thương nhân 25/25; Q bang 31/31; mock cũ 54/54. Thương nhân chưa thử trong game thật.

> Claude đã kiểm QB-15d (15/12): cú pháp đạt; mô phỏng Q bang 34/34 với câu Q thật (bản trước 31/34). Hộ tống thú chưa chạy xong lần nào trong game thật.

### 45w. [QB-16] Q bang hội tự đóng: sửa Q "Thông báo", tích lại xoá hết lượt cũ, chỉ hết lượt khi game nói rõ, quét quái sót phó bản & kẹt 15 phút chuyển chữ (`SUA_LOI/2026-12-15_SPEC_QB16_Q_BANG_TU_DONG.md`, 15/12/2026)
- **Nguyên nhân (log 12/12–15/12: 19 lần tự đóng, chỉ 3 lần đúng):**
  1. Q Thương Nghiệp `600020` (`THU_NO`) dạng `"Thông báo cho #WLạc Dương #RHà Sinh Tài#W #{_INFOAIM95,152,0,Hà Sinh Tài} ..."` có `"95,152"` nên bị `H.ThuongNghiep` đưa vào `BuyAtAim`, trả `MUA_AIM_KHONG_DOC_DUOC_TEN_MON` suốt 15 phút.
  2. Sau khi dừng, người chơi tích lại ô Q bang nhưng `st.out`/`outLyDo`/`tries` cũ còn giữ nguyên trong Lua nên dừng lại ngay.
  3. `CountMiss` đánh dấu `st.out[chu.id] = true` sau 2 lần nhận hụt dù game chưa báo đủ lượt; thời gian chờ sau huỷ Q mặc định 5 phút (`300000 ms`) ngắn hơn mốc 15 phút kế tiếp của server (`ecity_mission.lua` `GetQuarterTime()`).
  4. Trong phó bản đánh quái (Khoáng trường, Chợ phiên), khi hết quái quanh điểm tuần tra mà còn quái sót xa điểm, nhân vật chỉ đổi qua lại điểm cũ (`khong_quai=60s`) tới khi kẹt 15 phút.
  5. Một Q kẹt quá 15 phút lập tức gọi `Stop("QUA_15_PHUT_CUNG_1_Q...")` làm tắt cả Q bang thay vì bỏ qua chữ đó để làm chữ khác.
- **Sửa (`lua/modules/mod_q_bang.lua` — chỉ Lua, không sửa C#/C++; mọi hàm mới gắn vào `ModQBang._*` để không tăng local/upvalue; giữ nguyên mọi `Stop(...)` của Q mua đồ, Tuần La và đệ tử Khuếch Trương):**
  1. **Q "Thông báo cho <NPC>" là Q nói chuyện (`ModQBang._IsTalkPrefixMemo`, `ModQBang._HasBuyItemName`, `ModQBang._BuyHstOrTalk`, `_ParseBuySeller`, `H.*`):**
     - `H.ThuongNghiep`: đưa nhánh `"thông báo"` và `m.sub == "THU_NO"` (có `aim`) lên đầu hàm, trước mọi nhánh mua; gọi `TalkR(chu, memo, aim, nowMs, { 10 }, false, true)` và bỏ đứng yên `CO_SO_SACH` ở nhánh này.
     - Nhánh `"95,152"` ở `H.ThuongNghiep` và mọi nhánh `HasAny(low, { "hà sinh tài" })` ở cả 7 hàm `H.*` gọi `ModQBang._BuyHstOrTalk`: chỉ mua khi không bắt đầu bằng tiền tố nói chuyện và memo có tên món `#Y...#`; không có tên món mà có `aim` thì `TalkR(chu, memo, aim, nowMs)`.
     - `_ParseBuySeller` trả `nil` ngay nếu memo bắt đầu bằng `"thông báo"`, `"báo cho"`, `"đưa thư"`, `"lấy thư"`.
  2. **Tích lại ô Q bang thì xoá "hết lượt" cũ (`Stop`, `StepInner`):**
     - `Stop(why)` ghi `st.stoppedAt = st.stepAt` và `st.stoppedWhy = why`.
     - Đầu `StepInner` khi `C.Enabled` và có `st.stoppedWhy`: nếu `st.stoppedAt ~= nil`, `nowMs >= st.stoppedAt` và `nowMs - st.stoppedAt <= 1000` thì trả lại `"QB_DUNG_" .. st.stoppedWhy`; ngược lại (kể cả `stoppedAt == nil` hoặc `nowMs` lùi khi mở lại Auto) xoá `out`, `outLyDo`, `tries`, `rest`, `stuck`, `stoppedAt`, `stoppedWhy` (giữ `huyAt`, `cityScene`, `citySpawn`) và log `"Q bang: tích lại - xoá hết lượt cũ"`.
  3. **Chỉ coi là hết lượt khi game nói rõ (`ModQBang.REST_MS`, `ModQBang._DangNghi`, `ModQBang._CheckDialogOutOfTurns`, `CountMiss`, `DangChoHuy`, `CheckChoHuyOrMiss`, `Cycle`, `QuocPhong`, `ModQBang.Step`, `StepInner`, `Scan`):**
     - Sau khi bấm dòng Q ở cả `Cycle` và `QuocPhong`, gọi `ModQBang._CheckDialogOutOfTurns(chu)`: dòng hội thoại có `"nhiệm vụ hôm nay"` VÀ `"đã hoàn thành"` VÀ `"lần"` thì đặt `st.out[chu.id] = true`, `st.outLyDo[chu.id] = "DU_LUOT_HOM_NAY"`, log nguyên câu, đóng hội thoại, trả `"STOP"`. Giữ nguyên luật `"không có xây dựng"` của Xây Dựng.
     - `CountMiss(chu, nowMs)` không đặt `st.out`; hụt quá 2 lần đặt `st.rest[chu.id] = nowMs`, đặt `tries` về `0`, log `"nhận hụt 2 lần, game chưa báo đủ lượt - nghỉ 5 phút rồi thử lại."`, trả `"NGHI_NHAN_HUT"`. Hết 5 phút `ModQBang._DangNghi` tự xoá `rest`.
     - Đổi mặc định và mọi dự phòng `ChoSauHuyMs` từ `300000` → `960000` và `ChoSauHuyThuLaiMs` từ `30000` → `60000`. Khi mọi chữ còn lại đều đang chờ huỷ hoặc nghỉ thì về/đứng chờ trong thành bang, trả `"QB_CHO_NHAN_LAI_<giây>s"`, không dừng Q bang, log tối đa 5 phút một lần (tắt log 3 s cho `QB_CHO_NHAN_LAI_` trong `ModQBang.Step`).
  4. **Phó bản đánh quái: tìm quái sót (`ModQBang._StartPbSweep`, `ModQBang._FindSweepMob`, `ModQBang._StepPbSweep`, `InstanceFight`):**
     - Áp dụng trong `InstanceFight`, nhánh `"2 bên"` và nhánh không có điểm, mọi chữ trừ `isKT` và hộ tống `600009`; giữ nguyên cách đánh hiện tại khi còn quái.
     - Liên tục 20 s không còn quái quanh điểm và quanh nhân vật (`P.noMobSince`) thì bật `P.sweep`.
     - Ưu tiên quái sống bất kỳ đâu trong `GetMobList()` (lọc giống `PbMobsNear`) gần nhất → đánh bằng `Fight` bán kính 15 (giữ trạng thái `DANH...`); một con quá 25 s không tới được hoặc không mất máu thì bỏ qua con đó 60 s (`S.skipSid`).
     - Không thấy quái thì đi lưới điểm cách nhau 12 ô từ `8` tới `mapW-8` / `mapH-8` (thiếu thì `64`), luôn chọn điểm chưa đi gần nhất, trả `"PB_QUET_DI"`, cách `<= 5` ô coi như tới; kẹt (`stuckCount >= 3`) hoặc quá 15 s thì bỏ điểm và `ResetStuck`. Gặp quái trên đường đánh trước rồi đi tiếp. Hết lưới tắt `P.sweep` về tuần tra cũ (20 s nữa không có quái lại quét tiếp). Log lúc bắt đầu quét, thấy quái sót (tên, toạ độ), bỏ qua quái 60 s và quét xong.
  5. **Một Q kẹt quá 15 phút thì chuyển chữ (`StepInner`, `ResetTam`, `Scan`):**
     - Thay `Stop("QUA_15_PHUT_CUNG_1_Q...")`: log `"Q bang: kẹt quá 15 phút ở <chữ> (id=..., trạng thái cuối=...) - chuyển chữ khác, memo: ..."`, đặt `st.stuck[chu.id] = m.memo`, dọn hàng đợi và trạng thái Q, không huỷ Q và không dừng.
     - Nếu đang trong phó bản khi kẹt: đặt `st.leaveStuck = true`, các vòng sau gọi `LeaveInstance` tới khi ra ngoài mới xoá cờ và chuyển chữ (không chạy `InstanceFight` bằng chữ khác).
     - Chọn chữ bỏ qua chữ `stuck`; tự xoá `stuck` khi Q đổi memo, đã XONG, đã hỏng hoặc không còn trong sổ.
     - Chỉ dừng cả Q bang khi mọi chữ đã chọn đều `out` hoặc `stuck` (và không còn chữ chờ/nghỉ): có chữ `stuck` thì log từng chữ + lý do rồi `Stop("TAT_CA_CHU_KET_HOAC_HET_LUOT")`; toàn bộ `out` thì giữ `HET_LUOT` / lý do chung như cũ.
     - `ResetTam` giữ thêm `rest` và `stuck`.
- **Vòng 2 (sau khi soát):**
  1. Đổi bản khi game đang mở: giá trị chờ cũ 300000/30000 còn trong game được nâng lên 960000/60000; cờ hết lượt cũ xoá một lần (`Config.QbStateVer = 16`).
  2. Quái quanh nhân vật không mất máu và không đổi số lượng 40 s thì bật quét, bỏ qua các con đó (`P.hpStallSince`, `_PbMobStatsNear`).
  3. Danh sách bỏ qua khi quét giữ suốt lần vào phó bản (`P.sweepSkip`), chỉ gỡ khi máu con đó giảm (`_IsSweepSkipped`); dùng chung cho `PbMobsNear`, `FindNearestMob`, đổi mục tiêu.
  4. Kẹt 15 phút trong phó bản mà không có NPC ra: đánh tiếp thêm 15 phút, không dừng Q bang (`LeaveInstance(..., noStop)`).
  5. `H.XayDung`: memo "thông báo / báo cho / đưa thư / lấy thư" có toạ độ thì đi nói chuyện.
- **Kiểm tra:** cú pháp Lua 5.0.1 sạch; mô phỏng QB-16 69/69, hộ tống 34/34, mock và mock3 không có FAIL. Chưa chạy trong game.

### 45x. [BTD-4] Tàng Bảo Đồ chống tự ngắt (`SUA_LOI/2026-12-15_SPEC_BTD04_TU_NGAT.md`, 15/12/2026)
- **Nguyên nhân:**
  1. Khi đang chuyển cảnh vào Tô Châu (`scene == 1`), `Player:GetData("MONEY")` / `"MONEY_JZ"` đọc tạm về `0` khiến `StepQNgoGioi` dừng ngay `Stop("HET_TIEN")`; kiểm túi đầy `DAY_TUI` cũng chạy trước khi tới cạnh Ngô Giới.
  2. Sau khi dùng Trừng ác lệnh `40004000`, `OnUseItem` xoá lệnh ngay và gọi quái sống 20 phút, nhưng bản cũ chỉ tìm quái mới trong `C.BanKinh` (15 ô), đứng yên chờ 120 s rồi đòi dùng lệnh thứ 2 và dừng `KHONG_THAY_QUAI` hoặc `KHONG_CO_LENH`; không xử lý trường hợp lệnh còn sót trong túi > 5 s, không tuần tra khi chưa thấy quái, không đi lại điểm khi hồi sinh ở map khác, và đánh với tâm điểm cũ khi quái khoá ở xa hơn bán kính.
  3. Khi quá hạn chưa xong hoặc Q thất bại (`m.fail`), Auto dừng hẳn (`KHONG_THAY_QUAI` / `Q_THAT_BAI`) thay vì huỷ Q `229020` và chờ mốc 15 phút kế tiếp để nhận lại.
- **Sửa (`lua/modules/mod_tang_bao_do.lua` — nâng `ModTangBaoDo.VER = "BTD-4 Q Ngo Gioi + chong tu ngat (15/12)"`, thêm `ModTangBaoDo.TIM_QUAI_MS = 1200000`, các hàm mới gắn vào `ModTangBaoDo._*`, giữ nguyên `ModTangBaoDo._T` và dừng khi gặp câu hỏi chống treo máy):**
  1. **Kiểm tiền & túi đầy đúng chỗ (`ModTangBaoDo._NearNgoGioiStable`, `StepQNgoGioi`):**
     - Theo dõi `st.lastScene` / `st.sceneSince`; chỉ kiểm tiền và `IsBagFull` khi ở Tô Châu (`Q.InScene(1)`), cách Ngô Giới `<= 6` ô và scene không đổi ít nhất `3 s` (chưa tới thì đi tiếp, không kiểm).
     - Khi tiền `< 1000`: đặt `st.poorSince`, log giá trị đọc được (`MONEY`, `MONEY_JZ`, tổng) 1 lần lúc bắt đầu đếm (đồng hồ lùi thì đếm lại), trả `BTD_KIEM_TIEN` và không nói NPC; thiếu liên tục đủ `10 s` mới log `MONEY`/`MONEY_JZ` rồi `Stop("HET_TIEN")`. Đọc `>= 1000` hoặc `nil` thì xoá `poorSince` và làm tiếp.
  2. **Tìm & đánh quái sau khi dùng Trừng ác lệnh (`FindNewMob`, `ModTangBaoDo._PatrolAround`, `ModTangBaoDo._LogSearchDiag`, `StepQNgoGioi`):**
     - Bỏ nhánh 120 s dùng lại lệnh lần 2 và bỏ `Stop("KHONG_THAY_QUAI")`; đặt giới hạn tìm quái `ModTangBaoDo.TIM_QUAI_MS = 1200000` (20 phút) từ `st.cmdUsedAt`.
     - Nếu sau dùng >= `5 s` (`st.cmdLastUseAt`) mà chưa thấy quái mới và lệnh vẫn còn trong túi (`FindBagItemByDefId(40004000)`): đi lại đúng điểm Q và dùng lại (cách nhau ít nhất `5 s`).
     - `FindNewMob` ưu tiên con đã khoá (`st.spawnedSid`) còn sống ở bất kỳ đâu trong danh sách; không còn thì bỏ khoá và tìm quái mới (không có trong `mobsBefore`) trong `40` ô quanh điểm dùng lệnh; quá `30 s` từ lần dùng gần nhất vẫn chưa thấy thì bỏ lọc `mobsBefore` để đánh quanh điểm trong `C.BanKinh`. Quái khoá ở xa hơn `C.BanKinh` thì gọi `FightStep` với tâm là vị trí con đó.
     - Không thấy con nào thì gọi `ModTangBaoDo._PatrolAround`: đi quanh 4 điểm cách tâm `10` ô và tâm (mỗi điểm tối đa `15 s`, không đứng yên). Đang ở map khác (chết rồi hồi sinh) thì đi lại điểm Q, không tính lỗi.
     - Mỗi `30 s` (`ModTangBaoDo._LogSearchDiag`) log 1 dòng: số quái trong `40` ô quanh điểm và tối đa 8 con `tên(sid,x,y,hp,mới/cũ)`, vị trí nhân vật, số giây đã tìm.
     - Không thấy lệnh trong túi sau 3 lần thử mà Q vẫn dở: đặt `cmdUsedAt = nowMs`, `mobsBefore = nil`, vào chế độ tìm quái (`BTD_TIM_QUAI`), bỏ `Stop("KHONG_CO_LENH")`.
  3. **Huỷ Q khi quá 20 phút hoặc `m.fail` & chờ nhận lại (`ModTangBaoDo._ClearQuestRun`, `ModTangBaoDo._StepAbandon`, `ModTangBaoDo._MoveWaitNgoGioi`, `StepQNgoGioi`):**
     - Quá `1200000 ms` chưa xong Q hoặc `m.fail`: gọi `ui.MissionAbandon(ModTangBaoDo.SCRIPT_TRUNG_HUNG)`, log lý do, thử lại mỗi `5 s`, trả `BTD_HUY_Q`; quá `60 s` vẫn còn Q thì `Stop("KHONG_HUY_DUOC_Q")`.
     - Khi Q `229020` rời sổ: giữ nguyên `st.rounds`, dọn biến lượt Q và đặt `st.huyAt = nowMs`. Trong `960000 ms` sau đó, nhận hụt không tăng `acceptMiss` và không dừng: đi về đứng chờ cạnh Ngô Giới, trả `BTD_CHO_NHAN_LAI_<giây>s`, thử nói NPC lại mỗi `60 s`; nhận được thì xoá `huyAt`, hết `960 s` thì về luật 3 lần cũ.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa trong `lua/modules/mod_tang_bao_do.lua` theo chuẩn Lua 5.0.1 (không `#`, không `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không dấu `\` trong chuỗi; mọi hàm mới gắn vào `ModTangBaoDo._*`; không trạng thái nào ngoài `Stop` bắt đầu bằng `BTD_DUNG`; giữ nguyên cấu trúc khối `if`/`for`/`function`/`end`). Chưa chạy lệnh terminal và chưa chạy mô phỏng theo yêu cầu chỉ đọc/sửa file.
- **Bổ sung vòng 2 (16/12):** Trong `StepQNgoGioi` (`lua/modules/mod_tang_bao_do.lua`, nhánh chưa có Q ở khối kiểm tiền), khi đang ở Tô Châu (`Q.InScene(1)`) và cách Ngô Giới `<= 6` ô nhưng scene chưa ổn định đủ `3 s` thì đóng hội thoại nếu đang mở và trả `BTD_CHO_ON_DINH` (không nói NPC trước khi kiểm tiền/túi); đã rà soát thủ công theo chuẩn Lua 5.0.1, chưa chạy lệnh terminal hay mô phỏng lại.
- **Claude kiểm tra (16/12):** mô phỏng Tàng Bảo Đồ 18/18 ca, Q bang QB-16 69/69, hộ tống 34/34, cú pháp Lua 5.0.1 sạch. Bộ thử cũ `mock.lua` còn 2 kỳ vọng theo luật cũ (dừng ngay khi tiền < 1000; dừng khi không thấy lệnh) đã đổi theo BTD-4. Chưa chạy thật trong game. Bản 1 tệp: `LinhNXAuto_2026-12-15c.exe`.

### 45y. [QB-17] Q bang nguyên liệu (hái, đào, trồng, nấu) và Q câu thơ (`SUA_LOI/2026-12-16_SPEC_QB17_Q_NGUYEN_LIEU.md`, 16/12/2026)
- **Nguyên nhân:**
  1. Các Q nguyên liệu dạng `"Tìm #Y<món>#W(#GCó thể dùng kỹ năng hái thuốc / nấu ăn ...#W.)"` không được đọc phần ghi chú kỹ năng trong ngoặc nên `Tim` chạy vào Tiền Trang gặp Tôn Tiến Bảo, không ai bán rồi gọi `Stop("KHONG_AI_BAN")` làm GUI bỏ tích Q bang.
  2. Q câu thơ `600013` (`DOI_THO`, "đáp đúng") cũng bị đưa vào `Tim` đi mua thay vì nói NPC giao Q chọn đáp án.
- **Sửa (`lua/modules/mod_ky_nang_song.lua`, `lua/modules/mod_q_bang.lua`, `src/KL3DAuto.Gui/MainForm.cs`):**
  1. **Đọc kỹ năng & thứ tự mới trong `Tim` (`ModQBang._ParseSkillNote`, `Tim`):**
     - `ModQBang._ParseSkillNote(low)` trả `"HAI"` / `"DAO"` / `"TRONG"` / `"NAU"` / `"KHAC"` khi memo có `"dùng kỹ năng"`, `nil` nếu không có. Nhánh `_ParseBuySeller` giữ nguyên ở trước.
     - Thứ tự mới trong `Tim`: (1) `CHO_CAP_NHAT_Q`; (2) đọc món & số lượng, kiểm túi trước — đủ thì `_ReturnWithEnoughItems` kể cả khi đang tích ô Hủy; (3) `C.HuyNguyenLieu` thì huỷ Q; (4) có kỹ năng thì không bao giờ vào Tiền Trang — nếu `C.TuHai` bật, loại `HAI`/`DAO` và món có trong `ModQBang.BAI_HAI` thì gọi `_StepHai`, ngược lại đánh dấu thiếu món (`_MarkThieu`); (5) không có kỹ năng thì mua ở Tôn Tiến Bảo như cũ.
  2. **Thiếu món không dừng Q bang (`ModQBang._MarkThieu`, `ModQBang._DangThieu`, `BuyAtAim`, `Tim`, `StepInner`, `Scan`, `Reset`, `ResetTam`):**
     - `ModQBang._MarkThieu` lưu `st.thieu[chu.id]`, dọn hàng đợi/biến tạm như nhánh kẹt 15 phút, log 1 dòng tên chữ, món (qua `raw`), số có/cần và chỗ lấy (map/kỹ năng/cấp với HAI/DAO; nấu ăn; trồng trọt; Tôn Tiến Bảo không bán).
     - `ModQBang._DangThieu` bỏ qua chữ thiếu món trong vòng chọn chữ và tự xoá khi Q không còn/XONG/hỏng/đổi memo, túi đủ món (đếm tối đa 5 s/lần, log quay lại trả Q), bật `C.HuyNguyenLieu`, đồng hồ lùi, quá `retryMs` khi `C.TuHai` bật, hoặc vừa bật `C.TuHai` với loại HAI/DAO.
     - Không còn chữ nào làm được mà còn chữ thiếu món: không `Stop`, tắt tự đánh, về đứng trong thành bang, trả `QB_CHO_MON_<id>`, log danh sách 5 phút/lần; chữ đang chờ/nghỉ vẫn được thử lại đúng hạn.
     - Chuyển `KHONG_AI_BAN` ở cả `Tim` và `BuyAtAim` sang `_MarkThieu` (`st.buyThieu`); giữ nguyên `Stop` cho `HET_TIEN`, `TUI_DAY`, `MUA_KHONG_TANG_TUI`, `KHONG_MO_DUOC_SHOP`, `TIM_MUA_THUONG_HOI_LAM_TAY`. Xoá `st.thieu` khi nạp lại module, `Reset`, và tích lại sau dừng.
  3. **Tự hái / đào nguyên liệu (`mod_ky_nang_song.lua`: `StepKhoangDuoc`, `StepQuest`, `StopQuest`, `HasSkill`; `mod_q_bang.lua`: `ModQBang.BAI_HAI`, `ModQBang.BAI_HAI_MAPS`, `ModQBang._FindBaiHai`, `ModQBang._StopHai`, `ModQBang._StepHai`):**
     - `StepKhoangDuoc(nowMs, job)` hỗ trợ `job = { map, abil, type, pts }` (chỉ dùng `job.pts`, không trộn điểm tự học, `DungIm = false`, lập lại tuần tra khi đổi job, lọc bọc `(n.abil == job.abil or n.abil < 0) and n.type == job.type`), giữ chống kẹt thu thập, tự vệ, túi đầy, tinh lực, xuống ngựa, claim nhiều acc. Thêm `ModKyNangSong.StepQuest`, `StopQuest`, `HasSkill`.
     - Chép đủ 22 món (17 dược, 5 khoáng) và toàn bộ toạ độ điểm vào `ModQBang.BAI_HAI` cùng bảng tên 7 map `ModQBang.BAI_HAI_MAPS`.
     - `ModQBang._StepHai`: kiểm `HasSkill` (false → `_MarkThieu` 5 phút; nil → `HAI_CHO_DOC_KY_NANG`, quá 20 s coi như có); ra khỏi thành bang/Tiền Trang và tới map bằng `GAutoAdapter.MoveTo` (vì `GoToMap` không đi qua móc `LeaveScene`); cập nhật `st.memoAt` khi hái và đặt hạn 20 phút từ lúc tới map; xử lý đủ món, 4 bọc thu hụt liên tiếp (`Gather.noStart`), 5 bọc nhặt không tăng món (+ `DiagTrippers`), `KNS_CHO_TINH_LUC`, `KNS_TUI_DAY` (`Stop("TUI_DAY")`), `KNS_KET_CUNG` (`_MarkThieu` 30 phút, không dừng Q bang), và log `DiagTrippers` mỗi 60 s không thấy bọc. Gọi `ModQBang._StopHai()` ở mọi đường thoát.
  4. **Q câu thơ 600013 (`ModQBang._DapTho`, `H.KyThuat`, `H.PhatTrien`, `H.KhuyechTruong`):**
     - Gọi `_DapTho` khi `m.id == 600013` / `m.sub == "DOI_THO"` / memo bắt đầu `"đáp đúng"` hoặc `"trả lời đúng"`, không đi mua; `C.HuyNguyenLieu` vẫn huỷ Q.
     - Dùng `AtGiver` mỗi lượt: mở NPC, bấm dòng tên Q, đọc câu hỏi (dòng chữ không bấm được) và chỉ chọn đáp án có `o.script == 600013` (hoặc `m.id`) với `o.opt` 1..6; chờ tối đa 3 s xem Q XONG, nhớ đáp án đúng/sai theo câu hỏi trong `st.tho`, sai hết thì xoá trí nhớ câu đó; 3 lượt liền không thấy đáp án thì `LogOptions` và đánh dấu kẹt chữ này; log mỗi lượt.
  5. **GUI (`src/KL3DAuto.Gui/MainForm.cs`):**
     - Thêm `_cboxQBTuHai` ("Tự hái / đào nguyên liệu Q bang (khi đủ kỹ năng)", mặc định false) bằng `_pnlQBDetail.Controls.Add` sau `AddRange` cuối cùng, dời `lblCity`/`_numQBCityScene`/`lblHint`/hàng nút xuống 24 px để không đè nhãn; nối `QBTuHai` vào `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict` (`GetB(map, _cboxQBTuHai, false)`), `BuildQBangLua` (`c.TuHai = `).
     - Cập nhật tooltip của `_cboxQBHuyNguyenLieu` theo hành vi kiểm túi trước rồi mới huỷ.
- **Bổ sung vòng 2 — mục 9 (`lua/modules/mod_q_bang.lua`, 16/12/2026):**
  1. **Có chỗ mua thì luôn đi mua (`ModQBang._ParseBuySeller`, `BuyAtAim`):**
     - Lấy `_INFOAIM` trực tiếp trong đoạn trước `"giao cho"` (không lấy toạ độ NPC nhận đồ, chạy đúng kể cả khi `aim` truyền vào là `nil`), cắt dấu cách thừa ở tên `#R..#W` / `target` (như `#RChúc Tam Niệm #W`), khớp mọi dạng `"đến chỗ"`, `"đến"`, `"tại ... tìm ... để (thu) mua"`.
     - Không có `_INFOAIM` nhưng có tên thành (`Lạc Dương = 0`, `Tô Châu = 1`, `Đại Lý = 2`) kèm toạ độ `(x, y)` / `[x, y]` / `x, y` và chữ `"mua"` trước `"giao cho"`: dùng toạ độ đó (không có tên người bán thì nói NPC gần nhất).
     - Memo có cả chỗ mua lẫn `"dùng kỹ năng"`: nhánh `_ParseBuySeller` đứng trước nên luôn đi mua, không hái và không đánh dấu thiếu vì kỹ năng.
     - `KHONG_BIET_CHO_NGUOI_BAN` chuyển sang `_MarkThieu`, không `Stop`.
  2. **Không đủ ngân lượng: báo rõ, giữ Q, làm chữ khác (`ModQBang._TienCo`, `ModQBang._FmtTien`, `ModQBang._IsBagFullForBuy`, `ModQBang._HasNoMoneySysMsg`, `ModQBang._CheckPreBuyMoney`, `BuyBooth`, `BuyAtAim`, `Tim`, `ModQBang._MarkThieu`, `ModQBang._DangThieu`, `StepInner`):**
     - Áp dụng cho cả người bán ghi trong Q, Hà Sinh Tài và Tôn Tiến Bảo, thay cho `Stop("HET_TIEN")`. Giữ nguyên `Stop` cho `TUI_DAY`, `MUA_KHONG_TANG_TUI` (đủ tiền mà 3 lần không tăng), `KHONG_MO_DUOC_SHOP`.
     - `ModQBang._TienCo()` trả `(tổng, MONEY, MONEY_JZ)` (`nil` nếu không đọc được); `ModQBang._FmtTien(n)` định dạng `"a vàng b bạc c đồng"` (không dùng `%`).
     - `BuyBooth` trả thêm tham số thứ 3 là giá món từ `act:GetPrice()` qua `pcall` (`nil` nếu không đọc được hoặc `<= 0`). Vẫn gửi đúng 1 lệnh mua; nếu túi không tăng và (`giá * số_thiếu > tiền`, hoặc tiền = 0, hoặc game báo không đủ tiền/ngân lượng/bạc) thì kết luận thiếu tiền ngay, log 1 dòng `"Q bang: không đủ ngân lượng mua <món> x<số> (cần <X>, có <Y>) - giữ Q, làm chữ khác"` và gọi `_MarkThieu` (lưu `needMoney`/`haveMoney`).
     - Tiền đọc bằng 0 trước khi đi: theo dõi `st.lastScene`/`st.sceneSince`/`st.poorSince`, chỉ kết luận khi đứng yên map ít nhất `3 s` và tiền bằng 0 liên tục `10 s` (trong lúc chờ trả `KIEM_TIEN`).
     - `_DangThieu` bỏ dấu `THIEU_TIEN` khi tiền đọc `> 0` và đạt `needMoney` (hoặc tăng so với `haveMoney` khi không biết giá) hoặc khi túi đã đủ món; đọc `nil`/`0` thì không kết luận. Chỉ còn chữ thiếu tiền thì đứng chờ trong thành bang như mục 3, log 5 phút/lần có ghi `"thiếu ngân lượng"`.
     - Mỗi lần mua được: log thêm giá đọc được và tiền trước/sau để kiểm chứng `GetPrice`.
  3. **Sửa lỗi soát vòng 1 (`ModQBang._StopHai`):**
     - Chỉ gọi `ModKyNangSong.StopQuest()` khi `st.hai ~= nil` hoặc `ModKyNangSong.Patrol.kdJob ~= nil`, tránh phá việc đào/hái bình thường của Kỹ năng sống khi Q bang không hái.
- **Chưa kiểm tra:** Chưa chạy lệnh terminal (chưa biên dịch C# `MainForm.cs`, chưa chạy `luac` 5.0.1, chưa chạy mô phỏng Lua và chưa chạy thử trong game thật) theo phạm vi yêu cầu chỉ đọc/sửa file; đã rà soát thủ công toàn bộ diff theo từng mục spec (kể cả mục 9) và chuẩn Lua 5.0.1.
- **Claude kiểm tra (16/12):** cú pháp Lua 5.0.1 sạch, biên dịch GUI sạch; mô phỏng QB-17 76/76 ca (giữ Q, hái / đào, câu thơ, mua ở Lạc Dương / Tô Châu / Đại Lý, thiếu tiền), QB-16 69/69, hộ tống 34/34, Tàng Bảo Đồ 18/18. Chưa chạy thật trong game: hái / đào, câu thơ, giá đọc bằng `GetPrice`. Bản 1 tệp: `LinhNXAuto_2026-12-16.exe`.

### 45z. [QB-18] Sửa dừng Q bang khi xong hộ tống 600009 (Mục trường): tuần tra tìm NPC đích, dọn quái quanh NPC đích & lọc pet khi rời phó bản (17/12/2026)
- **Nguyên nhân (log `Auto_2026-12-17.log` 17:05:16–17:05:53):**
  - Sau khi xong Q Phát Triển `600009` (*Hộ tống Thố Mê Thất đến gần Ngô Ấn Nhi*) tại phó bản **Mục trường (`scene 60`, 128×128)**, nhân vật đứng ở `(96, 32)` trong khi `Ngô Ấn Nhi` đứng ở `(20, 103)` (cách > 100 ô, ngoài tầm `ListNpcs()`) và có con `Hùng (69)` gần đó.
  - `LeaveInstance` không tìm thấy `Ngô Ấn Nhi` tại chỗ nên rơi xuống chờ 30 s, sau đó quét NPC rời quanh `(96, 32)` chỉ thấy pet `Hải Tặc Thử Biến Dị (95, 33)` → thử nói chuyện với pet 6 s rồi dừng (`QB_DUNG_KHONG_RA_DUOC_PHO_BAN scene 60`).
- **Sửa (`lua/modules/mod_q_bang.lua` — `LeaveInstance`):**
  1. **Tuần tra tìm NPC đích (`PB_HT_TIM_DICH`)**: khi `isHT` chưa thấy `P.htDestName` trong `ListNpcs()`, tự tuần tra 5 điểm (`_ScalePatrolPts(KhuyechTruong.pts, mapW, mapH)`, tối đa 90 s) để tìm `Ngô Ấn Nhi` / `Dương Lâm`, đồng thời tự đánh dọn quái bám gần mình (`<= 8` ô).
  2. **Dọn quái & thử nói lại NPC đích (`PB_HT_DON_QUAI_DICH`, `PB_HT_NOI_DICH`)**: khi thấy `destNpc`, đánh dọn quái trong bán kính 12 ô quanh `destNpc` (như con Hùng) trước rồi chạy tới nói chuyện (tự thử lại mỗi 4 s, tối đa 5 lần) để kích hoạt hội thoại *"Nhiệm vụ hoàn thành"* và đếm ngược 10 s rời phó bản.
  3. **Phòng hờ cho mọi phó bản khác**: lọc bỏ tên pet của mình (`U().GetPetName()`) khỏi vòng tìm NPC rời, và nếu không thấy NPC rời quanh chỗ đứng hiện tại mà đang cách điểm vào `(P.x, P.y) > 10` ô thì tự quay về `(P.x, P.y)` (`PB_VE_CUA_VAO`) quét lại trước khi dừng.
- **Kiểm tra:** Rà soát thủ công cú pháp Lua 5.0.1 sạch; chỉ sửa Lua nên game tự nạp lại ngay không cần build.

### 46a. [QB-09b] Q bang: thu hẹp chữ chặn "rời" ở NPC giao Q (17/12/2026)
- **Bổ sung cho:** mục **45f [QB-09]**.
- **Nguyên nhân:** chữ ngắn `"rời"` trong `QB_BLOCK_WORDS` khớp nhầm vào `"trời"`, có thể chặn nhầm dòng Q thật ở NPC giao Q.
- **Sửa (`lua/modules/mod_q_bang.lua`):**
  - Chỉ sửa `QB_BLOCK_WORDS`: thay đúng `"rời"` thành `"rời khỏi"`, `"rời bang"`, giữ nguyên thứ tự và định dạng các chữ còn lại.
  - Không đổi `KL3DUI.Version` (`lua/kl3d_ui_helpers.lua` đang có sửa dở chưa commit).
- **Kiểm tra:** Rà soát thủ công cú pháp Lua 5.0.1 và `git diff`.

### 46b. [REVIEW-1712] Review phần sửa 17/12 không qua Claude: Thời trang 3D + sửa lỗi 45z hộ tống (`SUA_LOI/2026-12-17_REVIEW_THOI_TRANG_3D_VA_QB18.md`, 17/12/2026)
- **Thời trang 3D (tab mới, Sandy sửa 17/12, chưa commit):** `BuildTabThoiTrang` (MainForm), `KL3D_PreviewOutfit` (Core), `KL3DUI.PreviewOutfit/ClosePreviewOutfit` (helpers), `bin/fashion_list.txt`.
  - Core: 3 RVA ghi cứng (`0x0AD940`, `0x072F30`, `0x070270`) thành hằng; `FitCheck` kiểm tra 1 lần trước khi gọi (section thực thi, byte đệm trước hàm, byte đầu hàm MSVC), sai => `SIG_SAI:<rva>`, tự tắt. Thêm `KL3D_PreviewOutfitSig()` để lấy byte thật làm mẫu dò sau này.
  - Bridge: `SendLuaBytes` có `lock` (chụp hàng loạt chạy luồng nền song song timer chính, trước đây 2 lệnh đè vùng nhớ chung).
  - GUI: chụp hàng loạt có `try/catch/finally` (nút không kẹt ở "Dừng chụp"), log lỗi kèm `LastLuaError`, log riêng khi `SIG_SAI`.
- **Sửa lỗi 45z (log 17/12 23:24–23:30, scene 65, vẫn dừng `QB_DUNG_KHONG_RA_DUOC_PHO_BAN`) — `lua/modules/mod_q_bang.lua`:**
  - Mô tả Q ghi dính `DươngĐình`, NPC tên `Dương Đình` => thêm `ModQBang._NoSpace`, so tên NPC đích sau khi bỏ dấu cách.
  - `U().GetPetName` không tồn tại => dùng `KL3DUI.MyPetNames()`; thêm `P.triedName` để không chọn lại NPC/pet đã thử theo tên.
  - Quay về cửa vào 25 s -> 60 s.
- `KL3DUI.Version` = `46b`.
- **Kiểm tra:** `luac -p` sạch 2 file Lua, rà tay cú pháp 5.0.1. C#/C++ chưa build (máy review không có trình biên dịch): chạy `Build_Auto.bat`. Chưa thử trong game.

### 46c. [FIT-01] Thử đồ 3D mở khung "Thử đồ" nhưng trống (17/12/2026)
- **Hiện tượng (Sandy 23:44, ảnh):** bấm Mặc thử 3D / chụp hàng loạt, Core trả `OK`, khung "Thử đồ" trong game hiện ra nhưng không có model.
- **Nguyên nhân (đoán theo cách game đặt control, chưa thử):** control `Shop_Fitting_FakeObject` nằm trong bảng `Shop_Fitting_Env` (giống `Packet_Env`, `Quest_Env`), `KL3DUI.PreviewOutfit` tìm trong `_G` => nil, không gắn avatar. `Set_Display_Dress` là phương thức của `SystemSetup`. FakeObject còn được gắn TRƯỚC khi Core tạo avatar thử đồ.
- **Sửa (`lua/kl3d_ui_helpers.lua`):** tìm control/hàm trong `Shop_Fitting_Env` trước rồi mới `_G`; gọi Core trước, sau đó `SetFakeObject("")` + `SetFakeObject("EquipChange_Player")`; bật hiện thời trang qua hàm toàn cục hoặc `SystemSetup:Set_Display_Dress(1)`, nhớ giá trị cũ để trả lại khi bấm Đóng; log 1 dòng `Thử đồ 3D: env=.. fo=.. dress=.. core=..` khi kết quả đổi. `KL3DUI.Version` = 46c.
- **Kiểm tra:** `luac -p` sạch, rà tay Lua 5.0.1. Chỉ sửa Lua, game tự nạp lại, không cần build. Chưa thử trong game.

### 46d. [FIT-02] Thử đồ 3D: model mặc bộ đang mặc thay vì bộ chọn trong danh sách (17/12/2026)
- **Hiện tượng (Sandy 23:52, ảnh):** sau 46c khung "Thử đồ" đã có model nhưng là bộ nhân vật đang mặc.
- **Nguyên nhân (đoán):** 46c gọi Core đổi đồ rồi mới `SetFakeObject("")` + `SetFakeObject(...)`; gắn lại FakeObject làm game nạp lại đồ thật, xoá bộ vừa mặc thử.
- **Sửa (`lua/kl3d_ui_helpers.lua`):** Core lần 1 (chắc có avatar) -> gắn FakeObject 1 lần khi khung vừa mở (`KL3DUI._fitBound`) -> Core lần 2 đổi giới tính + mặc bộ chọn; không gắn lại ở các lần sau. `KL3DUI.Version` = 46d.
- **Kiểm tra:** `luac -p` sạch. Chưa thử trong game. Nếu vẫn ra bộ đang mặc: nghi slot 16 hoặc tham số là Visual ID thay vì Item ID trong `KL3D_PreviewOutfit`, cần thử tiếp.

### 46e. [FIT-03] Thử đồ 3D: đặt Visual ID thời trang (REA KL3DClient.exe sha256 8c80ad6b…) (17/12/2026)
- **Hiện tượng (Sandy 23:55, ảnh):** sau 46d model vẫn mặc bộ đang mặc.
- **REA:** `CObject_PlayerOther::UpdateEquip` (`0x43C830`, vtable+0x1C4) vẽ ô thời trang 16 theo mảng visual `charData+0x17C[16]` (setter `0x470510`), hợp lệ thì dùng, không thì lấy `+0xA4[16]` (bộ thật). `SetEquip` `0x470270` chỉ ghi mã vật phẩm `+0x110` nên không đổi hình. `RestoreShopFitting` (`0x4AD940`) = đồng bộ avatar từ nhân vật (`0x4399D0`) + gắn `Shop_Fitting_FakeObject` ← `EquipChange_Player`. Ô 16 đúng là ô thời trang. `SystemSetup:Set_Display_Dress` gửi gói lên server (cài đặt của nhân vật) — đổi rồi trả lại khi Đóng.
- **Sửa:** Core `KL3D_PreviewOutfit(itemId, raceId, visId)` gọi thêm `SetEquipVisual(16, visId)` (RVA `0x070510`, có trong `FitCheck`); GUI truyền cột Vis của `fashion_list.txt`; Lua chuyển tham số thứ 3, log chẩn đoán lại từ đầu khi nạp file. `KL3DUI.Version` = 46e.
- **Kiểm tra:** `luac -p` sạch. Cần build lại Core + GUI (`Build_Auto.bat`, tắt game/Auto trước). Chưa thử trong game.

### 46f. [FIT-04] Mặc thử thời trang lên nhân vật ngoài màn hình (chỉ máy mình thấy) (18/12/2026)
- **Sandy 00:09 (ảnh):** 46e đã đúng trong khung Thử đồ (Long Ẩn Thương Hạp), muốn nhân vật ngoài màn hình cũng thay.
- **Sửa:** Core thêm `KL3D_PreviewOutfitSelf(visId)` -> `"OK:<visual cũ>"`: gọi setter của game `0x470510` cho `charData` của PlayerMySelf (`+0x11C`), ô 16, không gửi gói (server và người khác không thấy; server gửi lại trang bị thì game tự vẽ lại bộ thật). Lua `PreviewOutfit` gọi sau khi khung thử đồ thành công, nhớ visual cũ lần đầu; `ClosePreviewOutfit` trả lại. `KL3DUI.Version` = 46f.
- **Kiểm tra:** `luac -p` sạch. Cần build lại Core. Chưa thử trong game.

### 46g. [FIT-05] Thử đồ 3D: Display_Dress = 1 là ẨN thời trang của mình (18/12/2026)
- **Sandy 00:14 (ảnh):** sau 46f khung Thử đồ đúng nhưng nhân vật ngoài vẫn không đổi.
- **REA:** `SystemSetup:Get/Set_Display_Dress` = bit `0x100000` cờ cài đặt (`0x524800`), và `Set` gửi gói lên server. Trong `UpdateEquip` (`0x43C830`), với chính mình, bit = 1 => không vẽ ô thời trang 16. PlayerMySelf vtable+0x1C4 = `0x439140` (đồng bộ sang 3 avatar rồi vẽ). Bản 46c–46f đặt = 1 nên lại ẩn thời trang.
- **Sửa (`lua/kl3d_ui_helpers.lua`):** khi mặc thử, nếu bit = 1 thì đặt 0 (hiện); Đóng thì trả lại giá trị cũ nếu khác 0. `KL3DUI.Version` = 46g. Chỉ Lua, không cần build.
- **Lưu ý:** các lần thử trước có thể đã để cài đặt "ẩn thời trang" = 1 trên server; kiểm tra lại trong Thiết lập hệ thống của game.

### 46c. [SAFE-01] Báo động và xử lý khi đứng im / tử vong / mất kết nối (`SUA_LOI/2026-12-18_SPEC_SAFE01_BAO_DONG_VA_DUNG_IM.md`, 18/12/2026)
- **Nguyên nhân:**
  - Khi nhân vật tử vong hoặc mất kết nối (tắt game / văng về màn đăng nhập), Auto chỉ ghi 1 dòng log dễ trôi, không có âm thanh hay thông báo nổi.
  - Chưa có giám sát đứng im dùng chung cho mọi module: nếu một module kẹt đứng im trong thời gian dài (như QB-18), người chơi không được báo và Auto không tự xử lý.
- **Sửa:**
  - **`src/KL3DAuto.Gui/AccountContext.cs`:**
    - Thêm các trường theo dõi báo động theo từng nhân vật: `IdleSince`, `IdleSig`, `IdleAlarmed`, `WasInGame`, `DisconnectAlarmed`, `DeathAlarmed`, `LastAlarmSoundAt`.
  - **`src/KL3DAuto.Gui/GLogin.cs`:**
    - `GLoginManager`: thêm `OnDisconnected` (`Action<int, string, bool>`, gọi 1 lần trong `TickPlaying` khi `r.LostSince == 0`, không lặp ở các lần thử đăng nhập lại) và `HasAutoRelogForPid(int pid)` (kiểm tra PID đang ở `GLPhase.Playing` với `Profile.AutoRelog == true`).
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - **GUI (`BuildTabTienIch`, `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict`):** thêm nhóm `Báo động` (`gAlarm`, `TiGroup("Báo động", 118, true, true)`) vào CUỐI tab Tiện ích (không đổi thứ tự ô cũ, không đụng các ô `Off(...)` như Báo động câu hỏi / Báo động PK). Lưu riêng từng nhân vật theo khóa `ui.cboxAlarmOn` (mặc định `1`), `ui.cboxAlarmDisconnect` (`1`), `ui.cboxAlarmDead` (`1`), `ui.cboxAlarmIdle` (`1`), `ui.numAlarmIdleMin` (`10`, `3–60`), `ui.cboAlarmIdleAction` (`Chỉ báo` / `Dừng module` / `Thoát game`, mặc định `Chỉ báo`), `ui.cboxAlarmMute` (`0`); `.ini` cũ không có khoá mới tự lấy giá trị mặc định qua `_defaults`.
    - **Khung báo động & âm thanh (`BuildAlarmPanel`, `AddAlarmRow`, `RelayoutAlarmRows`, `SelectAccountForAlarm`, `RelayoutForm`, `RaiseAlarm`):** thêm `_pnlAlarms` ở góc dưới form (trên `StatusStrip`, gọi sau `BuildLegacyKeyMaps` để không lệch `.ini` cũ; ẩn khi trống, tối đa 20 dòng, bấm dòng để chọn nhân vật, nút `x` xoá dòng, không dùng `MessageBox`). Ghi log nổi bật `[BÁO ĐỘNG][<tên NV>] <lý do>` và phát `System.Media.SystemSounds.Exclamation.Play()` tối đa 1 lần / 30 s mỗi nhân vật nếu chưa tích `Tắt âm báo động`.
    - **Mất kết nối (`TickCore`, `NotifyDisconnected`, `GLoginOnDisconnected`):** bắt từ 2 nơi — gỡ PID trong `TickCore` (khi trước đó `WasInGame == true`) và chuyển từ trong game về màn đăng nhập (`snap.PlayerMySelfPtr == IntPtr.Zero`, phối hợp callback `GLoginManager.OnDisconnected`); cờ `DisconnectAlarmed` chống báo trùng khi L-Login đang tự đăng nhập lại.
    - **Tử vong (`TickAccount`, `CheckDeathAlarm`, `SwitchProfile`):** báo 1 lần `TỬ VONG tại <map> (x,y)` mỗi lần chết (đặt lại khi sống lại hoặc đổi nhân vật), giữ nguyên toàn bộ chế độ `Sau khi chết` (`KL3DUI.HandleDeath`).
    - **Đứng im (`CheckIdleAlarm`, `ResetIdleTrack`, `HandleIdleAction`, `StopActiveModulesForIdle`):** chạy trong `TickAccount` khi `acc.IsAutoEnabled && cfg.AnyModuleOn && !acc.IsDead && cfg.AlarmOn && cfg.AlarmIdle`, so chữ ký `LastSceneId|LastPosX|LastPosY|ModuleStatus`, bỏ qua trạng thái thuộc `IdleWhitelistPrefixes`. Quá `N` phút báo 1 lần (`IdleAlarmed`): `Chỉ báo` giữ nguyên; `Dừng module` gọi `StopQBang(acc, "SAFE_DUNG_IM")` / `StopQuestBox` cho mọi module đang bật và đặt dòng về Tạm dừng; `Thoát game` chỉ chạy khi `HasAutoRelogForPid(acc.Pid)` đúng (ngược lại chuyển sang `Dừng module` và ghi log lý do), ưu tiên gọi Lua `ExitToSelectServer()` (cùng đường `HandleDeath` chế độ Out game), chỉ khi không gọi được mới dùng `Process.Kill()` và ghi rõ cách đã dùng.
  - **Không sửa Lua (`lua/modules/*.lua`):** kiểm tra `mod_q_bang.lua` và `mod_tang_bao_do.lua` thấy trạng thái đánh quái đổi mục tiêu theo từng con (`TRAIN` / `TRAIN_<tên>` hoặc hoàn thành Q), chưa cần nối số đếm vào trạng thái.
- **Danh sách `IdleWhitelistPrefixes` và nguồn từng mã:**
  - `"QB_CHO_"` — `lua/modules/mod_q_bang.lua` (`StepInner`: `QB_CHO_NHAN_LAI_<giây>s` chờ sau huỷ/nghỉ trong thành bang; `QB_CHO_MON_<id>` chờ nguyên liệu / thiếu ngân lượng).
  - `"TT_DOI_"` — `lua/modules/mod_ky_nang_song.lua` (`StepTrongTrot`: `TT_DOI_<giây>s` chờ cây chín 5 phút / 70 phút).
  - `"TT_CHUA_CHIN_"` — `lua/modules/mod_ky_nang_song.lua` (`StepTrongTrot`: `TT_CHUA_CHIN_<idx>` cây còn đang lớn).
  - `"TT_CHO_CAY_"` — `lua/modules/mod_ky_nang_song.lua` (`StepTrongTrot`: `TT_CHO_CAY_<idx>` chờ cây mọc, `TT_CHO_CAY_MAT_<idx>` chờ cây chưa nhặt tự mất).
  - `"TT_CHO_NPC"` — `lua/modules/mod_ky_nang_song.lua` (`StepTrongTrot`: `TT_CHO_NPC<idx>_<giây>s` tạm chờ Người Rơm 30 s).
  - `"KNS_CHO_TINH_LUC"` — `lua/modules/mod_ky_nang_song.lua` (`StepKhoangDuoc`: hết tinh lực/hoạt lực, chờ hồi).
  - `"TN_CHO_"` — `lua/modules/mod_thuong_nhan.lua` (`Step`: `TN_CHO_GIA` chờ max giá, `TN_CHO_HANG_CHINH` chờ hàng chính / giá thấp, `TN_CHO_XAC_NHAN_MUA`).
  - `"TN_CHUA_PHIEU"` — `lua/modules/mod_thuong_nhan.lua` (`Step`: chờ nhận ngân phiếu khi tắt Tự nhận phiếu).
  - `"BTD_CHO_NHAN_LAI_"` — `lua/modules/mod_tang_bao_do.lua` (`_MoveWaitNgoGioi` / `StepQNgoGioi`: chờ 960 s sau khi huỷ Q `229020` tại Ngô Giới).
- **Cách kiểm tra:**
  - Biên dịch `Build_Auto.bat` (C# .NET 4.0): 0 lỗi; mở Auto, kiểm tra nhóm `Báo động` ở cuối tab Tiện ích, đổi cấu hình theo từng nhân vật, tắt mở lại Auto xác nhận lưu/đọc `.ini` đúng (và `.ini` cũ chưa có khoá mới tự nhận giá trị mặc định).
  - Trong game: bật Q bang và cho nhân vật kẹt đứng im -> sau `N` phút xuất hiện đúng 1 dòng `[BÁO ĐỘNG]` trong log + 1 dòng ở khung góc dưới + 1 lần âm thanh; bấm vào dòng chọn đúng nhân vật, bấm `x` xoá dòng.
  - Tắt game bằng tay -> báo `MẤT KẾT NỐI` 1 lần; cho nhân vật chết -> báo `TỬ VONG` 1 lần, chế độ `Sau khi chết` vẫn chạy như cũ; trồng trọt chờ chín 70 phút (`TT_DOI_*`) không bị báo đứng im.
  - (Chưa chạy build / thử trong game do phạm vi brief chỉ đọc/tìm/sửa file.)
  - **Sửa phụ (18/12):** `IsIdleWhitelisted` (`MainForm.cs`) chỉ miễn tiền tố `TT_DOI_` khi trạng thái **không chứa `+`** (khi có `+` là Khai khoáng / Hái dược chạy kèm, phần sau `+` vẫn bị giám sát đứng im).

### 46d. [SAFE-02] Tự chạy tiếp auto sau khi G-Login tự đăng nhập lại (`SUA_LOI/2026-12-18_SPEC_SAFE02_TIEP_TUC_AUTO_SAU_KHI_DANG_NHAP_LAI.md`, 18/12/2026)
- **Nguyên nhân:**
  - `GLogin.cs` đã có cơ chế tự đăng nhập lại khi rớt mạng (`AutoRelog`), nhưng sau khi vào lại game thì `GLoginPauseRow` luôn giữ dòng nhân vật ở trạng thái **Tạm dừng**, khiến auto chạy qua đêm (Q bang / Thương nhân / Tàng Bảo Đồ) đứng im tới sáng nếu rớt mạng.
- **Sửa:**
  - **`src/KL3DAuto.Gui/LoginProfiles.cs`:**
    - `LoginProfile`: thêm trường `public bool ResumeAutoOnRelog = false;` (mặc định tắt; `Clone()` tự sao chép).
    - `LoginProfileStore.Load` / `Save`: đọc/ghi khoá `ResumeAutoOnRelog=0/1` ở **CUỐI** mỗi bản ghi trong `bin\KL3DAuto.accounts` (không đổi định dạng mật khẩu DPAPI `Pass`; file `.accounts` cũ không có khoá này tự nhận mặc định `false`, ghi lại không làm hỏng profile cũ).
  - **`src/KL3DAuto.Gui/GLogin.cs`:**
    - `LoginProfileEditForm`: thêm ô `_chkResumeAuto` (`"Đăng nhập lại do rớt thì tự chạy tiếp auto"`, mặc định tắt) ngay dưới `_chkRelog`, nạp/lưu vào `LoginProfile.ResumeAutoOnRelog`.
    - `GLRun` & `GLoginManager`: thêm `_wasAutoByChar` (ghi nhớ `IsAutoEnabled` theo tên nhân vật khi đang chơi), `ResumeRow` (`Action<int>`), `RESUME_WAIT_MS = 10000`, và các trường `PendingResume` / `PendingResumeChar` / `ResumeReadySince`.
    - `EnterPlaying`: chỉ bật chờ tự chạy tiếp khi vào game do đăng nhập lại (`r.Relogs > 0`), profile bật `ResumeAutoOnRelog`, và trước khi rớt đúng nhân vật đó đang chạy (`_wasAutoByChar[acc.CharName] == true`). Lần đăng nhập đầu (`r.Relogs == 0`) hoặc trước khi rớt đang Tạm dừng thì giữ nguyên Tạm dừng như quy tắc 06/12.
    - `TickPlaying`: khi đang `PendingResume`, chờ đủ `acc.HasLoadedSavedProfile && acc.Mem.IsCoreInjected()` rồi đếm thêm `10 s`, sau đó gọi `ResumeRow(acc.Pid)` và ghi log `[<profile>] Đăng nhập lại xong, tự chạy tiếp auto (trước khi rớt đang chạy).` (huỷ chờ nếu đổi sang nhân vật khác hoặc người chơi đã tự tích chạy trước; xoá cờ chờ khi `BeginLogin` / `Stop` / `StopAll`).
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - `InitGLogin`: nối `ResumeRow = GLoginResumeRow`.
    - `GLoginResumeRow(int pid)`: bật `acc.IsAutoEnabled = true`, gọi `ResetTempMemory(acc, "bat")`, và tích lại `row.Checked = true` (bọc `_suppressPauseLog` để không giật vùng chọn nhân vật đang chỉnh).
- **Kiểm tra khả năng giữ tiến độ trong ngày của các module Lua (`lua/modules/*.lua`) khi game bị tắt hẳn** *(chỉ đọc kiểm kê, không thêm cơ chế lưu mới)*:
  - **Có lưu / đọc lại lượt trong ngày từ file hoặc `.ini`:**
    - `mod_thuong_nhan.lua` (Thương nhân): **CÓ** lưu/đọc file `kl3d_tn_<tênNV>.txt` (`SaveState`/`LoadState`) giữ `todayDate`, `todayTurns` (lượt trong ngày / 8), `doneTurns`, `mode` (chiều ĐI/VỀ), `origin`, `extra`, `cityGoods`, `sellM`. **Lưu ý mất:** `sessionTurns` (số lượt trong **đợt hiện tại** so với ô `Số lượt`) không lưu file nên về `0` khi game tắt hẳn.
    - `mod_q12_to_chau.lua` (Q1/Q2/Q3 Tô Châu): **CÓ** lưu/đọc `Q12Dem` (`"yyyy-MM-dd|q1|q2|q3"`) trong `KL3DAuto.ini` qua `MainForm.cs` và đẩy xuống `ModQ12.Config.Dem1/2/3`. **Lưu ý mất:** `ModQ12.State` trong bộ nhớ Lua (`rounds`, `hetLuot`, `wait30pUntil`, `missCount`, `traRetry`) về rỗng, nhưng số vòng trong ngày và sổ Q vẫn đúng.
  - **MẤT tiến độ trong bộ nhớ Lua khi game tắt hẳn (không đọc/ghi file hay `.ini` cho lượt trong ngày):**
    - `mod_q_bang.lua` (Q Bang hội): mất toàn bộ `ModQBang.State` (`out`/`outLyDo` hết lượt từng chữ, `rest`/`huyAt` chờ sau huỷ, `stuck` kẹt 15 phút, `thieu` thiếu món, `tho` câu thơ, `cityScene`, `pb`). Vào lại vẫn đọc tiếp Q đang có trong sổ Q từ server, nhưng các chữ đã hết lượt/kẹt/chờ huỷ sẽ thử lại từ đầu.
    - `mod_tang_bao_do.lua` (Tàng Bảo Đồ): mất `ModTangBaoDo.State.rounds` (đếm vòng Q Ngô Giới so với `C.SoVong` về `0`), `mapRounds`, `huyAt` (chờ 960 s sau huỷ Q), `cmdUsedAt`, `mobsBefore`. Q `229020` đang có trong sổ Q vẫn đọc lại được từ server.
    - `mod_ky_nang_song.lua` (Khai khoáng / Hái dược / Trồng trọt): không có bộ đếm lượt ngày; Khai khoáng/Hái dược chỉ lưu file tạm `%TEMP%\KL3DAuto_BocDangLay.txt` (25 s) và `KL3DAuto_BocKhongToi.txt` (30 phút); **Trồng trọt mất** toàn bộ `TTState.slots` (`plantedAt`, `ripeAt`, `status`), `count`, `harvested`, `stopped` (phải nhận diện lại Người Rơm/cây trên ruộng).
    - `mod_trung_ac.lua` (Trừng Ác — demo): mất `State.rounds`, `misId` (Q đang nhận vẫn khớp lại theo từ khoá trong sổ Q).
    - `mod_su_mon.lua` (Quest Sư Môn — demo): mất `State.rounds` và `Mem.misId`.
    - `mod_cau_phuc.lua` (Cầu Phúc — demo): mất `State.rounds`, `miss`, `phase`.
    - `mod_ky_cuoc.lua` (Kỳ Cuộc — demo), `mod_linh_thu.lua` (Linh Thú — demo), `mod_ac_tac_ac_ba.lua` (Ác Tặc/Ác Bá), `mod_chinh_tuyen.lua` (Lv28–40 — demo): không có bộ đếm lượt trong ngày; trạng thái tạm trong bộ nhớ Lua (`State`/`Patrol`) reset về đầu (vẫn đọc lại scene/sổ Q từ game).
- **Cách kiểm tra:**
  - Build `Build_Auto.bat` (C# .NET 4.0): 0 lỗi.
  - Mở L-Login → Sửa profile cũ từ `KL3DAuto.accounts` → xác nhận đọc bình thường, ô `"Đăng nhập lại do rớt thì tự chạy tiếp auto"` mặc định tắt; bật ô này và lưu → tắt mở lại Auto xác nhận giữ trạng thái và mật khẩu DPAPI không lỗi.
  - Lần đăng nhập đầu: vẫn để Tạm dừng. Đang chạy Q bang → rớt mạng > 30 s → L-Login đăng nhập lại → sau khi nạp hồ sơ + Core và chờ 10 s dòng tự tích chạy tiếp, log có `[<profile>] Đăng nhập lại xong, tự chạy tiếp auto (trước khi rớt đang chạy).`.
  - Dòng đang Tạm dừng lúc rớt → vào lại vẫn Tạm dừng. Ô tắt → hành vi y như cũ.
  - (Chưa chạy build / thử trong game do phạm vi brief chỉ đọc/tìm/sửa file.)

### 46e. [SAFE-05 bước 1] Hàm chẩn đoán dò thương khố `KL3DUI.DiagBank` + nút GUI (`SUA_LOI/2026-12-18_SPEC_SAFE05_CAT_THUONG_KHO_KHI_DAY.md`, 18/12/2026)
- **Phạm vi:** Chỉ làm **mục 2 "Bước 1: dò"** (chưa thêm ô "Cất thương khố khi đầy" và chưa đổi nhánh đầy túi).
- **Sửa:**
  - **`lua/kl3d_ui_helpers.lua`:**
    - Thêm khối chẩn đoán `KL3DUI.DiagBank()` và `KL3DUI.DiagBankCheck()` (có cờ `KL3DUI.DIAG_BANK_ENABLED = true` và comment hướng dẫn bật/tắt theo quy tắc 12/12; mọi lời gọi bọc `pcall`, không gửi gói byte thô, chuẩn Lua 5.0.1).
    - `KL3DUI.DiagBank()` đọc và trả log gồm 4 phần:
      1. Tìm lớp `BankTable` và instance `Bank` (kèm `IsInstance`, `getmetatable(Bank).__index`, thăm dò các hàm dự kiến như `SaveMoneyToBank`/`GetMoneyFromBank`/`GetBankMoney`/`EnumItem`/`Close`... và quét `_G` theo chuỗi `*bank*`), liệt kê từng hàm có thật (`type == function`).
      2. Kiểm tra `Bank_Env` có tồn tại không, kiểu, `Bank_Env.this:IsVisible()` và mẫu khoá con.
      3. Đọc các dòng hộp thoại NPC đang mở qua `DataPool:GetNPCEventList_Item` (`i`, `kind`, `t`, `script`, `opt`, `text`) kèm tên NPC hộp thoại và vị trí hiện tại.
      4. Nếu xác định được cửa sổ thương khố đang mở (`Bank_Env.this:IsVisible() == true`) và nhân vật còn sống: đếm túi trước (`used/max`, `total`), chọn 1 món rẻ nhất (hoặc đầu tiên nếu không đọc được giá) không khoá (`IsLock`/`IsLocked`), gọi thử `KL3DUI.ActivateBagItem` (đường `Packet_Env` đã tự hiệu chỉnh sẵn) và gắn dấu `DIAG_BANK_PENDING` để kiểm tra lại sau ~2 s; nếu không xác định được thương khố đang mở thì **không** `DoAction`, chỉ log rõ lý do.
    - `KL3DUI.DiagBankCheck()` chạy sau ~2 s: đếm lại túi (`used/max`, `total`, chênh lệch), kiểm tra ô vừa thử (`id`, `sl`, `ten` trước/sau) và thông báo hệ thống mới nhất từ `KL3DUI._lastSysMsg`.
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - `BuildTabTienIch()`: thêm nút `"Dò thương khố"` vào **CUỐI** nhóm `Khác (LinhNXAuto)` (`gKhac.Controls`), không làm lệch thứ tự ô `.ini` cũ.
    - Thêm `DiagBank()`: nạp lại `kl3d_ui_helpers.lua` nếu vừa đổi, gọi `KL3DUI.DiagBank()`, in từng dòng kết quả vào khung log (và `bin\logs\Auto_yyyy-MM-dd.log`); nếu có `DIAG_BANK_PENDING` thì hẹn `Timer` một lần `2200 ms` (không treo luồng game) rồi gọi `KL3DUI.DiagBankCheck()` để log kết quả trước/sau.
- **Cách Sandy chạy thử trong game:**
  1. Build lại Auto (`Build_Auto.bat`) rồi mở Auto gắn vào game (chọn đúng nhân vật).
  2. **Lần bấm 1 (dò hộp thoại NPC thương khố):** Cho nhân vật đứng cạnh NPC thương khố (VD: Lạc Dương `Vệ tiên sinh`, Đại Lý `Hầu bàn Chu`, hoặc thành đang đứng), mở hộp thoại NPC bằng tay (chưa mở cửa sổ thương khố), rồi vào tab **Tiện ích → Khác (LinhNXAuto)** bấm **"Dò thương khố"**. Kiểm tra log có đủ phần 1 (`BankTable`/`Bank`), phần 2 (`Bank_Env`), phần 3 (danh sách dòng `script`/`opt`/`text`), và phần 4 ghi rõ không `DoAction` vì cửa sổ thương khố chưa mở.
  3. **Lần bấm 2 (thử cất 1 món rẻ):** Chuẩn bị ít nhất 1 món đồ rẻ không khoá trong túi, bấm mở cửa sổ **Thương khố** bằng tay, rồi bấm **"Dò thương khố"**. Chờ ~2–3 giây để Auto tự log dòng `4b. Sau ~2s` (túi trước/sau, ô vừa thử, `SysMsg moi`).
  4. Gửi lại đoạn log `[DiagBank]` trong `bin\logs\Auto_yyyy-MM-dd.log` cho Claude phân tích bước 2.
- **Chưa kiểm tra:** Chưa chạy build C# hay chạy thử trong game theo phạm vi brief chỉ đọc/tìm/sửa file; đã rà soát thủ công cú pháp Lua 5.0.1 và C# .NET 4.0.
- **Sửa nhỏ (18/12):** Trong `KL3DUI.DiagBank` và `KL3DUI.DiagBankCheck` (`lua/kl3d_ui_helpers.lua`), bọc mọi đối số `%d` / `%.1f` của `string.format` bằng `tonumber(x) or -1` để tránh lỗi `string.format("%d", nil)` trên Lua 5.0.1 làm nuốt log trong `pcall`.

### 46f. [SAFE-01/05 sửa review lần 2] Sửa 5 lỗi R1–R5 (`SUA_LOI/2026-12-18_REVIEW_LAN2_SAFE01_02_05.md`, 18/12/2026)
- **Nguồn:** `SUA_LOI/2026-12-18_REVIEW_LAN2_SAFE01_02_05.md` (mục 2 & mục 4).
- **Sửa:**
  - **R1 + R5 (`lua/kl3d_ui_helpers.lua`, `src/KL3DAuto.Gui/AccountContext.cs`, `src/KL3DAuto.Gui/MainForm.cs`):**
    - `lua/kl3d_ui_helpers.lua`: thêm `KL3DUI.LuaDir = KL3DUI.LuaDir or nil` và hàm chung `KL3DUI.ExitToServer()` (chuẩn Lua 5.0.1, bọc `pcall`), thử lần lượt: tự nạp `KL3DUI.LuaDir .. "kl3d_glogin.lua"` bằng `io.open` + `loadstring` nếu chưa có `KL3DLogin.BackToServer` → gọi `KL3DLogin.BackToServer()` → `GameProduceLogin:ExitToSelectServer()` → `ExitToSelectServer()` toàn cục; trả và gán `__KL3D_OUT` dạng `OK|<cách>` hoặc `LOI|<lý do>`.
    - `KL3DUI.HandleDeath` (`mode == 1`): thay lời gọi `ExitToSelectServer` toàn cục bằng `KL3DUI.ExitToServer()` với cooldown `15 s` (`Ready("outgame", nowMs, 15000)` + `Mark`), trả `OUT|<kết quả>` hoặc `OUT|CHO`.
    - `MainForm.cs` (`EnsureUiHelpersLoaded`, `TickAccount`, `HandleIdleAction`, `NotifyDisconnected`, `TickCore`) & `AccountContext.cs` (`IdleExitRequestedAt`): gán `KL3DUI.LuaDir` khi nạp helpers; cập nhật nhánh `HandleDeath` dùng `StartsWith("OUT")` và ghi log khi chuỗi chứa `LOI`; nhánh `Thoát game` của `HandleIdleAction` gọi `KL3DUI.ExitToServer()`, ghi log `[BÁO ĐỘNG][<tên>] Thoát game do đứng im: <kết quả>`, chỉ `Process.Kill` ngay khi trả `LOI`, còn nếu trả `OK` thì hẹn kiểm tra thoát thật sau `30 s` trong `TickAccount` (nếu vẫn trong game mới `Process.Kill`; xoá mốc khi ra màn đăng nhập / mất PID).
  - **R2 (`src/KL3DAuto.Gui/MainForm.cs`):**
    - Thêm `_idleExitCount` (`Dictionary<string, KeyValuePair<DateTime, int>>`) đếm số lần thoát do đứng im theo tên nhân vật (`AlarmCharName(acc)`) và ngày `DateTime.Today` (sang ngày mới coi như 0).
    - Trong `HandleIdleAction` nhánh 2 (sau kiểm tra `canRelog`, trước khi thoát): nếu hôm nay đã thoát `>= 2` lần thì báo động `KẸT LẶP: đã thoát do đứng im 2 lần hôm nay, dừng module`, dừng module với lý do `SAFE_KET_LAP` và không thoát nữa. Không thay đổi logic `Relogs` trong `GLogin.cs`.
  - **R3 (`lua/kl3d_ui_helpers.lua`):**
    - `DiagPickCheapestBagItem`: bỏ hẳn `firstUnlocked`, chỉ trả `bestPriced` (giá > 0, rẻ nhất).
    - Thêm `KL3DUI.DIAG_BANK_EXCLUDE_DEF = { [40002000]=true, [30000000]=true, [40004413]=true }` (so bằng `BagItemDefId(act, i)`), hàm `DiagCollectQBangWants()` đọc món đang cần từ `ModQBang.State.thieu` / `ModQBang.State.buyThieu` (bọc `pcall`), và `DiagIsExcludedBagItem()` loại tên rỗng, món Q bang đang cần/giữ, và các từ khoá đồ nhiệm vụ (`"nhiệm vụ"`, `"lệnh bài"`, `"ngân phiếu"`, `"bảo tàng đồ"`, `"tàng bảo đồ"`, so cả VISCII qua `GL`/`K` và `string.lower`).
    - `KL3DUI.DiagBank`: khi `pick == nil` ghi `"   KHONG DoAction: khong co mon re an toan"`.
  - **R4 (`lua/kl3d_ui_helpers.lua`):**
    - Thêm cờ `if KL3DUI.DIAG_BANK_SCAN_G == nil then KL3DUI.DIAG_BANK_SCAN_G = true end` cạnh `KL3DUI.DIAG_BANK_ENABLED`; bọc vòng `pairs(_G)` ở mục 1c của `KL3DUI.DiagBank` trong cờ này (khi tắt ghi `1c. _G *bank*: bo qua (KL3DUI.DIAG_BANK_SCAN_G = false)`).
- **Cách kiểm tra:**
  - Biên dịch Lua 5.0.3 (`luac -p lua/kl3d_ui_helpers.lua`) và build C# (`Build_Auto.bat`, .NET 4.0) 0 lỗi.
  - Trong game: đặt đứng im = `Thoát game` (với L-Login bật Tự đăng nhập lại) → xác nhận log `[BÁO ĐỘNG][<tên>] Thoát game do đứng im: OK|KL3DLogin.BackToServer` (hoặc `GameProduceLogin:ExitToSelectServer`), không `Process.Kill` ngay; lặp đến lần thứ 3 trong cùng ngày → báo `KẸT LẶP` và dừng module.
  - Thử chết với `Sau khi chết = Out game` → xác nhận gọi `KL3DUI.ExitToServer()` tối đa 1 lần / 15 s, không spam log ở trạng thái `OUT|CHO`.
  - Mở thương khố chỉ mang đồ Q / Ngân phiếu / Bảo tàng đồ / Tuần La Lệnh rồi bấm `Dò thương khố` → xác nhận ghi `KHONG DoAction: khong co mon re an toan`; đặt `KL3DUI.DIAG_BANK_SCAN_G = false` → xác nhận mục 1c ghi bỏ qua.
  - (Chưa chạy build / biên dịch Lua / thử trong game do phạm vi brief chỉ đọc/tìm/sửa file.)

### 46g. [FIGHT-01] Danh sách quái Ưu tiên / Bỏ qua khi Đánh quái (`SUA_LOI/2026-12-18_SPEC_FIGHT01_UU_TIEN_BO_QUA_QUAI_VA_GO01_MENU_GO.md`, 18/12/2026)
- **Phạm vi:** Chỉ áp dụng cho Đánh quái ở tab Tổng hợp (`KL3DUI.FightStep`), cả chế độ Tự do và ->Tên; không đụng bộ lọc đánh quái của các module (Q bang, BTĐ, ...).
- **Sửa:**
  - **`lua/kl3d_ui_helpers.lua`:**
    - Thêm các hàm local chuẩn Lua 5.0.1 (bọc `pcall`): `ListMobsLocal()` đọc `KL3D_ListMobs` (`sid,x,y,hp,flag,tên;...`), `IsMobDeadLocal(m)` (bỏ quái `flag ~= 0` hoặc `hp == 0`), `MainTargetNpcLocal()` đọc `KL3D_MainTargetNpc()` (`sid|x|y|tên`), `PipeTokens(s)` tách danh sách ngăn bởi `|` thành chữ thường qua `KL3DUI.GL`, và `FightLog(kind, msg, nowMs)` nối log vào `KL3DUI._fightLog` bằng `string.char(10)` (tối đa 1 dòng / 10 s mỗi loại).
    - `KL3DUI.FightStep`: thêm 2 tham số cuối `prioCsv, ignoreCsv` (tương thích ngược khi thiếu/rỗng: không gọi `KL3D_ListMobs`, chạy y như cũ). Giữ nguyên nhánh `DEAD` / `LENBAI` / `NHAT`.
      - Chế độ `->Tên`: nếu quái `NpcFind` trả về thuộc danh sách Bỏ qua thì coi như không thấy và tìm con khớp tên gần nhất không bị bỏ qua bằng `KL3D_ListMobs`.
      - Chế độ `Tự do`: đọc `KL3D_ListMobs` trong phạm vi `Tâm đánh`, bỏ quái chết và quái thuộc Bỏ qua. Nếu có quái Ưu tiên và mục tiêu chính chưa phải quái Ưu tiên → `Player:TalkToNpc(sid)` con Ưu tiên gần nhất (khoá `Ready("prio", nowMs, 1500)`, giữ auto-train bật) + log `Ưu tiên: nhắm <tên quái>`. Nếu mục tiêu chính là quái Bỏ qua → nhắm con không-bỏ-qua gần nhất (khoá 1,5 s) + log `Bỏ qua <tên>, đổi sang <tên khác>`; nếu không còn con nào → `SetAutoTrain(false)` và trả `TIM_QUAI`. Nếu Core cũ chưa có `KL3D_ListMobs` → ghi 1 lần log `FIGHT-01: Core chua co KL3D_ListMobs, bo qua Uu tien/Bo qua` và đánh như cũ.
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - Thêm 2 khoá danh sách theo nhân vật `list.mobPriority` và `list.mobIgnore` vào `ListKeys`, `GetListField`, `SetListField` (lưu ngăn bằng `|`, tự lưu theo nhân vật qua `RememberProfile` + `SaveSettings`).
    - Tab Tổng hợp (`BuildTabTongHop`): thu gọn `pnlMode` để mở chỗ trống cùng hàng `Tự do / ->Tên` và thêm nút `_btnMobFilter` (`Ưu tiên/Bỏ qua...`) vào **CUỐI** `tab.Controls` (không lệch chỉ số `.ini` cũ). Bấm mở `Form` nhỏ (`ShowMobFilterDialog`) có 2 ô Multiline `Ưu tiên (mỗi dòng 1 tên)` và `Bỏ qua (mỗi dòng 1 tên)` cho nhân vật đang chọn; bỏ dòng trống, cắt khoảng trắng, bỏ ký tự `|`; cập nhật chữ nút `Ưu tiên N / Bỏ qua M` khi đổi nhân vật và sau khi lưu.
    - `TickAccount` (nhánh `else if (cfg.DanhQuai && !fightPaused)`): truyền thêm `LuaStr(prio), LuaStr(ignore)` vào `KL3DUI.FightStep`; khi có bộ lọc thì đọc và xoá `KL3DUI._fightLog`, ghi `AppendLog("[" + acc.CharName + "] " + dòng)`.
- **Cách kiểm tra:**
  - Biên dịch Lua 5.0 (`luac -p lua/kl3d_ui_helpers.lua`) và build C# (`Build_Auto.bat`, .NET 4.0) 0 lỗi.
  - 2 danh sách rỗng: đánh như cũ (so log trạng thái `TRAIN` / `TIM_QUAI`).
  - Đặt Ưu tiên 1 tên quái có ở bãi: nhân vật chuyển sang nhắm con Ưu tiên khi vào phạm vi `Tâm đánh`, log `Ưu tiên: nhắm ...`.
  - Đặt Bỏ qua tên quái đang bị nhắm: nhân vật đổi sang con khác trong ≤ 2 s; bãi chỉ còn quái bỏ qua → đứng chờ, trả `TIM_QUAI`.
  - (Chưa chạy build / biên dịch Lua / thử trong game do phạm vi brief chỉ đọc/tìm/sửa file.)

### 46h. [GO-01] Menu `Go` tự khai điểm đến (`SUA_LOI/2026-12-18_SPEC_FIGHT01_UU_TIEN_BO_QUA_QUAI_VA_GO01_MENU_GO.md`, 18/12/2026)
- **Sửa:**
  - **`src/KL3DAuto.Gui/AccountContext.cs`:**
    - Thêm các trường trạng thái chuyến đi: `GoName`, `GoMap = -1`, `GoX`, `GoY`, `GoSince = DateTime.MinValue`.
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - `BuildMenu`: thêm menu `Go` ở **CUỐI** (sau `Help`), gắn `DropDownOpening` → `PopulateGoMenu`.
    - File `bin\KL3DAuto.Go.txt` (UTF-8, đường dẫn `AppDomain.CurrentDomain.BaseDirectory`): tự tạo file mẫu 2 dòng hướng dẫn khi chưa có (`EnsureGoFileExists`), bỏ qua dòng trống/`#`, dòng sai định dạng bỏ qua và ghi log 1 lần (`_goBadLinesLogged`), bắt mọi ngoại lệ I/O.
    - Mục menu: danh sách `<Tên> (<map> <x>,<y>)`, gạch ngăn, `Thêm vị trí hiện tại...` (hộp thoại tự dựng `PromptTextDialog`, lấy `acc.LastSceneId`, `acc.LastPosX`, `acc.LastPosY`), `Sửa danh sách...` (`Process.Start("notepad.exe", _goFilePath)`), `Dừng đi`.
    - `StartGoTo`: chỉ chạy cho nhân vật đang chọn khi đang **Tạm dừng** (`!acc.IsAutoEnabled`), còn sống, đã gắn Core, nạp `KL3DUI` và `AutoLua` (tự gọi `EnsureAutoLuaLoaded` nếu chưa nạp); đang bật auto thì log `GO: hãy Tạm dừng nhân vật trước khi đi`. Đủ điều kiện thì đặt các trường Go và log `GO: bắt đầu đi tới <tên> (map x,y)`.
    - `TickAccount`: đặt khối Go **ngay trước** `if (!acc.IsAutoEnabled)` — nếu bật lại auto / chết / quá 10 phút → xoá chuyến + log lý do; còn lại cứ `_tickCount % 5 == 1` gọi `GAutoAdapter.MoveTo(x, y, map, now)` (bọc `pcall`), kết quả chứa `ARRIVED` → log `GO: đã tới <tên>` + xoá chuyến (`NOADAPTER` → dừng + log). Cột `T.Thái` hiện `Go: <tên>` khi đang đi.
    - Xoá chuyến (`ClearGoState`) khi: ra màn đăng nhập (`TickAccount`), mất PID (`TickCore`), đổi nhân vật (`SwitchProfile`), hoặc bấm `Dừng đi`.
- **Cách kiểm tra:**
  - Build C# (`Build_Auto.bat`, .NET 4.0) 0 lỗi.
  - Xoá `bin\KL3DAuto.Go.txt` → mở menu `Go` → tự tạo file mẫu, menu chỉ có gạch ngăn + 3 mục chức năng.
  - Thêm dòng sai (`abc|x|1|2`) → mở menu `Go` → bỏ qua và có 1 dòng log.
  - Đang bật auto bấm điểm đến → không đi, có log nhắc Tạm dừng. Tạm dừng rồi bấm điểm đến cùng map và khác map có cổng → cột `T.Thái` hiện `Go: <tên>`, tới nơi log `GO: đã tới <tên>`; bấm `Dừng đi` giữa đường → dừng ngay.
  - (Chưa chạy build / thử trong game do phạm vi brief chỉ đọc/tìm/sửa file.)

### 46i. [FIGHT-01 sửa review lần 3] Loại pet khỏi chọn mục tiêu, Ưu tiên theo hạng (`SUA_LOI/2026-12-18_REVIEW_LAN3_46F_46G_46H.md`, 18/12/2026)
- **Nguồn:** `SUA_LOI/2026-12-18_REVIEW_LAN3_46F_46G_46H.md` (mục 3 & mục 5).
- **Sửa (`lua/kl3d_ui_helpers.lua`):**
  - **G1 — Loại pet của mình khỏi chọn mục tiêu (`MyPetNamesSafe`, dòng 1893–1898; `KL3DUI.FightStep`, dòng 1950–1954 và 1991–1996):**
    - Thêm hàm local `MyPetNamesSafe()` bọc `pcall(KL3DUI.MyPetNames)` (lỗi hoặc không có hàm thì trả `{}`).
    - Chỉ gọi `MyPetNamesSafe()` trong 2 nhánh có đọc `ListMobsLocal()` (nhánh `->Tên` có Bỏ qua khi `NpcFind` trúng quái Bỏ qua, và nhánh Tự do khi có Ưu tiên hoặc Bỏ qua); không gọi khi cả 2 danh sách rỗng để giữ nguyên đường cũ.
    - Bỏ qua đối tượng `m` khi `petSkip[m.name]` đúng trong cả 2 vòng chọn (`best` của nhánh `->Tên`, và `bestPrio` / `bestOther` của nhánh Tự do).
    - **Ghi chú:** pet lọc theo tên (`KL3DUI.MyPetNames()`), chưa dùng cờ pet của `KL3D_ListMobs` (định dạng hiện tại `sid,x,y,hp,flag,tên`, `flag ~= 0` đang hiểu là chết).
  - **G2 — Chọn quái Ưu tiên theo hạng trong danh sách (`PrioRank`, dòng 1885–1891; `KL3DUI.FightStep`, dòng 1993–2034):**
    - Thêm hàm local `PrioRank(nameLower, tokens)` (chuẩn Lua 5.0.1, dùng `string.find(nameLower, t, 1, true)` cùng cách so khớp với `MatchAny`) trả chỉ số `i` (`1, 2, ...`) của token đầu tiên khớp, không khớp trả `nil`.
    - Nhánh Tự do: thêm `bestPrioRank`, chọn `bestPrio` theo hạng nhỏ nhất thắng; cùng hạng thì con gần nhất thắng (vẫn chỉ xét quái còn sống, trong `searchRad`, không bị Bỏ qua, không phải pet).
    - Tính `curRank = (hasPrio and curLow ~= "") and PrioRank(curLow, prioTok) or nil`, xoá biến thừa `curIsPrio`. Đổi điều kiện nhắm sang `bestPrio and (curRank == nil or bestPrioRank < curRank)` (cùng hạng không đổi để tránh giật khi đang đánh dở; giữ nguyên `Ready("prio", nowMs, 1500)` + `Mark`, `FightLog("prio", ...)`, `SetAutoTrain`, `__KL3D_OUT = "TRAIN"`, và thứ tự xét Ưu tiên trước `curIsIgn`).
- **Kiểm tra (Claude, 18/12/2026):**
  - Biên dịch `kl3d_ui_helpers.lua` bằng `LuaPlus.dll` của game (Lua 5.0.1, `luaL_loadbuffer` + `lua_pcall`): sạch.
  - Giả lập `FightStep`: 11/11 tình huống cũ (A, A2, B–H3) cho kết quả y như trước 46i; 9 tình huống mới đạt: pet gần nhất khi mục tiêu bị Bỏ qua → nhắm quái khác; chỉ còn pet → `TIM_QUAI`; pet trùng tên Ưu tiên → không nhắm; `->Tên` có Bỏ qua → không nhắm pet; Ưu tiên hạng 1 xa + hạng 2 gần → nhắm hạng 1; đang đánh hạng 2 → đổi sang hạng 1; đang đánh hạng 1 → không đổi sang con hạng 1 khác; cùng hạng → con gần nhất; giữ chờ 1,5 s giữa 2 lần đổi.
  - Chạy cùng bộ tình huống mới trên bản trước 46i: sai 8/9 (nhắm pet, nhắm hạng 2), xác nhận bộ thử bắt được lỗi.
  - Build GUI ra file riêng (không ghi đè `bin`): 0 lỗi.
  - Còn lại: chế độ `->Tên` khi `NpcFind` trả về pet mà tên pet chứa tên quái cần đánh (không qua vòng `ListMobs`) vẫn chưa lọc pet; để đợt sau.

### 46j. [SAFE-01 sửa] Báo nhầm MẤT KẾT NỐI khi đổi map (18/12/2026)
- **Hiện tượng (log 18/12 15:53–15:56):** Nhân vật chạy bình thường nhưng Auto báo `[BÁO ĐỘNG][...] MẤT KẾT NỐI` mỗi 40–60 s ngay trước dòng `Doi map:`, kèm nhiều dòng `L-Login [...] Nhân vật thoát khỏi game (rớt mạng?).` đúng lúc qua cổng / tải cảnh.
- **Nguyên nhân:** Khi chuyển cảnh, `snap.PlayerMySelfPtr` bằng 0 vài tick khiến `acc.CharName = "(Chọn NV)"`.
  - `MainForm.cs` (`TickCore`, khối kiểm tra `inGameNow` ngay trước `TickAccount`): `inGameNow == false` chỉ 1 tick đã gọi `NotifyDisconnected` ngay; tick sau vào lại map thì xoá `DisconnectAlarmed = false` ngay nên lần đổi map kế tiếp lại báo.
  - `GLogin.cs` (`TickPlaying`): `InGame(acc)` sai chỉ 1 tick đã `Say("... Nhân vật thoát khỏi game (rớt mạng?).")` và gọi `OnDisconnected` ngay.
- **Sửa:**
  - **`src/KL3DAuto.GUI/AccountContext.cs`:** Thêm `public DateTime NotInGameSince = DateTime.MinValue;` và `public DateTime InGameSince = DateTime.MinValue;` cạnh `DisconnectAlarmed`.
  - **`src/KL3DAuto.GUI/MainForm.cs` (`TickCore`, khối `inGameNow`):**
    - `inGameNow == true`: đặt `InGameSince = DateTime.Now` (nếu đang là `MinValue`), đặt `NotInGameSince = DateTime.MinValue`, `WasInGame = true`; chỉ xoá `DisconnectAlarmed = false` khi đã ở trong game liên tục `>= 60 s` (`(nowDt - acc.InGameSince).TotalSeconds >= 60.0`).
    - Nhánh tên đang đọc (`snap.PlayerMySelfPtr != IntPtr.Zero && acc.CharName == "(Đang đọc)"`): coi như vẫn trong game, bỏ qua tick đó (không đặt `NotInGameSince`, không cập nhật `InGameSince`/`WasInGame`).
    - `inGameNow == false` và `acc.WasInGame`: đặt `InGameSince = DateTime.MinValue`, ghi nhận `NotInGameSince = DateTime.Now` (nếu đang là `MinValue`), chỉ gọi `NotifyDisconnected(acc, cfg)` khi mất nhân vật liên tục `>= 20 s` (`(nowDt - acc.NotInGameSince).TotalSeconds >= 20.0`).
    - Giữ nguyên `NotifyDisconnected`, `GLoginOnDisconnected`, dòng `acc.DisconnectAlarmed = false` ở nhánh `Process.Kill` thất bại, và nhánh `TickCore` gỡ PID (game tắt hẳn vẫn báo mất kết nối ngay lập tức).
  - **`src/KL3DAuto.GUI/GLogin.cs` (`GLRun`, `BeginLogin`, `TickPlaying`, `EnterPlaying`):**
    - Thêm `public bool LostNotified;` vào `GLRun`.
    - Đặt `r.LostNotified = false` cùng chỗ đặt `r.LostSince = 0` (`TickPlaying` khi `InGame(acc)` đúng, `EnterPlaying`, `BeginLogin`); khi đang chờ xác nhận (`r.LostSince != 0`) mà vào lại game thì khôi phục trạng thái `"Đang chơi: " + acc.CharName` (khi `!r.PendingResume`).
    - Trong `TickPlaying` khi lạc khỏi game: chỉ đặt `r.LostSince = now` (chưa `Say` / chưa gọi `OnDisconnected`). Nếu tiến trình còn sống (`alive`) và chưa quá `20 s` (`unchecked(now - r.LostSince) < 20000`) thì đặt trạng thái `"Mất nhân vật, chờ xác nhận..."` và `return`. Khi đã quá `20 s` (hoặc `!alive` — game tắt hẳn thì báo ngay lập tức) và `!r.LostNotified`: đặt `r.LostNotified = true`, rồi mới `Say(...)` và gọi `OnDisconnected(...)`. Giữ nguyên đếm `RELOG_WAIT_MS` từ `r.LostSince` và logic `AutoRelog` / `Relogs`.
- **Cách kiểm tra:**
  - Build C# (`Build_Auto.bat`, .NET 4.0) 0 lỗi.
  - Qua cổng / đổi map bình thường (tải cảnh < 20 s): không báo `MẤT KẾT NỐI` và không ghi `L-Login [...] Nhân vật thoát khỏi game`; trạng thái L-Login trở lại `Đang chơi: ...` sau khi vào map.
  - Đăng xuất ra màn chọn nhân vật / rớt mạng thật > 20 s: báo `MẤT KẾT NỐI` và `L-Login` đúng 1 lần sau 20 s; vào lại game ổn định >= 60 s mới reset cờ `DisconnectAlarmed`.
  - Tắt hẳn cửa sổ game (`Process` thoát): nhánh `TickCore` gỡ PID và nhánh `!alive` của `GLogin` vẫn báo ngay lập tức.
  - (Chưa chạy build / thử trong game do phạm vi brief chỉ đọc/tìm/sửa file.)
- **Kiểm tra (Claude, 18/12/2026):** review diff đúng brief; build GUI ra file riêng (không ghi đè `bin` vì Auto đang mở): 0 lỗi. Cần chạy `Build_Auto.bat` sau khi tắt Auto, rồi thử qua cổng trong game.

### 46k. [MENU-01] Menu chuột phải trên danh sách nhân vật (`SUA_LOI/2026-12-18_SPEC_MENU01_CHUOT_PHAI_DANH_SACH_NHAN_VAT.md`, 18/12/2026)
- **Phạm vi:** Thêm `ContextMenuStrip` cho `_lvChars` gồm đúng 6 nhóm chức năng trong spec (Hiện game / Ẩn game, Đưa ra giữa màn hình, Lên ngựa / Xuống ngựa, Xuất pet / Thu pet, Mời vào đội của ►, Thoát + đăng nhập lại); không thêm ô cấu hình hay lưu gì vào profile.
- **Sửa:**
  - **`src/KL3DAuto.Gui/AccountContext.cs`:** Thêm `public int ManualExitAt = 0;` (thời điểm `TickCount` lúc người dùng chọn "Thoát + đăng nhập lại").
  - **`lua/kl3d_ui_helpers.lua`:**
    - Thêm `KL3DUI.MenuPet(mode, idx)` (sau `KL3DUI.RecallPet`): kiểm tra `PetCount()` (`KHONG_CO_PET` khi 0), `mode == 1` kiểm tra chết rồi gọi `KL3DUI.EnsurePet(target, 0)` (vượt biên về pet 0), `mode == 0` gọi `KL3DUI.RecallPet()`.
    - Thêm `KL3DUI.MenuMount(want)` (sau `KL3DUI.ToggleMount`, đúng spec 3.3): kiểm tra chết (`BO_QUA|dang chet`), trạng thái cưỡi hiện tại (`BO_QUA|da cuoi` / `BO_QUA|dang di bo`), gọi `KL3DUI.ToggleMount()`, dự phòng `GAutoAdapter.DispelRide()` khi `want == 0`.
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - Khai báo thêm `[DllImport("user32.dll")] IsIconic` (các hàm `ShowWindow`, `GetWindowRect`, `SetWindowPos`, `SetForegroundWindow`, `RECT`, `SWP_NOSIZE`, `SWP_NOZORDER` đã có sẵn).
    - Thêm `GetSelectedAccounts()` (không lấy tất cả khi rỗng; `ToggleSelectedGames` dùng lại + giữ dự phòng `_accounts` cho `Ctrl+PageDown`) và `IsAccountReadyForLua(acc)`.
    - Dựng `_lvMenu` (`BuildCharContextMenu`, `ShowItemToolTips = true`), mở thủ công bằng `_lvMenu.Show(_lvChars, e.Location)` trong `_lvChars.MouseUp` (không gán `_lvChars.ContextMenuStrip` để chỗ trống không mở). Xử lý chuột phải trong `MouseDown`/`MouseUp` qua `HitTest`: dòng chưa chọn thì chọn riêng dòng đó; dòng đã chọn thì giữ nhóm; giữ nguyên `_lvDblClickGuard` và nháy đúp.
    - `OnCharMenuOpening`: làm mờ nhóm cửa sổ khi không có `WindowHandle`, làm mờ nhóm ngựa/pet/mời đội khi không dòng nào nạp Core + `UiHelperBootstrapped`, làm mờ "Thoát + đăng nhập lại" khi không có dòng nào bật Tự đăng nhập lại trong `_glogin` (tooltip `"Cần profile G-Login bật Tự đăng nhập lại"`), dựng lại submenu "Mời vào đội của" (trống hiện mục mờ `"(không có nhân vật khác)"`).
    - Thực thi từng lệnh: `MenuShowHideGame`, `MenuCenterGames` (hiện nếu đang ẩn, `IsIconic` → `ShowWindow(hwnd, 9)`, căn giữa `Screen.FromHandle(hwnd).WorkingArea`, `SetWindowPos`, `SetForegroundWindow`), `MenuMount` (lên ngựa OK log thêm cảnh báo niệm ~2,5 s), `MenuPet` (đọc `GetPetIdx(acc.Settings, _cboXuatPet, acc)` của chính `acc`, "Không xuất" dùng pet 0; thu pet khi `XuatPet >= 0` log nhắc sẽ xuất lại), `MenuInviteToTeam` (gửi `InviteTeam` cách nhau 300 ms bằng `System.Windows.Forms.Timer` dừng + `Dispose` khi hết, không `Thread.Sleep`), `MenuExitAndRelog` (hộp xác nhận `MessageBox` Yes/No với số dòng hợp lệ, bỏ qua + log dòng chưa sẵn sàng / chưa bật G-Login, đặt `ManualExitAt` trước khi gọi `KL3DUI.ExitToServer()`, không đụng `IdleExitRequestedAt` và `_idleExitCount`).
    - `NotifyDisconnected`: chặn `RaiseAlarm` trong 3 phút (`(uint)unchecked(Environment.TickCount - acc.ManualExitAt) < 180000u`), vẫn đặt `DisconnectAlarmed = true` và ghi log `[Menu][tên] đang thoát theo lệnh, bỏ qua báo mất kết nối`.
    - Nối hướng dẫn chuột phải vào tooltip `_lvChars`.
- **Cách kiểm tra:**
  - Biên dịch `lua/kl3d_ui_helpers.lua` bằng `luac` (LuaPlus 5.0.1 / 5.0.3) và giả lập 6 ca `KL3DUI.MenuMount`.
  - Build GUI (.NET 4.0 `csc v4.0.30319`) ra file riêng: 0 lỗi, không cảnh báo mới.
  - Thử trong game: chuột phải dòng chưa chọn / đã chọn / chỗ trống; từng mục menu; `ManualExitAt` chặn báo mất kết nối trong 3 phút rồi tự hết.
  - (Chưa chạy build / biên dịch Lua / thử trong game do phạm vi brief chỉ đọc/tìm/sửa file.)
- **Kiểm tra (Claude, 18/12/2026):** xem `SUA_LOI/2026-12-18_REVIEW_MENU01.md`: Lua biên dịch sạch bằng LuaPlus.dll, giả lập 6 ca MenuMount đạt, build GUI ra file riêng 0 lỗi, không cảnh báo mới. Cần tắt Auto, chạy `Build_Auto.bat`, thử trong game.

### 46l. [TEAM] Sửa mời đội: dùng Friend:InviteTeam / Target:SendTeamRequest (`SUA_LOI/2026-12-18_REVIEW_46L_MOI_DOI.md`, 18/12/2026)
- **Nguyên nhân:** Hàm toàn cục `InviteTeam` và `GetCurrentSelectName` không tồn tại trong `KL3DClient.exe`; trong game Kiếm Long, mời tổ đội theo tên là phương thức `Friend:InviteTeam(name)` (dự phòng `Target:SendTeamRequest(name)`), còn mời mục tiêu đang chọn là `Target:SendTeamRequest()`. Cả 3 chỗ gọi cũ (menu chuột phải 46k `MenuInviteToTeam`, nút `Mời đội` ở thanh nhanh, và `KL3DUI.RunTeamHelper` mục 3) đều dùng sai hàm toàn cục `InviteTeam`.
- **Hàm mới (`lua/kl3d_ui_helpers.lua:2209-2268`):**
  - Thêm `KL3DUI.InviteToTeam(name)` đặt ngay trước `KL3DUI.RunTeamHelper` (chuẩn Lua 5.0.1, mọi kiểm tra thuộc tính và lời gọi đều bọc `pcall`, không dùng `Target:SendTeamApply`, `InviteTeam`, `GetCurrentSelectName`):
    - Có tên (sau `Trim`): thử `Friend:InviteTeam(name)` → `"OK|Friend:InviteTeam"`; dự phòng `Target:SendTeamRequest(name)` → `"OK|Target:SendTeamRequest"`; thất bại → `"LOI|khong co Friend:InviteTeam/Target:SendTeamRequest"` (kèm thông báo lỗi ngắn qua `SafeStr` nếu `pcall` lỗi).
    - Tên rỗng / `nil`: gọi `Target:SendTeamRequest()` (mời mục tiêu đang chọn) → `"OK|Target:SendTeamRequest(muc tieu)"`; thất bại → `"LOI|khong co Target:SendTeamRequest"` (kèm lỗi ngắn nếu `pcall` lỗi).
    - Luôn gán `__KL3D_OUT = kq` và `return kq`.
- **3 chỗ sửa:**
  1. **`lua/kl3d_ui_helpers.lua:2345-2362` (`KL3DUI.RunTeamHelper` mục 3):** đổi điều kiện `type(InviteTeam) == "function"` thành `KL3DUI.InviteToTeam ~= nil` và thay `pcall(InviteTeam, rawName)` bằng `KL3DUI.InviteToTeam(rawName)`.
  2. **`src/KL3DAuto.Gui/MainForm.cs:6503-6518` (`MenuInviteToTeam`):** đổi chuỗi Lua gửi qua `QueryLua` sang `"if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam(" + LuaStr(target.CharName) + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end"`; kết quả rỗng trả `"LOI|khong co ket qua"` (không mặc định `"OK"`); giữ nguyên log `[Menu][L] Mời vào đội (R) => <kq>` và Timer 300 ms.
  3. **`src/KL3DAuto.Gui/MainForm.cs:518-540` (nút `Mời đội` thanh nhanh):** kiểm tra `IsAccountReadyForLua(ActiveAccount)` (chưa sẵn sàng thì `LogT("Mời đội: chưa chọn nhân vật / chưa nạp Core")`), gọi `QueryLua("if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam('') else __KL3D_OUT='LOI|chua nap KL3DUI' end")` bọc `try/catch` (rỗng → `"LOI|khong co ket qua"`), ghi `LogT("Mời đội (mục tiêu đang chọn) => " + kq)`; cập nhật tooltip và chú thích cho đúng.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 và C# .NET 4.0 (không đụng `bin/`, không chạy lệnh terminal theo yêu cầu brief). Chờ build & kiểm thử trong game.
- **Kiểm tra (Claude, 18/12/2026):** Lua biên dịch sạch bằng LuaPlus.dll; giả lập 9 ca `InviteToTeam` + giả lập cũ đạt; build GUI ra file riêng 0 lỗi, không cảnh báo mới. Chi tiết: `SUA_LOI/2026-12-18_REVIEW_46L_MOI_DOI.md`.

### 46m. [TEAM] Tự đồng ý lời mời đội từ nhân vật trong Auto (`SUA_LOI/2026-12-18_REVIEW_46M_TU_DONG_Y_DOI.md`, 18/12/2026)
- **Mục tiêu:** Khi nhân vật trong cùng Auto mời tổ đội (46l), nhân vật được mời tự động đồng ý (kể cả khi đang Tạm dừng hoặc tắt "tự động đồng ý tổ đội" trong game); người lạ thì bỏ qua hoàn toàn (không đồng ý, không từ chối). Độc lập với ô "Đồng ý lời mời" cũ và `RunTeamHelper`.
- **Lua (`lua/kl3d_ui_helpers.lua:2270-2352`):**
  - Thêm `KL3DUI.AutoAcceptTeam(allowCsv, nowMs)` ngay sau `KL3DUI.InviteToTeam` (chuẩn Lua 5.0.1, toàn bộ thân bọc `pcall`, luôn gán `__KL3D_OUT` và `return`):
    - Kiểm tra `Player`, `DataPool`, `Player.AgreeJoinTeam`, `DataPool.GetInviteTeamCount`, `DataPool.GetInviteTeamMemberInfo` trong `pcall`; thiếu → `"LOI|thieu ham <danh sách>"`.
    - Đang chết (`KL3DUI.IsDead()`) → `"BO_QUA|dang chet"`; đã có đội (`DataPool:GetTeamMemberCount() > 0`) → `"BO_QUA|da co doi"`.
    - Đọc `DataPool:GetInviteTeamCount()` (lỗi → `"LOI|GetInviteTeamCount"`, `<= 0` → `"KHONG_CO"`).
    - Tách `allowCsv` theo dấu `,` bằng `string.find(..., ",", p, true)`, `Trim` từng tên, so khớp NGUYÊN tên phân biệt hoa thường (không dùng `GL`/`MatchAny`).
    - Duyệt tối đa 10 lời mời (`i = 0..lim-1`), đọc `DataPool:GetInviteTeamMemberInfo(i, 0)`: gặp tên trong `allow` thì gọi `Player:AgreeJoinTeam(i)` và dừng ở lời mời khớp đầu tiên (`"OK|" .. nm` hoặc `"LOI|AgreeJoinTeam"`). Không khớp → `"BO_QUA|nguoi la:" .. (firstName or "?")` (không gọi `RejectJoinTeam`).
- **GUI (`src/KL3DAuto.Gui/AccountContext.cs`, `src/KL3DAuto.Gui/MainForm.cs`):**
  - `AccountContext.cs:90-93`: thêm `TeamAcceptAt`, `TeamStrangerLogged`, `TeamAcceptErrAt`.
  - `MainForm.cs:67, 1612-1631`: thêm ô `_cboxPTAccAuto` (`"Tự đồng ý mời đội từ acc trong Auto"`, `Checked = true`) ở CUỐI nhóm `"Hỗ trợ tổ đội"` (tăng chiều cao nhóm 92 → 114, không lệch thứ tự ô `.ini` cũ) kèm tooltip.
  - `MainForm.cs:3634, 3726, 3958`: thêm `PTAccAuto` vào `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict` (`GetB(map, _cboxPTAccAuto, true)`); giữ mặc định bật cho cả hồ sơ `.ini` cũ thiếu khoá (nhờ `_defaults["ui.cboxPTAccAuto"] = "1"` khi `CaptureDefaults()` và `LoadSettings()` khởi tạo `prof` từ `_defaults`). Reset 3 trường runtime khi `SwitchProfile` (`MainForm.cs:2790-2792`).
  - `MainForm.cs:4469-4514` (`TickAccount`, ngay trước `if (!acc.IsAutoEnabled)`): gọi `KL3DUI.AutoAcceptTeam` mỗi >= 1 s khi `cfg.PTAccAuto` bật, còn sống, đã nạp Core + `UiHelperBootstrapped`, đang trong game, có ít nhất 1 nhân vật khác trong Auto (`GetSamePcOtherNames(acc)`). Log `"OK|..."` (`[Đội][tên] đã đồng ý vào đội của ...`), log `"BO_QUA|nguoi la:X"` 1 lần cho mỗi `X` (`TeamStrangerLogged`), log `"LOI|..."` tối đa 1 lần / 5 phút (`TeamAcceptErrAt`); không log `KHONG_CO`, `BO_QUA|da co doi`, `BO_QUA|dang chet`.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 và C# .NET 4.0 (không đụng `bin/`, không chạy lệnh terminal theo yêu cầu brief). Chờ build & kiểm thử trong game.
- **Kiểm tra (Claude, 18/12/2026):** Lua biên dịch sạch bằng LuaPlus.dll; giả lập 11 ca `AutoAcceptTeam` + giả lập cũ đạt; build GUI ra file riêng 0 lỗi, không cảnh báo mới. Chi tiết: `SUA_LOI/2026-12-18_REVIEW_46M_TU_DONG_Y_DOI.md`.

### 46n. [Q12] Q3 Tô Châu tự nhặt bọc và ra khỏi phó bản sau khi giết boss (`SUA_LOI/2026-12-18_SPEC_46N_Q3_TU_RA_MAP.md`, 18/12/2026)
- **Mục tiêu:** Khi ô Q3 đang tích và nhân vật ở phó bản Q3 (scene 80) với Q3 đã ở trạng thái XONG (`m.done`), tự nhặt bọc (nếu có) rồi chạy ra cổng `(10,21)` về Tô Châu để tiếp tục vòng trả/nhận Q tự động, không phải chạy ra bằng tay. Không đụng `StepDemo`, Q1/Q2, GUI.
- **Sửa (`lua/modules/mod_q12_to_chau.lua`):**
  - Thêm hàm local `CountLootBoxesInRadius(ui, rad)` (dòng 540–561) đọc `KL3D_ListTrippers()` (bọc `pcall`, kiểm tra `type`), đếm các bọc loại `I` trong bán kính `C.BanKinh` (thiếu `KL3D_ListTrippers` thì trả 0).
  - Thêm hàm local `StepQ3RaPhoBan(st, nowMs)` (dòng 563–683, đặt trước `StepNhanTra`), chuẩn Lua 5.0.1:
    - Chỉ chạy khi `C.Q3` bật, `U().GetScene() == 80`, và `FindMissionFor(Q.ReadMissions(), "Q3")` có `m.done == true`; ngược lại xoá `st.q3pb = nil` và trả `nil` để B0 xử lý như cũ.
    - Nhân vật chết (`ui.IsDead()`) → trả `"Q12_Q3_PB_CHET"`, không làm gì.
    - Lưu trạng thái trong `st.q3pb = { at, phase, noBox, lastBoxAt, raAt, arriveAt, fails, nudge }`.
    - **Phase `NHAT`:** log `"Q3 xong trong phó bản tại (x,y), nhặt bọc rồi ra cổng (10,21)."`; chờ ít nhất 3 s từ lúc thấy XONG; còn bọc trong bán kính `C.BanKinh` thì gọi `KL3DUI.LootBoxStep(C.BanKinh, nowMs)` và `KL3DUI.PickAll()` (bọc `pcall`); hết bọc 2 lần kiểm liên tiếp cách nhau `>= 1 s` hoặc quá 20 s thì log `"Q3 nhặt bọc xong / hết 20 s, đi ra cổng."`, gọi `KL3DUI.SetAutoTrain(false)` một lần và chuyển sang phase `RA`. Trả `"Q12_Q3_PB_NHAT"`.
    - **Phase `RA`:** di chuyển bằng `GAutoAdapter.MoveTo(x, y, 80, nowMs, 1)` tới `(10,21)`; tới nơi (`"ARRIVED"`) mà sau 8 s vẫn ở scene 80 thì tăng `fails`, log `"Q3 tới cổng nhưng chưa ra (lần n/3), thử lại."` và bật `nudge = true` để đi ra `(11,28)` trước rồi quay lại `(10,21)`. Hỏng 3 lần hoặc quá 2 phút từ lúc bắt đầu ra → log rõ vị trí hiện tại và gọi `Stop("Q3_KHONG_RA_DUOC_PB")`. Trả `"Q12_Q3_PB_RA"`.
  - **`StepNhanTra` B0 (dòng 701–724):**
    - Trong `if not inToChau then` (ngay sau `st.q = nil st.pending = nil st.activeOp = nil`): gọi `StepQ3RaPhoBan(st, nowMs)`, nếu khác `nil` thì đặt `st.nextCheckAt = 0` và trả kết quả (không bị `SetIdleWait` chặn tick).
    - Khi đã ở Tô Châu (`inToChau`) mà `st.q3pb ~= nil`: log `"Q3 đã ra khỏi phó bản, về Tô Châu."`, xoá `st.q3pb = nil` và `st.nextCheckAt = 0` để B1/B2 chạy ngay.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 và đối chiếu đầy đủ các nhánh spec 3.1–3.6 (không chạy lệnh terminal theo yêu cầu brief). Chờ biên dịch `LuaPlus.dll`, chạy giả lập 9 ca mục 4 spec và thử trong game.
- Sửa review: không xoá trạng thái ra phó bản khi đang đổi map, để log 'đã ra khỏi phó bản' hiện đúng.
- Kiểm tra (Claude, 18/12): luac LuaPlus.dll sạch; giả lập 11 ca (Q3 đang làm đứng chờ; <3 s chờ; có bọc thì nhặt; hết bọc ra cổng 10,21 và tắt auto đánh 1 lần; đang tải map giữ trạng thái; về Tô Châu log và xoá; không bọc ra sau ~4 s; bọc kẹt ra lúc 20 s; tới cổng không ra 3 lần dừng ở 30 s; không tới được dừng ở 124 s; chết không làm gì; ô Q3 tắt không ra) đều đạt; giả lập cũ 46i-46m đạt; build GUI file riêng 0 lỗi (không đổi C#).

### 46o. [KMNH] Tự dùng Kinh Mạch Nghịch Hành (Tinh Túc: kỹ năng 447, chỉ dùng khi ở Thủy Độn) (`SUA_LOI/2026-12-18_SPEC_46O_KINH_MACH_NGHICH_HANH.md` mục 6, 18/12/2026)
- **Mục tiêu:** Mục tùy chọn dùng chung trên menu `Thiết lập > Kinh Mạch Nghịch Hành (Tinh Túc)` (mặc định TẮT); khi bật và nhân vật có kỹ năng 447, tự dùng 447 đổi máu lấy khí ở ngưỡng cố định khí `< 70%` và máu `> 70%` (ưu tiên trước tự ăn bình khí). **Không bao giờ bấm Thủy Độn (446)**; nhân vật không phải Tinh Túc (chưa học 447) hoặc không ở Thủy Độn thì không có tác dụng.
- **Sửa:**
  - **`lua/gauto_adapter.lua:247-260`:** Thêm hàm public `GAutoAdapter.BuffList()` ngay sau `GAutoAdapter.DispelRide()`, dùng `BuffGuarded` + `BuffCount` + `BuffText` sẵn có, trả `{ { tip = ..., icon = ... }, ... }` hoặc `nil` nếu đọc buff bị tắt.
  - **`lua/kl3d_ui_helpers.lua:1393-1568`:** Thêm `KL3DUI.KMNHStep(mpBelow, hpAbove, nowMs)` ngay sau `KL3DUI.CastBuffKey`, trạng thái phiên trong `KL3DUI._kmnh`, toàn bộ thân bọc `pcall` (lỗi trả `"KMNH_LOI|..."`), chuẩn Lua 5.0.1:
    - Hàm local `HasSkillDefId(skillId)` duyệt `EnumAction(i, "skill")` theo `GetDefineID()` không gọi `DoAction`, cache 60 s (`KmnhHasSkill`).
    - Bỏ qua (`""`) khi chết, mở hội thoại NPC, cưỡi ngựa, `MpPct() <= 0`, `MpPct() >= mpBelow`, hoặc `HpPct() <= hpAbove`.
    - Chưa học 447: trả `""` im lặng, cache 60 s rồi kiểm lại (không tắt vĩnh viễn).
    - Không bao giờ gọi `FindAndCastSkill` với 446, bỏ toàn bộ học icon / `tdUntil` / `THIEU_446`.
    - Đọc buff qua `GAutoAdapter.BuffList()`: lần đầu đọc được buff có phần tử mỗi phiên trả 1 lần `"KMNH_BUFF|<icon>|<tip 40 ký tự>; ..."` để GUI log; nhận biết Thủy Độn qua tooltip chứa `"thủy độn"` / `"thuy don"`.
    - Đọc được buff và có Thủy Độn: bấm 447 qua `FindAndCastSkill(nil, 447, nil, nowMs)` khi `Ready("kmnh", nowMs, 1500)`, trả `"KMNH_DUNG|khi=x%"`.
    - Không đọc được buff hoặc không thấy chữ Thủy Độn: vẫn thử bấm 447 nhưng có chặn 2 lần liên tiếp khí không tăng → nghỉ 30 s (`restUntil = now + 30000`), trả `"KMNH_KHI_KHONG_TANG"` tối đa 1 lần / 10 phút mỗi nhân vật (`noIncLogAt`, các lần khác trả `""`).
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - Khai báo `_mKMNH` cùng dòng các field menu (dòng 32) và hằng `KMNH_KHI = 70`, `KMNH_MAU = 70` (dòng 33–34); gỡ bỏ toàn bộ ô/nhãn/cấu hình theo nhân vật (`_cboxKMNH`, `_numKMNHKhi`, `_numKMNHMau`, `grpPet` trở về như cũ).
    - `BuildMenu` (dòng 344–353): thêm `_mKMNH = new ToolStripMenuItem("Kinh Mạch Nghịch Hành (Tinh Túc)") { CheckOnClick = true }` (mặc định không tích, `ToolTipText` theo mục 6 spec) vào menu `Thiết lập` ngay sau `_mAutoConfirmScene` và trước `ToolStripSeparator`.
    - Lưu/nạp chung & dirty: thêm `_mKMNH` vào mảng `HookSettingEvents` (dòng 2202); lưu `menu.kmnh=` cạnh `menu.confirm=` trong `SaveSettings` (dòng 2841); đọc lại `menu.kmnh` cạnh `menu.confirm` trong `LoadSettings` (dòng 2941).
    - Tick (`TickAccount`, ngay trước khối `1. Tự ăn máu / mana / máu pet`, dòng 4568–4596): kiểm `_mKMNH.Checked && (_tickCount % 3 == 0)`, đảm bảo nạp `AutoLua` nếu chưa nạp, gọi `KL3DUI.KMNHStep(KMNH_KHI, KMNH_MAU, now)` qua `QueryLua`, bỏ qua kết quả rỗng hoặc `"KMNH_CHUA_TINH_TUC"`, log `[KMNH][tên] ...` cho `KMNH_DUNG`, `KMNH_KHI_KHONG_TANG`, `KMNH_BUFF|...`, `KMNH_LOI|...` (đã bỏ thông báo bật Thủy Độn / thiếu 446).
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 và C# .NET 4.0 (không chạy lệnh terminal theo yêu cầu brief). Chờ biên dịch `luac`, chạy giả lập theo mục 6 và build GUI.
- Kiểm tra (Claude, 18/12): luac LuaPlus.dll sạch (kl3d_ui_helpers.lua, gauto_adapter.lua); giả lập KMNHStep: đang Thủy Độn -> log buff 1 lần rồi bấm 447; khí đủ / máu thấp / chết / cưỡi ngựa -> không làm; không đọc được buff, khí không tăng 2 lần -> nghỉ 30 s, log 1 lần / 10 phút; chưa học 447 -> im lặng; khí tăng -> bấm tiếp tới 70%; không ca nào bấm 446. Giả lập cũ 46i-46n đạt. Build GUI file riêng 0 lỗi, không cảnh báo mới. Ô trong nhóm Phục hồi của bản đầu đã gỡ hết.

### 46p. [SM-02] Q Sư Môn bản chính thức (`SUA_LOI/2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md`, 19/12/2026)
- **Mục tiêu:** Nâng cấp `mod_su_mon.lua` từ bản demo SM-1 lên bản chính thức SM-02 đối chiếu iAuto (`Class106.method_428`) và script server gốc (`event_shimen_*.lua` 229000–229008).
- **Sửa:**
  - **`lua/modules/kl_quest.lua`:**
    - `KLQuest.ReadMissions`: đọc thêm `v1, v2, v5, v6, v7` từ `DataPool:GetPlayerMission_Variable(i, n)` trong `pcall` (mặc định `-1`), giữ nguyên các trường cũ (`idx, name, memo, id, done, fail`).
    - Thêm `KLQuest.AllAims(memo)` trả mọi `_INFOAIM` dạng `{ { x, y, scene, name }, ... }` bằng vòng lặp `string.find` với vị trí bắt đầu (không dùng `gmatch`).
  - **`lua/modules/mod_q_bang.lua`:**
    - Chỉ thêm bí danh công khai `ModQBang._BuyBooth = BuyBooth` và `ModQBang._BoothOpen = BoothOpen` ngay sau định nghĩa; không đổi hành vi Q bang.
  - **`lua/modules/mod_su_mon.lua`:**
    - Viết lại theo đặc tả SM-02 (4.1–4.5), dán bảng `ModSuMon.SECT` mục 6 (9 phái, khớp `KLQuest.MENPAI_MAP`). Giữ `ModSuMon.Config/State/Mem/Step/Reset/GIVER`, cập nhật `ModSuMon.VER = "SM-02 (19/12)"`, tiền tố trạng thái `SM_`, `Stop()` trả `SM_DUNG_<lý do>`.
    - Nhận diện Q (`FindSM`): theo `SECT[mp].script`, dự phòng `229000..229008`, dự phòng tên `"Nhiệm vụ Sư Môn"`; bỏ `Mem.misId`.
    - Đếm vòng theo ngày trong `ModSuMon.Mem` (`os.date("%Y%m%d")` khi có `os.date`), giới hạn theo `C.SoVong`.
    - Nhận Q: ưu tiên `o.script == sectInfo.script`; bắt từ chối `"60 lần"` (`Stop("HET_LUOT_NGAY")`) và `"15 phút"` (`SM_CHO_15_PHUT`, thử lại mỗi 60 s tối đa 16 phút) qua cả chữ hộp thoại (`ModQBang._ReadQuestWindowText`) lẫn `KL3DUI.HasRecentSysMsg`.
    - Ưu tiên Core.dll (quy tắc 1): hủy Q bằng `KL3DUI.MissionAbandon` (dự phòng UI); mua shop dùng chung `ModQBang._BuyBooth` (Core `KL3D_ShopBuy`); bấm dòng NPC thử `KL3DUI.EventRequest(npc.sid, script, opt)` lần đầu (lưu `ModSuMon.Mem.coreEvt`), sau 1,5 s không đổi hộp thoại/sổ Q thì chuyển sang `QuestFrameOptionClicked`. Nhận/Tiếp/Trả giữ `QuestFrameAcceptClicked`/`QuestFrameMissionContinue`/`QuestFrameMissionComplete` do Core `MissionAccept/Submit` chưa từng chạy thật.
    - Xử lý đủ 9 loại Q theo `Variable(i, 1)` (dự phòng từ khoá memo như iAuto khi `v1 <= 0`): (1) Tìm vật/mua shop, (2) Đưa thư lọc NPC chuyển cảnh/NPC giao Q, (3) Dùng vật phẩm tại vùng (Thiên Sơn tự chọn theo món trong túi), (4) Phó bản phái (hủy Q phó bản sau khi xong), (5) Bắt thú (mặc định tắt → hủy Q; bật thì thử nghiệm scene 112 + kỹ năng 1), (6) Thu thập 5 món (ánh xạ quái Nga My + quay 4 tâm vùng, giới hạn 20 phút), (7) Khai quang, (8) Phó bản phái khác, (9) Diệt quái, kèm nhánh (0) `"có thể dùng kỹ năng"` (`đồng môn tương trợ` cấp ≥ 150 hoặc hủy/dừng) và toạ độ đặc biệt `#{GGSM_160624_10}`, `#{THSM_190727_1}`, `(183,231,0)`.
    - Hủy Q (`AbandonSM`) và Q thất bại (`m.fail`) tự chuyển sang chờ 15 phút nhận lại thay vì dừng.
    - Trả Q: xác nhận Q rời sổ mới tăng vòng; xử lý `MissionReply_Env` cho Q pet (`Exchange:AddPet` + `MissionReply_Accept_Clicked`, duyệt an toàn `0..PetCount()-1`) và Q trang bị (log `"cần đặt trang bị bằng tay"`, `Stop("TRA_CAN_DAT_DO")`).
    - Log `[SM] Q mới loại=<n> script=<s> v2=<> v5=<> v6=<> v7=<> memo=<memo>` cho mỗi Q mới để hiệu chỉnh tiếp từ log thật.
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - Đổi nhãn `"Quest Sư Môn (demo)"` → `"Quest Sư Môn"`, mở rộng dòng 2 (`Parent.Height = 48`, `y += 24`, bật `AutoScroll = true` cho tab Nhiệm vụ để không cắt hàng Q Bang hội ở cuối).
    - Thêm cuối nhóm cha của `_cboxQSM`: `_numSMSoVong` (0–60, mặc định 0), `_cboxSMTuMua` (mặc định bật), `_cboxSMBatThu` (mặc định tắt), `_cboxSMHuy` (mặc định bật) kèm tooltip.
    - Thêm `QSMSoVong`, `QSMTuMua`, `QSMBatThu`, `QSMHuy` vào `AccountRuntimeConfig`, `ReadConfigFromUi`, `ReadConfigFromDict`, và đẩy xuống Lua `ModSuMon.Config.SoVong/TuMua/BatThu/Huy`.
    - `StopQuestBox` thêm tham số tuỳ chọn `isDoneDay = false`; `SM_DUNG_HET_LUOT_NGAY` và `SM_DUNG_DU_VONG` log là `"xong ngày"`, không báo lỗi.
  - **`SUA_LOI/README.md`:** Thêm 1 dòng mục lục cho file spec SM-02.
- **Chưa xác nhận trong game (mục 7 spec):**
  - Core `KL3D_EventRequest` (tự rơi về `QuestFrameOptionClicked` nếu không đổi hộp thoại/sổ Q sau 1,5 s).
  - Kỹ năng bắt thú DefineID `1` và tên dòng hội thoại Vân Hàm Nhi `(183,155,0)` vào Huyền Vũ Đảo (`scene 112`).
  - Tên quái thu thập (loại 6) ở các phái ngoài Nga My.
  - Khung trả Q `MissionReply_Env` (`Exchange:AddPet` / `MissionReply_Accept_Clicked`) và mã `v1, v2, v5, v6, v7` thật trên Kiếm Long.
  - Chưa chạy biên dịch Lua 5.0.1 / build GUI / thử trong game (brief yêu cầu không chạy lệnh terminal).

### 46q. [SM-02b] Sư Môn: sửa SEH 0xE06D7363 và nhầm hộp thoại Dịch trạm (19/12/2026)
- **Nguyên nhân:** (A) Hộp thoại Dịch trạm (script `990010`) do code đi đường mở bị `KLQuest.TalkAt` trả `"OPEN"` ngay nên `Accept` nhầm là NPC giao Q và đóng hộp; (B) `ReadDialogText` gọi `ModQBang._ReadQuestWindowText` (gọi `DataPool:GetMissionInfo_Text()` không tham số) gây C++ SEH `0xE06D7363` ngoài `pcall`.
- **Sửa:**
  - **`lua/modules/mod_su_mon.lua`:**
    - `ReadDialogText`: bỏ hẳn lời gọi `ModQBang._ReadQuestWindowText`, chỉ trả `Q.OptionsText()` (kèm ghi chú 1 dòng lý do SEH `0xE06D7363`, 19/12; không gọi bất kỳ `GetMissionInfo_*` nào).
    - Thêm `SafeTalk(x, y, scene, nameUtf8OrRaw, raw, nowMs, key, near)`: khi `U().NpcDialogOpen()` mà khác `scene` hoặc cách `(x, y)` hơn `(near or 6) + 2` → trả `"HOP_KHAC"`, không đóng hộp; ngược lại gọi `Q.TalkAtRaw` (`raw = true`) hoặc `Q.TalkAt` (`raw = false`). Thay toàn bộ chỗ gọi `Q.TalkAt` / `Q.TalkAtRaw` trong file (`TalkGiver`, `WorkType1`, `WorkType2`, `WorkFuBen`, `WorkType5` — tổng cộng 5 chỗ, `TalkGiver` chính là dòng ~501).
    - `TalkGiver`: khi `"OPEN"` mà không có dòng `o.script == sectScript` và có dòng `o.script == 990010` → trả `"HOP_KHAC", nil`, không đóng hộp, không tính lần nhận hụt / trả hụt. Các nhánh `r ~= "OPEN"` giữ nguyên `SM_NHAN_<r>` / `SM_TRA_<r>`.
    - Đếm vòng/ngày theo nhân vật: thêm `CharKey()` (`pcall(function() return Player:GetName() end)`, rỗng/lỗi dùng `"?"`) và `CharRec()`; `SyncDay` / `CurrentRounds` / `AddRound` lưu ở `ModSuMon.Mem.byChar[ten] = { day = ..., rounds = ... }` thay cho `Mem.day` / `Mem.dayRounds` dùng chung.
  - **`src/KL3DAuto.Gui/MainForm.cs`:** thêm `"SM_CHO_15_PHUT"` vào `IdleWhitelistPrefixes`.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 và C# .NET 4.0 (không chạy lệnh terminal theo yêu cầu brief). Chờ biên dịch / build và thử lại trong game.

### 46r. [SM-02c] Dịch trạm: cạnh "Quay về môn phái" (990010/1000) về thẳng môn phái của mình (19/12/2026)
- **Mục tiêu:** Log Sandy 19/12 16:12 (Tô Châu, Lý Thừa Phong) có dòng cấp 1 `1:990010,1000 Quay về môn phái` và `7:990010,1011 Đi đến các môn phái`. Thêm cạnh ưu tiên đi thẳng về môn phái của mình từ 3 thành chính bằng opt `1000` (không qua menu `"Đi đến các môn phái"`).
- **Sửa (`lua/gauto_adapter.lua`):**
  - `GAutoAdapter.GetEdges()`: lấy `my = KLQuest.MySectMap()` (gọi trong `pcall`, kiểm tra `KLQuest` tồn tại) khi `useDT` bật; nối `"MV" .. tostring(my or "")` vào khoá cache cạnh `key` để đổi nhân vật tự tạo lại cạnh.
  - Trong khối `if useDT then` thứ hai (trước vòng tạo cạnh `mp sc>b` / `mp b>sc`): nếu `my` và `GAutoAdapter.MON_PHAI[my]`, với mỗi thành `b` trong `DICH_TRAM`, nếu không `GAutoAdapter._dt.bad["mv" .. b .. ">" .. my]`, thêm cạnh `gatetype = "mp"`, `destName = "Quay về môn phái"`, `dtOpt = 1000`, `label = "Dich tram -> ve mon phai"`, `badKey = "mv" .. b .. ">" .. my` (không có trường `menu`) để BFS cùng số bước chọn trước.
  - `GAutoAdapter.MoveTo()` & `GAutoAdapter.UseDichTram()`: dùng `key = hop.badKey or (tostring(hop.gatetype) .. hop.mapid .. ">" .. hop.tomapid)` cho `D.key`, `D.bad[key]`, `D.pending.key`, `TrackStuck`, `D.earlyTried` và log đổi trạng thái để cạnh `"mvB>S"` hỏng không làm hỏng cạnh `"mpB>S"` và ngược lại. Giữ nguyên ưu tiên 1 `o.script == 990010 and o.opt == hop.dtOpt`.
  - Log khi bấm dòng của cạnh mới: `Dich tram mvB>S: bam 'Quay ve mon phai'`.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 (không chạy lệnh terminal theo yêu cầu brief). Chờ biên dịch `LuaPlus.dll` và thử trong game.

### 46s. [SM-02d] Sư Môn đứng yên khi hộp Dịch trạm mở + toạ độ (0,0) + cạnh "Quay về môn phái" (19/12/2026)
- **Nguyên nhân (log Sandy 19/12 16:23, ZzHàNhizZ, Tô Châu 111,160 -> Tinh Túc 16):**
  - `SafeTalk` trả `"HOP_KHAC"` mà không gọi `GAutoAdapter.MoveTo` khi hộp Dịch trạm mở nên `UseDichTram` không chạy tiếp để bấm dòng -> đứng yên mãi.
  - `GetEdges` không có cạnh `mv1>16` (chỉ thấy `mp1>16`).
  - `KL3DUI.GetPos` trả `(0,0)` dù game hiện `(111,160)` làm `UseDichTram` tưởng xa NPC và kẹt.
- **Sửa:**
  - **`lua/modules/mod_su_mon.lua`:**
    - `SafeTalk` (dòng 516–552): khi `NpcDialogOpen()` mà khác scene, hoặc cùng scene + `(px == 0 and py == 0)` + hộp có dòng `990010` và không có dòng script phái, hoặc cách quá `(near or 6) + 2` -> gọi tiếp `GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, npcG)` (trả `"KET_CUNG"`, `"DI_" .. tostring(m)`, hoặc `"HOP_KHAC"` nếu đã `ARRIVED`).
    - `ModSuMon.Step` (dòng 1357): gán `GAutoAdapter.MySect = sect` ngay sau khi có `sect` hợp lệ.
  - **`lua/gauto_adapter.lua`:**
    - `GAutoAdapter.MySect` mặc định `nil`, `_edgeLogKey` (dòng 269–271); `GetEdges()` (dòng 272–406) lấy phái theo thứ tự `GAutoAdapter.MySect` -> `KLQuest.MySectMap()` (`pcall`) -> `Player:GetData("MEMPAI")` (`pcall`) tra `KLQuest.MENPAI_MAP`; log 1 dòng khi khoá cache đổi và `useDT` bật (`"Dich tram: phai cua minh = ... (nguon ...), canh mv co|khong"`). Xác nhận lại cạnh `mv` được chèn trước cạnh `mp b>sc`.
    - `UseDichTram` (dòng 1306, 1354–1400): khi `p.X == 0 and p.Y == 0` thì bỏ nhánh `d > 3` / `TrackStuck`, log 1 lần mỗi `key` (`"Dich tram: toa do doc (0,0), bo qua khoang cach, tim NPC truc tiep"`), gọi `ui.NpcFind(ui.ToGame(c.name), c.x, c.y, 10)`, thấy thì nói chuyện như nhánh tới nơi, không thấy thì `IssueRun` và trả `"DT_DI"`.
  - **`lua/kl3d_ui_helpers.lua`:**
    - `KL3DUI._pos0Logged`, `ReadCoreSelfPos` trả thêm chuỗi thô / lỗi `pcall`, `KL3DUI.GetPos` (dòng 562–617): nếu Core có `cx,cy` khác 0, `fixed=false` và kết quả cũ đúng `(0,0)` thì trả `cx,cy` của Core; khi kết quả cuối cả hai `< 0.5` (`math.abs`) thì log 1 lần mỗi scene kèm `Core`, `fixed`, `Player:GetPos` thô (trong `pcall` riêng), `scale`, `loi`.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 (không chạy lệnh terminal theo yêu cầu brief). Chờ biên dịch `LuaPlus.dll` và thử trong game.

### 46t. [SM-02e] Q Sư Môn loại 6 (thu thập 5 món): nhặt vật phẩm trên map phái theo iAuto (19/12/2026)
- **Nguyên nhân:** `WorkType6` cũ gọi `Q.Fight` đánh quái trong khi Q loại 6 ("điểm Nhắc nhở màu vàng", ví dụ log 19/12 16:30 `script=229007 v6=40003022`, `Võ Đương Thủ Ô` tại `Núi Võ Đương`) là chạy trên map phái để NHẶT điểm tài nguyên (`CTripperObject_Resource`).
- **Sửa (`lua/modules/mod_su_mon.lua`):**
  - Đánh dấu `-- không dùng từ 46t` cho `ModSuMon.NM_GATHER_MAP` (dòng 71) và `ExtractGatherMob` (dòng 1194); không còn gọi từ `WorkType6`.
  - Thêm bảng nhớ bền `ModSuMon.GatherType` (`[itemId] = d0`) và `ModSuMon.GatherBad` (`[itemId][d0] = true`) (dòng 77-79), sống qua các Q.
  - Bổ sung 3 cụm từ khoá dự phòng của iAuto cho loại 6 trong `ClassifyQuest` (dòng 660): `"tìm điểm chỉ dẫn màu vàng"`, `"tìm được điểm nhắc nhở màu vàng"`, `"tìm điểm chỉ thị màu vàng"`.
  - Thêm helper nội bộ (dòng 1212-1352): `VASCII`, `FoldMapName` (bỏ dấu VISCII, chữ thường, bỏ số cuối), `ExtractGatherItemName`, `ResolveGatherMap` (đọc `#Y...#W` sau `tại` so với `KLQuest.SceneName(9..17)`, dự phòng `sect`), `ListGatherTrippers` (`KL3D_ListTrippers`, chỉ lấy `kind == "R"` kèm `abil, d0, d1`), `ReadActionState`, `AutoMountEnabled`, `RandInt`.
  - Viết lại `WorkType6` (dòng 1354-1599): bỏ đánh quái / `Q.Fight`; log 1 lần `[SM] thu thap <tên vật> x5 tai map <sc>`; chưa tới map thì `MoveTo` (`SM_TT_DI_MAP`); tới map thì log 1 lần danh sách `R` (8 mục/dòng), lọc ứng viên theo `GatherType` hoặc `abil <= 0` + không trong `GatherBad` + bỏ `qs.gBadSid`; quá 15 s cùng `sid` thì bỏ `sid`; cách `> 2.5` chạy tới (`AutoRunToTarget` / `MoveTo`, 1 lệnh/1,5 s, `SM_TT_TOI`); tới nơi xuống ngựa rồi gọi `KL3D_TripperActive(tostring(sid))` (`BUSY` -> `SM_TT_CHO`, `OK` -> ghi `qs.gPick`, `SM_TT_NHAT`); chờ `actState == 8` hoặc `< 8 s` (`SM_TT_CHO`); sau 8 s số món `CountBagByDefId(v6)` tăng thì học `GatherType[itemId] = d0`, không tăng 2 lần liên tiếp trên 2 `sid` khác nhau cùng `d0` (khi chưa biết `GatherType`) thì đánh dấu `GatherBad[itemId][d0] = true`; không có ứng viên thì lên ngựa (nếu Auto bật) và tuần tra điểm ngẫu nhiên trong `SECT_BY_SC[map].area` (tới `<= 4` hoặc 30 s đổi điểm, `SM_TT_TUAN_TRA`). Giữ đủ 5 món / `m.done` -> `ReturnQuest` và giới hạn 20 phút không tăng món.
- **Ghi chú `MainForm.cs` (không sửa):** `AutoTrainOn` chỉ bật khi có `"_DANH_TRAIN"` nên các trạng thái `SM_TT_*` không bật xoay chiêu. `IdleWhitelistPrefixes` (`src/KL3DAuto.GUI/MainForm.cs:5871-5883`) chưa có `"SM_TT_CHO"` / `"SM_TT_"` (xem `.ai/briefs/SM02e_bao_cao.md`).
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 (không chạy lệnh terminal theo yêu cầu brief). Chờ biên dịch `LuaPlus.dll` và thử trong game.

### 46u. [SM-02f] Q Sư Môn loại 6: máy trạng thái THAO_TAC/BANG/DEM + bỏ sid hụt 3 lần + log kết quả lạ thưa 5 s (19/12/2026)
- **Nguyên nhân:** Sau 46t, chưa biết mã `d0` thì lọc bỏ `abil > 0` (loại mất điểm `R` như `sid=8943 a=26 d0=582` tại Núi Võ Đương); sau khi bấm chỉ chờ 8 s mà không chờ "Đang thao tác" (`action state 8`) hay mở bảng "Vật phẩm" (`LootPacket_Env`) để bấm "Nhặt hết"; đồng hồ 15 s bỏ điểm chạy cả khi đang di chuyển tới và không bắt được trường hợp một `sid` luôn trả `"OK"` nhưng hụt lặp lại (vì `gPick` đặt `lastAt = nil`).
- **Sửa (`lua/modules/mod_su_mon.lua`):**
  - **SM-02f (máy trạng thái nhặt):** thay bước chờ 8 s sau khi `KL3D_TripperActive` trả `"OK"` bằng `qs.gPick` với 3 phase (`THAO_TAC` -> `BANG` -> `DEM`), trong cả 3 phase không chạy, không lên ngựa, không bật auto train (trả `"SM_TT_NHAT"` / `"SM_TT_CHO"`):
    - `THAO_TAC`: chờ `action state == 8` rồi hết 8 (chờ thêm 3 s sau khi hết 8 nếu chưa thấy bảng, tối đa 15 s từ lúc bấm) hoặc thấy `KL3DUI.LootOpen() == true` thì sang `BANG`; quá 3 s đầu không thấy state 8 và không có bảng thì ghi nhận hụt (`RecordGatherMiss`).
    - `BANG`: bảng mở thì gọi `KL3DUI.PickAll()` tối đa 1 lần / 1 s, tối đa 3 lần; bảng đóng hoặc sau lần 3 chờ 1 s thì sang `DEM`.
    - `DEM`: chờ 1,5 s rồi đếm `CountBagByDefId(v6)`; túi tăng thì học `ModSuMon.GatherType[itemId] = d0` (log `[SM] hoc ma diem thu thap ...`), xoá `gMiss[d0]`, `gSidMiss[sid]` và `gTarget`; không tăng thì gọi `RecordGatherMiss` (2 `sid` khác nhau cùng `d0` hụt khi chưa biết `GatherType` -> `GatherBad[defId][d0] = true`).
  - **SM-02f (lọc ứng viên, đồng hồ 15 s, log):** bỏ điều kiện `abil` khi chọn ứng viên (chỉ xếp ưu tiên: `abil <= 0` trước, `abil > 0` sau, cùng mức lấy gần nhất); đồng hồ 15 s bỏ `sid` (`qs.gTarget.nearMs`) chỉ tính khi đứng gần `<= 2.5` và dừng khi đang có `qs.gPick`; log danh sách `R` lại mỗi 60 s khi danh sách `sid` thay đổi (tối đa 10 lần/Q); log `[SM] bam diem sid=... d0=... a=... (x,y) => ...` (riêng `BUSY` giãn 2 s) và `[SM] nhat sid=... => tui <cnt0> -> <cnt1>`.
  - **SM-02g (bỏ sid hụt 3 lần + log kết quả lạ thưa 5 s):**
    - Thêm `BumpGatherSidMiss(qs, sid)` dùng bộ đếm `qs.gSidMiss[sid]`; cả 2 chỗ gọi `RecordGatherMiss` (`THAO_TAC` quá 3 s và `DEM` túi không tăng) đều cộng `qs.gSidMiss[sid]`. Đủ 3 lần -> `qs.gBadSid[sid] = true`, xoá `qs.gTarget = nil` nếu đang nhắm `sid` đó, log `[SM] bo diem sid=<sid> (hut 3 lan)`. Nhặt thành công (túi tăng) thì xoá `qs.gSidMiss[sid] = nil`.
    - Kết quả `KL3D_TripperActive` lạ (không phải `OK`/`BUSY`/`NOTFOUND`/`BADTYPE`): giãn log `[SM] bam diem ...` tối đa 1 lần / 5 s (`qs.gLastUnkLogAt`), và tính là 1 lần hụt cho `sid` đó qua cùng bộ đếm `qs.gSidMiss` (ngưỡng 3 -> `gBadSid`, tối đa 1 lần / 5 s mỗi `sid` theo `qs.gSidUnkAt[sid]`; không ghi vào `GatherBad`).
- **Ghi chú:** chưa có hàm đóng bảng Vật phẩm (`LootPacket_Env`, `lua/kl3d_ui_helpers.lua` hiện chỉ có `LootOpen` và `PickAll`; code gọi `pcall(ui.LootClose)` nếu tồn tại nên bỏ qua an toàn). Không làm `LootClose` trong đợt này.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 (không chạy lệnh terminal theo yêu cầu brief). Chờ biên dịch `LuaPlus.dll` và thử trong game.

### 46v. [SM-02h] Q Sư Môn loại 6: bảng mã điểm thu thập cố định cho 9 phái (19/12/2026)
- **Nguyên nhân:** Log 19/12 17:21 cho thấy Auto học mã điểm thu thập (`d0` của `KL3D_ListTrippers`) bằng cách thử từng loại mất ~50 s; bảng `ModSuMon.GatherType` chỉ nằm trong RAM nên nạp lại Auto là mất và phải thử lại từ đầu. Q loại 6 có ở cả 9 phái và KL có thể giao vật của phái khác (vd Tinh Túc nhận Võ Đương Thủ Ô). Nguồn đối chiếu: `GrowPoint.txt` server TLBB (`Public/Config`), cột 4 = 26 là điểm Q sư môn; log đã xác nhận `40003022` (Võ Đương Thủ Ô) = `581`, khớp file.
- **Sửa (`lua/modules/mod_su_mon.lua`):**
  - Thêm bảng cố định `ModSuMon.GATHER_GP` (27 mục cho cả 9 phái: Thiếu Lâm `sc 9`, Cái Bang `sc 10`, Minh Giáo `sc 11`, Võ Đương `sc 12`, Thiên Long `sc 13`, Tiêu Dao `sc 14`, Nga My `sc 15` — điểm `"Tiểu hoàng hầu"`/`"Tiểu hắc hầu"`/`"Tiểu bạch hầu"`, Tinh Túc `sc 16`, Thiên Sơn `sc 17`).
  - `ResolveGatherMap(memo, sect, fallbackSc)`: giữ đọc `"tại ..."` trong memo như 46t; khi không đọc được tên map thì dùng `fallbackSc` (`gp.sc` khi có `gp`, không rơi về phái mình), món không có trong bảng giữ rơi về `sect`.
  - `WorkType6`: tra `gp = (defId > 0) and ModSuMon.GATHER_GP[defId] or nil`; có `gp` thì ép `knownD0 = gp.gp` (chỉ chọn `R` có `t.d0 == gp.gp`, không thử loại khác), không ghi `GatherBad` trong `RecordGatherMiss` (giữ nguyên `BumpGatherSidMiss` và bỏ `sid` sau 15 s), không ghi `GatherType` / log `"hoc ma"` khi nhặt tăng túi. Món không có trong bảng giữ nguyên cơ chế tự học `GatherType`/`GatherBad` của 46t/46u.
  - Log đúng 1 lần mỗi Q (`qs.gGpLogged`): `"[SM] thu thap <itemId> dung bang GrowPoint: ma diem <gp> map <sc>"` khi có trong bảng, hoặc `"[SM] thu thap <itemId> khong co trong bang, tu hoc ma"` khi không có.
  - Xoá hẳn đường đánh quái Nga My cũ: xoá `ModSuMon.NM_GATHER_MAP` và `ExtractGatherMob` (đã đánh dấu không dùng từ 46t) sau khi rà `mod_su_mon.lua` không còn chỗ nào gọi.
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 (không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, backslash trong chuỗi) và đối chiếu đủ 27 `itemId` với `ModSuMon.SECT[mp].sj`. Không chạy lệnh terminal theo yêu cầu brief; chờ biên dịch `LuaPlus.dll` và thử trong game.

### 46w. [GHOST-01] Nhân vật "hiện thành quái" -> giữ cấu hình + tự đổi cảnh (19/12/2026)
- **Nguyên nhân:** Lỗi của game khiến `CharData` của chính `MySelf` mang tên/mô hình một quái gần đó (đã gặp 3 lần trên ZzTiểuLinhzZ lúc đào khoáng). Trước đây `MainForm.cs` thấy tên khác liền gọi `SwitchProfile`, nạp cấu hình mặc định và reset toàn bộ module.
- **Sửa:**
  - **`src/KL3DAuto.Gui/AccountContext.cs`:** thêm các trường `MySelfGapSinceName`, `GhostName`, `GhostSince`, `GhostAlarmed`, `GhostCountToday`, `GhostCountDate`.
  - **`src/KL3DAuto.Core/dllmain.cpp`:** thêm `KL3D_SelfIds()` (chỉ đọc, bọc `__try/__except`) trả chuỗi `"cid|sid|ptr"` của `MySelf` bằng `WalkServerMap` (+0x58, Client ID) và `WalkMap(OFF_OM_CLIENT_MAP, ...)` (+0x60, Server ID) với `SvrIdCtx`/`VisitFindKeyByObj` (không thấy khoá trả `-1`). Đăng ký cuối `RegisterTripperFunctions`.
  - **`src/KL3DAuto.Gui/MainForm.cs`:**
    - Đánh dấu `MySelfGapSinceName = true` khi `snap.PlayerMySelfPtr == IntPtr.Zero`; xoá cờ khi đọc lại tên hợp lệ trùng `ProfileCharName`.
    - Khi đã nạp hồ sơ, tên mới hợp lệ khác `ProfileCharName` và `!MySelfGapSinceName` -> coi là giả đổi nhân vật, không gọi `SwitchProfile`, giữ nguyên `Settings`, `ModuleStatus`, `CharName = ProfileCharName`, cột trạng thái hiện `GHOST: <tên quái>`.
    - Lần đầu phát hiện: tăng `GhostCountToday` (reset theo ngày), lấy `map`/toạ độ/`KL3D_SelfIds()` qua `QueryLua`, log `[GHOST] Hiện thành quái: ... ids=...`, log thêm `[GHOST] Quái gần` từ `KL3D_ListMobs` (cắt 300 ký tự), gửi `KL3DAuto.GhostBegin(<tên cũ>)` (qua `LuaStr`).
    - Khi đọc lại đúng `ProfileCharName` trong lúc ghost: log `[GHOST] Hết hiện thành quái sau <giây> s (<tên quái>), ids=...`, gửi `KL3DAuto.GhostEnd()`, reset `GhostSince`/`GhostName`/`GhostAlarmed`.
    - Quá 3 phút (180 s) chưa hết: gọi `RaiseAlarm` và gửi `KL3DAuto.GhostStop()`.
    - Bỏ qua `CheckIdleAlarm` khi `GhostSince != DateTime.MinValue`; giữ `ModuleStatus` khi `KL3DAuto.Step` trả `GHOST_*`; cho `KL3DAuto.Step` chạy khi `GhostSince != DateTime.MinValue`; xoá cờ ghost khi `SwitchProfile` thật.
  - **`lua/kl3d_auto_main.lua`:** thêm bảng `KL3DAuto.Ghost` và các hàm `GhostBegin`, `GhostEnd`, `GhostStop`, `GhostStep` (Lua 5.0.1); móc vào đầu `KL3DAuto.Step` ngay sau khối kiểm tra chết. `DOI_CANH` chọn cạnh gần nhất từ `GAutoAdapter.GetEdges()` (dùng `GAutoAdapter.Distance`, bật `UseKLGraph`/`UseDichTram`/`RideDist` như KNS) rồi gọi `GAutoAdapter.GoToMap`; `DA_DOI` đứng chờ, quá 15 s chưa hết thì đổi qua lại tối đa 3 lần rồi `DUNG`; `CHO_DOC_LAI` chờ 2 s đọc `GetSceneID()` 2 lần khớp mới tắt `Ghost.on`, xoá `GAutoAdapter._mv.lastCmd` để module tiếp tục. `GhostStop` gọi `GAutoAdapter.StopMove` (nếu có) qua `pcall` và tắt `SetAutoTrain`.
  - **`lua/kl3d_ui_helpers.lua`:** đầu `KL3DUI.RunNgaMyBuff` trả sớm khi `KL3DAuto.Ghost.on`; thêm comment nghi vấn cạnh `SelectMyselfAsTarget`.
- **Ghi chú:** Chưa có `GAutoAdapter.StopMove` nên `GhostStop` kiểm tra tồn tại trước khi gọi; `KL3DUI.Dist` không tồn tại nên dùng `GAutoAdapter.Distance`.
- **Sửa theo review (19/12/2026):**
  - **`src/KL3DAuto.Gui/MainForm.cs`:** sửa điều kiện `isGhost` để vẫn giữ trạng thái ghost nếu `acc.GhostSince != DateTime.MinValue && readName == acc.GhostName` kể cả khi `acc.MySelfGapSinceName == true` (tránh đổi cảnh làm MySelf rỗng thoáng qua rơi vào `SwitchProfile` sang tên quái); khi đang ghost mà đọc được tên mới khác cả `GhostName` lẫn `ProfileCharName` sau khoảng MySelf rỗng thì gọi `KL3DAuto.GhostEnd()` (`pcall`), reset `GhostSince`/`GhostName`/`GhostAlarmed` rồi để luồng `SwitchProfile` cũ chạy.
  - **`lua/kl3d_auto_main.lua`:** thêm `oldName = ""` vào `KL3DAuto.Ghost`, `GhostBegin` lưu `g.oldName = oldName`; trong `GhostStep`, ở mọi pha trừ `CHO_DOC_LAI`, nếu `Player` và `Player.GetName` tồn tại và `tostring(Player:GetName()) == g.oldName` (`pcall`) thì gọi `KL3DAuto.GhostEnd()`, log `[GHOST] Lua tu thay ten that tro lai` và trả `GHOST_DOC_LAI` (tránh kẹt `Ghost.on = true` mãi nếu GUI mất trạng thái).
  - **`src/KL3DAuto.Gui/AccountContext.cs` + `MainForm.cs`:** thêm `public bool GhostLuaSynced = false;` ở cuối nhóm trường `AccountContext`; khi đọc tên hợp lệ trùng `ProfileCharName` với `GhostSince == DateTime.MinValue`, `!acc.GhostLuaSynced` và Core đã tiêm thì `ExecuteLua` một lần `if KL3DAuto and KL3DAuto.Ghost and KL3DAuto.Ghost.on then pcall(KL3DAuto.GhostEnd) end` rồi đặt `GhostLuaSynced = true` (đồng thời đặt `true` khi gửi `GhostEnd` thành công ở nhánh kết thúc ghost để không reset timer `CHO_DOC_LAI`); đặt lại `GhostLuaSynced = false` khi MySelf rỗng (`snap.PlayerMySelfPtr == IntPtr.Zero`, cùng chỗ với `MySelfGapSinceName = true`).
- **Kiểm tra:** Đã rà soát thủ công chuẩn Lua 5.0.1 và `git diff --stat`. Không chạy `Build_Auto.bat`, không commit/push theo yêu cầu; chờ Sandy build và test trong game.

### 46x. [Q12] Q3 Tô Châu: chỉ duyệt ra phó bản khi xong boss + bọc, hoặc người kéo đã ra (`SUA_LOI/2026-12-19_SPEC_Q3_46X_DUYET_RA_PHO_BAN_SAU_BOSS.md`, 19/12/2026)
- Lỗi: bước 12 GUI "Tự bấm đồng ý chuyển cảnh" (mặc định bật) gọi `DoConfirm` mù mỗi 12 nhịp. Người kéo chạy qua cổng ra phó bản Q3 khi chưa giết boss, thành viên đang đi theo bị kéo vào vùng cổng và Auto bấm duyệt ra luôn.
- `lua/modules/mod_q12_to_chau.lua`: thêm `ModQ12.ExitConfirmGate()`. Chỉ áp khi ô Q3 tích và đang trong phó bản Q3 (scene 80, hoặc scene lạ có Q3 trong sổ). Cho bấm khi: Q3 trong sổ đã xong + bọc đã nhặt (chờ 3 s, hết bọc trong bán kính qua Core `KL3D_ListTrippers`, tối đa 20 s), hoặc đội viên từng ở trong scene nay đã ra (`DataPool:IsTeamMemberInScene`), hoặc đang chết / không có Q3 / lỗi (giữ hành vi cũ). Ngược lại không bấm, đóng khung `MessageBox_Self/MessageBoxCommon/MessageBox_Other` bằng `this:Hide()` và log "Q3 duyệt ra: CHẶN (lý do)". Log chẩn đoán đội 1 lần mỗi lượt phó bản.
- 46n: tới cổng (10,21) thì tự gọi cổng chặn + `DoConfirm` mỗi 1,5 s (ra được cả khi tắt ô "Tự bấm bảng đồng ý").
- `MainForm.cs` bước 12: gọi `ModQ12.ExitConfirmGate` trước `DoConfirm`; trả false thì bỏ qua. Không thêm ô GUI, không đổi .ini.
- Lý do dùng Lua API game: Core chưa có hàm đội / người chơi khác; bấm/đóng hộp dùng `DoConfirm` (hàm C của game) và khung UI của game, không gửi gói.
- Kiểm: Auto đang chạy nạp lại Lua 22:59 cho cả 2 PID sạch lỗi. **Cần build GUI** (C# đổi) khi game + Auto tắt và sau khi 46w xong.
- **46x-2 (Sandy chốt 19/12 23:16, spec mục 6/6b/6c):** bỏ xét "người kéo đã ra" (đội trưởng kéo thì game không hiện hộp) và bỏ tự nhặt bọc (chức năng nhặt chung lo). Boss chết: Core `KL3D_ListMobs` (mob tên khớp "thủ lĩnh/đầu lĩnh/trại chủ", hp = 0 / flag = 1, hoặc biến mất khi mình đứng ≤ 15 ô chỗ boss lần cuối), dự phòng sổ Q3 xong. Chờ 5 s (trần 8 s) rồi bật cờ đang ra, tắt đánh, chạy tới (10,21). Chỉ bấm duyệt khi boss chết + đang ra + cách (10,21) ≤ 3 ô; ngược lại đóng hộp, log lý do (`CHUA_GIET_BOSS`, `CHO_5S_BOSS_CHET`, `CHUA_DANG_RA`, `XA_CONG`). Qua map log "Q3 ra phó bản: XONG". Log chẩn đoán: scene + trạng thái Q3 mỗi lần đổi scene, tên mob scene 80 một lần. Auto đang chạy nạp lại Lua 23:20 sạch lỗi cả 2 PID.

### 46y. [SM-03] Q Sư Môn ở môn phái khác (`SUA_LOI/2026-12-20_SPEC_SM03_46Y_Q_SU_MON_PHAI_KHAC.md`, 20/12/2026)
- Lỗi (log 20/12, Tinh Túc): Q loại 4 "tìm Mộ Dung Thùy ở phái Mộ Dung" → Auto nói NPC phó bản Tinh Túc rồi hủy Q; Q loại 6 "tìm 5 Khôi Giáp Thất Lạc tại Mộ Dung" → nhặt 10 phút trong map Tinh Túc.
- Nguyên nhân: loại 4 luôn dùng phó bản phái mình; loại 6 chỉ dò tên map trong 9 phái gốc (9..17); `_INFOAIM` của phái Kiếm Long thêm ghi id scene server (284) khác id client (199 Mộ Dung Sơn Trang) và có khoảng trắng sau dấu phẩy (mẫu cũ không khớp); tuần tra loại 6 dùng vùng phái mình; về sau phó bản chỉ chấp nhận map phái mình.
- `lua/modules/kl_quest.lua`: `ParseAim`/`AllAims` chấp nhận khoảng trắng trong `_INFOAIM`.
- `lua/modules/mod_su_mon.lua`: `SERVER_SCENE {284=199}` + `SECT_NAME_SCENE {"mo dung"=199}`, `SceneByName` (mọi scene trong sơ đồ map), `NormalizeScene` (tự học id server theo tên phái trong memo) áp cho loại 1/2/7/8/9 qua `FilterAims`/`ParseAim`; loại 4 có điểm ở phái khác → đi như loại 8; loại 8 không đoán script phó bản theo phái gần nhất; dòng vào phó bản nhận thêm chữ khoá "khiêu chiến/phó bản/phó bổn/tiến vào" khi không biết script; về sau phó bản chấp nhận map phái đích; loại 6 dò tên map mọi scene, đi vào map qua cổng của sơ đồ, map không có bảng vùng thì tuần tra 4 ô 30x30 quanh điểm vào.
- Kiểm: Auto đang chạy nạp lại Lua 12:09 sạch lỗi; Q loại 6 đang có lập tức đổi "tai map 16" → "tai map 199", lộ trình 16 → Tô Châu → Kính Hồ → 199.
- **46y-2 (Sandy 12:15, ảnh Lý Thừa Phong "Đi đến các môn phái"):** `lua/gauto_adapter.lua`: thêm cạnh dịch trạm **phái → phái** (9 phái gốc, qua NPC dịch trạm của phái, menu "các môn phái", mã 990010/0..8) và **thành/phái → phái Kiếm Long** (`GAutoAdapter.KL_SECT`, hiện có Mộ Dung 199, khớp dòng "Môn Phái - Mộ Dung" theo tên rồi tự học mã opt). Chọn dòng theo tên cho cạnh tới môn phái không còn bị chữ cấm "môn phái" chặn. Log 1 lần danh sách "Môn Phái - …" kèm script/opt. Cạnh hỏng thì bỏ, đi cổng như cũ. Auto đang chạy nạp lại Lua 12:17 sạch lỗi; chưa có lượt đi thật để chứng minh (nhân vật dừng sau 12:10).
- **46y-3 (log 12:27, Sandy báo kẹt (45,228) map 435):** dịch trạm "Môn Phái - Mộ Dung" (990010/11) đưa tới **map 435** (map môn phái Mộ Dung, "Mộ Dung Sơn Trang 2"), không phải 199 (map dã ngoại cùng tên). Auto coi 435 là sai map, tìm đường về 199 qua cổng NPC (27,137) → kẹt. Sửa: `GAutoAdapter.KL_SECT` bỏ 199, thêm `[435] = { short = "Mộ Dung", opt = 11 }`; `ModSuMon.SERVER_SCENE[284] = 435`, `SECT_NAME_SCENE["mo dung"] = 435` (gán đè để nạp lại có hiệu lực). Mã dịch trạm các phái KL khác (log): Mạn Đà 9, Đường Môn 10, Côn Luân 17, Vạn Kiếm Cốc 14, Ác Nhân Cốc 15 (chưa biết map). Nạp lại 12:28 sạch lỗi; Q loại 6 báo "tai map 435", thấy điểm thu thập a=26 (d0 803/805).
- **46y-4 (Sandy 12:42):** Đường Môn = map 521 "Đường Gia Bảo" (dữ liệu GAuto) → `KL_SECT[521] = { short = "Đường Môn", opt = 10 }`, `SECT_NAME_SCENE["duong mon"/"duong gia bao"] = 521`. Mạn Đà / Côn Luân / Vạn Kiếm Cốc / Ác Nhân Cốc chưa có số map. Loại 6: chạy tới điểm thu thập có chống đứng im (AutoRunToTarget 8 s không tiến → đổi `GAutoAdapter.MoveTo`; 45 s không tới / KET_CUNG → bỏ điểm), log "toi diem". Lỗi gốc: log 12:39 ĐỨNG IM 10 phút ở 435 (43,287) trạng thái SM_TT_TOI. **Kết quả thật** (nạp lại 12:44): 12:44:30 đổi sang MoveTo, nhặt Khôi Giáp 0→1→…→4 (12:44:48–12:45:38, mã điểm d0=803 ở 435), 12:45:54 về qua cổng NPC 435 (27,137) → Đại Lý → dịch trạm → Tinh Túc, 12:46:25 "trả Q xong, vòng 1 (loại 6)", nhận Q mới.

### 46z. [KC-01/TC-01] Kỳ Cuộc bản chính thức + Q Túc Cầu mới theo iAuto (`SUA_LOI/2026-12-20_SPEC_KC01_TC01_KY_CUOC_TUC_CAU.md`, 20/12/2026)
- iAuto (`Class106.method_62/method_54`, dòng 28955, 29076, 20550, 20110): trong scene đánh chung, rảnh 20 s thì đi tới vị trí hiện tại ±40 ô; Kỳ Cuộc boss chết 20 s thì tới Tế Thánh (40,40) bấm 44000/0; Túc Cầu vào bằng Vu Thiên Thiên dòng "Hoành Tảo Mẫu Đơn Uyển", ra ở (37,31) "Đưa ta về Tô Châu".
- `lua/modules/kl_quest.lua`: `KLQuest.ListMobs` (Core `KL3D_ListMobs`), `KLQuest.WanderFight` (đánh + đi lang thang ±40 ô sau 20 s rảnh, log tên quái 1 lần, nhặt 3 s); `KLQuest.Call` nhận tới 3 tham số.
- `lua/modules/mod_ky_cuoc.lua` KC-2: log dòng cấp 1/2, chọn Nhanh/Chậm theo `C.Nhanh` (mặc định Chậm), dò boss theo tên (`BOSS_KEYS` + `C.BossKeys`), boss chết 20 s → Tế Thánh, thử 5 lần; ra khỏi 44 → `KC_DUNG_XONG`.
- `lua/modules/mod_tuc_cau.lua` (mới) TC-1: Vu Thiên Thiên Tô Châu (187,147), tự học số scene Túc Cầu khi đổi scene sau khi bấm; đã đánh + 3 lần lang thang không gặp quái → về (37,31) bấm "Đưa ta về Tô Châu".
- `lua/kl3d_auto_main.lua`: nhánh `ModTucCau` sau Kỳ Cuộc.
- `MainForm.cs`: "Kỳ Cuộc (demo)" → "Kỳ Cuộc", tooltip mới; ô "Túc Cầu" cuối hàng Quest Sư Môn / Cầu Phúc / Cầu Nguyện (khoá .ini `ui._cboxTucCau`), cấu hình TucCau, chuỗi Lua, dừng `TC_DUNG`, nạp `modules\mod_tuc_cau.lua`, xoay kỹ năng khi `TC_..._DANH_TRAIN`.
- Kiểm: nạp lại Lua 19:04 sạch lỗi cả 2 PID (Kỳ Cuộc chạy được ngay). `mod_tuc_cau.lua` chỉ được nạp sau khi **build GUI** (danh sách module nằm trong C#) — build sau khi 46w xong, game + Auto tắt. Chưa commit.

## 47a. Kỳ Cuộc / Túc Cầu / Ác Tặc / Ác Bá y chang iAuto (20/12/2026)
Spec: `SUA_LOI/2026-12-20_SPEC_47A_Y_CHANG_IAUTO_KC_TC_ATAB.md`. Toạ độ iAuto trùng toạ độ Kiếm Long; chỉ đổi số map: 61→44, 170→48, 173..181→139..147, 233→516.
- `kl_quest.lua` `WanderFight`:
  - đi lang thang khi rảnh 20 s, đã vào map 12 s, đứng yên 3 s; rảnh 60 s thì đi vòng tròn bán kính 40;
  - tới nơi thì đi tiếp ngay, không chờ thêm 20 s;
  - tham số `noWander` (Túc Cầu).
- `mod_ky_cuoc.lua` KC-3:
  - chỉ còn NPC Vương Tích Tân (271,88);
  - bấm 401001/110 → 90/113 (Thường) hoặc 90/112 (Siêu tốc, dự phòng chữ "siêu tốc") → 401001/-1;
  - ra: (40,40), gọi QuestFrameOptionClicked(-1,44000,0), rồi nói Tế Thánh;
  - mở cả ngày.
- `mod_tuc_cau.lua` TC-2:
  - scene 516;
  - chỉ bấm "Hoành Tảo Mẫu Đơn Uyển";
  - trong map chỉ đánh, không đi lang thang;
  - hệ thống tự đưa ra thì báo xong (`TuVe` = false).
- `mod_ac_tac_ac_ba.lua` ATAB-3b, viết lại theo iAuto:
  - bảng điểm `[MAP]`;
  - Ác Tặc chọn ngẫu nhiên map 3/4/6/7/8, tìm "Ác Tặc Tạo Phản";
  - Ác Bá đi phái được hệ thống báo, chưa có tin thì đi phái mình; tìm "Giang hồ tà đạo", không cần key đúng phái;
  - bấm 50013/-1, không có thì bấm lần lượt mọi dòng;
  - trong phó bản (48 / 139..147): đánh trong 18 ô, đi điểm lần lượt (Ác Bá lệch ±8 lần đầu);
  - giờ: Ác Tặc 13/15/17/19/21/2h; Ác Bá 0/4/10/12/16/20/22h phút ≤30, cho phép từ phút 55 giờ trước;
  - gọi từ Q chính tuyến (`force`) không theo giờ.
- `MainForm.cs` (cần build):
  - "Kỳ Cuộc (Thường)" + ô mới "Siêu tốc" ngay cạnh (`_cboxKCSieuToc` → `ModKyCuoc.Config.Nhanh`, mặc định tắt);
  - "Ác Bá (demo)" → "Ác Bá";
  - tooltip mới.
- Đã nạp lại trong game 20:03 (2 PID), không lỗi. `mod_tuc_cau.lua` và GUI chỉ có hiệu lực sau khi build.

## 47b. Sắp xếp tab Nhiệm vụ + ô chọn phái Ác Bá + boss Kỳ Cuộc (20/12/2026)
Spec: `SUA_LOI/2026-12-20_SPEC_47B_TAB_NHIEM_VU_VA_AC_BA_PHAI.md`.
- `MainForm.cs` `BuildTabNhiemVu` dựng lại (helper `AddRowPanel`). Thứ tự hàng:
  - Đặt lịch / Auto PK;
  - **TRẮNG**:
    - Khoáng + Dược / Đứng im / Trồng Trọt [+];
    - Ác Tặc / Ác Bá / [chọn phái];
    - Kỳ Cuộc (Thường) / Siêu tốc / Túc Cầu;
    - Quest Sư Môn / Bắt thú Q môn phái (thử, chữ vàng, tích được) + dòng SM: [60] vòng, Tự mua đồ, Hủy Q;
    - Tàng Bảo Đồ + BTĐ vòng, Mở BTĐ;
    - Q1 / Q2 / Q3 / Tự nhận / Tự trả / vòng;
    - Q Bang hội;
  - **DEMO**: Linh Thú (demo);
  - **VÀNG**:
    - Nhặt tuyết, Q Tân Thủ, Luyện Kim, Tụ Bảo Bồn;
    - Bách Hoa Duyên, Tu Dưỡng Con, Tàng Kinh Các;
    - PHLM, Cầu Phúc, Cầu Nguyện, YTO;
    - Đoạt Bảo Rương, Phiêu Miễu Phong, LL Tầm Bảo.
- Không đổi tên field, nên khoá .ini `ui.<field>` giữ nguyên (ini.version=2).
- "Cầu Phúc (demo)" → "Cầu Phúc", khoá vàng.
- `_numSMSoVong`: mặc định 60 (server: 60 Q/ngày, Sandy xác nhận), tối đa 100.
- Ô mới `_cboAcBaPhai`:
  - danh sách: Theo tin hệ thống / Tinh Túc / Tiêu Diêu / Thiếu Lâm / Thiên Sơn / Thiên Long / Nga Mi / Võ Đương / Minh Giáo / Cái Bang;
  - → `ModAcTacAcBa.Config.AbPhai` (số map, 0 = theo tin hệ thống).
- `mod_ac_tac_ac_ba.lua`: `C.AbPhai > 0` thì đi thẳng phái đã chọn.
- `mod_ky_cuoc.lua`: boss `"Viễn Cổ Kỳ Hồn"` (Sandy) đứng đầu `BOSS_KEYS`.
- Cần build GUI.

## 47c. [SM-05] Sư Môn sửa A + B + C (20/12/2026)
Spec: `SUA_LOI/2026-12-20_SPEC_SM05_SUA_A_B_C_Q_SU_MON.md`. Phân tích: `SUA_LOI/2026-12-20_PHANTICH_SM04_RA_SOAT_Q_SU_MON.md`.
- **A. Số map:**
  - `SERVER_SCENE` = 74 map từ GAuto `Map.MapIDforLUA` (284 → 435 theo chạy thật);
  - `NormalizeScene` tra bảng server trước `KLMapGraph.Known`;
  - `HVD_SCENE` 112 → 39.
- **B. Loại 3:**
  - phái / vùng / món theo `_INFOAIM` của Q (VD Thời Quang Cơ 40003026 = món Tiêu Dao, vùng chứa điểm);
  - dự phòng tìm món theo tên trong memo;
  - thiếu món thì log 10 món đầu túi rồi AbandonOrStop.
- **C. Loại 2:**
  - chưa có món `v7` thì đi nhặt 1 cái trước (hàm chung `GatherItems` tách từ WorkType6, giữ máy trạng thái 46y-4);
  - bấm dòng theo thứ tự: script phái → script chứa 8898 → chữ;
  - log hộp thoại sau khi bấm.
- `GATHER_GP` thêm Mộ Dung 803/804/805 (map 435), Đường Môn 833/834/835 (map 521), nguồn GAuto ItemNV.
- **Loại 5:** đi thẳng `_INFOAIM` (map 39), tìm thú trùng tên trong 10 ô; không có đường thì qua Vân Hàm Nhi.
- `C.SoVong` mặc định 60.
- Nạp lại trong game 20:16 (2 PID), không lỗi.

## 47d. [SM-06] Sư Môn sửa D–I (20/12/2026)
Spec: `SUA_LOI/2026-12-20_SPEC_SM06_SUA_D_I_Q_SU_MON.md`.
- **D. `WorkFuBen`:**
  - bấm thêm dòng có script chứa 8898/888 (như iAuto);
  - thêm chữ "đồng ý";
  - nhận tham số `npcName`. Hiện `KLQuest.AllAims` không trả tên NPC, nên tên vẫn rỗng: tìm NPC theo toạ độ như cũ.
- **F. Loại 0 Q khó:** như iAuto NhiemVuKho:
  - bấm dòng `#{TJQQ_90428_1}` rồi `#{INTERFACE_XML_557}`;
  - cấp ≥150: "đồng môn tương trợ" + "đồng ý";
  - chờ 30 s, chưa xong thì hủy.
- **G.** Ghi chú NPC giao Q Mộ Dung / Đường Môn (chưa làm, Sandy chỉ chơi Tinh Túc).
- **I1. Số vòng trong ngày lưu ra file** `kl3d_sm_<tên>.txt` (cạnh file TN):
  - tắt game hoặc Auto không mất;
  - hết lượt thì ghi 60.
- **I2.** `IdleWhitelistPrefixes` thêm `SM_TT_` (miễn kiểm đứng yên khi nhặt). Cần build GUI.
- Nạp lại trong game 20:19 (2 PID), không lỗi.

## 47e. Sửa theo review tổng 46x-2..47d (20/12/2026)
Review: `SUA_LOI/2026-12-20_REVIEW_TONG_46X_47B.md`.
- **Lỗi 1 (Q3):** `mod_q12_to_chau.lua` `InQ3PhoBan` chỉ đúng scene 80. Bỏ điều kiện "map lạ + sổ có Q3", vốn làm chặn DoConfirm và đóng hộp xác nhận ở Tinh Túc / Mộ Dung / Kỳ Cuộc / Ác Bá…
- **Lỗi 2a (ưu tiên):**
  - `mod_ac_tac_ac_ba.lua` thêm `ModAcTacAcBa.ShouldRunNow()`: đã tích, và đúng giờ hoặc đang trong phó bản 48 / 139..147;
  - `kl3d_auto_main.lua` thêm nhánh trước Sư Môn: Ác Tặc / Ác Bá chen vào đúng giờ, ngoài giờ nhường lại.
- **Lỗi 3:** `MainForm.cs` `IdleWhitelistPrefixes` thêm `ATAB_AT_CHO_GIO`, `ATAB_AB_CHO_GIO`. Cần build.
- **Mục 4:** `mod_su_mon.lua` `NormalizeScene`: số 0..17, `KLMapGraph.Known` / `Scenes`, `GAutoAdapter.KL_SECT` giữ nguyên, không đoán theo memo.
- **Mục 5:** hàm `NormAim` đổi số map server → client đúng 1 lần cho mỗi điểm (cờ `a.norm`). 7 chỗ gọi đổi sang `NormAim`.
- **Mục 6:** không cần sửa. Nhánh `st.stopReason = "HET_LUOT_NGAY"` được `Step` đưa qua `Stop()`, đã ghi 60.
- Nạp lại trong game 20:30 (2 PID), không lỗi.

## 47f. [SM-07] Sư Môn phó bản phái khác (Chiết Mai Phong) (20/12/2026)
Spec: `SUA_LOI/2026-12-20_SPEC_47F_SM_PHO_BAN_CHIET_MAI_PHONG.md`. Lỗi gặp ở ZzTiểuLinhzZ 20:38.
- **Vào phó bản như iAuto:** bấm dòng phó bản → AcceptClicked → bấm cấp 2 → bấm cấp 3 (dòng loại 10 / 8898 / 888 / chữ "khiêu chiến", "vào"…), log từng cấp.
- **Chờ vào tối đa 30 s** (trước 8 s). Nhận ra đã vào phó bản khi scene đổi khỏi map đứng nói NPC.
- **Trong phó bản:** `Q.WanderFight` đánh quái, tối đa 10 phút. Xong Q thì hủy Q phó bản để ra rồi trả Q.
- **Không còn tự hủy Q phó bản ngay khi vừa vào.**
- **Q Sư Môn mất khi đang trong phó bản:** hủy Q phó bản để ra; quá 20 s vẫn kẹt thì `KET_PHO_BAN`.
- Thêm hàm chung `AbandonFbQuest`.
- Nạp lại trong game 20:43, không lỗi.

## 47g. [SM-08] Sư Môn loại 2 đưa đồ + đi về lúc chờ 15 phút (20/12/2026)
Spec: `SUA_LOI/2026-12-20_SPEC_47G_SM_DUA_DO_VA_CHO_15_PHUT.md`. Lỗi gặp ở ZzHàNhizZ 20:38 và 12:47.
- **NPC đích loại 2/7:** chỉ tìm theo tên (aim.name, rồi `#R…#W`), không lấy NPC gần nhất nữa. Log sid và tên NPC tìm được.
- **Cách bấm:**
  - lần 2 trở đi, hoặc khi không có NPC, bấm thẳng hộp thoại (`QuestFrameOptionClicked`, hàm `ClickWhereOptDirect`);
  - lần 3 dùng chỉ số -1 như iAuto.
- **Sau khi bấm:** chờ 1 s, log hộp thoại + `Quest_Env` / `MissionReply_Env`, rồi Continue / Complete, rồi kiểm khung đặt đồ.
- **Chờ 15 phút:** chưa tới NPC giao Q thì gọi MoveTo mỗi nhịp (`SM_CHO_15_PHUT_VE_*`). Trước đây chỉ đi 1 bước mỗi 60 s.
- Nạp lại trong game 20:48, không lỗi.

## FIX-21a (21/12)
Brief: `.ai/briefs/FIX21a_core_nguoi_choi_va_lo.md`. Đặc tả: `SUA_LOI/2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md`.
- `src/KL3DAuto.Core/dllmain.cpp`:
  - Thêm `KL3D_FindPlayer(tên, x, y, bán_kính)` -> `"key|x|z|tên"` (hoặc `""`) + trạng thái. Dò vtable `.?AVCObject_PlayerOther@@` qua RTTI, duyệt `WalkServerMap`, so tên bằng `ReadObjNameSafe` (bọc SEH), mặc định bán kính 80, tên rỗng lấy người chơi gần nhất. Không thấy vtable thì tự tắt (`TAT: khong tim thay vtable CObject_PlayerOther`).
  - Thêm `KL3D_ListPlatforms(x, y, bán_kính)` -> `"key|x|z|d0|d1|d2|d3|d4|d5|d6|d7;"...` + trạng thái. Dò vtable `.?AVCTripperObject_Platform@@` qua RTTI cùng `MapInit`, đọc 8 DWORD (`int`) an toàn từ `OFF_TRIPPER_DEF` (`+0x100..+0x11C`), lọc trong bán kính (mặc định 30), xếp tăng dần theo khoảng cách, tối đa 16.
  - Đăng ký `KL3D_FindPlayer` cạnh `KL3D_FindNpc` và `KL3D_ListPlatforms` cạnh `KL3D_ListTransports`. Không đổi hành vi các hàm Core cũ.
- `lua/kl3d_ui_helpers.lua` (thêm cuối file, chuẩn Lua 5.0.1):
  - `KL3DUI.PlayerFind(name, x, y, r)` -> `{ sid, x, y, name }` hoặc `nil` (tên đi qua `KL3DUI.ToGame`).
  - `KL3DUI.ListPlatforms(x, y, r)` -> mảng `{ sid, x, y, d = { d0..d7 } }` xếp gần trước (Core cũ trả `{}`).
- Cần build lại `KL3DAuto.Core.dll` (khi đã tắt game) để 2 hàm C++ mới có hiệu lực.

## FIX-21b (21/12)
Brief: `.ai/briefs/FIX21b_che_duoc_kieu_trong_trot.md`. Đặc tả: `SUA_LOI/2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md` mục 1–2.
- `lua/modules/mod_che_duoc.lua` (viết lại theo chuẩn Lua 5.0.1):
  - Sửa bảng tên 14 nghề `CRAFT_AB` đúng theo `lua/data/che_duoc_recipes.txt`.
  - Thêm `ModCheDuoc.CaptureLo()`: gọi `KL3DUI.ListPlatforms(px, py, 8)`, có lò thì lấy lò gần nhất trả `"OK|scene|x|y|d0..d7"` và log đủ `d0..d7`; không có thì trả `"POS|scene|px|py"`.
  - Viết lại `ModCheDuoc.Step(nowMs)` thành máy trạng thái: kiểm tra đã học (cache 60 s -> `CD_DUNG_CHUA_HOC`), tự đi tới lò bằng `GAutoAdapter.MoveTo` khi `NeedLo` (ưu tiên tọa độ đã lưu, chưa lưu thì quét `ListPlatforms(px, py, 30)` và so chữ ký lò bỏ qua giá trị ngoài `-1..65535`; kẹt cứng -> `CD_DUNG_KET_DUONG`, không có lò -> `CD_DUNG_CHUA_CO_LO`), tắt auto-train & xuống ngựa, chờ `ActionState == 8` và `TimeMs + 800 ms`, đếm thành công thực tế theo `after < before` của `GetPrescr_Item_Maximum`, 3 lần liên tiếp không giảm thì dừng `CD_DUNG_KHONG_CHE_DUOC`, hết NL -> `CD_DUNG_HET_NL`, đủ SL -> `CD_XONG`. Log 1 dòng mỗi khi đổi trạng thái, tự reset bộ đếm khi đổi công thức / số lượng / bật lại.
- `lua/kl3d_auto_main.lua`:
  - Dời nhánh `ModCheDuoc` lên ngay sau `ModKyNangSong` (trước các module nhiệm vụ/tuần tra), bật `UseRunFast`, `RideDist`, `UseKLGraph`, `UseDichTram` để đi liên map tới lò.
- `src/KL3DAuto.Gui/MainForm.cs` & `src/KL3DAuto.Gui/AccountContext.cs`:
  - Đọc `lua\data\che_duoc_recipes.txt` một lần (thiếu file thì combo rỗng và log 1 dòng).
  - Thêm ô tích **Chế Dược** vào cuối hàng Kỹ năng sống (`p1`) và nhóm **Chế Dược** vào cuối `_pnlKnsDetail` (dưới `grpTT`, nới vùng cuộn và dời 2 nút xuống dưới): combo Nghề, combo Vật phẩm (`Tên (Cấp N, HL x)`, xếp theo cấp, lưu ID công thức), Số lượng (0 = tới hết), nhóm Lò (Thành, X, Y, nút "Lấy lò" — chỉ bật khi nghề có `can_lo=1`), nút "Đọc từ game" (đánh dấu ✓ các công thức đã học theo từng nhân vật), nhãn gợi ý.
  - Cập nhật `AccountRuntimeConfig` (`CheDuoc`, `CDPrescr`, `CDCount`, `CDLoMap`, `CDLoX`, `CDLoY`, `CDLoSig`), thêm `CheDuoc` vào `AnyModuleOn`, hiện chữ `"Chế Dược"` ở cột Chế độ, đẩy config `ModCheDuoc.Config` trong `BuildModuleConfigLua`, gọi `StopQuestBox` khi `CD_XONG` / `CD_DUNG_*` (và trong `StopActiveModulesForIdle`).
  - Bỏ menu "Tự Chế Dược / Nghề Môn Phái..." và hàm `ShowCheDuocDialog` (giữ menu Cất Thương khố).
- `Build_Standalone.bat`: bổ sung đóng gói `lua\data\*.txt` vào `LinhNXAuto.payload.gz` để bản standalone `LinhNXAuto.exe` mang theo `che_duoc_recipes.txt`.

## FIX-21c (21/12)
Brief: `.ai/briefs/FIX21c_loi_con_lai.md`. Đặc tả: `SUA_LOI/2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md` mục 3.
- **A3 Đánh theo Key:**
  - `lua/kl3d_ui_helpers.lua` (`FightStep`): tìm Key qua `KL3DUI.PlayerFind(keyName, x, y, 80)` thay cho `NpcFind`; không thấy thì đánh như 1:1 và log 1 lần mỗi 60 s `"Key '<tên>' không ở gần"`.
  - `src/KL3DAuto.Gui/MainForm.cs`: thêm mục cuối menu chuột phải `_lvMenu` **"Đặt làm Key nhóm"** lưu `group.key.<nhóm>=<Tên>` vào cấu hình chung `.ini`; `FindGroupLeaderName` trả đúng Key nhóm (nhân vật chính là Key thì trả rỗng; chưa đặt thì trả rỗng và log 1 lần); kiểm tra `_numGroup` đã có sẵn trong `_controlKeys` (lưu theo nhân vật, mặc định 1).
- **A4 Tự thoát game khi xong ngày:**
  - `src/KL3DAuto.Gui/MainForm.cs` & `AccountContext.cs`: trong `StopQuestBox`, sau khi bỏ tích ô vừa dừng sẽ đọc lại `ReadConfigForAccount(acc)` và chỉ thoát khi `!AnyModuleOn`; thoát mềm bằng `CloseMainWindow()`, sau 10 s chưa thoát mới `Kill()` (kiểm theo nhịp trong `TickAccount`, không chặn UI).
  - Menu "Tự thoát game khi xong ngày" và "Tự chạy lại sau 00:05" loại trừ nhau (tích cái này bỏ tích cái kia và log lý do).
  - Cờ chạy lại SM/TN lưu bền vào `acc.Settings` (`auto.reset0h.sm`, `auto.reset0h.tn`, `auto.reset0h.date`).
- **A5 Tự đổi Pet:**
  - `lua/kl3d_ui_helpers.lua` (`AutoSwitchPet`): máy trạng thái `KL3DUI._petSw = { phase, from, to, at, tries }`: `Go_Relax(from)` → chờ ≥ 3 s → `Go_Fight(to)` (kiểm `ActivePetIndex() == to`, thử tối đa 3 lần cách 5 s; hỏng thì `Go_Fight(from)` và trả `SWITCH_FAIL`). Không trả `NO_ACTIVE` dừng hẳn khi đang chuyển.
- **B1 Trị liệu / sửa đồ:**
  - `lua/kl3d_ui_helpers.lua` (`HealAndRepairAtCity`): chỉ gọi `RepairAll` khi `IsNpcShopOpen()` đúng và cách lần trước ≥ 60 s; đi tới NPC bằng `GAutoAdapter.MoveTo(x, y, sc, nowMs, 3)`; `NO_NPC` 3 lần liên tiếp ở một thành thì log 1 dòng kèm tối đa 15 NPC gần từ `KL3DUI.ListNpcs()` rồi bỏ qua thành đó tới khi đổi map.
  - `src/KL3DAuto.Gui/MainForm.cs` (12d): thay `string.IsNullOrEmpty(acc.ModuleStatus)` bằng `!cfg.AnyModuleOn`.
- **B2 Triệu tập:**
  - `src/KL3DAuto.Gui/AccountContext.cs` & `MainForm.cs`: thêm `SummonMap/SummonX/SummonY/SummonUntil`; nút Triệu tập chỉ đặt đích cho acc **cùng nhóm** (hạn 3 phút, bỏ điều kiện Tự theo); trong `TickAccount` còn hạn thì gọi `GAutoAdapter.MoveTo(x, y, sc, now, 3)` mỗi 3 nhịp, tạm dừng `FightStep`, tới nơi (`ARRIVED`) hoặc hết hạn thì xóa đích và log.
- **B3 Gom quái:**
  - `lua/kl3d_ui_helpers.lua` (`FightStep`): dời đoạn Gom xuống sau bước tính `prioTok/ignTok` và kiểm ra khỏi bãi; lọc bỏ quái chết, pet của mình và quái khớp Bỏ qua, chỉ lấy quái trong Tâm đánh và trong bán kính bãi (nếu bật), xếp Ưu tiên lên đầu rồi theo khoảng cách, chọn mục tiêu bằng `Player:TalkToNpc(pick.sid)`.
- **B4 Scene 184 (Lôi đài, bỏ gán Mạn Đà):**
  - Bỏ Mạn Đà = 184 ở `GAutoAdapter.MON_PHAI[184]`, `KLMapGraph.Npcs`, `KLQuest.MENPAI_MAP[12]`, `ModAcTacAcBa.MENPAI_MAP[12]` / `SECT_KEYS`, `ModSuMon.GIVER[184]` / `SECT[12].sc` / `SRV[592]` / `SECT_NAME_SCENE["man da*"]`; đặt `-1` (chờ Sandy xác minh); SM và AT-AB dừng với `KHONG_RO_MAP` khi chưa rõ map.
  - `lua/gauto_adapter.lua`: khi bấm dịch trạm dòng Mạn Đà (opt 9 / chữ "mạn đà") và đổi map, log `"[MP] Man Da scene = <scene>"`.
- **B5 Core/Lua nhúng:**
  - `src/KL3DAuto.Gui/MainForm.cs`: thêm `IsPackagedRuntime()` (chỉ true khi `EmbeddedRuntime.RuntimeDir` khác rỗng và cạnh exe không có `KL3DAuto.Core.dll` lẫn `..\lua\kl3d_ui_helpers.lua`); chạy `bin\KL3DAuto.Gui.exe` ưu tiên `bin\` và `lua\` như trước.
- **B6 Sắp túi:**
  - `lua/kl3d_ui_helpers.lua` (`PackUpBag(force, nowMs)`): giãn nhịp 60 s bằng `nowMs` thay `os.clock()`; sửa 2 chỗ gọi trong `MainForm.cs` truyền `now` / `NowMs()`.
- **C1, C2, C7, C9 & VER:**
  - `lua/modules/mod_su_mon.lua`: sửa `px, py` trong `TalkGiver` (C1); `FindSM` tra bảng `SECT_SCRIPTS` dựng từ `ModSuMon.SECT[*].script` thay cho dải 229000–229035 (C2); xóa ghi chú phái mới cũ (C9); đổi `ModSuMon.VER` thành `"SM-12 (21/12)"`.
  - `src/KL3DAuto.Gui/MainForm.cs` (`SplitGameWindows`): khi `targets.Count > cols * rows` thì tự tăng `rows = ceil(count / cols)` (C7).
- Cần build lại `KL3DAuto.Gui.exe` để các sửa C# có hiệu lực.

## FIX-22 (25/12): 8 lỗi tái diễn trong log 22–24/12
Spec: `SUA_LOI/2026-12-25_SPEC_FIX22_8_LOI_LOG_22_24_12.md`, review: `SUA_LOI/2026-12-25_REVIEW_FIX22.md`. agy viết code, Claude review.
- **Ra Thành Bang (297)** (`mod_q_bang.lua`): chờ Trịnh Vô Danh 10 s, đóng hộp thoại lạ (thông báo máy chủ), nói lại 3 lần, thử 3 vòng rồi mới dừng. `gauto_adapter.lua`: bỏ cảnh báo sai "qua cong mong sang map" do `expectScene` sót.
- **Kỹ Thuật 600014**: Q mới cùng memo vẫn đếm lại 15 phút; đang đánh có mất máu thì trần 30 phút.
- **Trồng trọt**: `MainForm.cs` xử lý `TT_DUNG` (bỏ tích riêng Trồng trọt); tích lại ô là chạy tiếp.
- **Thương nhân**: nhận phiếu thử 3 vòng cách 20 s, log hộp thoại; mọi mã dừng hẳn đổi sang `TN_DUNG_*` để GUI bỏ tích; tích lại ô là chạy tiếp.
- **Tàng Bảo Đồ 229020** (`mod_tang_bao_do.lua`): nhận biết đã gọi ra quái qua `v5` đổi / quái "đoạt bảo" / hết lệnh; chưa gọi ra thì dùng lại lệnh mỗi 8 s; ưu tiên quái "đoạt bảo"; giới hạn 6 phút không tiến triển (trần 20 phút).
- **Xuống ngựa**: chờ sau đổi map / vừa lên ngựa; hỏng lần 1 thì gỡ buff cưỡi (`Player:DispelBuffByIndex`, Core chưa có hàm xuống ngựa riêng).
- **Dịch trạm**: không khớp tên thì dùng NPC gần nhất trong 5 ô và ghi tên thật; NPC từ chối 3 lần thì đổi ông khác.
- **Hộ tống Khuếch Trương**: đánh lại quái sống bị `badSid` cạnh đệ tử (tối đa 12 lần), `TU_CHOI` thì tiếp tục hộ tống; kẹt thì rời phó bản chuyển chữ khác, không dừng cả Q bang.

## FIX-23 (25/12): Q1/Q2/Q3 Tô Châu tự bỏ tích khi đủ số vòng
Spec: `SUA_LOI/2026-12-25_SPEC_FIX23_Q123_BO_TICH_KHI_DU_VONG.md`. agy viết code, Claude review.
- **Nguyên nhân**: chỉ dừng khi MỌI ô đang tích đều đủ vòng; số vòng đếm lúc nhận Q; lúc 02:03 nhận nhầm Q2 khi đang nhận Q3 (hộp thoại Hoa Kiếm Vũ mở sẵn).
- `lua/modules/mod_q12_to_chau.lua`: ô nào trả đủ số vòng thì trả `Q12_XONG_Qx`, ô khác chạy tiếp; đếm lúc trả xong (`C.DemTra`); đóng hộp thoại khi đứng xa NPC cần gặp; không ghi nhầm mã Q của ô khác.
- `MainForm.cs`: đếm theo `Q12_Qx_DA_TRA`, bỏ tích riêng ô khi có `Q12_XONG_Qx`, đổi tooltip.
- Không thêm hàm Core: đây là logic đếm và ô tích của Auto, thao tác với game giữ nguyên.
- Đã kiểm: biên dịch Lua 5.0.1, build GUI, giả lập 5 tình huống. Chưa thử trong game.

## SM-13 (25/12): Q Sư Môn loại 3 (đốt đuốc Minh Giáo)
Spec: `SUA_LOI/2026-12-25_SPEC_SM13_DOT_DUOC_MINH_GIAO.md`. Brief: `.ai/briefs/SM13_dot_duoc_minh_giao.md`.
- `lua/modules/mod_su_mon.lua` (`WorkType3`, `ModSuMon.VER = "SM-13 (25/12)"`):
  - **R5 (chuẩn vùng):** `inRect` kiểm đúng map và `rect[1] <= px < rect[3]`, `rect[2] <= py < rect[4]` (số thực); có `rect` thì `inArea = inRect`, chưa vào vùng vẫn gọi `MoveTo` (dung sai 3, khoảng cách <= 3 thì dung sai 1) kể cả khi cách điểm <= 5 ô, trả `SM_VP_CHUA_VAO_VUNG` nếu `ARRIVED` mà vẫn ngoài vùng (quá 20 s liên tục thì `AbandonOrStop` với `KHONG_VAO_DUOC_VUNG`). Phái mới không có `rect` giữ cách cũ.
  - **R2:** đưa đoạn chờ `qs.usedAt` 4000 ms (`SM_VP_CHO`) lên trước phần di chuyển.
  - **R1:** khi `inRect`, theo dõi đứng yên qua `qs.vpX/vpY/vpAt` (dịch < 0,8 ô đủ 2,5 s, có xử lý đồng hồ lùi) -> `standOk` bỏ qua `MoveTo` để xuống ngựa và dùng món luôn.
  - **R3:** nếu đã dùng `standOk` để bấm món mà `qs.useTries >= 2` (Q chưa xong) thì đặt `qs.vpGan = true`, bỏ R1 cho Q đó để đi gần điểm hơn; giữ giới hạn 4 lần `DUNG_VP_HUT`.
  - **R4 & R6:** log 1 lần mỗi Q khi kích hoạt `standOk` ở khoảng cách > 5 ô (map, vùng, vị trí đứng, điểm Q, khoảng cách); dòng log "dùng vật phẩm loại 3" bổ sung cuối dòng `pos`, `d`, `act` (`KL3D_ActionState`), `cuoi` (0/1 đọc ngay trước khi bấm).
  - **SM-13b (điểm Q ngoài vùng):** nếu `aim` không nằm trong vùng nào mà phải chọn vùng gần nhất (`rectDoan = true`), giữ `rect`/`areaIdx` để chọn món nhưng đặt `vung = nil` cho mọi kiểm vùng (`inRect`, `inArea`, `tol`, `needMove`, `vpNgoaiAt`, log R4) để chạy theo khoảng cách <= 5 ô như phái không có vùng.
- Không thêm hàm Core: đây là logic quyết định trong Lua, dùng món vẫn qua `ActivateBagItem`.
- Đã kiểm: biên dịch Lua 5.0.1, giả lập 7 tình huống. Chưa thử trong game.

## LOG-01 (26/12): Đợt A — log đủ thông tin (phiên, file lỗi riêng, nguyên nhân game tắt, SEH chi tiết, che tên đăng nhập)
Spec: `SUA_LOI/2026-12-26_SPEC_LOG01_GOM_LOG_LOI.md`. Brief: `.ai/briefs/LOG01a_log_du_thong_tin.md`.
- **`src/KL3DAuto.Gui/ErrorLog.cs` (mới):**
  - `LogMask`: che tên đăng nhập (`MaskUser`, `MaskNames` ưu tiên tên dài và kiểm ranh giới từ) và đường dẫn Windows (`MaskWindowsPath`).
  - `ErrorLog`: tạo/đọc nhãn máy ngẫu nhiên `MAY-xxxx` tại `%LOCALAPPDATA%\LinhNXAuto\nhan.txt`, băm SHA256 8 ký tự cho exe / Core.dll / thư mục `lua/`, ghi dòng `PHIEN:` đầu phiên và khi qua ngày mới vào `Auto_yyyy-MM-dd.log`, ghi file lỗi riêng `Loi_yyyy-MM-dd.log` kèm gộp lỗi lặp 5 phút (`=== LAP ...`), `ReportException` gọi được từ mọi luồng, dọn log giữ 7 ngày và tối đa 200 MB (không xoá file hôm nay).
- **`src/KL3DAuto.Core/dllmain.cpp` (A5):**
  - `SehLoc(EXCEPTION_POINTERS*)` ghi chi tiết SEH (mã lỗi, `module+offset`, `doc`/`ghi` với `0xC0000005`, tên kiểu C++ từ ThrowInfo với `0xE06D7363`, tối đa 8 khung gọi đi theo chuỗi EBP trong `[StackLimit, StackBase)`) vào bộ đệm tĩnh bằng `_snprintf_s(..., _TRUNCATE, ...)`, không cấp phát bộ nhớ, mọi đọc bộ nhớ ngoài bọc `__try/__except`.
  - Đăng ký `KL3D_LastSeh()` (lấy và xoá lỗi SEH của lệnh `wParam=0`) và `KL3D_CoreVer()` (`__DATE__ " " __TIME__`).
- **`lua/gauto_adapter.lua` (A6):** tăng hàng đợi `GAutoAdapter.LogQ` từ 30 lên 100 dòng, đếm `LogLost` và chèn `(mất N dòng log)`, giới hạn mỗi lần `PopLog` tối đa 30.000 byte (luôn lấy ít nhất 1 dòng).
- **`src/KL3DAuto.Bridge/KL3DMemory.cs` (A3):** thêm `DyingProcess`, `TakeDying()`, giữ handle mapping chỉ đọc `_hMapRead` (chỉ map 4 KB đầu, không đụng `SECRET_OFFSET`, che lệnh `KL3DLogin`), lưu `LastExitCode`/`LastPendingCmd` trong `TryAutoAttach` trước khi `Dispose`, đóng mapping trước process handle.
- **`src/KL3DAuto.Gui/AccountContext.cs` & `MainForm.cs` (A1–A4, A8):**
  - `Main()` gắn `ThreadException`, `UnhandledException` và gọi `ErrorLog.Clean()`.
  - `WriteLogFile` chuyển sang `ErrorLog.WriteAuto`; `SetPhien` lúc mở và khi `CheckLuaFilesChanged` phát hiện Lua đổi; `AppendLog` nạp 40 dòng gần nhất vào `acc.RecentLog`.
  - Tách phát hiện lỗi khỏi báo động (`MAT_KET_NOI`, `TU_VONG`, `DUNG_IM` dùng bộ đếm riêng `CheckIdleReport`, `HIEN_THANH_QUAI`, `CORE_BAN`, `LUA_ERR`, `SEH_ERR`, `MODULE_DUNG`, `AUTO_LOI`); hỏi `KL3D_CoreVer()` 1 lần mỗi lần gắn game và `KL3D_LastSeh()` sau `PopLog`.
  - Theo dõi game tắt qua `_choMaThoat` (mã thoát, lệnh cuối chưa xong, tra Event Log `Application` ở ThreadPool sau 5 s, phân loại `GAME_CRASH`/`GAME_TAT`, phân biệt Auto tự đóng qua `AutoClosedAt`/`ManualExitAt`), xả nốt khi `OnFormClosed` và `ErrorLog.Flush(false)` mỗi 5 s.
- **`src/KL3DAuto.Gui/GLogin.cs` (A7):** che tên đăng nhập trong `Say()` và 3 chỗ log thêm/sửa/xoá profile (kể cả User cũ và User vừa xoá).
- **`Build_Auto.bat`, `Build_Standalone.bat`, `src/KL3DAuto.Gui/KL3DAuto.Gui.csproj`:** thêm `ErrorLog.cs`, `LogPack.cs` và tham chiếu `System.IO.Compression.dll`.
- **Đợt B — đóng gói và gom log** (Brief: `.ai/briefs/LOG01b_dong_goi_va_gom.md`):
  - **`src/KL3DAuto.Gui/LogPack.cs` (mới, B1):** tách 2 lớp `LogPacker` (lõi biên dịch độc lập với `ErrorLog.cs`) và `LogPackForm`. Chỉ đóng gói `Auto_yyyy-MM-dd.log`, `Loi_yyyy-MM-dd.log` trong `soNgay` ngày gần nhất và `THONG_TIN.txt` sinh trong bộ nhớ; đọc với `FileShare.ReadWrite`; che 2 lượt (quét thêm tên đăng nhập cũ theo 2 mẫu log, `LogMask.MaskNames`, `LogMask.MaskWindowsPath`, và tên tài khoản Windows dài ≥ 3 ký tự); ghi bằng `ZipArchive` qua file `.tmp` rồi đổi tên, trùng tên thêm `_2`, `_3`; nhớ tên người gửi tại `%LOCALAPPDATA%\LinhNXAuto\nguoi_gui.txt`; tạo zip ở Desktop và mở `explorer.exe /select,"..."`.
  - **`src/KL3DAuto.Gui/MainForm.cs` (B1):** thay mục Help `Xuất file lỗi LoiDuLieu.txt` bằng `Đóng gói log gửi lỗi...`, bỏ `ExportLogFile`, gọi `ErrorLog.Flush(true)` trước khi đóng gói và truyền `User` của mọi `LoginProfile` từ `_glogin.Profiles`.
  - **`tools/Gom_Log.ps1` (mới, B2):** script PowerShell 5.1 gom file từ `LOG_LOI\NHAN\` vào `DA_GOM\<nhãn>\<yyyy-MM-dd>\` (không ghi đè, trùng SHA256 chuyển sang `NHAN\TRUNG\`), kiểm tra an toàn zip bằng `ZipArchive` (chặn `..`, đường dẫn tuyệt đối, `:`, > 200 entry, > 200 MB cả khai báo lẫn byte thật, chỉ giải `.log`/`.txt` khớp `^[A-Za-z0-9._-]+$`), hỗ trợ `.log` lẻ, dựng lại `LOG_LOI\TONG_HOP.md` (chống trùng bản ghi giữa các zip, gộp theo loại + chi tiết bỏ chữ số, sắp theo số lần giảm dần, escape ký tự phá bảng Markdown).
  - **`../.gitignore`, `LOG_LOI/README.md` (B3):** chặn `Auto/bin/logs/`, `Release/logs/`, `Release.7z`; cập nhật hướng dẫn đóng gói và gom log.
- Sửa sau review (brief `.ai/briefs/LOG01c_sua_review1.md`): thừa BOM ở 2 file mới, `Gom_Log.ps1` gộp sai lỗi có dấu `|` và dừng khi số lần quá lớn, tên zip luôn theo nhãn máy.
- Đã kiểm ngoài repo: build Core, Bridge, GUI, bản 1 file; biên dịch Lua 5.0.1; T5 đến T10 đạt. Chưa thử trong game (T1 đến T4, T11 đến T14). `bin` và `Release` chưa build lại.

## GHOST-02 (26/12): Mục "Thử GHOST" trên menu chuột phải
Spec: `SUA_LOI/2026-12-26_SPEC_GHOST02_THU_GHOST_MENU.md` (dựa trên GHOST-01 / 46w). Không sửa Lua, không sửa Core.
- **`src/KL3DAuto.Gui/AccountContext.cs`:** thêm cuối class các trường `GhostTest`, `GhostTestStart`, `GhostTestSceneAt`, `GhostTestPollAt`, `GhostTestEnding`.
- **`src/KL3DAuto.Gui/MainForm.cs`:**
  - Thêm mục `_miGhostTest` ("Thử GHOST (giả lập hiện thành quái)") kèm `ToolStripSeparator` và tooltip vào cuối `_lvMenu`; hàm `MenuGhostTest` áp cho các dòng đang chọn (bỏ qua và log lý do nếu không trong game / chưa tiêm Core / chưa nạp hồ sơ / đang ghost thật; bấm lại khi đang thử thì hủy thử).
  - Trong vòng đọc snapshot (khu vực GHOST-01): khi `acc.GhostTest` và tên đọc được khớp `ProfileCharName` thì gán tạm `readName = "GHOST_TEST"` để đi qua đúng nhánh `isGhost` và nhánh hết lỗi của GHOST-01; truyền chuỗi rỗng vào `KL3DAuto.GhostBegin` khi đang thử để Lua không tự kết thúc sớm do `Player:GetName()` vẫn là tên thật; không tăng `GhostCountToday`, không gọi `ReportError`/`RaiseAlarm` sau 3 phút (chỉ log và hủy thử), dùng tiền tố `[GHOST][TEST]`.
  - Theo dõi `KL3DAuto.Ghost.phase` mỗi ~1 s: thấy `DA_DOI` thì đặt mốc 20 s rồi kết thúc giả lập (để nhánh hết lỗi của GHOST-01 gửi `GhostEnd` và log); thấy `DUNG` thì log và kết thúc thử; hủy thử ngay nếu MySelf rỗng, tên đọc được khác tên thật (nhường luồng thật), hoặc đổi nhân vật (`SwitchProfile`).
- Chưa build GUI và chưa thử trong game theo yêu cầu.

## 47h. [MP-NPC] Sửa tên/toạ độ NPC dịch chuyển phái mới theo dữ liệu Tiên nhân chỉ lộ (26/12/2026)
Nguồn: `bin/kl_map_graph_raw.txt` dòng 1961, 2462, 2472, 2494.
- File đã sửa: `lua/gauto_adapter.lua`, `lua/kl_map_graph.lua`.
- 4 thay đổi:
  - `[435]` Mộ Dung: `"Đặng Vân Nhân"` -> `"Đặng Vạn Nhận"` (toạ độ `27, 137` giữ nguyên).
  - `[318]` Vạn Kiếm Cốc (`Cẩn Hành`): `y = 83` -> `y = 86` (`x = 60` giữ nguyên).
  - `[437]` Ác Nhân Cốc (`Tôn Tam Bá`): `x = 123` -> `x = 120` (`y = 150` giữ nguyên).
  - `[438]` Côn Luân (`Lục Song Song`): `x = 93, y = 43` -> `x = 96, y = 44`.
- Chưa thử trong game.

## 47i. [Q3-01] Q3 Tô Châu: giết Sơn Trại Đại Vương xong tự ra phó bản (27/12/2026)
Spec: `SUA_LOI/2026-12-27_SPEC_Q3_01_TU_RA_PHO_BAN.md`.
- File đã sửa: `src/KL3DAuto.Core/dllmain.cpp`, `lua/kl3d_ui_helpers.lua`, `lua/modules/mod_q12_to_chau.lua`, `src/KL3DAuto.Gui/MainForm.cs`.
- Thay đổi theo từng file:
  - `src/KL3DAuto.Core/dllmain.cpp`: thêm 2 hàm Core đăng ký sang Lua có bọc `__try/__except`: `KL3D_MobHpRaw(sid)` trả máu thô float không làm tròn và cờ chết (`f == 0.0f`), và `KL3D_ClientMapId()` dò động `GetCurrentSceneName` theo mẫu 27 byte (không khớp tự tắt) để đọc số map client tại `[define+0]`.
  - `lua/kl3d_ui_helpers.lua`: trong `IsFixedSceneForCorePos` cho map Q3 dùng toạ độ thật từ Core (`KL3D_SelfPos`); thêm `KL3DUI.IsQ3Leaving()` (kèm tự hết hạn và khôi phục `SetAutoTrain`) để tạm ngưng `AutoLoot`, `LootBoxStep`, `FightStep` khi đang ra phó bản; trong `LootBoxStep` khi ở map Q3 gọi `AutoRunToTarget(x, y)` 2 tham số.
  - `lua/modules/mod_q12_to_chau.lua`: nhận map Q3 chung qua `ModQ12.IsQ3Map` (tên "Dã ngoại trại phỉ" + hiệu chuẩn `KL3D_ClientMapId == 80` tại Tô Châu, lỗi tự lùi về tên); xác nhận "Sơn Trại Đại Vương" chết qua `KL3D_MobHpRaw` đúng 0 liên tục 2 giây (tính giờ chết từ `g.bossZeroSince` để chờ nhặt 5–8 giây đúng từ lúc boss chết thật) hoặc sổ Q3 chuyển `DANG_LAM -> XONG`, lưu/khôi phục trạng thái qua file `kl3d_q3_<tên>.txt`; `ExitConfirmGate` chỉ Duyệt bảng khớp "rời khỏi phụ bản" khi boss đã chết, đang ra và cách cổng `(10,21)` <= 3 ô, còn lại Huỷ (dò hàm Huỷ trong env, fallback ẩn bảng, log hàm env 1 lần); `StepQ3RaPhoBan` chờ nhặt 5 giây / tối đa 8 giây (túi đầy bỏ qua), tạm ngưng đánh/nhặt/theo sau (kèm `Player:StopFollow()` nếu không phải trưởng nhóm và bị giữ chân), đi ra `(10,21)` bằng `AutoRunToTarget(x, y)`, bước ra `(11,28)` rồi vào lại nếu đứng sẵn vùng cổng mà chưa hiện bảng (thử 3 lần cách 8 giây, tối đa 2 phút, hết lượt chỉ dừng riêng Q3 `Q12_Q3_KHONG_RA_DUOC`), xử lý nhân vật chết hồi sinh tính lại giờ và log đầy đủ trạng thái mỗi lần đổi.
  - `src/KL3DAuto.Gui/MainForm.cs`: không để `goHomeBagFull` chặn bước ra khi đang ở map Q3; xử lý `Q12_Q3_KHONG_RA_DUOC` chỉ bỏ tích riêng Q3 và báo `MODULE_DUNG`; chặn lệnh theo sau khi `KL3DUI.IsQ3Leaving()`; gọi `ModQ12.ExitConfirmGate()` định kỳ độc lập với `Step` và ô "Tự bấm đồng ý chuyển cảnh"; chặn `DoConfirm` trong map Q3.
- Tình trạng kiểm: code trên bản sao, đã biên dịch Lua 5.0.1 và giả lập 19 tình huống ngoài game, CHƯA thử trong game; chưa kiểm: tên hàm Huỷ thật, chữ đọc từ bảng, số map client `[define+0]`, tự đi khi đang theo đội.

## 47j. [FIX-27] Sửa các lỗi ngày 27/12/2026
Spec: `SUA_LOI/2026-12-27_SPEC_FIX27_LOI_TRONG_NGAY.md`.
- File đã sửa: `lua/modules/mod_thuong_nhan.lua`, `lua/modules/mod_tang_bao_do.lua`, `src/KL3DAuto.Gui/LoginProfiles.cs`, `src/KL3DAuto.Gui/GLogin.cs`, `src/KL3DAuto.Gui/AccountContext.cs`, `src/KL3DAuto.Gui/MainForm.cs`.
- Thay đổi theo từng mục F1–F5:
  - **F1 (Thương nhân đếm thiếu lượt — `lua/modules/mod_thuong_nhan.lua`):** bọc 1 lần `QuestFrameOptionClicked` để ghi dấu `st.traTay` (gồm thời điểm, tiền phiếu, tổng số hàng trong túi, lưu/nạp cùng file trạng thái nhân vật, tương thích dòng cũ không có `goods`) khi bấm trả phiếu ngoài Auto tại thành mình; trong `Step` gộp logic cộng lượt vào `CompleteTraTay`, chỉ cộng khi phiếu mất liên tiếp >= 1 giây hoặc tiền giảm mà tổng hàng không tăng, giữ trạng thái `TN_CHO_XAC_NHAN_TRA_TAY` tối đa 10 giây (không mua bán/trả, tự thoát nếu đổi map/túi lỗi/tick lùi); khi phiếu mất không có dấu hiệu thì chờ xác nhận 1 giây (`TN_CHO_XAC_NHAN_MAT_PHIEU`) rồi log 1 lần không cộng lượt; `_NhanRoundFail` đủ 3 vòng vì bấm 5 lần không có phiếu và `todayTurns >= 7` thì dừng với `TN_DUNG_CO_THE_HET_LUOT` (không báo lỗi, không tự thoát game).
  - **F2 (Tự đăng nhập lại khi Launcher đang cập nhật — `src/KL3DAuto.Gui/LoginProfiles.cs`, `src/KL3DAuto.Gui/GLogin.cs`, `src/KL3DAuto.Gui/MainForm.cs`):** thêm `GameFolder.IsLauncherRunning(dir)` kiểm `Launcher.exe` cùng thư mục game qua `QueryFullProcessImageName` (`PROCESS_QUERY_LIMITED_INFORMATION`, không đọc được đường dẫn coi là đang chạy); trong `GLoginManager` chặn các lần tự mở game (`IsAutoLaunch`, bỏ nhánh `Profile.GameDir`, dùng `GetGameDir()`), kiểm mỗi 2 giây, chờ thêm 8 giây sau khi Launcher tắt, giữ nguyên `Relogs`/`PhaseSince`, quá 10 phút thì `Stop` và gọi báo động `OnAlarm`.
  - **F3 (Báo động nhầm khi người dùng đóng game — `src/KL3DAuto.Gui/AccountContext.cs`, `src/KL3DAuto.Gui/MainForm.cs`):** quét bảng TCP IPv4 (`GetExtendedTcpTable`) mỗi 3 giây một lần cho mọi game để lưu mốc `LastTcpEstablishedAt` theo PID; khi PID mất thì hoãn quyết định trong `PendingGameExit` tới khi có mã thoát (hoặc quá 5 giây / `Dying == null`), chỉ bỏ qua báo động và ghi log "game đã đóng" khi mã thoát = 0, nhân vật chưa mất trước khi thoát và còn kết nối TCP ESTABLISHED trong 10 giây cuối; mọi trường hợp khác báo động `MẤT KẾT NỐI` và ghi lỗi như cũ.
  - **F4 (Thương nhân mua hụt — `lua/modules/mod_thuong_nhan.lua`):** mỗi lần mua hụt ghi 1 dòng log đủ món, giá, tiền phiếu, số ô túi thương nhân trống, tồn kho đọc được, `buyMiss` và câu game báo (`KL3DUI._lastSysMsg`, đọc trước khi xoá, không đổi mã hai lần); hụt liên tiếp từ lần 3 trở đi đóng cửa hàng và hộp thoại NPC, đặt lại đủ trạng thái như `ReopenShop` (`maxAfford`, `targetLogKey`, `pendingBuy`, `shopReopenAt`), chờ 5/10/20/30 giây (`TN_CHO_MUA_LAI`, không chặn trả phiếu/bán/đổi map, tự hết nếu tick lùi).
  - **F5 (Tàng Bảo Đồ — `lua/modules/mod_tang_bao_do.lua`):** chỉ thêm log chẩn đoán mỗi lần dùng Trừng ác lệnh (lần thứ, map hiện tại/map Q, toạ độ Q, toạ độ thật 1 chữ số lẻ, khoảng cách, `v5`, `okUse`) và 1 dòng câu game báo trong 2 giây sau đó, không đổi luồng điều khiển hay `State`.
- Giới hạn & tình trạng kiểm: F1 chỉ nhận ra lần trả phiếu bấm qua hàm hội thoại Lua của game (`QuestFrameOptionClicked`); F3 dựa vào bảng TCP (`GetExtendedTcpTable`, lỗi đọc bảng sẽ quay về báo động như cũ); CHƯA thử trong game.

## 47k. [QB-19] Phó bản Q bang: kẹt đường không còn làm đổi sai hệ số toạ độ (27/12/2026)
Spec: `SUA_LOI/2026-12-27_SPEC_QB19_KHOA_HE_SO_TOA_DO.md`.
- Lỗi: 27/12 16:34:35 hệ số map 93 đo đúng 5,00 bị đổi thành 4,41 sau 3 lần kẹt ở (46,44) khi đi tới (53,50); nhân vật đi lạc tới 16:39:04.
- **A + B (`lua/gauto_adapter.lua`):** thêm `GAutoAdapter.SoViTriCore`. Khi kẹt từ 2 lần hoặc KET_HAN, đối chiếu vị trí đang đọc với `KL3D_SelfPos`: lệch không quá 1,5 ô thì giữ hệ số, coi đích là không tới được; lệch thật thì lấy hệ số từ Core; số đo không rõ thì giữ nguyên. Core không đọc được thì giữ cách cũ. Áp cho cả 3 chỗ học / bỏ hệ số trong `MoveTo`.
- **C (`lua/modules/mod_q_bang.lua`, chỉ Khuếch Trương):** điểm tuần tra bị `AwayFromDoor` đẩy ra khỏi cửa thì kẹt 2 lần là bỏ, sang điểm kế; bỏ liên tiếp đủ 2 vòng mà không tới được điểm nào thì ngừng tuần tra, đánh quanh chỗ vào.
- Kiểm: 21 file Lua đúng cú pháp trên LuaPlus của game; giả lập ngoài game và chạy lại giả lập Q3-01 đạt. CHƯA thử trong game. Chưa xác định được (53,50) có đi tới được không vì không đọc được lưới đường đi của map này.

## KEY-01 (27/12/2026): Đánh theo Key = đánh đúng mục tiêu của đội trưởng

Trạng thái: code trên bản sao `.ai/key01/` (nền là bản Auto đang chạy ở `wt_fix27`), đã build và chạy giả lập Lua đạt; **chưa thử trong game, chưa đưa vào Auto đang chạy, chưa commit**.

- Core: `KL3D_KeyTarget` (đọc tổ đội, đội trưởng, mục tiêu, trạng thái ra chiêu) và `KL3D_SelectTarget` (chọn mục tiêu bằng hàm của game). Dò bằng 4 mẫu byte và RTTI, không khớp thì `TAT` và đánh như 1:1.
- Lua: `KL3DUI.KeyStep` thay khối Key cũ trong `FightStep`. Tắt AutoHit khi theo Key, vì AutoHit tự đổi sang quái gần nhất. Đội trưởng nghỉ quá 5 giây thì chờ; không đánh người chơi; không nhặt khi đang đánh theo.
- Khuất đội trưởng: acc cùng máy chạy tới, khác máy đứng chờ. Không có đội thì dùng "Đặt làm Key nhóm".
- GUI: trạng thái "Theo Key", "Chờ Key đánh", "Chạy tới Key", "Key ở xa"; đứng chờ Key không báo động đứng im.
- Ra đòn dùng `SetMainTargetFromList` (hàm C++ của game đăng ký trong Lua), vì Core gọi lại chỉ lặp cùng một đường.
- Đặc tả: `2026-12-27_SPEC_KEY01_DANH_THEO_DOI_TRUONG.md`.

## PB-01 (26/12): Phó bản Kỳ Cuộc, Ác Tặc, Ác Bá theo iAuto
Spec: `SUA_LOI/2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md` (Phần A, B, C). Brief: `.ai/briefs/PB01a_nen_chung.md`, `.ai/briefs/PB01b_gio_map_uu_tien.md`, `.ai/briefs/PB01b2_thu_tu_nap.md`, `.ai/briefs/PB01c_tu_choi_boss.md`, `.ai/briefs/PB01c2_lv28_40_tu_choi.md`, `.ai/briefs/PB01d_bu_gio_tuc_cau.md`.
- **Đợt 1 (nền chung nhận phó bản, toạ độ, danh hiệu quái, log chẩn đoán):**
  - `src/KL3DAuto.Core/dllmain.cpp`: thêm hàm Lua `KL3D_MobTitles()` trả `"sid,danh hiệu;..."` + trạng thái (dò offset động từ `GetCurTitle` giống `MobHpInitSafe`, kiểm tra chéo offset, sai thì tắt với `TITLE_TAT: ...`, đọc từng đối tượng trong `__try/__except`, giữ nguyên định dạng `KL3D_ListMobs`).
  - `lua/modules/kl_quest.lua`: thêm `SECT_KEYS` dùng chung, `IsRealMap`, `InstMark`, `InstCheck`, `InstPeek`, `InstLog`, `LogNpcReply`; mở rộng `ListMobs(withTitle)` gắn trường `title` khi truyền `withTitle == true` và Core có `KL3D_MobTitles`.
  - `lua/kl3d_ui_helpers.lua` & `lua/gauto_adapter.lua`: thêm `SetInstScene` / `ClearInstScene` / `IsInstScene`; trong phó bản đã đăng ký, `GetPos()` ưu tiên `KL3D_SelfPos` (dự phòng chia `320 / bề rộng`), `SceneScaleInfo` trả nguồn `"pho_ban"`, `UsingCorePos` trả `true` để `MoveTo` không tự học hệ số; `IssueRun` dùng `AutoRunToTarget` 2 tham số khi `IsInstScene`.
  - `lua/modules/mod_ky_cuoc.lua`, `lua/modules/mod_tuc_cau.lua`, `lua/modules/mod_ac_tac_ac_ba.lua`: bỏ nhận phó bản theo số map cố định (`44`, `516`, `48`, `139..147`, `AB_INST`, `LearnedScene`), chuyển sang `InstCheck` / `InstPeek` / `InstMark` / `InstLog` / `LogNpcReply` và dùng `st.instScene`; chuyển `PTS[139..147]` sang `PTS_INST_AB[9..17]` kèm 6 phái mới (Mộ Dung, Đường Môn, Quỷ Cốc, Đào Hoa Đảo, Vạn Kiếm Cốc, Ác Nhân Cốc); đổi `VER` sang `PB-01a (26/12)`.
- **Đợt 2 (bỏ giờ, chọn map Ác Tặc, 6 phái Ác Bá mới, ưu tiên phó bản):**
  - `lua/modules/mod_ac_tac_ac_ba.lua`: bỏ xét giờ (`ShouldRunNow`, `Step`, xoá `IsAcTacTime`, `IsAcBaTime`, `LogWaitOnce`, `GetNowHM`, `AC_TAC_HOURS`, `AC_BA_HOURS`, trạng thái `ATAB_*_CHO_GIO`); thêm `C.AtMap` (0 = ngẫu nhiên 3/4/6/7/8, >0 = đi đúng map, đổi map xoá `st.atMap` / điểm ngẫu nhiên / NPC đang nhắm); thêm bảng `ModAcTacAcBa.PTS_PB` cho Kính Hồ `[5]` và 6 phái mới (`435`, `521`, `197`, `720`, `318`, `437`) tách riêng khỏi `PTS` để giữ nguyên hành vi `mod_su_mon.lua`; đổi `VER` thành `PB-01b (26/12)`.
  - `src/KL3DAuto.Gui/MainForm.cs`: xoá `ATAB_AT_CHO_GIO` / `ATAB_AB_CHO_GIO` khỏi `IdleWhitelistPrefixes`, cập nhật tooltip ghi rõ Auto không xét giờ; thêm `_cboAcTacMap` (`AcTacMapItems`/`AcTacMapIds`/`AcTacMapFromName`) vào cuối `p2.Controls.AddRange` (không lệch khoá `.ini` cũ), chỉnh bố cục hàng 2; thêm `AcTacMap` vào `AccountRuntimeConfig` (đọc cả từ UI và `Settings`) và đẩy `c.AtMap` sang Lua; thêm 6 phái mới vào cuối `AcBaPhaiItems`/`AcBaPhaiMap`; cập nhật `modeText` đưa `AT/AB`, `Kỳ Cuộc`, `Túc Cầu` lên trước `T.Nhân`.
  - `lua/modules/kl_quest.lua`: thêm tham số `nowMs` cho `KLQuest.InstPeek(st, kind, nowMs)`.
  - `lua/modules/mod_thuong_nhan.lua`: thêm `ModThuongNhan.DangCamPhieu(nowMs)` bọc `FindNote`, nhớ kết quả 1 s (có xử lý đồng hồ lùi).
  - `lua/kl3d_auto_main.lua`: thêm `KL3DAuto.PickDungeon(nowMs)` đưa phó bản (AT/AB > Kỳ Cuộc > Túc Cầu; đang trong phó bản nào thì ưu tiên việc đó) lên đầu chuỗi, nhường lượt khi đang ở phó bản việc khác (`IsRealMap == false`, giữ quyết định khi `nil`) hoặc Thương nhân đang cầm ngân phiếu; log 1 lần khi đợi/nhận lượt; cộng bù thời gian chen vào `ModQBang.State.memoAt` khi trả lượt cho Q bang; không tích phó bản nào thì chuỗi cũ chạy y nguyên.
- **Đợt 2b (sửa lỗi thứ tự nạp Lua `kl_quest.lua` / `mod_ac_tac_ac_ba.lua`):**
  - **Nguyên nhân:** `MainForm.cs` (`EnsureAutoLuaLoaded`) nạp `modules\mod_ac_tac_ac_ba.lua` trước `modules\kl_quest.lua`. Trong `mod_ac_tac_ac_ba.lua` có `local Q = KLQuest` và `local SECT_KEYS = (Q and Q.SECT_KEYS) or {}` chạy ngay lúc nạp, nên lần nạp đầu `Q = nil` và `SECT_KEYS` rỗng, gây lỗi `attempt to call field 'InstCheck' (a nil value)`. Bản gốc trước PB-01 cũng có lỗi thứ tự nạp này (lỗi với `TalkAt`, `ListMobs`).
  - **Cách sửa:**
    - `src/KL3DAuto.Gui/MainForm.cs`: trong `EnsureAutoLuaLoaded`, chuyển `@"modules\kl_quest.lua"` lên ngay sau `"gauto_adapter.lua"` (trước `mod_thuong_nhan.lua`), giữ nguyên thứ tự các file khác, thêm chú thích ngắn.
    - `lua/modules/mod_ac_tac_ac_ba.lua`: gán lại `Q = KLQuest` ở đầu `ModAcTacAcBa.Step` và `ModAcTacAcBa.ShouldRunNow`, bỏ `local SECT_KEYS` chụp lúc nạp và bỏ `ModAcTacAcBa.SECT_KEYS` (không có chỗ nào ngoài module đọc), tra trực tiếp `Q.SECT_KEYS or {}` trong `CheckSysMsg`; nếu `KLQuest` vẫn nil thì `Step` trả `"ATAB_CHUA_NAP_KLQUEST"` không lỗi (chạy đúng cả với GUI cũ).
- **Đợt 3 (Phần C — dừng khi NPC từ chối, Kỳ Cuộc nhiều lượt, boss, xuống ngựa, danh sách tin Ác Bá):**
  - `lua/modules/kl_quest.lua`: `InstMark` lưu thêm tham chiếu `KL3DUI._lastSysMsg`; thêm `KLQuest.InstRefused(st, codes)` so mã từ chối trong hội thoại đang mở và câu hệ thống mới (so chuỗi thô và bản dịch `GetDictionaryString` bỏ mã màu `#...`, bỏ qua rỗng/trùng mã/< 8 ký tự); `ListMobs(true)` lưu trạng thái `KLQuest._mobTitleStatus`.
  - `lua/kl3d_ui_helpers.lua`: `HookSysMsg` bổ sung hàng `KL3DUI._sysMsgs` (tối đa 30 câu, có `seq` tăng dần), giữ nguyên `_lastSysMsg`.
  - `lua/modules/mod_ky_cuoc.lua` (`PB-01c (26/12)`): từ chối `FBJR_091019_13` -> `KC_DUNG_HET_LUOT`; dự phòng 5 lần bấm liền cách ≥ 3 s -> `KC_DUNG_CHUA_VAO_DUOC`; ra ngoài không dừng mà ghi "xong lượt N" quay lại NPC đi tiếp (vẫn tương thích `mod_chinh_tuyen.lua`); boss chỉ nhận `"viễn cổ kỳ hồn"` có `hp == 0` (xoá từ dự phòng, `C.BossKeys`, luật 15 ô); ra Tế Thánh mở bảng trước rồi bấm 44000/0 (hoặc `QuestFrameOptionClicked(-1, 44000, 0)` khi bảng đang mở, rồi mới tìm rời/ra/về).
  - `lua/modules/mod_tuc_cau.lua` (`PB-01c (26/12)`): từ chối `FBJR_091019_13` -> `TC_DUNG_HET_LUOT`; dự phòng 5 lần bấm liền cách ≥ 3 s -> `TC_DUNG_CHUA_VAO_DUOC`.
  - `lua/modules/mod_ac_tac_ac_ba.lua` (`PB-01c (26/12)`): từ chối `FZXX_170414_2` (AT) / `FBJR_091019_12` (AB) -> `ATAB_DUNG_AT_HET_LUOT` / `ATAB_DUNG_AB_HET_LUOT`; dự phòng 5 NPC khác nhau liền không vào (bỏ `sid` qua `atBad`/`abBad`) -> `ATAB_DUNG_*_CHUA_VAO_DUOC`; tách `StopAt`/`StopAb` không đụng state việc kia và tự tắt `EnabledAcTac`/`EnabledAcBa`; xuống ngựa trước khi `FightStep`; boss AT (`title ~= ""` và `hp == 0`, chờ 12 s) và boss AB (tên `"ác bá"` và `hp == 0`, chờ 15 s) rồi `Ride(true)` đứng yên `ATAB_*_CHO_RA`, 40 s không quái sống xoá cờ boss không tính lại `sid` cũ, Core cũ/`TITLE_TAT` log 1 lần đi tuần như cũ; `CheckSysMsg` đọc hàng `_sysMsgs` lưu danh sách tin phái (hạn 40 phút, mới nhất trước, xong lượt bỏ tin đó, GUI `C.AbPhai > 0` thắng).
  - `src/KL3DAuto.Gui/MainForm.cs`: thêm nhánh `ATAB_DUNG_AT` và `ATAB_DUNG_AB` gọi `StopQuestBox` đúng ô/cờ và `ReportError` khi `ShouldReportModuleStop`; cập nhật tooltip Kỳ Cuộc, Ác Tặc, Ác Bá.
- **Đợt 3b (Lv28-40 dừng khi phó bản dừng):**
  - `lua/modules/mod_chinh_tuyen.lua`: trong `ModChinhTuyen.Step`, khi kết quả từ `ModKyCuoc.Step(nowMs, true)` hoặc `ModAcTacAcBa.Step(nowMs, "AB"/"AT")` là trạng thái dừng (`KC_DUNG_`, `ATAB_DUNG_AB_`, `ATAB_DUNG_AT_`) và kết thúc bằng `_HET_LUOT` hoặc `_CHUA_VAO_DUOC` thì gọi `Stop(...)` trả `CT_DUNG_KC_*` / `CT_DUNG_AB_*` / `CT_DUNG_AT_*` để `MainForm.cs` tự bỏ tích Lv28-40, tránh gọi lặp vô hạn khi NPC từ chối; giữ nguyên các trạng thái khác (kể cả `KC_DUNG_*` lý do khác -> `CT_KC_XONG_*`) và cập nhật chú thích nhánh Kỳ Cuộc.
- **Đợt 4 (bù giờ cho việc bị phó bản chen, Túc Cầu nhiều lượt):**
  - `lua/modules/kl_quest.lua`: thêm `KLQuest.ShiftTimers(tbl, keys, dt, nowMs)` cộng bù `dt` (chặn trần `nowMs`) cho từng khoá số trong `keys`, bỏ qua bảng nil / khoá nil.
  - `lua/kl3d_auto_main.lua`: giữ nguyên cộng bù `ModQBang.State.memoAt`; bổ sung gọi `ModX.BuGio(dt, nowMs)` qua `pcall` (lỗi thì log 1 lần) lúc phó bản trả lượt (`dt > 0`) cho các module đang tích: `ModSuMon`, `ModTangBaoDo`, `ModQ12` (`Q1`/`Q2`/`Q3`), `ModCauPhuc`.
  - `lua/modules/mod_su_mon.lua`: thêm `ModSuMon.BuGio(dt, nowMs)` bù `State` (`fbOutWaitAt`, `returnAt`, `acceptAt`), `qState` (`gatherLastIncAt`, `fbInAt`, `fbAbandonWait`, `fbWaitDone`, `vpNgoaiAt`, `khoAt`, `foundItemAt`), `qState.gTarget` (`progAt`, `moveAt`, `startAt`, `lostAt`, `lastAt`), `qState.gPatrol` (`at`); khi đang có `qs.fbWaitDone` và `KLQuest.IsRealMap(scene hiện tại) == true` thì xoá `fbWaitDone` và `fbFromSc` (không tăng `fbTries`) để bấm lại từ đầu.
  - `lua/modules/mod_tang_bao_do.lua`: thêm `ModTangBaoDo.BuGio(dt, nowMs)` bù `State` (`cmdUsedAt`, `cmdLastUseAt`, `summonedAt`, `doatBaoHpAt`, `lastDoatBaoAt`, `abandonSince`, `poorSince`, `huyTalkSince`), `pendingAccept.at`, `pendingReturn.at`, `dig` (`usedAt`, `noMobSince`).
  - `lua/modules/mod_q12_to_chau.lua`: thêm `ModQ12.BuGio(dt, nowMs)` bù `pending.at`, `q3pb` (`at`, `raAt`, `arriveAt`).
  - `lua/modules/mod_cau_phuc.lua`: thêm `ModCauPhuc.BuGio(dt, nowMs)` bù `phaseAt`; nếu đang `phase == "CAU"` thì đánh dấu `interrupted = true` để hết vòng không tăng `miss` và xoá dấu khi hết vòng.
  - **KHÔNG bù** (hạn thật của server / giờ thật): Sư Môn `wait15Until`, `wait15TryAt`; Tàng Bảo Đồ `huyAt`, `huyLastTryAt`; Q12 `wait30pUntil` và mọi mốc `os.time` (`bossDeadAt`, giờ tin hệ thống). **Lưu ý:** quái do Trừng ác lệnh / đào bản đồ gọi ra, quả cầu Cầu Phúc, phó bản phái Sư Môn có thể bị server tự xoá/đóng khi hết giờ — Auto chỉ bù giới hạn của chính mình, không biết quái/quả cầu còn hay không.
  - `lua/modules/mod_tuc_cau.lua` (`VER = "PB-01d (26/12)"`): đi nhiều lượt giống Kỳ Cuộc — ra khỏi phó bản không dừng mà ghi "xong lượt N", tắt auto-train, `ClearInstScene`, `State = { turns = N }`, trả `TC_XONG_LUOT_N`, nhịp sau quay lại Vu Thiên Thiên đi tiếp; chỉ dừng khi NPC từ chối (`TC_DUNG_HET_LUOT`) hoặc 5 lần liền không vào được (`TC_DUNG_CHUA_VAO_DUOC`).
  - `src/KL3DAuto.Gui/MainForm.cs`: cập nhật tooltip `_cboxTucCau` phản ánh hành vi đi nhiều lượt và điều kiện dừng mới.
- Chưa làm: đọc khung chat (C6), tổ đội (phần D).
- Chưa build lại Core/GUI và chưa thử trong game.

## KT-01 + CLEAN-02 (27/12/2026): Bộ test tự chạy và dọn mã thừa
- Thêm thư mục `tests/` và `Run_Test.bat`: test Core trên file game thật, Gui/Bridge, 21 file Lua chạy bằng `LuaPlus.dll` của game, so dữ liệu với `TLBB.db` của GAuto, hợp đồng Gui với Lua, kiểm thử đột biến. Không mở game, không đụng game đang chạy.
- Bỏ hàm, biến, trường không ai dùng trong Lua, Gui, Core theo [SPEC CLEAN-02](2026-12-27_SPEC_CLEAN02_BO_CODE_THUA.md). Không đổi hành vi: vết hành vi trước và sau giống hệt nhau.
- Lỗi tìm thấy khi review **chưa sửa**, xem [REVIEW KT-01](2026-12-27_REVIEW_KT01_TOAN_BO_AUTO.md).
- Chưa thử trong game.

## ITEM-01 (28/12/2026): Chặn 4 lỗi dễ làm mất đồ
Theo [SPEC ITEM-01](2026-12-28_SPEC_ITEM01_CHAN_MAT_DO.md). agy sửa, Claude duyệt.
- Thuốc máu, mana nhận theo **mã món** của GAuto, không dò chữ trong tên và mô tả nữa. Sửa dải mã bị lẫn: Ngân Đan Hồ Lô về thuốc máu, Tịnh Bình về thuốc mana, bỏ Ngân Phiếu.
- Đang mở cửa hàng hoặc thương khố thì không tự dùng thuốc, thức ăn thú và đồ theo giờ. Đồ theo giờ được dùng ngay khi đóng cửa hàng.
- "Hủy đồ dỏm" chỉ xét trang bị thật; không huỷ cuốc, liềm, cần câu, thời trang, thú cưỡi. "Giữ VK" nhận mọi loại vũ khí theo mã.
- Lọc nhặt đồ: món chưa đọc được tên thì giữ lại.
- Test: thêm 84 phép thử; tổng 654 đạt, 0 hỏng. Chưa thử trong game.

## HEAL-01 (28/12/2026): Không uống thuốc khi đang cưỡi ngựa
Theo [SPEC HEAL-01](2026-12-28_SPEC_HEAL01_KHONG_UONG_THUOC_KHI_CUOI_NGUA.md). agy sửa, Claude duyệt.
- Nguyên nhân: game không cho uống thuốc khi cưỡi ngựa (Sandy thử tay). Auto cứ thử lại và đổi cách bấm liên tục.
- Cưỡi ngựa: không dùng thuốc máu, mana, không đổi cách bấm. Xuống ngựa mà máu còn thấp thì uống ngay.
- Đồ ăn thú không còn làm mất cách bấm thuốc đã tìm được.
- Nút "Hồi phục" báo rõ khi đang cưỡi ngựa.
- Test: thêm 11 phép thử; tổng 665 đạt, 0 hỏng. Chưa thử trong game.

## TN-27 (28/12/2026): Gộp TN-26 và map Mạn Đà, Đường Môn
Theo [SPEC TN-27](2026-12-28_SPEC_TN27_GOP_TN26_VA_MAP_MOI.md). Claude gộp và duyệt, agy xử lý xung đột.
- TN-26: bán thăm dò 1 món rồi so tiền thực nhận; giá vừa tụt thì dừng và mở lại cửa hàng. Chiều về, túi rỗng, đủ mức tối thiểu thì trả phiếu.
- Mua hụt 2 lần ở thành nhà khi đủ mức tối thiểu và túi rỗng: ghi log (FIX-27) rồi trả phiếu (TN-26). Trường hợp khác vẫn chờ 5/10/20/30 giây.
- Sửa thêm: đồng hồ lùi lúc chờ kiểm chứng tiền không còn làm treo Thương nhân; dừng module thì dọn trạng thái cửa hàng.
- Map: Đường Môn 495 (trước 521), Mạn Đà 184, toạ độ NPC dịch chuyển mới, bỏ cổng giả ở 184. Áp dụng cả cho phó bản Ác Tặc, Ác Bá và giao diện.
- Test: thêm 21 phép thử Thương nhân, 2 phép thử map; tổng 688 đạt, 0 hỏng. Chưa thử trong game.

## LOG-02 (28/12/2026): File lỗi ghi cả lỗi lặp lại
Theo [SPEC LOG-02](2026-12-28_SPEC_LOG02_BO_SUNG_FILE_LOI.md).
- Lỗi kẹt phó bản, mua hụt, huỷ Q Sư Môn, huỷ Q Tàng Bảo Đồ, kẹt chữ Q bang nay vào file `Loi_*` kèm map và toạ độ.
- Sửa dòng log "Ẩn" in sai số ô.

## KD-4 (28/12/2026): Hái dược ở Nhạn Nam hay đứng kẹt
Theo [SPEC KD-4](2026-12-28_SPEC_KD4_KET_KHI_HAI_DUOC.md). agy sửa, Claude duyệt.
- Nguyên nhân: có bụi dược nằm ở chỗ không đi tới được, Auto cố mãi một bụi (có lần 3 phút 32 giây).
- Kẹt thì bỏ bụi đó sớm và nhớ chỗ kẹt; vòng tuần tra xếp lại cho ngắn.
- Test: 16 phép thử, code cũ trượt 11.

## LOGIC-01 (28/12/2026): Sửa 17 lỗi logic khi rà toàn bộ Auto
Theo [SPEC LOGIC-01](2026-12-28_SPEC_LOGIC01_SUA_LOI_LOGIC.md). agy sửa, Claude duyệt và sửa L17.
- Tính năng im lặng không chạy nay đã nối đúng hàm của game: chiêu pet (AOE, Cộng Sinh, Huyết Tế), Theo sau, tự đồng ý chuyển cảnh, đội trưởng duyệt đơn.
- Đánh theo tên: thấy lại quái thì đánh tiếp; Gom chỉ gom quái đúng tên.
- "Tự đổi Pet" và "Xuất Pet" không giành nhau; pet phụ có thời gian ra chiêu.
- Chiêu ra hụt và đồ theo giờ dùng hụt được thử lại.
- Lưu cấu hình không còn lúc mất file; đọc cấu hình lỗi thì không ghi đè. Bản mới cùng độ dài vẫn được bung. Nạp Lua lỗi thì báo lỗi.

## LOGIC-02 (28/12/2026): Đứng im hoặc lặp vô hạn
Theo [SPEC LOGIC-02](2026-12-28_SPEC_LOGIC02_DUNG_IM_VA_LAP_VO_HAN.md). agy sửa, Claude duyệt và viết lại bộ canh.
- Kẹt đường 60 giây thì tìm lại đường từ đầu, kẹt thêm 120 giây thì dừng và báo lỗi, áp dụng cho 13 việc. Kỹ năng sống chỉ tìm lại đường.
- Tàng Bảo Đồ: đọc hỏng 2 lần hoặc không có đường 60 giây thì bỏ tấm đó.
- Sư Môn: chỉ dừng `KHONG_RO_MAP` khi đọc hụt môn phái 10 giây liền.
- File mẫu `vang_khongdoi.txt` đổi 2 dòng do vòng tuần tra mới của KD-4.
- Test: tổng cộng 779 phép thử đạt, 0 hỏng. Chưa thử trong game.

## ITEM-02: nhặt, hủy, bán đồ và về thành (28/12/2026)
- Nhặt: đọc món trong bọc đang mở, lấy riêng món muốn. Không đọc được thì nhặt hết và không hủy.
- Hủy, bán, "nhặt hết trừ": phải đúng tên, thêm dấu * để khớp một phần. Có danh sách "Không hủy/bán".
- Về thành: khi túi đầy, đồ sắp hỏng, hết đồ cần mua hoặc máu thấp thì về thành trị liệu, bán, sửa, mua rồi quay lại bãi. Bước nào không làm được thì bỏ qua và ghi log.
- Ô mới: Không nhặt trong phó bản, Về thành khi hết đồ, Về sửa, Về trị liệu, Nhận hồi sinh. Mặc định đều tắt.
- Đã biết N3 (tự sửa) và N11 (trị liệu ở thành) hết lỗi.
- Đặc tả: `2026-12-28_SPEC_ITEM02_NHAT_HUY_BAN_VA_VE_THANH.md`. Chưa thử trong game.

## KD-4 bổ sung: vòng qua tường ở Nhạn Nam (28/12/2026)
- Nhân vật còn đang chạy vòng qua tường thì không tính là kẹt sau 16 giây; hạn 45 giây cho mỗi bọc giữ nguyên.
- Thêm testcase dùng vùng cản thật của map 18. Toàn bộ: 837 phép thử đạt, 0 hỏng, 2 lỗi đã biết (R3, R11). Chưa thử trong game.

## UPD-01 (28/12/2026): Sửa hai file cập nhật Auto
- Nguyên nhân sáng 28/12 không update được: file tài liệu chưa commit trùng tên với bản mới, và code đã sửa trên máy không được cất tạm.
- `Update_Auto.bat`:
  - Bước kiểm tra sửa đổi chưa commit trước giờ luôn báo không có gì, vì `for /f` nuốt dấu `=` trong `--untracked-files=no`. Nay viết `^=`.
  - File chưa commit trùng tên với bản mới được chuyển vào `_sao_luu_update\<ngày giờ>\`, không xoá.
  - Máy có commit riêng thì dừng trước khi thay đổi gì. Pull hỏng thì trả lại file và exe/dll đang dùng.
  - Sửa đổi cất tạm bị xung đột thì dùng bản mới, không để dấu `<<<<<<<` trong file Lua. Sửa đổi vẫn còn trong git stash.
- `Update_LinhNXAuto`: chạy trong thư mục `Auto` không còn lỗi chép file lên chính nó; hết báo lỗi 255 giả; giữ `KL3DAuto.ini`; code đã sửa trùng với bản mới thì dừng và nêu tên file.
- File mới dùng chung: `tools/Chuyen_File_Trung.ps1`.
- Thử trên kho git giả, 9 tình huống đều đạt. Bước build được thay bằng bản giả.

## NM-04 (28/12/2026): Buff Nga My không lên khi đào khoáng, hái dược, làm Q
Theo [SPEC NM-04](2026-12-28_SPEC_NM04_BUFF_NGA_MY_KHI_LAM_VIEC.md).
- Thêm `KL3DUI.NmGate` / `KL3DUI.NmWantHeal`: phát hiện niệm xong / hụt chiêu (hụt 3 lần nghỉ 15 s), chặn cắt ngang ở `KL3DAuto.Step`, `ModVeThanh.Step`, `FightStep`, `FollowStep`, `CastSkillKey`, `AutoLoot`; `GAutoAdapter.Ride(true)` chờ buff xong tối đa 15 s.
- `RunNgaMyBuff`: kiểm tra đổi map (< 2,5 s), act 8 / hội thoại / shop / bọc, cưỡi ngựa (thêm ô "Xuống ngựa để buff" mặc định tắt), dừng chạy khi act 2, luôn chọn mục tiêu đồng đội/pet/hồi sinh và trả lại quái cũ khi bỏ tích "Chọn mục tiêu", P.Quang giới hạn 7 ô, chọn tay 407 vẫn ưu tiên 424, không đuổi > 14 ô khi đang chạy module.
- GUI (`MainForm.cs`): thêm `_cboxNMXuongNgua` vào cuối `grpNM`, sửa `customOn` tắt không trộn `NMCustomBuffList`, cập nhật tooltip.
- Test: thêm `tests/lua/unit/t_buff_nm.lua` (45 phép thử). Đưa vào `lua/` và build Gui lúc 08:58 ngày 28/12 sau khi Sandy đồng ý; chưa xem kết quả buff trong game.
- Review: chiêu niệm ngắn không đọc kịp trạng thái thì không tính hụt; `CastSkillKey`/`CastBuffKey` nhận giờ hiện tại để không bị chặn mãi khi tắt buff giữa lúc niệm.

## BUFF-01 (28/12/2026): Tự buff theo thời gian chiêu và giữ thế không hạn (phương án A)
Theo [SPEC BUFF-01](2026-12-28_SPEC_BUFF01_TU_THEO_THOI_GIAN_VA_THE_KHONG_HAN.md).
- Lua (`gauto_adapter.lua`, `kl3d_ui_helpers.lua`):
  - `GAutoAdapter.BuffList()` bổ sung trường `left` (`Player:GetBuffTimeTextByIndex`, bọc pcall trong `BuffGuarded`).
  - Thêm `KL3DUI.SkillKind` phân loại kỹ năng từ mô tả (`BIDONG`, `THE`, `NO`, `DANH`, `CHUNG`, `HOI`, `BUFF`, `LA`), chuẩn hóa `Thuỷ`/`Thủy`, xử lý 409/413 theo hồi chiêu và 447 luôn là `LA`, 411 luôn là `HOI` (ẩn).
  - `KL3DUI.ListSkills()` giữ nguyên 2 trường đầu (`id~tên`), thêm `kind~sec~need~other`. Thêm `KL3DUI.ListFSlots()` đọc chiêu gắn trên F1..F10.
  - Thêm `KL3DUI.BuffStep(csv, nowMs)`: giữ thế không hạn (2 lần kiểm >= 2 s, chờ quái tối đa 20 s khi act 7, giãn 31 s, không bấm khi không đọc được buff), buff có hạn (mất buff 2 lần >= 1 s hoặc còn <= max(10, 10% sec), không đọc được buff thì theo chu kỳ 90% hoặc giây đặt), tự chọn bản thân và trả mục tiêu cho chiêu có "Cự ly hiệu quả", dùng chung `NmGate` với `phase = "BUFF"` (không tính hụt Nga My), hoãn khi chết / hội thoại / CityShop / cưỡi / `NmGate` / `NmWantHeal` / act 2, 5, 8. Giữ `CastBuffKey` cho bản cũ.
- C# (`MainForm.cs`, `AccountContext.cs`):
  - Lưu loại chiêu vào khóa mới `list.skillInfo` theo từng nhân vật; tự nạp lại khi vào game (1 lần/phiên) và mỗi 60 s nếu `GetActionNum("skill")` đổi.
  - Khung buff tự liệt kê mọi chiêu `BUFF` và `THE` (mặc định không tích), đổi cột sang "Thời gian" (`27 phút`, `5 phút`, `Không hạn`, `N s (tự đặt)`), tự bỏ tích thế loại trừ, hạ tối thiểu ô giây xuống 0.
  - Khung đánh lọc chỉ hiện `DANH`, `NO`, `LA` và phím F kèm tên chiêu đang gắn, thêm ô "Hiện tất cả" (cuối `pnlAtk`), bảo toàn mục ẩn khi lưu và đổi thứ tự; `_cboNMSkill` vẫn lấy toàn bộ danh sách.
  - `RunPeriodicBuffs` gọi `KL3DUI.BuffStep` (có fallback `CastBuffKey`), giữ nguyên chặn `cfg.TNFullAuto`. Log 1 lần/phiên khi tích buff ở khung đánh hoặc xung đột Kinh Mạch Nghịch Hành với Mộc Độn.
- Test: thêm `tests/lua/unit/t_buff01.lua` (135 phép thử với `d_mo_ta_chieu.lua`) và 16 phép thử C# trong `tests/gui/GuiTests.cs`. Chưa thử trong game.
- Review: hết sạch buff (sau khi chết) vẫn bật lại thế sau 6 s; buff lại lúc sắp hết phải thấy thời gian tăng mới tính là ra; game không trả giây thì chỉ xét còn/mất buff; đổi nhân vật hoặc về mặc định thì nạp lại danh sách chiêu; chiêu tân thủ 242 đến 249 và 274 ẩn khỏi khung đánh; chọn nhiều nhân vật thì chỉ chép dấu tích buff cùng có.

## Q3-02 (28/12/2026): Hàm bỏ dấu sai khi game đặt bảng mã 1252, Auto không nhận ra map Q3
Theo [SPEC Q3-02](2026-12-28_SPEC_Q3_02_BO_DAU_SAI_THEO_LOCALE.md).
- Nguyên nhân: `KL3DRender.dll` gọi `setlocale(LC_CTYPE, "")`, dùng chung `ucrtbase.dll` với `LuaPlus.dll`. Trên Windows bảng mã 1252, `string.lower` hạ cả byte `0xC0`–`0xDE` làm lệch chữ VISCII sau `VLOW` trong `GL()`, khiến `StripAccent` ra sai và `IsInQ3Map` trả false.
- `lua/kl3d_ui_helpers.lua`: thêm `A`–`Z` → `a`–`z` vào `VLOW`, bỏ `string.lower` trong `GL()` để kết quả không phụ thuộc locale; giữ cache và chữ ký hàm, cập nhật chú thích.
- `lua/modules/mod_q12_to_chau.lua`: `GetAccentMap()` trả bảng rỗng khi `ui.ToGame`/`ui.GL` chưa có mà không lưu vào `ACCENT_MAP`, để lần sau dựng lại.
- Test: `tests/lua/host/LuaHost.cs` gọi `setlocale(2, KL_LOCALE)` (mặc định `English_United States.1252`) trước `lua_open()`; `tests/run_tests.py` chạy hai bộ Q3 Tô Châu ở cả hai locale (1252 và C); `tests/lua/unit/t_ui_helpers.lua` thêm 3 phép thử kiểm tra `GL` với chuỗi Q3 và 67 chữ thường có dấu (nâng tối thiểu 203 → 206). Đã chạy toàn bộ test ở locale 1252 và C, không hỏng. Đã kiểm trong game 28/12 15:08-15:09 (1 lượt Q3): nhận ra map và boss, tự đóng bảng khi boss còn máu, boss chết thì tự ra cổng và Duyệt. Chưa gặp ca đứng sẵn ở cổng.

## FIT-07 (28/12/2026): Dò hàm Thử đồ 3D bằng mẫu byte
Theo [SPEC FIT-07](2026-12-28_SPEC_FIT07_DO_HAM_THU_DO_BANG_MAU_BYTE.md).
- Nguyên nhân: client cập nhật 27/12 dời địa chỉ 4 hàm Thử đồ trong khi Core ghi cứng RVA của v100077, khiến mọi lần Mặc thử trả `SIG_SAI:0AD940` (lỗi đã biết R3 của KT-01).
- `src/KL3DAuto.Core/dllmain.cpp`: bỏ 4 hằng `RVA_FIT_*`, `FitLooksLikeFuncStart` và TODO; thêm `FitInitSafe()` (gọi đúng 1 lần từ `FitCheck`, bọc `__try/__except` -> `SIG_SAI:SEH`) dò hàm đồng bộ avatar trong các section thực thi (đúng 1 hàm), đọc và kiểm tra `g_fitOffAvatar` (0x100..0x2000, chia hết 4), lấy và kiểm tra chữ ký 3 setter (`SetRace`, `SetEquip`, `SetEquipVisual`), rồi dò `RestoreShopFitting` qua lệnh gọi hàm đồng bộ và hai chuỗi `EquipChange_Player` / `Shop_Fitting_FakeObject` trước `C3`. Bước nào không khớp thì tắt hẳn với `SIG_SAI:<bước>`; khớp thì lưu 4 con trỏ hàm, `g_fitOffAvatar` và ghi RVA 5 hàm + offset avatar vào `g_fitSig`. `PreviewOutfitSafe` và `PreviewOutfitSelfSafe` dùng con trỏ đã dò và `g_fitOffAvatar`; `PreviewOutfitSelfSafe` cho phép `visId = -1` để nút Đóng trả lại visual cũ khi nhân vật không mặc thời trang.
- `tests/core/core_sig_test.cpp` và `tests/run_tests.py`: bỏ nhánh lỗi đã biết R3; thêm `CORE-SIG-18`, `CORE-SIG-19`, `CORE-SIG-20` (tăng số tối thiểu bộ CORE từ 17 lên 20). Test đạt, đã chạy trong game 28/12.

## FIT-08 (28/12/2026): Đánh dấu bộ thời trang không có hình 3D bằng bảng của game
Theo [SPEC FIT-08](2026-12-28_SPEC_FIT08_DANH_DAU_BO_KHONG_CO_HINH.md).
- Nguyên nhân: `CObject_PlayerOther::UpdateEquip` tra số Vis trong bảng `EquipDress.txt` (`0x13D`) rồi lấy model từng giới tính từ bảng `0x12D` (`rec[race*2+1]`, 0 = Nữ, 1 = Nam). Bộ không có dòng hoặc thiếu chuỗi model sẽ hiện đồ gốc của phái dù Core trả `OK`.
- `src/KL3DAuto.Core/dllmain.cpp`: thêm `FitDbInit()` (dò 1 lần 3 mẫu byte (a), (b), (c) trong section thực thi, bọc `__try`, không ghi cứng địa chỉ, kiểm tra `mgrVar` nằm trong ảnh exe; sai thì tự tắt với `TAT:<bước>`) và hàm Lua `KL3D_FitVisInfo(csv)` đăng ký qua `RegisterOne` (nhận tối đa 1000 số, tra `0x13D` và phần áo `+8` trong `0x12D`, trả chuỗi ký tự `0` hoặc `4`..`7` cùng trạng thái `OK` / `CHUA_SAN_SANG` / `SEH_ERR` / lý do tắt).
- `lua/kl3d_ui_helpers.lua`: thêm `KL3DUI.FitVisInfo(csv)` bọc `KL3D_FitVisInfo` (`CORE_CU`, `OK:<kq>`, `TAT:<trạng thái>`), không đổi `PreviewOutfit`.
- `src/KL3DAuto.Gui/MainForm.cs` (`BuildTabThoiTrang`): thêm `visInfo` và `loadVisInfo(acc)` (gọi khi bấm Mặc thử, Chụp 1 bộ, Chụp tất cả trước khi vào luồng nền, và khi mở tab Thời trang nếu đang gắn game; lỗi thì ghi log 1 lần và chạy như cũ); `refreshList` gắn đuôi `[không có 3D]` (xếp cuối), `[chỉ Nữ]`, `[chỉ Nam]`, giữ bộ đang chọn và cập nhật `lblCount` kèm số bộ có hình; chặn Mặc thử khi giới tính chọn không có hình ("Theo NV" chỉ chặn khi cả hai không có); Chụp 1 bộ và Chụp tất cả bỏ qua giới tính không có hình và ghi số lượt bỏ qua.
- Test: `tests/core/core_sig_test.cpp` thêm `CORE-SIG-21` và `CORE-SIG-22`; `tests/lua/unit/t_ui_helpers.lua` thêm 3 phép thử `LUA-FIT-01..03`; `tests/run_tests.py` tăng tối thiểu CORE 20 → 22 và `t_ui_helpers` 206 → 209. Test đạt. Trong game 28/12 18:05: 269/366 bộ có hình, Vis 521 (Nữ) hiện đúng ở khung Thử đồ và ngoài màn hình, Vis 62 báo không có hình. Chưa xác nhận: bộ có hình cho Nam, nút Đóng trả lại hình cũ.

## FIT-06 (29/12/2026): Gộp hoàn thiện Tab Thời trang vào main (giữ nguyên FIT-07/08) + bảo vệ Update_LinhNXAuto
Theo [SPEC FIT-06](2026-12-28_SPEC_FIT06_TAB_THOI_TRANG.md), gộp chung với FIT-07 và FIT-08.
- `src/KL3DAuto.Core/dllmain.cpp`: giữ `FitInitSafe` (FIT-07) và `FitDbInit`/`KL3D_FitVisInfo` (FIT-08); thêm `FitDbHasDressSafe` trả `VIS_KHONG_CO:<visId>` khi bộ không có trong bảng `0x13D`; sửa `raceId == -1` ("Theo NV") đọc giới tính thật từ `MySelf->charData` để gọi `SetRace`; thêm theo dõi `(g_fitSelfHas, g_fitSelfMe, g_fitSelfTry, g_fitSelfOld)` và hàm `KL3D_PreviewOutfitSelfRestore` tránh ghi đè bộ thật khi đổi đồ/đổi nhân vật.
- `lua/kl3d_ui_helpers.lua`: gọi Core lần 1 trước khi `Show()` khung `Shop_Fitting` (tránh bật khung Thử đồ trống/đen khi Core lỗi); nâng cấp `ClosePreviewOutfit` gọi `KL3D_PreviewOutfitSelfRestore`; thêm `KL3DUI.FitWatch()` tự trả đồ khi đóng khung bằng nút `X` trong game.
- `src/KL3DAuto.Gui/MainForm.cs`: hợp nhất `BuildTabThoiTrang()` với `visInfo` (FIT-08) + đánh dấu `[không có 3D]` từ cột 5 `K3D` khi chưa gắn game + `fitErrText` + `fitWatchTimer` (1s) + đóng acc cũ khi đổi acc + luồng `startCapture` chung (2500ms ảnh đầu / 1200ms ảnh sau, kiểm `IsIconic`/`IsWindowVisible`/`GetForegroundWindow`/tọa độ trong `captureWindowTo`).
- `bin/fashion_list.txt`: cập nhật 372 dòng (269 bộ có 3D + 6 bộ chưa mở `522, 523, 552, 564, 565, 566` + 97 dòng `K3D`, dòng đầu có 3D).
- `Update_LinhNXAuto.ps1`: tự động cập nhật file `KL3DAuto.Core.dll` rời nằm cạnh `LinhNXAuto.exe` ở thư mục chạy độc lập (nếu có) để tránh nạp nhầm Core cũ.
- Test: thêm `tests/lua/unit/t_thoi_trang.lua` (35 phép thử) và `tests/static/thoi_trang.py` (8 phép thử) vào `tests/run_tests.py`. Chạy `run_tests.py`: 42/42 bộ, 1115 phép thử đạt, 0 hỏng.
## TT-01 (29/12/2026): Trồng trọt chống dừng nhầm khi chưa đủ giờ và không gieo nhầm cây không có trong danh sách
Theo [SPEC TT-01](2026-12-29_SPEC_TT01_GIEO_THANG_QUA_CORE.md).
- Kết quả bước 0 (phân tích `KL3DClient.exe`, `QuestFrameOptionClicked` `004B79E0` -> `00455C70` và điểm gọi thứ hai `00411259`, `CGEventRequest::Write` `005A29B0`, `GetNPCEventList_Item` `004C9E80`): trong gói `CGEventRequest`, `+0x08` là `script` (`rec+0x110`), `+0x0C` là `"lựa chọn"` (`rec+0x08`), `+0x10` là ID NPC (`list+0x00`), còn `+0x14` là ô ẩn `rec+0x114` không đẩy ra Lua. Trong khi đó `EventRequestSafe` (`dllmain.cpp` 1203–1206) đang ghi `eventType` vào `+0x0C` và `exIndex` vào `+0x14`, nên gọi `KL3DUI.EventRequest(sid, script, opt)` hiện gửi `"lựa chọn"` = `1` (mặc định `eventType`), còn `opt` bị đẩy vào `+0x14`.
- Phần gieo thẳng qua Core (mục 4.1–4.3 của spec) **CHƯA làm** và tạm dừng theo mục 3 của spec vì `+0x14` không phải là `"lựa chọn"`.
- Đã sửa trong `lua/modules/mod_ky_nang_song.lua`:
  - Mục 4.4: thêm `KEY_LIEN_TUC` và hàm cục bộ `ChoLuot` (đọc số phút trước chữ "phút", chờ `(N+1)` phút kẹp 30 giây..75 phút, không đọc được số thì 60 giây), xét trước `KEY_PLANTED` và `KEY_OUT` ở cả khối `tt.verify` (đóng hộp, xoá `tt.verify`, trả lại `tt.count`, đặt ô về `EMPTY` với `plantedAt`/`ripeAt = 0`) và nhánh `not clicked` (`info`), trả `"TT_CHO_LUOT_<giây>s", true` ngay trước `GoToMap`/`MoveTo` khi việc sắp làm là `PLANT` (không chặn `HARVEST`, xử lý đồng hồ lùi, không kéo nhân vật qua lại với Khai khoáng); `ResetTrongTrot` và `ResetTrongTrotTam` xoá `tt.choLuot`.
  - Mục 4.5: trong `ChoosePlantOption`, `byPlantVerb` chỉ nhận `kind == "id"` thuộc `farmScript`; nhận diện hộp danh sách cây (có dòng `id` script `714000..714999`, `opt` `1..48`, không có `254/255`) mà `byName` và `byOpt` đều trống thì không bấm gì và trả `"KHONG_CO_CAY"` kèm tên các cây đang có; `StepTrongTrot` đóng hộp, dừng Trồng trọt với danh sách cây đang có, không đổi `tt.count` hay ô ruộng.
- Test: thêm `tests/lua/unit/t_trong_trot.lua` và đăng ký `"LUA trong trot TT-01"` trong `tests/run_tests.py`. Chưa thử trong game.

## TT-02 (30/12/2026): Sửa gói CGEventRequest trong Core, Trồng trọt gieo thẳng, sửa chỗ gọi của Sư Môn
Theo [SPEC TT-02](2026-12-30_SPEC_TT02_SUA_CORE_EVENTREQUEST.md) và [SPEC TT-01](2026-12-29_SPEC_TT01_GIEO_THANG_QUA_CORE.md) (mục 4.2–4.6).
- Core (`KL3D_DlgOptionInfo`, `KL3D_EventSend`, bỏ `KL3D_EventRequest`) và hàm bọc trong `lua/kl3d_ui_helpers.lua`: bỏ `KL3DUI.EventRequest`; thêm `KL3DUI.DlgOptionInfo(npcCid, script, opt)` (chỉ đọc khi `NpcDialogOpen()`), `KL3DUI.EventSend(npcCid, script, opt, hidden)` (thiếu số ẩn trả `NO_HIDDEN`), và `KL3DUI.EventClick(npcCid, script, opt)` (đọc số ẩn rồi gửi 1 gói, lỗi thì không gửi).
- Trồng trọt (`lua/modules/mod_ky_nang_song.lua`):
  - Tách từ khoá `KEY_BAT_DAU` ("bắt đầu trồng") và `KEY_DA_TRONG` ("đã được trồng"/"một lúc nữa"), gom hằng/hàm phụ vào bảng cục bộ `TT` để giữ `StepTrongTrot` dưới giới hạn 32 upvalue của Lua 5.0; tách `HandleBusy` và `MarkPlanted` dùng chung cho cả hai cách gieo.
  - Học vào `ModKyNangSong.GieoMem` ngay trước khi bấm dòng cây (`kind == "id"`, script 714000..714999, opt 1..48), log `dong <script>/<opt> so an <hidden>`, chỉ ghi khi game trả lời "bắt đầu trồng". Vì **số ẩn chưa biết có cố định không**, chỉ gieo thẳng khi `hidden == -1` hoặc thấy cùng giá trị ít nhất 2 lần (`n >= 2`); số ẩn đổi thì tắt khoá (`off = true`) và log `so an doi`.
  - Gieo thẳng qua `KL3DUI.EventSend` khi đủ điều kiện (cách ≤ 2,5 ô, hộp đóng, bảng Vật phẩm đóng, không có cây quanh Người Rơm, không có `verify`/`direct`/`directLo`), lỗi thì tắt khoá và về cách cũ ngay trong nhịp đó. Đọc trả lời `tt.direct` đặt trước quét ruộng và di chuyển theo đúng thứ tự 7 nhánh (liên tục, đã trồng, bắt đầu trồng, Got Error, hết lệnh, lạ, quá 3 giây đặt `tt.directLo`); gieo thẳng thành công thì đóng hộp, cộng `tt.count`, không đặt `tt.verify`. `directLo` xử lý không cộng đúp `tt.count`. `ResetTrongTrot` xoá cả `GieoMem`, `ResetTrongTrotTam` giữ `GieoMem`.
- Sư Môn (`lua/modules/mod_su_mon.lua`): `ClickOption` đổi sang `KL3DUI.EventClick` (chỉ với `o.kind == "id"`), lỗi bất kỳ bấm `NpcClick` ngay; đổi khoá nhớ sang `mem.coreEvt2` để bỏ kết quả bản cũ; `CheckEvtProbe` xử lý đủ 4 trường hợp (sổ Q đổi hoặc hộp mở đổi nội dung không Got Error -> `true`; hộp đóng mà sổ Q không đổi -> thử lại, 3 lần liền -> `false`; hộp còn nguyên hoặc Got Error -> `false`). Giữ nguyên `ClickWhereOptDirect` và phó bản phái, cập nhật chú thích nguyên nhân.
- Test: bổ sung đầy đủ TT01-01..14 và TT02-01..04 trong `tests/lua/unit/t_trong_trot.lua`, thêm `tests/lua/unit/t_su_mon_evt.lua`, đăng ký `"LUA Su Mon EventSend"` và cập nhật số phép thử trong `tests/run_tests.py`. Chưa thử trong game.

## KEEP-01 (30/12/2026): Không tự tắt Q bang / Sư Môn khi gặp lỗi tạm
Theo [SPEC KEEP-01](2026-12-30_SPEC_KEEP01_KHONG_TU_TAT_Q.md).
- Mục 1: thêm `ChoThuLai(why, nowMs)` cho `ModQBang` và `ModSuMon` (chờ 60/120/300 s mãi, trả `QB_CHO_THU_LAI_<n>_<s>s` / `SM_CHO_THU_LAI_<n>_<s>s`, xoá cờ kẹt sau khi hết chờ, đưa `n` về 0 khi nhận/trả Q thành công; bỏ tick rồi tick lại (`Step` nghỉ > 10 s) thì bỏ phần chờ còn lại; trong phó bản còn quái đánh mình thì đánh tiếp); GUI miễn kiểm đứng im/kẹt lặp cho 2 tiền tố và báo động khi `n >= 3` chỉ kêu 1 lần cho cả đợt (không kêu lại sau mỗi lần chờ) mà không bỏ tích.
- Mục 2–5 (`lua/modules/mod_q_bang.lua`): chuyển các lỗi tạm (`KET_CUNG`, `KET_LO_TRINH`, không ra/vào thành bang, không ra phó bản) sang `ChoThuLai`; lỗi một chữ nghỉ 10 phút rồi làm chữ khác (`noGiver` cần hụt 3 lần cách >= 2 s), chỉ dừng khi mọi chữ chọn đều hết lượt hoặc cần người dùng; `st.stuck` thử lại sau 10 phút 3 lần, dừng ở lần kẹt thứ 4 (`TAT_CA_CHU_KET_HOAC_HET_LUOT`), trần 30 phút áp dụng cả ngoài map khi còn tiến độ, sang ngày xoá `out`/`outLyDo`/`stuck`/`rest`, xử lý "không có nghiên cứu" (`NGHIEN_CUU_BANG_KHONG_CO`); `PbSwitchReason` kiểm máu không giảm 4 s trước `c2`, bấm lại cách >= 1500 ms và log 1 lần/đợt.
- Mục 6 (`lua/kl3d_auto_main.lua`, `MainForm.cs`): `KL3DAuto.Step` và GUI chỉ xác nhận chết (`QB_DUNG_CHET` / `DEAD`) khi `HP <= 0` liên tục >= 3000 ms; trước đó trả `DEAD_CHO_XAC_NHAN` và không thao tác gì, `HP > 0` một nhịp thì đếm lại.
- Mục 7, 11 (`lua/modules/mod_su_mon.lua`): chuyển các lỗi tạm sang `ChoThuLai`; `KHONG_RO_MAP` và `KHONG_RO_MON_PHAI` thử 5 lần mới dừng; `HET_LUOT_NGAY` ("60 lần") phải xác nhận lần 2 sau 60 s (trong 10 phút và cùng ngày) mới dừng và ghi file; đếm vòng khi Q vắng >= 2 lần đọc cách >= 1 s không lỗi; `AbandonOrStop` khi tắt ô Hủy chỉ dừng với lỗi cần người dùng, còn lại chờ 300 s; `TryExitFbPortal` quá 60 s gọi `LuiCong`, quá 180 s gọi `ChoThuLai` (tính lại từ đầu khi rời rồi vào lại cổng phó bản).
- Mục 8 (`lua/kl3d_auto_main.lua`): `CanhKetDuong` đổi riêng `SM_` sang `ModSuMon.ChoThuLai("KET_DUONG", nowMs)`, xoá mốc kẹt khi trạng thái chứa `_CHO_THU_LAI_`, nâng khoảng hở không kẹt sau `QuenKet` lên 45 s và giữ `daThu` khi vẫn quanh chỗ cũ (`<= 30` ô, cùng map) để tránh lặp vô hạn vòng 19 s; các module khác vẫn dừng như cũ.
- Mục 9 (`lua/gauto_adapter.lua`): thêm `GAutoAdapter.LuiCong(nowMs, x, y, scene)` lùi 5–8 ô tối đa 6 s và dùng tối đa 1 lần khi kẹt ngay cổng (`<= 2,5` ô, map không đổi); chặn gọi `AutoRunToTarget` / đường game liên map với đích `(0,0)` hoặc `nil` mà không cản bộ tìm đường của Auto.
- Mục 10 (`lua/modules/mod_q_bang.lua`): hộ tống Phát Triển (600009) bỏ điểm tuần tra kẹt 2 lần sang điểm kế, không `Stop`.
- Mục 12–13 (`MainForm.cs`): kiểm tra lại các module đang bật trước khi đóng game theo hẹn (có module bật thì huỷ hẹn và ghi log); ghi log mỗi lần tick/bỏ tích ô module kèm nhân vật, module và nguồn.
- Mục 14 (`lua/modules/mod_thuong_nhan.lua`): khi chưa đủ 8/8 phiếu, lỗi nhận phiếu (`TN_DUNG_NHAN_PHIEU_THAT_BAI`, `TN_DUNG_CO_THE_HET_LUOT`) ghi nguyên văn hộp thoại NPC và thử lại 60/120/300 s (trạng thái `TN_CHO_NHAN_LAI_<n>_<s>s`), tối đa 5 lần mới dừng; nhận được phiếu thì đếm về 0; đủ 8/8 vẫn `TN_XONG_NGAY`.
- Mục 15: `DUNG_VP_HUT` bổ sung log toạ độ, ngựa, act, id vật phẩm.
- Test: cập nhật `tests/lua/pb01/t_logic02.lua`, thêm `tests/lua/pb01/t_keep01_loi.lua`, `t_keep01_qb.lua`, `tests/lua/unit/t_keep01_sm.lua`, `tests/lua/unit/t_keep01_cong.lua` và đăng ký trong `tests/run_tests.py`. Chưa thử trong game.

## ITEM-03 (30/12/2026): Tách kiểu bấm vật phẩm nhiệm vụ, chiêu không mượn ô Tay nải
Theo [SPEC ITEM-03](2026-12-30_SPEC_ITEM03_KIEU_BAM_VAT_PHAM.md).
- `lua/kl3d_ui_helpers.lua`:
  - Tách trạng thái kiểu bấm theo loại (`THUOC`, `PET`, `Q`), giữ tương thích chữ ký 2 tham số `ActivateBagItem(act, slot)` (mặc định `"Q"`); `TryUseBagMedicine` truyền `"THUOC"`/`"PET"`; `RightClickBagItem` giữ nguyên. Khi nạp lại file, xoá khoá cũ `_useMethod`, `_useConfirmed`, `_useFails`, `_cachedBtn`, `_cachedBtnName` và tạo mới bảng trạng thái; `DiagBank` đọc bảng mới.
  - Loại `Q`: lưu trạng thái theo mã vật phẩm (`defId`, dự phòng action id), mã mới hoặc quá 60 s quay lại `DoAction`; thứ tự `DoAction` -> `DoSubAction` -> `Packet_Use_Clicked` (bỏ qua nếu không có nút gốc); chặn khi `act` = 5/8 (`DANG_NIEM`), chỉ chờ kết quả trước 1500 ms (`CHO_KET_QUA`) và tính hụt khi cùng mã vật phẩm VÀ cùng ô (`p.slot == slotIdx`, khác ô thì bỏ pending cũ để không chặn vòng cất kho/bán nhiều ô cùng mã trong một nhịp), 2 lần hụt đổi kiểu, hết kiểu nghỉ 10 s (`CHO_10S`, theo mã vật phẩm); nhận diện ĂN qua `act` 5/8, ô đổi/mất, giảm số lượng, hội thoại NPC mở, hoặc `KL3DUI.MarkUseWorked()`.
  - Thức ăn `PET`: ghi máu %, độ vui, số lượng thực tế trước khi bấm (không đọc được ghi `nil`, không mặc định 100); chỉ tính HỤT khi đọc đủ cả 3 mà không tăng/giảm, 3 lần HỤT liên tiếp mới đổi kiểu của `PET`.
  - Kiểm tra và sửa ô Tay nải trước khi bấm vật phẩm Q: đoán tab duy nhất khớp >= 1 ô để khôi phục ô lệch về đúng action túi (`-1` nếu trống) kèm log 1 dòng `sua_o`; kiểm `GetActionItem()` trước khi bấm; mọi chỗ mượn nút Tay nải cho vật phẩm (`ClickQMethod` kiểu `tam`, `RunUseMethod` m=3/4 và `KL3DUI.ClickAction` qua hàm chung `U03.BorrowClickItem`) đều gọi `RestoreBorrowed("item")` trước khi mượn, đọc action cũ và trả ở lần `KL3DUI.UseWatch()` kế (gọi ở đầu `GetStatusString`).
  - Chiêu và buff (`FindAndCastSkill`, `ToggleMount`, `CastAnDon`): cấm tuyệt đối gắn/bấm mọi nút thuộc `Packet`; ưu tiên (1) nút có sẵn chiêu (`nut:DoAction`), (2) `CommonSkill_Env.CommonSkill_Skill1`, (3) `MainMenuBar` (cache danh sách nút tối đa 60 s); trả action cũ ở lần `UseWatch` kế hoặc trước lần mượn sau nếu nút còn giữ action đã mượn.
- `lua/modules/mod_tang_bao_do.lua`: gọi `ui.MarkUseWorked()` khi ghi "quái Q 229020 đã được gọi ra"; khi `ActivateBagItem` trả false do `DANG_NIEM`/`CHO_KET_QUA`/`CHO_10S` thì không tăng `cmdUseCount`, không đổi `cmdLastUseAt` và không ghi `[DIAG]`.
- Test: cập nhật `tests/lua/unit/mock.lua`, `boot.lua`, `t_ui_helpers.lua`; thêm `tests/lua/unit/t_item03.lua` (61 phép thử) vào `tests/run_tests.py` (đã xác nhận test 1, 2, 7, 9, 11, 12 hỏng trên mã cũ). Chưa thử trong game.

## HK-01 (30/12/2026): Cột phím tắt
Theo [SPEC HK-01](2026-12-30_SPEC_HK01_COT_PHIM_TAT.md).
- Core (`dllmain.cpp`): `HkInit`, `HkOnMessage`, `HookedWndProc` nhận phím trong cửa sổ game, so bảng ở mapping riêng `KL3DAuto_Hotkey_<pid>`, gửi `WM_KL3D_HOTKEY` về GUI và nuốt phím (kể cả ký tự và lúc nhả phím đi kèm).
- GUI (`Hotkeys.cs`, `MainForm.Hotkey.cs`): bảng 14 phím, cột bên phải, đổi phím, lưu nhóm `[Hotkey]` trong ini. Ban đầu dùng `RegisterHotKey` khi game ở trước mặt; Core thấy phím đầu tiên thì chuyển hẳn sang đường Core.
- Menu ngựa, pet, tay nải, mời đội, triệu tập: tách lõi nhận danh sách nhân vật, hành vi menu giữ nguyên. Bỏ Ctrl+Delete khỏi mục chưa hỗ trợ.
- Test: `tests/core/hotkey_test.cpp` (17), `GUI-HK-01`..`38`. CHƯA thử game.

## SEQ-01 (30/12/2026): Auto chạy tuần tự nhiều nhiệm vụ (giai đoạn 1)
Theo [SPEC SEQ-01 giai đoạn 1](2026-12-30_SPEC_SEQ01_CHAY_TUAN_TU_GIAI_DOAN_1.md) (đủ cả phần A Lua, phần B GUI và phần C test).
- Phần 1 — Lua (`lua/kl3d_auto_main.lua`, `lua/kl3d_ui_helpers.lua`):
  - Tách phần đặt cấu hình di chuyển thành hàm dùng chung `ApplyMoveCfg(code, rideDist)` cho cả chế độ cũ và chế độ tuần tự (giữ nguyên hành vi từng nhịp khi `KL3DAuto.Seq.on ~= true`).
  - Thêm `KL3DAuto.Seq` (`on`, `order`, `cur`), bảng `SEQ_JOBS` (10 việc thường `ATAB, KC, TC, QB, TN, CD, SM, Q12, BTD, LT` và 2 việc nền `KNS, CP`), chuẩn hoá thứ tự `NormalizeSeqOrder`, kiểm tra điểm an toàn (coi thành bang 205..312 / 597..704 và Tiền Trang 181 là map thật) và nhận chủ phó bản theo 7 bước A4b.
  - Thêm `KL3DAuto.PickSeq(nowMs)` (gom nhánh cầm phiếu / cảnh báo / chọn theo `order` vào hàm cục bộ dùng chung `PickSeqByOrder`), dọn dẹp A5 đúng 1 lần khi thôi `cur` (không gọi `Reset` của module), `KL3DAuto.SeqHetViec()` (xoá cả `_prevEnded` và `_pbWaitLogged` kể cả khi `cur` là `nil`), và dọn trạng thái `_pb*` / `Seq` khi bật/tắt chế độ giữa chừng.
  - `KL3DUI.ResetTamThoi` xoá thêm `KL3DAuto.Seq.cur` và các cờ log của Seq, giữ nguyên `on` và `order`.
- Phần 2 — GUI (`src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`):
  - B1–B3: thêm `_cboxSeqOn` ("Chạy tuần tự", mặc định tắt, x = 225, y = 6), nút "Thứ tự chạy..." và `_txtSeqOrder` ẩn vào cuối tab Nhiệm vụ (lưu riêng từng nhân vật); mở bảng không chặn cửa sổ chính (STT, tên việc, trạng thái, nút Lên / Xuống / Mặc định, tự làm mới mỗi 1 giây theo nhân vật đang chọn, giữ dòng đang chọn, dừng timer khi đóng, chỉ hỏi `KL3DAuto.Seq.cur` khi bảng đang mở); việc nền (`KNS`, `CP`) cố định ở dưới.
  - B4: `BuildModuleConfigLua` gửi `KL3DAuto.Seq.on` và `KL3DAuto.Seq.order` từ `cfg` của từng nhân vật, không ghi đè `cur`.
  - B5: `AccountContext.SeqStopReasons` lưu lý do dừng theo từng ô con (`StopQBang`, `StopQuestBox`), phân loại Xong / Lỗi qua `ShouldReportModuleStop`, hỗ trợ việc nhiều ô (`ATAB`, `Q12`, `BTD`, `KNS`), tích lại ô nào xoá lý do của ô đó.
  - B6–B9: khi chạy tuần tự: `TN_THIEU_ID` liên tục 30 giây thì bỏ tích Thương nhân (`TN_DUNG_THIEU_ID`), ghi lỗi và báo động; chết đã xác nhận thì báo động rồi tạm dừng auto của nhân vật (`PauseAccountForSeqDeath`, giữ tích các việc còn lại, Q bang vẫn bỏ tích theo luật cũ, 1 lần mỗi lần chết); `SEQ_CHO_RA_PHO_BAN` / `SEQ_CHO_NAP_MAP` quá 60 giây báo động 1 lần mỗi đợt; thêm `SEQ_CHO_` và `SEQ_HET_VIEC` vào `IdleWhitelistPrefixes`; gọi `KL3DAuto.SeqHetViec()` 1 lần khi `AnyModuleOn` chuyển từ có sang không.
- Test: `tests/lua/pb01/t_seq01.lua` (32 phép thử), cập nhật `tests/lua/unit/t_cau_hinh.lua` (kiểm `Seq.on`, `Seq.order`), thêm `GUI-SEQ-01`..`GUI-SEQ-17` (17 phép thử) trong `tests/gui/GuiTests.cs`, cập nhật số phép thử trong `tests/run_tests.py`. Bộ test 1606 đạt, 0 hỏng. CHƯA thử game.

## TN-28 (30/12/2026): Thương nhân chọn nút cổng thành bang theo tên, dừng an toàn khi thành bang sập
Theo [SPEC TN-28](2026-12-30_SPEC_TN28_THANH_BAN_SAP.md).
- `lua/gauto_adapter.lua`:
  - Thêm `CITY_NAMES` mặc định (295 = TrungNguyên, 297 = langda, từ log 28-29/12/2026), `_cityNames` lưu tên học được theo mã game, `CityNameOf(text)` tách tên thành khỏi dòng dạng `<chữ> <số> <khoảng trắng> <tên>`, so tên bằng `GL` và dự phòng bỏ byte >= 128 (>= 4 ký tự, khớp duy nhất).
  - Thêm `ChonNutThanh(hop, btns)` chọn nút theo tên thành (bỏ qua đổi thứ tự khi thành khác sập), tránh bấm nhầm tên đã biết của map khác (`TEN_THANH_KHAC`), giữ nguyên chọn theo số cho cổng NPC không phải thành; bỏ `pool = opts` khi hộp thoại chỉ có chữ (chỉ giữ tương thích với dòng `script > 0`).
  - Học tên thành trong vòng 60 s sau khi bấm nút cổng NPC (kể cả khi vào nhầm thành cùng cổng trong `AutoPaths`), bỏ nếu đồng hồ lùi.
  - Theo dõi lỗi đọc/bấm theo từng cổng (`_gateState`, tách khỏi `_gate.at`): log đầy đủ các dòng `[số] kind/script/opt chữ` khi lần đầu hoặc nội dung đổi (tối đa 1 lần / 60 s); thiếu thành trong danh sách có nút tên thành >= 4 lần & >= 8 s -> `GATE_KHONG_CON_THANH`; không có nút / thiếu nút không phải dạng tên thành >= 10 lần & >= 30 s -> `GATE_KHONG_VAO_DUOC`; bấm 8 lần không đổi map -> nghỉ 60 s (`GATE_CHO_THU_LAI`), 3 vòng -> `GATE_KHONG_VAO_DUOC`; kết luận giữ 60 s không mở hộp thoại rồi đọc lại 1 lần. Thêm `QuenCong()` (giữ tên đã học, `QuenKet()` không gọi) và `CacThanhOCong(key)`.
- `lua/modules/mod_thuong_nhan.lua`:
  - `GoNpc` bắt `GATE_KHONG_CON_THANH` / `GATE_KHONG_VAO_DUOC`, đặt `st.cityStop`, log đúng 1 lần tiếng Việt có dấu (thành mình/bạn, ID, tên nếu biết, các thành ở cổng, số hàng đang cầm, giữ nguyên phiếu/hàng/tiền, hướng dẫn đổi ID thành bạn; riêng `KHONG_VAO_DUOC` nêu rõ chưa kết luận thành sập), trả thẳng `TN_DUNG_THANH_KHONG_CON` / `TN_DUNG_KHONG_VAO_DUOC_THANH` tại cả 2 chỗ gọi `GoNpc` trong `Step`.
  - Đầu `Step` giữ nguyên trạng thái dừng khi ID chưa đổi, đổi ID hoặc tích lại ô (> 3000 ms) / `ResetTam` / `StartGo` / `StartBack` thì xoá `cityStop` và gọi `QuenCong()`. Không lưu `cityStop` ra file trạng thái. Đổi `TN_VER` thành `"TN-28 chon thanh theo ten (30/12)"`.
- Test: thêm `tests/lua/unit/t_tn28.lua` (12 kịch bản theo spec + kiểm `QuenKet`/`QuenCong`), đăng ký trong `tests/run_tests.py`. Đã thấy chạy đúng trong game (log 30/12, 16:04): 2 nhân vật tự chọn "Thành phố 2  TrungNguyên" khi cổng chỉ còn 1 nút và vào được 295. Tình huống thành cần tới mất hẳn mới chỉ kiểm bằng test.

## OFF-01 (30/12/2026): Tắt máy khi thoát hết game chờ L-Login và ép đóng phần mềm
Theo [SPEC OFF-01](2026-12-30_SPEC_OFF01_TAT_MAY_KHI_HET_GAME.md).
- Lỗi cũ: game văng mà L-Login đang chờ đăng nhập lại thì máy vẫn tắt; game mở lại trong lúc đếm vẫn tắt; game chưa gắn được bị coi là hết game; bảng đếm ẩn theo khi thu nhỏ Auto; `shutdown` thiếu `/f` nên phần mềm khác có thể chặn tắt máy.
- `ShutdownGuard.cs` (mới): lớp quyết định thuần. Hết game = từng có game, không còn tiến trình game, không còn mã thoát đang tra, L-Login không còn chờ, liên tục 20 giây.
- `GLogin.cs`: thêm `HasPendingLogin()`.
- `MainForm.cs`: bảng đếm 60 giây không có owner, luôn trên cùng. Game hoặc L-Login mở lại thì tự huỷ và giữ dấu tích; bấm Huỷ hoặc đóng bảng thì bỏ tích. Hết giờ chạy `shutdown.exe /s /f /t 0`: file chưa lưu ở phần mềm khác sẽ mất. Hẹn giờ tắt máy dùng chung bảng, không xét còn game.
- Không qua Core.dll: tắt máy là việc của Windows, lúc đó không còn game để tiêm.
- `Build_Auto.bat`, `Build_Standalone.bat`, csproj: thêm file mới. `bin/` chưa build lại.
- Bổ sung (Sandy chốt 30/12, mục 6 của SPEC): "Tự thoát game khi xong ngày" đánh dấu phiên L-Login của đúng PID trước khi đóng (cả `CloseMainWindow` lẫn `Kill`), nên L-Login không mở lại game đó và máy tắt được. Dấu chỉ nằm trong bộ nhớ, không đổi ô "Tự đăng nhập lại". Bấm đăng nhập bằng tay, có module bật lại, hoặc game vẫn còn sau 60 giây thì bỏ dấu. Game văng, đứng im, "Thoát + đăng nhập lại" giữ nguyên.
- Test: `GUI-OFF-01`..`29`. CHƯA thử với game và chưa thử tắt máy thật.

## QB-20 (30/12/2026): Q bang Mục trường (hộ tống 600009) xong thì tới thẳng NPC đích
Theo [SPEC QB-20](2026-12-30_SPEC_QB20_MUC_TRUONG_TOI_NPC_DICH.md).
- `lua/modules/mod_q_bang.lua`:
  - Thêm hằng `ModQBang.MUC_TRUONG` (Q 600009, map 128x128, đích `(21,103)`, đường 17 điểm của iAuto) và `ModQBang._IsMucTruong(P)` nhận diện theo hộ tống + cỡ map 128x128 (không dùng số scene/tên map; cỡ khác giữ nguyên 5 điểm cũ).
  - Tách `ModQBang._DocMapPb(scene)` từ đầu `InstanceFight` trả `w, h, scalePicked`; `LeaveInstance` (nhánh `isHT`) gọi lại `_DocMapPb` khi nạp lại giữa phó bản (`mapW`/`mapH` thiếu hoặc `<= 4`), chưa đọc được thì trả `PB_HT_CHO_DOC_MAP` (thử lại tối đa 1 lần/giây, không chạy mù).
  - Thêm `ModQBang._StepTimDichMT(P, scene, nowMs, px, py)` + `ModQBang._NextTimDichMT`: giai đoạn thẳng đi tới toạ độ đã nhớ (nếu có) rồi `(21,103)` (chờ 5 s, không giới hạn thời gian), tách riêng mốc đứng yên (`mocX`, `mocY`, `mocAt`) với bộ đếm kẹt (`ketN`, `ketX`, `ketY`): rời > 8 ô hoặc đánh quái (`mobNearMe`) chỉ đặt lại mốc đứng yên, đang niệm ngựa (`castUntil` hoặc `LEN_NGUA`/`UNSTICK_XUONG_NGUA`/`CASTING`) chỉ tạm ngưng đồng hồ `mocAt`, `ketN` chỉ về 0 khi rời vị trí kẹt > 12 ô hoặc đổi đích, đủ 3 lần x 10 s thì bỏ đích; giai đoạn đường đi 17 điểm + `(21,103)` thành điểm 18 (2 vòng), hết 2 vòng log NPC đang thấy, xoá `P.mtTim` và gọi `ModQBang.ChoThuLai("KHONG_THAY_NPC_DICH ...")`.
  - `_StepHoTong600009` (tìm con thú): map 128x128 dùng 17 điểm đi xuôi/ngược (`ModQBang._AdvanceHoTongIdx`, không nhảy 17 -> 1), 40 s/điểm, bỏ điểm kẹt 2 lần.
  - Nhớ toạ độ NPC đích vào `ModQBang._npcDich` và file `kl3d_npc_dich.txt` trong `KL3DUI.DumpDir` (`_DocNpcDich` 1 lần/phó bản, `_LuuNpcDich` khi chưa có hoặc lệch > 3 ô, giữ khoá khác, kiểm biên `(0, cỡ map)`); log 1 lần khi thấy NPC đích và bổ sung toạ độ NPC vào dòng log nói NPC đích.
- `.gitignore`: thêm `kl3d_npc_dich.txt`.
- Test: cập nhật điều kiện test `11b` trong `tests/lua/pb01/t_keep01_qb.lua` (giữ map 128 và 12 nhịp x 10 s), thêm `tests/lua/pb01/t_qb20.lua` (15 phép thử, gồm 3 phép thử sau review lần 1: niệm ngựa định kỳ, dao động lệch 6 ô, rời vị trí kẹt 15 ô; và phép thử 14 sau review lần 2: đứng 9 s lệch 6 ô 1 s lặp lại vẫn bỏ đích trong 40 s) và đăng ký vào `tests/run_tests.py`. Trong game: 1 lượt chạy đúng (log 14:37 30/12, thấy NPC đích ở (20,106), nói chuyện rồi sang bước trả Q); các nhánh dự phòng chưa gặp.

## BUILD-01 (30/12/2026): Build lại và bảo đảm Update chạy được
Theo [SPEC BUILD-01](2026-12-30_SPEC_BUILD01_BUILD_VA_UPDATE.md).
- `.gitattributes` (mới): file `.bat` luôn là CRLF, kể cả trong zip của GitHub. Trước đó Update ghi đè file `.bat` đang chạy bằng bản LF nên báo "Cap nhat that bai" dù đã xong.
- `Update_LinhNXAuto.ps1`: không ép tắt Auto (chờ 15 giây, rồi nhắc đóng tay tối đa 120 giây, vẫn mở thì dừng, chưa thay gì); chỉ đóng Auto của đúng thư mục đang cập nhật; kiểu zip / Token build xong mới đóng Auto; có lỗi thì mở lại Auto cũ; file giống nhau thì không ghi đè.
- Build lại `bin/KL3DAuto.Gui.exe` và `Release/LinhNXAuto.exe` từ main `c3ef556` (có OFF-01).
- Không sửa `Update_LinhNXAuto.bat`: đổi file này sẽ làm bản cũ báo hỏng giả một lần.

## QB-22 (31/12/2026): Q bang giữ đúng Q trong phó bản, hộ tống không bỏ thú, tránh cổng và có lối thoát
Theo [SPEC QB-22](2026-12-31_SPEC_QB22_GIU_Q_TRONG_PHO_BAN_HO_TONG.md). Chỉ sửa Lua, không build Core/GUI.
- `lua/modules/mod_q_bang.lua`:
  - **2.1 Giữ Q của phó bản**: thêm `st.pbQ` (`scene, w, h, chuId, qId, at`) qua `_EnsurePbQ` (lấy `prevScene` trước khi cập nhật `st.lastScene`, theo thứ tự: từ map ngoài vào -> file nhớ `kl3d_qb_pb_<tên>.txt` trong `KL3DUI.DumpDir` -> đoán `PhatTrien` 600009 khi map 128x128 -> để trống thử lại). Trong phó bản ưu tiên giữ chữ của `st.pbQ` (bỏ qua nghỉ/kẹt/thiếu/hết lượt của các chữ khác); nếu Q đó không còn trong sổ thì không làm chữ khác mà chờ 60 s (`PB_CHO_GAME_DUA_RA`) rồi rời phó bản. Xoá `st.pbQ`, `st.ht`, `st.pbStill` và ghi `scene=-1` ra file nhớ khi đã ra khỏi phó bản; `ResetTam` giữ lại `pbQ`, `ht`, `htTen`.
  - **2.2 Không ra được phó bản**: nhánh `st.leaveStuck` khi `KHONG_RA_DUOC_PHO_BAN` quay lại đúng chữ của `st.pbQ`; riêng Mục trường (`128x128`, Q `600009`) mọi lần cần rời khi Q chưa xong (`leaveStuck`, Q không còn trong sổ) đi qua cổng ra 2.5 thay vì tìm NPC trong `LeaveInstance`.
  - **2.3 Bám thú kiểu iAuto (`_StepHoTong600009`)**: tách trạng thái hộ tống sang `st.ht` (sống qua việc tạo lại `st.pb`). Thấy thú -> cập nhật chỗ thấy cuối, xoá mất dấu/thoát, log toạ độ + máu (từ `ListMobs`) khi đổi > 2 ô hoặc đổi máu (tối đa 1 dòng/5 s); cách > 2 ô luôn chạy theo kể cả có quái và bấm thú >= 2 s; cách <= 2 ô có quái quanh thú <= 8 ô hoặc quanh mình <= 5 ô thì `Fight` `rad = 8`; không có quái thì bấm thú mỗi 2 s (`PB_HT_BAM_THU`/`PB_HT_CHO_THU`, log lần 1 và mỗi 10 lần). Mất dấu -> tới chỗ thấy cuối trước (<= 3 ô, tối đa 15 s hoặc kẹt 2 lần), sau đó 17 điểm (đánh quái <= 8 ô tối đa 20 s một chỗ, trạng thái `PB_HT_TIM_THU`).
  - **2.3b Tránh cổng ra**: thêm `MUC_TRUONG.cong = (80,117)`, `tranh = 5`, `vong = (74,101)` và `ModQBang._MoveMT` / `_PushFromCong` / `_SegDistToPoint` cho mọi `MoveTo` hộ tống (bám thú, chỗ thấy cuối, 17 điểm, `_StepTimDichMT`, đi tới NPC đích) và đẩy tâm `Fight` ra ngoài bán kính 5 ô quanh cổng; thú đứng trong 5 ô quanh cổng thì chờ ở mép 5 ô, vẫn bấm thú, không tính mất dấu/kẹt.
  - **2.4 Không đánh thú và NPC đích**: `ReadMissions` cập nhật `st.htTen = { thu, dich }` cho Q 600009 (không phụ thuộc `st.pb`); `BuildMobSkipSet` gắn metatable `__index` so qua `_NoSpace` (khớp chứa, tên rỗng không khớp).
  - **2.5 Lối thoát khi mất thú**: vào giai đoạn thoát (`_StepThoatCongMT`, `PB_HT_THOAT_CONG`) khi đủ 2 lượt 17 điểm, quá 6 phút, hộp thoại KimCầm có "không thấy nữa" + "tìm nó về", kẹt 15 phút, hoặc Q báo hỏng (`m.fail`) trong phó bản; thử bước vào cổng `(80,117)` tối đa 3 lần (lùi 6 ô theo hướng `(69,113)` giữa các lần, quá 90 s tính 1 lần); đủ 3 lần mới hủy đúng Q 600009 (`Abandon` tối đa 3 lần cách >= 5 s), `LogLoi` 1 dòng, log mốc 5/15/30/60 s rồi `ChoThuLai` 60 s thử lại cổng 3 lần, không tuần tra và không làm chữ khác trong phó bản. Map hộ tống cỡ khác 128x128 sau 6 phút gọi `LeaveInstance(nowMs, nil, true)` rồi mới hủy.
  - **2.6 Đồng hồ kẹt**: cùng memo mà Q chuyển từ chưa xong sang xong thì đặt lại `st.memoAt = nowMs`.
  - **2.7 (QB-21)**: mọi chữ khác `QuocPhong` không dùng `SPECIAL` nữa mà vào `InstanceFight` (`QuocPhong` giữ đường cũ, gọi `_DocMapPb(scene)` 1 lần khi vào); bổ sung cho Phát Triển không phải hộ tống: 5 s không quái trong 15 ô thì nói NPC gần nhất trong 20 ô (bỏ pet, mỗi sid >= 30 s), bấm hết rồi đóng (đệ tử Khuếch Trương đã có sẵn trong nhánh `isKT` của `InstanceFight`). Thêm `_WatchPbStill` quanh `InstanceFight`: đứng yên 90 s (không nhích > 2 ô, không quái giảm máu, không hộp thoại/niệm ngựa/chờ có chủ ý) lần 1–2 xoá `st.pb` + `ResetPbFightState()` + `QuenKet()` (giữ `st.pbQ`, `st.ht`); lần 3 `LogLoi("QB_PB_DUNG_YEN", ...)` và đặt `st.leaveStuck`, không ra được thì `ChoThuLai`.
- `.gitignore`: thêm `kl3d_qb_pb_*.txt`.
- Test: thêm `tests/lua/pb01/t_qb22.lua` (33 phép thử bao phủ 2.1–2.7 và R1–R10) và đăng ký trong `tests/run_tests.py`.
- Sửa theo [REVIEW QB-22 lần 1](2026-12-31_REVIEW_QB22_LAN1.md) (R1–R10):
  - **R1**: `_HasLostPetDialog` kiểm `U().NpcDialogOpen()` trước khi đọc `Options()`.
  - **R2**: `st.leaveStuck` trong Mục trường nếu Q đã xong thì xoá `leaveStuck`, `leaveStuckStill`, dấu kẹt của chữ đó, đặt `st.memoAt = nowMs` rồi đi tiếp tìm NPC đích.
  - **R3**: đang hộ tống thấy thú trong 60 s gần nhất (`st.ht.lostAt == nil`) dùng trần 30 phút như `activeFight`.
  - **R4**: nhánh tạm dừng > 30 s / `prevStepAt == nil` ở đầu `StepInner` đặt lại `st.pbStill`, `st.ht.lostAt`, `goLastSince`, `ptAt`, `fightAt`, và các mốc `tryAt`, `nearAt`, `stillAt`, `luiAt` trong `st.ht.thoat`.
  - **R5**: `_EnsurePbQ` xét sổ có 600009 + map 128x128 + tên map "Mục trường" trước nhánh `(a)`.
  - **R6**: `hasPbQ` ngoài Mục trường chỉ cần `pbM ~= nil` (chịu Q con 600036/600037 đổi id); chỉ Mục trường so đúng id.
  - **R7**: `_MoveMT` dùng 2 điểm vòng `(74,101)` và `(90,90)` (chọn điểm có cả 2 đoạn cách cổng >= 5 ô với tổng đường ngắn nhất; dự phòng điểm có đoạn đầu an toàn), tránh dao động khi đích ở phía đông cổng.
  - **R8**: thấy lại thú trong `_StepHoTong600009` xoá `ht.pi`, `ht.dir`, `ht.curStuck` để lần mất dấu sau bắt đầu từ điểm gần nhất.
  - **R9**: Phát Triển không hộ tống (2.7a) bỏ qua dòng khớp `ModQBang.PB_EXIT_KEYS` thay vì `ClickAll()`.
  - **R10**: thêm `_FightRadMT` giới hạn `rad = min(8, dCong - 3)` (không dưới 2) cho mọi lệnh `Fight` hộ tống trong Mục trường.
  - Test: sửa `2b` (cho khớp R3), `5a` (đặt lại `W.x, W.y = 50, 50`, `W.tx, W.ty = nil, nil`), `6c` (kiểm `try` đúng nhịp hủy đầu tiên), thêm 10 phép thử `9a`–`9j` (R1–R10) và cập nhật số lượng thành 33 trong `tests/run_tests.py`.
- Sửa theo [REVIEW QB-22 lần 2](2026-12-31_REVIEW_QB22_LAN2.md) (R11–R12):
  - **R11**: `LeaveInstance` gọi `_FightRadMT(fx, fy, 12)` khi dọn quái quanh NPC đích và `_FightRadMT(fx, fy, 10)` khi dọn quái quanh mình (bán kính gốc trước QB-22).
  - **R12**: `_StepHoTong600009` bước 3 tính `fRad` trước rồi đếm quái quanh tâm đánh `(tx, ty)` trong `fRad` và quanh mình trong `min(5, fRad)`; không có thì sang bước 4 bấm thú.
  - Test: bổ sung `5b` (kiểm tên thú/đích rỗng không làm `BuildMobSkipSet` bỏ qua quái thường), thêm `9k` (R11) và `9l` (R12) trong `tests/lua/pb01/t_qb22.lua`, cập nhật số lượng thành 35 trong `tests/run_tests.py`. Chưa thử trong game.

## QB-23 (31/12/2026): Q bang không kẹt ở toạ độ cổng thành bang dự phòng
Theo [SPEC QB-23](2026-12-31_SPEC_QB23_CONG_THANH_BANG_DU_PHONG.md). Chỉ sửa `GoCity` trong `lua/modules/mod_q_bang.lua`.
- `lua/modules/mod_q_bang.lua` (`GoCity`):
  - `VAO_THANH` thành công: đặt lại `st.gateAlt = 1` và xoá `st.gateKetAt`.
  - `MoveTo` tới cổng trả `KET_HAN`, hoặc `KET_CUNG` khi đang ở toạ độ 2: đổi toạ độ `1 <-> 2`, xoá `st.gateKetAt`, gọi `GAutoAdapter.QuenKet()` (nếu có), tăng `st.gateFail`, log 1 dòng toạ độ cũ -> mới, trả `GATE_DOI_TOA_DO` (không còn trả `GATE_DI_KET_HAN`); đủ 4 lần đặt `st.gateFail = 0`, `st.gateAlt = 1` và trả `KHONG_VAO_DUOC_THANH_BANG`. Riêng `KET_CUNG` khi đang ở toạ độ 1 giữ nguyên trả `GATE_DI_KET_CUNG` để `Step` gọi `ChoThuLai` ngay.
  - Đang dùng toạ độ 2 (`st.gateAlt == 2`) mà đi quá 60 s chưa tới: đổi về toạ độ 1, xoá `st.gateKetAt`, gọi `QuenKet()`, log 1 dòng và trả `GATE_DOI_TOA_DO`; mốc `st.gateKetAt` đặt lại khi đổi toạ độ, đổi scene (`st.gateScene`), hoặc hơn 30 s không gọi `GoCity` (`st.gateCallAt`); nạp lại Lua với `st.gateAlt = 2` chưa có mốc giờ vẫn tự đặt mốc và đưa về 1 trong 60 s.
  - Đổi sang thành khác (`st.gateHome ~= nil and st.gateHome ~= home`): bắt đầu lại từ toạ độ 1 (`st.gateAlt = 1`, `st.gateKetAt = nil`).
- Test: thêm `tests/lua/pb01/t_qb23.lua` (9 phép thử theo 5 mục spec, gồm ca Hà Nhi ở Lạc Dương và ca `KET_CUNG` ở toạ độ 1) và đăng ký trong `tests/run_tests.py`. Chưa thử trong game.

### Kết quả trong game của QB-22 và QB-23 (31/12/2026, đọc log tới 13:35)
- QB-22: 3 lượt hộ tống Mục trường (map 44, 91, 95) đều tới NPC đích (20,106) và trả Q xong, mỗi lượt khoảng 3-4,5 phút. 1 lượt mất dấu thú rồi vẫn hoàn thành.
- QB-22: 28 lần vào phó bản có log giữ đúng Q (Phát Triển, Khuếch Trương, Công Trình, Thương Nghiệp).
- Chưa gặp trong game: chạy ra cổng (80,117) khi mất hẳn thú, canh đứng yên 90 s, toạ độ cổng thành bang dự phòng (QB-23).

## QB-21 (31/12/2026): Đứng im tự gỡ 3 lần trước, "Dừng module" chỉ bỏ tích việc đang kẹt
Theo [SPEC QB-21](2026-12-31_SPEC_QB21_GUI_DUNG_IM_TU_GO.md). Không đổi Core, không thêm ô GUI mới, không đổi khoá `.ini`.
- `src/KL3DAuto.Gui/IdleGuard.cs` (mới): lớp thuần C# `IdleGuard` (`Update`, `Count`, `FirstOfEpisode`, `Reset`, `NormalizeStatus`) chuẩn hoá các trạng thái `_MOVING`, `_DI_VONG`, `_LEN_NGUA`, `_KET_HAN`, `_KET_CUNG` thành `DI_CHUYEN`; đứng im trong bán kính <= 2 ô cùng scene và trạng thái chuẩn hoá; tự gỡ 3 lần (`Unstick`) trước khi `Act` đúng 1 lần; đặt lại `Count` và cờ `Act` khi đổi scene, rời > 5 ô, qua 2 x `idleMin` chưa `Act`, đã `Act` mà đổi trạng thái, hoặc đồng hồ lùi.
- `src/KL3DAuto.Gui/MainForm.cs`:
  - Giữ một `IdleGuard` riêng cho từng `AccountContext`; `CheckIdleAlarm` dùng `IdleGuard` (gọi `KL3DAuto.TuGo(nowMs)` trong `try/catch` khi `Unstick`, `RaiseAlarm` lần đầu của đợt và khi `Act` kèm "đã tự gỡ 3 lần không được"); `CheckIdleReport` dùng chung `IdleGuard.NormalizeStatus`.
  - Thêm `IdleStopKeys` và `StopStuckModuleForIdle`; `StopActiveModulesForIdle` thêm tham số `List<string> keys = null` để "Dừng module" (và nhánh "Thoát game" không có Tự đăng nhập lại) chỉ bỏ tích việc đang kẹt, giữ nhân vật chạy tiếp nếu còn việc khác (trừ Thương nhân đang cầm ngân phiếu, không rõ việc, không tắt được ô nào, `SAFE_KET_LAP` hoặc `Process.Kill` thất bại thì dừng tất cả như cũ).
  - Bổ sung 5 trạng thái chờ có chủ ý vào `IdleWhitelistPrefixes` (`KC_CHO_THU_LAI`, `TC_CHO_THU_LAI`, `BTD_CHO_THU_LAI`, `TT_CHO_LUOT_`, `Q12_CHO_CHU_NHOM`); không thêm `Q12_Q1_THAT_BAI_CHO_TAY`. Cập nhật chú thích ô "Khi đứng im".
- `lua/kl3d_auto_main.lua`, `lua/modules/mod_q_bang.lua`:
  - `KL3DAuto.Step` ghi `KL3DAuto._viec` (giữ giá trị cũ khi chết / ghost / chờ niệm; không chạy việc nào thì `nil`); thêm `KL3DAuto.ViecDangChay()` và `KL3DAuto.TuGo(nowMs)` (dùng lại `SeqCleanup`, chỉ xử lý việc đang chạy, không gọi `Reset()`, không đổi `Seq.cur`).
  - Thêm `ModQBang.TuGoDungIm(nowMs)` xoá `q`, `exit`, `gateAlt = 1`, `gateKetAt = nil` (trong phó bản và không đang rời thì xoá `pb` + `ResetPbFightState()`), giữ nguyên `memoAt`, `stuck`, `rest`, `pbQ`, `ht`, `pbStill`, `thuLai*`, và bỏ qua khi đang chờ thử lại (`st.thuLaiAt`).
- Test: thêm 18 phép thử `GUI-QB21-01`..`18` trong `tests/gui/GuiTests.cs`, thêm `tests/lua/pb01/t_qb21.lua` (10 phép thử), cập nhật `tests/run_tests.py`. Chưa thử trong game.
- Sửa theo [REVIEW QB-21 GUI lần 1](2026-12-31_REVIEW_QB21_GUI_LAN1.md) (R1–R5):
  - **R1**: thêm `"%~dp0src\KL3DAuto.Gui\IdleGuard.cs"` ngay sau `AccountContext.cs` trong `Build_Auto.bat` và `Build_Standalone.bat` (giữ CRLF).
  - **R2**: `AccountContext.cs` xoá `IdleSince`, `IdleSig`, `IdleAlarmed`, thêm `public readonly IdleGuard Idle = new IdleGuard();`; `MainForm.cs` bỏ `_idleGuards` / `GetIdleGuard` và các chỗ dọn từ điển, đưa `ResetIdleTrack` về `static` dùng `acc.Idle.Reset()`.
  - **R3**: `KL3DAuto.TuGo` dọn hàng đợi và các trường đi kèm đúng theo từng module (Q12: `q*`, `pending`, `activeOp`, `clickAt`; SM: `q*`, `accepting`, `returning`, `retGoneAt`, `returnIdx`, `stopReason`; KC/TC/CP/LT: `q*`, `clickAt`; TA: `q*`, `accepting`; CT: `q*`; BTD: `q*`, `pendingAccept`, `pendingReturn`; ATAB: `clickQ`, `clickQi`, `clickQAt`, `npcWaitUntil`, `npcWaitLog`; CD không có hàng đợi nên chỉ làm bước chung `SeqCleanup`). Không xoá đếm lượt, vòng, Q đang giữ.
  - **R4**: thêm `GUI-QB21-19`..`23` trong `tests/gui/GuiTests.cs` chạy `StopActiveModulesForIdle` qua `MainForm` thật; nâng ngưỡng `CSHARP don vi` trong `tests/run_tests.py` lên 218.
  - **R5**: cập nhật test 9 (Sư Môn giữ `State.rounds` và `Mem.byChar.*.rounds`) và thêm test 11 (Q12 xoá `q`/`pending`/`activeOp`/`clickAt`, giữ số vòng & Q đang giữ), test 12 (ATAB & CD) trong `tests/lua/pb01/t_qb21.lua`; nâng ngưỡng `t_qb21` lên 12 trong `tests/run_tests.py`. Chưa thử trong game.

### Kiểm trước khi phát hành theo BUILD-01 (31/12/2026, bản build `563574c`, bản cũ `2fc6e39`)
- Bộ test: 1764 đạt, 1 hỏng có sẵn (`CORE-SIG-13`).
- Update thử trong bản sao với kho giả, 20/20 ca đạt: `Update_Auto.bat` (cả khi game giữ Core và khi có file trùng tên), `Update_LinhNXAuto.bat` kiểu git và kiểu zip với zip thật của GitHub, `/thu`, bản mới lên bản sau, mất mạng, zip hỏng, build lỗi, Auto đang mở, Auto không chịu đóng; ini, accounts, `kl3d_*.txt`, logs còn nguyên; `Update_LinhNXAuto.bat` không đổi byte nào.
- Auto đang mở chỉ thử bằng exe giả. Trong `Update_Auto.bat` bản thử, lệnh đóng và mở Auto được thay bằng lệnh rỗng để không đụng Auto đang chạy. Kiểu `Token` chưa thử.
- `KL3DAuto.Core.dll`, `KL3DAuto.Bridge.exe` giữ nguyên vì mã nguồn không đổi. Phần "Khi đứng im" chưa thử trong game.
