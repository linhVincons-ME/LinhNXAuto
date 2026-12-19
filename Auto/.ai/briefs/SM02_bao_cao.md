# Báo cáo SM-02: Q Sư Môn bản chính thức (46p)

Đã đọc `CLAUDE.md`, `SUA_LOI/2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md` và các file liên quan. **Không chạy lệnh terminal**, **không sửa Core**, **không đụng `bin/`**, **không commit**.

## 1. Từng mục spec đã làm (file + dòng)

### `lua/modules/kl_quest.lua`
- **4.2 — `KLQuest.ReadMissions` thêm `v1, v2, v5, v6, v7`** (`kl_quest.lua:44-67`): đọc `DataPool:GetPlayerMission_Variable(i, n)` trong `pcall`, mặc định `-1`; giữ nguyên các trường cũ (`idx, name, memo, id, done, fail`).
- **5 — `KLQuest.AllAims(memo)`** (`kl_quest.lua:90-113`): trả mọi `_INFOAIM` dạng `{ { x, y, scene, name }, ... }` bằng vòng lặp `string.find` với vị trí bắt đầu (không dùng `gmatch`).

### `lua/modules/mod_q_bang.lua`
- **5 — Chỉ thêm bí danh công khai** (không đổi hành vi Q bang):
  - `ModQBang._BuyBooth = BuyBooth` (`mod_q_bang.lua:2076`)
  - `ModQBang._BoothOpen = BoothOpen` (`mod_q_bang.lua:2091`)

### `lua/modules/mod_su_mon.lua` (viết lại SM-02, 1369 dòng)
- **Cấu hình / giữ giao diện cũ** (`mod_su_mon.lua:17-40, 65-79, 129-140`):
  - Giữ `ModSuMon.Config/State/Mem/Step/Reset/GIVER/ACCEPT_KEYS/FIGHT_KEYS`.
  - Cập nhật `ModSuMon.VER = "SM-02 (19/12)"`.
  - Tiền tố trạng thái `SM_`, `Stop()` trả `SM_DUNG_<lý do>`.
  - Thêm `C.SoVong = 0`, `C.TuMua = true`, `C.BatThu = false`, `C.Huy = true`, `C.TienToiThieu = 10000`, `C.SKIP_AIM_NPC = { "Dương Tứ Nương", "Nhắc nhở" }`.
- **Mục 6 — Bảng `ModSuMon.SECT`** (`mod_su_mon.lua:43-63, 81-84`): dán nguyên bảng 9 phái từ spec và dựng bảng tra ngược `SECT_BY_SC` theo map ID (khớp 9/9 với `KLQuest.MENPAI_MAP`).
- **4.1 — Quy tắc chung & Core.dll**:
  - Hủy Q ưu tiên `KL3DUI.MissionAbandon(m.id)`, dự phòng `Mission_Abnegate_Popup` + `MessageBox_Self_OK_Clicked` (`mod_su_mon.lua:509-528`).
  - Bấm dòng NPC thử `KL3DUI.EventRequest(npc.sid, o.script, o.opt)` lần đầu (`ClickOption` & `CheckEvtProbe`, `mod_su_mon.lua:222-262`), lưu kết quả `ModSuMon.Mem.coreEvt = true/false`, sau 1,5 s không đổi hộp thoại/sổ Q thì chuyển sang `QuestFrameOptionClicked`.
  - Mua shop dùng chung `ModQBang._BuyBooth` / `ModQBang._BoothOpen` (`mod_su_mon.lua:374-414`).
  - Nhận/Tiếp/Trả giữ `QuestFrameAcceptClicked` / `QuestFrameMissionContinue` / `QuestFrameMissionComplete`.
  - Log tiền tố `"Sư Môn: "` (`mod_su_mon.lua:88`), mỗi Q mới log `[SM] Q mới loại=<n> script=<s> v2=<> v5=<> v6=<> v7=<> memo=<memo>` (`mod_su_mon.lua:171-179`).
- **4.2 — `FindSM(list, sect)`** (`mod_su_mon.lua:153-169`): tìm theo `SECT[mp].script`, dự phòng `229000..229008`, dự phòng tên `"Nhiệm vụ Sư Môn"`; bỏ `ModSuMon.Mem.misId`.
- **4.3 — Đếm vòng ngày & Nhận Q** (`mod_su_mon.lua:95-127, 181-220, 605-688`):
  - Lưu `day`/`dayRounds` trong `ModSuMon.Mem` theo `os.date("%Y%m%d")` (bọc `pcall`, thiếu `os.date` thì không đếm theo ngày).
  - Kiểm `C.SoVong > 0` → `Stop("DU_VONG")`.
  - Đọc hộp thoại (`ModQBang._ReadQuestWindowText` + `Q.OptionsText`) và `KL3DUI.HasRecentSysMsg`: `"60 lần"` → `Stop("HET_LUOT_NGAY")`; `"15 phút"` → `SM_CHO_15_PHUT` (thử lại mỗi 60 s, tối đa 16 phút mới tính 1 lần hụt). Xoá `_lastSysMsg.text` sau khi bắt để tránh lặp.
