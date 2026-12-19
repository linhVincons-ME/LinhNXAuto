# SM-02: Q Sư Môn bản chính thức (19/12/2026)

Yêu cầu (Sandy, 19/12 15:20): "Rà lại toàn bộ Q sư môn, hiện vẫn là beta, cần thành bản chính thức, từ nhận Q, di chuyển..., tham khảo chính xác iAuto rồi sửa code."

Nguồn đối chiếu:
- Code hiện tại: `lua/modules/mod_su_mon.lua` (SM-1 demo 06/12, 230 dòng), `lua/modules/kl_quest.lua`, `MainForm.cs` (`_cboxQSM`, dòng ~1103, ~5120).
- iAuto: `Class106.method_428()` (dòng 32649-33360), bảng phái `dictionary_2` (dòng 41895), `method_432` (nhận NPC giao Q), `Class512.method_39/50/53`.
- Server TLBB gốc (Kiếm Long dùng chung ID, đã kiểm chứng 15/12): `Public/Data/Script/event/shimen/event_shimen_*.lua` (229000-229008), `event/<phai>/shimen_0901.lua` (phó bản phái), `event/xunhuan/Mission_Necessary.lua` (500501). Toạ độ NPC giao Q trong server TRÙNG bảng `ModSuMon.GIVER` hiện tại (VD Mãnh Long 96,87 sc15; Tuệ Phương 96,82 sc9) nên dữ liệu server dùng được cho Kiếm Long.

## 1. Code hiện tại thiếu gì

| Bước | SM-1 demo đang làm | Vấn đề |
|---|---|---|
| Nhận Q | Bấm dòng có chữ "sư môn"/"nhiệm vụ", Nhận | Đoán theo chữ. Không nhận ra lời từ chối của server: "1 ngày chỉ làm 60 lần", "trong 15 phút không thể nhận" → tính là nhận hụt, 2 lần là dừng. |
| Nhận diện Q | Nhớ mã Q mới xuất hiện trong sổ | Mất khi reset bộ nhớ tạm; không tìm lại Q đang có sẵn (VD bật Auto khi đã có Q). |
| Loại Q | Chỉ phân "đánh" (theo chữ) hoặc "nói với NPC ở điểm" | Không có: tìm vật/mua, thu thập 5 món, dùng vật phẩm tại vùng, phó bản phái, bắt thú, đưa thư cho NPC không có toạ độ đúng. |
| Trả Q | Bấm dòng tên Q, Continue, Complete | Không xử lý Q phải đặt pet/vật phẩm vào khung trả (bắt thú, trang bị). |
| Dừng | Dừng hẳn khi gặp bất cứ gì lạ | Không có hủy Q có điều kiện như iAuto, không có giới hạn vòng/ngày. |

## 2. iAuto làm thế nào (method_428)

1. Đọc sổ Q mỗi lượt: dòng tên dài 15 ký tự "Nhiệm vụ Sư Môn", `Variable(i,0)==1` → "Xong" (có "Huyền Vũ Đảo" trong memo → "XongPet"); không có dòng → "Chua".
2. **Chua**: đi tới NPC giao Q của phái (`dictionary_2`: phái → x,y,scene, trùng `ModSuMon.GIVER`), chọn NPC có danh hiệu chứa "nguoigiaonhiemvu"/"quest"/"congbonhiemvu", nói chuyện, bấm dòng bắt đầu "nhiemvusumon"/"missionofclass".
3. **Xong**: về NPC giao Q, bấm dòng "nhiemvusumon"; Q pet: `Exchange:AddPet(chỉ số pet trùng tên)` rồi `MissionReply_Accept_Clicked()`. Đếm vòng `int_41`, có cờ dừng sau 5 vòng (cờ server, không phải ô GUI).
4. **Phân loại theo memo**:
   - "tìm và thu thập" / "điểm nhắc nhở màu vàng" → **TimDo**: trong map phái, tìm đối tượng có tên đúng (đổi "Châu Báu Bị Mất"→"Tiểu bạch hầu"…), lại gần ≤3, bấm (mã 106), 15 s không được thì bỏ đối tượng đó; không thấy thì đi lung tung trong map.
   - "có thể dùng kỹ năng" → **NhiemVuKho**: về NPC, bấm "đồng môn tương trợ" (cấp ≥150) hoặc hủy Q.
   - Có `INFOAIM x,y,scene` → **DaNhanSuMon**: tới điểm (≤3 ô; ≤10 ô ở scene 112/201). Toạ độ đặc biệt: `#{GGSM_160624_10}`→(96,52), `#{THSM_190727_1}`→(160,51). Điểm (183,231,0) → hủy Q.
   - "có thể mua tại" và tiền < 10.000 → hủy Q. Cờ bỏ Q Huyền Vũ Đảo (scene 112) → hủy Q.
