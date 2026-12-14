# SPEC QB-11 – Q bang đánh quái cứ bấm NPC Lương A Bà (Thạch Lâm)

> Claude chỉ phân tích, **agy viết code**. Changelog mục mới **45i (QB-11)** (sau 45h; 45f/45g giữ cho phần chưa commit ở máy E:).
> **Trạng thái: chờ Sandy duyệt** – chưa giao agy, chưa sửa code.
> Tuân thủ Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không tên `L[`,
> chuỗi không chứa dấu `\`; tìm chuỗi con dùng `string.find(s, key, 1, true)`).
> File được sửa: `lua/modules/mod_q_bang.lua` (+ `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, `KL3DUI.Version`).
> Số dòng dưới đây đã đối chiếu với main `4fb58b1` (45h).

## 1. Hiện tượng
Nhân vật ZzHàNhizZ (13/12) nhận Q bang **Công Trình 600006**: "Từ Thạch Lâm U Cốc Hiệt Nham Thạch Nhân đánh tan 9 Đại Thạch Khoái",
điểm đánh `INFOAIM 49,55`, scene 26 (Thạch Lâm). Tới bãi, Auto liên tục bấm (TalkToNpc) vào **NPC thân thiện Lương A Bà** đứng gần bãi
thay vì quái Hiệt Nham Thạch Nhân: nhân vật chạy tới NPC, mở hội thoại, đóng, rồi lặp lại; đánh quái rất chậm.

Trích `bin/logs/Auto_2026-12-13.log` (đuôi `_<tên>` sau `DANH_TRAIN` = con vừa bấm TalkToNpc):
```
11:12:26 [ZzHàNhizZ] Q bang: Q Công Trình (id 600006): Từ #WThạch Lâm U Cốc #RHiệt Nham Thạch Nhân#W #{_INFOAIM49,55,26,-1} đánh tan 9 một #YĐại Thạch Khoái#W.
11:13:09 [ZzHàNhizZ] Di map: Nhĩ Hải -> Thạch Lâm qua cong (34,279)
11:14:37 [ZzHàNhizZ] Q bang: QB_CongTrinh_DANH_XUONG_NGUA_CASTING
11:14:40 [ZzHàNhizZ] Q bang: QB_CongTrinh_DANH_TRAIN
11:14:48 [ZzHàNhizZ] Q bang: QB_CongTrinh_DANH_TRAIN_Lương A Bà
11:14:55 [ZzHàNhizZ] Q bang: QB_CongTrinh_DANH_TRAIN_Lương A Bà
11:15:02 [ZzHàNhizZ] Q bang: QB_CongTrinh_DANH_TRAIN_Lương A Bà
11:15:08 [ZzHàNhizZ] Q bang: QB_CongTrinh_DANH_TRAIN_Hiệt Nham Thạch Nhân
11:15:15 [ZzHàNhizZ] Q bang: QB_CongTrinh_DANH_TRAIN_Lương A Bà
...
11:17:13 → 11:17:54  7 lần liền chỉ bấm Lương A Bà
...      tới 11:20:27 vẫn lặp; ~60% lượt bấm vào Lương A Bà
```
`gauto_specs_data.lua` không có mục nào về Lương A Bà / Hiệt Nham (chỉ có cổng Thạch Lâm).

## 2. Nguyên nhân gốc
1. `Fight()` – `lua/modules/mod_q_bang.lua:1098-1145`. Khi `FightStep` trả `TRAIN` (dòng 1126-1141), mỗi 2 s lấy
   `FindNearestMob(px, py, bk) or FindNearestMob(aim.x, aim.y, bk)` (dòng 1132) rồi `Player:TalkToNpc(npc.sid)` (dòng 1135).
2. `FindNearestMob` – dòng 1083-1096 – chọn **con gần nhất bất kỳ** trong `ListNpcs()`, chỉ bỏ:
   pet của mình + `PB_SKIP_NAMES` (`BuildMobSkipSet`, dòng 1076-1080; `PB_SKIP_NAMES` dòng 1740-1743 chỉ có "KiếmKhách Bang Chúng")
   + tên chứa "đệ tử".
3. `KL3D_ListNpcs` của Core (`src/KL3DAuto.Core/dllmain.cpp:1218`, `VisitMapObj` 1246-1258) trả mọi `CObject_PlayerNPC`
   (NPC + quái), **không có cờ thù địch** ⇒ Lương A Bà được coi là quái.
4. Tên quái đích có sẵn trong nội dung Q (`#RHiệt Nham Thạch Nhân#W`) nhưng **không dùng**: `ParseAim` (dòng 188-192) chỉ lấy
   x, y, scene; `H.CongTrinh` gọi `Fight(aim, nowMs)` ở dòng 1503 không có tên.
5. Không có cơ chế loại con bấm nhầm: TalkToNpc vào NPC ⇒ hội thoại mở ⇒ dòng 1139 `NpcClose()` ⇒ 2 s sau Lương A Bà vẫn gần nhất ⇒ lặp vô hạn.

Cùng nhánh "Từ … đánh" nên các chữ khác cũng dính: NghienCuu (1473), PhatTrien (1514), KhuyechTruong (1526), KyThuat (1537), ThuongNghiep (1557).

## 3. Sửa

### 3a. Gắn tên quái vào `aim` – dòng 2551
Ngay sau `local aim = ParseAim(m.memo)` (dòng 2551):
```lua
if aim then
    local nm = Between(m.memo, "#R", "#W")   -- Between đã có ở dòng 193
    if nm and nm ~= "" and string.len(nm) <= 40 then aim.name = nm end
end
```
- Kiểm tra `Between` tồn tại (dòng 193, định nghĩa trước 2551 – OK).
- Rỗng hoặc dài > 40 ký tự (bắt nhầm cả câu) ⇒ để `aim.name = nil` (giữ hành vi cũ).