- **4.4 — Làm Q theo loại (`ClassifyQuest` + `Work*`)** (`mod_su_mon.lua:538-600, 749-1271`):
  - Loại 1 Tìm vật (`WorkType1`, `749-847`): kiểm `v5` trong túi (`FindBagByDefId`), chờ 4 s rồi trả; mua shop theo `_INFOAIM` khi `C.TuMua`, tiền ≥ `C.TienToiThieu`, có `"có thể mua tại"`/`"mua tại"`; chống mua lặp 4 s (`qs.boughtAt`), 3 lần hụt thì hủy/dừng.
  - Loại 2 Đưa thư (`WorkType2`, `849-897`): dùng `KLQuest.AllAims`, lọc `C.SKIP_AIM_NPC` + NPC vận chuyển `GAutoAdapter.MON_PHAI` + NPC giao Q; bấm `o.script == sectInfo.script` (dự phòng tên Q / `ACCEPT_KEYS`).
  - Loại 3 Dùng vật phẩm tại vùng (`WorkType3`, `899-955`): tâm vùng chữ nhật `area[v2]` (Thiên Sơn chọn vùng theo món có trong túi trong `items`), mất món thì hủy Q ngay, xuống ngựa rồi `ActivateBagItem`, chờ 3 s.
  - Loại 4 Phó bản phái (`WorkFuBen`, `957-1028`): nói NPC phó bản `fb[1], fb[2]`, bấm `o.t == 10` / `o.script == fb[3]`, `QuestFrameAcceptClicked`, chờ `m.done` (tối đa 8 s), hủy Q `fb[3]`, chờ về map phái (tối đa 20 s) rồi trả.
  - Loại 5 Bắt thú (`WorkType5`, `1030-1123`): đã có pet (qua `MyPetNames`/`FindPetIndexByName`) thì trả; `C.BatThu` tắt (mặc định) thì hủy Q; bật thì kiểm đầy pet (`PET_DAY`), đi Vân Hàm Nhi `(183,155,0)` vào scene 112, tìm quái (`KL3D_ListMobs` / `NpcFind`), tiếp cận ≤ 3, xuống ngựa, `TalkToNpc`, `FindAndCastSkill(nil, 1, true, nowMs)`, chờ 6 s, bỏ con sau 3 lần hụt, tuần tra 7 điểm scene 112. Mọi log có nhãn `(thử nghiệm)`.
  - Loại 6 Thu thập 5 món (`WorkType6`, `1125-1182`): đếm cộng dồn `v6` (`CountBagByDefId`), ≥ 5 hoặc `m.done` thì trả; 20 phút không tăng thì hủy/dừng; tách `#R...#W` sau `#Y...#W` (Nga My dự phòng `NM_GATHER_MAP`: trang sức/tế phẩm/châu báu → con khỉ đen/vàng/trắng); không có `_INFOAIM` thì quay 4 tâm vùng mỗi 30 s.
  - Loại 7 Khai quang (`Work` → `WorkType2(sect, m, 7, nowMs)`, `849-897, 1258`): tới NPC `_INFOAIM`, bấm script sư môn; nếu hiện `MissionReply_Env` thì log `"cần đặt trang bị bằng tay"` và `Stop("TRA_CAN_DAT_DO")`.
  - Loại 8 Phó bản phái khác (`WorkType8`, `1184-1201`): đối chiếu scene/`fb` trong `ModSuMon.SECT` để lấy `fbScript`, dùng chung `WorkFuBen`.
  - Loại 9 Diệt quái (`WorkType9`, `1203-1217`): `KLQuest.Fight` quanh `_INFOAIM`.
  - Nhánh phụ `0` (`"có thể dùng kỹ năng"`, `WorkType0`, `1219-1234`): cấp ≥ 150 về NPC giao Q bấm `"đồng môn tương trợ"`, không thì hủy/dừng.
  - Ngoại lệ iAuto: `#{GGSM_160624_10}` → `(96,52)`, `#{THSM_190727_1}` → `(160,51)` (`573-581`); `(183,231,0)` → hủy Q (`1239-1241`).
  - Q thất bại (`m.fail`) → `AbandonSM` rồi chờ 15 phút nhận lại (`1349-1351`).
