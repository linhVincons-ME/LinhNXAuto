# Phân tích và đề xuất G-Login: Quản lý profile đăng nhập (06/12, Sandy)

Yêu cầu của Sandy: menu **G-Login > Quản lý profile...** dùng để hỗ trợ đăng nhập tài khoản. Thêm một tuỳ chọn mở phần update client. Phần còn lại lưu thông tin server và tài khoản đăng nhập, giống các auto khác.

Tài liệu này **chỉ phân tích và đề xuất**, chưa code. Riêng `.gitignore` đã được thêm dòng `KL3DAuto.accounts` để file tài khoản không bao giờ bị commit nhầm.

---

## 1. Hiện trạng trong LinhNXAuto

- `MainForm.cs` (khoảng dòng 250): menu `G-Login > Quản lý profile...` chỉ hiện một MessageBox: "Dùng Launcher.exe hoặc mở trực tiếp KL3DClient.exe để đăng nhập". Chưa có chức năng.
- `Tiện ích > Mở thêm game` (`LaunchGame()`, khoảng dòng 3196):
  - mở `BinRelease\KL3DClient.exe` trong thư mục game ở tab Tiện ích;
  - tham số lấy theo game đang chạy (`-fl`), WorkingDirectory là `BinRelease`.
  - Hàm này dùng lại được cho G-Login.
- `AccountContext` hiện là "một cửa sổ game (PID)". Nó không phải tài khoản đăng nhập. Phần mới nên đặt tên `LoginProfile` để khỏi lẫn.
- Trạng thái `Login` đã có sẵn: `PlayerMySelfPtr == 0` thì cột trạng thái hiện "Login". Dấu hiệu này dùng được để biết game đang ở màn đăng nhập hoặc đã rớt.

## 2. Thư mục game Kiếm Long (máy E:, `C:\Users\linhSandy\Downloads\KiemLong3DFULL`)

| File / thư mục | Vai trò |
|---|---|
| `Launcher.exe` (.NET, kèm `Ionic.Zip.dll`) | Trình **update + mở game**. Đọc `serverinfo.txt` và `Launcher_v.*` trên máy chủ update của nhà phát hành, tải bản vá `.zip` vào `_Patch_`, ghi `(version)`, tự cập nhật chính nó (`ul.exe`), rồi chạy `BinRelease\KL3DClient.exe` với `LaunchArguments`. Không thấy tham số dòng lệnh riêng: chạy trơn, WorkingDirectory là thư mục gốc game. |
| `(version)` | `ClientVer=100064`, `LauncherVer=101`. Dùng để hiện phiên bản client trong form. |
| `_Patch_\LoginServer.txt` | Danh sách **cụm** (`[REGIONn] NAME=…`) và **server** (`[LoginN] NAME, IP, PORT, BELONG=cụm`). Hiện có 2 cụm: "Cụm 2GVN" (server "2GVN S1") và "Cụm Thiên Nữ" (server "Thiên Nữ S1"). Mã hoá chữ là ANSI/Windows-1258, cần đọc đúng bảng mã. |
| `Accounts\System.cfg` | `Login_Area=`, `Login_Server=`: cụm và server chọn lần trước. Game tự chọn sẵn theo đây. |
| `Accounts\#<hex tên TK>\…pfc` | Cấu hình riêng mỗi tài khoản do game tạo. Tên thư mục là tên tài khoản viết dạng hex. **Không chứa mật khẩu**, không cần đụng tới. |
| `BinRelease\KL3DClient.exe -fl` | Client. `-fl` do Launcher truyền. Mở trực tiếp kèm `-fl` thì bỏ qua bước update. |

Ghi chú: trong `Launcher.exe` có chuỗi `C:\Windows\System32\WinSvcHosts.exe`. Đây không phải file hệ thống chuẩn của Windows. Tôi không phân tích thêm vì nằm ngoài phạm vi. Sandy nên tự kiểm tra máy có file đó không (Defender hoặc VirusTotal). Auto chỉ **mở** Launcher.exe khi Sandy bấm, không sửa hay can thiệp gì vào nó.

## 3. Các auto khác làm thế nào (chỉ hành vi, không chép code)

