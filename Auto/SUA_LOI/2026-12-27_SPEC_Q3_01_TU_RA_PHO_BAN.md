# SPEC Q3-01: Q3 Tô Châu, giết Sơn Trại Đại Vương xong thì tự ra phó bản

Ngày 27/12/2026. Sandy duyệt "Giao agy code" trên BẢN SAO (thẻ quyết định 27/12). Chưa duyệt: thay Auto đang chạy, commit, push.

Mục tiêu: "Sơn Trại Đại Vương" chết -> nhặt đồ -> tới cổng (10,21) -> Duyệt "Các hạ có chắc muốn rời khỏi phụ bản?". Bảng hiện ở mọi lúc khác trong map Q3 -> Huỷ.

## Yêu cầu
- R1. Nhận map Q3 theo tên đang hiện "Dã ngoại trại phỉ". Thêm hàm Core đọc số map client để xác nhận (80); hàm lỗi thì dùng tên và ghi log. Không loại trừ theo số GetSceneID(), kể cả 48.
- R2. Trong map Q3 dùng toạ độ thật từ Core và GetSceneID() hiện tại để đi đường, không ghi cứng 80.
- R3. Boss chết khi có MỘT trong hai: (a) đã thấy "Sơn Trại Đại Vương" trong lượt này và máu thật đúng 0, Core trả máu thô hoặc cờ chết, máu > 0 không được làm tròn thành 0; (b) sổ Q3 chuyển từ đang làm sang xong trong lúc đang ở map. Bỏ luật "biến mất là chết". Ghi trạng thái sổ lúc vào map và giữ qua lần nạp lại Auto. Vào map khi Q3 đã xong từ trước hoặc không có dữ liệu lúc vào: chỉ chấp nhận (a). Đang thấy boss còn máu thì không bao giờ đi ra.
- R4. Chỉ xử lý bảng khi ở map Q3 và đọc được chữ khớp ý "rời khỏi phụ bản"; không đọc được thì không Duyệt, ghi log. Boss chưa chết: Huỷ. Boss chết, đang chờ/nhặt: Huỷ. Boss chết, cờ đang ra đã bật, cách cổng tối đa 3 ô: Duyệt. Bấm qua Lua của bảng (ứng viên MessageBox_Self_OK_Clicked theo iAuto; hàm Huỷ phải dò), không dùng DoConfirm. Ô "Tự bấm đồng ý chuyển cảnh" không được xử lý bảng này trong map Q3; ngoài map Q3 giữ nguyên.
- R5. Dùng tự nhặt chung, chờ 5 giây, tối đa 8 giây (Sandy chốt 19/12). Túi đầy thì bỏ qua và đi ra. Kiểm toạ độ nhặt trong phó bản.
- R6. Khi đi ra tạm ngưng tự đánh, tự nhặt, theo sau; trả đúng trạng thái cũ sau khi ra, khi lỗi, khi dừng. Tới (10,21). Đã ở sẵn vùng cổng (x 8-13, y 19-24) mà không có bảng: bước ra rồi vào lại, ứng viên (11,28), cần kiểm đi được. Thử 3 lần cách 8 giây, tối đa 2 phút.
- R7. Nhân vật chết: tạm dừng, hồi sinh tính lại giờ. Trưởng nhóm ra trước: đã sang map khác là xong, còn trong map thì tự ra. Hết lượt: chỉ dừng Q3 và ghi log, không bỏ tích Q1/Q2.
- R8. Mỗi lần đổi trạng thái ghi một dòng log: tên map, số map server và client, toạ độ, tên và máu thô boss, sổ Q3, tên khung bảng, chữ bảng, nút đã bấm, lý do.
- Ràng buộc: Lua 5.0; dữ liệu tách theo nhân vật; hàm Core tìm bằng mẫu, có kiểm tra và __try, không khớp thì tự tắt.

## Ghi chú kỹ thuật (Claude đã rà)
1. `GetSceneID()` trong phó bản là số map SERVER, đổi mỗi lần vào (log: 66, 103, 64, 63, 95); số map client của Q3 là 80. Vì vậy mọi `sc == 80` hiện nay trong mod_q12_to_chau.lua không bao giờ đúng: InQ3PhoBan, EnsureGateScene, UpdateBossState (~640), StepQ3RaPhoBan (~820, `MoveTo(tx,ty,80,...)` ~900), chẩn đoán ~953. Phải dùng một hàm nhận map chung.
   So tên bằng cách bỏ dấu đã có trong module. Tên "đang hiện" lấy từ KL3DUI.SceneName (GetCurrentSceneName), không lấy tên tra theo số.
