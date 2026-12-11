# SPEC cho agy: Dọn bộ nhớ tạm khi Bắt đầu/Dừng Auto + chống "đứng cạnh NPC vẫn chạy đi chạy về"
Claude phân tích (11/12 22:2x). agy code. Lua 5.0.1 rules như CLAUDE.md. Ghi changelog mục mới sau 44w.
Làm chung với SPEC_KET_CUNG_CUNG_MAP.md (đã có trên E:).

## Bối cảnh (Sandy 22:15)
- Hà Nhi ở map 12 Võ Đương, đích Trương Huyền Tố (77,85). Thực tế nhân vật ĐÃ đứng cạnh NPC (Sandy phải tự click),
  nhưng log Auto từ 21:41:53 tới 22:1x luôn đọc vị trí (171,121), act=2 → KET_HAN → 30s → chạy lại, lặp mãi.
- Sandy: "cứ bật auto lên là nhiều khi có lỗi phải bấm Reset của đúng chức năng (Trồng trọt, Khai khoáng, Q bang)".

## Nguyên nhân gốc 1: Tắt Auto KHÔNG giải phóng bộ nhớ tạm
Toàn bộ trạng thái Lua sống trong VM của GAME, viết dạng `X = X or {...}`, nên tắt/mở Auto hay reload lua vẫn giữ nguyên.
Chỉ khi ĐỔI NHÂN VẬT mới reset (MainForm.cs ~2562-2566), và chỉ TN/KNS/QB. Bấm Dừng/Bắt đầu không reset gì.
Các bảng còn giữ giá trị cũ (đã kiểm):
- gauto_adapter.lua: `_mv` (stuckCount, ketAt, destKey, x/y), `_trail` (397), `_tpCache` (667), `_learnedGates` (668),
  `_gate` (1366), `_ride` (1410: failUntil, fails), `_dt.bad` (148), `_phu.fail` (156), `_xp.learned` (146), Patrol (1497).
- kl3d_ui_helpers.lua: `KL3DUI.SCENE_SCALE` (~398) gồm cả hệ số TỰ HỌC/KHOÁ; nếu học sai một lần là sai mãi tới khi tắt game.
- mod_q_bang.lua: `ModQBang.State` (33). mod_ky_nang_song.lua: `TTState` (56), `Gather.bad/taken` (197-198).
- mod_thuong_nhan.lua: State qua ModThuongNhan.Reset (85).

### Sửa A1: hàm Lua `KL3DUI.ResetTamThoi(why)` (đặt trong kl3d_ui_helpers.lua hoặc gauto_adapter.lua)
Xoá (gán lại bảng rỗng/giá trị mặc định), mỗi lệnh bọc pcall:
- GAutoAdapter.ResetStuck(); `_mv`, `_trail`, `_tpCache` (scene=-1, at=-999999), `_gate`, `_ride` (fails=0, failUntil=0, castWant=false),
  `_dt.bad`, `_phu.fail`, trạng thái Patrol đang chạy.
- KL3DUI.SCENE_SCALE: CHỈ xoá giá trị tự học/khoá, giữ mặc định ({[295]=1.66} + dải 205..312, 597..704 = 1.66 + SCALE_BY_NAME).
  Nếu hiện không phân biệt "mặc định" và "học được" thì thêm bảng riêng `KL3DUI.SCENE_SCALE_LEARNED` và SceneScale() đọc nó trước.
- ModQBang.Reset(), ModKyNangSong.ResetKhoangDuoc(), ModKyNangSong.ResetTrongTrot(): NHƯNG KHÔNG xoá số lượt đã làm trong ngày
  nếu các Reset hiện có xoá luôn lượt (agy kiểm tra; nếu có thì tách hàm `ResetTam()` chỉ xoá bước/đích/kẹt/vị trí, giữ lượt + thành bang đã học).
- ModThuongNhan: chỉ xoá bước tạm (đích đang chạy, đếm kẹt, lần thử shop), KHÔNG xoá phiếu/lượt (giữ file kl3d_tn_*.txt).
- Giữ: `_learnedGates`, `_xp.learned`, ModQBang.CITY_SCENES (dữ liệu học đúng, có ích).
- Log 1 dòng: "Đã dọn bộ nhớ tạm (<why>)".

### Sửa A2: gọi A1 ở GUI
- Khi bấm Bắt đầu (bật Auto cho nhân vật) và khi bấm Dừng (btnDung, MainForm.cs ~870): ExecuteLua("if KL3DUI and KL3DUI.ResetTamThoi then pcall(KL3DUI.ResetTamThoi,'bat/dung') end").
- Khi GUI nạp lại lua (hot-reload) lần đầu trong phiên GUI.
- Thêm nút "Dọn bộ nhớ tạm" ở CUỐI group điều khiển chung (quy tắc control mới ở cuối group).

## Nguyên nhân gốc 2: Vị trí đọc được không khớp thực tế, Auto không có cách "nhận ra đã tới"
MoveTo chỉ dựa vào KL3DUI.GetPos (Player:GetPos()/1.6/SceneScale). Nếu giá trị đứng yên/sai, Auto chạy mãi.

### Sửa B1: log chẩn đoán khi KET_HAN lần đầu cho 1 đích
Ghi 1 dòng: raw Player:GetPos() (chưa chia), SceneScale(scene) đang dùng và nguồn (mặc định/học/khoá), act, cuoi,
và kết quả KL3DUI.NpcFind(tênNPC, x, y, 6) nếu đích là NPC. Mục đích: phân biệt "server kéo lại" với "Auto đọc sai".

### Sửa B2: nếu đích là NPC thì thử nói chuyện trước khi đi vòng
Trong MoveTo/TalkAt: khi TrackStuck báo kẹt LẦN ĐẦU (stuckCount==1) và có tên NPC đích:
- gọi KL3DUI.NpcFind(name, tx, ty, 6); nếu thấy → gọi KL3DUI.NpcTalk(...) ; nếu hội thoại mở trong ~3s → coi như ĐÃ TỚI, ResetStuck(), đi tiếp bước hội thoại.
- Server tự kiểm tra khoảng cách, nên nếu thật sự còn xa thì hộp không mở, Auto đi tiếp nhánh đi vòng như cũ. Không có rủi ro.
- Log "Đứng gần NPC (theo game) dù toạ độ đọc lệch, nói chuyện luôn".

### Sửa B3: hệ số học sai thì bỏ
Nếu một map có hệ số tự học (không phải mặc định) mà sau đó KET_HAN 2 lần liên tiếp ở map đó → xoá hệ số học của map đó, log lại, thử tiếp với 1.0.

## Kiểm thử (Claude sẽ review)
1. luac -p + quét Lua 5.0 (0 lỗi).
2. Hà Nhi: Bắt đầu Auto → log "Đã dọn bộ nhớ tạm"; không cần bấm Reset riêng của Trồng trọt/Khai khoáng/Q bang nữa.
3. Đứng cạnh Trương Huyền Tố: hộp thoại mở trong vòng kẹt đầu tiên, không còn chạy đi chạy về.
4. Lượt Q bang/Thương nhân đã làm trong ngày KHÔNG bị mất sau Dừng/Bắt đầu.
5. Build_Auto.bat (tắt Auto + game trước).
