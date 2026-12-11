# Quy tắc dự án KiemLongAuto (Sandy)

1. **Ưu tiên tiêm vào DLL (Sandy, 05/12/2026).** Mọi chức năng phải đi qua `KL3DAuto.Core.dll` trước tiên:
   - gọi hàm của chính game, chạy trên luồng game;
   - địa chỉ hàm dò bằng RTTI hoặc mẫu byte, không ghi cứng;
   - kiểm tra trước khi dùng; không khớp thì tự tắt và trả lý do.
   Chỉ khi game không có hàm phù hợp mới dùng Lua/UI, và phải ghi rõ lý do trong tài liệu.
2. Không ghi byte thô ra socket. Gói tin phải dựng bằng đối tượng gói của game và gửi qua hàm mạng của game.
3. Chỉ đụng vào tiến trình game. Không đụng anti-cheat. Không chép code crack hay bản quyền của auto khác, chỉ viết lại hành vi.
4. Lua 5.0.1:
   - Không dùng `#`, toán tử `%`, `gmatch`/`match`, `...`, `s:method()`.
   - Không đặt tên biến `L` rồi theo sau là `[`.
   - Chuỗi không chứa dấu `\`; dùng `string.char(92)` thay thế.
   - Kiểm tra biên dịch ngay trong game (io.open + loadstring).
5. Cấu hình tách theo từng nhân vật. Ô mới trên GUI thêm vào CUỐI nhóm cha để không lệch thứ tự ô của .ini kiểu cũ.
6. Mỗi thay đổi ghi vào `THAY_DOI_VA_SUA_LOI.md`. Chỉ commit hoặc push khi Sandy yêu cầu.
7. Mọi file .md đặc tả/review/phân tích sửa lỗi (SPEC, REVIEW, PHANTICH) đều lưu trong thư mục `SUA_LOI/`, tên `yyyy-MM-dd_LOAI_TEN.md`, và thêm 1 dòng vào mục lục `SUA_LOI/README.md`. Không để file sửa lỗi ở thư mục gốc.