2. Hàm Core mới `KL3D_ClientMapId()` -> số (chuỗi) + trạng thái. GetCurrentSceneName của game: `55 8B EC 8B 0D <mgr> 56 8B 01 FF 50 3C 8B C8 8B 10 FF 12 8B 75 08 FF 70 04`. Tức mgr->vt[0x3C]() = scene, scene->vt[0]() = define, [define+4] = tên. Đăng ký hàm dạng `6A 00 68 <fn> 68 <va chuỗi>`. Dò fn từ chuỗi "GetCurrentSceneName", so đúng các byte trên rồi mới lấy <mgr>. Không ghi cứng địa chỉ. `[define+0]` = số map client là SUY LUẬN, chưa kiểm trong game. Vì vậy Lua phải tự hiệu chuẩn: ở map cố định (Tô Châu, GetSceneID()==1) số client phải bằng GetSceneID(). Đã hiệu chuẩn đúng: tên khớp VÀ số 80 mới là map Q3. Hiệu chuẩn sai hoặc chưa có hoặc hàm tắt: dùng tên, ghi log một lần.
3. Core `KL3D_ListMobs`/`KL3D_ReadMobHp` (dllmain.cpp ~1629-1800) làm tròn máu phần trăm, boss dưới 0,5% thành 0. Không đổi định dạng cũ vì nhiều module dùng. Thêm hàm mới (vd `KL3D_MobHpRaw(sid)` -> chuỗi máu thô float đủ chữ số, cờ chết nếu chắc chắn, trạng thái) hoặc trường thêm không phá bộ tách hiện có.
4. `KL3DUI.GetPos` ngoài danh sách IsFixedSceneForCorePos dùng Player:GetPos()/1.6, ở map phó bản 128x128 sai khoảng 2,5 lần. `KL3D_SelfPos` của Core là toạ độ thật. Cho map Q3 dùng toạ độ Core trong GetPos để sửa cả LootBoxStep; chỉ đổi cho map Q3, map khác giữ nguyên.
5. Đi đường mẫu: mod_su_mon.lua ~1916-1941, `AutoRunToTarget(x, y)` hai tham số, lặp mỗi 2,5 s. Kiểm GAutoAdapter MoveTo (~894) với số map server hiện tại; nếu không chắc thì theo mẫu này.
6. Bảng: ứng viên `MessageBox_Self`, môi trường `MessageBox_Self_Env`. Đọc chữ `MessageBox_Self_Text:GetText()` (Lua 5.0 cho gọi phương thức của đối tượng game; cấm `s:method()` trên chuỗi). Hiện: `this:IsVisible()`. OK: `MessageBox_Self_OK_Clicked()`. Chạy bằng setfenv với env của bảng hoặc cách module đang làm, không làm bẩn _G. Tên hàm Huỷ chưa biết: dò các tên hợp lý có thật trong env (Cancel_Clicked, Cancel_Click, Close_Clicked...), ghi log danh sách khoá kiểu function của env một lần khi bảng Q3 hiện. Không có hàm nào thì ẩn bảng và ghi log, không bao giờ rơi sang OK. Sau khi bấm phải kiểm bảng đã đóng, không coi là xong khi chưa kiểm; ra xong chỉ khi đã sang map khác.
   `DoConfirm` là phương thức của đối tượng GuildCity, không phải hàm toàn cục. Không sửa chung vì các module khác sẽ bị bật theo.
7. `Q3_BOSS_KEYS` không có tên boss thật; điều kiện (a) chỉ nhận đúng "Sơn Trại Đại Vương" (so sau khi bỏ dấu).
8. MainForm.cs: ~6134 TuNhat, ~6503 Theo sau, ~6512-6513 DoConfirm + ExitConfirmGate, ~6211/6265 goHomeBagFull bỏ qua Step, ~6391-6404 `Q12_DUNG*` bỏ tích cả Q1/Q2/Q3 còn `Q12_XONG_Q3` chỉ dừng Q3. Bổ sung trạng thái riêng cho "Q3 hết lượt ra". Ưu tiên cho tạm ngưng nằm phía Lua (cờ mà AutoLoot/theo sau đọc) để đỡ sửa C#. Túi đầy khi đang ở map Q3 không được chặn bước ra.
9. Theo KL3DAuto.Step, module đứng trước ModQ12 (QBang, SuMon...) có thể chiếm bước. Không đổi thứ tự; nhưng luật Huỷ bảng (R4) phải chạy từ ExitConfirmGate, không phụ thuộc Step.
10. Giữ qua nạp lại: ghi file riêng theo nhân vật cùng cách mod_su_mon lưu `kl3d_sm_<tên>.txt`; kèm số map server và giờ, để lượt vào khác hoặc file cũ không bị dùng nhầm. Lua nạp lại khi reload mỗi khi file đổi, State có thể mất.
11. Q1/Q2, Q bang (ModQBang có luồng ra phó bản riêng) và mọi module khác không được đổi hành vi.

## Kiểm trong game (Sandy làm sau)
Lướt qua cổng lúc mới vào; lướt qua lúc đánh; boss dưới 0,5% máu; boss chết rồi ra và trả Q; boss chết ngoài tầm nhìn; thành viên theo đội; nạp lại Auto giữa trận và sau khi boss chết; bảng khác ngoài map Q3.