5. **Tại điểm**: "có thể mua tại" → nói NPC bán (tên có trong memo), mở shop, `NpcShop:BulkBuyItem(id,1)` món trùng tên. "PhuBan" → nói NPC, bấm dòng script 8898/888 hoặc dòng loại 10, `QuestFrameAcceptClicked`. Luôn bấm các dòng loại 10 + Accept. "đã lâu không gặp" (đưa thư) → nói NPC trùng tên trong memo, bấm "nhiệm vụ sư môn". Còn lại: nói NPC trùng tên, bấm script 8898. Scene 112/201: đánh mục tiêu trùng tên (kỹ năng 1). "tưới nước"/"công cụ vẽ vật thực" → dùng vật phẩm Q trong túi (TaskTools*).
6. Hủy Q: `DataPool:Mission_Abnegate_Popup` + `MessageBox_Self_OK_Clicked`.

## 3. Luật server (event_shimen_*.lua) — chính xác hơn đọc chữ

- Mỗi phái 1 script + 1 mã nhiệm vụ. Sổ Q: `GetPlayerMission_Display(i,7)` = script id.

| Phái (MEMPAI) | Map | Script | Mission | NPC giao | Phó bản: NPC (x,z) / script | Vật phẩm dùng tại vùng | 3 món thu thập |
|---|---|---|---|---|---|---|---|
| Thiếu Lâm 0 | 9 | 229000 | 1060 | 96,82 | 61,61 / 220901 | 40002124 | 40002125-127 |
| Minh Giáo 1 | 11 | 229001 | 1070 | 98,105 | 89,56 / 222901 | 40003011 | 40003016-018 |
| Cái Bang 2 | 10 | 229008 | 1065 | 92,77 | 41,144 / 221901 | 40003003 | 40003008-010 |
| Võ Đang 3 | 12 | 229002 | 1075 | 78,95 | 58,73 / 223901 | 40003019 | 40003021-023 |
| Nga My 4 | 15 | 229003 | 1090 | 96,87 | 96,73 / 226901 | 40003030 | 40003031-033 |
| Tinh Túc 5 | 16 | 229007 | 1095 | 96,93 | 128,78 / 227901 | 40003034 | 40003035-037 |
| Thiên Long 6 | 13 | 229004 | 1080 | 96,89 | 35,86 / 224901 | 40003024 | 40003000-002 |
| Thiên Sơn 7 | 17 | 229006 | 1100 | 95,61 | 99,45 / 228901 | 40003038..041 (mỗi vùng 1 món) | 40003042-044 |
| Tiêu Dao 8 | 14 | 229005 | 1085 | 119,152 | 62,68 / 225901 | 40003026 | 40003027-029 |

- Biến Q: `Variable(i,0)` = xong (1); **`Variable(i,1)` = loại Q**: 1 Tìm vật, 2 Đưa thư, 3 Dùng vật phẩm tại vùng, 4 Phó bản phái, 5 Bắt thú, 6 Thu thập 5 món, 7 Khai quang (đưa đồ cho NPC kỹ năng sống), 8 Phó bản phái khác, 9 Diệt quái. Tham số: loại 1 `Variable(i,5)` = mã món cần; loại 2 `Variable(i,5)` = mã NPC nhận, `Variable(i,7)` = mã thư; loại 3 `Variable(i,2)` = số thứ tự vùng (1-4); loại 5 `Variable(i,5)` = mã thú (petDataId); loại 6 `Variable(i,6)` = mã món (cần 5).
- Vùng dùng vật phẩm (loại 3) = hình chữ nhật [x1,z1]-[x2,z2] trong map phái; dùng vật phẩm ở trong vùng là xong (server chỉ kiểm vị trí). Bảng 4 vùng × 9 phái ở mục 6.
- Phó bản phái (loại 4): nói với NPC phó bản, bấm dòng loại 10 của script phó bản, bấm Nhận → **server đánh dấu Q sư môn xong ngay lúc nhận** (`SetFubenMissionSucc`) và đưa người chơi vào phó bản. Không cần đánh. Sau đó hủy Q phó bản (script 22x901) → server đưa về map phái (97,74 với Nga My).
- Đưa thư (loại 2): tới NPC nhận, bấm dòng có script = script sư môn (loại 4) → server lấy thư, đánh dấu xong.
- Bắt thú (loại 5) và Tìm vật là trang bị không trắng: lúc trả, server mở khung trả Q (MissionReply) đòi đặt pet / món.
- Giới hạn: 60 Q/ngày ("Nhiệm vụ sư môn 1 ngày chỉ có thể làm 60 lần"). Hủy Q → vòng về 0 và **không nhận được Q mới trong cùng khung 15 phút** ("Trong 15 phút, các hạ không thể nhận nhiệm vụ mới!"). 20 vòng đầu mỗi ngày được nhân đôi kinh nghiệm.
- Tỉ lệ loại Q theo cấp: cấp < 40 chủ yếu Đưa thư / Dùng vật phẩm / Thu thập; cấp ≥ 40 chủ yếu Tìm vật (30-40%) và **Bắt thú (40-57%)**. Hủy Q bắt thú mỗi lần sẽ mất vòng và chờ 15 phút, nên phải có đường bắt thú thật.

