# SPEC KEY-01: Đánh theo Key = chọn mục tiêu theo đội trưởng

- Ngày 27/12/2026, bản 2. Sandy duyệt "theo đề xuất và sửa cho tôi" (22:19 giờ VN). Quyết định: Key là đội trưởng thật; chờ khi đội trưởng chưa đánh; không đánh người chơi; chỉ nhặt khi đội trưởng không đánh; khuất đội trưởng thì cùng máy chạy tới, khác máy đứng chờ.
- Căn cứ: `2026-12-27_PHANTICH_KEY_VA_RA_SOAT_TINH_NANG.md`. Phần chọn mục tiêu theo iAuto; "không đánh người", "không tự đánh khi khuất đội trưởng" và luật nhặt là khác iAuto theo quyết định trên.
- Code trên BẢN SAO `.ai/key01/` (lấy từ `wt_fix27`, bản Auto đang chạy). Chưa duyệt: thay Auto đang chạy, commit, push.
- Địa chỉ là của `KL3DClient.exe` ngày 27/12 02:58, chỉ để tra cứu. Core tự dò, không ghi cứng địa chỉ.

## 1. Hành vi

| # | Tình huống | Làm gì | Trả về |
|---|---|---|---|
| H1 | Mình là đội trưởng; hoặc không có đội và nhóm chưa đặt Key (hoặc mình là Key nhóm) | Đánh như 1:1 bằng code hiện có | như cũ |
| H2 | Key đang ra chiêu vào quái thù địch còn sống | Chọn đúng con đó, đánh | `TRAIN` |
| H3 | Key ngừng ra chiêu, con đó còn sống, chưa quá 5 giây từ chiêu cuối | Đánh tiếp con đó | `TRAIN` |
| H4 | Key chưa đánh, quái đã chết, hoặc quá 5 giây | Không chọn quái, đứng chờ | `KEY_CHO` |
| H5 | Key trong tầm nhìn nhưng cách hơn max(8, Tâm đánh) | Chạy lại gần, không ra chiêu | `THEO_KEY` |
| H6a | Không thấy Key, Key là acc cùng Auto | `GAutoAdapter.MoveTo` tới map và toạ độ GUI đưa | `KEY_DI_TOI` |
| H6b | Không thấy Key, Key ở máy khác | Đứng chờ | `KEY_XA` |
| H7 | Mục tiêu của Key không phải quái thù địch (người chơi, pet, NPC thường) | Như H4 | `KEY_CHO` |
| H8 | Core không dò được (`TAT`) hoặc Core cũ chưa có hàm | Log lý do một lần, đánh như 1:1 | như cũ |

"Key" = đội trưởng tổ đội; chỉ khi không có đội mới dùng "Đặt làm Key nhóm". Đội raid (kiểu 2) coi như không có đội.
Trong H2 đến H7 auto đánh của game phải TẮT (`AutoHit(0)`): khi bật, client tự đổi sang quái gần nhất. Không áp dụng bãi, Ưu tiên, Bỏ qua, Gom.

## 2. Core `KL3D_KeyTarget(tenDuPhong)`, chỉ đọc

Trả một chuỗi `trangthai|sidKey|tenKey|mapKey|x|y|act|seq|sidMT|dich|chet|xMT|yMT|sidMinhChon`, thêm giá trị thứ hai là trạng thái dò.
`trangthai`: `KHONG_KEY` (không đội, tên dự phòng rỗng), `LA_KEY` (mình là đội trưởng), `KHONG_THAY` (biết Key nhưng không có trong danh sách đối tượng; vẫn điền tên và map nếu có), `OK`, `TAT` (kèm lý do ở giá trị thứ hai). Trường không có thì -1 hoặc rỗng. Tên thay `|` bằng dấu cách và để cuối cùng không cần thiết vì đã thay.

