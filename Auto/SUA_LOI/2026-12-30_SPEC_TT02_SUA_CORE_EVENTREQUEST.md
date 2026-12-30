# TT-02: Sửa gói CGEventRequest trong Core, Trồng trọt gieo thẳng, sửa chỗ gọi của Sư Môn

- Ngày: 30/12/2026. Sandy đã chọn "Sửa Core và Sư Môn". agy viết code, Claude viết spec, duyệt, test, build. Không commit, không push.
- Thay cho mục 3, 4.1, 4.2 và câu "không sửa Core" của [TT-01](2026-12-29_SPEC_TT01_GIEO_THANG_QUA_CORE.md). Mục 4.3 đến 4.6 và testcase TT-01 vẫn dùng.
- Chưa thử trong game.

## 1. Bằng chứng mã máy (KL3DClient.exe 27/12/2026, base 0x400000)

`list` = `[[0068A098] + 0x240]`: `+0` mã NPC phía server, `+4` số dòng (1 byte), dòng thứ i ở `rec = list + 8 + i*0x118`.

| Ô trong gói | Game ghi gì | Lệnh |
|---|---|---|
| `+0x08` | script = `rec+0x110` | 00455D90, 00455D92 |
| `+0x0C` | **lựa chọn** = `rec+0x08` (cột 5 của `GetNPCEventList_Item`) | 00455D85, 00455D8D |
| `+0x10` | mã NPC phía server = `list+0` | 00455DA5, 00455DA7 |
| `+0x14` | **số ẩn** = `rec+0x114`, không đẩy ra Lua | 00455DAA, 00455DAC |

- `rec+0` là loại dòng: 1 = "id", 2 = "text" (004C9F16). `rec+4` là "loại 6" (004C9FF5), không nằm trong gói.
- Hàm tạo của gói và của dòng đặt sẵn số ẩn = -1; chỗ gọi 0041117C coi -1 là "không có". Giá trị thật do server gửi.
- Core cũ (`EventRequestSafe`) đặt tên nhầm: `eventType` ghi vào `+0x0C`, `exIndex` ghi vào `+0x14`. Gọi `(sid, script, opt)` làm server nhận lựa chọn = 1.
- **Chưa biết:** số ẩn cố định hay đổi theo mỗi lần mở hộp. Xem mục 3.2.

## 2. Core (`src/KL3DAuto.Core/dllmain.cpp`, `tests/core/core_sig_test.cpp`)

1. **Bỏ đăng ký `KL3D_EventRequest`** và hàm Lua của nó. File Lua cũ gặp Core mới sẽ nhận `NO_CORE` và tự về `QuestFrameOptionClicked`. Hai hàm mới dùng tên mới nên Lua mới gặp Core cũ cũng nhận `NO_CORE`.
2. `KL3D_DlgOptionInfo(npcCid, script, opt)` chỉ đọc, trả `"OK|<mã NPC server>|<số ẩn>"` hoặc lỗi:
   - `DlgInit()`: dùng `KeyScanExecPattern`, mỗi mẫu phải khớp **đúng 1** chỗ, bọc `__try/__except`, sai thì `g_dlgInit = -1` và trạng thái `TAT:<bước>`.
     - Mẫu A (47 byte, `GetNPCEventList_Item`): `A1 <var4> 83 C4 08 DD 9D ?4 F2 0F 2C 8D ?4 8B 90 <off4> 3A 4A 04 73 ? 0F B6 C1 69 D8 18 01 00 00 83 C3 08 03 DA`. Lấy `var` (byte 1) và `off` (byte 24). `var` phải nằm trong ảnh exe, `off` chia hết cho 4 và trong 0x10..0x2000.
     - Mẫu B (126 byte, chỗ game dựng gói): xem bảng trong brief. Khoá luôn ba ô `+0x10`, `+0x118`, `+0x11C` của danh sách và thứ tự ghi vào gói. `off` ở byte 107 phải bằng `off` của mẫu A.
   - Tách hàm thuần `DlgFindOption(const BYTE* list, int script, int opt, int* npcSvr, int* hidden)`: duyệt từ dòng 0, chỉ nhận `rec+0 == 1`, khớp **cả** script và lựa chọn, lấy dòng khớp đầu tiên như game. Không khớp trả 0.
   - Con trỏ rỗng: `NO_DLG`. Không khớp: `NO_OPT`. Mã NPC của danh sách khác mã server của `npcCid`: `NPC_KHAC` (danh sách cũ còn sót của NPC khác).
