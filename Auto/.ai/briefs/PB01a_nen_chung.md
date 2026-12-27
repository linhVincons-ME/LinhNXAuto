# Brief PB-01 Đợt 1: nền chung nhận phó bản (phần A của spec)

Công cụ hỗ trợ cho game của chính chủ dự án. Thư mục đang mở là git worktree làm việc riêng: sửa thẳng tại đây, KHÔNG đụng thư mục nào khác. Không chạy lệnh terminal, không git. Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md` (Phần A), `SUA_LOI/2026-12-26_PHANTICH_PHO_BAN_KY_CUOC_AC_TAC_AC_BA.md` (PB-1, PB-2).

CHỈ làm Phần A. KHÔNG làm B, C, D (sẽ có brief riêng). Thấy brief/spec sai hoặc không rõ thì ghi vào báo cáo và dừng ở mục đó, không tự đoán.

Lua 5.0.1: không dùng `#`, toán tử `%`, `gmatch`/`match`, `...`, `s:method()`, không có dấu `\` trong chuỗi, không đặt biến tên `L`. Giữ nguyên kiểu xuống dòng và BOM của từng file.

## 1. Core: đọc danh hiệu quái (`src/KL3DAuto.Core/dllmain.cpp`)
Thêm hàm Lua `KL3D_MobTitles()` -> `"sid,danh hiệu;..."` (chỉ con có danh hiệu khác rỗng) + chuỗi trạng thái. KHÔNG đổi định dạng `KL3D_ListMobs`.
Dò offset 1 lần, làm giống `MobHpInitSafe`, không ghi cứng địa chỉ:
1. `FindCString("GetCurTitle")`; tìm `68 <VA>` có 13 byte trước là `C7 00 <fn> 6A 01 68 <thunk>` như đoạn GetHPPercent.
2. Trong 0x40 byte đầu của `fn` tìm mẫu:
   `8B 40 <offMyself:1> 8B 80 <offCd:4> 8B 40 <offInner:1> 80 78 <offKind:1> 1D 75 07 68 <4 byte> EB 0C 83 C0 <offTitle:1> 83 78 14 0F`
   (đã xem trong bản exe hiện tại: offMyself=3C, offCd=11C, offInner=08, offKind=38, offTitle=20; `offTitle` là std::string như `ReadObjName`).
3. Kiểm: offMyself == OFF_OM_MYSELF, offCd == OFF_OBJ_CHARDATA, offInner == OFF_CHARDATA_INNER, offTitle > OFF_INNER_NAME. Sai thì tắt, trạng thái `TITLE_TAT: <lý do>`, trả chuỗi rỗng.
4. Đọc: byte tại inner+offKind == 0x1D thì coi như không có danh hiệu (game cũng trả rỗng). Độ dài >= 128 hoặc con trỏ hỏng thì bỏ con đó. Mỗi đối tượng đọc trong `__try/__except` riêng. Thay `;` và `,` trong danh hiệu bằng dấu cách. Buffer tĩnh, có kiểm tràn. Đối tượng lọc theo `g_vtNpc` như `VisitMobObj`.
Đăng ký cạnh `KL3D_ListMobs`.

## 2. `lua/modules/kl_quest.lua`
- `KLQuest.IsRealMap(sc)`: scene ĐANG ĐỨNG `sc` có phải map thật ngoài thế giới không. Đúng khi: là thành bang (205..312, 597..704); hoặc `KLMapGraph.Scenes[sc]` có và tên map hiện tại khớp tên theo ID (`GetCurrentSceneNameById`) hoặc khớp `ToGame(KLMapGraph.Scenes[sc])`. So bằng `GL`, bỏ số/khoảng trắng cuối tên (như `Base` trong `mod_q_bang.lua` InInstance). Tên hiện tại rỗng (đang nạp) thì trả nil.
  Lưu ý: `KLMapGraph.Known` chỉ có 0..15; `Scenes` mới đủ.
- `KLQuest.InstMark(st, nowMs)`: ghi `st.outScene`, `st.outName`, `st.instClickAt`. Module gọi NGAY TRƯỚC mỗi lần bấm dòng NPC để vào.
- `KLQuest.InstCheck(st, kind, nowMs)`, kind = "KC" | "AT" | "AB" | "TC". Trả true khi đang ở trong phó bản của kind:
  1. scene < 0: trả `st.instScene ~= nil`, không đổi state.
  2. Đã có `st.instScene`: cùng scene và (tên rỗng hoặc cùng `st.instName`) thì true. Khác thì xoá `instScene/instName/instSect/instClickAt/outScene/outName`, gọi `KL3DUI.ClearInstScene()`, trả false.
  3. `IsRealMap(sc)` khác false (true hoặc nil) thì trả false. Nhờ vậy chết rồi về thành trong 15 s không bị nhận nhầm.
  4. Vừa bấm: `st.instClickAt` trong 15000 ms (xử lý đồng hồ lùi), `sc ~= st.outScene`, và (tên khác `st.outName` hoặc `not Known[sc]`) thì nhận.
  5. Theo tên (kể cả khi chưa có hoặc đã quá hạn outScene): KC: tên chứa "trân long kỳ cuộc"; AT: tên bằng `SceneName(48)` khác rỗng; AB: tên chứa tên phái; TC: tên chứa "mẫu đơn" hoặc bằng `SceneName(516)` khác rỗng. Chỉ trùng số mà khác tên thì KHÔNG nhận.
  6. Khi nhận: lưu `st.instScene`, `st.instName`; AB lưu thêm `st.instSect` = số map phái bên ngoài (= `st.outScene` nếu vào bằng cách 4, còn không thì suy từ tên phái); gọi `KL3DUI.SetInstScene(sc, tên)`.
  Bảng tên phái dùng chung: `mod_ac_tac_ac_ba.lua` có `SECT_KEYS` local; đưa ra `ModAcTacAcBa.SECT_KEYS` hoặc chuyển vào kl_quest, chọn cách không tạo vòng phụ thuộc lúc nạp file. Phái map < 0 thì bỏ qua.
