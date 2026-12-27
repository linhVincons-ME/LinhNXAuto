# LOGIC-01: Sửa lỗi logic tìm được khi rà toàn bộ Auto

- Ngày: 28/12/2026. Sandy yêu cầu: phân tích sâu toàn bộ Auto, còn lỗi logic thì sửa code.
- agy sửa code, Claude viết đặc tả, testcase và duyệt.
- File được sửa: `lua/kl3d_ui_helpers.lua`, `lua/modules/mod_q12_to_chau.lua`, `src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/EmbeddedRuntime.cs`, `src/KL3DAuto.Bridge/KL3DMemory.cs`.
- Không làm ở đây: nhặt, hủy, bán, sửa đồ, trị liệu ở thành (thuộc ITEM-02); hái dược (KD-4); địa chỉ thời trang (R3).

## 1. Cách tìm
Đọc bảng đăng ký hàm trong `KL3DClient.exe` (bản 27/12 02:58), đối chiếu từng lời gọi trong Lua và `MainForm.cs`. Nhiều hàm nằm trong đối tượng (`Player`, `Pet`, `DataPool`) nhưng Auto kiểm như hàm toàn cục, nên tính năng im lặng không chạy.

## 2. Yêu cầu
| Mã | Lỗi | Sửa |
|---|---|---|
| L1 | Tự AOE, Cộng Sinh, Huyết Tế của pet không bao giờ ra chiêu: `EnumPetSkillBarItem`, `GetPetSkillBarItemCount` thuộc `Pet` | `TryCastPetSkill`: lấy `Pet:EnumPetSkillBarItem(i)`, `Pet:GetPetSkillBarItemCount()` trước, hàm toàn cục là dự phòng. Bỏ lời gọi `TryCastPetSkill({})` (đánh bừa mọi chiêu) |
| L2 | Tự AOE chạy cả khi không đánh quái | `MainForm.cs` bước 3: truyền `cfg.TuAOE && acc.AutoTrainOn` |
| L3 | Theo sau không chạy (N1, N2) | Thêm `KL3DUI.FollowStep`, mục 3 |
| L4 | Tự bấm đồng ý chuyển cảnh không bấm gì: `DoConfirm` không phải hàm toàn cục (N4) | Thêm `ModQ12.AutoConfirmScene`, mục 4 |
| L5 | Đội trưởng không duyệt đơn, không mời khi đã có đội (N6) | `RunTeamHelper`: dùng `Player:IsLeader()` (true hoặc 1), không có thì `DataPool:IsTeamLeader()` |
| L6 | `AutoTrainActive` luôn trả false (N7) | Đọc `Player:IsAutoTrainActive()` trước. **Không đổi** `SetAutoTrain` |
| L7 | Chế độ "Tên": hết quái thì tắt đánh, thấy lại không bật (R7) | Khi có `mob` và không `onlyPet`: `KL3DUI.SetAutoTrain(true)` |
| L8 | "Gom" bỏ qua tên quái (R7b) | Có `targetName` thì chỉ gom quái có tên chứa tên đó; tính `wantName` trước nhánh gom |
| L9 | "Tự đổi Pet" và "Xuất Pet" giành nhau (N10) | Bước 2: khi `_mAutoSwitchPet` tích thì chỉ gọi `EnsurePet` nếu chưa có pet nào xuất. Thêm tham số thứ ba `chiKhiTrong` cho `EnsurePet` |
| L10 | Dùng vật phẩm theo giờ hụt vẫn chờ hết chu kỳ (N12) | Kết quả khác `OK`: đặt mốc để thử lại sau 60 giây |
| L11 | Chiêu có Delay ra hụt vẫn tính là đã ra (N13) | `CastSkillKey` ghi `__KL3D_OUT` = `OK` hoặc `HUT`; `CastNextAttackSkill` dùng `QueryLua`, khi `HUT` thì chiêu Delay thử lại sau 2 giây và ngay nhịp đó cho chiêu kế tiếp trong danh sách. Tối đa 3 lời gọi mỗi nhịp |
| L12 | File Lua dưới 32 KB nạp lỗi mà vẫn báo thành công (R1) | `ExecuteLuaFile`: mọi file đi chung đường ghép và `loadstring`, đọc lại `__KL3D_LOADERR`; có lỗi thì trả false và ghi `LastLuaError` |
| L13 | Giải phóng vùng nhớ đường dẫn DLL khi luồng nạp chưa xong (R2) | Chỉ `VirtualFreeEx` khi `WaitForSingleObject` trả 0. Hết giờ chờ thì để nguyên vùng nhớ |
| L14 | `Unescape` làm hỏng đường dẫn có `\n` (R12) | Đọc từng ký tự một lượt |
| L15 | Lưu cấu hình có lúc không có file nào (R13) | Dùng `File.Replace(tmp, đích, đích + ".bak")` khi đích đã có, `File.Move` khi chưa có. `LoadSettings` lỗi khi đọc thì đặt cờ không cho lưu đè trong phiên đó và ghi log một lần |
| L16 | Bản mới cùng độ dài không được bung (R9) | So nội dung từng byte thay vì độ dài |
| L17 | Pet phụ của Cộng Sinh, Huyết Tế vừa gọi ra đã bị bước "Xuất Pet" kéo về, không kịp ra chiêu (lộ ra sau khi sửa L1; Claude sửa) | `RunPetCare` giữ pet phụ tối đa 8 lần gọi `EnsurePet` của pet chính; dùng chiêu xong hoặc đủ máu thì thả ngay; hết lượt mà chưa dùng được thì nghỉ 60 giây |

