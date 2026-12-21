# Rà Soát Khoảng Trống & Lộ Trình Phát Triển — LinhNXAuto (Kiếm Long 3D)

- **Ngày lập**: 2026-12-21
- **Cơ sở đối chiếu**:
  - Mã nguồn hiện tại của **LinhNXAuto** (`Auto/src/`, `Auto/lua/`, 14 module trong `Auto/lua/modules/`, cập nhật đến `SM-11` & `47g`).
  - Phân tích **iAuto** (`Auto/PhanTich/iAuto/` + `SUA_LOI/2026-12-18_PHANTICH_SO_SANH_IAUTO_KIEMLONG.md`).
  - Phân tích **GAutoFree / GAuto** (`Auto/PhanTich/GAutoFree/`, `Auto/PhanTich/GAuto/`).
  - Danh sách **1,250 Lua API thật** của client Kiếm Long 3D (`Auto/PhanTich/KiemLong3D/kl3d_lua_apis.txt`).

---

## 1. Bảng đối chiếu những tính năng iAuto / GAuto đã có, Kiếm Long 3D hỗ trợ API, nhưng LinhNXAuto CHƯA có (hoặc mới ở mức demo)

| Nhóm | Tính năng còn thiếu / chưa hoàn thiện | API Kiếm Long 3D hỗ trợ | Độ khả thi & Rủi ro |
|---|---|---|---|
| **1. Train / Đánh quái** | **Đánh theo Key (`->Key`)** & **Gom quái (`Gom`/`Lure`)** *(ô UI `_rdioKey`, `_rdioGom`, `_numGom` đã có trên `MainForm.cs` nhưng chưa nối logic)* | `GetTeamMemberInfo`, `AutoHit`, `TargetFrame` | Cao · Rủi ro thấp |
| **2. Tổ đội & Kéo PT** | **Quản lý nhóm cố định (#1/#2/#3)**, **Chờ đủ đội trước khi vào phó bản**, **Tự kéo tổ đội theo sau (`InTeamFollowMode`)**, **Triệu tập đội (`TRIEUTAP`)** | `GetTeamMemberCount`, `IsTeamLeader`, `IsTeamMemberInScene`, `InTeamFollowMode`, `InviteTeam`, `KickTeamMember` | Cao · Rủi ro thấp |
| **3. Chế Dược & Kỹ năng sống** | **Tự động Chế Dược / Nấu Nướng / Nghề Chế Môn Phái** (chế hàng loạt theo tinh lực/hoạt lực từ 289 công thức đã giải mã) + **Tự hợp thuốc Trân Thú** | `Compound_Preparation`, `GetPrescrList_Item*`, `GetPrescr_Consume_Vigor_Energy`, `GetPrescr_Item_Maximum` | Cao · Rủi ro thấp |
| **4. Túi đồ & Thương khố** | **Sắp xếp tay nải tự động** (`PackUpPacket`), **Cất thương khố khi đầy túi** (hoàn thiện bước 2 của `SAFE-05`), **Tự đi bán rác & sửa trang bị khi độ bền thấp** (`GetItemRepairCount`) | `PackUpPacket`, `GetItemRepairCount`, `AskOpenShop`, `BankTable` (qua Core) | Cao (Sắp xếp/Sửa đồ) · Trung bình (Cất kho) |
| **5. Hồi phục & Sống sót** | **Tự trị liệu ở NPC** (trước khi vào phó bản / sau khi tử vong về thành), **Tự mua thuốc/tư bổ đan khi hết**, **Mở rương/hộp thưởng tự động** | `AskOpenShop`, `BuyShop`, `NpcTalk` | Cao · Rủi ro thấp |
| **6. Quản lý Pet** | **Tự cộng điểm tiềm năng Pet** khi lên cấp, **Tự đổi Pet luyện cấp** khi đạt mốc level, **Tự dùng skill chủ động Pet** linh hoạt | `GetPet_Count`, `GetPetINFO`, `EnumPetSkillBarItem`, `Select_Pet` | Cao · Rủi ro thấp |
| **7. Nhiệm vụ & Phó bản** | Hoàn thiện các module đang demo/sơ khai: **Trừng Ác** (`mod_trung_ac.lua`), **Tàng Kinh Các**, **Thủy Lao**, **Bách Hoa Duyên**, **Yến Tử Ô / Phiêu Miễu Phong / Lâu Lan Tầm Bảo**; thêm tuỳ chọn **Bỏ Boss 2 Q2 Tô Châu**; kiểm chứng **Sư Môn 5 phái mới còn lại** (Mạn Đà, Đường Môn, Ác Nhân Cốc, Đào Hoa, Quỷ Cốc) | `KLQuest`, `EventRequest`, `AutoRunToTarget` | Trung bình (cần dò NPC/ID từng hoạt động) |
| **8. Vận hành đa acc** | **Chia màn hình (`Split View` 2×2, 3×2, 4×2)** + **Center/Maximize** cửa sổ game; **Thoát game / Tắt Auto khi xong việc** (xong 60 vòng SM, xong Thương Nhân, đạt cấp mục tiêu); **Hẹn giờ 0h reset ngày**; **Nhóm tài khoản L-Login**; **Tắt âm / Giới hạn CPU[0]** | Win32 API (`MoveWindow`, `ShowWindow`, `SetProcessAffinityMask`) | Rất cao · 0% rủi ro crash game |
| **9. Nhận thưởng hàng ngày** | **Điểm danh / Nhận Lễ bao / Nhận x2 kinh nghiệm / Đóng băng x2** tại NPC thành thị | `NpcTalk` + `EventRequest` | Trung bình (cần dò NPC từng sự kiện KL3D) |

### Những phần KHÔNG NÊN LÀM (rủi ro cao / không phù hợp Kiếm Long 3D)
- **Cường hóa, đục lỗ, khảm ngọc, tôi luyện, tháo/đeo trang bị tự động**: tiêu hao tài nguyên không hoàn tác, dễ mất đồ thật nếu lệch gói tin/lag.
- **Gom/Chia vàng, KNB, vật phẩm giao dịch giữa các acc**: rủi ro mất tài sản khi lỗi.
- **Auto PK / Tuyên chiến / Vượt Captcha / Fake MAC-HWID**: rủi ro khóa tài khoản và trái nguyên tắc dự án.
- **Phó bản/hoạt động mà server Kiếm Long 3D chưa mở**.

---

## 2. Lộ trình đề xuất theo 4 Giai đoạn (ưu tiên Giá trị thực chiến / Rủi ro thấp trước)

### Giai đoạn 1 — Ổn định vận hành & Tiện ích chạy dài ngày (Nhanh, 0% rủi ro crash)
1. **Chia màn hình (`Split View` 2×2, 3×2, 4×2) + Center/Maximize** cửa sổ game trên menu chuột phải & menu Hệ thống.
2. **Tự động Sắp xếp tay nải (`PackUpPacket`)** định kỳ hoặc khi nhặt đầy túi.
3. **Tự thoát game / Dừng acc khi xong mục tiêu** (xong 60 vòng Sư Môn, xong lượt Thương Nhân, đầy tay nải, đạt cấp mục tiêu) + **Hẹn giờ 0h** tự chạy lại nhiệm vụ ngày.
4. **Kiểm chứng thực tế Sư Môn các phái mới còn lại** (Ác Nhân Cốc `437`, Mạn Đà `184`, Đường Môn `521`) tương tự Vạn Kiếm Cốc `318` (xác nhận `SCENE_SCALE` + tọa độ NPC giao Q/dịch trạm).

### Giai đoạn 2 — Chiến đấu PT, Kéo tổ đội & Sống sót
1. **Hoàn thiện `->Key` (Đánh theo Key) & `Gom` (Lùa quái)** — nối logic cho các control đã tạo sẵn trên `MainForm.cs`.
2. **Quản lý nhóm cố định (#1/#2/#3) + Chờ đủ đội trước khi vào phó bản + Triệu tập đội** (phục vụ trực tiếp Q1/Q2/Q3 Tô Châu, Kỳ Cuộc, Túc Cầu, Ác Tặc, Ác Bá).
3. **Tự trị liệu ở NPC** (trước khi vào phó bản & sau khi tử vong về thành) + **Tự đi sửa đồ khi độ bền thấp** (`GetItemRepairCount`) + **Tự đi bán rác khi đầy túi**.

### Giai đoạn 3 — Chế Dược tự động, Thương khố & Quản lý Pet
1. **Module Auto Chế Dược & Nghề Chế Môn Phái** (`mod_che_duoc.lua`): dùng ngay `Compound_Preparation` + bảng 289 công thức vừa trích xuất (`Auto/PhanTich/CheDuoc/`), cho phép chọn công thức cần chế, tự chế hết tinh lực/hoạt lực, tự dừng khi thiếu nguyên liệu.
2. **Hoàn thiện `SAFE-05` (Cất thương khố khi đầy túi)** — dò xong hàm/gói cất đồ vào thương khố qua `KL3DAuto.Core.dll` để Q Bang & Tàng Bảo Đồ chạy liên tục không bị đầy túi.
3. **Nâng cấp Quản lý Pet**: tự cộng điểm tiềm năng khi Pet lên cấp, tự đổi Pet luyện cấp theo danh sách khi đạt mốc level.

### Giai đoạn 4 — Mở rộng Nhiệm vụ & Phó bản còn thiếu
1. Đưa **Trừng Ác** (`mod_trung_ac.lua`) từ bản demo lên bản chạy chính thức (giống cách đã nâng cấp Sư Môn `SM-02..11`).
2. Bổ sung các hoạt động hằng ngày mà server Kiếm Long 3D đang mở: **Tàng Kinh Các**, **Thủy Lao**, **Bách Hoa Duyên**, **Nhận/Đóng băng x2 kinh nghiệm**, **Điểm danh/Lễ bao**.
3. Nghiên cứu mở rộng phó bản tổ đội lớn (**Yến Tử Ô**, **Phiêu Miễu Phong**, **Lâu Lan Tầm Bảo**) sau khi hệ thống kéo PT ở Giai đoạn 2 đã ổn định 100%.
