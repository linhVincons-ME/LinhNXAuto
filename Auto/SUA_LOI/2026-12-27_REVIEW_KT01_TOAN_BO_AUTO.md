# KT-01: Review và kết quả kiểm thử toàn bộ Auto

- Ngày: 27/12/2026. Mã được kiểm: nhánh `gop/fix27-key01-pb01` (e665498), số dòng theo bản này.
- Cách test và chuẩn so: [SPEC KT-01](2026-12-27_SPEC_KT01_KIEM_THU_TOAN_BO.md).

> **Cập nhật 28/12/2026:** R8, A2, A4, A5 đã sửa theo [SPEC ITEM-01](2026-12-28_SPEC_ITEM01_CHAN_MAT_DO.md), test đạt 654 phép thử, chưa thử trong game. Nội dung dưới đây là kết quả ngày 27/12.

## 1. Kết luận
- **Bộ test đạt:** 31 bộ, 567 phép thử đạt, 0 hỏng. Có 12 testcase ghi lại lỗi thật của Auto, đang chờ sửa.
- **Đã bỏ mã thừa** ở 15 file (bớt 449 dòng, thêm 21 dòng đổi tên biến). Test trước và sau khi dọn cho kết quả như nhau.
- **14 lỗi mới** qua review: 4 mức cao, 5 mức vừa, 5 mức thấp. Chưa sửa vì đợt này chỉ dọn mã, không đổi hành vi.
- **Độ phủ Lua mới 29%** số dòng. "Đạt" ở đây không có nghĩa là mọi nhánh mã đều đã được thử.

**Chưa làm:** chưa test trên game thật. Mọi kết quả là giả lập, phân tích tĩnh và dò mẫu trên file game.

## 2. Lỗi tìm thấy (chưa sửa)
Cột "Bằng chứng": *test* = có testcase tái hiện; *đọc* = chỉ thấy khi đọc mã, chưa tái hiện.

| Mã | Mức | Chỗ | Lỗi | Hậu quả | Bằng chứng | Đề xuất |
|---|---|---|---|---|---|---|
| R1 | Cao | `KL3DMemory.ExecuteLuaFile` (315), `MainForm.EnsureAutoLuaLoaded` (2556) | File Lua nhỏ hơn 32 KB gửi thẳng, không bắt lỗi biên dịch hay lỗi chạy; bước kiểm cuối chỉ xem 5 bảng | Một module hỏng thì Auto vẫn ghi "Đã nạp", tính năng im lặng không chạy | đọc | Gửi mọi file qua đường `loadstring` + `pcall`, kiểm đủ các module |
| R2 | Cao | `KL3DMemory` (290) | Không xem kết quả chờ 3 giây, vẫn giải phóng vùng nhớ chứa đường dẫn DLL | Game đang nghẽn lúc tiêm có thể đọc vùng nhớ đã mất và văng | đọc | Chỉ giải phóng khi luồng đã xong |
| R3 | Cao | `dllmain.cpp` (2273) | 4 địa chỉ thời trang ghi cứng; bản game 02:58 ngày 27/12 đã đổi chỗ | Xem trước thời trang tự tắt. Trái quy tắc "không ghi cứng địa chỉ" | test (CORE) | Dò bằng mẫu byte như các tính năng khác |
| R12 | Cao | `MainForm.Unescape` (3458) | Đổi `\n` trước khi đổi `\\` | Đường dẫn có `\n`, ví dụ `D:\nhanvat`, bị hỏng khi mở lại Auto | test (GUI) | Đọc từng ký tự một lượt |
| R13 | Vừa | `MainForm.SaveSettings` (3414) | Xoá file cũ rồi mới đổi tên file mới; `.bak` chỉ tạo một lần; đọc ini lỗi thì lần lưu sau ghi đè bằng hồ sơ rỗng | Mất điện đúng lúc hoặc file bị khoá có thể mất cấu hình | đọc | Dùng `File.Replace`; đọc lỗi thì không cho lưu đè |
| R7 | Vừa | `KL3DUI.FightStep` (2737) | Chế độ "Tên": hết quái thì tắt tự đánh, thấy quái lại thì không bật | Đứng cạnh quái mà không đánh | test | Bật lại khi có mục tiêu |
| R7b | Vừa | như trên | Chế độ "Gom" bỏ qua danh sách tên | Đánh nhầm quái | test | Lọc tên trước khi gom |
| R8 | Vừa | `KL3DUI.ApplyLootFilter` (2231) | Món chưa đọc được tên bị coi là không có trong danh sách | **Có thể vứt nhầm đồ** | test | Chưa có tên thì chờ, không vứt |
| R11 | Vừa | `gauto_specs_data.lua` | Thiếu 3 bảng HPItem, MPItem, Map của GAuto dù công cụ xuất đã có | Chọn thuốc phải dò theo chữ | test (DL) | Chạy lại công cụ xuất |
| R4 | Thấp | Core, `WndProc` | Lệnh Lua lỗi vẫn báo đã chạy | Khó tìm nguyên nhân | đọc | Trả mã lỗi |
| R5 | Thấp | `KL3DMemory` | Hết thời gian chờ thì xoá vùng nhớ bí mật khi lệnh còn đang đợi | Lần đăng nhập đó hỏng, phải thử lại | đọc | Để lần sau xoá |
| R6 | Thấp | `KL3DMemory` (274) | Đường dẫn DLL dùng bảng mã của Windows | Thư mục có dấu tiếng Việt có thể không tiêm được | đọc | Dùng `LoadLibraryW` |
| R9 | Thấp | `EmbeddedRuntime` (67) | Chỉ so độ dài file khi bung bản mới | Bản mới cùng độ dài sẽ không được ghi đè | đọc | So mã băm |
| R10 | Thấp | `MainForm`, hẹn giờ thoát | Tạm dừng hoặc chết thì không chạy nốt bước thoát | Không tự thoát đúng hẹn | đọc | Tách khỏi nhịp Auto |

