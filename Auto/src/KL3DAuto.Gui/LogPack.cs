using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace KL3DAuto.Gui
{
    internal static class LogPacker
    {
        private static readonly Regex LogFileRegex = new Regex(
            @"^(Auto|Loi)_(\d{4}-\d{2}-\d{2})\.log$",
            RegexOptions.IgnoreCase | RegexOptions.Compiled);

        private static readonly Regex LoginStartRegex = new Regex(
            @"Bắt đầu đăng nhập (.+?) \(",
            RegexOptions.Compiled);

        private static readonly Regex AddProfileRegex = new Regex(
            @"thêm profile ""[^""]*"" \((.+?)\)\.",
            RegexOptions.Compiled);

        public static string CleanName(string s)
        {
            if (string.IsNullOrEmpty(s)) return string.Empty;
            string pre = s.Trim().Replace('đ', 'd').Replace('Đ', 'D');
            string norm = pre.Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder(20);
            for (int i = 0; i < norm.Length && sb.Length < 20; i++)
            {
                char c = norm[i];
                if (CharUnicodeInfo.GetUnicodeCategory(c) == UnicodeCategory.NonSpacingMark)
                    continue;
                if (char.IsWhiteSpace(c))
                {
                    sb.Append('_');
                }
                else if ((c >= 'A' && c <= 'Z')
                    || (c >= 'a' && c <= 'z')
                    || (c >= '0' && c <= '9')
                    || c == '-'
                    || c == '_')
                {
                    sb.Append(c);
                }
            }
            return sb.ToString();
        }

        private static string ReadAllTextShared(string path)
        {
            using (var fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
            using (var sr = new StreamReader(fs, Encoding.UTF8, true))
            {
                return sr.ReadToEnd();
            }
        }

        private static void CollectLoginNames(string text, HashSet<string> seen, List<string> target)
        {
            if (string.IsNullOrEmpty(text)) return;
            MatchCollection m1 = LoginStartRegex.Matches(text);
            for (int i = 0; i < m1.Count; i++)
            {
                string val = m1[i].Groups[1].Value.Trim();
                if (val.Length == 0 || val.IndexOf("***", StringComparison.Ordinal) >= 0) continue;
                if (seen.Add(val)) target.Add(val);
            }
            MatchCollection m2 = AddProfileRegex.Matches(text);
            for (int i = 0; i < m2.Count; i++)
            {
                string val = m2[i].Groups[1].Value.Trim();
                if (val.Length == 0 || val.IndexOf("***", StringComparison.Ordinal) >= 0) continue;
                if (seen.Add(val)) target.Add(val);
            }
        }

        private static string MaskContent(string text, IList<string> names, string winUser)
        {
            string r = LogMask.MaskNames(text ?? string.Empty, names);
            r = LogMask.MaskWindowsPath(r);
            if (!string.IsNullOrEmpty(winUser) && winUser.Length >= 3)
                r = LogMask.ReplaceWholeWordIgnoreCase(r, winUser, "***");
            return r;
        }

        private static string GetUniqueZipPath(string outDir, string baseName)
        {
            string candidate = Path.Combine(outDir, baseName + ".zip");
            if (!File.Exists(candidate)) return candidate;
            int idx = 2;
            while (true)
            {
                candidate = Path.Combine(outDir, string.Format("{0}_{1}.zip", baseName, idx));
                if (!File.Exists(candidate)) return candidate;
                idx++;
            }
        }

        public static string Pack(
            string logDir,
            string outDir,
            string nhan,
            int soNgay,
            string thongTin,
            IList<string> tenDangNhap,
            DateTime now,
            string tenWindows = null)
        {
            if (string.IsNullOrEmpty(outDir))
                throw new ArgumentException("Thư mục đích không hợp lệ.", "outDir");

            int days = soNgay < 1 ? 1 : soNgay;
            DateTime maxDate = now.Date;
            DateTime minDate = maxDate.AddDays(-(days - 1));

            var matchedFiles = new List<string>();
            if (!string.IsNullOrEmpty(logDir) && Directory.Exists(logDir))
            {
                string[] allFiles = Directory.GetFiles(logDir);
                for (int i = 0; i < allFiles.Length; i++)
                {
                    string f = allFiles[i];
                    string name = Path.GetFileName(f);
                    if (string.IsNullOrEmpty(name)) continue;
                    Match m = LogFileRegex.Match(name);
                    if (!m.Success) continue;
                    DateTime fileDate;
                    if (!DateTime.TryParseExact(
                        m.Groups[2].Value,
                        "yyyy-MM-dd",
                        CultureInfo.InvariantCulture,
                        DateTimeStyles.None,
                        out fileDate))
                        continue;
                    if (fileDate >= minDate && fileDate <= maxDate)
                        matchedFiles.Add(f);
                }
                matchedFiles.Sort(delegate(string a, string b)
                {
                    return string.Compare(Path.GetFileName(a), Path.GetFileName(b), StringComparison.OrdinalIgnoreCase);
                });
            }

            var rawLogs = new List<KeyValuePair<string, string>>(matchedFiles.Count);
            var seenNames = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var maskList = new List<string>();

            if (tenDangNhap != null)
            {
                for (int i = 0; i < tenDangNhap.Count; i++)
                {
                    string u = tenDangNhap[i];
                    if (string.IsNullOrEmpty(u)) continue;
                    u = u.Trim();
                    if (u.Length == 0 || u.IndexOf("***", StringComparison.Ordinal) >= 0) continue;
                    if (seenNames.Add(u)) maskList.Add(u);
                }
            }

            // Lượt 1: đọc mọi file log hợp lệ và quét tên đăng nhập cũ
            for (int i = 0; i < matchedFiles.Count; i++)
            {
                string f = matchedFiles[i];
                string content = ReadAllTextShared(f);
                rawLogs.Add(new KeyValuePair<string, string>(Path.GetFileName(f), content));
                CollectLoginNames(content, seenNames, maskList);
            }

            string winUser = tenWindows != null ? tenWindows : Environment.UserName;

            string cleanNhan = CleanName(nhan);
            if (string.IsNullOrEmpty(cleanNhan)) cleanNhan = "KHONG_RO";

            Directory.CreateDirectory(outDir);
            string baseName = string.Format("LOG_{0}_{1:yyyyMMdd-HHmmss}", cleanNhan, now);
            string destPath = GetUniqueZipPath(outDir, baseName);
            string tmpPath = destPath + ".tmp";

            var utf8NoBom = new UTF8Encoding(false);
            try
            {
                using (var fs = new FileStream(tmpPath, FileMode.Create, FileAccess.Write, FileShare.None))
                using (var zip = new ZipArchive(fs, ZipArchiveMode.Create, false))
                {
                    // Lượt 2: che và ghi THONG_TIN.txt
                    string maskedInfo = MaskContent(thongTin ?? string.Empty, maskList, winUser);
                    ZipArchiveEntry infoEntry = zip.CreateEntry("THONG_TIN.txt", CompressionLevel.Optimal);
                    using (var es = infoEntry.Open())
                    using (var sw = new StreamWriter(es, utf8NoBom))
                    {
                        sw.Write(maskedInfo);
                    }

                    // Lượt 2: che và ghi từng file log
                    for (int i = 0; i < rawLogs.Count; i++)
                    {
                        string maskedLog = MaskContent(rawLogs[i].Value, maskList, winUser);
                        ZipArchiveEntry entry = zip.CreateEntry(rawLogs[i].Key, CompressionLevel.Optimal);
                        using (var es = entry.Open())
                        using (var sw = new StreamWriter(es, utf8NoBom))
                        {
                            sw.Write(maskedLog);
                        }
                    }
                }

                if (File.Exists(destPath))
                    destPath = GetUniqueZipPath(outDir, baseName);
                File.Move(tmpPath, destPath);
                return destPath;
            }
            catch
            {
                try
                {
                    if (File.Exists(tmpPath)) File.Delete(tmpPath);
                }
                catch { }
                throw;
            }
        }
    }

    internal sealed class LogPackForm : Form
    {
        private readonly string _logDir;
        private readonly string _phienLine;
        private readonly string _nhanMay;
        private readonly IList<string> _charLines;
        private readonly IList<string> _tenDangNhap;
        private readonly Action _onBeforePack;

        private readonly TextBox _txtNguoiGui;
        private readonly NumericUpDown _numSoNgay;
        private readonly TextBox _txtMoTa;
        private readonly Button _btnPack;
        private readonly Button _btnClose;

        private static string NguoiGuiFilePath
        {
            get
            {
                return Path.Combine(
                    Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "LinhNXAuto"),
                    "nguoi_gui.txt");
            }
        }

        public LogPackForm(
            string logDir,
            string phienLine,
            string nhanMay,
            IList<string> charLines,
            IList<string> tenDangNhap,
            Action onBeforePack,
            Icon appIcon)
        {
            _logDir = logDir;
            _phienLine = phienLine ?? string.Empty;
            _nhanMay = nhanMay ?? string.Empty;
            _charLines = charLines;
            _tenDangNhap = tenDangNhap;
            _onBeforePack = onBeforePack;

            Text = "Đóng gói log gửi lỗi";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.CenterParent;
            Font = new Font("Tahoma", 8.25f);
            ClientSize = new Size(420, 296);
            if (appIcon != null) Icon = appIcon;

            var lblNguoiGui = new Label
            {
                Text = "Tên người gửi:",
                Location = new Point(12, 15),
                AutoSize = true
            };
            _txtNguoiGui = new TextBox
            {
                Location = new Point(112, 12),
                Size = new Size(180, 21),
                Text = LoadNguoiGui()
            };

            var lblSoNgay = new Label
            {
                Text = "Số ngày:",
                Location = new Point(300, 15),
                AutoSize = true
            };
            _numSoNgay = new NumericUpDown
            {
                Location = new Point(354, 12),
                Size = new Size(52, 21),
                Minimum = 1,
                Maximum = 7,
                Value = 3
            };

            var lblMoTa = new Label
            {
                Text = "Mô tả lỗi (lúc mấy giờ, nhân vật nào, đang chạy gì):",
                Location = new Point(12, 44),
                AutoSize = true
            };
            _txtMoTa = new TextBox
            {
                Location = new Point(12, 64),
                Size = new Size(394, 146),
                Multiline = true,
                ScrollBars = ScrollBars.Vertical,
                AcceptsReturn = true
            };

            var lblNote = new Label
            {
                Text = "Tên đăng nhập và mật khẩu không nằm trong file. Tên nhân vật được giữ lại.",
                Location = new Point(12, 218),
                Size = new Size(394, 30),
                ForeColor = Color.DimGray
            };

            _btnPack = new Button
            {
                Text = "Tạo file zip",
                Location = new Point(226, 256),
                Size = new Size(92, 26)
            };
            _btnPack.Click += BtnPack_Click;

            _btnClose = new Button
            {
                Text = "Đóng",
                DialogResult = DialogResult.Cancel,
                Location = new Point(324, 256),
                Size = new Size(82, 26)
            };

            Controls.AddRange(new Control[]
            {
                lblNguoiGui, _txtNguoiGui,
                lblSoNgay, _numSoNgay,
                lblMoTa, _txtMoTa,
                lblNote,
                _btnPack, _btnClose
            });
            CancelButton = _btnClose;
        }

        private static string LoadNguoiGui()
        {
            try
            {
                string path = NguoiGuiFilePath;
                if (File.Exists(path))
                    return File.ReadAllText(path, Encoding.UTF8).Trim().Trim('\uFEFF');
            }
            catch { }
            return string.Empty;
        }

        private static void SaveNguoiGui(string name)
        {
            try
            {
                string path = NguoiGuiFilePath;
                string dir = Path.GetDirectoryName(path);
                if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
                File.WriteAllText(path, (name ?? string.Empty).Trim(), new UTF8Encoding(false));
            }
            catch { }
        }

        private string BuildThongTin(string nguoiGui, DateTime now)
        {
            var sb = new StringBuilder();
            sb.Append("nguoi_gui=").Append(LogPacker.CleanName(nguoiGui)).Append("\r\n");
            sb.Append("nhan=").Append(_nhanMay ?? string.Empty).Append("\r\n");
            sb.Append("gio_dong_goi=").Append(now.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture)).Append("\r\n");
            if (!string.IsNullOrEmpty(_phienLine))
                sb.Append(_phienLine).Append("\r\n");
            else
                sb.Append("PHIEN: (chưa có)\r\n");

            sb.Append("\r\n--- Nhan vat ---\r\n");
            if (_charLines != null && _charLines.Count > 0)
            {
                for (int i = 0; i < _charLines.Count; i++)
                {
                    string ln = _charLines[i];
                    if (ln != null) sb.Append(ln).Append("\r\n");
                }
            }
            else
            {
                sb.Append("(không có cửa sổ game đang gắn)\r\n");
            }

            sb.Append("\r\n--- Mo ta loi ---\r\n");
            sb.Append((_txtMoTa.Text ?? string.Empty).Trim()).Append("\r\n");
            return sb.ToString();
        }

        private void BtnPack_Click(object sender, EventArgs e)
        {
            _btnPack.Enabled = false;
            try
            {
                string nguoiGui = (_txtNguoiGui.Text ?? string.Empty).Trim();
                SaveNguoiGui(nguoiGui);

                if (_onBeforePack != null) _onBeforePack();
                ErrorLog.Flush(true);

                DateTime now = DateTime.Now;
                string thongTin = BuildThongTin(nguoiGui, now);
                string desktop = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
                string zipPath = LogPacker.Pack(
                    _logDir,
                    desktop,
                    _nhanMay,
                    (int)_numSoNgay.Value,
                    thongTin,
                    _tenDangNhap,
                    now);

                try
                {
                    Process.Start("explorer.exe", "/select,\"" + zipPath + "\"");
                }
                catch { }

                MessageBox.Show(
                    this,
                    "Đã tạo file:\n" + zipPath + "\n\nGửi file này cho Sandy qua Zalo.",
                    "Đóng gói log gửi lỗi",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                ErrorLog.ReportException("LogPackForm", ex);
                MessageBox.Show(
                    this,
                    "Lỗi đóng gói log: " + ex.Message,
                    "Lỗi",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
            }
            finally
            {
                if (!IsDisposed) _btnPack.Enabled = true;
            }
        }
    }
}