- **4.5 — Trả Q** (`ReturnQuest`, `mod_su_mon.lua:693-744` & `Step`, `1295-1314`):
  - Bấm `o.script == sectInfo.script` (dự phòng tên Q / `ACCEPT_KEYS[1..2]`), `Continue(1)`, `Complete(0)`.
  - Nếu `MissionReply_Env` hiện: Q pet tìm chỉ số pet an toàn (`0..PetCountSafe()-1`, ưu tiên `Pet:GetPetList_Appoint(i)`, dự phòng `Pet:GetName(i)` chỉ khi `i < cnt`), gọi `Exchange:AddPet(idx)`, chờ 1 s, `MissionReply_Accept_Clicked()`; Q trang bị log `"cần đặt trang bị bằng tay"`, `Stop("TRA_CAN_DAT_DO")`.
  - Chờ sổ Q mất Q sư môn mới tăng vòng (`AddRound()`), log `"trả Q xong, vòng N (loại ...)"`; 3 lần chưa xong thì dừng `TRA_Q_KHONG_XONG`.

### `src/KL3DAuto.Gui/MainForm.cs`
- Khai báo `_numSMSoVong`, `_cboxSMTuMua`, `_cboxSMBatThu`, `_cboxSMHuy` (`MainForm.cs:144-146`).
- `BuildTabNhiemVu`:
  - Bật `AutoScroll = true` cho `TabPage("Nhiệm vụ")` (`MainForm.cs:1076`).
  - Đổi `"Quest Sư Môn (demo)"` → `"Quest Sư Môn"`, `_cboxQSM.Parent.Height = 48; y += 24;`, thêm dòng 2 và `AddRange` vào CUỐI nhóm cha (`MainForm.cs:1105-1114`): `SM: [0..60] vòng`, `Tự mua đồ` (bật), `Bắt thú (thử)` (tắt), `Hủy Q không làm được` (bật).
  - Cập nhật tooltip `_cboxQSM` và thêm tooltip cho từng ô/nhãn mới (`MainForm.cs:1172-1178`).
- `AccountRuntimeConfig` (`MainForm.cs:3855-3857`): `QSMSoVong = 0`, `QSMTuMua = true`, `QSMBatThu = false`, `QSMHuy = true`.
- `ReadConfigFromUi` (`MainForm.cs:3984-3988`) và `ReadConfigFromDict` (`MainForm.cs:4220-4224`).
- `TickAccount` (`MainForm.cs:4971-4975`): `SM_DUNG_HET_LUOT_NGAY` và `SM_DUNG_DU_VONG` truyền `isDoneDay = true` vào `StopQuestBox`.
- `BuildModuleConfigLua` (`MainForm.cs:5151`): đẩy `c.SoVong`, `c.TuMua`, `c.BatThu`, `c.Huy` xuống `ModSuMon.Config`.
- `StopQuestBox` (`MainForm.cs:5254-5271`): thêm tham số tuỳ chọn `bool isDoneDay = false` để log `": xong ngày ("` thay vì `": DỪNG ("`.

### Tài liệu
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm mục `### 46p. [SM-02] Q Sư Môn bản chính thức (...)` ở cuối file kèm danh sách điểm chưa xác nhận trong game (mục 7 spec).
- `SUA_LOI/README.md`: thêm 1 dòng mục lục cho `2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md`.

