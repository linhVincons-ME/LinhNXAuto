# Báo cáo 46n sửa lần 1 (review của Claude)

## 1. Thay đổi đã thực hiện
- **`lua/modules/mod_q12_to_chau.lua` (`StepQ3RaPhoBan`, dòng 563–571):**
  - Tách nhánh đầu hàm thành 2 kiểm tra:
    - `if not C.Q3 then st.q3pb = nil return nil end`: vẫn xoá `st.q3pb` và trả `nil` khi tắt Q3.
    - `if not ui or ui.GetScene() ~= 80 then return nil end`: không xoá `st.q3pb`, chỉ trả `nil` để B0 xử lý như cũ và khi vào Tô Châu (`inToChau`) đoạn `if st.q3pb ~= nil` trong `StepNhanTra` ghi log `"Q3 đã ra khỏi phó bản, về Tô Châu."` rồi mới xoá `st.q3pb`.
  - Không thay đổi bất kỳ phần nào khác trong file.
- **`SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (mục 46n, dòng 2900):**
  - Thêm 1 dòng ở cuối mục 46n: `Sửa review: không xoá trạng thái ra phó bản khi đang đổi map, để log 'đã ra khỏi phó bản' hiện đúng.`

## 2. Rà soát
- Đã đọc lại trực tiếp các dòng vừa sửa ở cả hai file.
- Cú pháp đúng chuẩn Lua 5.0.1.
- Không chạy lệnh terminal theo yêu cầu brief.
