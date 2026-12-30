using System;
using System.Collections.Generic;
using System.Text;
using System.Windows.Forms;

namespace KL3DAuto.Gui
{
    internal enum HotkeyScope
    {
        NhanVat = 0,
        Nhom = 1,
        TatCa = 2
    }

    internal sealed class HotkeyDef
    {
        public readonly int Id;
        public readonly string Key;
        public readonly string Ten;
        public readonly int PhimMacDinh;
        public readonly HotkeyScope PhamVi;

        public HotkeyDef(int id, string key, string ten, int phimMacDinh, HotkeyScope phamVi)
        {
            Id = id;
            Key = key;
            Ten = ten;
            PhimMacDinh = phimMacDinh;
            PhamVi = phamVi;
        }
    }

    internal sealed class HotkeyRowState
    {
        public int Id;
        public bool Bat;
        public int Combo;
    }

    internal sealed class HotkeyTable
    {
        public bool BatChung = true;
        public bool HienCot = true;
        public bool DoPhim = false;
        private readonly Dictionary<int, HotkeyRowState> _rows = new Dictionary<int, HotkeyRowState>();

        public HotkeyTable()
        {
            ResetDefaults();
        }

        public void ResetDefaults()
        {
            BatChung = true;
            _rows.Clear();
            for (int i = 0; i < Hotkeys.Defs.Length; i++)
            {
                var d = Hotkeys.Defs[i];
                _rows[d.Id] = new HotkeyRowState { Id = d.Id, Bat = true, Combo = d.PhimMacDinh };
            }
        }

        public HotkeyRowState GetRow(int id)
        {
            HotkeyRowState row;
            if (_rows.TryGetValue(id, out row)) return row;
            return null;
        }

        public void WriteIni(StringBuilder sb)
        {
            sb.Append("hk.on=").Append(BatChung ? "1" : "0").Append("\r\n");
            sb.Append("hk.cot=").Append(HienCot ? "1" : "0").Append("\r\n");
            sb.Append("hk.do=").Append(DoPhim ? "1" : "0").Append("\r\n");
            for (int i = 0; i < Hotkeys.Defs.Length; i++)
            {
                var d = Hotkeys.Defs[i];
                var r = GetRow(d.Id);
                bool bat = r != null && r.Bat;
                int combo = (r != null && r.Combo > 0) ? r.Combo : d.PhimMacDinh;
                sb.Append("hk.").Append(d.Key).Append('=')
                  .Append(bat ? "1" : "0").Append('|')
                  .Append(Hotkeys.FormatCombo(combo)).Append("\r\n");
            }
        }

        public void LoadIni(Dictionary<string, string> map)
        {
            BatChung = true;
            HienCot = true;
            DoPhim = false;
            _rows.Clear();
            for (int i = 0; i < Hotkeys.Defs.Length; i++)
            {
                var d = Hotkeys.Defs[i];
                _rows[d.Id] = new HotkeyRowState { Id = d.Id, Bat = true, Combo = d.PhimMacDinh };
            }
            if (map == null || map.Count == 0) return;

            string s;
            if (map.TryGetValue("hk.on", out s)) BatChung = (s != "0");
            if (map.TryGetValue("hk.cot", out s)) HienCot = (s != "0");
            if (map.TryGetValue("hk.do", out s)) DoPhim = (s == "1");

            var seenCombos = new HashSet<int>();
            for (int i = 0; i < Hotkeys.Defs.Length; i++)
            {
                var d = Hotkeys.Defs[i];
                var r = _rows[d.Id];
                string raw;
                if (map.TryGetValue("hk." + d.Key, out raw) && !string.IsNullOrEmpty(raw))
                {
                    int sep = raw.IndexOf('|');
                    if (sep > 0)
                    {
                        string flagPart = raw.Substring(0, sep).Trim();
                        string keyPart = raw.Substring(sep + 1).Trim();
                        int parsed = Hotkeys.ParseCombo(keyPart);
                        if (parsed > 0 && (flagPart == "0" || flagPart == "1"))
                        {
                            r.Bat = (flagPart == "1");
                            r.Combo = parsed;
                        }
                    }
                }
                if (r.Combo > 0)
                {
                    if (!seenCombos.Add(r.Combo))
                        r.Bat = false;
                }
            }
        }
    }

    internal sealed class ChongLap
    {
        private readonly int _windowMs;
        private readonly Dictionary<long, int> _lastTicks = new Dictionary<long, int>();

        public ChongLap(int windowMs)
        {
            _windowMs = windowMs > 0 ? windowMs : 250;
        }

