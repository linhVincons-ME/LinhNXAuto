# PHÂN TÍCH: Toàn bộ menu và tab của iAuto (đối chiếu thanh menu KiemLongAuto)

- Ngày: 2026-12-18. Người hỏi: Sandy. Phân tích: Claude (chỉ đọc, không code).
- Nguồn: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto` — `GUI.Designer.cs` (menu chính, tab, menu chuột phải), `Setting.Designer.cs` (tab Setting), `Univer.Designer.cs` (tab Config), `TabLogin.Designer.cs`, `TabChat.Designer.cs`, `GUI.cs:1234-1236, 5348-5366`.
- Ảnh Sandy gửi (Hệ thống / Tiện ích / Thiết lập / L-Login / Help) là thanh menu của **KiemLongAuto** (`MainForm.cs:283-340`). iAuto **không** có menu nào trùng 5 tên đó; iAuto chia khác hẳn, xem bảng dưới.

## 1. Tổng quan

| Khu vực | Số lượng | Tên |
|---|---|---|
| Thanh menu chính | **7 menu** | Player, Hourly, Quest, Fuben, All, i, Go |
| Tab chính (trên) | **7 tab** | Game, Login, Pay, inbox, Setting, Config, Chat |
| Tab dưới (trong tab Game) | **3 tab** | Key, Life, Craft |
| Menu chuột phải danh sách game | 1 menu, 14 mục gốc (~86 lệnh lá) | Hide/Show, Split View, Di Chuyển, Tổ Đội, Thao Tác… |
| Menu khay hệ thống (tray) | 1 menu | Update, OnTop, Language, Game Patcher, Pause, Exit |

Số lệnh lá trong từng menu chính: Player 157, Hourly 43, Quest 51, Fuben 54, All 11, i 22, Go (nạp từ file `iAuto.Go.json`).

### Đối chiếu nhanh với 5 menu của KiemLongAuto

| Menu KiemLongAuto | Phần tương đương trong iAuto |
|---|---|
| Hệ thống (Ẩn/Hiện game, Đưa game lên trước, Thoát) | Menu **All** (Hide, Refresh, Quit OFFLINE, Quit All) + chuột phải danh sách game (Hide/Show/Center/Maximize/Split View, Quit) + menu tray (Exit, Pause, OnTop) |
| Tiện ích (Mở thêm game, chọn đường dẫn, ẩn auto, tắt máy…) | Menu **i** → Mở Game [Ctrl+O] 1/2/3/4/5/6/12/24/48/96 game, Chọn Đường Dẫn; tab **Setting** nhóm Hiệu Suất (Tắt máy khi thoát hết game, Ẩn khung chat, Tối ưu CPU/RAM…) |
| Thiết lập (skill F1, làm nhẹ, tự đồng ý chuyển cảnh, đồng bộ Lua) | Tab **Setting** (toàn bộ tuỳ chọn) + tab **Config** (danh sách vật phẩm Hủy/Bán/Dùng/Mua/Cất…) + slider Delay Auto |
| L-Login (profile đăng nhập, mở Launcher) | Tab **Login** (danh sách tài khoản, Relog, Wait, Wait 0h, Stop, Select Server, Run Launcher, Clone Zing) |
| Help | Không có menu Help; chỉ có Update / Language / Gift Code / Debug |

## 2. Thanh menu chính (7 menu)

### Player (Nhân vật / tiện ích thường dùng)

  - Thường Dùng
    - Đi Bán Rác
    - Trị Liệu
    - Bán Rác + Trị Liệu + Cất Đồ
    - Nhận x2
    - Đông x2
    - Phân Giải Trang Bị Pet
    - Tăng Sao Trang Bị Pet
    - Mở Sạp
    - Lên Giá Vật Phẩm
    - Chờ Giao Tàng Bảo Đồ
    - Thương Nhân
      - Dừng [Ctrl + Down ]
      - Quay Về [Ctrl + Left]
      - Đi Tới [Ctrl + Right]
    - Đổi Vàng Sang Giao Tử
    - Ngân Phiếu Đổi Tiền Mặt
  - Nhận Lại
    - Kinh Nghiệm
    - Nội Tức
    - Thiếu Thất Sơn
    - Yến Tử Ô
    - Tứ Tuyệt Trang
    - Phúc Địa
    - Vương Lăng
    - Tam Thần
    - Phiêu Miễu Phong
  - Gom
    - Đưa KNB Cho
    - Đưa Đồ + Vàng Cho
    - Đưa Tàng Bảo Đồ Cho
    - Chia Đồ Từ
    - Tặng Bách Hoa
  - Trang Bị
    - Đục Lỗ
      - 1 Lỗ
      - 2 Lỗ
      - 3 Lỗ
    - Lệnh Bài
      - Nâng Bảo Châu
        - Đỏ
        - Lục
        - Lam
        - Vàng
      - Tăng Sao
    - Mở Tàn Ấn - Bí Kĩ
      - Băng
      - Hỏa
      - Huyền
      - Độc
    - Tinh Thông + Tôi Luyện
      - Thể
      - Băng
      - Huyền
      - Hỏa
      - Độc
      - Trùng Lâu
    - Thần Khí
      - Lên 8 Sao
      - Cường Hóa 9
      - Cường Hóa 99
    - Cường Hóa
      - Trong Tay Nải Lên 7
      - Hào Hiệp Ấn Lên 9
      - Ám Khí Lên 9
    - Chế Thần Khí
    - Ngưng Tụ Bảo Giám
    - Giải Phong Chân Nguyên
    - Tăng Trưởng Thành Long Văn
    - Tháo Trang Bị
    - Đeo Trang Bị
    - Tháo + Đeo
    - Giám Định [Ctrl + /]
    - Yêu Cầu Hủy Vật Phẩm Quý
  - Thương Khố
    - Mở Từ Xa [Ctrl + B]
    - Cất Đồ
    - Lấy Đồ Không Cố Định
    - Lấy Đồ
    - Lấy Vàng
  - Thương Hội
    - Xuống Giá
    - Lên Giá
    - Lấy Đồ
  - Đi
    - Nâng Tâm Pháp
      - Buff Máu
      - Lên 30
      - Lên 40
      - Lên 45
      - Lên 50
      - Lên 60
      - Lên 75
      - Lên 80
      - Lên 90
      - Lên 100
    - Đi Tu Luyện
      - Thể Lực
      - Nội Lực
      - Thân Pháp
      - Cường Lực
      - Thể + Nội + Thân
    - Đi Mở Shop
      - Shop Trung Đô
      - Shop Chiến Công
      - Bách Bảo Các
      - Shop Vân Cẩm
      - Tiệm Thuốc
      - Shop Quan Sơn Hải
      - Hoa Ngọc Tập
      - Shop Tinh Bàn
    - Bá Giả Thiên Hạ
      - Càn
      - Khôn
      - Chiến Trường Phong Hỏa
    - Đi Mua Ngựa
    - Đi Nộp Tử Vi Huy Tinh
    - Đi Thanh Lý Nhiệm Vụ
    - Đi Giao Ngũ Hành Thiệp
    - Đi Mở Rộng Thương Khố
    - Đi Học Tinh - Chế + Luyện + Công
    - Đi Thỉnh Giáo Bí Kỹ
    - Đi Mua 100 Kim Sang Dược
    - Mua 250 Cỏ + 250 Thịt + 20 Đồ Chơi
  - Đi Sửa
    - Tăng Số Lần Sửa Chữa
      - Độ Bềnị 0/3
      - Độ Bền 1/3
      - Độ Bền 2/3
    - Võ Hồn
    - Thần Khí
    - Trang Bị
    - Private
  - Đi Đổi
    - Đổi Phiếu Ngọc Cấp 3
      - Thể Lực
      - Băng
      - Huyền
      - Hỏa
      - Độc
      - Kháng Độc
    - Cổ Lan Ngọc
      - Thể Lực
      - Băng
      - Huyền
      - Hỏa
      - Độc
      - Kháng Độc
    - Đổi Hiệp Ấn
      - Độc
      - Huyền
      - Hỏa
      - Băng
    - Đổi Hoa Lan Toái Phiến
      - Đổi Kim Tinh Thạch
      - Đổi Chân Nguyên Linh Phách
    - Đổi Chân Nguyên Linh Phách
    - Đổi Huyễn Sắc Câu Thiên Thái
    - Đổi Chí Tôn Miên Bố
    - Đổi Chí Tôn Bí Ngân
    - Đổi Loạn Phỉ Mật Hàm
    - Đổi Địa Linh Châu
    - Đổi Công Lực Đan
    - Đổi Bối Diệp Kinh Tàn Phiến
  - Đi Nhận
    - Nhận Thiên Mạch Phúc Trạch
      - La Phù Thành
      - Quân Thiên Thành
      - Triều Kinh Thành
      - Phụng Minh Trấn
    - Nhận Chiến Công + Tử Vi
    - Nhận Thưởng Quan Sơn Hải
    - Nhận Bùa Bảo Rương
    - Nhận Lễ Bao
    - Nhận Lệnh Bài
    - Nhận Bá Giả + Linh Thảo + Liên Tục
    - Nhận x2 x3 Võ Ý
    - Nhận Phúc Nguyên Lễ Hạp
    - Nhận Bách Hoa Hương Nang
    - Nhận 5 Giỏ Hoa
  - Chế Độ Pk
    - Hòa Bình
    - Thiện Ác
    - Nhóm
    - Bang
    - Quân Đoàn

### Hourly (Hoạt động theo giờ)

  - Ác Tặc
    - Auto
    - Vô Lượng Sơn
    - Kính Hồ
    - Kiếm Các
    - Thái Hồ
    - Tung Sơn
    - Đôn Hoàng
  - Ác Bá
    - Auto
    - Đào Hoa
    - Quỷ Cốc
    - Đường Môn
    - Mộ Dung
    - Tinh Túc
    - Tiêu Dao
    - Thiếu Lâm
    - Thiên Sơn
    - Thiên Long
    - Ngamy
    - Võ Đang
    - Minh Giáo
    - Cái Bang
    - Tuyệt Tình
    - Ác Nhân Cốc
  - Tàng Kinh Các
    - Auto
    - Tây Hồ
    - Nhĩ Hải
    - Nhạn Nam
  - Boss Trường Cảnh
    - Thương Sơn
    - Võ Di
    - Thảo Nguyên
    - Huyền Vũ Đảo
    - Kính Hồ
  - Túc Cầu
  - Kỳ Cuộc
    - Nhanh
    - Chậm
  - Lâu Lan Tầm Bảo
    - Nhanh
    - Chậm
  - Dã Trư
  - Móng Heo
  - Thiên Giáng Kỳ Thú
  - Phụng Hoàng Lăng Mộ
  - Mở Bảo Đồ Hiếm
  - Đoạn Bảo Mã Tặc

### Quest (Nhiệm vụ)

  - Daily
    - All
    - Rót Rượu
    - Bảo Vệ Bang
    - Thử Tài Vận May
    - Nguyện Vọng Thiên Linh
    - Thần Khí 9*
    - Thiên Kiếp Lâu
    - Tầm Ảnh Cửu Lê
      - Sơ
      - Khó
    - Chơi Cùng Niên Thú
    - Ăn Tiệc
    - Ngày Xuân Tao Nhã
  - Bang
    - Nha -> Xây Dựng
    - Nha -> Nghiên Cứu
    - Trường -> Khuyếch Trương
    - Thương -> Thương Nghiêp
    - Công -> Công Trình
    - Thư -> Kỹ Thuật
    - Lật -> Phát Triển
    - Binh -> Quốc Phòng
  - Con Cái
    - Tu Dưỡng
    - Phụ Mẫu
    - Nhận Con
    - Dùng Tàn Quyển
  - Cốt Truyện
    - Thăng Cấp
    - Nhiệm Vụ Exp 28->38
    - Nhiệm Vụ KNB Khóa
    - Ngộ Chân Nguyên
    - Chính Tuyến
    - Võ Ý
    - Vô Tự Phổ
    - Nhận x2 + Nhiệm Vụ Exp
    - Thiên Sư Kỳ Đãi
    - Bí Bảo
    - Bảo Thạch Biếu Tặng
    - Thông Bảo
    - Cấp 120
  - Bách Hoa Duyên
    - Tuần Hoàn
    - Trồng Hoa
    - Bón Hoa
    - Thu Hoạch
  - Sư Môn
  - Trừng Ác
  - Mở Bảo Tàng Đồ
  - Bí Cảnh
  - Sinh Tiêu
  - Dũng Đoạt Bảo Rương
  - Kiếm Tung Quần Hùng
  - Võ Đạo
    - Công
    - Thủ
  - Trà Đạo

### Fuben (Phó bản)

  - Càn Quét
    - Thủ Công
    - Toàn Bộ Phụ Bản
    - Càn Quét 5 Lần
    - Vàng
      - Q1 Tô Châu
      - Q2 Tô Châu
      - Q3 Tô Châu
      - Sát Tinh
      - Q1 Lâu Lan
      - Q2 Lâu Lan
      - Q3 Lâu Lan
    - Phiêu Miễu Phong
    - Phúc Địa
    - Phúc Địa Khó
    - Vương Lăng
    - Tam Thần
    - Tứ Tuyệt Trang
    - Thiếu Thất Sơn
    - Yến Tử Ô
    - Trừ Phỉ Phá Tam Quan
    - Q1 Tô Châu
    - Q2 Tô Châu
    - Q3 Tô Châu
    - Sát Tinh
    - Q1 Lâu Lan
    - Q2 Lâu Lan
    - Q3 Lâu Lan
    - Yến Tử Ô
    - Sơ Chiến Phiêu Miễu Phong
    - Khiêu Chiến Phiêu Miễu Phong
    - Thủy Nguyệt Sơn Trang
  - Binh Thánh Kỳ Trận
  - Phiêu Miễu Phong
  - Yến Tử Ô
  - Tứ Tuyệt Trang
  - Thiếu Thất Sơn
  - Phúc Địa
  - Phúc Địa Khó
  - Vương Lăng
  - Tam Thần
  - Trừ Phỉ Phá Tam Quan
  - Quan Sơn Hải
  - Sát Tinh
  - Q1 Tô Châu
  - Q2 Tô Châu
  - Q3 Tô Châu
    - Nhanh
    - Chậm
  - Q1 Lâu Lan
  - Q2 Lâu Lan
  - Q3 Lâu Lan
    - Nhanh
    - Chậm
  - Thủy Lao
  - Nhận Trả Q3 Tô Châu
  - Thanh Khưu
  - Thủy Nguyệt Sơn Trang

### All (Thao tác cho tất cả game)

  - Select [Ctrl + A]
  - Hide [Ctrl + Page Down]
  - Refresh [Alt + W]
  - Select Server
  - Quit OFFLINE
  - Quit All
  - Đầu Thai [Alt + P]
  - Lên Ngựa [Ctrl + U]
  - Xuống Ngựa [Ctrl + D]
  - Điểm Danh [Ctrp + P]
  - Sắp Xếp Tay Nải [Alt + Z]

### i (Mở game, nhặt đồ, đánh theo key)

  - Mở Game [Ctrl + O]
    - 1 Game
    - 2 Game
    - 3 Game
    - 4 Game
    - 5 Game
    - 6 Game
    - 12 Game
    - 24 Game
    - 48 Game
    - 96 Game
    - Chọn Đường Dẫn
  - Auto Pk [Alt + Y]
  - Nhặt Đồ Gần
  - Nhặt Đồ
  - Lọc Đồ
  - Dùng Càn Khôn Hồ
  - Dùng Mã Yên
  - Lùa Quái
  - Theo Sau Key
  - Buộc Theo Sau Key [Ctrl + Shift + F]
  - Đánh Theo Key [Ctrl + Q]
  - Chỉ Đánh Người

### Go (Đi tới địa điểm)

Không có mục cố định. Khi mở menu, iAuto đọc file `iAuto.Go.json` và dựng danh sách điểm đến do người dùng tự khai báo (`GUI.cs:5348-5366, 5507, 6575`).

## 3. Tab chính (7 tab)

### 3.1 Tab Game
- Ô tìm kiếm + ô tích ẩn/hiện panel.
- **Bảng danh sách nhân vật** (LvGame), các cột: Name, Lvl, Phái, Status, HP, MP, Pet, Online, Exp, Exp/H, Vị trí, Đội Ngũ, HĐ, Vàng, RunTime.
- Chuột phải vào bảng: xem mục 5.
- Bên dưới là 3 tab con Key / Life / Craft (mục 4).

### 3.2 Tab Login
- Danh sách tài khoản (cột Idx/Index, Name, Lvl, Phái, HĐ, Gold, Path, Role index, Info…), nhóm tài khoản #1 #2 #3, nút `+` thêm tài khoản, `x` xoá tab.
- Ô tích: **Relog**, **Wait**, **Wait 0h**, **Stop**.
- Chuột phải: Login [Enter], Copy/Cut/Paste/Delete, Copy User + Pass, Lên Trên Cùng [Ctrl+Up], Clean Name/Status/Team, Select Server (Server 1…), Refresh [Ctrl+W], Quit [ESC], Run Launcher, Game Tail, Clone Zing (75 Chip / 1), Change, Default/Origin.
- Chọn môn võ khi tạo nhân vật (Như Lai Thần Chưởng, Nhất Dương Chỉ, Phục Hổ Quyền, Phi Long Tại Thiên, Long Đằng Thịnh Thế…), chọn tab con BTĐ / CQ / Bút / Mầm / Huyền Tố.
- Tab `+` (LoginUser): thêm người dùng đăng nhập online.

### 3.3 Tab Pay (bản quyền, không cần cho mình)
Mã QR, HWID, tài khoản iAuto, nạp +20 ngày / +365 ngày bằng Chip, số dư Chip, số ngày VNG/PRI/ORI, Đổi mật khẩu, GiftCode, Gửi Chip, x2 Chip, Join Zalo Group, Sign Out.

### 3.4 Tab inbox
Hộp thư (Time, From, To, Message), khung nội dung, ô trả lời + nút Talk, ô tích AutoShow.

### 3.5 Tab Setting (form `Setting`)
- **Chung**: Cho Tổ Đội Theo Sau, Hủy Q Bang Nguyên Liệu, Hủy Q Binh Môn Phái, Fake Mac, Skill Tăng Tốc Chạy Thương Nhân, Không Dùng Ngựa, Đứng im Khi Miễn Dịch, Luôn Hiện Đội Trưởng, Dùng Xa Phu Dịch Chuyển, Tạo Tên Đẹp, Chỉ Theo Sau Cùng Map, Không Chuyển Map Mã Tặc, Đứng im Sau Khi Phù Lên.
- **Báo Động**: Mất Kết Nối, Khi Sắp Hết Máu, Khi Bị Pk, Khi Tử Vong.
- **Ngamy**: Không Dùng Xung Hư, Hồi Sinh Đồng Đội, Buff Pet, Buff Cùng Máy, Buff Tất Cả.
- **Pet**: Cộng Điểm Pet, Dùng Skill Pet, Tự Xuất Pet.
- **Thoát Game Khi**: Done Khi Online (số), Đầy Tay Nải, Tử Vong, Xong Nhiệm Vụ, Xong Thương Nhân, Cấp Đạt (số), Đứng im (số), Logon (số), Offline (số), Online (số).
- **Phụ Bản**: Tầng Quan Sơn Hải (số), Cờ/Tầm Bảo Nhanh, Bỏ Boss 2 Q2 Tô Châu, Phụ Bản Đủ Người, Ác Tặc Thái Hồ, Key Cưỡi Ngựa Ác Tặc, Né Bình Thiếu Thất Sơn, Bỏ Boss Cuối Thiếu Thất Sơn, Không Tự Nhặt Phó Bản, Luôn Buff Trong Phụ Bản, Hỗ Trợ Phụ Bản, Tự Kéo Phụ Bản.
- **Tự Động**: Ẩn Danh Hiệu, Tự Động Pk, Xuống Ngựa Khi Rảnh, Trùng Sinh, Vượt Captcha, Tự Động Tổ Đội, Hồi Sinh, Cộng Điểm Thể Lực, Vào Đội Cuối, Tạo Nhân Vật, Đầu Thai, Chấp Nhận Bạn Bè Mời Đội, Chấp Nhận Mời Đội, Điểm Danh.
- **Lẻ**: Sửa Trang Bị Độ Bền (số), Tự Bấm Bảng Duyệt/Ok, Không Theo Về Lạc Dương, Đi Bán Rác Khi Đầy Tay Nải, Trị Liệu Khi Hết Máu, Trị Liệu Khi Hết Khí, Trị Liệu Trước Khi Phụ Bản, Trị Liệu Sau Khi Tử Vong, Địa Phủ (chọn), Vào Phái (chọn), Tầm Xa (số), Tự Thu Pet Cấp >= (số), Tự Thăng Cấp <= (số).
- **Hồi Phục** (thanh trượt %): % Ăn Máu, % Ngai Ngược, % Buff MP, % Buff Tuyệt Tình, % Buff Quỷ Cốc, % Buff Ngamy.
- **Vật Phẩm**: Tự Sắp Xếp Tay Nải, Tự Mua Tư Bổ Đan, Tự Mua Đồ Sau Khi Chết, Tự Bán Rác Khi Phụ Bản, Tự Trang Bị Đồ Cấp <= (số), Hộp Thần Binh, Hợp Điển Tịch, Quà Vũ Ước, Hoa Đại.
- **Hiệu Suất**: Tắt Máy Khi Thoát Hết Game, Ẩn Khung Chat, Tự Khởi Động, Tối Ưu CPU, Tối Ưu Ram, Báo inbox, Tắt Âm Game, Tắt Âm Auto, Hiện/Mở/Ẩn Game Tối Đa (số), Mở Game Tốc Độ (số), Tự Ẩn Game, Không Chiếm Màn Hình, Không Dùng CPU[0], Không Dùng Phím Tắt, **Delay Auto** (thanh trượt, mặc định 250 ms).

### 3.6 Tab Config (form `Univer`) — danh sách theo tên
Cây danh mục bên trái, mỗi mục là một danh sách tên vật phẩm/người do người dùng nhập: **Hủy, Bán, Dùng, Mua, Cất, Cất Thiên Cơ, Gom, Gom KNB, Lấy, Lấy Thiên Cơ, Chỉ Nhặt, Treo Shop, Bạn Bè, Bỏ Qua, Tuyên Chiến, Chỉ Đánh, Ưu Tiên, Lịch, Tổ Đội, Di Chuyển, Point, Skill, Chia** (23 mục). Có ô tìm, chọn nhân vật áp dụng, Locked, khung giờ From–To (00:00–23:59), nút Save.

### 3.7 Tab Chat
Khung chat giữa người dùng iAuto (tiêu đề, trạng thái Offline/số người online, ô nhập, nút Gửi).

## 4. Tab dưới trong tab Game (3 tab)

### 4.1 Key
- Danh sách skill của nhân vật (tích chọn skill dùng, ô tìm).
- **Danh sách chức năng bật/tắt** (lvFunction, 28 mục): Quay Lại Bãi, Attack, Lure, Chỉ Đánh, Tuyên Chiến, Only Pet, Pet, HP, MP, Chỉ Nhặt, Gia Công, Thăng Cấp, Quay Vòng, Tụ Linh Ngọc, Càn Khôn Hồ, Nhặt Đồ, Dùng x2, Dùng x4, x2/x3 Võ Ý, Keep Online, Hái Hoa, Mua Ngọc, Không Bật Lịch, Khai Khoáng, Hái Dược, Thu Thập, Báo inbox, Khai Thác.
- Mật khẩu cấp 2 (ẩn/hiện), chọn Đội trưởng (Leader), chọn Môn phái (None, Thiếu Lâm, Minh Giáo, Cái Bang, Võ Đang, Nga My, Tinh Túc, Thiên Long, Thiên Sơn, Tiêu Dao, Mộ Dung, Đường Môn, Quỷ Cốc, Đào Hoa, Tuyệt Tình).

### 4.2 Life
- Auto Phù (chọn phù 1–15).
- 90% Buff Ngamy (thanh trượt).
- Cộng điểm: chọn Thể Lực / Thân Pháp / Nội Lực / Cường Lực / Trí Lực + số điểm + nút “+ Điểm”.
- Bán Kính (số), Pet (chọn).
- Vào bang theo ID (ô ID + nút Vào).
- Trồng trọt: ô tích Trồng + chọn cây (Lúa Mì, Gạo, Ngô, Đậu Phụng… loại Sớm/Muộn, ~48 lựa chọn).
- Rao vặt: ô tích Talk + nội dung + nút #.
- Thương nhân: hiển thị thành mình / thành bạn, nút <- (quay về) và -> (đi tới).
- Trang bị: chọn đồ + Đục / Khảm; Bảo thạch: chọn đá + Trác / Hợp.

### 4.3 Craft
- Chế đồ: ô tích Chế + chọn Nội / Mix / Ngoại (2 ô: loại đá tạo đồ và loại chế).
- Hủy Trang Bị: khi Số Dòng < N và Số Sao < M.

(Ngoài ra trong code có tab ẩn **Trader** với dòng “Tính Năng Chạy Thương Nhân Đang Được Hoàn Thiện”, không gắn lên giao diện.)

## 5. Menu chuột phải trên danh sách game

  - Hide
  - Show
  - Center
  - Maximize
  - Split View
    - 2x2
    - 3x2
    - 4x3
    - 6x4
    - 8x6
    - 9x8
  - Refresh [Ctrl + W]
  - Reload
  - Di Chuyển
    - Định Vị
      - Thổ Linh Châu -> Ctrl + [
      - Toàn Bộ Thổ Linh Châu -> Ctrl + ]
      - Toàn Bộ Định Vị Phù
    - Dùng
      - Thổ Linh Châu
      - Định Vị Phù
      - Môn Phái Triệu Tập Lệnh
    - Lục Phù
      - Thêm Phù
      - 1
      - 2
      - 3
      - 4
      - 5
      - 6
      - 7
      - 8
      - 9
      - 10
      - 11
      - 12
    - + Thêm Tọa Độ +
    - Triệu Tập
    - Triệu Tập [Alt + F1]
    - Triệu Tập Nhóm [Alt + F2]
    - Buộc Triệu Tập [Alt + F3]
    - Di Chuyển Vòng Tròn [Alt + G]
    - Lưu Vị Trí Luyện
    - Lên Vị Trí Luyện
  - Tổ Đội
    - Mời Đội [Ctrl+ F1 | Ctrl + End]
    - Set Nhóm
    - Tự Tạo Nhóm
    - Quản Lý Nhóm
    - Tạo Nhóm
    - Vào Nhóm
    - Giải Tán
    - Vào Đội Trống
  - Thao Tác
    - Shop KNB
      - Mua x2
        - 1 Viên
        - 2 Viên
        - 4 Viên
        - 10 Viên
      - Mua Tư Bổ Đan
      - Mua Thổ Linh Châu
      - Mua Kim Đan Hồ Lô
      - Mua Ngọc Dịch Tịnh Bình
      - Mua Mã Yên
      - Mua Cường Hóa Lộ
      - Mua Bảo Thạch Tương Khảm Phù
      - Mua Càn Khôn Hồ
    - Shop Thông Bảo
      - Mua x2
        - 1 Viên
        - 2 Viên
        - 4 Viên
        - 10 Viên
      - Mua Tư Bổ Đan
      - Mua Kim Đan Hồ Lô
      - Mua Ngọc Dịch Tịnh BÌnh
      - Mua Mã Yên
      - Mua Cường Hóa Lộ
      - Mua Bảo Thạch Tương Khảm Phù
    - Copy ID
    - Ẩn Độn
    - Quay về đại lý
    - Lên Ngựa
    - Xuống Ngựa
    - Xuất Pet
    - Thu Pet
    - Hảo Hữu Nhau
    - Tuyệt Giao
    - Hủy Ngân Phiếu
    - Chấp Nhận Theo Sau
  - Select Server
  - Quit [ESC | Delete]
  - Quit + Relog
  - Set Done
  - Gift Code
  - Debug


## 6. Menu khay hệ thống (icon dưới góc phải)

  - Update
  - OnTop
  - Language
    - English
    - Tiếng Việt
  - Game Patcher
  - Recalculate Speed
  - [Pause]
  - Exit
