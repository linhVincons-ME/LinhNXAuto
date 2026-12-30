using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

namespace KL3DAuto.Gui
{
    public sealed partial class MainForm
    {
        private const int HK_PANEL_X = 444;
        private const int HK_PANEL_W = 214;
        private const int HK_EXTRA_W = 220; // 442 + 220 = 662

        private const int HK_MAGIC = 0x4B484C4B;
        private const int HK_VER = 1;
        private const int HK_MAP_SIZE = 4096;
        private const int HK_OFF_MAGIC = 0;
        private const int HK_OFF_VER = 4;
        private const int HK_OFF_KEYSEEN = 12;
        private const int HK_OFF_HWNDGUI = 16;
        private const int HK_OFF_PIDGUI = 20;
        private const int HK_OFF_COUNT = 24;
        private const int HK_OFF_PROBEON = 28;
        private const int HK_OFF_PROBECOUNT = 32;
        private const int HK_OFF_DONG = 48;
        private const int HK_OFF_PROBE = 560;

        private const uint FILE_MAP_READ = 0x0004u;
        private const uint FILE_MAP_WRITE = 0x0002u;
        private const uint MOD_NOREPEAT = 0x4000u;
        private const uint MSGFLT_ALLOW = 1u;
        private const int WM_HOTKEY = 0x0312;
        private const int HOTKEY_FALLBACK_BASE = 0x4C00;

        [DllImport("kernel32.dll", CharSet = CharSet.Ansi, SetLastError = true)]
        private static extern IntPtr OpenFileMappingA(uint dwDesiredAccess, bool bInheritHandle, string lpName);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr MapViewOfFile(IntPtr hFileMappingObject, uint dwDesiredAccess, uint dwFileOffsetHigh, uint dwFileOffsetLow, UIntPtr dwNumberOfBytesToMap);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool UnmapViewOfFile(IntPtr lpBaseAddress);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool CloseHandle(IntPtr hObject);

        [DllImport("user32.dll", CharSet = CharSet.Ansi, SetLastError = true)]
        private static extern uint RegisterWindowMessageA(string lpString);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool ChangeWindowMessageFilterEx(IntPtr hWnd, uint message, uint action, IntPtr pChangeFilterStruct);

        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        private sealed class HotkeyMapSlot
        {
            public IntPtr Handle;
            public IntPtr View;
            public int NextRetryTick;
            public int MissCount;
            public bool WrittenOnce;
            public int LastSeq;
            public int LastHwnd;
            public bool LastSwallow;
            public bool LastProbeOn;
        }

        private readonly HotkeyTable _hotkeyTable = new HotkeyTable();
        private readonly ChongLap _hkChongLap = new ChongLap(250);
        private readonly Dictionary<int, HotkeyMapSlot> _hkMappings = new Dictionary<int, HotkeyMapSlot>();
        private readonly Dictionary<int, int> _hkFallbackReg = new Dictionary<int, int>();
        private readonly HashSet<string> _hkFallbackFailLogged = new HashSet<string>();
        private List<int> _hkPauseRemembered = new List<int>();
        private System.Windows.Forms.Timer _hkTimer;
        private uint _wmKl3dHotkey;
        private int _hkSelfPid;
        private int _hkTableSeq = 1;
        private bool _hkHideRegistered;
        private int _hkHideRegCombo;
        private bool _hkCapturing;
        private int _hkCaptureId;
        private HashSet<int> _hkCaptureGameKeys;
        private bool _hkSuppressUi;
        private bool _hkDblClickGuard;

        // Điều khiển cột phím tắt (tạo sau BuildLegacyKeyMaps nên không lọt vào _controlKeys)
        private Panel _pnlHotkey;
        private CheckBox _chkHkEnabled;
        private ListView _lvHotkeys;
        private Button _btnHkDefault;
        private Label _lblHkMsg;
        private ToolStripMenuItem _mHkToggle;
        private ToolStripMenuItem _miHkProbe;

        private string GetHotkeyText(int id)
        {
            var row = _hotkeyTable.GetRow(id);
            if (row != null && row.Combo > 0) return Hotkeys.FormatCombo(row.Combo);
            var def = Hotkeys.FindDef(id);
            return def != null ? Hotkeys.FormatCombo(def.PhimMacDinh) : string.Empty;
        }

        private int GetHotkeyExtraWidth()
        {
            return (_pnlHotkey != null && _hotkeyTable.HienCot) ? HK_EXTRA_W : 0;
        }