| Việc | GAutoFree (`E:\PHCT\GAUTOFREE\Release`) | iAuto |
|---|---|---|
| Lưu profile | `frmProfileManager` (`lvAllProfiles`, Thêm/Sửa/Xoá profile). `LoginProfileClass` gồm Username, **Password dạng `SecureString`**, Server, MinorServer (cụm), CharName, GamePath, AIEnabled, số lần thử. | `TabLogin` + `iAuto.Login\#N.xml` (tên, mật khẩu, server, ô nhân vật #1/#2/#3, tag, đường dẫn game riêng), chia nhóm `#0`, `#1`… **Mật khẩu lưu dạng chữ thường**, không an toàn. |
| Mở client | `StartNewGameForProfile`, `GLauncher.exe` | Mở game theo đường dẫn riêng của từng tài khoản, có giới hạn số game. |
| Tự đăng nhập | `glogin.dll` (có `luaplus.dll`) tiêm vào game, gọi **Lua đăng nhập của game** (`HandleGLogin`). Có xử lý captcha. | Gõ tài khoản/mật khẩu bằng `PostMessage` vào cửa sổ game, chọn server theo tên/số, chọn nhân vật theo ô. DLL có sẵn lệnh `GameProduceLogin:MoveToCharacter(n)`, `SelectRole_EnterGame()`. |
| Rớt mạng | `CallEnterReconnect` | `DataPool:ReConnect()`, vòng đăng nhập lại; quá thời gian thì đóng game rồi mở lại. |
| Nhiều client | `frmGLogin` (`listGLogin`: Username, Server, Tên NV, Open, Vào game), "Kick account" khi tài khoản đang online. | Vòng quét 2 giây: game mới mở thì giao một tài khoản đang chờ, thiếu game thì mở thêm. |

Kết luận: cả hai đều **gọi Lua đăng nhập của chính game** (GAutoFree) hoặc gõ phím (iAuto). Cách gõ phím dễ lỗi khi cửa sổ bị che hoặc thu nhỏ, nên không chọn.

## 4. Đăng nhập trong Kiếm Long: những gì game có sẵn

Từ `REA/KiemLong/kl3d_strings.json` và `kl3d_lua_apis.txt`. Lõi giống TLBB.

- Lớp C++: `CGamePro_Login` (có RTTI). Gói tin: `CLAskLogin` / `LCRetLogin`, `CLAskCharLogin` / `LCRetCharLogin`.
- Hàm Lua của đối tượng **`GameProduceLogin`**:
  - Danh sách server: `GetServerAreaCount`, `GetServerAreaName`, `GetAreaLoginServerCount`, `GetAreaLoginServerInfo`
  - Chọn server: `SelectLoginServer`, `AutoSelLoginServer`, `ConnectToLoginServer`, `ExitToSelectServer`
  - Đăng nhập: `CheckAccount` (gửi tài khoản và mật khẩu)
  - Nhân vật: `GetRoleCount`, `GetRoleInfo`, `GetCurSelectRole`, `SendEnterGameMsg`, `DelRole`, `ChangeToAccountInputDlgFromSelectRole`
  - Rớt mạng: `EnterReconnect`, `AskReconnect`
- Sự kiện giao diện để biết đang ở bước nào: `GAMELOGIN_OPEN_SELECT_SERVER`, `GAMELOGIN_OPEN_COUNT_INPUT` (ô nhập tài khoản), `GAMELOGIN_OPEN_SELECT_CHARACTOR`, `GAMELOGIN_SHOW_SYSTEM_INFO*` (hộp thông báo), `GAMELOGIN_SHOW_SYSTEM_INFO_CLOSE_NET` (mất mạng).
- Mã lỗi cần xử lý (`LCRetLoginHandler_Info_*`):
  - `UserId_Password_Err`: sai mật khẩu.
  - `User_Online`: tài khoản đang online.
  - `User_Stop` / `User_Deleted`: tài khoản bị khoá hoặc đã xoá.
  - `Phone_Verification_Required`: phải xác minh điện thoại.
  - `Error_Version`: client cũ, cần update.
  - `Max_Account_Online`, `Server_Is_Full`, `Server_Is_Busy_Retry`, `Be_Kicked`.

Chưa biết: số và kiểu tham số chính xác của từng hàm, ví dụ `SelectLoginServer(area, server)` và `SendEnterGameMsg(index)`. Đây là bước dò đầu tiên, xem mục 5.4.

## 5. Đề xuất thiết kế

### 5.1 Form "Quản lý profile" (menu G-Login)

```
┌ Quản lý profile đăng nhập ───────────────────────────────────────────┐
│ [✓] | Tên gợi nhớ | Tài khoản | Cụm / Server   | NV số | Trạng thái │
│ [✓] | Nick trồng  | sandy01x  | 2GVN / 2GVN S1 |   1   | Đang chơi  │
│ [ ] | Nick đào    | sandy01z  | 2GVN / 2GVN S1 |   2   | Chờ        │
├──────────────────────────────────────────────────────────────────────┤
│ [Thêm] [Sửa] [Xoá]  [Đăng nhập] [Đăng nhập tất cả] [Dừng]            │
│ [Mở Update client (Launcher.exe)]                                    │
│ [ ] Tự đăng nhập lại khi rớt mạng, sau [30] giây, tối đa [5] lần     │
│ [ ] Mở game cách nhau [20] giây                                      │
└──────────────────────────────────────────────────────────────────────┘
```

- Hộp Thêm/Sửa có các ô:
  - tên gợi nhớ, tài khoản, mật khẩu (ô ẩn ký tự, nút "hiện" giữ chuột mới hiện);
  - Cụm và Server: hai combobox đọc từ `_Patch_\LoginServer.txt`;
  - nhân vật số mấy (1–3, hoặc 0 = dừng ở màn chọn nhân vật);
  - thư mục game riêng (bỏ trống thì dùng ô ở tab Tiện ích).
- **Mở Update client**: chạy `<thư mục game>\Launcher.exe`, WorkingDirectory là thư mục gốc game.
  - Nếu đang có `KL3DClient.exe` chạy cùng thư mục thì hỏi trước, vì bản vá không ghi được file đang mở.
  - Auto không truyền gì cho Launcher, không đọc gì của nó.
- **Đăng nhập** (một dòng):
  - nếu đã có game ở màn đăng nhập mà chưa gắn profile thì dùng game đó;
  - không có thì `LaunchGame()` (`-fl`) rồi nhớ PID mới.
- **Đăng nhập tất cả**: lần lượt các dòng được tích, cách nhau N giây.
- Dòng ở danh sách chính (tab nhân vật) hiện thêm tên profile, khi một PID đang chạy theo profile đó.
- Hồ sơ cấu hình nhân vật (mục 25) vẫn đi theo **tên nhân vật**. Profile đăng nhập chỉ lo việc vào game, hai phần không trộn nhau.

### 5.2 Lưu trữ: `bin\KL3DAuto.accounts`

- Một file riêng, tách hẳn khỏi `KL3DAuto.ini`, dạng INI hoặc JSON đơn giản, mỗi profile một mục:
  `Name, User, PassEnc, Area, Server, RoleIndex, GameDir, Enabled, AutoRelog`.
- `PassEnc` = `ProtectedData.Protect(UTF8(pass), entropy riêng của app, DataProtectionScope.CurrentUser)`, lưu base64.
  - Chỉ đúng user Windows đó trên đúng máy đó giải được. Chép file sang máy khác thì phải nhập lại mật khẩu.
  - Cần thêm `/r:System.Security.dll` vào `Build_Auto.bat`.
- Quy tắc an toàn:
  - Mật khẩu **không bao giờ** xuất hiện trong log, trong tiêu đề cửa sổ, hay trong `KL3DAuto.ini`.
  - Lỗi chỉ ghi kiểu "Đăng nhập sandy01x: sai mật khẩu".
  - Trong RAM chỉ giải mã ngay lúc gửi vào game, xong thì xoá mảng byte.
  - `.gitignore` đã có `KL3DAuto.accounts` và `KL3DAuto.accounts.*`.
  - `Update_Auto.bat` không đụng file này: nó không tracked, `git pull` không xoá file untracked.

### 5.3 Tự đăng nhập: đi qua Core.dll (quy tắc 1)

Luồng chạy theo bước, mỗi bước có hạn giờ. GUI điều phối, Core thực hiện trên luồng game:

1. **Mở game** bằng `LaunchGame()` hiện có và nhớ PID. Chờ cửa sổ, rồi gắn Core như hiện nay.
2. **Chọn server**: Core gọi hàm chọn server của `CGamePro_Login` với (cụm, server) lấy từ profile. Tên trong `LoginServer.txt` được đổi sang chỉ số. Nếu sai tên thì dừng và báo "không thấy server X".
3. **Gửi tài khoản**: Core gọi `CheckAccount(user, pass)` của game. Game tự dựng gói `CLAskLogin` và gửi qua hàm mạng của nó, đúng quy tắc 2.
4. **Đợi kết quả**: Core báo lại sự kiện `GAMELOGIN_OPEN_SELECT_CHARACTOR`, hoặc mã lỗi `LCRetLoginHandler_*` (đọc từ hộp thông báo của game).
5. **Chọn nhân vật**: kiểm `GetRoleCount() >= RoleIndex`, rồi gọi `SendEnterGameMsg(RoleIndex-1)`.
6. **Vào game**: thấy `PlayerMySelfPtr != 0` là xong. Mục 25 tự nạp hồ sơ theo tên nhân vật.

Cách Core gọi các hàm này, theo thứ tự ưu tiên:

- **(a) Gọi thẳng hàm C++ của game.**
  - Các hàm Lua `GameProduceLogin:*` được game đăng ký với LuaPlus kèm **chuỗi tên** (`"CheckAccount"`, `"SendEnterGameMsg"`…). Core tìm chuỗi tên trong exe, lần ra con trỏ hàm C++ tương ứng trong bảng đăng ký, và lấy đối tượng `CGamePro_Login` qua RTTI, giống cách đang dò `CScriptSystem`.
  - Kiểm tra trước khi dùng: hàm nằm trong `.text`, đối tượng có đúng vtable. Không khớp thì tắt G-Login tự động và trả lý do.
  - Mật khẩu đi thẳng từ GUI → bộ nhớ chung → Core → hàm game, không qua chuỗi Lua.
- **(b) Dự phòng: `lua_dostring("GameProduceLogin:CheckAccount(...)")`** qua kênh `g_wmDoString` đã có.
  - Chỉ dùng khi (a) không dò được, và phải ghi rõ lý do vào tài liệu.
  - Nhược điểm: mật khẩu nằm trong chuỗi Lua. Nếu game ghi lỗi Lua vào `Client.log` thì có thể lộ, nên phải thoát ký tự cẩn thận, không để câu lệnh lỗi.
- **Không dùng** gõ phím hay `PostMessage` kiểu iAuto, cũng không ghi byte thô ra socket.

### 5.4 Bước dò đầu tiên (trước khi code form)

Một lệnh thử trong Core, chỉ đọc, chạy ở màn đăng nhập. Nó in ra:

- có đối tượng `GameProduceLogin` hay không, và danh sách hàm;
- `GetServerAreaCount`, tên các cụm, số server từng cụm (so với `LoginServer.txt`);
- ở màn chọn nhân vật: `GetRoleCount` và `GetRoleInfo(i)` (tên, cấp).

Có kết quả này mới chốt được tham số `SelectLoginServer` và `SendEnterGameMsg`. Bước này không gửi gì lên server.

### 5.5 Tự đăng nhập lại khi rớt mạng

- Phát hiện:
  - nhân vật đang chơi có profile, `PlayerMySelfPtr` về 0, hoặc có sự kiện `GAMELOGIN_SHOW_SYSTEM_INFO_CLOSE_NET`;
  - hoặc tiến trình game chết (crash).
- Xử lý:
  - đợi N giây, thử `EnterReconnect`;
  - không được thì đi lại luồng 5.3 từ bước 2;
  - game chết thì mở game mới, bước 1.
- Giới hạn:
  - tối đa M lần, cách nhau tăng dần;
  - **sai mật khẩu, tài khoản bị khoá, cần xác minh điện thoại, client cũ**: dừng hẳn, không thử lại (tránh bị khoá tài khoản), đổi trạng thái dòng và báo;
  - `User_Online` (tài khoản còn treo): đợi 60–120 giây rồi thử lại.
- Sau khi vào lại game: mục 25 nạp đúng hồ sơ. Auto chỉ bật lại `auto-train` nếu trước lúc rớt nó đang bật.

### 5.6 Mở nhiều client

- Giới hạn số game cùng lúc, mở cách nhau N giây (client nặng khoảng 600 MB RAM mỗi cái).
- Mỗi game mới mở thì gắn đúng một profile (theo PID). Một tài khoản đang được PID khác dùng thì không đăng nhập lần hai.

## 6. Thứ tự làm (khi Sandy duyệt)

1. Bước dò 5.4 trong Core: chỉ đọc. Sandy chạy thử ở màn đăng nhập và gửi log.
2. File `KL3DAuto.accounts` (DPAPI) và form Quản lý profile, chưa có nút Đăng nhập. Nút **Mở Update client** làm ngay ở bước này vì đơn giản.
3. Đăng nhập một profile (5.3), rồi Đăng nhập tất cả.
4. Tự đăng nhập lại (5.5).

## 7. Câu hỏi cho Sandy

1. **Nhân vật số mấy**: chỉ cần ô số (1/2/3), hay muốn chọn theo **tên nhân vật** (an toàn hơn khi thứ tự nhân vật đổi)? Đề xuất: theo tên, không thấy tên thì dùng số.
2. **Nút Mở Update client**: chỉ mở Launcher.exe để Sandy tự bấm, hay Auto tự đóng hết game trước khi mở? Đề xuất: chỉ mở, và cảnh báo nếu còn game đang chạy.
3. **Tự đăng nhập lại**: bật mặc định cho mọi profile hay tích từng dòng? Muốn đợi bao nhiêu giây, thử tối đa mấy lần?
4. **Mỗi profile một thư mục game riêng** (2 bản client khác nhau) có cần không, hay luôn dùng chung ô thư mục ở tab Tiện ích?
5. **Sau khi vào game**: có tự bật auto-train ngay theo hồ sơ nhân vật không, hay chờ Sandy bấm?
6. Có cần **nhóm tài khoản** (kiểu `#0`, `#1` của iAuto) không, hay một danh sách là đủ?
7. Mật khẩu chỉ giải được trên đúng user Windows của máy này. Chép sang máy D: thì phải nhập lại mật khẩu. Sandy chấp nhận không? Đề xuất: có, vì an toàn hơn.