## 4. Thiết kế SM-02

### 4.1 Quy tắc chung
- Giữ Lua 5.0.1, cấu hình theo nhân vật, ô GUI mới thêm CUỐI nhóm cha.
- Ưu tiên Core.dll (quy tắc 1): hủy Q = `KL3DUI.MissionAbandon(script)` (đã dùng thật ở Q bang/BTĐ). Bấm dòng NPC: thử `KL3DUI.EventRequest(npc.sid, script, opt)` **chỉ khi** đã kiểm thấy chạy (ghi cờ `ModSuMon.Mem.coreEvt = true/false` sau lần đầu: gửi xong 1,5 s mà hộp thoại không đổi / sổ Q không đổi thì coi như không chạy, log 1 lần, từ đó dùng `QuestFrameOptionClicked`). Nhận/Tiếp/Trả: giữ `QuestFrameAcceptClicked` / `QuestFrameMissionContinue` / `QuestFrameMissionComplete` (Core `MissionAccept/Submit` chưa từng chạy thật; ghi rõ lý do trong changelog). Mua: dùng chung hàm mua shop của Q bang (Core `KL3D_ShopBuy`).
- Mọi dòng log có tiền tố `Sư Môn:`; mỗi Q mới log 1 dòng `[SM] Q mới loại=<n> script=<s> v2=<> v5=<> v6=<> v7=<> memo=<memo>` để chỉnh tiếp từ log thật.

### 4.2 Tìm Q đang có (thay `ModSuMon.Mem.misId`)
`FindSM(list)`: dòng có `m.id == SCRIPT[phái]`; dự phòng dòng có `m.id` trong 229000..229008; dự phòng nữa tên đúng "Nhiệm vụ Sư Môn" (so `GL`). Thêm vào `KLQuest.ReadMissions` các trường `v1, v2, v5, v6, v7` (đọc `Variable(i,n)` trong pcall, mặc định -1). Không cần nhớ mã Q qua lần nạp nữa.

### 4.3 Nhận Q
1. Tới `GIVER[sect]` (giữ bảng hiện tại). Mở hội thoại.
2. Bấm dòng có `o.script == SCRIPT[sect]` (ưu tiên), dự phòng từ khoá cũ. Không có: đọc nội dung hộp thoại (dùng `ModQBang._ReadQuestWindowText` hoặc chữ của dòng) và hệ thống tin gần nhất (`KL3DUI.HasRecentSysMsg`):
   - chứa "60 lần" → `Stop("HET_LUOT_NGAY")` (thông báo đã đủ 60 Q hôm nay; không tính lỗi).
   - chứa "15 phút" → chờ: trạng thái `SM_CHO_15_PHUT`, thử lại mỗi 60 s, tối đa 16 phút rồi mới tính 1 lần hụt.
   - khác → như cũ (log các dòng, dừng sau 2 lần).
3. Hộp nhận Q → `QuestFrameAcceptClicked`, đóng hộp. Q mới xuất hiện → log dòng `[SM] Q mới…`, `st.rounds` giữ nguyên tới khi trả.
4. Đủ số vòng đặt trên GUI (`C.SoVong` > 0) → `Stop("DU_VONG")`. Đếm vòng/ngày lưu trong `ModSuMon.Mem` kèm ngày (`os.date("%Y%m%d")` nếu có, không có thì không đếm theo ngày).