3. `KL3D_EventSend(npcCid, script, opt, hidden)` gửi đúng một gói. **Bắt buộc đủ 4 số**, thiếu hoặc không phải số nguyên thì `BADARG`, không có giá trị mặc định. Trả `"OK|svrId|script|opt|hidden"` hoặc `NOTFOUND`, `NO_SVRID`, `NO_NET`, `OFF`, `ERR`.
   - Tách hàm thuần `EvtFillFields(DWORD* pkt, int svrId, int script, int opt, int hidden)` ghi `+08 script, +0C opt, +10 svrId, +14 hidden`.
   - Cần cả `EvtReqInit` và `DlgInit` đều đạt (mẫu B là bằng chứng bố cục gói còn đúng), không thì `OFF`.
4. Test: `CORE-SIG-23` DlgInit đạt; `-24` hỏng 1 byte mẫu A thì tắt; `-25` hỏng 1 byte mẫu B thì tắt; `-26` DlgFindOption trên danh sách giả (đúng dòng, sai script, sai lựa chọn, dòng "text" trùng số, 0 dòng); `-27` EvtFillFields đúng 4 ô và không đụng ô khác; `-28` mã NPC đọc đúng từ danh sách giả.

## 3. Trồng trọt (`lua/modules/mod_ky_nang_song.lua`)

### 3.1. Hàm bọc trong `lua/kl3d_ui_helpers.lua`
- Bỏ `KL3DUI.EventRequest`.
- `KL3DUI.DlgOptionInfo(npcCid, script, opt)` trả `hidden` (số) hoặc `nil, lý do`. Chỉ gọi Core khi `NpcDialogOpen()`, vì danh sách cũ còn nằm lại sau khi hộp đóng.
- `KL3DUI.EventSend(npcCid, script, opt, hidden)` trả `ok, kết quả, trạng thái`. Thiếu `hidden` thì `false, "NO_HIDDEN"`.
- `KL3DUI.EventClick(npcCid, script, opt)`: đọc số ẩn từ hộp đang mở rồi gửi một gói. Đọc không được thì không gửi, trả lý do.

### 3.2. Học và nhớ
- `ModKyNangSong.GieoMem[khoá]`, khoá như TT-01 mục 4.1 (map, toạ độ Người Rơm, cây, som/muon).
- Ngay trước khi bấm dòng cây (mọi nhánh, kể cả `return` sớm): đọc `hidden` bằng `DlgOptionInfo` cho đúng dòng sắp bấm; điều kiện dòng: `kind == "id"`, script 714000..714999, opt 1..48. Giữ tạm trong `tt.verify.mem`. Đọc lỗi thì không nhớ, vẫn bấm như cũ.
- Mỗi lần đọc ghi log: `Trong trot: dong <script>/<opt> so an <hidden>`.
- Chỉ ghi vào `GieoMem` khi game trả lời "bắt đầu trồng". Mục nhớ: `{ script, opt, hidden, n, err, off }`, `n` là số lần thấy cùng giá trị.
- Gieo thẳng được phép khi `hidden == -1` (game coi là không có) **hoặc** `n >= 2`. Nếu lần đọc sau khác lần trước: `off = true`, log `so an doi <cũ> -> <mới>, khong gieo thang`. Như vậy không đoán số ẩn là cố định.

