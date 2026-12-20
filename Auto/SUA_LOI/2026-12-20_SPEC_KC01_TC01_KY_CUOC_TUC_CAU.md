# SPEC 46z (KC-01 / TC-01): Kỳ Cuộc bản chính thức + Q Túc Cầu mới (20/12/2026)

Yêu cầu Sandy (20/12 18:55, 18:57): code Kỳ Cuộc và Túc Cầu, di chuyển toạ độ trong 2 Q theo đúng iAuto; bỏ chữ "(demo)"; thêm ô "Túc Cầu" vào hàng "Quest Sư Môn / Cầu Phúc (demo) / Cầu Nguyện".

## 1. iAuto làm thế nào (nguồn `E:\TLBB\Lauto\LAuto\src\iAuto`, bản TLBB gốc)

### 1.1 Kỳ Cuộc (`Class106.method_62`, Enum17.DatDoiKyCuoc / KyCuocNhanh; scene TLBB 61 = `Class567` "Trân Long Kỳ Cuộc")
- **Ngoài scene:** tới NPC Vương Tích Tân (`Class576.class530_28`, TLBB Lạc Dương 366,228), mở hội thoại.
  - Bấm dòng script 401001 opt 110 nếu có (dòng vào kỳ cuộc).
  - Rồi bấm dòng cấp 2: script 90 opt 113 = Chậm, opt 112 = Nhanh (menu GUI "Nhanh / Chậm").
  - Trả lời có `#{FBJR_091019_13}` thì đội viên cũng nhận việc. Cuối cùng bấm 401001/-1 và đóng hội thoại.
- **Trong scene 61:**
  - `method_214` (gom đội, đội viên chạy về chỗ đội trưởng) và `method_120` (`Player:StopFollow()`).
  - Đánh bằng phần đánh chung. Mục tiêu ở xa thì chạy tới mục tiêu (dòng 26174, scene 61/138/233).
  - **Di chuyển khi rảnh (dòng 28955):** không đánh quá 20 s thì `method_324(x + rand(-40,40), y + rand(-40,40))`, với x,y là **toạ độ hiện tại** (`Int32_16/17` = vị trí làm tròn). Vậy là đi lang thang bước ±40 ô quanh chỗ đang đứng.
  - **Kiểu thứ hai:** rảnh quá 60 s thì `method_423`: lấy điểm ngẫu nhiên trên vòng tròn bán kính 40 quanh vị trí hiện tại. Nếu `[MAP]` có danh sách điểm thì đi lần lượt các điểm; scene 61 không có `[MAP]`.
  - **Hết boss (dòng 29076–29097):** khi thấy quái boss (có mã boss) máu 0 thì đặt `Boolean_30`. Chờ 20 s (hiện "Di chuyển sau Ns") rồi đi tới **Tế Thánh (40,40)**.
  - Gần Tế Thánh < 8 ô (dòng 20550): `QuestFrameOptionClicked(-1, 44000, 0)` và bấm NPC "tethanh" để ra.
- **Giờ mở (iAuto, TLBB):** 11:30–14:30 và 20:30–21:59. Kiếm Long khác: Sandy đã vào được lúc 18:25.

### 1.2 Túc Cầu (`Class106.method_54`, Enum17.DatDoiTucCau; scene TLBB 233)
- **Ngoài scene:** tới **Vu Thiên Thiên** (`Class584.class530_20`, TLBB Tô Châu 285,242) và bấm dòng có chữ **"Hoành Tảo Mẫu Đơn Uyển"**. Trả lời có `#{FBJR_091019_13}` thì bỏ việc (không vào được).
- **Trong scene 233:**
  - `method_214` gom đội, `method_367` theo đội. Đánh bằng phần đánh chung, chạy tới mục tiêu nếu xa (26174).
  - **Ra (dòng 20110):** khi đang về (`Boolean_33`) và đứng cách **(37,31)** < 5 ô thì bấm NPC "dongthe", chọn dòng **"Đưa ta về Tô Châu"**.

## 2. Đối chiếu Kiếm Long
- **Sơ đồ Tiên nhân chỉ lộ** (`bin/kl_map_graph_raw.txt`):
  - Vương Tích Tân, "Người tiếp dẫn kỳ cuộc", **Lạc Dương (271,88)**. Toạ độ khác TLBB, nên dùng toạ độ Kiếm Long.
  - Vu Thiên Thiên, "Túc cầu đặc sứ", **Tô Châu (187,147)**.