Lỗi đã có trong hai bản phân tích trước, nay **tái hiện được bằng test**:

| Mã | Lỗi |
|---|---|
| A2 | Món phẩm chất 0 không phải trang bị vẫn bị huỷ |
| A4 | Đang mở cửa hàng vẫn tự dùng thuốc, dễ thành bán nhầm |
| A5 | Nguyên liệu tên có chữ "huyết" (ví dụ Huyết Ngọc) bị ăn như thuốc |
| N3 | Tự sửa đồ không chạy vì gọi `IsNpcShopOpen` sai chỗ |
| N6 | Đội trưởng không duyệt đơn vì gọi `IsLeader` sai chỗ |
| N11 | Máu 80% không trị liệu khi về thành |

N1, N2, N4, N5, N7 đọc mã thấy vẫn còn, chưa có testcase.

## 3. Kết quả trước và sau khi dọn mã
| Bộ | Trước khi dọn | Sau khi dọn |
|---|---|---|
| Core trên `KL3DClient.exe` thật | 17 đạt, 1 đã biết (R3) | như trước |
| C# Gui, Bridge | 57 đạt, 1 đã biết (R12) | như trước |
| Lua đơn vị `kl3d_ui_helpers` | 87 đạt, 9 đã biết | 88 đạt (thêm 1 testcase), 9 đã biết |
| Đánh theo Key | 72 đạt | 72 đạt |
| Phó bản (9 bộ) | 151 đạt | 151 đạt |
| Q3 Tô Châu (2 cách rời) | 50 đạt | 50 đạt |
| Khởi chạy 20 module × 3 điều kiện | 60 đạt | 60 đạt |
| Vết hành vi 815 dòng | bản gốc | giống từng chữ |
| Lệnh cấu hình Gui gửi vào game (bật hết, tắt hết) | bản gốc | giống từng byte |
| Hợp đồng Gui, Lua, Core | 6 đạt | 6 đạt |
| Dữ liệu so với GAuto | 8 đạt, 1 đã biết (R11) | như trước |
| Mã thừa Lua, Core | 52 chỗ | 0 (7 tên giữ lại có lý do trong `tests/static/giu_lai.txt`) |
| Biến C# không dùng | 4 cảnh báo | 0 |
| Kiểm thử đột biến | 15/16 bắt được | 16/16 (nhờ testcase mới LUA-HP-09) |

## 4. Mã thừa đã bỏ (CLEAN-02)
agy sửa theo [SPEC CLEAN-02](2026-12-27_SPEC_CLEAN02_BO_CODE_THUA.md), Claude duyệt toàn bộ diff: chỉ có dòng xoá và dòng đổi tên biến nêu trong đặc tả. Có thêm một hàm `TNItemId` bị xoá theo vì chỉ hàm thừa `ReadConfigFromUi` gọi nó. Bảng mã và kiểu xuống dòng giữ nguyên.

Giữ lại theo quyết định cũ của Sandy (CLEAN-01): `MissionAccept`, `MissionContinue`, `MissionSubmit`. Giữ để chẩn đoán: `KD_VER`, `QB_VER`, `TN_VER`, `KL3D_PreviewOutfitSig`.

## 5. Độ phủ
Tỷ lệ dòng lệnh Lua đã chạy qua khi test (số gần đúng):

| File | Phủ | Dòng |
|---|---|---|
| kl3d_ui_helpers.lua | 43.2% | 1487/3442 |
| gauto_adapter.lua | 22.8% | 445/1950 |
| kl_quest.lua | 71.4% | 477/668 |
| mod_thuong_nhan.lua | 11.4% | 197/1721 |
| mod_ky_nang_song.lua | 21.3% | 299/1404 |
| mod_ac_tac_ac_ba.lua | 89.5% | 561/627 |
| mod_q_bang.lua | 11.7% | 509/4344 |
| mod_trung_ac.lua | 34.8% | 31/89 |
| mod_su_mon.lua | 16.0% | 396/2468 |
| mod_ky_cuoc.lua | 76.1% | 159/209 |
| mod_tuc_cau.lua | 50.9% | 85/167 |
| mod_linh_thu.lua | 59.5% | 25/42 |
| mod_cau_phuc.lua | 79.7% | 63/79 |
| mod_q12_to_chau.lua | 59.1% | 930/1573 |
| mod_tang_bao_do.lua | 10.7% | 158/1483 |
| mod_chinh_tuyen.lua | 91.3% | 63/69 |
| mod_che_duoc.lua | 34.6% | 103/298 |
| kl3d_auto_main.lua | 48.7% | 206/423 |
| **Tổng** | **29,4%** | |

C# và C++ chưa đo độ phủ.

## 6. Rủi ro còn lại
1. Chưa chạy trên game thật.
2. API game trong test là bản giả lập theo log và tài liệu; nếu game trả khác thì test không thấy.
3. Module phủ thấp cần thêm test trước khi sửa lớn: Thương nhân, Tàng Bảo Đồ, Q Bang, Sư Môn.
4. Kiểm thử đột biến mới áp dụng cho `kl3d_ui_helpers.lua`.

## 7. Thứ tự sửa đề xuất
1. Nguy cơ mất đồ: R8, A2, A4, A5 (đã sửa 28/12, ITEM-01).
2. Văng game và lỗi im lặng: R2, R1.
3. Cấu hình: R12, R13.
4. Thời trang sau cập nhật game: R3.
5. Đánh quái: R7, R7b; tổ đội và sửa đồ: N6, N3, N11.
