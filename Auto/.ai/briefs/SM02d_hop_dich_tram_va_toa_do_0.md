# SM-02d: Sư Môn đứng yên khi hộp Dịch trạm mở + toạ độ (0,0) + cạnh "Quay về môn phái" không được chọn

Changelog: 46s (cuối SUA_LOI/THAY_DOI_VA_SUA_LOI.md). Lua 5.0.1: không #, %, gmatch/match, ..., s:method(), backslash trong chuỗi. Không chạy terminal, không commit. Báo cáo: .ai/briefs/SM02d_bao_cao.md.

## Log Sandy 19/12 16:23 (ZzHàNhizZ, Tô Châu 111,160 -> Tinh Túc 16)
- "Dich tram mp1>16: DT_DI" (vẫn là cạnh cũ, KHÔNG phải mv1>16 của 46r)
- "Ket tai (0,0) map 1 tren duong toi Lý Thừa Phong (111,160)" (game hiện đúng 111,160)
- "Dich tram: dung gan NPC ... noi chuyen luon." -> "DT_CHO_MO_HOI_THOAI" rồi im. Hộp Lý Thừa Phong mở (có dòng Quay về môn phái) nhưng không bấm, đứng yên.

## Sửa 1 (lỗi chính, đứng yên): lua/modules/mod_su_mon.lua SafeTalk
Hiện tại: hộp đang mở mà khác scene hoặc xa NPC giao Q -> return "HOP_KHAC" và KHÔNG gọi đi đường => UseDichTram không bao giờ chạy lại để bấm dòng => đứng yên mãi.
Sửa: trong nhánh đó, gọi tiếp đi đường thay vì đứng chờ:
  local npcG = nil (raw: dùng nameUtf8OrRaw; không raw: ui.ToGame(nameUtf8OrRaw) khi khác "")
  local _, m = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, npcG)
  if m == "KET_CUNG" then return "KET_CUNG" end
  if m ~= "ARRIVED" then return "DI_" .. tostring(m) end
  return "HOP_KHAC"   -- tới nơi mà hộp vẫn là hộp khác: giữ như cũ
Thêm: nếu toạ độ đọc được là (0,0) (px == 0 and py == 0) thì KHÔNG dùng khoảng cách để quyết định; coi như "khác chỗ" nếu cùng scene mà hộp có dòng 990010 và không có dòng script phái (giống TalkGiver), ngược lại để TalkAt xử lý như cũ.
Kiểm các chỗ gọi SafeTalk/TalkGiver: trạng thái "DI_..." phải được xử lý như đang đi (không tính là lỗi, không đếm lần thử nhận Q).

## Sửa 2: lua/gauto_adapter.lua GetEdges, phái của mình
46r lấy my = KLQuest.MySectMap(); log cho thấy cạnh mv không có. Làm chắc hơn:
- Thêm GAutoAdapter.MySect (nil mặc định). Trong mod_su_mon.lua, ngay sau khi có sect = Q.MySectMap() hợp lệ ở bước chính, gán GAutoAdapter.MySect = sect.
- GetEdges: my = GAutoAdapter.MySect; nếu nil thì KLQuest.MySectMap() (pcall); nếu vẫn nil thì đọc Player:GetData("MEMPAI") trong pcall và tra KLQuest.MENPAI_MAP.
- Mỗi lần khoá cache cạnh đổi mà useDT bật: log 1 dòng "Dich tram: phai cua minh = <my> (nguon <MySect|KLQuest|MEMPAI|khong ro>), canh mv " .. (co|khong). Chỉ log khi key đổi (không log mỗi tick).
- Kiểm thêm: BFS chọn cạnh đầu tiên trong list có cùng số bước, cạnh mv phải được insert trước cạnh mp b>sc (46r đã làm, xác nhận lại).

## Sửa 3: lua/gauto_adapter.lua UseDichTram khi toạ độ (0,0)
Nếu p.X == 0 and p.Y == 0 (đọc toạ độ hỏng): bỏ nhánh "d > 3 => chạy / TrackStuck"; đi thẳng phần tìm NPC: ui.NpcFind(ui.ToGame(c.name), c.x, c.y, 10); thấy thì nói chuyện như nhánh tới nơi; không thấy thì chạy IssueRun như cũ. Log 1 lần mỗi key: "Dich tram: toa do doc (0,0), bo qua khoang cach, tim NPC truc tiep".

## Sửa 4: lua/kl3d_ui_helpers.lua KL3DUI.GetPos chẩn đoán (0,0)
Khi kết quả cuối là (0,0) (hoặc cả hai < 0.5): log 1 lần mỗi scene (bảng KL3DUI._pos0Logged[sc]):
"GetPos (0,0) map <sc>: Core='<chuỗi KL3D_SelfPos thô hoặc nil>' fixed=<true/false> Player:GetPos=<a>,<b> scale=<COORD_SCALE> loi=<lỗi pcall nếu có>".
Đọc Player:GetPos thô trong pcall riêng để lấy được lỗi. Nếu Core có cx,cy khác 0 mà fixed=false và kết quả cũ là (0,0) thì trả cx,cy của Core (Core là toạ độ hiển thị).

## Kiểm
Cú pháp Lua 5.0 cho 3 file. Ghi trong báo cáo từng chỗ đã sửa (file:dòng).
