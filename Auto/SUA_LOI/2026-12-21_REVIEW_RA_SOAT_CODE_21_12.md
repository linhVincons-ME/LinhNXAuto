# Review: rà soát toàn bộ code sửa ngày 21/12/2026 (máy công ty DESKTOP-FMINO1B)

Người review: Claude (chỉ phân tích, không sửa code).
Phạm vi: không có commit nào trong ngày 21/12. Sáng 07:39 máy chỉ `git pull` về `c0bd8cb` (SM-10, làm tối 20/12). Toàn bộ việc của hôm nay nằm ở **thay đổi chưa commit** (sửa từ 08:05 đến 14:38):

| File | Nội dung |
|---|---|
| `lua/modules/mod_che_duoc.lua` (mới) | Tự Chế Dược và 13 nghề môn phái |
| `lua/kl3d_ui_helpers.lua` | Gom quái, đánh theo Key, sắp xếp tay nải, trị liệu/sửa đồ ở thành, cất Thương khố, đổi Pet luyện cấp |
| `lua/kl3d_auto_main.lua` | Gọi `ModCheDuoc.Step` |
| `lua/modules/mod_su_mon.lua` (SM-11) | Q Sư Môn cho 7 phái mới, tự cập nhật toạ độ NPC giao Q, log chẩn đoán, nới tol loại 3 |
| `lua/gauto_adapter.lua`, `kl_map_graph.lua`, `kl_quest.lua`, `mod_ac_tac_ac_ba.lua` | Bảng phái mới (MENPAI 10-16, NPC dịch trạm, scene) |
| `src/KL3DAuto.Gui/MainForm.cs`, `AccountContext.cs` | Menu, radio Gom/Key, Triệu tập theo nhóm, Split View, Phóng to, hộp thoại Chế Dược và Cất kho, tự thoát game khi xong ngày, tự chạy lại sau 00:05, đổi thứ tự ưu tiên Core/Lua nhúng |