Dò một lần, M1, M3, M4 phải khớp ĐÚNG MỘT chỗ trong vùng code; M2 phải khớp từ 1 đến 4 chỗ (bản này có 3 hàm giống nhau). Không thì `TAT:<mẫu nào>`:
- **M1, `Player:IsLeader`** (0x4F4BC0): `55 8B EC 53 56 8B 35 [DataPool:4] 57 33 FF 8D 5F 01 81 C6 [doi:4] 74 ?? 68 FF 00 00 00 8B CE E8 ?? ?? ?? ?? 85 C0 7E ?? A1 [OM:4] 8B 48 3C 85 C9 74 ?? 8B 01 8B 76 [guidDT:1] FF 90 [vtGuid:4] 3B F0`. Lấy biến DataPool, offset đội, offset GUID đội trưởng, ô ảo lấy GUID.
- **M2, tìm thành viên** (0x458744): `8D 4E 10 8B 01 BA 01 00 00 00 8B 79 04 3B C7 74 ?? 8B 30 8D 4A FF 8B 5D FC 39 1E`. Xác nhận: danh sách thành viên ở +0x10 (đầu) và +0x14 (cuối), mỗi phần tử là con trỏ, GUID ở +0.
- **M3, lưu lệnh ra chiêu** (0x436922): `8B 43 10 89 87 [chieu:4] 8B 43 14 89 87 [muctieu:4] C7 87 ?? ?? ?? ?? 00 00 00 00 8B 43 0C 89 4D ?? 89 87 [seq:4]`. Lấy offset mục tiêu (+0x1DC) và số thứ tự lệnh (+0x1F4).
- **M4, quan hệ địch** (0x42656E): `8B 0D [quanhe:4] 56 FF 73 3C 8B 01 FF 90 [vtQH:4] 85 C0 75 ?? 83 BE 48 01 00 00 09 74`. Gọi `(*quanhe)->vt[vtQH/4](minh, muctieu)`, thiscall, 2 tham số, **trả 0 là địch**.

Các offset đọc ra phải nằm trong 0..0x2000. OM lấy bằng `ObjMgr()` sẵn có, và biến OM trong M1 phải bằng biến `ResolveGlobal` tìm được.

Đọc:
- Đội: `T = *(DataPool) + doi`; `*(int*)T` = kiểu (1 = tổ đội); `*(int*)(T+guidDT)` = GUID đội trưởng, -1 hoặc 0 là không có. Số thành viên = (cuối - đầu)/4, chỉ nhận 1..6. Thành viên: +0 GUID, +4 mã server, +8 map (WORD), +0xC tên (char[], đọc tối đa 30 byte tới ký tự 0).
- GUID mình: gọi ô ảo M1 trên MySelf như game.
- Key trong tầm nhìn: tìm mã server trong map +0x60 (`OFF_OM_CLIENT_MAP`), vtable phải là `g_vtPlayer`.
- Không đội: dùng tên dự phòng, tìm trong `WalkServerMap` theo tên chính xác, rồi đổi sang mã server như `VisitFindKeyByObj`.
- act = Key+0x148. sidMT = Key+muctieu. `chet` = 1 khi mục tiêu +0x148 == 9 hoặc không tìm thấy. `dich` = 1 khi vtable là `g_vtNpc` (quái, không phải người chơi) và M4 trả 0.
- sidMinhChon: đối tượng ở OM+0xA8 (kiểm `GET_MAIN_TARGET_CODE` như `KL3D_MainTargetNpc`) đổi ra mã server.
- Mọi truy cập trong `__try/__except`; lỗi thì `TAT` cho lần gọi đó, không khoá vĩnh viễn.

Bổ sung sau rà soát: trường 15 = hành động của mình; lỗi tạm (đang chuyển map, SEH) trả `TAM` và Lua đứng chờ, không rơi về 1:1. Đã chọn đúng con mà mình không ở trạng thái 7 thì ra đòn lại mỗi 1,5 giây.

## 3. Core `KL3D_SelectTarget(sid)`

Kiểm: đối tượng có trong map +0x60, vtable `g_vtNpc`, còn sống, M4 là địch. Hàm = ô ảo +0x50 của CObjectManager; trước khi gọi kiểm 0x25 byte đầu có dạng `55 8B EC 6A FF 68 ?? ?? ?? ?? 64 A1 00 00 00 00 50 83 EC` và trong 0x60 byte đầu có `83 FA FF` cùng `FF 50 44`. Hàm thiscall 3 tham số `(sid, 0, 1)`; kiểm có lệnh `C2 0C 00` trong 0x900 byte đầu. Gọi xong đọc lại OM+0xA8. Trả `OK`, `KHONG_CO`, `KHONG_DICH`, `CHET`, `HUT`, `OFF:<lý do>`, `ERR`.

Ra đòn đầu tiên: `SetMainTargetFromList(sid, true, true)`, hàm C++ của game đăng ký sẵn trong Lua, chọn và dùng chiêu đang gài. Lý do dùng qua Lua (quy tắc 1): đây đã là hàm của game chạy trên luồng game, Core gọi lại chỉ lặp cùng một đường. Cũng là đường dự phòng khi `KL3D_SelectTarget` trả `OFF`.

## 4. Lua

