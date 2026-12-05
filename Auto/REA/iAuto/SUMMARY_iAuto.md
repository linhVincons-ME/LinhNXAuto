# Tổng hợp phân tích REA — iAuto (bản dịch ngược LAuto)

Nguồn đọc (máy D:\DevV2): `D:\BáoCáo\LNAuto\LAuto\LAuto\` — `src\iAuto\` (C# dịch ngược, build được), `docs\`, `spec.md`.
Máy kia: `E:\TLBB\Lauto\LAuto\` (cùng nội dung). Bản iAuto gốc: AssemblyVersion 11.180.0.0, client TLBB.

Thư mục này chỉ chứa **tài liệu văn bản**. Không chứa mã nguồn dịch ngược nguyên khối, exe/dll, hay phần bản quyền/khoá.
Đoạn trích ngắn luôn kèm đường dẫn gốc để tra lại. Nguyên tắc dự án: chỉ tái hiện **hành vi**, không chép code.

## 1. Tệp trong thư mục
| Tệp | Nội dung |
|---|---|
| `SUMMARY_iAuto.md` | Tệp này: kiến trúc, bảng tra lớp, tính năng liên quan KiemLongAuto |
| `QBang_iAuto.md` | Q Bang hội 8 chữ: giao diện, khung chung, logic từng chữ, ánh xạ `Class106.method_7..14`, đối chiếu `mod_q_bang.lua` |
| `LoTrinh_QBang_iAuto.md` | Lộ trình Q bang: vào/ra thành bang, đường liên map (máy chủ iAuto), ngựa, kẹt, ví dụ Xây Dựng Mai Lĩnh |
| `goc_LAuto/spec.md` | Bản đồ vận hành iAuto (viết khi dịch ngược, 20/10) |
| `goc_LAuto/BaoCao_PhanTich_iAuto.md` | Báo cáo phân tích tĩnh iAuto (tệp, DLL native, tính năng, mạng) |
| `goc_LAuto/BaoCao_GiaoDien_Toi.md` | Báo cáo giao diện tối của LAuto |

## 2. Kiến trúc (tóm tắt, chi tiết xem `goc_LAuto/spec.md`)
- `GUI` (WinForms) giữ danh sách nhân vật; mỗi game đang mở có 1 đối tượng **`Class106`** = "bộ não" của nhân vật (≈ 53.000 dòng).
- Ra lệnh cho game: chạy **chuỗi Lua** trong client (`Class106.method_375(lua)`), đọc kết quả qua biến tên (`method_489("MissionInfo")`); ngoài ra đọc bộ nhớ (`Class515`) và nghe bản sao gói tin qua DLL móc `send/recv` (cổng 34560).
- Mỗi nhịp, `Class106.method_19` duyệt **danh sách việc `List_5`** (kiểu `Enum17`) theo thứ tự, chạy việc đầu tiên có hàm trong `dictionary_1` (`Class106.cs` ~9804–9959) rồi thoát.
- Đối tượng dùng nhiều:
  | Lớp | Vai trò |
  |---|---|
  | `Class527` | Trạng thái nhân vật: `Int32_35` scene hiện tại, `Boolean_23` sổ nhiệm vụ đang mở, `Boolean_40` hội thoại NPC đang mở, `method_2(scene)` = scene 501–545 (thành bang) |
  | `Class506` | Đối tượng quanh mình: `List_0` NPC/quái, `IEnumerable_0` NPC, `List_1` quái đánh được |
  | `Class504` | Một đối tượng: `String_9` tên, `Int32_4` id, `Boolean_4` là pet, `method_3(x,y)` khoảng cách |
  | `Class520` | Hội thoại NPC: `List_0` các dòng (`Class519`: `Int32_1` script, `Int32_2` opt, `Int32_3` **loại dòng**, `String_0` chữ) |
  | `Class512` | Lệnh Lua dựng sẵn (Continue/Complete/Accept, hủy Q, mở sổ…) |
  | `Class510` | Q trong sổ: `Int32_0` id, `String_0` tên, `Boolean_0` xong |
  | `Class214` | Túi đồ: `IEnumerable_0` túi, `IEnumerable_3` vật phẩm Q, `IEnumerable_9` hàng trong shop đang mở |
  | `Class534` | Cửa sổ: `ShowWindow` ẩn/hiện game, `PostMessage` gõ phím |
  | `Class226` | Giá trị cài đặt tĩnh (ô tick tab Setting) |
  | `Class513` | Hằng số scene (`Int32_NN` → số scene) |

### Lệnh Lua dựng sẵn hay dùng (`src\iAuto\Class512.cs`, `Class520.cs`, `Class106.cs`)
| Hàm iAuto | Lua gửi vào game |
|---|---|
| `Class512.method_44(n)` | `QuestFrameMissionContinue(n);` |
| `Class512.method_20(n)` | `QuestFrameMissionComplete(n);` |
| `Class512.method_53()` | `QuestFrameAcceptClicked();` |
| `Class512.method_45()` | `PushEvent('TOGLE_MISSION');` (mở/đóng sổ nhiệm vụ) |
| `Class512.method_40(id)` / `method_41(tên)` | duyệt 20 ô sổ, Q có id/tên khớp **hoặc** biến 0 = 2 (thất bại) → `DataPool:Mission_Abnegate_Popup(...)` rồi bấm OK |
| `Class106.method_443(s,o)` | `QuestFrameOptionClicked(-1,s,o);` (bấm 1 dòng hội thoại) |
| `Class520.method_7(chữ, {1,3,4})` | bấm dòng có chữ chứa `chữ`, ưu tiên dòng loại 1/3/4 |
| `Class520.method_4(k)` | bấm dòng loại `k` đầu tiên |
| `Class520.method_0()` | bấm **mọi** dòng |
| `Class106.method_280(tên)` | đọc sổ: Q có tên chứa `tên` → `'Done'` nếu biến 0 = 1, không có → `'None'`, còn lại → nội dung Q |

## 3. Tính năng liên quan KiemLongAuto
| Tính năng | iAuto | Ghi chú cho KiemLongAuto |
|---|---|---|
| **Q Bang hội 8 chữ** | `Class106.method_7..14`, menu "Q Bang" | Xem `QBang_iAuto.md` (chi tiết + đối chiếu) |
| **Trồng trọt** | `Enum17.TrongTrot` → `Class106.method_104` (`Class106.cs:12855`) | Rất ngắn: nếu có đối tượng thu được (`Boolean_8`) trong 4,5 ô, tên không có "(" → `method_293(id)` (thu); nếu không thì gọi `method_224(int_42+1, id NPC gần nhất)` (chưa đọc chi tiết hàm này). Không thấy phần chọn loại cây/thời gian như mod Kỹ năng sống của mình |
| **Thương nhân** | `Enum17.ChayThuongNhan` → `Class106.method_471` (`Class106.cs:34510–34953`) | Xác thực thương nhân ("#GXác Thực Thương Nhân"), mua hàng thành bang qua `City:EnumCityShop`/`City:DoCityShop` theo giá trần, chạy tuyến. Có phần tự trả lời câu hỏi chống auto của game (`Anti_AutoCD`) — **không tham khảo phần này** |
| **Khai khoáng / hái dược / thu thập** | trong `dictionary_1` (`Gather`), xem `goc_LAuto/spec.md` mục 6.2 | Mình đã có mod riêng |
| **Ẩn/hiện game** | `Class534.smethod_0` (ẩn: thu nhỏ không kích hoạt rồi `SW_HIDE`), `smethod_3` (hiện + khôi phục), `smethod_4` (hiện phóng to) | Cùng cách đã làm ở phím ẩn/hiện game của mình |
| **Nhiều tài khoản / đăng nhập** | `TabLogin` + `Class400`, `iAuto.Login\#N.xml`; gõ tài khoản qua `PostMessage` (`Class106.method_295`), chọn server/nhân vật | iAuto lưu mật khẩu **dạng chữ thường**. Mình không chép phần này; xem `PHAN_TICH_TACH_TAI_KHOAN.md` |
| Bản quyền / máy chủ iAuto | `LoginiAuto`, `LoginUser`, `GUI.cs` (`cmd=userinfoex`) | **Không phân tích, không dùng.** Chỉ ghi là có |

## 4. Lưu ý khi đọc mã iAuto
- Tên lớp/hàm bị đổi (`ClassNNN`, `method_NNN`) — tra bảng trên và `goc_LAuto/spec.md` mục 12.
- Một số hàm đọc "biến tên" sau khi chạy Lua nên có `Thread.Sleep(350..999)` giữa các bước; khi viết lại cho Kiếm Long dùng hàng đợi thao tác thay cho Sleep.
- Toạ độ, scene, tên NPC, chữ hội thoại trong iAuto là của **TLBB**; sang Kiếm Long phải dò lại.
