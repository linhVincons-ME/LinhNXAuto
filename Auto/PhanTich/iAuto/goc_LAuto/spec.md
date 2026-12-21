# spec.md — Bản đồ vận hành của LAuto (iAuto dịch ngược)

Ngày: 20/10/2026. Tài liệu mô tả ở mức kiến trúc **ứng dụng gồm những phần nào, chạy theo luồng nào, dữ liệu đi đâu**, rút ra từ `src\iAuto` (383 tệp `.cs`, khoảng 205.000 dòng; tên lớp do decompiler đặt kiểu `ClassNNN`). Đây là tài liệu đọc hiểu để định hướng khi đọc mã, không phải hướng dẫn tái tạo.

- Không mô tả chi tiết các phần can thiệp sâu vào tiến trình game (nạp DLL, sửa mã/bộ nhớ game, giả MAC/HWID) và phần bản quyền; chỉ ghi chúng tồn tại, nằm ở đâu và đứng ở bước nào trong luồng.
- Chỗ ghi "(suy luận)" là suy ra từ tên chuỗi và cách dùng, chưa chạy để kiểm chứng.
- Báo cáo chi tiết hơn về từng tệp: `docs\BaoCao_PhanTich_iAuto.md`.

---

## 1. Tóm tắt

LAuto là ứng dụng WinForms .NET Framework 4.8 (64-bit, chạy quyền quản trị) điều khiển nhiều cửa sổ game Tân Thiên Long cùng lúc:

1. **Khởi động**: mở cửa sổ chính `GUI`, nạp cấu hình `-iAuto.ini`, đăng nhập tài khoản iAuto. Máy chủ iAuto gửi về dữ liệu cần để đọc trạng thái game.
2. **Quét game** (luồng nền, 2 giây/lần): tìm các cửa sổ game, tạo một đối tượng **`Class106` cho mỗi nhân vật**, hiện một dòng trên danh sách.
3. **Kết nối với game**: một DLL đi kèm chạy bên trong game, nhận lệnh từ LAuto (chạy Lua của giao diện game, ra chiêu…).
4. **Vòng auto từng nhân vật** (một luồng riêng/nhân vật): đọc trạng thái, đọc đối tượng quanh nhân vật, rồi làm việc đang đến lượt (luyện cấp, nhiệm vụ, phụ bản, di chuyển, tổ đội…).
5. **Đăng nhập nhiều tài khoản** (tab Login): mở game, đăng nhập, chọn máy chủ/nhân vật, relog.
6. **Mạng**: máy chủ iAuto (đăng nhập, nhịp tim, dữ liệu địa chỉ, tìm đường, dữ liệu nhiệm vụ); WebSocket giữa nhiều máy (chat, gom đồ).

---

## 2. Bản đồ tổng thể

```mermaid
flowchart LR
  subgraph APP["LAuto / iAuto.exe"]
    MAIN["Class273.Main → GUI"]
    CFG["Class226\ncấu hình -iAuto.ini"]
    SCAN["GUI.method_48\nquét game 2 s"]
    BOT["Class106 × N\nmột luồng / nhân vật"]
    STATE["Class527 trạng thái\nClass506/504 đối tượng"]
    CMD["Class512 / Class520\nlệnh Lua, hội thoại NPC"]
    LOGIN["TabLogin + Class400\ndanh sách tài khoản"]
    LAUNCH["Class95 / Class88\nmở game"]
    NET["LoginiAuto, GUI\ngọi máy chủ iAuto"]
    WS["Class228 / websocket-sharp\nnhiều máy"]
    SCRIPT["ScriptManager\nkịch bản tự viết"]
  end
  GAME["Game.exe × N\n+ DLL đi kèm"]
  SRV["Máy chủ iAuto"]
  MAIN --> CFG --> SCAN --> BOT
  BOT --> STATE
  BOT --> CMD --> GAME
  GAME --> STATE
  LOGIN --> LAUNCH --> GAME
  LOGIN --> BOT
  NET <--> SRV
  WS <--> SRV
  SCRIPT --> BOT
```

---

## 3. Khởi động