- `KLQuest.InstPeek(st, kind)`: như InstCheck nhưng KHÔNG ghi gì vào state hay KL3DUI (cho `ShouldRunNow` gọi).
- `KLQuest.InstLog(st, kind, nowMs)`: mỗi lượt vào ghi 1 lần: số map, tên map, `GetSceneSize`, toạ độ Core, toạ độ cũ. Dòng quái ghi riêng 1 lần khi danh sách quái có dữ liệu: tên khác nhau kèm `[danh hiệu]` nếu có, tối đa 20 tên / 400 ký tự. Chữ của game truyền qua tham số `raw` của `Q.Log`, không nối vào `msg` UTF-8.
- `KLQuest.ListMobs()`: gắn thêm `title` cho từng quái khi `KL3D_MobTitles` có, ghép theo sid; Core cũ không có hàm thì `title = nil`. Các module khác không được đổi hành vi. Vì `ListMobs` được gọi nhiều, chỉ đọc danh hiệu khi truyền tham số `withTitle == true`.
- `KLQuest.LogNpcReply(st, name)`: ghi nguyên văn `OptionsText()` và câu hệ thống mới nhất `KL3DUI._lastSysMsg` nếu khác lần ghi trước (chống lặp log). Gọi sau mỗi lần bấm dòng vào, khi hội thoại đổi, và khi hết thời gian chờ vào.

## 3. `lua/kl3d_ui_helpers.lua`: toạ độ (A2)
- `KL3DUI.SetInstScene(sc, name)` / `ClearInstScene()` / `IsInstScene(sc)`. `IsInstScene` chỉ đúng khi scene đang đứng == sc đã đăng ký VÀ tên map còn như lúc đăng ký (ID là số động).
- `GetPos()`: đang ở `IsInstScene` thì dùng `KL3D_SelfPos`. Core trả rỗng thì dùng toạ độ cũ chia hệ số `320 / bề rộng` (`GetSceneSize`); bề rộng đọc không được thì hệ số 1.
- `SceneScaleInfo`: `IsInstScene` thì trả hệ số `320 / bề rộng`, nguồn "pho_ban", TRƯỚC khi xét bảng học / `SCENE_SCALE` theo số map.
- `UsingCorePos`: `IsInstScene` thì trả true (kể cả khi Core rỗng) để `MoveTo` không tự học hệ số.
- Kiểm `GAutoAdapter.GetPlayerInfo` / `MoveTo` / `IssueRun` (`lua/gauto_adapter.lua`, xem cả dòng ~767 dùng `SceneScale(scene) > 1`) dùng cùng hệ toạ độ. Phải sửa thì sửa tối thiểu, ghi rõ trong báo cáo.
- Map không đăng ký: mọi hàm phải trả kết quả y như trước.

## 4. Module
- `mod_ky_cuoc.lua`, `mod_tuc_cau.lua`, `mod_ac_tac_ac_ba.lua`: thay mọi chỗ nhận phó bản theo số (44, 516, 48, 139..147, `AB_INST`, `LearnedScene`) bằng `InstCheck`; mọi `MoveTo`, `TalkAt`, `WanderFight` trong phó bản dùng `st.instScene`. Gọi `InstMark` trước mỗi lần bấm dòng vào (kể cả từng dòng trong `RunClickQueue`), `InstLog` khi ở trong, `LogNpcReply` khi chờ vào.
- `ModAcTacAcBa.ShouldRunNow` dùng `InstPeek` (phần giờ giữ nguyên, đợt 2 mới bỏ).
- Điểm đi trong Ác Bá: chuyển `PTS[139..147]` sang `ModAcTacAcBa.PTS_INST_AB[9..17]`, giữ nguyên điểm; tra theo `st.instSect`. Thêm luôn 6 phái mới của bảng `PTS_INST_AB` trong mục "Bảng điểm bổ sung" của spec (chép đúng từng số). `PTS[48]` giữ nguyên làm bảng điểm Ác Tặc, tra bằng hằng số, không tra bằng số map thật.
- Kiểm `mod_chinh_tuyen.lua` (gọi Step với force) và `mod_su_mon.lua:2900` (đọc `PTS[targetMap]`) vẫn chạy đúng.
- Đổi chuỗi `VER` của các module đã sửa thành `PB-01a (26/12)`.

## 5. Changelog
Thêm mục cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: `## PB-01 (26/12): Phó bản Kỳ Cuộc, Ác Tặc, Ác Bá theo iAuto`, liệt kê ngắn phần đợt 1, ghi "chưa thử trong game".

Báo cáo: `.ai/briefs/PB01a_bao_cao.md` (file đã sửa, từng mục đạt/chưa, chỗ không rõ).