### 4.4 Làm Q theo loại (`Variable(i,1)`)
Nếu `v1` đọc không được (≤0) thì đoán loại bằng từ khoá memo như iAuto (mục 2.4) rồi đi tiếp cùng nhánh.

| Loại | Làm |
|---|---|
| 1 Tìm vật | Mã món `v5`. Có trong túi (`ModQBang._FindItemAllBags(v5)`) → chờ server bật xong (tối đa 4 s) → Trả. Không có: memo có "có thể mua tại"/"mua tại" + `_INFOAIM` → tới đó, mở shop của NPC (dòng "mua"/"cửa hàng"/"buôn bán"), mua 1 món trùng tên qua hàm mua chung của Q bang. Ô "Tự mua" tắt, hoặc tiền < `C.TienToiThieu` (mặc định 10.000 như iAuto), hoặc không có chỗ mua → hủy Q nếu ô "Hủy Q không làm được" bật, không thì `Stop("TIM_VAT_<lý do>")` và log tên món + nơi bán. |
| 2 Đưa thư | Lấy các `_INFOAIM` trong memo, bỏ điểm của NPC chuyển cảnh (tên trong `C.SKIP_AIM_NPC` = {"Dương Tứ Nương" và NPC "Nhắc nhở" tương tự}, và điểm có tên NPC giao Q). Tới điểm còn lại, nói NPC trùng tên, bấm dòng `script == SCRIPT[sect]` (dự phòng: dòng chứa tên Q / "sư môn"). `v0` thành 1 → Trả. Không có điểm → log memo, hủy/dừng như loại 1. |
| 3 Dùng vật phẩm tại vùng | Vùng = `AREA[sect][v2]` (mục 6; Thiên Sơn: chọn vùng theo món đang có trong túi). Đi tới tâm vùng (scene = map phái), đứng yên, xuống ngựa, dùng món `DDYD_ITEM[sect]` (`ModQBang._FindItemAllBags` + `KL3DUI.ActivateBagItem`). Chờ 3 s, `v0`=1 → Trả. Không có món trong túi → hủy Q (món do server phát lúc nhận, mất là không làm được). |
| 4 Phó bản phái | Tới `FUBEN[sect]` (x,z, map phái), mở hội thoại, bấm dòng `o.t == 10` (hoặc `o.script == FB_SCRIPT[sect]`), `QuestFrameAcceptClicked`. Chờ `v0`=1 (tối đa 8 s). Sau đó nếu sổ có Q `FB_SCRIPT[sect]` → `MissionAbandon(FB_SCRIPT[sect])`, chờ về lại map phái (tối đa 20 s; không về thì log scene hiện tại). → Trả. |
| 5 Bắt thú | Đã có thú (`Pet:GetPetList_Appoint` / tên trong `KL3DUI.MyPetNames()` trùng tên thú trong memo, hoặc `v0`=1) → Trả bằng khung trả (4.5). Chưa có: ô "Bắt thú" tắt (mặc định) → hủy Q như iAuto (cờ bỏ Q Huyền Vũ Đảo); bật → đi bắt: tới Vân Hàm Nhi (183,155, scene 0), bấm dòng có "Huyền Vũ" → vào scene 112; tìm quái tên = tên thú (`KL3DUI.NpcFind(tên, x,y, 40)` / `KL3D_ListMobs`), lại gần ≤3, xuống ngựa, chọn mục tiêu rồi dùng kỹ năng bắt thú DefineID 1 (iAuto `method_378(1, id)`) qua `KL3DUI.FindAndCastSkill(nil, 1, true, now)`; chờ 6 s; đổi con khác sau 3 lần hụt; không thấy con nào thì đi vòng các điểm của scene. Ô pet đầy → `Stop("PET_DAY")`. Bắt được (`v0`=1) → về NPC phái. **Nhánh bắt thú đánh dấu (thử nghiệm) trong log, cần chạy thật để xác nhận kỹ năng 1 và dòng Vân Hàm Nhi.** |
| 6 Thu thập 5 món | Mã món `v6`. Đếm trong túi (cộng dồn) ≥5 hoặc `v0`=1 → Trả. Chưa đủ: trong map phái đánh quái có tên trong memo (chữ `#R…#W` đứng sau tên món `#Y…#W`; Nga My theo iAuto: Trang sức → "con khỉ đen", Tế phẩm → "con khỉ vàng", Châu báu → "con khỉ trắng"), bằng `KLQuest.Fight` với `targetName`, nhặt bọc bật. Không có tên quái → đánh quanh các điểm vàng (điểm `_INFOAIM` trong memo nếu có, không thì tâm 4 vùng của mục 6). 20 phút không tăng món → hủy/dừng. |
| 7 Khai quang | Tới NPC theo `_INFOAIM` trong memo, bấm dòng `script == SCRIPT[sect]`, đưa món (nếu hiện khung trả thì làm như 4.5). |
| 8 Phó bản phái khác | Như loại 4 nhưng NPC lấy từ memo (`_INFOAIM`, đối chiếu bảng FUBEN 9 phái để biết script phó bản cần hủy sau). |
| 9 Diệt quái | Giữ cách cũ: `KLQuest.Fight` quanh `_INFOAIM`, mục tiêu `#R…#W`. |