| Bước | Ở đâu | Việc |
|---|---|---|
| 1 | `Class273.Main` | Yêu cầu quyền quản trị; đóng bản đang chạy; giữ mutex để chỉ một bản chạy; mở `GUI` |
| 2 | `GUI` constructor (`GUI.cs` ~120-180) | Tạo `iAuto.Go.json` mặc định nếu thiếu; chuẩn bị thư mục `iAuto.Login`; mở `-iAuto.ini` |
| 3 | `GUI` lúc nạp (`GUI.cs` ~2820-2873) | Khởi động các luồng nền (mục 4), dựng menu Go từ `iAuto.Go.json` |
| 4 | `LoginiAuto`, `LoginUser` | Đăng nhập tài khoản iAuto |
| 5 | `GUI.cs` (`cmd=userinfoex`) | Nhịp tim tài khoản: gửi phiên bản, số game đang mở; nhận trạng thái tài khoản |
| 6 | `GUI.cs` (`HomePageEx`) | Nhận dữ liệu địa chỉ dùng cho việc đọc trạng thái game (lưu ở `Class226.String_0`) |

Phụ thuộc quan trọng: khi chưa đăng nhập iAuto hoặc chưa có dữ liệu ở bước 6, luồng quét game không làm gì (`GUI.cs` ~4286) và vòng nhân vật tự dừng (`Class106.cs` ~39174). Nghĩa là **toàn bộ app không chạy được nếu không có máy chủ iAuto**.

Ghi chú về tác động lên máy: lúc nạp, app có sửa tệp `hosts` của Windows, và khi quét game có xoá một số tệp phụ trong thư mục game (trình báo lỗi, web client của game). Xem `GUI.cs` ~2823 và ~4321.

---

## 4. Các luồng chạy

| Luồng | Bắt đầu | Chu kỳ | Việc |
|---|---|---|---|
| Quét game + mở game | `GUI.method_128` → `method_48` | 2 s | Tìm game mới, tạo `Class106`; với từng tab Login: giao tài khoản cho game đang chờ hoặc mở thêm game (mục 5, 8) |
| Đo CPU | `GUI.method_127` | 1–3 s | % CPU để hiện tiêu đề; tối ưu RAM khi bật |
| Dịch vụ phụ | `GUI.method_129` | một lần | Lấy cấu hình kênh phụ từ máy chủ |
| **Vòng nhân vật** | `Class106.method_581` | `max(Delay Auto, 200 ms)` | Gọi `Class106.method_16` (mục 6); thoát khi game tắt |
| Nhận dữ liệu từ game | `Class253` | theo sự kiện | Nhận dữ liệu DLL gửi về (chat, thông báo…), đẩy vào hàng đợi của nhân vật |
| Nhiều máy | `Class228`, `Class238`, `GClass7` | theo sự kiện | Chat, lệnh `#IGOM|…` gom đồ |

Dữ liệu dùng chung là các trường tĩnh (`Class226.*`, `Class106.List_3`, `GUI.GUI_0`); giao diện được sửa thẳng từ luồng nền (`GUI.cs:138` tắt kiểm tra luồng).

---

## 5. Phát hiện game

`GUI.method_48`, mỗi 2 giây:
1. Lấy tối đa 6 tiến trình game chưa có `Class106`; ghi đường dẫn game vào `-iAuto.ini` mục `[Path]`.
2. Chọn "profile client" (1–5) phù hợp bản game bằng dữ liệu ở mục 3 bước 6 (`Class502`); profile đã chọn được nhớ trong `[GAMETYPEx]`. `Class502.Int32_5` là loại client (VNG, bản khác, bản 64-bit…), nhiều chỗ khác rẽ nhánh theo giá trị này.
3. Tạo một dòng danh sách (mặc định **được tích** = bật auto) và `new Class106(process, profile, item)`.
4. Bỏ các nhân vật có game đã tắt.

---

## 6. Vòng auto của một nhân vật (`Class106`)

