# BRIEF cho agy: QB-12 đợt 2 + 3 (GUI mỗi tick + Core KL3D_ListMobs + Lua dùng máu quái) — changelog 45l

Đọc: `CLAUDE.md`, `SUA_LOI/2026-12-13_SPEC_QB12_TANG_TOC_DANH_PHO_BAN.md` (mục 3.1, 3.2, 3.3).
KHÔNG chạy lệnh terminal, chỉ đọc/tìm/sửa file. KHÔNG build, KHÔNG commit.
Luồng khác đang sửa cùng thư mục (XP-01/PHU-01: `gauto_adapter.lua`, `dllmain.cpp` có export mới `KL3D_BagItemRaw`, có thể cả `MainForm.cs`).
=> Đọc lại file NGAY trước mỗi lần sửa, chỉ sửa đúng chỗ (không viết lại cả file), giữ nguyên `KL3D_BagItemRaw` và dòng đăng ký của nó. KHÔNG đụng `gauto_adapter.lua`.

## Phần 1 — Core: `src/KL3DAuto.Core/dllmain.cpp`, export mới `KL3D_ListMobs()`

Kết quả RE (Claude, 13/12, trên `D:\AI\KiemLong3DFULL\BinRelease\KL3DClient.exe` bản hiện tại):
- Hàm Lua `Target:GetHPPercent` được đăng ký bằng đoạn: `C7 00 <fn> 6A 01 68 <thunk> 68 <VA chuỗi "GetHPPercent">` (bản hiện tại: fn = 0x4BC8E0, chuỗi ở 0x6026F0, đoạn đăng ký ở 0x48C04C).
- Trong fn (ở fn+0x46) có đoạn đọc máu:
  `8B 86 1C 01 00 00   83 EC 08   8B 75 08   8B 40 08   F3 0F 10 40 3C`
  = `mov eax,[esi+0x11C]` (CharacterData, trùng OFF_OBJ_CHARDATA), `mov eax,[eax+0x08]` (dữ liệu trong, trùng OFF_CHARDATA_INNER), `movss xmm0,[eax+0x3C]` (float phần trăm máu, thường 0..1).
- Client tự cập nhật => KHÔNG ghi cứng địa chỉ/offset. Dò như sau (1 lần, trong `__try`):
  1. Tìm chuỗi `"GetHPPercent\0"` (byte trước nó là 0) trong ảnh exe → VA.
  2. Quét vùng code tìm `68 <VA đó>`; với mỗi chỗ, kiểm tra 13 byte ngay trước nó là `C7 00 xx xx xx xx 6A 01 68 xx xx xx xx` → fn = dword sau `C7 00`; fn phải nằm trong ảnh exe.
  3. Trong 0xA0 byte đầu của fn tìm mẫu có mặt nạ `8B 86 ?? ?? ?? ?? 83 EC 08 8B 75 08 8B 40 ?? F3 0F 10 40 ??` (chấp nhận thêm biến thể `D9 40 ??` thay cho `F3 0F 10 40 ??`). Lấy offCharData (dword), offInner (byte), offHp (byte).
  4. Kiểm tra chéo: offCharData == OFF_OBJ_CHARDATA và offInner == OFF_CHARDATA_INNER; sai => tắt phần máu.
  Không tìm thấy / sai => hp = -1 cho mọi con, trạng thái nói rõ lý do (`HP_TAT: ...`). ListMobs vẫn trả danh sách.
- `KL3D_ListMobs()` trả 2 giá trị như ListNpcs: chuỗi và trạng thái.
  - Chuỗi: `sid,x,y,hp,flag,tên;` cho mọi `CObject_PlayerNPC` trong server map (cùng cách duyệt, cùng sid, x, y, tên như `VisitMapObj` nhánh npc; tên thay `;` `,` bằng khoảng trắng).
  - hp: đọc float f trong `__try` theo 3 offset; f trong [0, 1.001] => `(int)(f*100+0.5)`; f trong (1.001, 100.5] => `(int)(f+0.5)`; khác/NaN/lỗi đọc => -1.
  - flag = 1 nếu hp == 0, ngược lại 0 (hp = -1 => flag 0).
  - Trạng thái: `OK hp=+0x11C/+0x08/+0x3C` (in offset thực tế) hoặc lý do tắt.
  - Dùng bộ đệm riêng (không dùng chung `g_mapOut` với ListNpcs), ví dụ 32768 byte như g_mapOut; đầy thì dừng thêm.
