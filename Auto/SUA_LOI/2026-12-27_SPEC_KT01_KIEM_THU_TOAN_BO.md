# KT-01: Đặc tả kiểm thử toàn bộ Auto

- Ngày: 27/12/2026. Phiên bản được kiểm: nhánh `gop/fix27-key01-pb01` (e665498).
- Yêu cầu của Sandy: kiểm test, review chi tiết, viết đặc tả, tạo testcase, test lại toàn bộ mã nguồn theo chuẩn quốc tế; lấy **iAuto và GAuto làm chuẩn**; bỏ hàm và biến không còn dùng.
- Tài liệu đi kèm: [REVIEW KT-01](2026-12-27_REVIEW_KT01_TOAN_BO_AUTO.md), [danh sách testcase](2026-12-27_SPEC_KT01_DANH_SACH_TESTCASE.md), [SPEC CLEAN-02](2026-12-27_SPEC_CLEAN02_BO_CODE_THUA.md).

## 1. Chuẩn tham chiếu
| Chuẩn | Dùng vào việc gì |
|---|---|
| ISO/IEC/IEEE 29119-3, 29119-4 | Bố cục đặc tả, testcase, báo cáo; kỹ thuật phân vùng tương đương, giá trị biên, bảng quyết định, chuyển trạng thái, đoán lỗi |
| ISO/IEC 25010 | Nhóm chất lượng cần kiểm: đúng chức năng, tin cậy, tương thích, bảo mật, bảo trì |
| Kiểm thử đột biến | Đo chất lượng test: sửa sai mã có chủ ý, test phải báo hỏng |

Đây là áp dụng cách làm của các chuẩn trên, **không phải** chứng nhận của tổ chức bên ngoài.

## 2. Chuẩn đúng/sai (test oracle)
Thứ tự ưu tiên khi hai nguồn khác nhau:
1. Điều Sandy đã chốt (ví dụ Key = đội trưởng tổ đội, AutoHit phải tắt).
2. iAuto: quy trình nhiệm vụ, phó bản, tổ đội (`E:\TLBB\Lauto\LAuto\src\iAuto`).
3. GAuto: dữ liệu `GAuto_Auto_Full/TLBB.db`, cách hồi phục, nhặt và lọc đồ, tab Tiện ích.
4. File game thật đang cài: `KL3DClient.exe`, `LuaPlus.dll`.

Không chép mã của iAuto hay GAuto; chỉ so hành vi và dữ liệu.

## 3. Phạm vi và cách test từng phần
| Phần | Cách test | Kỹ thuật |
|---|---|---|
| Core.dll (C++) | Chép các vùng của `KL3DClient.exe` thật vào một tiến trình riêng, chạy đúng các hàm dò mẫu của Core. Không chạy lệnh nào của game | Dò từng tính năng, tính năng sai mẫu phải tự tắt |
| Gui, Bridge (C#) | Biên dịch chung mã nguồn thật với test, gọi thẳng hàm riêng | Giá trị biên, đọc-ghi khứ hồi, dữ liệu hỏng |
| Lua (21 file) | Chạy bằng chính `LuaPlus.dll` của game với API game giả lập | Giá trị biên, bảng quyết định, chuyển trạng thái, bơm lỗi |
| Hợp đồng Gui với Lua với Core | So tên hàm, khoá cấu hình, mã trạng thái hai bên | Phân tích tĩnh |
| Dữ liệu | So từng dòng với TLBB.db của GAuto | So khớp toàn bộ |
| Mã thừa | Phân tích cú pháp Lua, cảnh báo của trình biên dịch C# | Phân tích tĩnh |

**Ngoài phạm vi:** test trên game thật (cần Sandy cho chạy vì đụng vào nhân vật đang treo) và anti-cheat (theo quy tắc dự án).

## 4. Nhóm testcase
| Mã | Nội dung | Chuẩn so |
|---|---|---|
| CORE-SIG-01..17, R3 | Mẫu dò hàm của Core trên bản game đang cài | File game |
| GUI-ENC, GUI-LUA | Bảng mã, thoát ký tự khi gửi vào game | Bảng VISCII, Lua 5.0 |
| GUI-CFG, GUI-SKILL, GUI-INI | Cấu hình đi từ ô tích tới module Lua, lưu và đọc lại | Quy tắc cấu hình theo nhân vật |
| GUI-ACC, GUI-SRV | Lưu tài khoản mã hoá, đọc danh sách máy chủ | File máy chủ của game |
| GUI-ERR, GUI-PACK | Gom log lỗi, đóng gói, che thông tin riêng | SPEC LOG-01 |
| GUI-Q12, GUI-STOP, GUI-IDLE | Đếm vòng theo ngày, dừng, báo đứng im | Quy trình iAuto |
| LUA-HP, LUA-MP | Hồi máu, mana, thú | GAuto: bảng HPItem, MPItem |
| LUA-LOOT, LUA-DEL, LUA-SELL | Lọc đồ nhặt, huỷ, bán | GAuto tab Vật phẩm |
| LUA-DIE, LUA-CITY, LUA-BAG, LUA-STAT, LUA-PT | Chết, về thành, túi, cộng điểm, tổ đội | GAuto tab Tiện ích |
| LUA-FIGHT, đánh theo Key | Chọn quái, bán kính, tên, gom, Key | iAuto, SPEC KEY-01 |
| Phó bản, Q3 Tô Châu | Kỳ Cuộc, Ác Tặc, Ác Bá, Túc Cầu, Q3 | iAuto, SPEC PB-01, Q3-01 |
| SMOKE-01..03 | 20 bản cấu hình module × 7 map × 150 nhịp: bình thường, Core cũ, API game lỗi | Không được văng lỗi |
| HD-01..06 | Hợp đồng Gui, Lua, Core | Hai bên phải khớp |
| DL-01..08 | Dữ liệu cổng, khoáng dược, trồng trọt, Ác Tặc, thuốc | TLBB.db |

Từng testcase kèm kết quả nằm ở [danh sách testcase](2026-12-27_SPEC_KT01_DANH_SACH_TESTCASE.md).

## 5. Quy ước kết quả
- **DAT**: đúng mong đợi. **HONG**: sai, cả bộ báo hỏng.
- **DA_BIET**: lỗi thật đã tái hiện được, có mã trong REVIEW, chưa sửa. Khi có người sửa xong, testcase tự báo HONG để nhắc đổi nó thành test thường.
- **BO_QUA**: máy thiếu game hoặc Visual C++. Khi đó kết quả chung là CHƯA ĐỦ, không được coi là đạt.
- Mỗi bộ có số phép thử tối thiểu; chạy thiếu là hỏng.

## 6. Cách chạy
```
Run_Test.bat
Run_Test.bat --dot-bien        (thêm kiểm thử đột biến)
Run_Test.bat --phu             (thêm độ phủ dòng lệnh Lua)
Run_Test.bat --ra <thư mục>    (xuất junit.xml và danh sách testcase)
```
Test không mở game, không gửi lệnh vào game đang chạy, chỉ ghi vào thư mục tạm. Cần Python 3; phần Core cần Visual C++.

## 7. Điều kiện vào và ra
- Vào: các nhánh cần gộp đã gộp, biên dịch được.
- Ra: kết quả chung `DAT`; không mã thừa; mọi `DA_BIET` có mã trong REVIEW.
- Chạy lại toàn bộ sau **mỗi** lần sửa mã và sau **mỗi** lần game cập nhật (bộ CORE cho biết ngay tính năng nào mất).