### 6.1 Một nhịp (`Class106.method_16`, `Class106.cs` ~3722)
```mermaid
flowchart TD
  A["Cập nhật trạng thái\nClass527.method_4"] --> B["Cập nhật đối tượng quanh nhân vật\nClass506.method_5"]
  B --> C["Xử lý dữ liệu nhận từ game\n(List_0)"]
  C --> D{"Màn hình?"}
  D -- "đăng nhập / rớt mạng" --> E["Luồng đăng nhập\nchọn máy chủ sau N giây"]
  D -- "trong game" --> F{"Có đích di chuyển?\n(String_23)"}
  F -- có --> G["Đi tới đích\nmethod_108 / method_324"]
  F -- không --> H{"Đang ở bản đồ phụ bản?\n(dictionary_11)"}
  H -- có --> I["Kịch bản phụ bản của bản đồ đó"]
  H -- không --> J{"Danh sách việc\n(List_5, Enum17)"}
  J -- còn việc --> K["Chạy việc đầu danh sách\n(dictionary_1 / _10 / _12)"]
  J -- hết việc --> L["Luyện cấp:\nchọn quái, ra chiêu,\nhồi phục, nhặt đồ, quay lại bãi"]
  K --> M["Kiểm tra điều kiện thoát game\n(Boolean_10)"]
  L --> M
```

### 6.2 Mô hình việc
- `Enum17` liệt kê khoảng **275 loại việc** (nhiệm vụ ngày, phụ bản, nhận thưởng, chế tạo, cất/lấy đồ…).
- Mỗi nhân vật có `List_5` = các việc đã chọn, chạy lần lượt.
- Bảng tra việc → hàm (dựng trong constructor `Class106`, `Class106.cs` ~9664-9960):
  - `dictionary_12`: việc **đặt đội phụ bản** (`DatDoiPhieuMieuPhong`, `DatDoiThieuThatSon`, `DatDoiQ1ToChau`…) → kịch bản phụ bản.
  - `dictionary_11`: **mã bản đồ → kịch bản phụ bản** (khi đang đứng trong phụ bản thì tự chạy kịch bản đó, bật bằng "Tự Kéo Phụ Bản").
  - `dictionary_10`: việc **nhận lại thưởng** phụ bản.
  - `dictionary_1`: việc thường (treo shop, bán rác, trị liệu, cất/lấy đồ, nhận x2, khai khoáng/hái dược/thu thập, sửa trang bị, mở Tàng Bảo Đồ…).
- Xong hết việc và bật "Xong Nhiệm Vụ" thì đặt cờ thoát (`Boolean_10`), luồng đăng nhập đánh dấu tài khoản `done`.

### 6.3 Trạng thái và đối tượng
- `Class527`: dữ liệu nhân vật (HP/MP, cấp, bản đồ `Int32_35`, toạ độ, đang chết, đang cưỡi ngựa, đang ở màn đăng nhập…).
- `Class506` + `Class504`: danh sách đối tượng quanh nhân vật (quái, NPC, người chơi, đồ rơi) kèm tên, vị trí, % máu. Dùng cho chọn mục tiêu, nhặt đồ, né vật trong phụ bản, tìm đồng đội.
- Hai lớp này phụ thuộc dữ liệu địa chỉ từ máy chủ (mục 3).

### 6.4 Di chuyển
- Đích là trạng thái `String_23 = "x,y,mãBảnĐồ"`, đặt từ menu Go cho các nhân vật; mỗi nhịp gọi hàm đi tới, tới nơi (≤ 3 ô) thì xoá đích.
- Cùng bản đồ: hàm chạy tới toạ độ của game. Khác bản đồ: hàm tìm đường liên bản đồ của game cho một số bản đồ; còn lại hỏi máy chủ iAuto (`Move`). Có tuyến đi cứng cho vài bản đồ đặc biệt và lối vào qua NPC.

---

## 7. Ra lệnh cho game