Hủy Q (`AbandonSM(lý do)`): `KL3DUI.MissionAbandon(m.id)`, dự phòng `Mission_Abnegate_Popup` + `MessageBox_Self_OK_Clicked`; log lý do; sau đó trạng thái chờ 15 phút như 4.3 (không coi là lỗi). Q thất bại (`m.fail`) → hủy rồi nhận lại (không dừng như SM-1).

### 4.5 Trả Q
1. Về `GIVER[sect]`, mở hội thoại, bấm dòng `script == SCRIPT[sect]` (dự phòng tên Q).
2. `QuestFrameMissionContinue(1)` → `QuestFrameMissionComplete(0)` như cũ.
3. Nếu khung `MissionReply_Env` hiện (Q pet / trang bị): Q pet → tìm chỉ số pet có tên trùng tên thú trong memo (`Pet:GetPetList_Appoint(i)`, `Pet:GetName(i)`), `Exchange:AddPet(i)`, chờ 1 s, `MissionReply_Accept_Clicked()` (đúng iAuto). Q trang bị: log "cần đặt trang bị bằng tay" rồi `Stop("TRA_CAN_DAT_DO")`.
4. Sổ Q không còn Q sư môn → `st.rounds = st.rounds + 1`, log "trả Q xong, vòng N (loại …)". Còn Q sau 3 lần thử → log các dòng hội thoại, dừng.

### 4.6 GUI (MainForm.cs)
Hàng `_cboxQSM`: đổi chữ "Quest Sư Môn (demo)" → "Quest Sư Môn". Thêm dòng 2 (như BTĐ: `Parent.Height = 48`, `y += 24`), các ô thêm CUỐI nhóm cha:
- `_numSMSoVong` (0-60, mặc định 0 = tới khi game báo hết 60): "SM: [ ] vòng".
- `_cboxSMTuMua` "Tự mua đồ" (mặc định bật).
- `_cboxSMBatThu` "Bắt thú (thử)" (mặc định tắt → Q bắt thú sẽ hủy).
- `_cboxSMHuy` "Hủy Q không làm được" (mặc định bật).
Tooltip từng ô. Cấu hình theo nhân vật: `QSMSoVong`, `QSMTuMua`, `QSMBatThu`, `QSMHuy` trong `AccountRuntimeConfig` + 2 chỗ dựng cfg (UI / hồ sơ, mặc định như trên). Đẩy xuống Lua cùng chỗ dòng ~5120: `c.SoVong`, `c.TuMua`, `c.BatThu`, `c.Huy`. Tooltip `_cboxQSM` viết lại theo luồng mới. `StopQuestBox` giữ cho `SM_DUNG_*`; riêng `SM_DUNG_HET_LUOT_NGAY` và `SM_DUNG_DU_VONG` log là "xong ngày", không báo lỗi.

## 5. Phạm vi file
- `lua/modules/mod_su_mon.lua`: viết lại (SM-02), giữ tên `ModSuMon.Step/Reset/Config`, tiền tố trạng thái `SM_`.
- `lua/modules/kl_quest.lua`: thêm `v1,v2,v5,v6,v7` vào `ReadMissions` (không đổi trường cũ), thêm `KLQuest.AllAims(memo)` trả mọi `_INFOAIM` `{x,y,scene,name}`.
- `lua/modules/mod_q_bang.lua`: chỉ thêm bí danh công khai cho hàm mua shop đang dùng (`ModQBang._BuyBooth = BuyBooth` và nếu cần `_BoothOpen`), KHÔNG đổi hành vi Q bang.
- `src/KL3DAuto.Gui/MainForm.cs`: mục 4.6.
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: mục mới cuối file "46p. [SM-02] Q Sư Môn bản chính thức" (số tạm).
- KHÔNG sửa Core lần này (đủ hàm: MissionAbandon, EventRequest, ShopBuy, ListMobs, BagItemParam).

