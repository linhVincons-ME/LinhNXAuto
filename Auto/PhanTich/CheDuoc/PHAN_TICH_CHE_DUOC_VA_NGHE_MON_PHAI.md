# Phân Tích Chi Tiết Chế Dược & Nghề Chế Theo Môn Phái — Kiếm Long 3D

- **Nguồn dữ liệu**: Giải mã trực tiếp từ `D:\AI\KiemLong3DFULL\_Data_\Config.axp` (`ability.txt`, `itemcompound.txt`, `recipekind.txt`, `CommonItem.txt`).
- **File Excel chi tiết**: `CheDuoc_KiemLong3D.xlsx` (tổng cộng **289 công thức**, 15 sheet: `TongQuan`, `TongHop_TatCa`, `CheDuoc_Chung` + 13 sheet riêng từng môn phái).

## 1. Bảng tổng quan các nghề chế

| STT | ID | Môn phái / Nhóm | Tên kỹ năng | Số CT | Dải cấp | Ghi chú |
|---:|---:|---|---|---:|---|---|
| 1 | `2` | **Chung (Mọi phái)** | Chế Dược | 63 | Cấp 1–12 | Dược phẩm hồi HP/MP, kháng thuộc tính, tăng chỉ số (phụ trợ: Dược Lý) |
| 2 | `11` | **Thiếu Lâm** | Khai Quang | 18 | Cấp 1–10 | Phù/đan hộ thể, tăng ngoại thủ, kháng huyền (phụ trợ: Phật Pháp) |
| 3 | `12` | **Minh Giáo** | Thuật Thánh Hỏa | 19 | Cấp 1–10 | Thánh Hỏa đan/phù tăng ngoại công, hỏa công (phụ trợ: Thái Hỏa Thuật) |
| 4 | `13` | **Cái Bang** | Nấu Tửu | 17 | Cấp 1–10 | Rượu tăng né tránh, độc công, kháng độc (phụ trợ: Liên Hoa Lạc) |
| 5 | `14` | **Thiên Sơn** | Huyền Băng Thuật | 22 | Cấp 1–10 | Băng phách tăng băng công, hội tâm, kháng băng (phụ trợ: Thái Băng Thuật) |
| 6 | `15` | **Thiên Long** | Chế Cổ | 16 | Cấp 1–10 | Cổ dược hỗ trợ chính xác, nội/ngoại công, kháng (phụ trợ: Bách Quyết Kinh Mạch) |
| 7 | `16` | **Tinh Túc** | Chế Độc | 20 | Cấp 1–10 | Độc dược, giải độc, tăng độc công/kháng độc (phụ trợ: Dẫn Trùng Thuật) |
| 8 | `17` | **Nga Mi** | Chế Phù | 17 | Cấp 1–10 | Phù hồi phục, tăng khí/huyết, hỗ trợ trị liệu (phụ trợ: Tâm Linh Thuật) |
| 9 | `18` | **Võ Đương** | Luyện Đan | 15 | Cấp 1–10 | Đan dược tăng nội công, khí, kháng huyền/băng (phụ trợ: Đạo Pháp) |
| 10 | `19` | **Tiêu Diêu** | Kỳ Môn Độn Giáp | 26 | Cấp 1–10 | Trận đồ, cơ quan, phù tăng hỏa/độc công & khống chế (phụ trợ: Lục Nghệ Phong Cốt) |
| 11 | `52` | **Mộ Dung** | Ma Lệ Thuật | 20 | Cấp 1–10 | Binh Phù & Linh Quả đặc thù Mộ Dung (phụ trợ: Bói Toán) |
| 12 | `56` | **Đường Môn** | Cẩm Nang Đường Môn | 3 | Cấp 6–8 | Cẩm nang đặc thù Đường Môn (Thiên Mệnh, Hữu Tâm, Thanh Ninh) |
| 13 | `58` | **Quỷ Cốc** | Phù Lục Phương Tề | 16 | Cấp 1–10 | Phù lục tăng Huyền/Hỏa công, hồi phục & giải trạng thái |
| 14 | `60` | **Đào Hoa Đảo** | Lục Điển Đào Hoa | 17 | Cấp 1–10 | Lục điển tăng Băng/Độc công, giải hàn & hỗ trợ chiến đấu |

## 2. Phân bố công thức theo từng cấp (1–10)

| Môn phái / Kỹ năng | C1 | C2 | C3 | C4 | C5 | C6 | C7 | C8 | C9 | C10 | Tổng |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **Chung (Mọi phái)** (Chế Dược) | 2 | - | 12 | 1 | - | 14 | 1 | - | 20 | 10 | **63** |
| **Thiếu Lâm** (Khai Quang) | 3 | 1 | 1 | 4 | 2 | 3 | 1 | 1 | 1 | 1 | **18** |
| **Minh Giáo** (Thuật Thánh Hỏa) | 3 | 2 | 1 | 5 | 1 | 2 | 1 | 2 | 1 | 1 | **19** |
| **Cái Bang** (Nấu Tửu) | 3 | 1 | 1 | 4 | 2 | 1 | 2 | 1 | 1 | 1 | **17** |
| **Thiên Sơn** (Huyền Băng Thuật) | 3 | 2 | 1 | 4 | 3 | 3 | 2 | 2 | 1 | 1 | **22** |
| **Thiên Long** (Chế Cổ) | 3 | 1 | 1 | 4 | 2 | 1 | 1 | 1 | 1 | 1 | **16** |
| **Tinh Túc** (Chế Độc) | 2 | 2 | 1 | 4 | 2 | 3 | 2 | 2 | 1 | 1 | **20** |
| **Nga Mi** (Chế Phù) | 4 | 1 | 1 | 4 | 1 | 1 | 2 | 1 | 1 | 1 | **17** |
| **Võ Đương** (Luyện Đan) | 3 | 1 | 1 | 3 | 1 | 2 | 1 | 1 | 1 | 1 | **15** |
| **Tiêu Diêu** (Kỳ Môn Độn Giáp) | 6 | 2 | 2 | 5 | 2 | 1 | 4 | 2 | 1 | 1 | **26** |
| **Mộ Dung** (Ma Lệ Thuật) | 4 | - | 2 | 3 | 2 | 1 | 2 | 1 | 3 | 2 | **20** |
| **Đường Môn** (Cẩm Nang Đường Môn) | - | - | - | - | - | 1 | 1 | 1 | - | - | **3** |
| **Quỷ Cốc** (Phù Lục Phương Tề) | 2 | 1 | 2 | 2 | 2 | 2 | 1 | 2 | 1 | 1 | **16** |
| **Đào Hoa Đảo** (Lục Điển Đào Hoa) | 2 | 1 | 2 | 2 | 2 | 2 | 1 | 3 | 1 | 1 | **17** |