- Đăng ký `KL3D_ListMobs` cùng chỗ với các `RegisterOne` khác. GIỮ NGUYÊN `KL3D_ListNpcs`.
- Ghi chú tiếng Việt ngắn phía trên hàm (theo kiểu các hàm khác), nêu mẫu byte và cách kiểm tra.

## Phần 2 — GUI: `src/KL3DAuto.Gui/MainForm.cs` ~4019-4023 (mục 3.3)

- Điều kiện gọi `KL3DAuto.Step` đang là `_tickCount % 3 == 0 && acc.LuaBootstrapped`.
- Đổi thành: gọi khi `acc.LuaBootstrapped` VÀ (`_tickCount % 3 == 0` HOẶC trạng thái lần trước `acc.ModuleStatus` bắt đầu bằng `"QB_"` và chứa `"_PB_DANH"`).
- Không đổi gì khác (Chế độ nhẹ vẫn nhân đôi Interval như cũ). Thêm 1 dòng ghi chú `// QB-12 (3.3): ...`.

## Phần 3 — Lua: `lua/modules/mod_q_bang.lua`

`ListMobs()` (~1085) đã có sẵn và đã đọc đúng định dạng `sid,x,y,hp,flag,tên;` — giữ. `GetMobList()` CHỈ trả 1 giá trị (đừng đổi lại).
1. `PbSwitchReason` (~1174): sau bước (b), thêm lý do **c2**: gọi `KL3D_MainTargetNpc()` (pcall), chuỗi không rỗng thì lấy sid = số trước dấu `|` đầu tiên (dùng `string.find(raw, "^(%-?%d+)|")`). Nếu sid đó khác `st.lastSid`:
   - nếu sid đó có trong `mobList`, chưa chết, không badSid, không trong skip set (`BuildMobSkipSet`) và tên không chứa "đệ tử" => coi như game đã tự chuyển mục tiêu: trả lý do `"c2"` kèm sid đó (thêm giá trị trả thứ 3 `adoptSid`).
   - ngược lại trả `"c2"` không có adoptSid (để chọn lại con gần nhất).
   (Lý do c cũ — chuỗi rỗng — giữ nguyên.)
2. Trong `Fight` nhánh `aim.pb`: nhận `local lyDo, ms, adoptSid = PbSwitchReason(...)`. Nếu `adoptSid` thì KHÔNG bấm TalkToNpc, chỉ đặt `st.lastSid = adoptSid`, `st.lastMob` = tên con đó, `st.fightAt = nowMs`, reset theo dõi HP cho sid mới, ghi log `QB doi muc tieu ly do=c2 (game tu chon) ...` và cộng thống kê như các lần đổi khác. Không có adoptSid thì chạy như hiện tại.
3. Log chẩn đoán HP (bằng chứng offset): trong phó bản, tối đa 1 lần / 10 s, nếu có `KL3D_ListMobs` và có mục tiêu chính: đọc `Target:GetHPPercent()` (pcall; `Target` có thể là bảng/đối tượng — gọi kiểu `Target:GetHPPercent()` trong `pcall(function() ... end)`), tìm hp của sid mục tiêu trong mobList, ghi: `QB-12 kiem tra HP: sid=.. core=.. target=..`. Lần đầu gọi ListMobs trong phó bản thì ghi 1 dòng trạng thái thứ 2 của `KL3D_ListMobs()` (`QB-12 ListMobs trang thai: ...`).
4. Không đổi gì ngoài phó bản. Lua 5.0.1: không `#`, `%`, `gmatch`/`match`, `select`, `...`, `s:method()`; KHÔNG đưa hàm trả nhiều giá trị thẳng vào `ipairs(...)` (lỗi đã gặp ở dòng 1938).

## Phần 4 — Tài liệu

- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm vào CUỐI mục 45l (QB-12) các dòng con "Đợt 2 (GUI)" và "Đợt 3 (Core + Lua)", ghi file:dòng, mẫu byte, cách dò, và lưu ý: phải tắt game + tắt Auto, chạy Build_Auto.bat, mở lại game thì Core mới có tác dụng.
- Không sửa README.

Cuối câu trả lời: tóm tắt file:dòng đã sửa và mục "CÂU HỎI CHO CLAUDE" nếu có chỗ không rõ.