## 6. Bảng dữ liệu cho mod_su_mon.lua (từ server)

```lua
-- [mã MEMPAI] = { sc = map phái, script, mission, fb = {x,z,script}, item = món loại 3, sj = {3 món loại 6}, area = {{x1,z1,x2,z2},...} }
ModSuMon.SECT = {
  [0] = { sc = 9,  script = 229000, mission = 1060, fb = { 61, 61, 220901 }, item = 40002124, sj = { 40002125, 40002126, 40002127 },
          area = { {84,64,108,86}, {122,132,146,159}, {89,110,102,137}, {54,52,83,71} } },
  [1] = { sc = 11, script = 229001, mission = 1070, fb = { 89, 56, 222901 }, item = 40003011, sj = { 40003016, 40003017, 40003018 },
          area = { {32,32,66,64}, {129,130,147,148}, {32,130,66,160}, {128,32,160,64} } },
  [2] = { sc = 10, script = 229008, mission = 1065, fb = { 41, 144, 221901 }, item = 40003003, sj = { 40003008, 40003009, 40003010 },
          area = { {33,141,48,156}, {124,106,137,115}, {41,32,53,42}, {48,83,62,93} } },
  [3] = { sc = 12, script = 229002, mission = 1075, fb = { 58, 73, 223901 }, item = 40003019, sj = { 40003021, 40003022, 40003023 },
          area = { {72,39,100,65}, {36,170,52,190}, {70,127,86,149}, {42,64,50,89} } },
  [4] = { sc = 15, script = 229003, mission = 1090, fb = { 96, 73, 226901 }, item = 40003030, sj = { 40003031, 40003032, 40003033 },
          area = { {39,32,57,46}, {134,33,157,54}, {32,139,46,160}, {132,148,160,160} } },
  [5] = { sc = 16, script = 229007, mission = 1095, fb = { 128, 78, 227901 }, item = 40003034, sj = { 40003035, 40003036, 40003037 },
          area = { {88,50,103,60}, {82,94,94,102}, {98,94,110,102}, {119,69,132,79} } },
  [6] = { sc = 13, script = 229004, mission = 1080, fb = { 35, 86, 224901 }, item = 40003024, sj = { 40003000, 40003001, 40003002 },
          area = { {54,87,75,99}, {81,82,90,88}, {101,81,110,88}, {120,85,140,100} } },
  [7] = { sc = 17, script = 229006, mission = 1100, fb = { 99, 45, 228901 }, item = 40003038, items = { 40003038, 40003039, 40003040, 40003041 },
          sj = { 40003042, 40003043, 40003044 },
          area = { {54,31,67,45}, {70,57,77,69}, {117,85,130,96}, {123,46,135,57} } },
  [8] = { sc = 14, script = 229005, mission = 1085, fb = { 62, 68, 225901 }, item = 40003026, sj = { 40003027, 40003028, 40003029 },
          area = { {39,140,60,160}, {135,142,162,157}, {37,46,59,66}, {135,52,150,64} } },
}
```
Mã MEMPAI theo `KLQuest.MENPAI_MAP` hiện có (0 TL, 1 MG, 2 CB, 3 VĐ, 4 NM, 5 TT, 6 TLong, 7 TS, 8 TD). Kiểm: `SECT[mp].sc == KLQuest.MENPAI_MAP[mp]` cho cả 9 phái.

## 7. Kiểm tra
- Biên dịch Lua 5.0 (lua50 trên cloud hoặc LuaPlus.dll của game), soát không dùng `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, backslash.
- Build GUI (`Build_Auto.bat`, cần đóng Auto).
- Chạy thật (Sandy): bật Quest Sư Môn cho 1 nhân vật, gửi log `[SM] Q mới…` của mỗi loại gặp được. Chưa xác nhận trong game: Core EventRequest, kỹ năng bắt thú 1, dòng Vân Hàm Nhi, tên quái thu thập ngoài Nga My, khung MissionReply.