| Loại | Ở đâu | Ghi chú |
|---|---|---|
| Chạy Lua của giao diện game | `Class106.method_375`, `Class512.method_48` | Thư viện lệnh ở `Class512` (nhận nhiệm vụ, cho pet ăn, hồi sinh, tổ đội, chat, `AutoRunToTarget`, đóng/mở khung giao diện, bấm OK hộp thoại…) |
| Đọc biến Lua | `Class106.method_490` | Đọc kết quả của đoạn Lua vừa chạy (vd danh sách nhiệm vụ) |
| Hội thoại NPC | `Class520` | Chọn câu thoại theo nội dung/ID |
| Ra chiêu, chọn mục tiêu, tuỳ chọn cửa sổ | `Class106.method_377/378/381` | Gửi tin nhắn riêng cho DLL trong game |
| Gõ phím/ký tự | `Class534.PostMessage` | Gõ tài khoản/mật khẩu, phím tắt, không chiếm chuột |

---

## 8. Đăng nhập nhiều tài khoản (tab Login)

- `TabLogin` giữ danh sách `Class400` (một tài khoản: tên, mật khẩu, máy chủ, ô nhân vật #1/#2/#3, tag, đường dẫn game riêng…), lưu ở `iAuto.Login\#N.xml`. Có nhiều nhóm tab `#0`, `#1`…
- Trạng thái tài khoản (`Class400.String_21`): chờ (`wait`) → chọn (`select`) → trong game → xong (`done`) / thoát (`quit`).
- Luồng quét (mục 5) mỗi 60 giây với mỗi tab không tạm dừng: tài khoản chưa có game thì tìm game đang rảnh để giao, không có thì mở game mới (giới hạn số game mỗi lần và tổng số game).
- Trong vòng nhân vật: màn đăng nhập → gõ tài khoản/mật khẩu (`Class106.method_295`), chọn máy chủ theo tên/số (`method_302`, `method_303`), chọn nhân vật theo ô (`method_299`…), xác nhận các hộp hỏi; rớt mạng thì đăng nhập lại; quá thời gian thì đóng game mở lại.
- Menu chuột phải: đổi máy chủ (nhóm VNG/Origin/Index/Special), đổi ô nhân vật, đổi đường dẫn game, nhập từ TLAuto, sao chép tài khoản…

---

## 9. Mạng

| Đích | Mục đích |
|---|---|
| `HomePage` (`cmd=login/reg/loginilogin/regilogin/changepass`) | Tài khoản iAuto |
| `HomePage` (`cmd=userinfoex`) | Nhịp tim tài khoản, số game được phép |
| `HomePage` (`cmd=saveilogin`) | Lưu danh sách tài khoản game lên mạng |
| `HomePage` (`cmd=mission`) | Gửi danh sách nhiệm vụ đang có, nhận toạ độ cần đi |
| `HomePage` (`cmd=buy/betchip/sendchip`, giftcode, `buyclone`) | Thương mại |
| `HomePageEx` | Dữ liệu địa chỉ theo bản game |
| `Move` | Tìm đường khác bản đồ |
| `CaptchaServer` | Giải mã xác thực |
| `wss://microauto.org:8443` | Chat, gom đồ giữa nhiều máy |
| Updater `iAuto.Update.exe` | Tải bản mới qua HTTP |

Địa chỉ máy chủ nằm trong `_i\Properties\Settings.Designer.cs`.

---

## 10. Dữ liệu và cấu hình

| Tệp | Nội dung | Lớp đọc/ghi |
|---|---|---|
| `-iAuto.ini` | Tài khoản iAuto, đường dẫn game `[Path]`, profile client `[GAMETYPEx]`, cấu hình theo nhân vật `[ConfigX]`, kỹ năng `[Skill]`/`[SkillPk]`, đội `[Teams]`… | `Class210` (INI), `Class226` (giữ giá trị trong các trường tĩnh) |
| `iAuto.Login\#N.xml` | Danh sách tài khoản game theo nhóm | `TabLogin`, `Class400` |
| `iAuto.Go.json` | Cây điểm đến/bãi train `"tên": "x,y,mãBảnĐồ"` | `GUI.method_19/20` (dựng menu Go) |
| Tài nguyên nhúng | DLL, updater, kịch bản, dữ liệu nhiệm vụ mặc định | `Properties.Resources` |
| Dữ liệu tĩnh trong mã | NPC, toạ độ, bản đồ, danh sách máy chủ | `Class501`, `Class513`, `Class530`, `Class531`, `Class572`, `Class576`, `Class584` |

Lưu ý: mật khẩu tài khoản iAuto và tài khoản game được lưu **dạng chữ thường** trong `-iAuto.ini` và `iAuto.Login\*.xml`.

---

## 11. Giao diện

| Form / Control | Vai trò |
|---|---|
| `GUI` | Cửa sổ chính: danh sách nhân vật (33 cột, ô tích = bật auto), các tab Player/Hourly/Quest/Fuben/All/i/Go, Game/Login/Pay/inbox/Setting/Config/Chat, menu Go, bảng kỹ năng `lvSkill`, tuỳ chọn luyện cấp `lvFunction` |
| `TabLogin` | Danh sách tài khoản, các nút đăng nhập/mở game, giới hạn số game, relog, reset 0h |
| `Setting` | Thiết lập chung: Tự Động, Phụ Bản, Thoát Game Khi, Báo Động, Pet, Ngamy, Hồi Phục, Vật Phẩm, Hiệu Suất, các tuỳ chọn ngoài khung |
| `CanQuet` | Càn quét phụ bản hằng ngày |
| `Univer` | Thao tác hàng loạt (gom KNB, cất/lấy, treo shop, kết bạn) |
| `ScriptManager`, `Control3` | Soạn và chạy kịch bản tự viết |
| `Debug` | Công cụ xem đối tượng trong game, xuất dữ liệu NPC |
| `TabChat`, `LoginUser`, `LoginiAuto` | Chat nhiều máy, đăng nhập iAuto |

---

## 12. Bảng tra lớp chính

| Lớp | Vai trò |
|---|---|
| `Class273` | Điểm vào chương trình |
| `GUI` | Cửa sổ chính, luồng quét game, gọi máy chủ |
| `Class106` | Một nhân vật: vòng auto, việc, phụ bản, di chuyển, đăng nhập trong game |
| `Class527` | Trạng thái nhân vật |
| `Class506`, `Class504` | Danh sách đối tượng quanh nhân vật, một đối tượng |
| `Class512`, `Class520` | Lệnh Lua, hội thoại NPC |
| `Class515` | Truy cập tiến trình game |
| `Class502` | Profile client và dữ liệu địa chỉ |
| `Class400`, `TabLogin` | Tài khoản game, đăng nhập |
| `Class95`, `Class88`, `Class90`, `GClass32`, `GClass34` | Mở game |
| `Class226`, `Class210` | Cấu hình |
| `Class253` | Nhận dữ liệu từ DLL trong game |
| `Class228`, `Class238`, `GClass4…29` | WebSocket (websocket-sharp được gộp vào) |
| `Class534` | Thao tác cửa sổ (ẩn/hiện, gửi phím) |
| `Class513` | Hằng số mã bản đồ |
| `Enum17` | Các loại việc |

---

## 13. Điểm cần biết khi đọc mã

1. **`Class106.cs` là trung tâm** (1,8 MB, khoảng 50.000 dòng): bắt đầu từ `method_581` → `method_16`, rồi theo `dictionary_1/10/11/12` tới từng kịch bản.
2. Hằng số bản đồ nằm ở `Class513.Int32_NN`; tên bản đồ tra trong `Class501`.
3. Nhiều nhánh rẽ theo `Class502.Int32_5` (loại client); chỉ nhánh `== 1` là client VNG.
4. Cấu hình tuỳ chọn là các trường tĩnh `Class226.Boolean_NN/Int32_NN`; tên thật tra trong `Setting.cs` (đoạn gán `checkX.Checked = Class226.Boolean_NN`).
5. Có nhánh riêng theo email khách gắn cứng trong mã (vd `GUI.GUI_0.String_2 == "..."`); khi đọc luồng nên bỏ qua.
6. `src_Clean\` là bản tách lớp thử nghiệm (App/Automation/Core/Game/Native) có tên dễ đọc hơn, nhưng chưa đủ chức năng như `src\`.