### 3.3. Gửi, đọc trả lời
- Đủ 5 điều kiện của TT-01 mục 4.2, thêm: khoảng cách thật <= 2,5 ô. Gọi `KL3DUI.EventSend(obj.sid, m.script, m.opt, m.hidden)`, một gói mỗi lần gieo. Lỗi: `off = true`, log một lần, đi cách cũ ngay trong nhịp đó.
- Mục 4.3 (thứ tự xét), 4.4 phần `directLo`, 4.6 của TT-01 làm đúng như đã viết. `directLo` và câu "đã được trồng" / "liên tục": nếu lần gieo thẳng chưa được đếm thì cộng `tt.count` một lần, không cộng hai.

## 4. Sư Môn (`lua/modules/mod_su_mon.lua`)
Đã tìm toàn bộ `lua/`: chỉ `ClickOption` gọi EventRequest.
- `ClickOption` gọi `ui.EventClick(npc.sid, o.script, o.opt)`; chỉ khi `o.kind == "id"`. Lỗi bất kỳ: bấm bằng `NpcClick` ngay. Không bao giờ vừa gửi gói vừa bấm trong cùng một lần.
- Đổi khoá nhớ `mem.coreEvt` thành `mem.coreEvt2` để kết quả báo nhầm của bản cũ không được dùng lại.
- `CheckEvtProbe` sau 1,5 giây:
  - Sổ Q đổi, hoặc hộp **đang mở** với nội dung khác trước và không có "Got Error": `coreEvt2 = true`.
  - Hộp đóng mà sổ Q không đổi: **chưa kết luận**, thử lại ở lần bấm sau; 3 lần liên tiếp như vậy thì `false`.
  - Hộp còn nguyên, hoặc có "Got Error": `false`, về `QuestFrameOptionClicked`.
- Không đổi `ClickWhereOptDirect`, không đưa dòng vào phó bản phái (221901, 225901...) trở lại đường Core. Không đổi luật nhận, trả, huỷ Q. Chỉ sửa chú thích dòng 10 và 2123 cho đúng nguyên nhân.

## 5. Testcase
- `t_trong_trot.lua`: TT01-01..14 đầy đủ, thêm TT02-01 số ẩn đổi thì tắt; TT02-02 số ẩn khác -1 cần thấy 2 lần giống nhau; TT02-03 Core cũ (chỉ có `KL3D_EventRequest`): 0 lần gọi hàm cũ, gieo cách cũ bình thường; TT02-04 `NO_OPT`/`NPC_KHAC`: không nhớ.
- `t_su_mon_evt.lua` (mới): gửi đúng script, lựa chọn, số ẩn; đọc lỗi thì bấm cách cũ đúng 1 lần; Core cũ thì bấm cách cũ; probe đúng 4 kết quả ở mục 4; giá trị `coreEvt = true` cũ bị bỏ qua.
- Core: mục 2.4.

## 6. Nạp và quay lại
Core chỉ nạp khi mở lại game. Giữ `KL3DAuto.Core` và `LinhNXAuto.exe` cũ trong thư mục dự phòng có ngày. `LinhNXAuto.exe` nhúng DLL và toàn bộ lua nên phải build lại.

## 7. Thử trong game (Sandy)
1. Tắt game, mở lại, bật Trồng trọt vụ Sớm. Log mỗi vụ phải có `so an`. Số ẩn -1: từ lần thứ hai ở cùng Người Rơm có `gieo thang`; số khác -1: từ lần thứ ba.
2. Đạt khi có 2 vụ gieo thẳng ra đủ 4 cây, không vụ nào gieo hai lần.
3. Sư Môn: nhận, làm, trả ít nhất 3 Q; log có `Core EventSend hoat dong`, bấm đúng dòng.
4. Gửi log nếu có `Got Error`, `so an doi` hoặc về cách cũ.
