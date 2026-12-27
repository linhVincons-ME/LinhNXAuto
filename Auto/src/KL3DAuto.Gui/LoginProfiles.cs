using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Windows.Forms;
using KL3DAuto.Bridge;

namespace KL3DAuto.Gui
{
    // ===========================================================================
    // G-Login (06/12, Sandy): Quản lý profile đăng nhập + mở Update client.
    // - Profile lưu ở bin\KL3DAuto.accounts (đã có trong .gitignore, KHÔNG commit).
    // - Mật khẩu mã hoá DPAPI (CurrentUser): chỉ đúng user Windows trên đúng máy này giải được.
    // - Mật khẩu KHÔNG bao giờ ghi vào log / KL3DAuto.ini / tiêu đề cửa sổ.
    // - Tự đăng nhập (gọi hàm GameProduceLogin của game qua Core.dll) làm ở bước sau,
    //   xem PHAN_TICH_G_LOGIN.md mục 5.3, 5.4.
    // ===========================================================================

    public sealed class LoginProfile
    {
        public string Name = "";
        public string User = "";
        public string PassEnc = "";     // base64 DPAPI, rỗng = chưa nhập
        public string Area = "";        // tên cụm (theo _Patch_\LoginServer.txt)
        public string Server = "";      // tên server
        public int RoleIndex = 1;       // 1..3; 0 = dừng ở màn chọn nhân vật
        public string RoleName = "";    // ưu tiên chọn theo tên nếu có
        public string GameDir = "";     // rỗng = dùng thư mục ở tab Tiện ích
        public bool Enabled = true;
        public bool AutoRelog = false;
        public bool ResumeAutoOnRelog = false;   // SAFE-02 (46d): đăng nhập lại do rớt thì tự chạy tiếp auto (mặc định tắt)

        public LoginProfile Clone() { return (LoginProfile)MemberwiseClone(); }
    }

    public static class LoginProfileStore
    {
        public static readonly string FilePath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KL3DAuto.accounts");
        private static readonly byte[] Entropy = Encoding.UTF8.GetBytes("LinhNXAuto.GLogin.v1");

        public static string Protect(string plain)
        {
            if (string.IsNullOrEmpty(plain)) return "";
            byte[] raw = Encoding.UTF8.GetBytes(plain);
            try { return Convert.ToBase64String(ProtectedData.Protect(raw, Entropy, DataProtectionScope.CurrentUser)); }
            finally { Array.Clear(raw, 0, raw.Length); }
        }

        // Trả null nếu không giải được (file chép từ máy/user khác).
        public static string Unprotect(string enc)
        {
            if (string.IsNullOrEmpty(enc)) return "";
            try
            {
                byte[] raw = ProtectedData.Unprotect(Convert.FromBase64String(enc), Entropy, DataProtectionScope.CurrentUser);
                try { return Encoding.UTF8.GetString(raw); }
                finally { Array.Clear(raw, 0, raw.Length); }
            }
            catch { return null; }
        }

        public static List<LoginProfile> Load()
        {
            var list = new List<LoginProfile>();
            if (!File.Exists(FilePath)) return list;
            LoginProfile cur = null;
            foreach (string line0 in File.ReadAllLines(FilePath, Encoding.UTF8))
            {
                string line = line0.Trim();
                if (line.Length == 0 || line.StartsWith(";")) continue;
                if (line.StartsWith("[") && line.EndsWith("]")) { cur = new LoginProfile(); list.Add(cur); continue; }
                if (cur == null) continue;
                int eq = line.IndexOf('=');
                if (eq <= 0) continue;
                string k = line.Substring(0, eq).Trim(), v = line.Substring(eq + 1).Trim();
                int n;
                switch (k)
                {
                    case "Name": cur.Name = v; break;
                    case "User": cur.User = v; break;
                    case "Pass": cur.PassEnc = v; break;
                    case "Area": cur.Area = v; break;
                    case "Server": cur.Server = v; break;
                    case "RoleIndex": if (int.TryParse(v, out n)) cur.RoleIndex = Math.Max(0, Math.Min(9, n)); break;
                    case "RoleName": cur.RoleName = v; break;
                    case "GameDir": cur.GameDir = v; break;
                    case "Enabled": cur.Enabled = v == "1"; break;
                    case "AutoRelog": cur.AutoRelog = v == "1"; break;
                    case "ResumeAutoOnRelog": cur.ResumeAutoOnRelog = v == "1"; break;
                }
            }
            return list;
        }