- **Scene Kỳ Cuộc Kiếm Long = 44.** Log 20/12 18:25:04 "Kỳ Cuộc: đã vào Trân Long Kỳ Cuộc" xác nhận.
- **Bản demo hiện tại** đánh quanh điểm vào (bán kính 15) mà không đi đâu cả. Đây là chỗ cần sửa theo iAuto.
- **Scene Túc Cầu Kiếm Long: chưa biết số** (TLBB 233; Kiếm Long hay đổi số, ví dụ Q3 48→80). Vì vậy:
  - Sau khi bấm dòng, map đổi khác Tô Châu trong 12 s thì **học số scene đó** (lưu `ModTucCau.LearnedScene`, log 1 lần).
  - Nếu tên scene hiện tại (`KLQuest.CurSceneName()`) có "mẫu đơn" hoặc "túc cầu" thì cũng coi là ở trong.
- **Cầu Phúc (demo) không phải Kỳ Cuộc.** Cầu Phúc là Kỳ Phúc Thiên Quan, `mod_cau_phuc.lua`. Ô Kỳ Cuộc là `_cboxKyCuoc` "Kỳ Cuộc (demo)", ở hàng "Tàng Kinh Các".
- **Dùng gì:** đi bằng `GAutoAdapter.MoveTo` / `KLQuest.TalkAt`, đánh bằng `KL3DUI.FightStep`, danh sách quái bằng Core `KL3D_ListMobs`, bấm dòng bằng hàm NPC của game. Tất cả là đường sẵn có qua Core/hàm game. Không có hàm game riêng cho 2 Q này nên không cần thêm Core.

## 3. Phần chung trong scene (cả 2 Q, làm theo iAuto)
Đặt trong `KLQuest` (lua/modules/kl_quest.lua) một hàm dùng chung:

```
KLQuest.WanderFight(st, scene, radius, nowMs, tag)  -- trả chuỗi trạng thái
```
- **Lần đầu:**
  - Ghi `st.enterAt = nowMs`, `st.cx, st.cy = vị trí`, `st.lastFightAt = nowMs`.
  - Log tên các quái đang thấy 1 lần qua `KL3D_ListMobs` (lấy tên, bỏ trùng), dạng `"<tag>: quái trong scene: a, b, c"`, để Sandy biết tên boss.
- Có hội thoại NPC đang mở thì đóng. Đang cưỡi ngựa thì xuống (như demo).
- Gọi `KL3DUI.FightStep(false, radius, -1, st.cx, st.cy, nowMs)` (như demo). Cách nhận biết đang đánh:
  - `KL3D_ListMobs` có quái còn sống (flag 0, hp ~= 0) trong `radius` quanh nhân vật, hoặc
  - `__KL3D_OUT` (trạng thái FightStep) khác rỗng và không chứa "KHONG"/"NONE"/"IDLE".
  - Đang đánh thì `st.lastFightAt = nowMs`, `st.fought = true`.
- **Đi lang thang (iAuto dòng 28955):**
  - Điều kiện: `nowMs - st.lastFightAt >= 20000` và `nowMs - st.enterAt >= 3000` và chưa có điểm đang đi.
  - Chọn điểm `x = px + rand(-40,40)`, `y = py + rand(-40,40)` (`math.random`), giữ trong 5..(kích thước map - 5). Không biết kích thước map thì giữ ≥ 5.
  - Đặt `st.wx, st.wy`, `st.wAt = nowMs`, `st.wanders = st.wanders + 1`. Log `"<tag>: rảnh 20 s, đi tới (x,y)"`.
  - Khi đang có điểm: `GAutoAdapter.MoveTo(st.wx, st.wy, scene, nowMs, 3)`.
    - Gặp quái trong radius thì bỏ điểm, đánh tiếp.
    - Tới nơi (ARRIVED), quá 25 s, hoặc KET_CUNG thì bỏ điểm. Đặt `st.cx, st.cy` = vị trí mới (tâm đánh mới) và `st.lastFightAt = nowMs`.
  - Kiểu 60 s (vòng tròn bán kính 40): không cần làm riêng, vì kiểu 20 s đã bao.
- Nhặt đồ mỗi 3 s bằng `KL3DUI.PickAll` (như demo).
- Trả `tag .. "_DANH"`, `tag .. "_DI_LANG_THANG"`, …