        private void BuildHotkeyPanel()
        {
            _hkSelfPid = Process.GetCurrentProcess().Id;

            _pnlHotkey = new Panel
            {
                Location = new Point(HK_PANEL_X, 26),
                Size = new Size(HK_PANEL_W, 560),
                BackColor = Color.FromArgb(248, 250, 252),
                BorderStyle = BorderStyle.FixedSingle,
                Visible = _hotkeyTable.HienCot
            };

            _chkHkEnabled = new CheckBox
            {
                Text = "Bật phím tắt",
                Checked = _hotkeyTable.BatChung,
                Location = new Point(6, 4),
                AutoSize = true,
                Font = new Font("Tahoma", 8.25f, FontStyle.Bold)
            };
            _chkHkEnabled.CheckedChanged += (s, e) =>
            {
                if (_hkSuppressUi) return;
                _hotkeyTable.BatChung = _chkHkEnabled.Checked;
                _settingsDirty = true;
                MarkHotkeyTableDirty();
                SyncGlobalHideHotkey(true);
                SyncAllHotkeysNow();
            };

            _lvHotkeys = new ListView
            {
                Location = new Point(2, 24),
                Size = new Size(HK_PANEL_W - 6, 460),
                View = View.Details,
                CheckBoxes = true,
                FullRowSelect = true,
                GridLines = true,
                MultiSelect = false,
                HideSelection = false,
                HeaderStyle = ColumnHeaderStyle.Nonclickable
            };
            _lvHotkeys.Columns.Add("Phím", 104);
            _lvHotkeys.Columns.Add("Chức năng", 100);

            var ctx = new ContextMenuStrip();
            _miHkProbe = new ToolStripMenuItem("Dò phím (ghi 20 phím đầu vào log)")
            {
                CheckOnClick = true,
                Checked = _hotkeyTable.DoPhim
            };
            _miHkProbe.CheckedChanged += (s, e) =>
            {
                if (_hkSuppressUi) return;
                _hotkeyTable.DoPhim = _miHkProbe.Checked;
                _settingsDirty = true;
                if (_hotkeyTable.DoPhim)
                {
                    ResetProbeStateForAll();
                    AppendLog("[Phím][Dò] Bật dò phím (ghi 20 phím đầu tiên nhận được từ Core).");
                }
                else
                {
                    AppendLog("[Phím][Dò] Đã tắt dò phím.");
                }
                MarkHotkeyTableDirty();
                SyncAllHotkeysNow();
            };
            ctx.Items.Add(_miHkProbe);
            _lvHotkeys.ContextMenuStrip = ctx;

            _lvHotkeys.MouseDown += (s, e) =>
            {
                _hkDblClickGuard = e.Clicks > 1;
            };
            _lvHotkeys.ItemCheck += (s, e) =>
            {
                if (_hkDblClickGuard) e.NewValue = e.CurrentValue;
            };
            _lvHotkeys.MouseUp += (s, e) =>
            {
                _hkDblClickGuard = false;
            };
            _lvHotkeys.ItemChecked += (s, e) =>
            {
                if (_hkSuppressUi || e == null || e.Item == null || !(e.Item.Tag is int)) return;
                int id = (int)e.Item.Tag;
                var row = _hotkeyTable.GetRow(id);
                if (row == null || row.Bat == e.Item.Checked) return;
                row.Bat = e.Item.Checked;
                _settingsDirty = true;
                MarkHotkeyTableDirty();
                if (id == Hotkeys.ID_AN_HIEN) SyncGlobalHideHotkey(true);
                SyncAllHotkeysNow();
            };
            _lvHotkeys.MouseDoubleClick += (s, e) =>
            {
                _hkDblClickGuard = false;
                var hit = _lvHotkeys.HitTest(e.Location);
                if (hit.Item == null || !(hit.Item.Tag is int)) return;
                int id = (int)hit.Item.Tag;
                bool isKeyCol = e.X < _lvHotkeys.Columns[0].Width;
                if (isKeyCol)
                {
                    BeginHotkeyCapture(id);
                }
                else
                {
                    if (_hkCapturing) EndHotkeyCapture(null);
                    RunHotkeyFromDoubleClick(id);
                }
            };

            _btnHkDefault = new Button
            {
                Text = "Mặc định",
                Size = new Size(72, 22),
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.FromArgb(230, 240, 250),
                Font = new Font("Tahoma", 7.75f)
            };
            _btnHkDefault.Click += (s, e) =>
            {
                if (_hkCapturing) EndHotkeyCapture(null);
                if (MessageBox.Show(this, "Đặt lại toàn bộ phím tắt về mặc định?", AppTitle,
                        MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
                    return;
                _hotkeyTable.ResetDefaults();
                _settingsDirty = true;
                RefreshHotkeyListUi();
                SetHotkeyMsg(string.Empty, false);
                MarkHotkeyTableDirty();
                SyncGlobalHideHotkey(true);
                SyncAllHotkeysNow();
                AppendLog("[Phím] Đã đặt lại toàn bộ phím tắt về mặc định.");
            };

            _lblHkMsg = new Label
            {
                Text = string.Empty,
                Size = new Size(HK_PANEL_W - 8, 28),
                ForeColor = Color.DimGray,
                Font = new Font("Tahoma", 7.5f)
            };

            _pnlHotkey.Controls.AddRange(new Control[] { _chkHkEnabled, _lvHotkeys, _btnHkDefault, _lblHkMsg });
            Controls.Add(_pnlHotkey);

            if (MainMenuStrip != null)
            {
                _mHkToggle = new ToolStripMenuItem(_hotkeyTable.HienCot ? "«" : "»")
                {
                    Alignment = ToolStripItemAlignment.Right,
                    ToolTipText = "Thu gọn / mở rộng cột phím tắt"
                };
                _mHkToggle.Click += (s, e) =>
                {
                    if (_hkCapturing) EndHotkeyCapture(null);
                    _hotkeyTable.HienCot = !_hotkeyTable.HienCot;
                    _mHkToggle.Text = _hotkeyTable.HienCot ? "«" : "»";
                    _settingsDirty = true;
                    RelayoutForm();
                };
                MainMenuStrip.Items.Add(_mHkToggle);
            }

            _lvHotkeys.LostFocus += (s, e) =>
            {
                if (_hkCapturing) EndHotkeyCapture(null);
            };
            Deactivate += (s, e) =>
            {
                if (_hkCapturing) EndHotkeyCapture(null);
            };

            RefreshHotkeyListUi();
        }

        private void RelayoutHotkeyPanel(int contentBottomY)
        {
            if (_pnlHotkey == null) return;
            _pnlHotkey.Visible = _hotkeyTable.HienCot;
            if (_mHkToggle != null)
                _mHkToggle.Text = _hotkeyTable.HienCot ? "«" : "»";
            if (!_hotkeyTable.HienCot) return;

            int panelH = Math.Max(80, contentBottomY - 28);
            _pnlHotkey.Location = new Point(HK_PANEL_X, 26);
            _pnlHotkey.Size = new Size(HK_PANEL_W, panelH);

            int bottomArea = 54; // nút Mặc định (22) + nhãn báo (28) + lề
            int lvH = Math.Max(20, panelH - 24 - bottomArea);
            _lvHotkeys.Location = new Point(2, 24);
            _lvHotkeys.Size = new Size(HK_PANEL_W - 6, lvH);

            int btnY = 24 + lvH + 3;
            _btnHkDefault.Location = new Point(4, btnY);
            _lblHkMsg.Location = new Point(4, btnY + 24);
            _lblHkMsg.Size = new Size(HK_PANEL_W - 10, 26);
        }

        private void RefreshHotkeyListUi()
        {
            if (_lvHotkeys == null) return;
            _hkSuppressUi = true;
            try
            {
                if (_chkHkEnabled != null) _chkHkEnabled.Checked = _hotkeyTable.BatChung;
                if (_miHkProbe != null) _miHkProbe.Checked = _hotkeyTable.DoPhim;
                if (_mHkToggle != null) _mHkToggle.Text = _hotkeyTable.HienCot ? "«" : "»";

                _lvHotkeys.BeginUpdate();
                _lvHotkeys.Items.Clear();
                for (int i = 0; i < Hotkeys.Defs.Length; i++)
                {
                    var d = Hotkeys.Defs[i];
                    var row = _hotkeyTable.GetRow(d.Id);
                    bool bat = row != null && row.Bat;
                    int combo = (row != null && row.Combo > 0) ? row.Combo : d.PhimMacDinh;
                    var item = new ListViewItem(Hotkeys.FormatCombo(combo))
                    {
                        Checked = bat,
                        Tag = d.Id
                    };
                    item.SubItems.Add(d.Ten);
                    _lvHotkeys.Items.Add(item);
                }
                _lvHotkeys.EndUpdate();
            }
            finally
            {
                _hkSuppressUi = false;
            }
        }

        private void SetHotkeyMsg(string text, bool isError)
        {
            if (_lblHkMsg == null) return;
            _lblHkMsg.Text = text ?? string.Empty;
            _lblHkMsg.ForeColor = isError ? Color.Red : Color.DarkBlue;
        }

        private void MarkHotkeyTableDirty()
        {
            _hkTableSeq++;
        }

        // ---- Ini [Hotkey] ----

        private void WriteHotkeyIniSection(StringBuilder sb)
        {
            sb.Append("[Hotkey]\r\n");
            _hotkeyTable.WriteIni(sb);
        }

        private void ApplyLoadedHotkeys(Dictionary<string, string> hotkeyMap)
        {
            _hotkeyTable.LoadIni(hotkeyMap);
            RefreshHotkeyListUi();
            MarkHotkeyTableDirty();
            if (IsHandleCreated)
            {
                SyncGlobalHideHotkey(true);
                SyncAllHotkeysNow();
            }
        }

        // ---- Bắt phím mới trong cột ----

        private HashSet<int> LoadGameKeysForCapture()
        {
            var keys = Hotkeys.PhimGameCoDinh();
            try
            {
                string dir = GLoginGameDir();
                string root = GameFolder.Root(dir);
                if (!string.IsNullOrEmpty(root))
                {
                    string accDir = Path.Combine(root, "Accounts");
                    if (Directory.Exists(accDir))
                    {
                        string[] subDirs = Directory.GetDirectories(accDir);
                        for (int i = 0; i < subDirs.Length; i++)
                        {
                            string iniPath = Path.Combine(subDirs[i], "Acce_Custom.ini");
                            if (!File.Exists(iniPath)) continue;
                            try
                            {
                                string txt = File.ReadAllText(iniPath, Encoding.Default);
                                foreach (int k in Hotkeys.DocAcceCustom(txt))
                                    keys.Add(k);
                            }
                            catch { }
                        }
                    }
                }
            }
            catch { }
            return keys;
        }

        private void BeginHotkeyCapture(int id)
        {
            var def = Hotkeys.FindDef(id);
            if (def == null) return;
            if (_lvHotkeys != null) _lvHotkeys.Focus();
            _hkCapturing = true;
            _hkCaptureId = id;
            _hkCaptureGameKeys = LoadGameKeysForCapture();
            // Tạm tắt Core (count=0) và gỡ hết RegisterHotKey để nhận được cả phím đang đăng ký
            UnregisterAllFallbackHotkeys();
            SyncGlobalHideHotkey(false);
            WriteZeroCountToAllMappings();
            SetHotkeyMsg("Bấm phím mới, Esc để huỷ", false);
        }

        private void EndHotkeyCapture(string infoMsg)
        {
            if (!_hkCapturing) return;
            _hkCapturing = false;
            _hkCaptureId = 0;
            _hkCaptureGameKeys = null;
            if (infoMsg != null) SetHotkeyMsg(infoMsg, false);
            else SetHotkeyMsg(string.Empty, false);
            MarkHotkeyTableDirty();
            SyncGlobalHideHotkey(false);
            SyncAllHotkeysNow();
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (!_hkCapturing) return base.ProcessCmdKey(ref msg, keyData);

            if (keyData == Keys.Escape)
            {
                EndHotkeyCapture(string.Empty);
                return true;
            }

            int vk = (int)(keyData & Keys.KeyCode);
            if (vk == 0 || Hotkeys.IsModifierVk(vk))
                return true;

            int combo = Hotkeys.FromWinFormsKeys(keyData);
            string err = Hotkeys.KiemTraPhim(combo, _hkCaptureId, _hotkeyTable, _hkCaptureGameKeys);
            if (err != null)
            {
                SetHotkeyMsg(err, true);
                return true;
            }

            int targetId = _hkCaptureId;
            var row = _hotkeyTable.GetRow(targetId);
            if (row == null)
            {
                EndHotkeyCapture(string.Empty);
                return true;
            }

            int oldCombo = row.Combo;
            row.Combo = combo;
            _hkCapturing = false;
            _hkCaptureId = 0;
            _hkCaptureGameKeys = null;

            // Nếu đổi phím an_hien và đang bật thì thử đăng ký ngay; thất bại thì trả lại phím cũ
            if (targetId == Hotkeys.ID_AN_HIEN && _hotkeyTable.BatChung && row.Bat && IsHandleCreated)
            {
                if (!TryRegisterGlobalHideCombo(combo))
                {
                    row.Combo = oldCombo;
                    SyncGlobalHideHotkey(false);
                    RefreshHotkeyListUi();
                    MarkHotkeyTableDirty();
                    SyncAllHotkeysNow();
                    SetHotkeyMsg("Không đăng ký được " + Hotkeys.FormatCombo(combo) + " (phần mềm khác đang dùng).", true);
                    return true;
                }
            }
            else
            {
                SyncGlobalHideHotkey(false);
            }

            _settingsDirty = true;
            RefreshHotkeyListUi();
            SetHotkeyMsg(string.Empty, false);
            MarkHotkeyTableDirty();
            SyncAllHotkeysNow();
            var def = Hotkeys.FindDef(targetId);
            AppendLog(string.Format("[Phím] Đổi phím \"{0}\": {1} -> {2}",
                def != null ? def.Ten : targetId.ToString(),
                Hotkeys.FormatCombo(oldCombo),
                Hotkeys.FormatCombo(combo)));
            return true;
        }

        // ---- Timer 100 ms, FileMapping Core và Dự phòng ----

        private void StartHotkeyTimer()
        {
            if (_hkTimer != null) return;
            _hkTimer = new System.Windows.Forms.Timer { Interval = 100 };
            _hkTimer.Tick += (s, e) =>
            {
                try { SyncAllHotkeysNow(); }
                catch { }
            };
            _hkTimer.Start();
        }

        private void OnHotkeyHandleCreated()
        {
            if (_wmKl3dHotkey == 0)
                _wmKl3dHotkey = RegisterWindowMessageA("WM_KL3D_HOTKEY");
            if (_wmKl3dHotkey != 0)
            {
                try { ChangeWindowMessageFilterEx(Handle, _wmKl3dHotkey, MSGFLT_ALLOW, IntPtr.Zero); }
                catch { }
            }
            _hkHideRegistered = false;
            _hkHideRegCombo = 0;
            _hkFallbackReg.Clear();
            MarkHotkeyTableDirty();
            SyncGlobalHideHotkey(true);
            SyncAllHotkeysNow();
        }

        private void OnHotkeyHandleDestroyed()
        {
            WriteZeroCountAndHwndToAllMappings();
            UnregisterAllFallbackHotkeys();
            if (_hkHideRegistered)
            {
                try { UnregisterHotKey(Handle, HOTKEY_HIDE_ID); } catch { }
                _hkHideRegistered = false;
                _hkHideRegCombo = 0;
            }
        }

        private void OnHotkeyFormClosed()
        {
            if (_hkTimer != null)
            {
                _hkTimer.Stop();
                _hkTimer.Dispose();
                _hkTimer = null;
            }
            WriteZeroCountAndHwndToAllMappings();
            CloseAllHotkeyMappings();
            UnregisterAllFallbackHotkeys();
            if (_hkHideRegistered && IsHandleCreated)
            {
                try { UnregisterHotKey(Handle, HOTKEY_HIDE_ID); } catch { }
                _hkHideRegistered = false;
                _hkHideRegCombo = 0;
            }
        }

        private bool HandleHotkeyWndProc(ref Message m)
        {
            if (m.Msg == WM_HOTKEY)
            {
                int wp = m.WParam.ToInt32();
                if (wp == HOTKEY_HIDE_ID)
                {
                    OnHotkeyTriggered(Hotkeys.ID_AN_HIEN, 0, false);
                    return true;
                }
                int fbId = wp - HOTKEY_FALLBACK_BASE;
                if (fbId >= 1 && fbId <= Hotkeys.Defs.Length && fbId != Hotkeys.ID_AN_HIEN)
                {
                    int fgPid = GetForegroundPid();
                    var fgAcc = GetAccountByPid(fgPid);
                    if (fgAcc == null || fgAcc.HotkeyRoute != "DU_PHONG")
                    {
                        UnregisterAllFallbackHotkeys();
                        return true;
                    }
                    OnHotkeyTriggered(fbId, fgPid, false);
                    return true;
                }
                return false;
            }
            if (_wmKl3dHotkey != 0 && (uint)m.Msg == _wmKl3dHotkey)
            {
                int id = m.WParam.ToInt32();
                int pid = m.LParam.ToInt32();
                if (id == Hotkeys.ID_AN_HIEN) return true;
                OnHotkeyTriggered(id, pid, true);
                return true;
            }
            return false;
        }

        private static int GetForegroundPid()
        {
            IntPtr fg = GetForegroundWindow();
            if (fg == IntPtr.Zero) return 0;
            uint pid;
            GetWindowThreadProcessId(fg, out pid);
            return (int)pid;
        }

        private void CloseHotkeyMapping(int pid)
        {
            HotkeyMapSlot slot;
            if (!_hkMappings.TryGetValue(pid, out slot)) return;
            _hkMappings.Remove(pid);
            ReleaseSlot(slot);
        }

        private void CloseAllHotkeyMappings()
        {
            foreach (var kv in _hkMappings)
                ReleaseSlot(kv.Value);
            _hkMappings.Clear();
        }

        private static void ReleaseSlot(HotkeyMapSlot slot)
        {
            if (slot == null) return;
            if (slot.View != IntPtr.Zero)
            {
                try { UnmapViewOfFile(slot.View); } catch { }
                slot.View = IntPtr.Zero;
            }
            if (slot.Handle != IntPtr.Zero)
            {
                try { CloseHandle(slot.Handle); } catch { }
                slot.Handle = IntPtr.Zero;
            }
        }

        private void WriteZeroCountToAllMappings()
        {
            foreach (var kv in _hkMappings)
            {
                var slot = kv.Value;
                if (slot == null || slot.View == IntPtr.Zero) continue;
                try
                {
                    Marshal.WriteInt32(slot.View, HK_OFF_COUNT, 0);
                    slot.LastSwallow = false;
                }
                catch { }
            }
        }

        private void WriteZeroCountAndHwndToAllMappings()
        {
            foreach (var kv in _hkMappings)
            {
                var slot = kv.Value;
                if (slot == null || slot.View == IntPtr.Zero) continue;
                try
                {
                    Marshal.WriteInt32(slot.View, HK_OFF_COUNT, 0);
                    Thread.MemoryBarrier();
                    Marshal.WriteInt32(slot.View, HK_OFF_HWNDGUI, 0);
                    slot.LastSwallow = false;
                    slot.LastHwnd = 0;
                }
                catch { }
            }
        }

        private void ResetProbeStateForAll()
        {
            for (int i = 0; i < _accounts.Count; i++)
                _accounts[i].HotkeyProbeLogged = 0;
            foreach (var kv in _hkMappings)
            {
                var slot = kv.Value;
                if (slot == null || slot.View == IntPtr.Zero) continue;
                try
                {
                    Marshal.WriteInt32(slot.View, HK_OFF_PROBECOUNT, 0);
                }
                catch { }
            }
        }

        private void WriteCoreHotkeyTable(HotkeyMapSlot slot, bool allowSwallow)
        {
            if (slot == null || slot.View == IntPtr.Zero) return;
            IntPtr view = slot.View;
            int hwndInt = IsHandleCreated ? Handle.ToInt32() : 0;

            Marshal.WriteInt32(view, HK_OFF_COUNT, 0);
            Thread.MemoryBarrier();

            int n = 0;
            if (allowSwallow)
            {
                for (int i = 0; i < Hotkeys.Defs.Length && n < 64; i++)
                {
                    var d = Hotkeys.Defs[i];
                    if (d.Id == Hotkeys.ID_AN_HIEN) continue;
                    var row = _hotkeyTable.GetRow(d.Id);
                    if (row == null || !row.Bat || row.Combo <= 0) continue;
                    Marshal.WriteInt32(view, HK_OFF_DONG + n * 8, row.Combo);
                    Marshal.WriteInt32(view, HK_OFF_DONG + n * 8 + 4, d.Id);
                    n++;
                }
            }

            Marshal.WriteInt32(view, HK_OFF_HWNDGUI, hwndInt);
            Marshal.WriteInt32(view, HK_OFF_PIDGUI, _hkSelfPid);
            Marshal.WriteInt32(view, HK_OFF_PROBEON, _hotkeyTable.DoPhim ? 1 : 0);
            Thread.MemoryBarrier();
            Marshal.WriteInt32(view, HK_OFF_COUNT, n);

            slot.WrittenOnce = true;
            slot.LastSeq = _hkTableSeq;
            slot.LastHwnd = hwndInt;
            slot.LastSwallow = allowSwallow;
            slot.LastProbeOn = _hotkeyTable.DoPhim;
        }

        private void SyncAllHotkeysNow()
        {
            int now = Environment.TickCount;
            int hwndInt = IsHandleCreated ? Handle.ToInt32() : 0;

            var alivePids = new HashSet<int>();
            for (int i = 0; i < _accounts.Count; i++)
            {
                var acc = _accounts[i];
                if (acc == null) continue;
                alivePids.Add(acc.Pid);

                if (acc.Mem == null || !acc.Mem.IsCoreInjected())
                {
                    CloseHotkeyMapping(acc.Pid);
                    acc.HotkeyRoute = "DU_PHONG";
                    continue;
                }

                HotkeyMapSlot slot;
                if (!_hkMappings.TryGetValue(acc.Pid, out slot))
                {
                    slot = new HotkeyMapSlot();
                    _hkMappings[acc.Pid] = slot;
                }

                if (slot.View == IntPtr.Zero)
                {
                    if (slot.NextRetryTick != 0 && (uint)unchecked(now - slot.NextRetryTick) >= 0x80000000u)
                    {
                        acc.HotkeyRoute = "DU_PHONG";
                        continue;
                    }
                    IntPtr hMap = OpenFileMappingA(FILE_MAP_READ | FILE_MAP_WRITE, false, "KL3DAuto_Hotkey_" + acc.Pid);
                    if (hMap == IntPtr.Zero)
                    {
                        slot.MissCount++;
                        slot.NextRetryTick = unchecked(now + 2000);
                        acc.HotkeyRoute = "DU_PHONG";
                        if (slot.MissCount >= 2 && !acc.HotkeyOldCoreLogged)
                        {
                            acc.HotkeyOldCoreLogged = true;
                            AppendLog(string.Format("[Phím][{0}] mở lại game để dùng phím tắt qua Core, tạm dùng cách dự phòng.", AlarmCharName(acc)));
                        }
                        continue;
                    }
                    IntPtr view = MapViewOfFile(hMap, FILE_MAP_READ | FILE_MAP_WRITE, 0, 0, new UIntPtr(HK_MAP_SIZE));
                    if (view == IntPtr.Zero)
                    {
                        CloseHandle(hMap);
                        slot.NextRetryTick = unchecked(now + 2000);
                        acc.HotkeyRoute = "DU_PHONG";
                        continue;
                    }
                    int magic = Marshal.ReadInt32(view, HK_OFF_MAGIC);
                    int ver = Marshal.ReadInt32(view, HK_OFF_VER);
                    if (magic != HK_MAGIC || ver != HK_VER)
                    {
                        UnmapViewOfFile(view);
                        CloseHandle(hMap);
                        slot.NextRetryTick = unchecked(now + 2000);
                        acc.HotkeyRoute = "DU_PHONG";
                        continue;
                    }
                    slot.Handle = hMap;
                    slot.View = view;
                    slot.NextRetryTick = 0;
                    slot.MissCount = 0;
                    slot.WrittenOnce = false;
                }

                uint keySeen = (uint)Marshal.ReadInt32(slot.View, HK_OFF_KEYSEEN);
                string route = Hotkeys.ChonDuong(true, keySeen);
                if (route != acc.HotkeyRoute)
                {
                    acc.HotkeyRoute = route;
                    AppendLog(string.Format("[Phím][{0}] Đổi đường phím tắt -> {1}.", AlarmCharName(acc), route));
                }

                bool allowSwallow = (route == "CORE") && _hotkeyTable.BatChung && !_hkCapturing;
                if (!slot.WrittenOnce || slot.LastSeq != _hkTableSeq || slot.LastHwnd != hwndInt
                    || slot.LastSwallow != allowSwallow || slot.LastProbeOn != _hotkeyTable.DoPhim)
                {
                    WriteCoreHotkeyTable(slot, allowSwallow);
                }

                if (_hotkeyTable.DoPhim)
                {
                    int pCount = Marshal.ReadInt32(slot.View, HK_OFF_PROBECOUNT);
                    if (pCount < 0) pCount = 0;
                    if (pCount > 20) pCount = 20;
                    while (acc.HotkeyProbeLogged < pCount)
                    {
                        uint val = (uint)Marshal.ReadInt32(slot.View, HK_OFF_PROBE + acc.HotkeyProbeLogged * 4);
                        string txt = (val == 0xFFFFFFFFu) ? "(phím chữ)" : Hotkeys.FormatCombo((int)val);
                        if (string.IsNullOrEmpty(txt)) txt = "0x" + val.ToString("X");
                        AppendLog(string.Format("[Phím][Dò][{0}] {1}", AlarmCharName(acc), txt));
                        acc.HotkeyProbeLogged++;
                        if (acc.HotkeyProbeLogged == 20)
                            AppendLog(string.Format("[Phím][Dò][{0}] xong dò.", AlarmCharName(acc)));
                    }
                }
            }

            // Đóng mapping của acc không còn tồn tại
            if (_hkMappings.Count > alivePids.Count)
            {
                var stale = new List<int>();
                foreach (var kv in _hkMappings)
                    if (!alivePids.Contains(kv.Key)) stale.Add(kv.Key);
                for (int i = 0; i < stale.Count; i++)
                    CloseHotkeyMapping(stale[i]);
            }

            SyncFallbackHotkeys();
        }

        private bool TryRegisterGlobalHideCombo(int combo)
        {
            if (!IsHandleCreated || combo <= 0) return false;
            if (_hkHideRegistered)
            {
                try { UnregisterHotKey(Handle, HOTKEY_HIDE_ID); } catch { }
                _hkHideRegistered = false;
                _hkHideRegCombo = 0;
            }
            uint mods = Hotkeys.ToWin32Modifiers(combo) | MOD_NOREPEAT;
            uint vk = (uint)(combo & Hotkeys.VK_MASK);
            if (RegisterHotKey(Handle, HOTKEY_HIDE_ID, mods, vk))
            {
                _hkHideRegistered = true;
                _hkHideRegCombo = combo;
                return true;
            }
            return false;
        }

        private void SyncGlobalHideHotkey(bool logFailure)
        {
            if (!IsHandleCreated) return;
            var row = _hotkeyTable.GetRow(Hotkeys.ID_AN_HIEN);
            bool want = _hotkeyTable.BatChung && row != null && row.Bat && row.Combo > 0 && !_hkCapturing;
            if (!want)
            {
                if (_hkHideRegistered)
                {
                    try { UnregisterHotKey(Handle, HOTKEY_HIDE_ID); } catch { }
                    _hkHideRegistered = false;
                    _hkHideRegCombo = 0;
                }
                return;
            }
            if (_hkHideRegistered && _hkHideRegCombo == row.Combo) return;
            if (!TryRegisterGlobalHideCombo(row.Combo) && logFailure)
            {
                string keyName = Hotkeys.FormatCombo(row.Combo);
                AppendLog("Không đăng ký được phím tắt " + keyName + " (đã có chương trình khác dùng).");
            }
        }

        private void UnregisterAllFallbackHotkeys()
        {
            if (_hkFallbackReg.Count == 0) return;
            if (IsHandleCreated)
            {
                foreach (var kv in _hkFallbackReg)
                {
                    try { UnregisterHotKey(Handle, HOTKEY_FALLBACK_BASE + kv.Key); } catch { }
                }
            }
            _hkFallbackReg.Clear();
        }

        private void SyncFallbackHotkeys()
        {
            if (!IsHandleCreated || !_hotkeyTable.BatChung || _hkCapturing)
            {
                UnregisterAllFallbackHotkeys();
                return;
            }
            int fgPid = GetForegroundPid();
            var fgAcc = GetAccountByPid(fgPid);
            if (fgAcc == null || fgAcc.HotkeyRoute != "DU_PHONG")
            {
                UnregisterAllFallbackHotkeys();
                return;
            }

            for (int i = 0; i < Hotkeys.Defs.Length; i++)
            {
                var d = Hotkeys.Defs[i];
                if (d.Id == Hotkeys.ID_AN_HIEN) continue;
                var row = _hotkeyTable.GetRow(d.Id);
                bool need = row != null && row.Bat && row.Combo > 0;
                int oldCombo;
                bool hasReg = _hkFallbackReg.TryGetValue(d.Id, out oldCombo);

                if (!need)
                {
                    if (hasReg)
                    {
                        try { UnregisterHotKey(Handle, HOTKEY_FALLBACK_BASE + d.Id); } catch { }
                        _hkFallbackReg.Remove(d.Id);
                    }
                    continue;
                }
                if (hasReg && oldCombo == row.Combo) continue;
                if (hasReg)
                {
                    try { UnregisterHotKey(Handle, HOTKEY_FALLBACK_BASE + d.Id); } catch { }
                    _hkFallbackReg.Remove(d.Id);
                }

                uint mods = Hotkeys.ToWin32Modifiers(row.Combo) | MOD_NOREPEAT;
                uint vk = (uint)(row.Combo & Hotkeys.VK_MASK);
                if (RegisterHotKey(Handle, HOTKEY_FALLBACK_BASE + d.Id, mods, vk))
                {
                    _hkFallbackReg[d.Id] = row.Combo;
                }
                else
                {
                    string failKey = d.Id + ":" + row.Combo;
                    if (_hkFallbackFailLogged.Add(failKey))
                        AppendLog(string.Format("[Phím] Dự phòng không đăng ký được {0} ({1}), có thể phần mềm khác đang dùng.",
                            Hotkeys.FormatCombo(row.Combo), d.Ten));
                }
            }
        }

        // ---- Nhận phím & chạy chức năng ----

        private void OnHotkeyTriggered(int id, int pid, bool fromCore)
        {
            if (!_hotkeyTable.BatChung || _hkCapturing) return;
            var row = _hotkeyTable.GetRow(id);
            if (row == null || !row.Bat) return;
            if (fromCore && id == Hotkeys.ID_AN_HIEN) return;
            if (!_hkChongLap.Nhan(id, pid, Environment.TickCount)) return;

            if (id != Hotkeys.ID_AN_HIEN && GetAccountByPid(pid) == null) return;

            // Không gọi QueryLua ngay trong WndProc (tránh treo luồng game)
            BeginInvoke(new Action(() => SafeExecuteHotkey(id, pid)));
        }

        private void SafeExecuteHotkey(int id, int pid)
        {
            try
            {
                ExecuteHotkeyAction(id, pid);
            }
            catch (Exception ex)
            {
                AppendLog("[Phím] Lỗi thực thi phím tắt #" + id + ": " + ex.Message);
            }
        }

        private void RunHotkeyFromDoubleClick(int id)
        {
            if (id == Hotkeys.ID_AN_HIEN)
            {
                SafeExecuteHotkey(id, 0);
                return;
            }
            var acc = ActiveAccount;
            if (acc == null)
            {
                SetHotkeyMsg("Chưa có nhân vật nào.", true);
                return;
            }
            SafeExecuteHotkey(id, acc.Pid);
        }

        private bool SetAccSetting(AccountContext acc, Control control, string value)
        {
            if (acc == null || control == null) return false;
            if (!acc.HasLoadedSavedProfile)
            {
                AppendLog(string.Format("[Phím][{0}] chưa nạp hồ sơ, bỏ qua.", AlarmCharName(acc)));
                return false;
            }
            string key;
            if (!_controlKeys.TryGetValue(control, out key)) return false;
            acc.Settings[key] = value;
            _settingsDirty = true;

            if (acc == ActiveAccount)
            {
                bool old = _suppressUiSync;
                _suppressUiSync = true;
                try
                {
                    ApplyControlValue(control, value);
                    if (control == _cboxTheoSau && _chkTuTheo != null)
                        _chkTuTheo.Checked = (value == "1");
                }
                finally
                {
                    _suppressUiSync = old;
                }
            }
            return true;
        }

        private List<AccountContext> GetGroupAccounts(AccountContext acc)
        {
            var list = new List<AccountContext>();
            if (acc == null) return list;
            int targetGroup = _numGroup != null ? GetI(acc.Settings, _numGroup, 1) : 1;
            for (int i = 0; i < _accounts.Count; i++)
            {
                var a = _accounts[i];
                int g = _numGroup != null ? GetI(a.Settings, _numGroup, 1) : 1;
                if (g == targetGroup) list.Add(a);
            }
            return list;
        }

        private string ReadFightModeOf(AccountContext acc)
        {
            if (acc == null) return "11";
            if (_rdioKey != null && GetB(acc.Settings, _rdioKey, false)) return "key";
            if (_rdioGom != null && GetB(acc.Settings, _rdioGom, false)) return "gom";
            if (_rdioTen != null && GetB(acc.Settings, _rdioTen, false)) return "ten";
            return "11";
        }

        private void SetAccAutoEnabled(AccountContext acc, bool enabled)
        {
            if (acc == null) return;
            acc.IsAutoEnabled = enabled;
            var row = FindRow(acc.Pid);
            if (row != null && row.Checked != enabled)
            {
                bool old = _suppressPauseLog;
                _suppressPauseLog = true;
                try { row.Checked = enabled; }
                finally { _suppressPauseLog = old; }
            }
            ResetTempMemory(acc, enabled ? "bat" : "dung");
        }

        internal void ExecuteHotkeyAction(int id, int pid)
        {
            var def = Hotkeys.FindDef(id);
            if (def == null) return;
            string keyText = GetHotkeyText(id);

            if (id == Hotkeys.ID_AN_HIEN)
            {
                ToggleSelectedGames();
                return;
            }

            var acc = GetAccountByPid(pid);
            if (acc == null) return;
            string name = AlarmCharName(acc);

            switch (def.Id)
            {
                case Hotkeys.ID_BAT_TAT:
                {
                    bool next = !acc.IsAutoEnabled;
                    SetAccAutoEnabled(acc, next);
                    AppendLog(string.Format("[Phím][{0}] {1}: {2} auto", name, keyText, next ? "BẬT" : "TẮT"));
                    break;
                }
                case Hotkeys.ID_DUNG_HET:
                {
                    var states = new List<KeyValuePair<int, bool>>();
                    for (int i = 0; i < _accounts.Count; i++)
                        states.Add(new KeyValuePair<int, bool>(_accounts[i].Pid, _accounts[i].IsAutoEnabled));
                    var res = Hotkeys.PauseAll(states, _hkPauseRemembered);
                    _hkPauseRemembered = res.NewRemembered;

                    if (res.ToStop.Count > 0)
                    {
                        for (int i = 0; i < res.ToStop.Count; i++)
                            SetAccAutoEnabled(GetAccountByPid(res.ToStop[i]), false);
                        AppendLog(string.Format("[Phím][{0}] {1}: TẠM DỪNG hết ({2} nhân vật)", name, keyText, res.ToStop.Count));
                    }
                    else if (res.ToStart.Count > 0)
                    {
                        for (int i = 0; i < res.ToStart.Count; i++)
                            SetAccAutoEnabled(GetAccountByPid(res.ToStart[i]), true);
                        AppendLog(string.Format("[Phím][{0}] {1}: CHẠY LẠI ({2} nhân vật)", name, keyText, res.ToStart.Count));
                    }
                    else
                    {
                        AppendLog(string.Format("[Phím][{0}] {1}: không có nhân vật nào để bật lại", name, keyText));
                    }
                    break;
                }
                case Hotkeys.ID_SKILL:
                {
                    bool cur = GetB(acc.Settings, _cboxSkillOnOff, true);
                    bool next = !cur;
                    if (SetAccSetting(acc, _cboxSkillOnOff, next ? "1" : "0"))
                        AppendLog(string.Format("[Phím][{0}] {1}: {2} skill", name, keyText, next ? "BẬT" : "TẮT"));
                    break;
                }
                case Hotkeys.ID_THEO_KEY:
                {
                    var grp = GetGroupAccounts(acc);
                    bool pressedIsKey = ReadFightModeOf(acc) == "key";
                    var states = new List<TheoKeyAccState>();
                    for (int i = 0; i < grp.Count; i++)
                    {
                        var a = grp[i];
                        states.Add(new TheoKeyAccState
                        {
                            Pid = a.Pid,
                            CurrentMode = ReadFightModeOf(a),
                            SavedPrevMode = a.HotkeyPrevFightMode
                        });
                    }
                    var tk = Hotkeys.TheoKey(pressedIsKey, states);
                    int applied = 0;
                    for (int i = 0; i < tk.Updates.Count; i++)
                    {
                        var u = tk.Updates[i];
                        var a = GetAccountByPid(u.Pid);
                        if (a == null) continue;
                        if (!a.HasLoadedSavedProfile)
                        {
                            AppendLog(string.Format("[Phím][{0}] chưa nạp hồ sơ, bỏ qua.", AlarmCharName(a)));
                            continue;
                        }
                        SetAccSetting(a, _rdio11, u.NewMode == "11" ? "1" : "0");
                        SetAccSetting(a, _rdioGom, u.NewMode == "gom" ? "1" : "0");
                        SetAccSetting(a, _rdioKey, u.NewMode == "key" ? "1" : "0");
                        SetAccSetting(a, _rdioTen, u.NewMode == "ten" ? "1" : "0");
                        a.HotkeyPrevFightMode = u.NewSavedPrevMode ?? string.Empty;
                        applied++;
                    }
                    AppendLog(string.Format("[Phím][{0}] {1}: {2} ({3} nhân vật)",
                        name, keyText, tk.TurningOnKey ? "BẬT đánh theo Key" : "VỀ chế độ đánh cũ", applied));
                    break;
                }
                case Hotkeys.ID_THEO_SAU:
                {
                    bool cur = GetB(acc.Settings, _cboxTheoSau, false);
                    bool next = !cur;
                    var grp = GetGroupAccounts(acc);
                    int applied = 0;
                    for (int i = 0; i < grp.Count; i++)
                        if (SetAccSetting(grp[i], _cboxTheoSau, next ? "1" : "0")) applied++;
                    AppendLog(string.Format("[Phím][{0}] {1}: {2} theo sau ({3} nhân vật)",
                        name, keyText, next ? "BẬT" : "TẮT", applied));
                    break;
                }
                case Hotkeys.ID_NHAT_DO:
                {
                    bool cur = GetB(acc.Settings, _cboxTuNhatVatPham, true);
                    bool next = !cur;
                    if (SetAccSetting(acc, _cboxTuNhatVatPham, next ? "1" : "0"))
                        AppendLog(string.Format("[Phím][{0}] {1}: {2} nhặt đồ", name, keyText, next ? "BẬT" : "TẮT"));
                    break;
                }
                case Hotkeys.ID_LEN_NGUA:
                {
                    var grp = GetGroupAccounts(acc);
                    AppendLog(string.Format("[Phím][{0}] {1}: Lên ngựa ({2} nhân vật)", name, keyText, grp.Count));
                    RunMountForAccounts(grp, true, "Phím");
                    break;
                }
                case Hotkeys.ID_XUONG_NGUA:
                {
                    var grp = GetGroupAccounts(acc);
                    AppendLog(string.Format("[Phím][{0}] {1}: Xuống ngựa ({2} nhân vật)", name, keyText, grp.Count));
                    RunMountForAccounts(grp, false, "Phím");
                    break;
                }
                case Hotkeys.ID_PET:
                {
                    bool summon = (acc.PetHpText == "Nghỉ" || acc.PetHpText == "--" || string.IsNullOrEmpty(acc.PetHpText));
                    AppendLog(string.Format("[Phím][{0}] {1}: {2}", name, keyText, summon ? "Xuất pet" : "Thu pet"));
                    RunPetForAccounts(new List<AccountContext> { acc }, summon, "Phím");
                    break;
                }
                case Hotkeys.ID_SAP_XEP:
                {
                    AppendLog(string.Format("[Phím][{0}] {1}: Sắp xếp tay nải", name, keyText));
                    RunPackUpBagsForAccounts(new List<AccountContext> { acc }, "Phím");
                    break;
                }
                case Hotkeys.ID_MOI_DOI:
                {
                    var grp = GetGroupAccounts(acc);
                    AppendLog(string.Format("[Phím][{0}] {1}: Mời đội nhóm ({2} nhân vật)", name, keyText, Math.Max(0, grp.Count - 1)));
                    RunInviteToTeam(acc, grp, "Phím");
                    break;
                }
                case Hotkeys.ID_TRIEU_TAP:
                {
                    int sent = RunSummonGroupToLeader(acc, "Phím");
                    AppendLog(string.Format("[Phím][{0}] {1}: Triệu tập nhóm ({2} nhân vật)", name, keyText, sent));
                    break;
                }
                case Hotkeys.ID_XOA_TAM:
                {
                    if (acc.Mem == null || !acc.Mem.IsCoreInjected())
                    {
                        AppendLog(string.Format("[Phím][{0}] {1}: chưa gắn vào game.", name, keyText));
                        return;
                    }
                    ResetTempMemory(acc, "thu_cong");
                    AppendLog(string.Format("[Phím][{0}] {1}: Đã dọn bộ nhớ tạm (giữ lượt trong ngày).", name, keyText));
                    break;
                }
            }
        }
    }
}
