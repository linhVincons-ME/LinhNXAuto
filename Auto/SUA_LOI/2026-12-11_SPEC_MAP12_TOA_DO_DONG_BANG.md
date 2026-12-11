# SPEC cho agy: Bản đồ môn phái – toạ độ Auto đọc sai tỉ lệ (lệch khác nhau theo X và Y) → đứng cạnh NPC dịch chuyển mà không bấm được
Claude phân tích 11/12 22:5x (bản sửa sau khi Sandy báo 22:46: "sau khi làm Q ở các môn phái thì không click được NPC dịch chuyển ở môn phái, đứng kẹt").
agy code. Changelog: mục mới 45a (MV-03). Lua 5.0.1 rules như CLAUDE.md. Ưu tiên tiêm DLL.

## Bằng chứng (bin/logs Auto_2026-12-10/11.log)
- Mọi toạ độ Auto đọc ở map 12 (Núi Võ Đương) chỉ có 2 giá trị: (224,194) ×19 và (171,121) ×113 → nhân vật ĐỨNG YÊN đúng chỗ.
- (224,194) là chỗ ra khỏi phó bản cứu viện; Auto muốn đi tới Mạc Thái Xung (101,136) và kẹt.
  (171,121) là lúc Hà Nhi đứng cạnh Trương Huyền Tố (77,85) (Sandy xác nhận đứng ngay cạnh).
- Tỉ lệ: 224/101 = 2.22, 194/136 = 1.43 ; 171/77 = 2.22, 121/85 = 1.42. HAI lần, HAI NPC khác nhau, cùng tỉ lệ X=2.22, Y=1.42.
=> Nhân vật thật ra ĐÃ đứng ngay cạnh NPC. Toạ độ Auto đọc (Player:GetPos()/1.6/SceneScale) ở bản đồ môn phái bị nhân 2.22 theo X và 1.42 theo Y.
   Auto tưởng còn cách ~130 ô, ra lệnh chạy tới chỗ nó đang đứng → không nhúc nhích → "kẹt" → bỏ dịch trạm → bỏ cổng → QB_DUNG_KET_LO_TRINH.
- Bộ tự học hệ số (gauto_adapter.lua ~952) chỉ nhận khi tỉ lệ X và Y giống nhau (lệch <3%) nên không bao giờ học được ở đây.
- Các bản đồ môn phái khác (9..17) rất có thể cũng lệch kiểu này (Sandy: "các môn phái").

## Hướng sửa gốc: lấy vị trí nhân vật từ Core, cùng hệ với toạ độ NPC
Core đang đọc vị trí NPC bằng fvPosition (OFF_OBJ_POS_X 0x44 / OFF_OBJ_POS_Z 0x4C, dllmain.cpp ~266, ~506) và các toạ độ này KHỚP toạ độ game hiện
(Trịnh Vô Danh 100,55; Đông Phù Dung 147,95). Core cũng đã đọc PlayerMySelf (OFF_OM_MYSELF 0x3C, ~616 tính khoảng cách tôi→NPC).

### M1. Core: `KL3D_SelfPos()` → "x|z"
- Đọc fvPosition của PlayerMySelf (CObjectManager + 0x3C) tại 0x44 / 0x4C, KHÔNG đổi đơn vị (giống KL3D_FindNpc). __try, lỗi trả "".
- Đăng ký cùng chỗ KL3D_ListNpcs (RegisterOne).

### M2. Lua `KL3DUI.GetPos()` (kl3d_ui_helpers.lua ~505)
- Nếu có KL3D_SelfPos và scene hiện tại là bản đồ CỐ ĐỊNH (có trong KLMapGraph.Scenes, không phải phó bản / không bị khoá hệ số phó bản)
  → trả thẳng vị trí Core (không chia 1.6, không chia SceneScale).
- Phó bản (scene động, có khoá hệ số / SCALE_BY_NAME): giữ cách cũ (vì PB_POINT đang viết theo cách cũ).
- Lần đầu vào mỗi scene: log 1 dòng so sánh "Map X: GetPos cũ (a,b) / Core (c,d)" để Claude kiểm chứng tỉ lệ các map khác.
- Nếu KL3D_SelfPos không có (Core cũ chưa build) → giữ như cũ.

### M3. Kẹt mà NPC đích đang ở sát bên → nói chuyện luôn (lưới an toàn)
- Nhánh dịch trạm/xa phu/NPC môn phái (gauto_adapter.lua, TrackStuck key "dt:..." ~1083) và nhánh cổng: khi kẹt lần 1,
  KL3DUI.NpcFind(tên NPC, x, y, 6); nếu thấy → KL3DUI.NpcTalk; hộp thoại mở trong 3 s → coi như tới, đi tiếp bước bấm dòng "Thành Thị - ...".
  (Giống B2 của 44y nhưng cho dịch trạm.)

### M4. Về thành bị KET_LO_TRINH: thử VE_GATE trước khi DỪNG
- mod_q_bang.lua: dịch trạm + cổng + đường game đều hỏng → thử nhánh VE_GATE (22:44:00–22:44:14 Tiểu Linh về thành bang được nhờ nhánh này)
  trước khi Stop("KET_LO_TRINH").

## Kiểm thử
1. luac -p + quét Lua 5.0; tắt game rồi Build_Auto.bat (phải build lại Core).
2. Vào Võ Đương: log so sánh cho thấy GetPos cũ ≈ Core × (2.22, 1.42); Auto đọc đúng (101,136) khi đứng ở Mạc Thái Xung.
3. Ra khỏi phó bản cứu viện: nói chuyện Mạc Thái Xung ngay, bấm "Thành Thị - ..." về thành; không còn QB_DUNG_KET_LO_TRINH.
4. Thử 1–2 môn phái khác, gửi log dòng so sánh cho Claude.
5. Thành bang 295, Lạc Dương, Tô Châu, Đại Lý vẫn đi đúng như trước (hệ số 1.66 của thành bang không còn cần khi dùng Core, kiểm tra kỹ).