`KL3DUI.KeyStep(nowMs, tamDanh, onlyPet, tenDuPhong, cungMay, mapK, xK, yK)` trong `kl3d_ui_helpers.lua`; `FightStep` thêm 4 tham số cuối và thay khối Key cũ bằng lời gọi này. `KeyStep` trả nil thì chạy tiếp code 1:1.
- **Chỉ gọi khi radio Key đang chọn**: thêm tham số `keyOn`. Module (Q Bang, Sư Môn...) gọi `FightStep` thiếu các tham số mới phải chạy y như cũ.
- `st = KL3DUI._key = { key, sid, at, seq, map }`. Có đòn mới khi `act == 7`, hoặc `seq` khác `seq` đã nhớ của **cùng Key** (lần đọc đầu tiên chỉ nhớ, không tính). Có đòn mới và mục tiêu là địch còn sống: `st.sid = sidMT`, `st.at = nowMs`. Có đòn mới vào mục tiêu không phải địch: xoá `st.sid`.
- Xoá `st` khi đổi Key, đổi map, hoặc `nowMs < st.at`.
- Hết hạn: `nowMs - st.at > 5000`. Quái chết: `chet` chỉ nói về mục tiêu hiện ở +0x1DC; nếu khác `st.sid` thì coi `st.sid` đã cũ.
- Chọn khi `sidMinhChon ~= st.sid`, cách nhau tối thiểu 400 ms. Không `onlyPet` thì gọi thêm `SetMainTargetFromList(sid, true, true)` ngay sau khi chọn thành công. Chọn hụt 3 lần liền: log một lần mỗi 10 giây, trả `KEY_CHO`. Chỉ trả `TRAIN` khi đọc lại thấy đang chọn đúng con.
- `AutoHit(0)`: gọi khi vào chế độ và lặp mỗi 3 giây, gọi thẳng, không qua `SetAutoTrain`.
- H5 không chạy theo khi đang niệm buff Nga My (kiểm tra sẵn có ở đầu `FightStep`).
- Nhặt: khi `st.sid` còn hiệu lực đặt `KL3DUI._keyNoLootUntil = nowMs + 2000`; `AutoLoot` và `LootBoxStep` bỏ qua khi chưa hết (theo mẫu `_qbNoLootUntil`), không đặt bộ lọc nhặt trong lúc bỏ qua. Trong H4, đang nhặt (`_lootBusyUntil`) thì trả `NHAT` và không kéo về Key.
- Log bằng `FightLog`: đổi mục tiêu, chờ, khuất Key, `TAT`; không lặp mỗi nhịp.

## 5. GUI (`MainForm.cs`)

- Radio Key: `FightStep` gọi mỗi 2 nhịp; radio khác vẫn `% 5 == 2`.
- Tên dự phòng = `FindGroupLeaderName`. Bỏ log "chưa đặt Key" khi đang có đội: để Lua quyết định và log.
- Cùng máy: cần tên Key; Lua ghi `KL3DUI._keyName` (UTF-8 theo cách các hàm khác trả tên cho GUI), GUI so với `_accounts` và ở lần gọi sau truyền `cungMay, map, x, y` từ `LastSceneId/LastPosX/LastPosY`. Không khớp ai hoặc acc kia không trong game: `cungMay = false`.
- Cột trạng thái: `TRAIN` "Theo Key: tên", `KEY_CHO` "Chờ Key đánh", `THEO_KEY`/`KEY_DI_TOI` "Chạy tới Key", `KEY_XA` "Key ở xa". Rời chế độ Key phải trở về chữ cũ.
- Báo động đứng im: `KEY_CHO` và `KEY_XA` là đứng chờ hợp lệ, không tự thoát game vì chờ (xem `CheckIdleAlarm`, `CheckIdleReport`).
- Tooltip Key: "Đánh đúng mục tiêu của đội trưởng tổ đội. Đội trưởng chưa đánh thì đứng chờ, không đánh người chơi."
- Không thêm ô mới, không đổi thứ tự ô.

## 6. Kiểm

Giả lập Lua: H1 đến H8; +0x1DC cũ mà act khác 7 và seq không đổi thì không đánh; đòn nhanh chỉ thấy qua seq; đổi quái liên tục; đổi Key; đồng hồ lùi; Core cũ; module gọi FightStep kiểu cũ cho kết quả y như trước; `onlyPet`; nhặt lúc đánh và lúc chờ.
Tĩnh (đã chạy trên file client 27/12): M1, M3, M4 khớp 1 chỗ, M2 khớp 3 chỗ.
Trong game: trước hết chỉ đọc `KL3D_KeyTarget`, so với con đội trưởng thật sự đánh; rồi mới bật Key: 10 lần đổi mục tiêu, đứng cạnh quái khác 60 giây khi đội trưởng nghỉ, đội trưởng khuất tầm nhìn, Nga My vẫn buff.