        public bool Nhan(int id, int pid, int tickNow)
        {
            long key = ((long)id << 32) | (uint)pid;
            int prev;
            if (_lastTicks.TryGetValue(key, out prev))
            {
                uint diff = (uint)unchecked(tickNow - prev);
                if (diff < (uint)_windowMs)
                    return false;
            }
            _lastTicks[key] = tickNow;
            return true;
        }
    }

    internal sealed class PauseAllResult
    {
        public readonly List<int> ToStop = new List<int>();
        public readonly List<int> ToStart = new List<int>();
        public readonly List<int> NewRemembered = new List<int>();
    }

    internal sealed class TheoKeyAccState
    {
        public int Pid;
        public string CurrentMode;     // "11", "gom", "key", "ten"
        public string SavedPrevMode;   // chế độ cũ đã nhớ
    }

    internal sealed class TheoKeyUpdate
    {
        public int Pid;
        public string NewMode;
        public string NewSavedPrevMode;
    }

    internal sealed class TheoKeyResult
    {
        public bool TurningOnKey;
        public readonly List<TheoKeyUpdate> Updates = new List<TheoKeyUpdate>();
    }

    internal static class Hotkeys
    {
        public const int MOD_CTRL = 0x10000;
        public const int MOD_ALT = 0x20000;
        public const int MOD_SHIFT = 0x40000;
        public const int VK_MASK = 0xFFFF;

        public const int ID_BAT_TAT = 1;
        public const int ID_DUNG_HET = 2;
        public const int ID_SKILL = 3;
        public const int ID_THEO_KEY = 4;
        public const int ID_THEO_SAU = 5;
        public const int ID_NHAT_DO = 6;
        public const int ID_LEN_NGUA = 7;
        public const int ID_XUONG_NGUA = 8;
        public const int ID_PET = 9;
        public const int ID_SAP_XEP = 10;
        public const int ID_MOI_DOI = 11;
        public const int ID_TRIEU_TAP = 12;
        public const int ID_XOA_TAM = 13;
        public const int ID_AN_HIEN = 14;

        // Bảng khai báo DUY NHẤT cho toàn bộ phím tắt (cột, ini, Core, hành động).
        public static readonly HotkeyDef[] Defs = new HotkeyDef[]
        {
            new HotkeyDef(ID_BAT_TAT,    "bat_tat",    "Bật / dừng auto",    0x2D,                         HotkeyScope.NhanVat), // Insert
            new HotkeyDef(ID_DUNG_HET,   "dung_het",   "Dừng / chạy hết",    0x13,                         HotkeyScope.TatCa),   // Pause
            new HotkeyDef(ID_SKILL,      "skill",      "Bật / tắt skill",    MOD_CTRL | 'K',               HotkeyScope.NhanVat),
            new HotkeyDef(ID_THEO_KEY,   "theo_key",   "Đánh theo Key",      MOD_CTRL | 'Q',               HotkeyScope.Nhom),
            new HotkeyDef(ID_THEO_SAU,   "theo_sau",   "Bật / tắt theo sau", MOD_CTRL | MOD_SHIFT | 'F',   HotkeyScope.Nhom),
            new HotkeyDef(ID_NHAT_DO,    "nhat_do",    "Bật / tắt nhặt đồ",  MOD_CTRL | 'G',               HotkeyScope.NhanVat),
            new HotkeyDef(ID_LEN_NGUA,   "len_ngua",   "Lên ngựa",           MOD_CTRL | 'U',               HotkeyScope.Nhom),
            new HotkeyDef(ID_XUONG_NGUA, "xuong_ngua", "Xuống ngựa",         MOD_CTRL | 'D',               HotkeyScope.Nhom),
            new HotkeyDef(ID_PET,        "pet",        "Xuất / thu pet",     MOD_CTRL | 'T',               HotkeyScope.NhanVat),
            new HotkeyDef(ID_SAP_XEP,    "sap_xep",    "Sắp xếp tay nải",    MOD_CTRL | MOD_SHIFT | 'Z',   HotkeyScope.NhanVat),
            new HotkeyDef(ID_MOI_DOI,    "moi_doi",    "Mời đội nhóm",       MOD_CTRL | 0x70,              HotkeyScope.Nhom),    // Ctrl+F1
            new HotkeyDef(ID_TRIEU_TAP,  "trieu_tap",  "Triệu tập nhóm",     MOD_ALT | 0x70,               HotkeyScope.Nhom),    // Alt+F1
            new HotkeyDef(ID_XOA_TAM,    "xoa_tam",    "Xoá bộ nhớ tạm",     MOD_CTRL | 'W',               HotkeyScope.NhanVat),
            new HotkeyDef(ID_AN_HIEN,    "an_hien",    "Ẩn / hiện game",     MOD_CTRL | 0x22,              HotkeyScope.TatCa)    // Ctrl+PageDown
        };

