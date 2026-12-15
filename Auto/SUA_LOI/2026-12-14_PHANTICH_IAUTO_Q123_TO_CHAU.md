# PHÂN TÍCH: iAuto nhận / trả Q1, Q2, Q3 Tô Châu (tham khảo cho mod_q12_to_chau.lua)

- Ngày: 2026-12-14. Người hỏi: Sandy. Phân tích: Claude (chỉ đọc, không code).
- Nguồn: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto` (Class106.cs, GUI.cs, GUI.Designer.cs, Class584.cs, Class512.cs, Class520.cs, Class513.cs).
- Lưu ý: Q1/Q2/Q3 Tô Châu là **chuỗi phó bản tổ đội** (menu Fuben), không phải Q bang. Không liên quan trực tiếp tới lỗi mua đồ QB-13.

## 1. Menu và chế độ

| Menu iAuto | Enum | Hàm chạy |
|---|---|---|
| Fuben → Q1 Tô Châu | `DatDoiQ1ToChau` | `method_186` |
| Fuben → Q2 Tô Châu | `DatDoiQ2ToChau` | `method_186` (chung với Q1) |
| Fuben → Q3 Tô Châu → Nhanh / Chậm | `DatDoiQ3ToChau` / `DatDoiQ3ToChauCham` | `method_45` |
| Càn Quét → Q1/Q2/Q3 Tô Châu | `CqDietGon` / `CqTruHai` / `CqDietPhiTac` | quét bằng lệnh, không vào phó bản |
| Setting: "Bỏ Boss 2 Q2 Tô Châu" | `checkBoBoss2` | |

(GUI.cs:289-296, 558-563; Class106.cs:9782-9788.) Lệnh chat/điều khiển "q1tochau", "q2tochau" cũng bật chế độ (Class106.cs:23528-23532).

## 2. NPC và toạ độ (Class584.cs, Class106.cs)

| Q | NPC | Toạ độ bản đồ nhỏ | Toạ độ bản đồ lớn (`Boolean_44`) | Script dòng |
|---|---|---|---|---|
| Q1 | Tiền Hồng Vũ / Tiền Hoành Vũ (Tô Châu, scene 1) | 63,163 | 131,261 (nhận thêm "134,260") | **50100** (hoặc 891074, 50300) |
| Q2 | Hoa Kiếm Ảnh / Hoa Kiếm Vũ | 251,109 | 351,204 / 354,203 (lọc "354,204") | **50101** |
| Q3 | Tiền Hồng Vũ (cùng NPC Q1) | 63,163 | 131,261 | **50102** |

Phó bản (scene TLBB): Q1 = 79, Q2 = 81, Q3 = 80. Q2 có boss "honghungvuong", Q3 có boss "Sơn Trại Đại Vương".
NPC chọn theo **tên không dấu** (`tienhoanhvu`/`tienhongvu`, `hoakiemanh`/`hoakiemvu`) **hoặc toạ độ đứng**: tên NPC khác một chút giữa các bản vẫn bấm đúng.

## 3. Vòng làm (method_186 cho Q1/Q2, method_45 cho Q3)
1. **Ngoài phó bản:** đi tới NPC (`method_108("63,163,1", 3 ô)`). Tới nơi thì bật cờ `Boolean_33 = true` cho **cả tổ đội**, rồi hàm nói chuyện `method_216` làm phần nhận/trả.
2. **Trong phó bản:** đánh. Q2 đi theo boss Hồng Hưng Vương. Q3 có 2 kiểu: Nhanh (đứng 56,57 đánh) và Chậm (chờ đủ đội, chờ boss).
3. **Ra:** khi cờ xong và đã ở trong phó bản hơn 30 s (`Stopwatch_22 > 30`), gọi `method_110(Tiền Hồng Vũ / Hoa Kiếm Ảnh)` để đi ra NPC. Ra tới NPC thì quay lại bước 1. Không đọc sổ Q: lặp theo vị trí.

## 4. Nhận / trả tại NPC (`method_216`, Class106.cs:20186-20424): cùng một chuỗi gọi 3 lần
Điều kiện: đang ở Tô Châu, cách NPC dưới 8 ô, và mọi người trong đội cùng map, cách dưới 8 ô (nếu không thì bỏ, chờ).

**Q1** (không bật Q3):
1. Nói NPC → bấm `QuestFrameOptionClicked(-1, 50100, 2)` (hoặc 891074 / 50300 opt 2) và dòng "thangtienbiencuong" → bấm opt 1 → `QuestFrameMissionContinue(1)` → `QuestFrameMissionComplete(0)` = **TRẢ Q cũ**.
2. Nói lại → bấm 50100 opt 2 / opt 1 → `QuestFrameAcceptClicked()` = **NHẬN Q mới**.
3. Nói lại → bấm 50100 opt 2 / opt 1 → bấm dòng **loại 10** (`method_4(10)`) = **VÀO phó bản**.

**Q3:** như Q1 nhưng dòng là `50102 opt 1`.
**Q2:** như trên với NPC Hoa Kiếm (lọc 354,204) và dòng `50101 opt 2` rồi `opt 1`. Bước 2 dùng `QuestFrameAcceptClicked`, bước 3 bấm loại 10.

Chờ giữa các bước: 350 ms (Q2) hoặc 1000 ms (Q1/Q3). Bấm **mù**: không kiểm tra Q đã xong chưa. Q chưa xong thì Continue/Complete không có tác dụng.

**Bản server `Int32_5 == 2`** (`method_636`, Class106.cs:39624): chỉ cho Tiền Hồng Vũ. Nói → `50102 opt 1` → Continue(1) → Complete(0) → nói → `50102 opt 1` → Accept → nói → bấm mọi dòng (`method_0`). Có thể đây là "bản private" Sandy nói: trả rồi nhận ngay bằng một script. Kiểu này còn có lệnh XSCRIPT `OnAcceptMission` / `OnRedeemUI` script 311010 (Class106.cs:20097).

## 5. So với mod_q12_to_chau.lua hiện tại (demo 06/12)
| Mục | iAuto | Mình |
|---|---|---|
| NPC Q1 | Tiền Hồng/Hoành Vũ 63,163 | Tiền Hoành Vũ 62,162 ✓ |
| NPC Q2 | Hoa Kiếm Ảnh **hoặc** Hoa Kiếm Vũ, 251,109 | Hoa Kiếm Vũ 251,108 (chưa xác nhận) |
| Q3 | có (50102, cùng NPC Q1) | **chưa có** |
| Trả Q | Continue(1) + Complete(0) trước khi nhận | **không có bước trả**, chỉ bấm dòng theo chữ "phó bản/liên hoàn/nhận" |
| Chọn dòng | theo script id 50100/50101/50102 + opt | theo chữ |
| Vào phó bản | dòng loại 10 | chữ "tiến vào/vào" |
| Tổ đội | chờ mọi người cùng map, cách < 8 ô | không |

## 6. Đề xuất (chờ Sandy duyệt, agy code)
1. Ghi log các dòng (kind/script/opt) ở Tiền Hoành Vũ và Hoa Kiếm Vũ trong KL để biết KL có dùng đúng 50100/50101/50102 không. Kiểu log giống "NPC Options" hiện có.
2. Sửa vòng NPC theo đúng chuỗi iAuto: **trả** (Continue 1 → Complete 0) → **nhận** (Accept) → **vào** (loại 10). Chọn dòng theo script id, chữ chỉ dùng dự phòng. Thêm Q3 (50102) và lựa chọn Q3 Nhanh/Chậm.
3. Tìm NPC theo tên không dấu hoặc toạ độ (± 3 ô), để Q2 bấm được cả Hoa Kiếm Ảnh lẫn Hoa Kiếm Vũ.
4. Gọi hàm game trong tiến trình (QuestFrameOptionClicked / Continue / Complete / Accept qua Lua của Core), đúng quy tắc tiêm DLL.

## 7. Câu hỏi cho Sandy
- "Bản private" là bản server nào? Có phải bản mà Tiền Hồng Vũ trả và nhận Q bằng dòng 50102, như `method_636`, hay bản dùng bản đồ lớn (131,261)?
- Kiếm Long có Q3 Tô Châu không, và NPC Q2 là Hoa Kiếm Vũ hay Hoa Kiếm Ảnh?