## 2. Chỗ làm khác spec / bổ sung nhỏ và vì sao
1. **`MainForm.cs:1076` — bật `AutoScroll = true` cho `TabPage("Nhiệm vụ")`**: thêm dòng 2 cho SM làm tổng `y` của hàng Q Bang hội ở cuối tab xuống `328..352`, vượt chiều cao vùng hiển thị (~342px) khoảng 10px nên bật `AutoScroll` để không cắt hàng cuối.
2. **`mod_su_mon.lua:538-559` — `IsSkipAim` lọc thêm `GAutoAdapter.MON_PHAI`**: ngoài `C.SKIP_AIM_NPC` (`"Dương Tứ Nương"`, `"Nhắc nhở"`) và `GIVER[sect].npc`, bỏ qua luôn tên NPC dịch chuyển của cả 9 phái để khi làm Q Đưa thư (loại 2) không bấm nhầm NPC chuyển cảnh của phái khác.
3. **`mod_su_mon.lua:433-460` — `FindPetIndexByName` giới hạn chặt `0..PetCountSafe()-1` và ưu tiên `Pet:GetPetList_Appoint(i)`**: tránh lỗi SEH / C stack overflow khi gọi `Pet:GetName(i)` quá số lượng pet (đã gặp ở `mod_q_bang.lua` 42g).
4. **`mod_su_mon.lua:1295-1306` & `1316-1326` — chống ghi trùng log `[SM] Q mới` và xoá `st.seenKey` khi trả/hủy Q**: tránh in 2 dòng `[SM] Q mới` liền nhau khi vừa nhận Q.
5. **`mod_su_mon.lua:792-794` — chờ 4 s (`qs.boughtAt`) sau khi gửi lệnh mua ở loại 1**: tránh gửi mua lặp khi gói `CGShopBuy` chưa kịp cập nhật túi.
6. **`mod_su_mon.lua:957` (`WorkFuBen`) truyền thêm `qType`**: để Q loại 8 log đúng `(loại 8)` thay vì ghi cứng `(loại 4)`.
7. **`MainForm.cs:5254` — thêm tham số tuỳ chọn `bool isDoneDay = false` vào `StopQuestBox`**: không ảnh hưởng caller cũ, giúp log `SM_DUNG_HET_LUOT_NGAY` / `SM_DUNG_DU_VONG` rõ là `"xong ngày"` đúng yêu cầu 4.6.
8. **Chưa thêm `"SM_CHO_15_PHUT"` vào `IdleWhitelistPrefixes` (`MainForm.cs`)**: vì brief chỉ định rõ phạm vi mục 4.6 không nhắc tới `IdleWhitelistPrefixes`.

## 3. Kiểm tra tĩnh đã thực hiện
- Rà soát thủ công `kl_quest.lua`, `mod_q_bang.lua`, `mod_su_mon.lua`: không dùng toán tử độ dài `#`, không dùng toán tử modulo `%`, không dùng `gmatch`/`match`, không dùng `...`, không dùng `s:method()` trên chuỗi, không có backslash trong chuỗi, không có biến `L[`. (Chỉ có `#` trong chuỗi thẻ `"#R"`, `"#W"`, `"#Y"`, `"#{...}"` và `%` trong Lua pattern `"%-?%d+"`, `"^%s+"`, `"%Y%m%d"`).
- Rà soát thủ công `MainForm.cs`: không dùng `?.`, `$"..."`, `nameof`. Tương thích .NET 4.0.
- **Chưa biên dịch Lua 5.0.1 / build GUI / test trong game** do brief yêu cầu không chạy lệnh terminal.

## CÂU HỎI CHO CLAUDE
1. **SAFE-01 (`IdleWhitelistPrefixes`):** Khi SM-02 đang chờ 15 phút (`SM_CHO_15_PHUT`), báo động đứng im mặc định (10 phút) có thể kêu nhầm. Nên thêm `"SM_CHO_15_PHUT"` vào `IdleWhitelistPrefixes` ở `MainForm.cs` ở đợt sau (hoặc ngay lúc review) không?
2. **Đường trả Q loại 5 (`MissionReply_Env`) & Q bắt thú:** Chưa xác nhận `Pet:GetPetList_Appoint(i)` trả đúng tên thú giống trong `#R...#W` trên Kiếm Long, và `KL3D_EventRequest` truyền `eventType` mặc định `"1"` có cần truyền `o.t` (loại dòng) thay vì `"1"` cho các dòng `o.t == 10` (phó bản phái) không?
3. **`ModSuMon.Mem.dayRounds` khi `Reset()` / `SwitchProfile()`:** Hiện `ModSuMon.Mem` dùng chung trong Lua VM (giữ `coreEvt`, `day`, `dayRounds`), khi đổi nhân vật trong cùng cửa sổ game (`SwitchProfile`) thì `MainForm.cs` chưa gọi `ModSuMon.Reset()` và `dayRounds` có thể dính giữa 2 nhân vật cùng tiến trình — có nên khóa theo `Player:GetName()` (`Mem.dayByChar[name]`) hoặc thêm `ModSuMon.Reset` vào `SwitchProfile` không?
4. **Kiểm tra sau khi chạy thật:** Khi Sandy bật SM-02, đề nghị chạy `luac` bằng `LuaPlus.dll`, build `Build_Auto.bat` và thu thập log `[SM] Q mới...` cho từng loại Q 1–9 (đặc biệt loại 4, 5, 6, 8) để chốt tên quái thu thập ngoài Nga My, dòng Vân Hàm Nhi và `MissionReply_Env`.