        public static HotkeyDef FindDef(int id)
        {
            for (int i = 0; i < Defs.Length; i++)
                if (Defs[i].Id == id) return Defs[i];
            return null;
        }

        public static bool IsModifierVk(int vk)
        {
            return vk == 0x10 || vk == 0x11 || vk == 0x12
                || (vk >= 0xA0 && vk <= 0xA5)
                || vk == 0x5B || vk == 0x5C;
        }

        public static bool IsStandaloneAllowedVk(int vk)
        {
            return vk == 0x2D  // Insert
                || vk == 0x13  // Pause
                || vk == 0x24  // Home
                || vk == 0x23  // End
                || vk == 0x21  // PageUp
                || vk == 0x22  // PageDown
                || vk == 0x91; // ScrollLock
        }

        public static int FromWinFormsKeys(Keys keyData)
        {
            int vk = (int)(keyData & Keys.KeyCode);
            if (vk <= 0) return 0;
            int mods = 0;
            if ((keyData & Keys.Control) == Keys.Control) mods |= MOD_CTRL;
            if ((keyData & Keys.Alt) == Keys.Alt) mods |= MOD_ALT;
            if ((keyData & Keys.Shift) == Keys.Shift) mods |= MOD_SHIFT;
            return vk | mods;
        }

        public static uint ToWin32Modifiers(int combo)
        {
            uint m = 0;
            if ((combo & MOD_ALT) != 0) m |= 0x0001u;
            if ((combo & MOD_CTRL) != 0) m |= 0x0002u;
            if ((combo & MOD_SHIFT) != 0) m |= 0x0004u;
            return m;
        }

        public static string FormatVk(int vk)
        {
            if (vk >= 'A' && vk <= 'Z') return ((char)vk).ToString();
            if (vk >= '0' && vk <= '9') return ((char)vk).ToString();
            if (vk >= 0x70 && vk <= 0x7B) return "F" + (vk - 0x70 + 1);
            if (vk >= 0x60 && vk <= 0x69) return "Num" + (vk - 0x60);
            switch (vk)
            {
                case 0x2D: return "Insert";
                case 0x13: return "Pause";
                case 0x24: return "Home";
                case 0x23: return "End";
                case 0x21: return "PageUp";
                case 0x22: return "PageDown";
                case 0x91: return "ScrollLock";
                case 0x2E: return "Delete";
                case 0x09: return "Tab";
                case 0x20: return "Space";
                case 0x1B: return "Esc";
                case 0x0D: return "Enter";
                case 0x08: return "Backspace";
                case 0x26: return "Up";
                case 0x28: return "Down";
                case 0x25: return "Left";
                case 0x27: return "Right";
                case 0xBD: return "-";
                case 0xBB: return "=";
                case 0xBC: return ",";
                case 0xBE: return ".";
                case 0xBF: return "/";
                case 0xC0: return "`";
                case 0xBA: return ";";
                case 0xDE: return "'";
                case 0xDB: return "[";
                case 0xDD: return "]";
                case 0xDC: return "\\";
                default: return string.Empty;
            }
        }

        public static int ParseVk(string token)
        {
            if (string.IsNullOrEmpty(token)) return 0;
            string t = token.Trim();
            if (t.Length == 1)
            {
                char c = char.ToUpperInvariant(t[0]);
                if (c >= 'A' && c <= 'Z') return c;
                if (c >= '0' && c <= '9') return c;
                switch (c)
                {
                    case '-': return 0xBD;
                    case '=': return 0xBB;
                    case ',': return 0xBC;
                    case '.': return 0xBE;
                    case '/': return 0xBF;
                    case '`': return 0xC0;
                    case ';': return 0xBA;
                    case '\'': return 0xDE;
                    case '[': return 0xDB;
                    case ']': return 0xDD;
                    case '\\': return 0xDC;
                }
                return 0;
            }
            string up = t.ToUpperInvariant();
            if (up.Length >= 2 && up[0] == 'F')
            {
                int fn;
                if (int.TryParse(up.Substring(1), out fn) && fn >= 1 && fn <= 12)
                    return 0x70 + (fn - 1);
            }
            if (up.StartsWith("NUM") && up.Length == 4 && up[3] >= '0' && up[3] <= '9')
                return 0x60 + (up[3] - '0');
            switch (up)
            {
                case "INSERT":
                case "INS": return 0x2D;
                case "PAUSE":
                case "BREAK": return 0x13;
                case "HOME": return 0x24;
                case "END": return 0x23;
                case "PAGEUP":
                case "PGUP":
                case "PRIOR": return 0x21;
                case "PAGEDOWN":
                case "PGDN":
                case "NEXT": return 0x22;
                case "SCROLLLOCK":
                case "SCROLL": return 0x91;
                case "DELETE":
                case "DEL": return 0x2E;
                case "TAB": return 0x09;
                case "SPACE": return 0x20;
                case "ESC":
                case "ESCAPE": return 0x1B;
                case "ENTER":
                case "RETURN": return 0x0D;
                case "BACKSPACE":
                case "BACK": return 0x08;
                case "UP": return 0x26;
                case "DOWN": return 0x28;
                case "LEFT": return 0x25;
                case "RIGHT": return 0x27;
                default: return 0;
            }
        }

