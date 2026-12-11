# SPEC cho agy: Buff Nga My không hồi máu cho Tiểu Linh
Claude phân tích 11/12 23:3x. agy code. Changelog mục mới 45b (NM-03). Lua 5.0.1 rules.

## Bằng chứng
- Log 23:24:58 và 23:25:58: "[ZzTiểuLinhzZ] Buff Nga My: cần hồi máu (HP 22%) nhưng không tìm thấy/không dùng được chiêu hồi (Thanh Tâm / Xung Hư Dưỡng Khí)".
- ini Tiểu Linh: cboxNMBuff=1, cboxNMBanThan=1, ui.cboNMSkill="Tự động".
- kl3d_ui_helpers.lua ~1696 CastNmHeal: chỉ thử Thanh Tâm / Tĩnh Tâm (tên) rồi Xung Hư Dưỡng Khí (tên hoặc id 407).
  44t từng thêm Hồi Thiên Thuật (411) / Trị Liệu Sơ Cấp (245), 44u đã BỎ hai chiêu này. Tiểu Linh không có (hoặc không bấm được) Thanh Tâm lẫn 407.
=> Chế độ "Tự động" không có chiêu nào dùng được cho nhân vật này. Sandy chọn chiêu trong ô "Tự động" (44v) là cách sửa ngay.

## Sửa (để lần sau tự chẩn đoán được)
### N1. Log danh sách chiêu khi không tìm thấy chiêu hồi
- Trong LogNmMiss (≤ 1 lần/10 phút, khoá "nmskills"): duyệt EnumAction(i,"skill") như FindAndCastSkill, ghi 1 dòng
  "Buff Nga My: chiêu đang có: <id>-<tên>, <id>-<tên>, ..." (tên chuyển ToGame như log khác, cắt tối đa 600 ký tự).
### N2. Thử chiêu đã chọn trước, báo rõ nếu chiêu đã chọn không bấm được
- CastNmHeal(skillId): nếu skillId > 0 mà FindAndCastSkill(nil, id) thất bại → log 1 lần/60 s "Buff Nga My: chiêu #id đã chọn không dùng được (chưa học / hết MP / đang hồi chiêu)".
### N3. Ô chọn chiêu phải có cả chiêu hồi máu
- Kiểm MainForm.cs RefreshSkillListsUi: _cboNMSkill đổ từ list.attackSkills. Nếu danh sách đó chỉ có chiêu đánh (không có chiêu hỗ trợ/hồi máu)
  thì đổ thêm toàn bộ chiêu từ KL3DUI.ListSkills() (mọi EnumAction "skill"), để Sandy chọn được Hồi Thiên Thuật / Trị Liệu nếu đúng là chiêu hồi.

## Kiểm thử
luac -p + quét Lua 5.0; build GUI (N3). Tiểu Linh HP < 80%: có dòng "Buff Nga My: <chiêu> cho bản thân", hoặc dòng danh sách chiêu để Claude chọn đúng.

## Cập nhật 23:3x – Sandy xác nhận chiêu Nga My
- Xung Hư Dưỡng Khí = chiêu buff máu (Tiểu Linh CÓ chiêu này). Phật Quang Phổ Chiếu = hồi máu tổ đội, dùng theo ô "P.Quang" (giây).
- Hồi Thiên Thuật: LOẠI TRỪ, không bao giờ dùng (kể cả khi ở chế độ chọn tay, bỏ khỏi danh sách ô chọn). Không thêm lại 411/245.
=> Tiểu Linh có Xung Hư Dưỡng Khí mà Auto vẫn báo "không tìm thấy/không dùng được". CastNmHeal → FindAndCastSkill(NM_XHDK_KEYS, 407) trả false,
   nghĩa là: (a) không khớp tên/ID (id 407 chưa được xác minh trong game; tên trong game có thể khác dấu/khác cách viết), hoặc
   (b) act:DoAction() ném lỗi (pcall false) – vd cần mục tiêu thân thiện, hết MP, đang hồi chiêu.
### N4. Chẩn đoán đúng chỗ
- Trong FindAndCastSkill khi được gọi từ CastNmHeal: nếu có mục khớp nhưng DoAction lỗi → log 1 lần/60 s "Buff Nga My: thấy <id>-<tên> nhưng DoAction lỗi: <err>".
- N1 (danh sách chiêu) giữ nguyên: in id + tên của MỌI EnumAction "skill" để xác định id/tên thật của Xung Hư Dưỡng Khí. Sau khi có, Claude sẽ cập nhật id 407.
- So khớp tên: thêm từ khoá ngắn "dưỡng khí", "duong khi" vào NM_XHDK_KEYS (vẫn đủ riêng cho Nga My).
### N5. Phật Quang Phổ Chiếu
- RunNgaMyBuff đang dùng K{"phật quang","phat quang"} theo ô P.Quang: giữ nguyên (khớp "Phật Quang Phổ Chiếu"). Thêm log khi cast được / khi tick P.Quang mà không tìm thấy chiêu (1 lần/60 s).

## Cập nhật 12/12 00:2x – log 45b
- "Buff Nga My: chiêu đang có: ... 406-Phật Quang Phổ Chiếu, 407-Xung Hư Dưỡng Khí, ... 411-Hồi Thiên Thuật ..." → id 407 ĐÚNG, Tiểu Linh có chiêu.
- Nhưng vẫn "không tìm thấy/không dùng được" (00:05–00:14) và KHÔNG có dòng "DoAction lỗi".
  Trong FindAndCastSkill (kl3d_ui_helpers.lua ~1585) chỉ còn 1 đường trả false im lặng: khớp (hit) nhưng `type(act.DoAction) ~= "function"`.
### N6
- Khi hit mà không có act.DoAction: log 1 lần/60 s "Buff Nga My: thấy <id>-<tên> nhưng không có DoAction (kiểu <type(act)>)",
  rồi thử lần lượt act:DoSubAction(), và cách dùng chiêu theo nút phím tắt như CastSkillKey (gắn chiêu vào ô tạm rồi DoAction như bên dùng vật phẩm "tam:DoAction", ~795–814).
- Log mỗi lần cast Xung Hư Dưỡng Khí thành công/thất bại kèm cách đã dùng.
