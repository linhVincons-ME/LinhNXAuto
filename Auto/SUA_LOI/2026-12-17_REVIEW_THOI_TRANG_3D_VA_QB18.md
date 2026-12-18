# REVIEW 17/12: phần Auto sửa hôm nay (không qua Claude) — Thời trang 3D + QB-18 (45z)

Mục changelog: **46b**. Người review: Claude (Sandy yêu cầu 17/12 23:29: "check ... sửa lỗi (nếu có)").

## 1. Phạm vi thay đổi trong ngày 17/12

| Phần | File | Trạng thái git |
|---|---|---|
| Tab **Thời trang** (mặc thử 3D Nam/Nữ, chụp 1 bộ / chụp hàng loạt) | `src/KL3DAuto.Gui/MainForm.cs` (`BuildTabThoiTrang`), `src/KL3DAuto.Core/dllmain.cpp` (`KL3D_PreviewOutfit`), `lua/kl3d_ui_helpers.lua` (`KL3DUI.PreviewOutfit`, `ClosePreviewOutfit`), `bin/fashion_list.txt` (366 dòng `id|tên|vis|icon`) | chưa commit |
| Dữ liệu tham khảo | `CongThuc_NauNuong_KL3D.xlsx`, `ThoiTrang_KL3D.xlsx`, `cooking_icons/`, `fashion_icons/` | chưa commit (không phải code) |
| **45z [QB-18]** hộ tống 600009 Mục trường: tuần tra tìm NPC đích, dọn quái quanh NPC đích, lọc pet | `lua/modules/mod_q_bang.lua` (`LeaveInstance`) | đã vào main |

## 2. Lỗi tìm thấy

### 2.1 QB-18 (45z) — đã chạy thử trong game và vẫn DỪNG (log 17/12 23:24–23:30, ZzHàNhizZ, scene 65)
1. **Không bao giờ tìm thấy NPC đích.** Mô tả Q của game viết dính tên: `Hộ tống #RKê Mê Thất đến gần DươngĐình .` nên `P.htDestName = "DươngĐình"`, còn NPC trong game tên `Dương Đình`. So chuỗi con `string.find` không khớp => tuần tra 90 s vô ích (`PB_HT_TIM_DICH`), rồi rơi xuống nhánh tìm NPC rời.
2. **Lọc pet là code chết.** 45z gọi `U().GetPetName`, nhưng hàm này không tồn tại trong `kl3d_ui_helpers.lua` => không lọc gì. Log 23:29:40–23:30:08: Auto chạy tới nói chuyện với pet `Hải Tặc Thử Biến Dị` nhiều lần (`PB_BO_Hải Tặc Thử Biến Dị`, rồi lại `PB_NOI_TU_CHOI`).
3. **Quay về cửa vào chỉ cho 25 s** tính từ lần đầu, bị lần đi nói chuyện với pet ăn mất thời gian => dừng ở (91,69) khi còn cách cửa vào (69,113) ~45 ô (`QB_DUNG_KHONG_RA_DUOC_PHO_BAN scene 65` lúc 23:30:22).

### 2.2 Thời trang 3D
4. **Core gọi 3 hàm game bằng RVA ghi cứng** (`0x0AD940`, `0x072F30`, `0x070270`) mà không kiểm tra gì — trái CLAUDE.md mục 1 (dò bằng RTTI/mẫu byte, kiểm tra trước khi dùng, sai thì tự tắt). Game từng tự cập nhật dời địa chỉ +0x1000 (05/12); khi đó lệnh gọi nhảy vào giữa hàm khác, `__try` không cứu được hỏng bộ nhớ.
5. **Chụp hàng loạt gọi `QueryLua` từ luồng nền** song song với timer chính (Q bang, buff...). `KL3DMemory.SendLuaBytes` không khoá => 2 lệnh ghi đè cùng vùng nhớ chung, lệnh này đọc nhầm kết quả lệnh kia.
6. Luồng chụp hàng loạt không có `try/finally`: lỗi bất ngờ (ghi PNG, chụp màn hình) làm nút kẹt mãi ở "Dừng chụp". Lambda `BeginInvoke` đọc biến `done` đang thay đổi.
7. Khi `QueryLua` trả rỗng (game bận/timeout) log chỉ ghi "Mặc thử 3D lỗi: " trống, không rõ lý do.
8. `KL3DUI.Version` vẫn ghi "45l" trong khi main đã tới 45z/46a.

Không thấy lỗi cú pháp Lua 5.0 (không dùng `#`, `%`, `gmatch`, `...`, `s:method()`); `luac -p` sạch.

## 3. Đã sửa

| # | File | Sửa |
|---|---|---|
| 1 | `mod_q_bang.lua` | Thêm `ModQBang._NoSpace(s)` (chữ thường + bỏ dấu cách). So tên NPC đích bằng `_NoSpace` cả hai phía. |
| 2 | `mod_q_bang.lua` | Lọc pet bằng `KL3DUI.MyPetNames()` có sẵn (an toàn, giới hạn theo `GetPet_Count`). Thêm `P.triedName` để NPC đã thử/bỏ không bị chọn lại theo tên (pet đổi sid). |
| 3 | `mod_q_bang.lua` | Quay về cửa vào 25 s → 60 s. |
| 4 | `dllmain.cpp` | Đặt tên 3 RVA thành hằng. `FitCheck` kiểm tra 1 lần trước khi gọi: RVA nằm trong section thực thi, byte trước là đệm `CC/90/C3` (hoặc cuối `ret n`), byte đầu giống đầu hàm MSVC. Sai => trả `SIG_SAI:<rva>`, tắt hẳn, không gọi. Thêm `KL3D_PreviewOutfitSig()` trả 12 byte đầu mỗi hàm để lần sau ghi **mẫu byte thật** (việc còn lại, xem mục 5). |
| 5 | `KL3DMemory.cs` (Bridge) | `SendLuaBytes` có `lock`: mỗi lúc chỉ 1 lệnh Lua dùng vùng nhớ chung. |
| 6 | `MainForm.cs` | Chụp hàng loạt có `try/catch/finally`, luôn trả nút về "Chụp tất cả", chép `done` ra biến riêng. Log lỗi kèm `LastLuaError` khi kết quả rỗng; log riêng khi Core trả `SIG_SAI`. |
| 7 | `kl3d_ui_helpers.lua` | `KL3DUI.Version = "46b / Thoi trang 3D + sua ho tong 45z (17/12)"`. |

## 4. Kiểm tra
- Lua: `luac -p` (5.1) sạch cho `kl3d_ui_helpers.lua`, `mod_q_bang.lua`; rà tay không có cú pháp ngoài 5.0.1.
- C#/C++: máy review không có MSVC/.NET, **chưa build**. Cần chạy `Build_Auto.bat` (Core + Bridge + GUI đổi).
- Chưa thử trong game.

## 5. Việc còn lại / ghi chú
- Mở game, gõ trong Lua: `return KL3D_PreviewOutfitSig()` (hoặc log từ GUI) → gửi lại 3 chuỗi byte để thay kiểm tra "giống đầu hàm" bằng mẫu byte thật + tự dò khi game đổi bản.
- Chụp hàng loạt dùng `CopyFromScreen`: game đang ẩn/thu nhỏ hoặc bị cửa sổ khác che thì ảnh sai; chụp hàng loạt luôn chạy toàn bộ danh sách, không theo ô tìm.
- Không commit/push khi Sandy chưa đồng ý. Không commit `bin/KL3DAuto.ini`, `bin/KL3DAuto.accounts`, file `~$*.xlsx`.