## 3. `KL3DUI.FollowStep(mode, name, dangDanh, cungMay, map, x, y, nowMs)`
- `mode` là `"DOI"` hoặc `"TEN"`. Trả qua `__KL3D_OUT`: `<trạng thái>|<tên người dẫn>`.
- Không làm gì khi chết, đang rời Q3 (`IsQ3Leaving`), hoặc `KL3D_ActionState()` bằng 8 (đang thao tác).
- `DOI`: gọi `KL3D_KeyTarget("")`, tách bằng `SplitPipeExact`. `LA_KEY`, `KHONG_KEY`, `TAT`, `TAM`: trả trạng thái đó, không chạy. `OK`: vị trí ở ô 5 và 6. `KHONG_THAY`: tên ở ô 3.
- `TEN`: `KL3D_FindPlayer(tên, x của mình, y của mình, 80)` trả `key|x|y|tên`.
- Thấy người dẫn: xa hơn ngưỡng thì chạy tới bằng `AutoRunToTarget`, cách nhau ít nhất 1000 ms. Ngưỡng 5 ô, khi `dangDanh` là 15 ô.
- Không thấy mà `cungMay` và có toạ độ: `GAutoAdapter.MoveTo(x, y, map, nowMs, 5)`. Không có toạ độ: đứng chờ, trả `XA`.
- `MainForm.cs` bước 11: gọi mỗi 5 nhịp, chỉ khi `!cfg.AnyModuleOn && !acc.IsDead`. Không chạy khi đang đánh theo Key. Toạ độ người dẫn cùng máy lấy như đoạn `keySameMachine` có sẵn: tách thành hàm dùng chung. Tên người dẫn của `DOI` lấy từ kết quả lần trước, giữ trong `acc.FollowLeader` (khai báo trong `MainForm.cs` bằng từ điển theo Pid, không sửa `AccountContext.cs`).
- Bỏ các lời gọi cũ `SetAutoRunTargetNPCName`, `InTeamFollowMode`, `SendAgreeTeamFollow` ở bước 11.

## 4. `ModQ12.AutoConfirmScene()`
- Dùng lại `EXIT_BOX_ENVS`, `IsBoxVisible`, `ReadBoxText`, `ClickBoxOk` có sẵn.
- Ở map Q3 (`IsInQ3Map`) hoặc `ExitConfirmGate` trả false: không bấm.
- Chỉ bấm OK khi chữ trên bảng, sau khi bỏ dấu cách thừa và đổi về chữ thường bằng hàm có sẵn, chứa một trong: "chuyển cảnh", "truyền tống", "dịch chuyển đến", "di chuyển đến", "vào phụ bản", "vào phó bản", "triệu tập".
- Không bao giờ bấm khi chữ có: "hủy", "huỷ", "xóa", "xoá", "bán", "mua", "phí", "nguyên bảo", "vứt", "rời đội", "giao dịch", "bang".
- Bảng khác: không bấm, ghi log chữ trên bảng một lần cho mỗi nội dung (cắt 80 ký tự) để bổ sung danh sách.
- `MainForm.cs` bước 12 gọi hàm này. Hai chỗ `DoConfirm` khác trong các module giữ nguyên.

## 5. Quy tắc
- Lua 5.0.1: không `#`, toán tử `%`, `gmatch`, `match`, `...`, `s:method()` với chuỗi, dấu gạch chéo ngược trong chuỗi, biến tên `L`. Giới hạn 200 biến cục bộ và 32 upvalue mỗi hàm.
- Chuỗi tiếng Việt so với chữ trong game phải qua `KL3DUI.ToGame` và `KL3DUI.GL` như code sẵn có.
- Giữ kiểu xuống dòng, mã hoá của từng file. Không thêm hàm hay biến không dùng. C# giữ cú pháp cũ của dự án.

## 6. Kiểm thử
Mỗi mã L có ít nhất một testcase tự động hoặc kiểm tra tĩnh; L3, L4, L1 cần Sandy thử thêm trong game.