        public static void Save(List<LoginProfile> list)
        {
            var sb = new StringBuilder();
            sb.AppendLine("; LinhNXAuto L-Login profiles. Mat khau ma hoa DPAPI (chi user Windows nay giai duoc). KHONG chia se / commit file nay.");
            for (int i = 0; i < list.Count; i++)
            {
                var p = list[i];
                sb.AppendLine("[Profile" + (i + 1) + "]");
                sb.AppendLine("Name=" + Clean(p.Name));
                sb.AppendLine("User=" + Clean(p.User));
                sb.AppendLine("Pass=" + Clean(p.PassEnc));
                sb.AppendLine("Area=" + Clean(p.Area));
                sb.AppendLine("Server=" + Clean(p.Server));
                sb.AppendLine("RoleIndex=" + p.RoleIndex);
                sb.AppendLine("RoleName=" + Clean(p.RoleName));
                sb.AppendLine("GameDir=" + Clean(p.GameDir));
                sb.AppendLine("Enabled=" + (p.Enabled ? "1" : "0"));
                sb.AppendLine("AutoRelog=" + (p.AutoRelog ? "1" : "0"));
                sb.AppendLine("ResumeAutoOnRelog=" + (p.ResumeAutoOnRelog ? "1" : "0"));
                sb.AppendLine();
            }
            string tmp = FilePath + ".tmp";
            File.WriteAllText(tmp, sb.ToString(), new UTF8Encoding(false));
            if (File.Exists(FilePath)) File.Replace(tmp, FilePath, null);
            else File.Move(tmp, FilePath);
        }

        private static string Clean(string s)
        {
            return (s ?? "").Replace("\r", " ").Replace("\n", " ").Trim();
        }
    }

    // Đọc _Patch_\LoginServer.txt của game: [REGIONn] NAME=cụm; [LoginN] NAME=server, BELONG=n.
    public sealed class LoginArea
    {
        public int Id;
        public string Name;
        public readonly List<string> Servers = new List<string>();
        public override string ToString() { return Name; }
    }

    public static class GameFolder
    {
        // Thư mục gốc game (chứa Launcher.exe, BinRelease, _Patch_). Nhận cả đường dẫn BinRelease.
        public static string Root(string dir)
        {
            if (string.IsNullOrEmpty(dir)) return "";
            dir = dir.Trim().TrimEnd('\\', '/');
            if (string.Equals(Path.GetFileName(dir), "BinRelease", StringComparison.OrdinalIgnoreCase))
                dir = Path.GetDirectoryName(dir);
            return dir;
        }