## 4. Kỳ Cuộc (lua/modules/mod_ky_cuoc.lua, viết lại thành KC-2)
- VER = "KC-2 (20/12, theo iAuto)". Bỏ chữ demo trong chú thích đầu file. Thêm `C.Nhanh` (mặc định false) và `C.BossKeys` (mặc định `{}`). Config cũ giữ nguyên.
- `ModKyCuoc.NPC`: Vương Tích Tân LD (271,88) xếp đầu. Giữ 2 NPC cũ làm dự phòng.
- **Ngoài scene 44:**
  - Giữ luồng hiện có (TalkAt → bấm dòng "kỳ cuộc"/"trân long" → cấp 2 → chờ 12 s → không vào được thì log và DỪNG).
  - Ở cấp 2, nếu có dòng chứa "nhanh" hoặc "chậm" thì chọn theo `C.Nhanh` (iAuto opt 112 = Nhanh, opt 113 = Chậm). Không có thì bấm theo KEYS như cũ.
  - Log đủ các dòng (script/opt) ở cả 2 cấp: `"Kỳ Cuộc: dòng cấp 1: …"`, `"Kỳ Cuộc: dòng cấp 2: …"`.
- **Trong scene 44:** gọi `KLQuest.WanderFight(st, 44, C.BanKinh, nowMs, "KC")`, rồi xét boss:
  - **Boss chết:**
    - (a) quái có tên khớp `C.BossKeys` hoặc `ModKyCuoc.BOSS_KEYS = {"kỳ thánh","ky thanh","thủ lĩnh","boss"}` đã thấy rồi có flag=1/hp=0, hoặc biến mất khi nhân vật đứng ≤ 15 ô chỗ thấy nó lần cuối (như Q3 46x-2 6c);
    - (b) tin hệ thống / không xét thêm.
    - Khi chết: log `"Kỳ Cuộc: boss <tên> chết, 20 s nữa tới Tế Thánh"`, đặt `st.bossDeadAt`.
  - **Sau 20 s:** thôi đánh và đi tới Tế Thánh:
    - Tìm NPC tên "Tế Thánh" (`KL3DUI.NpcFind(ui.ToGame("Tế Thánh"), 40, 40, 60)`), có thì lấy toạ độ của nó; không có thì dùng (40,40).
    - `KLQuest.TalkAt(x, y, 44, "Tế Thánh", nowMs, "ky_cuoc_ra", 6)`. Mở được thì log các dòng và bấm dòng chứa "rời"/"ra khỏi"/"trở về"/"về thành"/"rời khỏi". Không thấy dòng nào thì gọi `QuestFrameOptionClicked(-1, 44000, 0)` qua `KLQuest.Call`, giống iAuto.
    - Thử lại mỗi 3 s, tối đa 5 lần. Vẫn còn trong 44 thì log và DỪNG `KC_DUNG_KHONG_RA_DUOC`.
  - **Bị đưa ra khỏi 44** (xong / hết giờ): `Stop("XONG")`, log "Kỳ Cuộc: đã ra khỏi kỳ cuộc => xong". Giữ đường cũ `DA_RA_KHOI_KY_CUOC` nhưng đổi tên trạng thái thành `KC_DUNG_XONG`.

## 5. Túc Cầu (file mới lua/modules/mod_tuc_cau.lua)
- `ModTucCau`, `ModTucCau.Config` (`Enabled` = false, `BanKinh` = 15), VER "TC-1 (20/12, theo iAuto)", `NPC = { scene = 1, npc = "Vu Thiên Thiên", x = 187, y = 147 }`.
- `KEYS1 = { {"hoành tảo mẫu đơn uyển"}, {"mẫu đơn"}, {"túc cầu"} }`, `KEYS2 = { {"hoành tảo"}, {"tiến vào"}, {"đồng ý"} }`.
- `Step(nowMs)`, trả chuỗi có tiền tố `TC_`; dừng trả `TC_DUNG_<lý do>`. `Reset()`. Log qua `KLQuest.Log("Túc Cầu: …")`.
- **Đang trong** khi: `LearnedScene ~= nil` và scene hiện tại = `LearnedScene`, hoặc tên scene có "mẫu đơn"/"túc cầu".
- **Ngoài:**
  - Dùng `KLQuest.EnterVia(st, NPC, KEYS1, KEYS2, inside, nowMs, "Túc Cầu", 12000)` với `inside` tự viết:
    - đã đúng như trên, hoặc
    - đã bấm (`st.clickAt`) mà scene hiện tại khác 1 và khác scene lúc bấm → học `LearnedScene = scene` và log `"Túc Cầu: học scene Túc Cầu = N (tên)"`.
  - EnterVia trả FAIL thì DỪNG `TC_DUNG_CHUA_VAO_DUOC`.