        public static string FormatCombo(int combo)
        {
            if (combo <= 0) return string.Empty;
            int vk = combo & VK_MASK;
            string keyName = FormatVk(vk);
            if (string.IsNullOrEmpty(keyName)) return string.Empty;
            var sb = new StringBuilder();
            if ((combo & MOD_CTRL) != 0) sb.Append("Ctrl+");
            if ((combo & MOD_ALT) != 0) sb.Append("Alt+");
            if ((combo & MOD_SHIFT) != 0) sb.Append("Shift+");
            sb.Append(keyName);
            return sb.ToString();
        }

        public static int ParseCombo(string text)
        {
            if (string.IsNullOrEmpty(text)) return 0;
            string trimmed = text.Trim();
            if (trimmed.Length == 0) return 0;
            string[] parts = trimmed.Split('+');
            int mods = 0;
            for (int i = 0; i < parts.Length - 1; i++)
            {
                string p = parts[i].Trim().ToUpperInvariant();
                if (p == "CTRL" || p == "CONTROL")
                {
                    if ((mods & MOD_CTRL) != 0) return 0;
                    mods |= MOD_CTRL;
                }
                else if (p == "ALT")
                {
                    if ((mods & MOD_ALT) != 0) return 0;
                    mods |= MOD_ALT;
                }
                else if (p == "SHIFT")
                {
                    if ((mods & MOD_SHIFT) != 0) return 0;
                    mods |= MOD_SHIFT;
                }
                else
                {
                    return 0;
                }
            }
            int vk = ParseVk(parts[parts.Length - 1]);
            if (vk <= 0 || IsModifierVk(vk)) return 0;
            return mods | vk;
        }

        public static HashSet<int> PhimGameCoDinh()
        {
            var set = new HashSet<int>();
            // F1-F12, Tab, Lên, Xuống, Delete
            for (int f = 0x70; f <= 0x7B; f++) set.Add(f);
            set.Add(0x09); // Tab
            set.Add(0x26); // Up
            set.Add(0x28); // Down
            set.Add(0x2E); // Delete

            // Alt + 0-9
            for (int d = '0'; d <= '9'; d++) set.Add(MOD_ALT | d);
            // Alt + A C D E F H J M O Q R S T V W X Z
            const string altLetters = "ACDEFHJMOQRSTVWXZ";
            for (int i = 0; i < altLetters.Length; i++) set.Add(MOD_ALT | altLetters[i]);
            // Alt + - , . ` Lên Xuống Delete
            set.Add(MOD_ALT | 0xBD); // -
            set.Add(MOD_ALT | 0xBC); // ,
            set.Add(MOD_ALT | 0xBE); // .
            set.Add(MOD_ALT | 0xC0); // `
            set.Add(MOD_ALT | 0x26); // Up
            set.Add(MOD_ALT | 0x28); // Down
            set.Add(MOD_ALT | 0x2E); // Delete

            // Ctrl+1, Ctrl+2, Ctrl+Tab
            set.Add(MOD_CTRL | '1');
            set.Add(MOD_CTRL | '2');
            set.Add(MOD_CTRL | 0x09);
            return set;
        }