        public static List<LoginArea> ReadServers(string gameDir)
        {
            var areas = new List<LoginArea>();
            string root = Root(gameDir);
            if (root.Length == 0) return areas;
            string path = Path.Combine(root, @"_Patch_\LoginServer.txt");
            if (!File.Exists(path)) return areas;

            string text = new VisciiEncoding().GetString(File.ReadAllBytes(path));
            var byId = new Dictionary<int, LoginArea>();
            var servers = new List<KeyValuePair<int, string>>();
            string section = ""; string name = null; int belong = 0;
            Action flush = () =>
            {
                if (name == null) return;
                if (section.StartsWith("REGION", StringComparison.OrdinalIgnoreCase))
                {
                    int id;
                    if (int.TryParse(section.Substring(6), out id) && !byId.ContainsKey(id))
                    {
                        var a = new LoginArea { Id = id, Name = name };
                        byId[id] = a; areas.Add(a);
                    }
                }
                else if (section.StartsWith("Login", StringComparison.OrdinalIgnoreCase))
                    servers.Add(new KeyValuePair<int, string>(belong, name));
            };
            foreach (string raw in text.Split(new[] { '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
            {
                string line = raw.Trim();
                if (line.StartsWith("[") && line.EndsWith("]"))
                {
                    flush();
                    section = line.Substring(1, line.Length - 2); name = null; belong = 0;
                    continue;
                }
                int eq = line.IndexOf('=');
                if (eq <= 0) continue;
                string k = line.Substring(0, eq).Trim(), v = line.Substring(eq + 1).Trim();
                if (k.Equals("NAME", StringComparison.OrdinalIgnoreCase)) name = v;
                else if (k.Equals("BELONG", StringComparison.OrdinalIgnoreCase)) int.TryParse(v, out belong);
            }
            flush();
            foreach (var kv in servers)
            {
                LoginArea a;
                if (byId.TryGetValue(kv.Key, out a)) a.Servers.Add(kv.Value);
            }
            return areas;
        }

        // Mở trình update của game (Launcher.exe ở thư mục gốc). Không truyền tham số, không can thiệp gì vào Launcher.
        public static void OpenUpdateClient(IWin32Window owner, string gameDir, Action<string> log)
        {
            string root = Root(gameDir);
            string exe = root.Length > 0 ? Path.Combine(root, "Launcher.exe") : "";
            if (exe.Length == 0 || !File.Exists(exe))
            {
                MessageBox.Show(owner, "Không thấy Launcher.exe trong thư mục game:\n" + (root.Length > 0 ? root : "(trống)") +
                    "\n\nVào tab Tiện ích, bấm nút ... cạnh ô Thư mục Kiếm Long để chọn đúng thư mục game.", "Mở Update client");
                return;
            }
            int running = CountClientsIn(root);
            if (running > 0 && MessageBox.Show(owner,
                    "Đang có " + running + " cửa sổ game mở từ thư mục này.\nBản vá có thể không ghi được file đang dùng.\n\nVẫn mở Update client?",
                    "Mở Update client", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes)
                return;
            try
            {
                Process.Start(new ProcessStartInfo(exe) { WorkingDirectory = root, UseShellExecute = true });
                if (log != null) log("L-Login: đã mở Update client " + exe);
            }
            catch (Exception ex)
            {
                if (log != null) log("L-Login: mở Update client lỗi: " + ex.Message);
            }
        }

        private static int CountClientsIn(string root)
        {
            int n = 0;
            foreach (var p in Process.GetProcessesByName("KL3DClient"))
            {
                try
                {
                    string f = p.MainModule.FileName;
                    if (f.StartsWith(root + "\\", StringComparison.OrdinalIgnoreCase)) n++;
                }
                catch { n++; } // không đọc được đường dẫn: coi như cùng thư mục cho an toàn
                finally { p.Dispose(); }
            }
            return n;
        }

        // FIX-27 F2.1: Kiểm tra có Launcher.exe của ĐÚNG thư mục game đang chạy không.
        private const uint PROCESS_QUERY_LIMITED_INFORMATION = 0x1000;

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr OpenProcess(uint dwDesiredAccess, bool bInheritHandle, int dwProcessId);

        [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        private static extern bool QueryFullProcessImageName(IntPtr hProcess, uint dwFlags, StringBuilder lpExeName, ref int lpdwSize);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool CloseHandle(IntPtr hObject);

        private static string TryGetProcessImagePath(int pid)
        {
            IntPtr h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid);
            if (h == IntPtr.Zero) return null;
            try
            {
                var sb = new StringBuilder(1024);
                int len = sb.Capacity;
                if (QueryFullProcessImageName(h, 0, sb, ref len) && len > 0)
                    return sb.ToString(0, len);
                return null;
            }
            finally
            {
                CloseHandle(h);
            }
        }

        public static bool IsLauncherRunning(string gameDir)
        {
            string root = Root(gameDir);
            if (string.IsNullOrEmpty(root)) return false;
            string expected = Path.Combine(root, "Launcher.exe");
            try { expected = Path.GetFullPath(expected); } catch { }

            bool found = false;
            Process[] procs = null;
            try
            {
                procs = Process.GetProcessesByName("Launcher");
                for (int i = 0; i < procs.Length; i++)
                {
                    if (found) continue;
                    string img = TryGetProcessImagePath(procs[i].Id);
                    if (string.IsNullOrEmpty(img))
                    {
                        found = true; // không đọc được đường dẫn: coi là đang chạy cho an toàn
                        continue;
                    }
                    try { img = Path.GetFullPath(img); } catch { }
                    if (string.Equals(img, expected, StringComparison.OrdinalIgnoreCase))
                        found = true;
                }
            }
            catch { return false; }
            finally
            {
                if (procs != null)
                {
                    for (int i = 0; i < procs.Length; i++)
                    {
                        try { procs[i].Dispose(); } catch { }
                    }
                }
            }
            return found;
        }
    }

}
