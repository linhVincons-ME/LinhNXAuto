# SPEC BUILD-01 (30/12/2026): Build lại và bảo đảm Update chạy được

**Yêu cầu bắt buộc của Sandy (30/12/2026): mỗi lần build / phát hành, Update phải chạy được.** Bản cũ phải lên được bản mới, bản mới phải lên được bản sau. Chưa qua danh sách kiểm ở mục 4 thì chưa phát hành.

## 1. Cơ chế hiện tại

| | `Auto\Update_Auto.bat` | `Release\Update_LinhNXAuto.bat` + `.ps1` |
|---|---|---|
| Dùng cho | thư mục git, chạy `bin\KL3DAuto.Gui.exe` | exe đơn `LinhNXAuto.exe` |
| Nguồn | `git fetch` + `merge --ff-only origin/main` | theo thứ tự: `DirectZipUrl`, `Token` (zip nhánh main), git |
| So phiên bản | mã commit | mã commit trong `version.txt` (`DirectZipUrl`: luôn tải) |
| Tạo exe | build tại máy; build lỗi thì dùng exe có sẵn trong git | build tại máy; lỗi thì giữ exe cũ (kiểu git: exe có sẵn trong git) |
| Giữ dữ liệu | `KL3DAuto.ini`, `KL3DAuto.accounts`, `kl3d_*.txt`, `logs` | như bên trái, vì chỉ thay exe và file update |
| Bản cũ | `bin\*.prev.*` | `LinhNXAuto.prev.exe` |

Máy người dùng cần .NET Framework 4 (có sẵn trên Windows). Không có Visual C++ thì dùng `bin\KL3DAuto.Core.dll` trong mã nguồn, nên **`bin/` và `Release/LinhNXAuto.exe` trong git phải là bản build mới nhất**.

## 2. Lỗi tìm thấy

- **L1. Báo "Cap nhat that bai" dù đã cập nhật xong** (kiểu tải zip / Token). Update ghi đè chính `Update_LinhNXAuto.bat` đang chạy. Zip của GitHub đưa file `.bat` xuống dòng kiểu LF (1320 byte), file trên máy là CRLF (1360 byte), nên cmd đọc tiếp sai chỗ và ra mã lỗi giả. Đã tái hiện bằng zip thật tải từ GitHub.
- **L2. Đóng Auto quá vội.** `Stop-LinhNXAuto` chỉ chờ 2 giây rồi ép tắt, có thể mất cấu hình chưa lưu. Nó đóng mọi `LinhNXAuto.exe` theo tên, kể cả bản ở thư mục khác.
- **L3. Auto chạy quyền Admin, Update thường không có quyền Admin**, nên không đóng được Auto. Update chạy tiếp rồi hỏng ở bước chép exe, thông báo khó hiểu.
- **L4. Kiểu zip / Token đóng Auto trước khi build.** Build lỗi thì Auto bị tắt luôn, không mở lại.

## 3. Cách sửa

- **S1.** `.gitattributes` ở gốc kho: `*.bat text eol=crlf`. Zip của GitHub sẽ ra CRLF.
- **S2.** `Update_LinhNXAuto.ps1`, hàm `Copy-NeuKhac`: nội dung giống nhau thì không ghi. **Không sửa `Update_LinhNXAuto.bat`**: nó đang chạy lúc bị thay, đổi 1 byte là bản cũ báo lỗi giả ở lần cập nhật đó. Mọi thay đổi đặt trong `.ps1`.
- **S3.** `Stop-LinhNXAuto([string]$exePath)`:
  - chỉ xét tiến trình `LinhNXAuto` có `Path` trùng `$exePath` (không phân biệt hoa thường), hoặc không đọc được `Path` (Auto chạy quyền cao hơn);
  - gửi `CloseMainWindow`, chờ tối đa 15 giây, thoát sớm khi đã đóng;
  - còn chạy thì in lời nhắc đóng Auto bằng tay, chờ thêm tối đa 120 giây;
  - vẫn còn thì `throw` "LinhNXAuto van dang chay, chua thay gi. Hay dong Auto roi chay lai.";
  - **không bao giờ ép tắt**. Trả `$true` nếu đã đóng ít nhất một tiến trình, `$false` nếu không có.
- **S4.** Kiểu zip và Token: tải, giải nén, build ở thư mục tạm **trước**, rồi mới đóng Auto và chép exe. `Invoke-BuildFromSource` gọi `Stop-LinhNXAuto` ngay trước bước chép khi `$builtExe` khác `$destExe`. Kiểu git vẫn đóng trước (merge thay chính exe đó).
- **S5.** `$wasRunning` dùng chung cấp script. Có lỗi sau khi đã đóng Auto thì in `[LOI] <lý do>`, mở lại `LinhNXAuto.exe` nếu `AutoStart=1` và file còn, rồi `exit 1`. Không in dấu vết lỗi dài của PowerShell. Các `finally` dọn thư mục tạm giữ nguyên.
- Giữ tương thích PowerShell 5.1, chữ không dấu trong script. Không in `Token`.
- `Release\Update_LinhNXAuto.ps1` là bản chép của `Auto\Update_LinhNXAuto.ps1`, `Build_Standalone.bat` tự chép.

Không đi qua Core.dll: cập nhật là việc với file trên Windows, không có hàm game tương ứng.

## 4. Danh sách kiểm trước khi phát hành (bắt buộc)

Thử trên bản sao với kho giả, không thử trên thư mục Auto đang chạy.

1. Build đủ `Build_Auto.bat`, `Build_Standalone.bat` từ đúng main; commit `bin/` và `Release/`.
2. `Update_Auto.bat` từ bản đang phát hành lên bản mới.
3. `Update_LinhNXAuto.bat` kiểu git, từ bản đang phát hành lên bản mới.
4. `Update_LinhNXAuto.bat` kiểu zip, dùng zip **thật tải từ GitHub**, mã trả về phải là 0.
5. Chạy lại bằng `/thu`: báo đã mới nhất.
6. Từ bản mới lên một bản sau giả.
7. `KL3DAuto.ini`, `KL3DAuto.accounts`, `kl3d_*.txt`, `logs` còn nguyên.
8. Mất mạng, zip hỏng, build lỗi: mã trả về khác 0, exe cũ còn nguyên (kiểu git: exe trong git).
9. Auto đang mở: được đóng bình thường, không bị ép tắt. Đóng không được thì dừng, chưa thay gì.
10. `Update_LinhNXAuto.bat` không đổi byte nào so với bản đang phát hành.

## 5. Kết quả lần này

(điền sau khi thử)