- **Trong:** `KLQuest.WanderFight(st, scene, C.BanKinh, nowMs, "TC")`.
  - **Xong** khi đã đánh (`st.fought`) và từ lần đánh cuối đã đi lang thang ≥ 3 lần liền mà không gặp quái. Đếm lại khi gặp quái. Khi xong:
    - log `"Túc Cầu: hết quái, về (37,31) nói NPC đưa về Tô Châu"`;
    - `KLQuest.TalkAt(37, 31, scene, "", nowMs, "tuc_cau_ra", 5)` (NPC gần nhất trong 4 ô); NPC ở chỗ khác thì log các NPC đang thấy và DỪNG;
    - bấm dòng chứa "đưa ta về tô châu" / "về tô châu" / "trở về";
    - thử 5 lần mỗi 3 s.
  - **Ra khỏi scene** (đã vào rồi mà giờ ở ngoài): `Stop("XONG")` → `TC_DUNG_XONG`.
- Lua 5.0.1 theo CLAUDE.md.

## 6. Nạp module + GUI (src/KL3DAuto.Gui/MainForm.cs) — cần build, CHỈ build sau khi 46w xong
1. Danh sách module (dòng ~2242): thêm `@"modules\mod_tuc_cau.lua"` ngay sau `@"modules\mod_ky_cuoc.lua"`.
2. Field: dòng 144 thêm `_cboxTucCau` → `private CheckBox _cboxQSM, _cboxCauPhuc, _cboxCauNguyen, _cboxTucCau;`.
3. Dòng 1105: đổi sang overload 4 ô, thêm Túc Cầu ở **cuối** hàng:
   `_cboxQSM = AddQuestRow(tab, ref y, false, "Quest Sư Môn", 24, out _cboxCauPhuc, "Cầu Phúc (demo)", 128, out _cboxCauNguyen, "Cầu Nguyện", 240, out _cboxTucCau, "Túc Cầu", 335);`
4. Dòng 1104: `"Kỳ Cuộc (demo)"` → `"Kỳ Cuộc"`. Tooltip dòng ~1180 viết lại, bỏ "(demo)": tới Vương Tích Tân Lạc Dương (271,88), vào scene 44, đánh, rảnh 20 s thì đi ±40 ô như iAuto, boss chết 20 s thì tới Tế Thánh ra; tick menu cấu hình Nhanh không có GUI (mặc định Chậm).
   Thêm tooltip `_cboxTucCau`: "Túc Cầu: tới Vu Thiên Thiên Tô Châu (187,147) bấm 'Hoành Tảo Mẫu Đơn Uyển', trong đó đánh + đi lang thang ±40 ô khi rảnh 20 s (theo iAuto), hết quái thì về (37,31) nói 'Đưa ta về Tô Châu'."
5. Lớp cấu hình (dòng ~3860): thêm `TucCau` vào cuối danh sách bool đó. `AnyModuleOn` thêm `|| TucCau`.
6. Đọc từ GUI (~3994): `TucCau = _cboxTucCau.Checked,`. Đọc từ map (~4230): `TucCau = GetB(map, _cboxTucCau),`.
7. Chuỗi Lua cấu hình (~5307), sau dòng ModKyCuoc: `"; if ModTucCau then local c = ModTucCau.Config; c.Enabled = " + B(cfg.TucCau) + "; c.BanKinh = " + bk + " end" +`.
8. Trạng thái (~5131): `if (st != null && st.StartsWith("TC_DUNG")) StopQuestBox(acc, _cboxTucCau, "ModTucCau", "Túc Cầu", st);`. Chỗ dừng chung (~6335): `if (cfg.TucCau) StopQuestBox(acc, _cboxTucCau, "ModTucCau", "Túc Cầu", why);`.
9. Khoá .ini theo tên field (`ui._cboxTucCau`), không lệch ô cũ. .ini cũ không có khoá thì mặc định false.

## 7. lua/kl3d_auto_main.lua
Ngay sau nhánh `elseif ModKyCuoc and ModKyCuoc.Config.Enabled then … end` thêm nhánh `elseif ModTucCau and ModTucCau.Config.Enabled then`, cùng 4 dòng cấu hình GAutoAdapter như nhánh Kỳ Cuộc, `status = ModTucCau.Step(nowMs)`. Sửa chú thích nhánh Kỳ Cuộc: bỏ "demo".

## 8. Không làm / câu hỏi cho Sandy
- Nhanh/Chậm Kỳ Cuộc: chỉ có `C.Nhanh` trong Lua (mặc định Chậm), chưa thêm ô GUI.
- Gom đội / theo đội: dùng bước 11 GUI "theo đội" sẵn có, không làm riêng.
- Câu hỏi:
  1. Tên boss Kỳ Cuộc trong Kiếm Long (log "quái trong scene" sẽ in ra)?
  2. Kỳ Cuộc / Túc Cầu mỗi ngày mấy lần, giờ mở?
  3. Túc Cầu cần tổ đội không?
  4. Trong Mẫu Đơn Uyển có phải đánh hết quái rồi nói NPC ở (37,31) để về không?