### 3b. `FindNearestMob` nhận tham số `want` – dòng 1083-1096
```lua
local function FindNearestMob(x, y, r, want)
    local skip = BuildMobSkipSet()
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local wantKey = (want and want ~= "") and U().GL(want) or nil
    local best, bd = nil, (tonumber(r) or 15) + 0.001
    for _, n in ipairs(ListNpcs()) do
        local lowN = U().GL(n.name)
        local isDetu = (detuKey ~= "" and string.find(lowN, detuKey, 1, true) ~= nil)
        local okName = (wantKey == nil) or (string.find(lowN, wantKey, 1, true) ~= nil)
        if okName and not skip[n.name] and not isDetu then
            local d = U().Dist(x, y, n.x, n.y)
            if d < bd then bd = d best = n end
        end
    end
    return best
end
```
- So khớp **CHỨA** (`string.find(..., 1, true)`) để chịu được khoảng trắng/tiền tố danh hiệu.
- Có `want` mà không thấy con nào đúng tên ⇒ trả `nil` ⇒ đứng chờ quái hồi, **không bấm NPC khác**.
- Không có `want` (phó bản: dòng 1601, 1666-1667, 2046, 2107 gọi `Fight` không tên) ⇒ như cũ.
- `PbMobsNear` (1747+) không đổi.

### 3c. Truyền `aim.name` – dòng 1132
```lua
local npc = FindNearestMob(px, py, bk, aim.name) or FindNearestMob(aim.x, aim.y, bk, aim.name)
```

### 3d. Tự loại NPC bấm nhầm (`st.lastMob` / `st.badMob`)
Trong `Fight()` khối `if out == "TRAIN"` (dòng 1126-1141):
- Đầu khối (trước khi chọn mục tiêu mới): nếu `st.lastMob` và `U().NpcDialogOpen()` ⇒ con vừa bấm là NPC nói chuyện được:
  ```lua
  st.badMob = st.badMob or {}
  if not st.badMob[st.lastMob] then
      st.badMob[st.lastMob] = true
      Log("Q bang: bỏ NPC (không phải quái): ", tostring(st.lastMob))
  end
  st.lastMob = nil
  ```
- Sau `Player:TalkToNpc(npc.sid)` (dòng 1135): `st.lastMob = npc.name`.
- **Lưu ý**: dòng 1139 hiện gọi `NpcClose()` ngay cùng lượt; hội thoại chỉ mở khi nhân vật chạy tới NPC (lượt sau), nên kiểm tra
  `NpcDialogOpen()` phải đặt **trước** `NpcClose()` của lượt kế tiếp (đầu khối như trên), không đặt sau TalkToNpc cùng lượt.
- `BuildMobSkipSet` (dòng 1076-1080) thêm trước `return skip`:
  ```lua
  for k in pairs(ModQBang.State.badMob or {}) do skip[k] = true end
  ```
- Xoá khi đổi Q – dòng 2524 (cạnh `st.aimTalk = 0`): thêm `st.badMob = nil st.lastMob = nil`.
- Khi Reset/Bắt đầu (MEM-01): `ModQBang.Reset()` (2311) đặt `State = {}` và `ModQBang.ResetTam()` (2316-2325) dựng lại State chỉ
  giữ `out, outLyDo, huyAt, cityScene, citySpawn` ⇒ `badMob/lastMob` **tự mất**, không được thêm vào danh sách giữ lại.

### 3e. Để sau (không làm trong 45i)
Cho `VisitMapObj` (`dllmain.cpp:1257`) trả thêm cờ thù địch/phe của `CObject_PlayerNPC` (`sid,x,y,tên,flag`) để Lua lọc thẳng NPC
thân thiện, theo nguyên tắc ưu tiên tiêm DLL. Cần dò offset phe trong game trước.

**Lý do 45i làm ở Lua (quy tắc 1 CLAUDE.md):** Core hiện chưa có hàm/offset đọc phe – thù địch của `CObject_PlayerNPC`;
việc chọn mục tiêu vẫn dùng dữ liệu Core (`KL3D_ListNpcs`) và hàm game `Player:TalkToNpc`, Lua chỉ thêm bước lọc theo tên quái
trong nội dung Q. Khi Core có cờ thù địch (3e) thì thay bước lọc tên này bằng cờ đó.

## 4. Test trong game
1. Q Công Trình 600006 (Thạch Lâm 49,55): log chỉ còn `QB_CongTrinh_DANH_TRAIN_Hiệt Nham Thạch Nhân`, **không** còn `_Lương A Bà`.
2. Đánh hết quái quanh bãi: Auto đứng chờ (`QB_CongTrinh_DANH_TRAIN` không đuôi), không chạy tới NPC.
3. Phó bản Công địa / Khoáng trường (Fight không tên): đánh như 45h; nếu lỡ bấm NPC thì có log `Q bang: bỏ NPC (không phải quái): …` **đúng một lần** rồi không bấm lại.
4. Đổi sang Q khác: `badMob` được xoá (NPC đã bỏ ở Q trước lại được xét bình thường).
5. Bấm Dừng/Bắt đầu: không còn `badMob` cũ.

## 5. Changelog
Ghi `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` mục **45i. [QB-11] Q bang đánh quái bấm nhầm NPC thân thiện (Lương A Bà, Thạch Lâm): lọc theo
tên quái `#R..#W` trong Q + tự loại NPC bấm nhầm** (`SUA_LOI/2026-12-13_SPEC_QB11_BAM_NHAM_NPC_KHI_DANH_QUAI.md`, 13/12/2026), tăng `KL3DUI.Version`.