        public static HashSet<int> DocAcceCustom(string text)
        {
            var set = new HashSet<int>();
            if (string.IsNullOrEmpty(text)) return set;
            string[] lines = text.Split(new[] { '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries);
            for (int i = 0; i < lines.Length; i++)
            {
                string line = lines[i].Trim();
                int eq = line.IndexOf('=');
                if (eq <= 0) continue;
                string k = line.Substring(0, eq).Trim();
                if (!string.Equals(k, "key1", StringComparison.OrdinalIgnoreCase)
                    && !string.Equals(k, "key2", StringComparison.OrdinalIgnoreCase))
                    continue;
                string valStr = line.Substring(eq + 1).Trim();
                int val;
                if (int.TryParse(valStr, out val) && val > 0)
                    set.Add(val);
            }
            return set;
        }

        private static bool IsSystemReserved(int combo)
        {
            if (combo == (MOD_ALT | 0x73)) return true;             // Alt+F4
            if (combo == (MOD_ALT | 0x09)) return true;             // Alt+Tab
            if (combo == (MOD_ALT | 0x1B)) return true;             // Alt+Esc
            if (combo == (MOD_ALT | 0x20)) return true;             // Alt+Space
            if (combo == (MOD_CTRL | 0x1B)) return true;            // Ctrl+Esc
            if (combo == (MOD_CTRL | MOD_ALT | 0x2E)) return true;  // Ctrl+Alt+Delete
            return false;
        }

        public static string KiemTraPhim(int combo, int id, HotkeyTable bangHienTai, HashSet<int> phimGame)
        {
            int vk = combo & VK_MASK;
            if (combo <= 0 || vk <= 0 || IsModifierVk(vk))
                return "Chỉ có phím phụ, hãy bấm thêm phím chính.";

            if (string.IsNullOrEmpty(FormatVk(vk)))
                return "Phím này chưa được hỗ trợ.";

            if (IsSystemReserved(combo))
                return "Phím hệ thống Windows, không dùng được.";

            bool hasCtrlOrAlt = (combo & (MOD_CTRL | MOD_ALT)) != 0;
            if (!hasCtrlOrAlt && !IsStandaloneAllowedVk(vk))
                return "Cần kèm Ctrl hoặc Alt (trừ Insert, Pause, Home, End, PageUp, PageDown, ScrollLock).";

            if (bangHienTai != null)
            {
                for (int i = 0; i < Defs.Length; i++)
                {
                    var d = Defs[i];
                    if (d.Id == id) continue;
                    var row = bangHienTai.GetRow(d.Id);
                    if (row != null && row.Combo == combo)
                        return "Trùng phím với \"" + d.Ten + "\".";
                }
            }

            HashSet<int> gameKeys = phimGame ?? PhimGameCoDinh();
            if (gameKeys.Contains(combo))
                return "Trùng phím của game.";

            return null;
        }

        public static PauseAllResult PauseAll(IList<KeyValuePair<int, bool>> accStates, IList<int> rememberedPids)
        {
            var res = new PauseAllResult();
            if (accStates == null || accStates.Count == 0)
                return res;
            var alive = new HashSet<int>();
            for (int i = 0; i < accStates.Count; i++)
            {
                int pid = accStates[i].Key;
                alive.Add(pid);
                if (accStates[i].Value)
                    res.ToStop.Add(pid);
            }
            if (res.ToStop.Count > 0)
            {
                res.NewRemembered.AddRange(res.ToStop);
                return res;
            }
            if (rememberedPids != null && rememberedPids.Count > 0)
            {
                var seen = new HashSet<int>();
                for (int i = 0; i < rememberedPids.Count; i++)
                {
                    int pid = rememberedPids[i];
                    if (alive.Contains(pid) && seen.Add(pid))
                        res.ToStart.Add(pid);
                }
            }
            return res;
        }

        public static TheoKeyResult TheoKey(bool pressedIsKey, IList<TheoKeyAccState> groupAccs)
        {
            var res = new TheoKeyResult { TurningOnKey = !pressedIsKey };
            if (groupAccs == null) return res;
            for (int i = 0; i < groupAccs.Count; i++)
            {
                var a = groupAccs[i];
                if (a == null) continue;
                if (pressedIsKey)
                {
                    if (a.CurrentMode != "key") continue;
                    string prev = a.SavedPrevMode;
                    string back = (prev == "gom" || prev == "ten" || prev == "11") ? prev : "11";
                    res.Updates.Add(new TheoKeyUpdate
                    {
                        Pid = a.Pid,
                        NewMode = back,
                        NewSavedPrevMode = string.Empty
                    });
                }
                else
                {
                    string save = (a.CurrentMode != "key")
                        ? (string.IsNullOrEmpty(a.CurrentMode) ? "11" : a.CurrentMode)
                        : (a.SavedPrevMode ?? string.Empty);
                    res.Updates.Add(new TheoKeyUpdate
                    {
                        Pid = a.Pid,
                        NewMode = "key",
                        NewSavedPrevMode = save
                    });
                }
            }
            return res;
        }

        public static string ChonDuong(bool coreMoi, uint keySeen)
        {
            return (coreMoi && keySeen > 0u) ? "CORE" : "DU_PHONG";
        }
    }
}