Kiểm tra cú pháp Lua 5.0.1 (luachk dùng LuaPlus.dll của game): **cả 8 file Lua đều OK**. Không thấy `#`, `%`, `gmatch`, `...`, `\` trong chuỗi ở phần mới.

---

## A. Lỗi nặng: tính năng mới không chạy hoặc gây hại

### A1. Tự Chế Dược không bao giờ chạy
- `MainForm.cs:5266` chỉ gọi `KL3DAuto.Step` khi `cfg.AnyModuleOn`. `AnyModuleOn` (`MainForm.cs:4026`) không có Chế Dược, mà hộp thoại Chế Dược cũng không bật ô nào.
- Khi có module khác đang bật thì Step chạy, nhưng `ModCheDuoc` đứng ở nhánh `elseif` cuối trong `kl3d_auto_main.lua:365`, nên vẫn bị module kia chặn.
- Hậu quả: bấm "Bắt đầu chế" thì Lua báo `CD_BAT_x`, nhưng sau đó không chế lần nào.
- Hướng sửa: thêm cờ CheDuoc vào `AnyModuleOn` (hoặc gọi `ModCheDuoc.Step` riêng khi `ModCheDuoc.Config.Enabled`), và quyết định thứ tự ưu tiên so với các module khác.

### A2. Chế Dược: không chờ thanh chế, đếm sai, có thể spam
- *(Đính chính 21/12 15h)* `KL3D_ActionState` **có** trong Core (`dllmain.cpp:344`, đăng ký dòng 1774); lần đầu em chỉ tìm trong Lua nên kết luận nhầm. Còn đúng: chờ cố định 2,5 giây trong khi `itemcompound.txt` ghi thời gian thao tác **3000 ms**, nên lần gọi sau có thể chen vào khi thanh chế chưa xong nếu trạng thái 8 chưa kịp bật.
- `DoneCount` tăng theo số lần **gọi** chứ không theo số lần chế thành công. "Số lượng = N" vì vậy dừng sớm.
- Khi hết hoạt lực, đang chạy hoặc đang đánh, `Do_Combine` không báo lỗi Lua, nên Auto gọi lại mỗi 2,5 giây mãi. `GetMaxMake` nhiều khả năng chỉ tính nguyên liệu, không tính hoạt lực.
- Tên và chữ ký API (`LifeAbility:Do_Combine(id, 1)`, `GetPrescrList_Item_FromNum`, `GetPrescr_Item_Maximum`) mới chỉ ghi là "kiểm chứng từ Config.axp", chưa thấy log chạy thật.

### A3. Đánh theo Key không bao giờ thấy Key
- `KL3DUI.FightStep` tìm Key bằng `KL3DUI.NpcFind`, tức `KL3D_FindNpc`. Core chỉ duyệt object có vtable **NPC** (`dllmain.cpp:486`, `*(void***)obj != g_vtNpc`). Nhân vật người chơi không phải NPC nên luôn trả rỗng, và chế độ Key sẽ đánh như 1:1.
- `FindGroupLeaderName` lấy **nhân vật đầu tiên khác mình có cùng số nhóm**, chứ không có khái niệm Key thật. Nếu hai acc cùng nhóm cùng bật Key, mỗi acc sẽ lấy acc kia làm Key và đuổi nhau.
- Mặc định "Nhóm số" bị đổi từ 4 thành 1, nên mọi acc chưa chỉnh đều chung nhóm 1.
- Theo quy tắc 1 (ưu tiên DLL): cần một hàm Core tìm **người chơi** theo tên (duyệt vtable PlayerOther), và cần một ô chọn Key rõ ràng.

### A4. "Tự thoát game khi xong ngày" kill game quá sớm, và xung đột với "Tự chạy lại 00:05"
- Trong `StopQuestBox`, chỉ cần **một** module xong ngày (SM hoặc TN) là `Process.Kill()` ngay, dù module khác của nhân vật đó vẫn đang bật (TN chưa xong, Q bang…).
- Game bị kill cứng chứ không thoát qua game.
- Nếu bật cả hai menu thì game đã bị tắt, nên lúc 00:05 không còn nhân vật nào để bật lại. Cờ `AutoResetMidnightSM/TN` cũng chỉ nằm trong RAM, mở lại Auto là mất.
- Hướng sửa: chỉ thoát khi mọi module đang bật của nhân vật đều xong ngày, và cảnh báo hoặc loại trừ nhau giữa hai menu.

### A5. Tự đổi Pet có thể để nhân vật không còn pet
- `AutoSwitchPet` gọi `Go_Relax(cur)` rồi `Go_Fight(next)` ngay, không chờ. Nếu `Go_Fight` thất bại (hồi chiêu triệu hồi, đang đánh), lần sau `ActivePetIndex()` trả -1, hàm trả `NO_ACTIVE` mãi, và nhân vật đi luyện không có pet.
- `Pet:GetLevel(idx)` và `Pet:GetPetINFO(idx,"LEVEL")` chưa kiểm chứng. Nếu cả hai sai thì hàm trả -1 nên không đổi; vậy là an toàn, nhưng tính năng cũng không chạy.

---

## B. Lỗi trung bình

### B1. Trị liệu / sửa đồ ở thành (`HealAndRepairAtCity`)
- Comment và tooltip ghi "khi mở shop có đồ hư thì RepairAll", nhưng code gọi `RepairAll` **mỗi lần** hàm chạy khi có đồ cần sửa, không kiểm shop có mở không và không giãn nhịp (C# gọi mỗi 15 tick).
- Đi tới NPC bằng `AutoRunToTarget` trực tiếp, không qua `GAutoAdapter.MoveTo`, nên không có xử lý kẹt và hệ số scale.
- Toạ độ và tên 3 NPC trị liệu (Trương Trọng Cảnh, Bình Nhất Chỉ, Chu Thiên Sư) chưa có nguồn hay log kiểm chứng.
- C# chỉ gọi khi `acc.ModuleStatus` rỗng. Cần xác nhận `ModuleStatus` được xoá khi tắt module; nếu không, tính năng không bao giờ chạy.

### B2. Triệu tập theo nhóm chỉ đi một bước
- `SummonGroupToLeader` gọi `GAutoAdapter.MoveTo` **một lần**. `MoveTo` là hàm bước, phải gọi lặp mỗi nhịp. Khác map thì chỉ đi một chặng rồi dừng, và module hoặc đánh quái của acc kia ghi đè ngay nhịp sau.
- Hàm cũng gọi cả acc **khác nhóm** nếu acc đó đang bật Tự theo.

### B3. Gom quái bỏ qua danh sách Ưu tiên/Bỏ qua và bán kính
- *(Bổ sung 21/12 15h)* **`KL3DUI.SelectTarget` không tồn tại**, nên nhánh Gom không bao giờ chọn mục tiêu. Code cũ chọn quái bằng `Player:TalkToNpc(mob.sid)`.
- Nhánh Gom chọn mục tiêu xoay vòng từ `ListMobsLocal()`, không lọc `ignoreCsv/prioCsv` (FIGHT01) và không lọc trong tầm đánh hoặc bán kính như comment. Danh sách cũng không sắp theo khoảng cách, nên có thể chọn quái xa, kéo nhân vật ra khỏi bãi hoặc đánh quái bị bỏ qua.
- `SelectTarget` mỗi 1,5 giây có thể tranh mục tiêu với auto-train của game.

### B4. Scene 184: Mạn Đà hay Lôi đài?
- `kl_map_graph.lua:66` ghi `[184] = "Lôi đài"`, và 184 nằm trong `KLMapGraph.Known`. Code hôm nay lại gán **Mạn Đà Sơn Trang = 184** (`MON_PHAI`, `MENPAI_MAP[12]`, `SRV[592]`, `GIVER`), nhưng không sửa tên trong `Scenes`.
- *(Bổ sung)* `PhanTich/KiemLong3D/SoDoMap.md:66` cũng ghi "184 Lôi đài, cổng (98,159) về 11 Quang Minh Điện". Nhiều khả năng 184 là Lôi đài của Minh Giáo, **không phải** Mạn Đà.
- Một trong hai chỗ sai. Nếu 184 là Lôi đài thì SM và AT/AB của phái Mạn Đà sẽ đi nhầm map. Cần xác minh id scene client của Mạn Đà.

### B5. Đổi thứ tự ưu tiên Core.dll và thư mục Lua nhúng
- `ResolveCoreDllPath` và thư mục Lua giờ ưu tiên bản **nhúng trong LinhNXAuto.exe** trước `bin\` và `lua\`. Khi chạy bản Release, sửa Lua sẽ không còn nạp nóng, và một exe cũ sẽ chạy Lua cũ dù repo đã sửa.
- Nếu đây là chủ ý cho bản phát hành thì nên ghi vào changelog. Nếu không, cần trả lại thứ tự cũ cho bản dev.

### B6. Sắp xếp tay nải
- `PackUpBag` giãn nhịp bằng `os.clock()`, là thời gian CPU chứ không phải giờ thật, và `os` có thể nil trong game. Nên dùng `nowMs` như các hàm khác. Lỗi này nhẹ vì C# đã giãn 5 phút.
- Tham số `PackUpPacket(0)` và `(1)` chưa kiểm chứng.

---

## C. Lỗi nhẹ / ghi chú

- **C1.** `mod_su_mon.lua` trong TalkGiver: `local px, py = ui and ui.GetPos and ui.GetPos() or 0, 0`. Biểu thức and/or chỉ giữ 1 giá trị nên `py` **luôn = 0**. Chỉ ảnh hưởng log.
- **C2.** `FindSM` nới dải id từ 229000-229008 thành **229000-229035**. Nếu trong dải này có mission không phải Sư Môn thì sẽ bị nhận nhầm. Script phái mới là 229013-229019 và 229030, nên có thể thu hẹp đúng các id đó.
- **C3.** SECT phái mới đều đặt `mission = 1060`, và Côn Luân đổi từ 0 thành 1060, nhưng chưa ghi nguồn. `area = {}` và `item = 0` cho cả 8 phái, nên Q loại 3 (dùng vật phẩm) ở phái mới sẽ rơi vào `LOAI_3_KHONG_CO_VUNG` nếu `_INFOAIM` không có toạ độ.
- **C4.** `TalkGiver` ghi đè vĩnh viễn `ModSuMon.GIVER[sect]` theo NPC tìm được. Việc này chấp nhận được vì Core so tên chính xác (strcmp), nhưng nên ghi rằng toạ độ trong bảng chỉ là giá trị khởi đầu.
- **C5.** `MON_PHAI[720]` (Đào Ân) và `[197]` (Cửu Nhất Thông) không có `dtOpt`, và giờ được dùng làm **điểm xuất phát** dịch trạm. Chưa kiểm chứng hai NPC này có menu dịch trạm không.
- **C6.** `SRV[678]` đổi từ 587 thành 197 và `SRV[731]` đổi từ 1124 thành 720: khác dữ liệu GAuto. Hợp lý nếu theo Config.axp, nhưng cần một lần chạy thật để xác nhận.
- **C7.** Split View: khi số cửa sổ > cột × hàng thì các cửa sổ chồng lên nhau (`(i / cols) % rows`).
- **C8.** WorkType3 (SM loại 3): nới tol lên 5 và chấp nhận `KET_HAN` khi đã ở trong vùng là hợp lý.
- **C9.** Ghi chú trong `mod_su_mon.lua` "Ghi chú phái mới (chưa làm vì chỉ chơi Tinh Túc)" đã cũ, nên xoá.

---

## D. Đối chiếu quy tắc CLAUDE.md và memory

| Quy tắc | Kết quả |
|---|---|
| 1. Ưu tiên tiêm DLL | **Chưa đạt.** Tất cả tính năng mới (Chế Dược, sắp túi, trị liệu, sửa đồ, cất kho, đổi pet, theo Key, gom) đều viết bằng Lua/UI, không ghi lý do vì sao không qua Core. Riêng theo Key **bắt buộc** cần Core (A3). |
| 4. Lua 5.0.1 | Đạt: luachk OK cả 8 file, không dùng cú pháp cấm. |
| 5. Ô mới thêm cuối nhóm cha | Đạt cho `pnlMode` (Gom/numGom/Key thêm cuối). Mặc định "Nhóm số" đổi 4 → 1. |
| 6. Ghi `THAY_DOI_VA_SUA_LOI.md` | **Chưa có** mục nào cho 21/12. |
| 7. File phân tích nằm trong `SUA_LOI/` theo tên có ngày | **Chưa đạt.** Thư mục mới `PhanTich/` ở gốc repo (`LO_TRINH_PHAT_TRIEN_LINHNXAUTO.md`, `CheDuoc/PHAN_TICH_...md`). Hôm nay không có SPEC hay brief nào cho việc GĐ 1-3 và SM-11 (`.ai/briefs` không có file mới hôm nay). |
| Q làm y chang iAuto | Sư Môn phái mới lấy theo Config.axp chứ không theo iAuto. Mộ Dung (69,125) và Đường Môn (99,64 so với iAuto 100,64) gần khớp. Các phái còn lại iAuto không có dữ liệu. |
| Chỉ commit khi Sandy yêu cầu | Đạt: chưa commit. |

**Cảnh báo trước khi commit:** `bin/KL3DAuto.ini` so với HEAD mất 3 mục nhân vật (`CaffeeSữa`, `ZzHàSữazZ`, `Tây Bắc Lang`) và thêm `HàNhuậnĐông`. Commit file này sẽ xoá cấu hình 3 nhân vật đó trên máy nhà. Nên bỏ file `.ini`, các file `bin/*.prev.*`, `bin/logs/` và `bin/kl3d_*.txt` ra khỏi commit.

---

## E. Đề xuất thứ tự sửa (giao agy theo brief)

1. A1 + A2: nối Chế Dược vào vòng Step, chờ đúng trạng thái chế, đếm theo lần thành công, dừng khi hết hoạt lực.
2. A4: chỉ thoát game khi mọi module bật đều xong ngày; loại trừ với "Chạy lại 00:05".
3. A3: thêm hàm Core `KL3D_FindPlayer(tên)` và ô chọn Key rõ ràng (DLL-first).
4. A5 + B1 + B2 + B3: đổi pet có chờ và hoàn tác; RepairAll chỉ khi shop mở; Triệu tập gọi lặp theo trạng thái; Gom lọc ưu tiên/bỏ qua và bán kính.
5. B4: xác minh scene 184 trước khi chạy SM phái Mạn Đà.
6. Bổ sung changelog 21/12 và chuyển `PhanTich/` vào `SUA_LOI/` đúng quy ước.
