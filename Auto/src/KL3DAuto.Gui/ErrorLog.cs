using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace KL3DAuto.Gui
{
    internal static class LogMask
    {
        private static readonly Regex WinUserPathRegex = new Regex(
            @"(?<![A-Za-z])([A-Za-z]:)[\\/]Users[\\/]([^\\/""\r\n]+)",
            RegexOptions.IgnoreCase | RegexOptions.Compiled);

        public static string MaskUser(string u)
        {
            if (string.IsNullOrEmpty(u)) return "";
            if (u.Length >= 6) return u.Substring(0, 2) + "***" + u[u.Length - 1];
            return "***";
        }

        private static bool IsWordChar(char c)
        {
            return char.IsLetterOrDigit(c) || c == '_';
        }

        public static string MaskNames(string text, IEnumerable<string> names)
        {
            if (string.IsNullOrEmpty(text) || names == null) return text ?? "";

            var list = new List<string>();
            var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (string n in names)
            {
                if (string.IsNullOrEmpty(n) || n.Trim().Length == 0) continue;
                if (seen.Add(n)) list.Add(n);
            }
            if (list.Count == 0) return text;

            list.Sort(delegate(string a, string b)
            {
                int cmp = b.Length.CompareTo(a.Length);
                return cmp != 0 ? cmp : string.Compare(a, b, StringComparison.OrdinalIgnoreCase);
            });

            string result = text;
            for (int i = 0; i < list.Count; i++)
            {
                string name = list[i];
                string masked = MaskUser(name);
                result = ReplaceWholeWordIgnoreCase(result, name, masked);
            }
            return result;
        }

        internal static string ReplaceWholeWordIgnoreCase(string text, string target, string replacement)
        {
            if (string.IsNullOrEmpty(text) || string.IsNullOrEmpty(target)) return text ?? string.Empty;
            int pos = 0;
            int idx = text.IndexOf(target, pos, StringComparison.OrdinalIgnoreCase);
            if (idx < 0) return text;

            var sb = new StringBuilder(text.Length);
            int lastCopy = 0;
            while (idx >= 0)
            {
                bool okBefore = (idx == 0) || !IsWordChar(text[idx - 1]);
                int endIdx = idx + target.Length;
                bool okAfter = (endIdx >= text.Length) || !IsWordChar(text[endIdx]);
                if (okBefore && okAfter)
                {
                    sb.Append(text, lastCopy, idx - lastCopy);
                    sb.Append(replacement);
                    lastCopy = endIdx;
                    pos = endIdx;
                }
                else
                {
                    pos = idx + 1;
                }
                if (pos >= text.Length) break;
                idx = text.IndexOf(target, pos, StringComparison.OrdinalIgnoreCase);
            }
            if (lastCopy == 0) return text;
            if (lastCopy < text.Length) sb.Append(text, lastCopy, text.Length - lastCopy);
            return sb.ToString();
        }

        public static string MaskWindowsPath(string text)
        {
            if (string.IsNullOrEmpty(text)) return text ?? "";
            return WinUserPathRegex.Replace(text, @"$1\Users\***");
        }
    }

    internal sealed class ErrorInfo
    {
        public string Loai;
        public string NhanVat;
        public string Map;
        public string ToaDo;
        public string TrangThai;
        public string Module;
        public string ChiTiet;
        public List<string> LogGanNhat;
        public bool KhongGop;
    }

    internal static class ErrorLog
    {
        private sealed class DedupEntry
        {
            public DateTime FirstAt;
            public DateTime LastAt;
            public int Count;
            public string Loai;
            public string NhanVat;
            public string ChiTiet;
        }

        private static readonly object _lock = new object();
        private static readonly Regex NhanRegex = new Regex(@"^[A-Za-z0-9_-]{1,20}$", RegexOptions.Compiled);
        private static readonly Queue<string> _recentGlobal = new Queue<string>();
        private static readonly Dictionary<string, DedupEntry> _dedup = new Dictionary<string, DedupEntry>(StringComparer.Ordinal);
        private const int MaxRecentGlobal = 40;
        private const long MaxLogBytes = 200L * 1024L * 1024L;

        private static string _logDir = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "logs");
        private static Func<DateTime> _clock = DefaultClock;
        private static string _nhanFile = Path.Combine(
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "LinhNXAuto"),
            "nhan.txt");

        private static string _nhanCached;
        private static string _nhanCachedFromFile;

        private static string _phienLine;
        private static string _phienWrittenDate;
        private static string _ban = "?";
        private static string _exeHash = "?";
        private static string _coreHash = "?";
        private static string _luaHash = "?";

        private static DateTime DefaultClock()
        {
            return DateTime.Now;
        }

        private static DateTime Now()
        {
            Func<DateTime> fn = _clock;
            return fn != null ? fn() : DateTime.Now;
        }

        public static string LogDir
        {
            get { lock (_lock) return _logDir; }
            set { lock (_lock) _logDir = string.IsNullOrEmpty(value) ? Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "logs") : value; }
        }

        public static Func<DateTime> Clock
        {
            get { lock (_lock) return _clock; }
            set { lock (_lock) _clock = value ?? DefaultClock; }
        }

        public static string NhanFile
        {
            get { lock (_lock) return _nhanFile; }
            set { lock (_lock) _nhanFile = value; }
        }

        public static string PhienLine
        {
            get { lock (_lock) return _phienLine; }
        }

        public static string NhanMay()
        {
            lock (_lock)
            {
                return NhanMayLocked();
            }
        }

        private static string NhanMayLocked()
        {
            string path = _nhanFile;
            if (!string.IsNullOrEmpty(_nhanCached) && string.Equals(_nhanCachedFromFile, path, StringComparison.OrdinalIgnoreCase))
                return _nhanCached;

            try
            {
                if (!string.IsNullOrEmpty(path) && File.Exists(path))
                {
                    string raw = File.ReadAllText(path, Encoding.UTF8).Trim().Trim('\uFEFF');
                    if (NhanRegex.IsMatch(raw))
                    {
                        _nhanCached = raw;
                        _nhanCachedFromFile = path;
                        return _nhanCached;
                    }
                }
            }
            catch { }

            byte[] rnd = new byte[2];
            try
            {
                using (var rng = new RNGCryptoServiceProvider())
                    rng.GetBytes(rnd);
            }
            catch
            {
                int tick = Environment.TickCount;
                rnd[0] = (byte)(tick & 0xFF);
                rnd[1] = (byte)((tick >> 8) & 0xFF);
            }

            string gen = string.Format("MAY-{0:x2}{1:x2}", rnd[0], rnd[1]);
            _nhanCached = gen;
            _nhanCachedFromFile = path;

            try
            {
                if (!string.IsNullOrEmpty(path))
                {
                    string dir = Path.GetDirectoryName(path);
                    if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
                    File.WriteAllText(path, gen, new UTF8Encoding(false));
                }
            }
            catch { }

            return _nhanCached;
        }

        public static string Sha8(string path)
        {
            if (string.IsNullOrEmpty(path)) return "?";
            try
            {
                if (!File.Exists(path)) return "?";
                using (var fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                using (var sha = SHA256.Create())
                {
                    byte[] h = sha.ComputeHash(fs);
                    return string.Format("{0:x2}{1:x2}{2:x2}{3:x2}", h[0], h[1], h[2], h[3]);
                }
            }
            catch
            {
                return "?";
            }
        }

        public static string Sha8LuaDir(string dir)
        {
            if (string.IsNullOrEmpty(dir)) return "?";
            try
            {
                if (!Directory.Exists(dir)) return "?";
                string fullDir = Path.GetFullPath(dir);
                if (!fullDir.EndsWith("\\") && !fullDir.EndsWith("/"))
                    fullDir += Path.DirectorySeparatorChar;

                string[] files = Directory.GetFiles(fullDir, "*.lua", SearchOption.AllDirectories);
                var items = new List<KeyValuePair<string, string>>(files.Length);
                for (int i = 0; i < files.Length; i++)
                {
                    string f = Path.GetFullPath(files[i]);
                    string rel = f.StartsWith(fullDir, StringComparison.OrdinalIgnoreCase)
                        ? f.Substring(fullDir.Length)
                        : Path.GetFileName(f);
                    rel = rel.Replace('/', '\\').ToLowerInvariant();
                    items.Add(new KeyValuePair<string, string>(rel, f));
                }

                items.Sort(delegate(KeyValuePair<string, string> a, KeyValuePair<string, string> b)
                {
                    return string.Compare(a.Key, b.Key, StringComparison.Ordinal);
                });

                using (var sha = SHA256.Create())
                {
                    byte[] sep = new byte[] { 0 };
                    byte[] buf = new byte[8192];
                    for (int i = 0; i < items.Count; i++)
                    {
                        byte[] nameBytes = Encoding.UTF8.GetBytes(items[i].Key);
                        sha.TransformBlock(nameBytes, 0, nameBytes.Length, null, 0);
                        sha.TransformBlock(sep, 0, 1, null, 0);
                        using (var fs = new FileStream(items[i].Value, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                        {
                            int n;
                            while ((n = fs.Read(buf, 0, buf.Length)) > 0)
                                sha.TransformBlock(buf, 0, n, null, 0);
                        }
                        sha.TransformBlock(sep, 0, 1, null, 0);
                    }
                    sha.TransformFinalBlock(new byte[0], 0, 0);
                    byte[] h = sha.Hash;
                    return string.Format("{0:x2}{1:x2}{2:x2}{3:x2}", h[0], h[1], h[2], h[3]);
                }
            }
            catch
            {
                return "?";
            }
        }

        private static string ReadWindowsVersion()
        {
            try
            {
                using (RegistryKey key = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Windows NT\CurrentVersion"))
                {
                    if (key != null)
                    {
                        string prod = key.GetValue("ProductName") as string;
                        string build = key.GetValue("CurrentBuild") as string;
                        if (string.IsNullOrEmpty(build))
                            build = key.GetValue("CurrentBuildNumber") as string;
                        if (!string.IsNullOrEmpty(prod))
                        {
                            prod = prod.Trim();
                            if (!string.IsNullOrEmpty(build))
                                return prod + " (build " + build.Trim() + ")";
                            return prod;
                        }
                    }
                }
            }
            catch { }
            try { return Environment.OSVersion.Version.ToString(); }
            catch { return "?"; }
        }

        public static void SetPhien(string exePath, string corePath, string luaDir, string goi)
        {
            try
            {
                string ban = "?";
                try
                {
                    if (!string.IsNullOrEmpty(exePath) && File.Exists(exePath))
                        ban = File.GetLastWriteTime(exePath).ToString("yyyyMMdd-HHmm");
                }
                catch { }

                string exeH = Sha8(exePath);
                string coreH = Sha8(corePath);
                string luaH = Sha8LuaDir(luaDir);
                string win = ReadWindowsVersion();
                string g = string.IsNullOrEmpty(goi) ? "dev" : goi;

                lock (_lock)
                {
                    string nhan = NhanMayLocked();
                    _ban = ban;
                    _exeHash = exeH;
                    _coreHash = coreH;
                    _luaHash = luaH;
                    string newLine = string.Format("PHIEN: nhan={0} ban={1} exe={2} core={3} lua={4} win={5} goi={6}",
                        nhan, ban, exeH, coreH, luaH, win, g);
                    if (!string.Equals(_phienLine, newLine, StringComparison.Ordinal))
                    {
                        _phienLine = newLine;
                        _phienWrittenDate = null;
                    }
                }
            }
            catch { }
        }

        public static void WriteAuto(string line)
        {
            if (line == null) return;
            try
            {
                lock (_lock)
                {
                    _recentGlobal.Enqueue(line);
                    while (_recentGlobal.Count > MaxRecentGlobal)
                        _recentGlobal.Dequeue();

                    DateTime now = Now();
                    string dateStr = now.ToString("yyyy-MM-dd");
                    Directory.CreateDirectory(_logDir);
                    string path = Path.Combine(_logDir, "Auto_" + dateStr + ".log");

                    var sb = new StringBuilder();
                    if (!string.IsNullOrEmpty(_phienLine) && _phienWrittenDate != dateStr)
                    {
                        sb.Append(now.ToString("yyyy-MM-dd HH:mm:ss")).Append(": ").Append(_phienLine).Append("\r\n");
                        _phienWrittenDate = dateStr;
                    }
                    sb.Append(line).Append("\r\n");
                    File.AppendAllText(path, sb.ToString(), Encoding.UTF8);
                }
            }
            catch { }
        }

        private static string NormalizeOneLine(string s, int maxLen)
        {
            if (string.IsNullOrEmpty(s)) return "";
            string r = s.Replace("\r\n", " / ").Replace("\n", " / ").Replace("\r", " / ").Trim();
            if (maxLen > 0 && r.Length > maxLen)
                r = r.Substring(0, maxLen);
            return r;
        }

        private static string StripDigits(string s)
        {
            if (string.IsNullOrEmpty(s)) return "";
            var sb = new StringBuilder(s.Length);
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (c < '0' || c > '9') sb.Append(c);
            }
            return sb.ToString();
        }

        private static string SanitizeLapField(string s)
        {
            if (string.IsNullOrEmpty(s)) return "";
            return s.Replace('|', '/');
        }

        public static void Report(ErrorInfo e)
        {
            if (e == null) return;
            try
            {
                lock (_lock)
                {
                    ReportLocked(e);
                }
            }
            catch { }
        }

        private static void ReportLocked(ErrorInfo e)
        {
            DateTime now = Now();
            string loai = string.IsNullOrEmpty(e.Loai) ? "KHAC" : e.Loai.Trim();
            string nv = NormalizeOneLine(LogMask.MaskWindowsPath(e.NhanVat ?? ""), 200);
            string map = NormalizeOneLine(LogMask.MaskWindowsPath(e.Map ?? ""), 200);
            string toaDo = NormalizeOneLine(LogMask.MaskWindowsPath(e.ToaDo ?? ""), 100);
            string trangThai = NormalizeOneLine(LogMask.MaskWindowsPath(e.TrangThai ?? ""), 300);
            string module = NormalizeOneLine(LogMask.MaskWindowsPath(e.Module ?? ""), 300);
            int maxDetail = string.Equals(loai, "AUTO_LOI", StringComparison.Ordinal) ? 6000 : 2000;
            string chiTiet = NormalizeOneLine(LogMask.MaskWindowsPath(e.ChiTiet ?? ""), maxDetail);

            if (!e.KhongGop)
            {
                string key = loai + "\n" + nv + "\n" + StripDigits(chiTiet);
                DedupEntry existing;
                if (_dedup.TryGetValue(key, out existing))
                {
                    double mins = (now - existing.FirstAt).TotalMinutes;
                    if (mins >= 0.0 && mins < 5.0)
                    {
                        existing.Count++;
                        existing.LastAt = now;
                        return;
                    }
                    if (existing.Count > 0)
                        WriteLapLocked(existing, now);
                    _dedup.Remove(key);
                }
                _dedup[key] = new DedupEntry
                {
                    FirstAt = now,
                    LastAt = now,
                    Count = 0,
                    Loai = loai,
                    NhanVat = nv,
                    ChiTiet = chiTiet
                };
            }

            string nhan = NhanMayLocked();
            string mapLine = map;
            if (!string.IsNullOrEmpty(toaDo))
            {
                if (toaDo.StartsWith("("))
                    mapLine = string.IsNullOrEmpty(map) ? toaDo : (map + " " + toaDo);
                else
                    mapLine = string.IsNullOrEmpty(map) ? ("(" + toaDo + ")") : (map + " (" + toaDo + ")");
            }

            var sb = new StringBuilder();
            sb.AppendFormat("=== LOI {0:yyyy-MM-dd HH:mm:ss} | {1} | nhan={2} | ban={3} | exe={4} | core={5} | lua={6}\r\n",
                now, loai, nhan, _ban, _exeHash, _coreHash, _luaHash);
            sb.Append("nv=").Append(nv).Append("\r\n");
            sb.Append("map=").Append(mapLine).Append("\r\n");
            sb.Append("trangthai=").Append(trangThai).Append("\r\n");
            sb.Append("module=").Append(module).Append("\r\n");
            sb.Append("chitiet=").Append(chiTiet).Append("\r\n");
            sb.Append("--- log gan nhat\r\n");
            if (e.LogGanNhat != null)
            {
                for (int i = 0; i < e.LogGanNhat.Count; i++)
                {
                    string ln = e.LogGanNhat[i];
                    if (ln == null) continue;
                    sb.Append("  ").Append(LogMask.MaskWindowsPath(ln)).Append("\r\n");
                }
            }
            sb.Append("=== HET\r\n");

            Directory.CreateDirectory(_logDir);
            string path = Path.Combine(_logDir, "Loi_" + now.ToString("yyyy-MM-dd") + ".log");
            File.AppendAllText(path, sb.ToString(), Encoding.UTF8);
        }

        private static void WriteLapLocked(DedupEntry entry, DateTime now)
        {
            string nhan = NhanMayLocked();
            string line = string.Format("=== LAP {0:yyyy-MM-dd HH:mm:ss} | {1} | nhan={2} | nv={3} | chitiet={4} | (lặp {5} lần)\r\n",
                now,
                entry.Loai,
                nhan,
                SanitizeLapField(entry.NhanVat),
                SanitizeLapField(entry.ChiTiet),
                entry.Count);
            Directory.CreateDirectory(_logDir);
            string path = Path.Combine(_logDir, "Loi_" + now.ToString("yyyy-MM-dd") + ".log");
            File.AppendAllText(path, line, Encoding.UTF8);
        }

        public static void Flush(bool all)
        {
            try
            {
                lock (_lock)
                {
                    if (_dedup.Count == 0) return;
                    DateTime now = Now();
                    var expired = new List<string>();
                    foreach (KeyValuePair<string, DedupEntry> kv in _dedup)
                    {
                        double mins = (now - kv.Value.FirstAt).TotalMinutes;
                        if (all || mins >= 5.0 || mins < 0.0)
                        {
                            if (kv.Value.Count > 0)
                                WriteLapLocked(kv.Value, now);
                            expired.Add(kv.Key);
                        }
                    }
                    for (int i = 0; i < expired.Count; i++)
                        _dedup.Remove(expired[i]);
                }
            }
            catch { }
        }

        public static void ReportException(string noi, Exception ex)
        {
            try
            {
                lock (_lock)
                {
                    string detail = string.IsNullOrEmpty(noi)
                        ? (ex != null ? ex.ToString() : "(null)")
                        : (noi + ": " + (ex != null ? ex.ToString() : "(null)"));
                    var info = new ErrorInfo
                    {
                        Loai = "AUTO_LOI",
                        NhanVat = "",
                        Map = "",
                        ToaDo = "",
                        TrangThai = "",
                        Module = "",
                        ChiTiet = detail,
                        LogGanNhat = new List<string>(_recentGlobal),
                        KhongGop = false
                    };
                    ReportLocked(info);
                }
            }
            catch { }
        }

        public static void Clean()
        {
            try
            {
                lock (_lock)
                {
                    if (string.IsNullOrEmpty(_logDir) || !Directory.Exists(_logDir)) return;
                    DateTime now = Now();
                    string todaySuffix = now.ToString("yyyy-MM-dd") + ".log";
                    DateTime cutoff = now.AddDays(-7);

                    var allFiles = new List<FileInfo>();
                    string[] patterns = new string[] { "Auto_*.log", "Loi_*.log" };
                    for (int p = 0; p < patterns.Length; p++)
                    {
                        try
                        {
                            string[] found = Directory.GetFiles(_logDir, patterns[p]);
                            for (int i = 0; i < found.Length; i++)
                            {
                                try { allFiles.Add(new FileInfo(found[i])); }
                                catch { }
                            }
                        }
                        catch { }
                    }

                    var remaining = new List<FileInfo>();
                    long totalBytes = 0;
                    for (int i = 0; i < allFiles.Count; i++)
                    {
                        FileInfo fi = allFiles[i];
                        bool isToday = fi.Name.EndsWith(todaySuffix, StringComparison.OrdinalIgnoreCase);
                        if (!isToday && fi.LastWriteTime < cutoff)
                        {
                            try { fi.Delete(); continue; }
                            catch { }
                        }
                        remaining.Add(fi);
                        try { totalBytes += fi.Length; }
                        catch { }
                    }

                    if (totalBytes <= MaxLogBytes) return;

                    var deletable = new List<FileInfo>();
                    for (int i = 0; i < remaining.Count; i++)
                    {
                        if (!remaining[i].Name.EndsWith(todaySuffix, StringComparison.OrdinalIgnoreCase))
                            deletable.Add(remaining[i]);
                    }
                    deletable.Sort(delegate(FileInfo a, FileInfo b)
                    {
                        return a.LastWriteTime.CompareTo(b.LastWriteTime);
                    });

                    for (int i = 0; i < deletable.Count && totalBytes > MaxLogBytes; i++)
                    {
                        long len = 0;
                        try { len = deletable[i].Length; }
                        catch { }
                        try
                        {
                            deletable[i].Delete();
                            totalBytes -= len;
                        }
                        catch { }
                    }
                }
            }
            catch { }
        }
    }
}
