using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;
using KL3DAuto.Bridge;

namespace KL3DAuto.Gui
{
    /// <summary>
    /// Giao diện chuẩn GAutoFree (v2.4.3.8) cho Kiếm Long 3D (KL3DClient.exe).
    /// Khớp toàn bộ Menu (Hệ thống, Tiện ích, Thiết lập, G-Login, Help) và 6 Tab:
    /// Tổng hợp | Kỹ năng | Vật phẩm | Thương nhân | Nhiệm vụ | Tiện ích.
    /// Chống crash: mọi lệnh Lua chạy qua KL3DAuto.Core.dll đều bọc pcall + SEH + khôi phục stack.
    /// </summary>
    public sealed partial class MainForm : Form
    {
        private readonly List<AccountContext> _accounts = new List<AccountContext>();
        private int _selectedPid = 0;
        private readonly Dictionary<string, Dictionary<string, string>> _savedCharProfiles = new Dictionary<string, Dictionary<string, string>>();
        private readonly Timer _timer = new Timer();

        private ListView _lvChars;
        private TabControl _tabMain;
        private StatusStrip _statusStrip;
        private ToolStripStatusLabel _lblStatus;

        // Menu items có trạng thái check
        private ToolStripMenuItem _mLightMode, _mUseF1Skill, _mAutoConfirmScene, _mKMNH, _mHideNames, _mShowLog;
        private ToolStripMenuItem _mAutoPackUpBag, _mExitWhenQuestDone, _mResetAtMidnight, _mAutoHealRepair, _mAutoSwitchPet;
        private string _bankStoreNames = "";
        private readonly Dictionary<int, string> _groupKeys = new Dictionary<int, string>();
        private NumericUpDown _numGroup;
        private const int KMNH_KHI = 70;
        private const int KMNH_MAU = 70;
        private ToolStripMenuItem _mTrainSpeed, _mShutdownWhenNoGame;   // Tiện ích (06/12)
        private bool _accFrameCollapsed = false;                           // Thu khung tài khoản (06/12)
        private readonly ShutdownGuard _shutdownGuard = new ShutdownGuard();
        private readonly Stopwatch _shutdownClock = Stopwatch.StartNew();
        internal Action _runShutdownCommand;
        private Form _shutdownForm;
        private Label _shutdownLabel;
        private Timer _shutdownTimer;
        private bool _shutdownProgrammaticClose = false;
        private bool _enableTimers = false;
        private bool _lastGameAlive = false;

        // Bảng thao tác nhanh [+], khung Log vàng & Tooltip
        private Button _btnQuickToggle, _btnCollapseToggle;
        private Panel _pnlQuickBar;
        private TextBox _txtLog;
        private readonly ToolTip _toolTip = new ToolTip { IsBalloon = true, AutoPopDelay = 8000, InitialDelay = 250, ReshowDelay = 150, ShowAlways = true };
        private string _lootExcludeList = "";
        private string _lootIncludeList = "";
        private string _discardList = "";
        private string _sellList = "";
        private string _buyList = "";
        private string _protectList = "";
        private string _npcBanSpec = "";
        private string _npcSuaSpec = "";
        private string _npcMuaSpec = "";
        private bool _quickBarExpanded = false;
        private bool _suppressPauseLog = false;
        private bool _suppressUiSync = false;

        // Tab Tổng hợp
        private CheckBox _cboxDanhQuai, _cboxBanKinh, _cboxOnlyPet, _cboxTheoSau;
        private RadioButton _rdio11, _rdioGom, _rdioKey, _rdioTen, _rdioTheoDoiTruong, _rdioTheoTen;
        private NumericUpDown _numBanKinh, _numTamDanh, _numGom, _numTrainX, _numTrainY;
        private ComboBox _cboMap;
        private TextBox _txtTargetName, _txtFollowName;
        private Button _btnMobFilter;
        private string _mobPriorityList = "";
        private string _mobIgnoreList = "";
        private NumericUpDown _numHP, _numMP, _numPetHP;
        private CheckBox _cboxCongSinh, _cboxHuyetTe, _cboxTuAOE;
        private ComboBox _cboPetCS, _cboPetHT, _cboXuatPet;
        private CheckBox _cboxNMBuff, _cboxNMChonMucTieu, _cboxNMBanThan, _cboxNMPet, _cboxNMCustomList, _cboxNMDanhSach, _cboxNMPQuang, _cboxNMUuTienBoc, _cboxNMRevive, _cboxNMCungMay, _cboxNMXuongNgua;
        private string _nmBuffList = "";
        private string _nmCustomBuffList = "";
        private NumericUpDown _numNMPhamVi, _numNMBanThan, _numNMParty, _numNMPet, _numNMPQuangSec, _numPetMaxLv;
        private ComboBox _cboNMSkill;
        private CheckBox _cboxDungItem, _cboxTuSuaDo, _cboxAutoStat, _cboxPTLv, _cboxPTTuVao, _cboxPTChoVao, _cboxPTMoiCungMay, _cboxPTAccAuto;
        private ComboBox _cboAutoStat;
        private NumericUpDown _numPTLv;
        private string _timedItemsList = "", _ptAcceptList = "", _ptAllowList = "", _ptBanList = "";

        // Tab Kỹ năng (Khối 1: Đánh quái tự nạp & ưu tiên kiểu iAuto; Khối 2: Buff hỗ trợ định kỳ kiểu GAuto)
        private CheckBox _cboxSkillOnOff, _cboxBuffHoTro, _cboxAutoPK, _cboxShowAllSkills;
        private CheckBox[] _cboxFSlots = new CheckBox[10];
        private NumericUpDown _numSkillDelay;
        private ListView _lvAttackSkills, _lvBuffSkills;
        private NumericUpDown _numSkillItemDelay, _numBuffSec;
        private ComboBox _cboBuffPick;
        private string _attackSkillsList = "";
        private string _buffSkillsList = "";
        private string _skillInfoList = "";
        private bool _suppressSkillUi = false;

        internal sealed class SkillEntry
        {
            public bool Enabled;
            public string Key = "";
            public int DelaySec;
            public string Name = "";
        }

        internal sealed class SkillMeta
        {
            public int Id;
            public string Kind = "";
            public int Sec;
            public string Need = "";
            public string Other = "";
        }

        // Tab Vật phẩm
        private CheckBox _cboxTuNhatVatPham, _cboxHuyVatPham, _cboxDanhSachBan, _cboxHuyDoDom, _cboxGiuVK, _cboxDayThungVeThanh, _cboxDayNgung;
        private CheckBox _cboxKhongNhatPB, _cboxVeThieuDo, _cboxVeSuaDo, _cboxVeTriLieu;
        private RadioButton _rdioNhatHet, _rdioNhatHetTru, _rdioNhatTheoDS;
        private NumericUpDown _numNhatRange, _numDayNgungPhut, _numVeSuaPct, _numVeTriLieuPct;

        // Tab Thương nhân (Ưu tiên 1)
        private CheckBox _cboxTNFullAuto, _cboxTNFixKetThanh, _cboxTNTuNhanPhieu, _cboxTNMinhGiaCao, _cboxTNFriendGiaCao;
        private NumericUpDown _numTNLuot, _numHomeCity, _numFriendCity, _numTNMinhGia, _numTNFriendGia, _numTNNpcX, _numTNNpcY;
        private CheckBox _cboxTNRunOnly;
        private ComboBox _cboTNMinhItem, _cboTNFriendItem;
        // Hàng thương nhân (bảng TNItem trong TLBB.db của GAutoFree)
        private static readonly string[] TNItems = { "20400001 - Đại Lý Thạch", "20400002 - Mạch Nha", "20400003 - Mẫu Đơn", "20400004 - Bì Cách", "20400005 - Muối", "20400006 - Đồng Dầu", "20400007 - Đồng Kính", "20400008 - Đường", "20400009 - Chỉ Trương", "20400010 - Lá Trà", "20400011 - Nến", "20400012 - Miên Bố", "20400013 - Mộc Tài", "20400014 - Nhiễm Liệu", "20400015 - Sinh Thiết", "20400016 - Bạch Tửu", "20400017 - Tàm Ti", "20400018 - Trần Tô", "20400019 - Phùng Y Châm", "20400020 - Tiêu Than", "20400021 - Lưu Huỳnh", "20400022 - Bì Thảo", "20400023 - Thanh Điền Thạch", "20400024 - Sinh Tất", "20400025 - Thục Đồng", "20400026 - Tích Khoáng Thạch", "20400027 - Tiêu Thạch", "20400028 - Từ Thạch", "20400029 - Đao Kiếm", "20400030 - Miêu Đao", "20400031 - Mặc", "20400032 - Rối", "20400033 - Thanh Từ", "20400034 - Thanh Đồng Khí", "20400035 - Dã Sơn Sâm", "20400036 - Trân Châu", "20400037 - Bạch Ngân", "20400038 - Biên Khánh", "20400039 - Biên Chung", "20400040 - Băng Tằm Ti", "20400041 - Đại Mạo Giáp", "20400042 - Độn Giáp Thiên Thư", "20400043 - Phỉ Thúy", "20400044 - Hổ Phách", "20400045 - Hoàng Kim", "20400046 - Lê Cụ Phệ Đà", "20400047 - Lầu Thuyền", "20400048 - Thiên Niên Hàn Ngọc", "20400049 - Thanh Nhượng Thư", "20400050 - San Hô", "20400051 - Thập Tự Giá", "20400052 - Thục Cẩm", "20400053 - Tứ Luân Xa", "20400054 - Tùng La", "20400055 - Tôn Tử Binh Pháp", "20400056 - Đàn Hương", "20400057 - Đồng Cổ", "20400058 - Tê Giác", "20400059 - Tiên Đậu", "20400060 - Tượng Nha", "20400061 - Tuyết Liên", "20400062 - Dạ Minh Châu", "20400063 - Tử Sa Hồ", "20400064 - Trừng Nễ Nghiễn", "20400065 - Phần Tửu", "20400066 - Hạch Đào", "20400067 - Hồng Tảo", "20400068 - Khoáng Thạch", "20400069 - Lương Thực", "20400070 - Lưu Ly", "20400071 - Lư Nhục", "20400072 - Diện Phấn", "20400073 - Sơ Thái", "20400074 - Thủy Quả", "20400075 - Gạo", "20400076 - Cổ Từ", "20400077 - Hỏa Thoái", "20400078 - Duẩn Can", "20400079 - Thái Hồ Trân Châu", "20400080 - Ngân Hạnh", "20400081 - Trà Long Tỉnh", "20400082 - Chỉ Tản", "20400083 - Ô Lạp Thảo", "20400084 - Đại Đậu", "20400085 - Phổ Nhĩ", "20400086 - Can Hoa", "20400087 - Hoàng Liên", "20400088 - Tất Khí", "20400089 - Trùng Thảo", "20400090 - Mã Não", "20400091 - Cốt Điêu", "20400092 - Trát Nhiễm", "20400093 - Tam Thất", "20400094 - Bạch Dược", "20400095 - Thảo Tịch", "20400096 - Dương Nhục", "20400097 - Nấm", "20400098 - Phong Mật", "20400099 - Hà Sáo Mật Qua", "20400100 - Phát Thái", "20400101 - Nhục Thung Dung", "20400102 - Dã Mã", "20400103 - Cảm Lãm", "20400104 - Ba La", "20400105 - Hương Bao", "20400106 - Đậu Thị", "20400107 - Đoan Nghiên", "20400108 - La Hán Quả", "20400109 - Mễ Tuyến", "20400110 - Nhĩ Ty", "20400111 - Thiên Ma", "20400112 - Bất Lão Thảo", "20400113 - Lộc Nhung", "20400114 - Hổ Cốt", "20400115 - Da Tử", "20400116 - Lệ Chi", "20400117 - Ngưu Giác Điêu", "20400118 - Khổ Đinh Trà", "20400119 - Thủy Tinh", "20400120 - Ngân Sức" };
        private RadioButton _rdioTNAutoChon, _rdioTNChiDinh;
        private Label _lblTNHomNay, _lblTNChieu;

        // Tab Nhiệm vụ (Ưu tiên 2 & 3 + Kỹ năng sống mở rộng)
        private CheckBox _cboxDatLich, _cboxNVAutoPK, _cboxSeqOn;
        private Button _btnSeqOrder;
        private TextBox _txtSeqOrder;
        private Form _seqOrderForm;
        private Action _seqOrderRefresh;
        private CheckBox _cboxKhoangDuoc, _cboxNhatTuyet, _cboxDungIm, _cboxTrongTrot, _cboxCheDuoc;
        private CheckBox _cboxKhaiKhoang, _cboxHaiDuoc, _cboxTTThuHoach;
        private ComboBox _cboKhoangDuocMaps, _cboTTMap, _cboTTPlant, _cboKDLocDuoc;
        private ComboBox _cboCDNghe, _cboCDItem, _cboCDLoMap;
        private NumericUpDown _numCDCount, _numCDLoX, _numCDLoY;
        private Button _btnCDLayLo;
        private readonly List<CraftRecipe> _cdRecipes = new List<CraftRecipe>();
        private readonly List<KeyValuePair<int, string>> _cdAbilities = new List<KeyValuePair<int, string>>();
        private string _cdLoadWarn;
        private bool _suppressCdUi = false;
        private const string KeyCDLoSig = "cd.loSig";
        private CheckBox _cboxKDNgua, _cboxTNBanGoiTin;
        // Q Bang hội theo 8 chữ (theo iAuto, 05/12)
        private CheckBox _cboxQBang, _cboxQBHuy600032;
        private CheckBox[] _cboxQBChu;
        private NumericUpDown _numQBCityScene;
        private Panel _pnlQBDetail;
        // QB-2 (05/12): thứ tự chạy các chữ như danh sách iAuto + 2 ô hủy của iAuto + tự mua
        private TextBox _txtQBOrder;
        private CheckBox _cboxQBHuyNguyenLieu, _cboxQBTuMua, _cboxQBTuHai, _cboxQBDichTram, _cboxQBDungPhu, _cboxQBXaPhu, _cboxQBLuonCuoi;
        // Ẩn / hiện game: phím tắt Ctrl+PageDown (như iAuto) + nháy đúp dòng nhân vật
        private bool _lvDblClickGuard;
        private const int HOTKEY_HIDE_ID = 0x4B4C;
        // MENU-01 (46k): Menu chuột phải trên danh sách nhân vật
        private ContextMenuStrip _lvMenu;
        private ToolStripMenuItem _miShowGame, _miHideGame, _miCenterGame, _miMaximizeGame, _miPackUpBag;
        private ToolStripMenuItem _miMountUp, _miMountDown;
        private ToolStripMenuItem _miPetOut, _miPetIn;
        private ToolStripMenuItem _miInviteTeam;
        private ToolStripMenuItem _miExitRelog;
        private ToolStripMenuItem _miSetGroupKey;
        private ToolStripMenuItem _miGhostTest;
        private NumericUpDown _numKDNguaDist;
        private string _launchArgs = "-fl";
        private RadioButton _rdioTTSom, _rdioTTMuon;
        private TextBox _txtTTNpc1Name, _txtTTNpc2Name;
        private NumericUpDown _numTTNpc1X, _numTTNpc1Y, _numTTNpc2X, _numTTNpc2Y;
        private Panel _pnlKnsDetail;
        private CheckBox _cboxAcTac, _cboxAcBa, _cboxLinhThu;
        private ComboBox _cboAcBaPhai, _cboAcTacMap;
        private CheckBox _cboxTrungAc, _cboxTanThu, _cboxBTD, _cboxMoBTD, _cboxBTDMoBanDo;
        private Button _btnBTDSapXep;
        private readonly HashSet<int> _btdSortPids = new HashSet<int>();
        private NumericUpDown _numBTDSoVong;
        private CheckBox _cboxLuyenKim, _cboxXayDung, _cboxTuBaoBon;
        private CheckBox _cboxBachHoaDuyen, _cboxTuDuongCon;
        private CheckBox _cboxTangKinhCac, _cboxKyCuoc, _cboxPHLM, _cboxKCSieuToc;
        private CheckBox _cboxQSM, _cboxCauPhuc, _cboxCauNguyen, _cboxTucCau;
        private NumericUpDown _numSMSoVong;
        private CheckBox _cboxSMTuMua, _cboxSMBatThu, _cboxSMHuy;
        private CheckBox _cboxDoatBaoRuong, _cboxPMP, _cboxLLTB;
        private CheckBox _cboxQ1, _cboxQ2, _cboxQ3, _cboxQ12Nhan, _cboxQ12Tra, _cboxYTO;
        private NumericUpDown _numQ12SoVong;

        // Tab Tiện ích
        private CheckBox _cboxAutoChat, _cboxThoatXacSau, _cboxNhanHoiSinh;
        private CheckBox _cboxBuyHpMp, _cboxBuyPetFood;
        private NumericUpDown _numBuyHpMin, _numBuyMpMin;
        private ComboBox _cboBuyPetFood;
        private RadioButton _rdioChetTreo, _rdioChetOut, _rdioChetLenBai;
        private NumericUpDown _numThoatXacSec;
        private TextBox _txtGameDir;

        private TextBox _txtChatMsg;
        private NumericUpDown _numChatSec;
        private ComboBox _cboEncoding;
        private NumericUpDown _numSpeed;
        // Tab Tiện ích theo GAutoFree (06/12)
        private CheckBox _cboxTuUpLevel, _cboxChayNhanh, _cboxAnKhongThuNho;
        private NumericUpDown _numUpLevel, _numShutdownH, _numShutdownM;
        private ComboBox _cboKenhChat, _cboTrainExpMode, _cboThanhQuayVe;
        private Label _lblNextChat, _lbChatTimes, _lblTimeOnline, _lblTrainSpeed, _lblTrainSpeed2, _lblTrainSpeed3, _lblTrainSpeed4;
        private object _anHienBox;   // ô "Ẩn/hiện cửa sổ game": kiểu object để không bị lưu vào .ini (trạng thái thật nằm ở acc.GameHidden)
        // SAFE-01 (46c): Tab Tiện ích > nhóm Báo động (thêm vào cuối nhóm cha) + khung danh sách báo động góc dưới form
        private CheckBox _cboxAlarmOn, _cboxAlarmDisconnect, _cboxAlarmDead, _cboxAlarmIdle, _cboxAlarmMute;
        private NumericUpDown _numAlarmIdleMin;
        private ComboBox _cboAlarmIdleAction;
        private Panel _pnlAlarms;

        private string _settingsPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KL3DAuto.ini");
        private readonly string _goFilePath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KL3DAuto.Go.txt");
        private readonly HashSet<string> _goBadLinesLogged = new HashSet<string>();
        private bool _compactMode = false;
        private int _tickCount = 0;
        private readonly Dictionary<Control, string> _controlKeys = new Dictionary<Control, string>();
        private readonly Dictionary<string, string> _moduleKeyLabels = new Dictionary<string, string>();

        private AccountContext ActiveAccount
        {
            get
            {
                if (_accounts.Count == 0) return null;
                foreach (var a in _accounts)
                    if (a.Pid == _selectedPid) return a;
                return _accounts[0];
            }
        }

        private AccountContext GetAccountByPid(int pid)
        {
            foreach (var a in _accounts)
                if (a.Pid == pid) return a;
            return null;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct RECT { public int Left, Top, Right, Bottom; }

        private const int GWL_EXSTYLE = -20;
        private const int WS_EX_TOOLWINDOW = 0x00000080;
        private const int WS_EX_APPWINDOW = 0x00040000;
        private const uint SWP_NOSIZE = 0x0001;
        private const uint SWP_NOZORDER = 0x0004;
        private const uint SWP_NOACTIVATE = 0x0010;
        private const uint SWP_FRAMECHANGED = 0x0020;

        [DllImport("user32.dll")]
        private static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

        [DllImport("user32.dll")]
        private static extern bool IsWindowVisible(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool IsIconic(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool SetForegroundWindow(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern IntPtr GetForegroundWindow();

        [DllImport("user32.dll")]
        private static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        private static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);

        [DllImport("user32.dll")]
        private static extern int GetWindowLong(IntPtr hWnd, int nIndex);

        [DllImport("user32.dll")]
        private static extern int SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong);

        [DllImport("kernel32.dll")]
        private static extern bool SetProcessWorkingSetSize(IntPtr hProcess, int minSize, int maxSize);

        private const string AppTitle = "LinhNXAuto";

        /// <summary>Logo LinhNXAuto (src\LinhNXAuto.ico, nhúng vào exe bằng /resource) - nhiều cỡ để thanh tiêu đề và taskbar đều nét.</summary>
        private static Icon LoadAppIcon()
        {
            try
            {
                using (var st = typeof(MainForm).Assembly.GetManifestResourceStream("LinhNXAuto.ico"))
                    if (st != null) return new Icon(st);
            }
            catch { }
            try { return Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
            return null;
        }

        private void ShowAbout()
        {
            using (var dlg = new Form { Text = "Về " + AppTitle, Size = new Size(360, 190), StartPosition = FormStartPosition.CenterParent, FormBorderStyle = FormBorderStyle.FixedDialog, MaximizeBox = false, MinimizeBox = false, Icon = Icon, ShowInTaskbar = false })
            {
                var pic = new PictureBox { Location = new Point(14, 14), Size = new Size(96, 96), SizeMode = PictureBoxSizeMode.Zoom };
                try { var ic = LoadAppIcon(); if (ic != null) pic.Image = new Icon(ic, 128, 128).ToBitmap(); } catch { }
                var lbl = new Label
                {
                    Location = new Point(122, 18), Size = new Size(220, 100),
                    Text = AppTitle + "\nAuto cho Kiếm Long 3D (KL3DClient.exe)\nChống crash SEH + Lua Stack Guard\n\nPhím tắt: Ctrl+PageDown (đổi được ở cột phím tắt) ẩn/hiện game"
                };
                var ok = new Button { Text = "OK", DialogResult = DialogResult.OK, Location = new Point(262, 120), Size = new Size(70, 24) };
                dlg.Controls.AddRange(new Control[] { pic, lbl, ok });
                dlg.AcceptButton = ok;
                dlg.ShowDialog(this);
            }
        }

        public MainForm()
        {
            _runShutdownCommand = RunRealShutdown;
            InitForm(true, null);
        }

        // Hàm dựng dùng cho kiểm thử tự động: không bật timer, không mở cửa sổ, dùng đường dẫn ini tạm.
        internal MainForm(string testSettingsPath)
        {
            InitForm(false, testSettingsPath);
        }

        private void InitForm(bool startTimers, string settingsPathOverride)
        {
            _enableTimers = startTimers;
            if (!string.IsNullOrEmpty(settingsPathOverride))
                _settingsPath = settingsPathOverride;

            Text = AppTitle;
            Icon = LoadAppIcon() ?? Icon;
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            Font = new Font("Tahoma", 8.25f);

            BuildMenu();
            BuildTopCharPanel();
            BuildQuickBar();
            BuildTabs();
            BuildLogPanel();
            BuildStatusBar();
            BuildControlKeyIndex();
            BuildLegacyKeyMaps();   // trước khi thêm ô mới vào form (giữ đúng thứ tự ô của .ini cũ)
            BuildEditingBar();
            BuildAlarmPanel();
            BuildHotkeyPanel();
            HookSettingEvents();
            CaptureDefaults();
            RelayoutForm();
            UpdateErrorLogPhien();
            LoadSettings();

            AppendLog("Khởi động " + AppTitle + " thành công.");
            if (!string.IsNullOrEmpty(_cdLoadWarn)) AppendLog(_cdLoadWarn);

            // Chu kỳ tối ưu 180ms (150-200ms) tránh quá tải/crash
            ApplyTimerInterval();
            if (startTimers)
            {
                _timer.Tick += Timer_Tick;
                _timer.Start();
                StartHotkeyTimer();
            }
        }

        private void BuildMenu()
        {
            var menu = new MenuStrip { ShowItemToolTips = true };

            var mSys = new ToolStripMenuItem("Hệ thống");
            mSys.DropDownItems.Add("Ẩn / Hiện Game", null, (s, e) => ToggleGameWindow());
            mSys.DropDownItems.Add("Đưa Game lên trước", null, (s, e) => { var acc = ActiveAccount; if (acc != null && acc.Mem.WindowHandle != IntPtr.Zero) SetForegroundWindow(acc.Mem.WindowHandle); });
            var mSplit = new ToolStripMenuItem("Chia màn hình (Split View)");
            mSplit.DropDownItems.Add("Lưới 2 x 2", null, (s, e) => SplitGameWindows(2, 2));
            mSplit.DropDownItems.Add("Lưới 3 x 2", null, (s, e) => SplitGameWindows(3, 2));
            mSplit.DropDownItems.Add("Lưới 4 x 2", null, (s, e) => SplitGameWindows(4, 2));
            mSplit.DropDownItems.Add("Xếp đều tự động", null, (s, e) => SplitGameWindows(0, 0));
            mSys.DropDownItems.Add(mSplit);
            mSys.DropDownItems.Add(new ToolStripSeparator());
            mSys.DropDownItems.Add("Thoát", null, (s, e) => Close());

            // 06/12 (Sandy: "Tiện ích cần giống GAutoFree"): cùng tên, thứ tự, phím tắt như menu Tiện ích của GAutoFree 2.4.3.8.
            var mUtil = new ToolStripMenuItem("Tiện ích");
            mUtil.DropDownItems.Add(new ToolStripMenuItem("Mở thêm &game", null, (s, e) => LaunchGame(), Keys.Control | Keys.O));
            mUtil.DropDownItems.Add(new ToolStripMenuItem("Mở thêm nhiều game...", null, (s, e) => LaunchManyGames(), Keys.Control | Keys.Shift | Keys.O));
            mUtil.DropDownItems.Add("Chọn lại đường dẫn KL3DClient.exe", null, (s, e) => SelectGameFolder());
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            mUtil.DropDownItems.Add("Ẩn auto", null, (s, e) => { WindowState = FormWindowState.Minimized; });
            _mHideNames = new ToolStripMenuItem("Ẩn danh hiệu, tên pet", null, (s, e) => AppendLog("Ẩn danh hiệu, tên pet: chưa hỗ trợ trên Kiếm Long."))
            {
                CheckOnClick = false,
                ForeColor = PendingTextColor,
                ToolTipText = "Chưa làm được cho Kiếm Long: chưa tìm thấy hàm game để ẩn danh hiệu / tên pet gọi được qua Core.dll.\n" +
                              "Trong game có phím F11/F12 bật/tắt tên người chơi."
            };
            mUtil.DropDownItems.Add(_mHideNames);
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            _mTrainSpeed = new ToolStripMenuItem("Dự đoán tốc độ train") { CheckOnClick = true, Checked = true,
                ToolTipText = "Hiện EXP/giờ và thời gian lên cấp ước tính của nhân vật đang chọn ở thanh trạng thái (đọc Player:GetData EXP/NEEDEXP của game)." };
            mUtil.DropDownItems.Add(_mTrainSpeed);
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            mUtil.DropDownItems.Add("Cất đồ vào Thương khố (đang mở)...", null, (s, e) => ShowBankStoreDialog());
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            _mShutdownWhenNoGame = new ToolStripMenuItem("Tắt máy khi thoát hết game") { CheckOnClick = true,
                ToolTipText = "Khi thoát hết game (chờ L-Login xong) và trống liên tục 20 giây: đếm ngược 60 giây (bấm Huỷ để thôi) rồi tắt máy, ép đóng phần mềm khác (file chưa lưu sẽ mất). Tự bỏ tích sau khi dùng." };
            _mShutdownWhenNoGame.CheckedChanged += (s, e) =>
            {
                if (!_mShutdownWhenNoGame.Checked)
                {
                    _shutdownGuard.ResetEmpty();
                    return;
                }
                if (!_shutdownGuard.HadGame)
                    AppendLog("Chưa có game nào: sẽ tắt máy sau khi có game mở rồi thoát hết.");
                else if (_lastGameAlive)
                    AppendLog("Sẽ tắt máy sau khi thoát hết game.");
                else
                    AppendLog("Hiện không còn game: sẽ bắt đầu đếm sau khoảng 20 giây.");
            };
            mUtil.DropDownItems.Add(_mShutdownWhenNoGame);
            mUtil.DropDownItems.Add(new ToolStripMenuItem("Thu gọn/mở rộng auto", null, (s, e) => ToggleCompactMode(), Keys.Control | Keys.M));
            mUtil.DropDownItems.Add(new ToolStripMenuItem("Thu khung tài khoản", null, (s, e) => { _accFrameCollapsed = !_accFrameCollapsed; RelayoutForm(); }, Keys.Control | Keys.Shift | Keys.G));

            var mCfg = new ToolStripMenuItem("Thiết lập");
            _mUseF1Skill = new ToolStripMenuItem("Sử dụng skill F1") { Checked = true, CheckOnClick = true };
            _mLightMode = new ToolStripMenuItem("Làm nhẹ auto (tăng delay)") { CheckOnClick = true };
            // Sửa lỗi: "Làm nhẹ" và "Tốc độ" trước đây ghi đè lẫn nhau. Giờ: chu kỳ theo Tốc độ, Làm nhẹ x2.
            _mLightMode.CheckedChanged += (s, e) => ApplyTimerInterval();
            _mAutoConfirmScene = new ToolStripMenuItem("Tự bấm đồng ý chuyển cảnh") { Checked = true, CheckOnClick = true };
            _mKMNH = new ToolStripMenuItem("Kinh Mạch Nghịch Hành (Tinh Túc)")
            {
                CheckOnClick = true,
                ToolTipText = "Tinh Túc đang ở Thủy Độn: tự dùng Kinh Mạch Nghịch Hành (447) đổi máu lấy khí khi khí < 70% và máu > 70%. Nhân vật không phải Tinh Túc hoặc không ở Thủy Độn: không có tác dụng."
            };
            _mKMNH.CheckedChanged += (s, e) => CheckBuffSessionWarnings(ActiveAccount);
            _mAutoPackUpBag = new ToolStripMenuItem("Tự sắp xếp tay nải (5 phút/lần)")
            {
                CheckOnClick = true,
                ToolTipText = "Tự động gọi PackUpPacket sắp xếp gọn tay nải mỗi 5 phút khi nhân vật đang online."
            };
            _mExitWhenQuestDone = new ToolStripMenuItem("Tự thoát game khi xong ngày (SM / Thương Nhân)")
            {
                CheckOnClick = true,
                ToolTipText = "Khi nhân vật hoàn thành đủ lượt ngày (Sư Môn hết lượt/đủ vòng hoặc Thương Nhân xong lượt) và không còn module nào bật, tự động thoát mềm cửa sổ game."
            };
            _mResetAtMidnight = new ToolStripMenuItem("Tự chạy lại sau 00:05 (Reset ngày)")
            {
                CheckOnClick = true,
                ToolTipText = "Qua 00:05 ngày mới, tự động bật lại Q Sư Môn / Thương Nhân cho các nhân vật đã dừng do hết lượt ngày hôm trước."
            };
            _mExitWhenQuestDone.CheckedChanged += (s, e) =>
            {
                if (_suppressUiSync) return;
                if (_mExitWhenQuestDone.Checked && _mResetAtMidnight != null && _mResetAtMidnight.Checked)
                {
                    _mResetAtMidnight.Checked = false;
                    AppendLog("Đã tắt 'Tự chạy lại sau 00:05' vì loại trừ với 'Tự thoát game khi xong ngày' (game đã thoát thì không thể bật lại).");
                }
            };
            _mResetAtMidnight.CheckedChanged += (s, e) =>
            {
                if (_suppressUiSync) return;
                if (_mResetAtMidnight.Checked && _mExitWhenQuestDone != null && _mExitWhenQuestDone.Checked)
                {
                    _mExitWhenQuestDone.Checked = false;
                    AppendLog("Đã tắt 'Tự thoát game khi xong ngày' vì loại trừ với 'Tự chạy lại sau 00:05' (game cần mở để 00:05 chạy lại).");
                }
            };
            _mAutoHealRepair = new ToolStripMenuItem("Tự trị liệu & sửa đồ tại thành")
            {
                CheckOnClick = true,
                ToolTipText = "Khi nhân vật đứng rảnh ở 3 thành chính (Lạc Dương, Tô Châu, Đại Lý) mà HP/MP < 65%: tự gặp NPC trị liệu; khi mở shop có đồ hư tự gọi RepairAll."
            };
            _mAutoSwitchPet = new ToolStripMenuItem("Tự đổi Pet luyện cấp khi đạt mốc Lv 30")
            {
                CheckOnClick = true,
                ToolTipText = "Khi Pet đang xuất đạt cấp >= 30: tự thu về và xuất Pet khác có cấp < 30 trong danh sách Trân Thú."
            };
            mCfg.DropDownItems.Add(_mUseF1Skill);
            mCfg.DropDownItems.Add(_mLightMode);
            mCfg.DropDownItems.Add(_mAutoConfirmScene);
            mCfg.DropDownItems.Add(_mKMNH);
            mCfg.DropDownItems.Add(_mAutoPackUpBag);
            mCfg.DropDownItems.Add(_mExitWhenQuestDone);
            mCfg.DropDownItems.Add(_mResetAtMidnight);
            mCfg.DropDownItems.Add(_mAutoHealRepair);
            mCfg.DropDownItems.Add(_mAutoSwitchPet);
            mCfg.DropDownItems.Add(new ToolStripSeparator());
            mCfg.DropDownItems.Add("Đồng bộ Lua && Cấu hình vào Game", null, (s, e) => DeployLuaConfig(true));
            mCfg.DropDownItems.Add("Test game", null, (s, e) => TestGameConnection());

            var mGLogin = new ToolStripMenuItem("L-Login");
            // 06/12 (Sandy): profile đăng nhập (bin\KL3DAuto.accounts, mật khẩu DPAPI) + mở Update client (Launcher.exe).
            InitGLogin();
            mGLogin.DropDownItems.Add("Quản lý profile...", null, (s, e) => ShowGLoginForm());
            mGLogin.DropDownItems.Add("Mở Update client (Launcher.exe)", null, (s, e) =>
                GameFolder.OpenUpdateClient(this, GLoginGameDir(), AppendLog));

            var mHelp = new ToolStripMenuItem("Help");
            mHelp.DropDownItems.Add("Hướng dẫn sử dụng", null, (s, e) =>
                MessageBox.Show("1. Mở game Kiếm Long 3D.\n2. Mở Auto (chạy quyền Admin).\n3. Tích ô vuông trước tên nhân vật để Tạm dừng/Tiếp tục Auto.", "Hướng dẫn"));
            mHelp.DropDownItems.Add("Về chương trình", null, (s, e) =>
                ShowAbout());
            mHelp.DropDownItems.Add(new ToolStripSeparator());
            _mShowLog = new ToolStripMenuItem("Hiện/Ẩn log")
            {
                Checked = true,
                CheckOnClick = true,
                ShortcutKeys = Keys.Control | Keys.Shift | Keys.L
            };
            _mShowLog.CheckedChanged += (s, e) => RelayoutForm();
            mHelp.DropDownItems.Add(_mShowLog);
            mHelp.DropDownItems.Add("Xóa bảng hash", null, (s, e) => { foreach (var a in _accounts) a.LastPetSignature = ""; AppendLog("Đã xóa bảng cache trạng thái."); });
            mHelp.DropDownItems.Add("Xóa danh sách process", null, (s, e) => { ClearAllAccounts(); AppendLog("Đã làm mới kết nối tiến trình game."); });
            mHelp.DropDownItems.Add("Đóng gói log gửi lỗi...", null, (s, e) => ShowLogPackDialog());

            var mGo = new ToolStripMenuItem("Go");
            mGo.DropDownItems.Add("...");
            mGo.DropDownOpening += (s, e) => PopulateGoMenu(mGo);

            menu.Items.AddRange(new ToolStripItem[] { mSys, mUtil, mCfg, mGLogin, mHelp, mGo });
            MainMenuStrip = menu;
            Controls.Add(menu);
        }

        private void BuildTopCharPanel()
        {
            _lvChars = new ListView
            {
                Location = new Point(4, 26),
                Size = new Size(434, 126),
                View = View.Details,
                FullRowSelect = true,
                MultiSelect = true,
                HideSelection = false,
                GridLines = true,
                CheckBoxes = true
            };
            _lvChars.Columns.Add("Tên nhân vật (0)", 128);
            _lvChars.Columns.Add("HP", 42);
            _lvChars.Columns.Add("MP", 42);
            _lvChars.Columns.Add("Pet", 42);
            _lvChars.Columns.Add("Chế độ", 54);
            _lvChars.Columns.Add("T.Thái", 62);
            _lvChars.Columns.Add("Ẩn", 32);
            _lvChars.ItemChecked += (s, e) =>
            {
                if (_suppressPauseLog) return;
                if (e.Item.Tag is int)
                {
                    var acc = GetAccountByPid((int)e.Item.Tag);
                    if (acc != null)
                    {
                        acc.IsAutoEnabled = e.Item.Checked;
                        ResetTempMemory(acc, e.Item.Checked ? "bat" : "dung");
                    }
                }
                AppendLog(e.Item.Checked
                    ? "Đã BẬT auto cho nhân vật " + e.Item.Text
                    : "Đã TẠM DỪNG auto cho nhân vật " + e.Item.Text);
                // Tích ô vuông ở dòng nào thì chọn luôn dòng đó để chỉnh (nếu dòng đó chưa nằm trong vùng chọn).
                if (!e.Item.Selected)
                {
                    foreach (ListViewItem it in _lvChars.Items) if (it != e.Item && it.Selected) it.Selected = false;
                    e.Item.Selected = true;
                }
                e.Item.Focused = true;
            };
            _lvChars.SelectedIndexChanged += (s, e) =>
            {
                if (_suppressPauseLog || _selSettlePending) return;
                _selSettlePending = true;
                BeginInvoke(new Action(SettleSelection));
            };
            // Nháy đúp dòng = ẩn / hiện game của nhân vật đó (không đảo ô tích như mặc định của ListView).
            // MENU-01 (46k): Chuột phải mở menu nhanh trên dòng nhân vật (chỗ trống không mở).
            BuildCharContextMenu();
            _lvChars.MouseDown += (s, e) =>
            {
                _lvDblClickGuard = e.Clicks > 1;
                if (e.Button == MouseButtons.Right)
                {
                    var hit = _lvChars.HitTest(e.Location);
                    if (hit.Item != null && !hit.Item.Selected)
                    {
                        foreach (ListViewItem it in _lvChars.Items)
                            if (it != hit.Item && it.Selected) it.Selected = false;
                        hit.Item.Selected = true;
                        hit.Item.Focused = true;
                    }
                }
            };
            _lvChars.ItemCheck += (s, e) => { if (_lvDblClickGuard) e.NewValue = e.CurrentValue; };
            _lvChars.MouseUp += (s, e) =>
            {
                _lvDblClickGuard = false;
                if (e.Button == MouseButtons.Right)
                {
                    var hit = _lvChars.HitTest(e.Location);
                    if (hit.Item != null && hit.Item.Tag is int)
                    {
                        if (!hit.Item.Selected)
                        {
                            foreach (ListViewItem it in _lvChars.Items)
                                if (it != hit.Item && it.Selected) it.Selected = false;
                            hit.Item.Selected = true;
                            hit.Item.Focused = true;
                        }
                        if (_lvMenu != null) _lvMenu.Show(_lvChars, e.Location);
                    }
                }
            };
            _lvChars.MouseDoubleClick += (s, e) =>
            {
                var hit = _lvChars.HitTest(e.Location);
                if (hit.Item != null && hit.Item.Tag is int) ToggleGameWindow(GetAccountByPid((int)hit.Item.Tag), null);
                _lvDblClickGuard = false;
            };
            _toolTip.SetToolTip(_lvChars, "Chọn dòng để chỉnh cấu hình riêng cho nhân vật (Ctrl+bấm để chọn nhiều dòng, áp chung). Tích/bỏ tích ô vuông để BẬT/TẠM DỪNG auto.\nNháy đúp dòng = ẩn / hiện game của nhân vật đó. Ctrl+PageDown (đổi được ở cột phím tắt) = ẩn / hiện game các dòng đang chọn.\nChuột phải = menu nhanh (ẩn/hiện, ngựa, pet, mời đội, thoát + đăng nhập lại).");
            Controls.Add(_lvChars);

            _btnQuickToggle = new Button { Text = "+", Location = new Point(4, 154), Size = new Size(20, 20), FlatStyle = FlatStyle.Flat };
            _btnQuickToggle.Click += (s, e) =>
            {
                _quickBarExpanded = !_quickBarExpanded;
                _btnQuickToggle.Text = _quickBarExpanded ? "-" : "+";
                RelayoutForm();
            };
            _toolTip.SetToolTip(_btnQuickToggle, "Mở rộng / ẩn bảng điều khiển nhanh (1:1, Gom, Mời đội, Bật/Tắt nhanh Nhặt/Pet/Theo/Skills).");

            _btnCollapseToggle = new Button { Text = "-", Location = new Point(418, 154), Size = new Size(20, 20), FlatStyle = FlatStyle.Flat };
            _btnCollapseToggle.Click += (s, e) => ToggleCompactMode();
            _toolTip.SetToolTip(_btnCollapseToggle, "Thu gọn / mở rộng toàn bộ các tab cài đặt bên dưới.");

            Controls.Add(_btnQuickToggle);
            Controls.Add(_btnCollapseToggle);
        }

        private void BuildQuickBar()
        {
            _pnlQuickBar = new Panel
            {
                Location = new Point(4, 178),
                Size = new Size(434, 92),
                BackColor = Color.FromArgb(255, 250, 210),
                BorderStyle = BorderStyle.FixedSingle,
                Visible = false
            };

            Color orangeBtn = Color.FromArgb(245, 210, 150);
            Color pinkBtn = Color.FromArgb(238, 145, 240);

            var b11 = new Button { Text = "Đánh tự do", Location = new Point(4, 6), Size = new Size(102, 24), BackColor = orangeBtn, FlatStyle = FlatStyle.Flat };
            b11.Click += (s, e) => { _rdio11.Checked = true; LogT("Chế độ đánh: Tự do"); };
            _toolTip.SetToolTip(b11, "Tự động đánh mọi quái trong khu vực.");

            var bTen = new Button { Text = "Đánh ->Tên", Location = new Point(4, 34), Size = new Size(102, 24), BackColor = orangeBtn, FlatStyle = FlatStyle.Flat };
            bTen.Click += (s, e) => { _rdioTen.Checked = true; LogT("Chế độ đánh: Theo Tên chỉ định"); };
            _toolTip.SetToolTip(bTen, "Chỉ đánh quái có tên khớp ô ->Tên trong phạm vi Tâm đánh.");

            var bMoiDoi = new Button { Text = "Mời đội", Location = new Point(116, 6), Size = new Size(68, 24), BackColor = pinkBtn, FlatStyle = FlatStyle.Flat };
            bMoiDoi.Click += (s, e) =>
            {
                // 46l: Mời mục tiêu đang chọn (người chơi) vào đội qua Target:SendTeamRequest() trong KL3DUI.InviteToTeam('')
                var acc = ActiveAccount;
                if (!IsAccountReadyForLua(acc))
                {
                    LogT("Mời đội: chưa chọn nhân vật / chưa nạp Core");
                    return;
                }
                string kq;
                try
                {
                    kq = acc.Mem.QueryLua("if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam('') else __KL3D_OUT='LOI|chua nap KL3DUI' end");
                    if (string.IsNullOrEmpty(kq)) kq = "LOI|khong co ket qua";
                }
                catch (Exception ex)
                {
                    kq = "LOI|" + ex.Message;
                }
                LogT("Mời đội (mục tiêu đang chọn) => " + kq);
            };
            _toolTip.SetToolTip(bMoiDoi, "Mời mục tiêu đang chọn (người chơi) vào tổ đội. Mời nhân vật khác trong Auto: chuột phải dòng nhân vật > Mời vào đội của.");

            var bTrieuTap = new Button { Text = "Triệu tập", Location = new Point(116, 34), Size = new Size(68, 24), BackColor = pinkBtn, FlatStyle = FlatStyle.Flat };
            bTrieuTap.Click += (s, e) => SummonGroupToLeader();
            _toolTip.SetToolTip(bTrieuTap, "Gọi tất cả nhân vật cùng Nhóm số (hoặc đang bật Tự theo) di chuyển về đúng bản đồ và tọa độ hiện tại của nhân vật đang chọn.");

            _chkTuTheo = new CheckBox { Text = "Tự theo", Location = new Point(116, 64), AutoSize = true, Checked = _cboxTheoSau != null && _cboxTheoSau.Checked };
            _chkTuTheo.CheckedChanged += (s, e) => { if (_cboxTheoSau != null) _cboxTheoSau.Checked = _chkTuTheo.Checked; };
            _toolTip.SetToolTip(_chkTuTheo, "Bật/tắt nhanh chế độ tự động theo sau Đội trưởng hoặc người chỉ định.");

            AddQuickToggleRow(_pnlQuickBar, 192, 5, "Nhặt", "Bật nhanh Tự nhặt vật phẩm", "Tắt nhanh Tự nhặt vật phẩm",
                () => { if (_cboxTuNhatVatPham != null) _cboxTuNhatVatPham.Checked = true; LogT("Bật nhanh: Tự nhặt vật phẩm"); },
                () => { if (_cboxTuNhatVatPham != null) _cboxTuNhatVatPham.Checked = false; LogT("Tắt nhanh: Tự nhặt vật phẩm"); });

            AddQuickToggleRow(_pnlQuickBar, 192, 26, "Pet", "Xuất Pet đang chọn", "Thu Pet (Không xuất)",
                () => { if (_cboXuatPet != null && _cboXuatPet.Items.Count > 1 && _cboXuatPet.SelectedIndex == 0) _cboXuatPet.SelectedIndex = 1; LogT("Bật nhanh: Tự xuất Pet"); },
                () => { if (_cboXuatPet != null) _cboXuatPet.SelectedIndex = 0; LogT("Tắt nhanh: Không xuất Pet"); });

            AddQuickToggleRow(_pnlQuickBar, 192, 47, "Theo", "Bật theo sau", "Tắt theo sau",
                () => { if (_cboxTheoSau != null) _cboxTheoSau.Checked = true; _chkTuTheo.Checked = true; LogT("Bật nhanh: Theo sau"); },
                () => { if (_cboxTheoSau != null) _cboxTheoSau.Checked = false; _chkTuTheo.Checked = false; LogT("Tắt nhanh: Theo sau"); });

            AddQuickToggleRow(_pnlQuickBar, 192, 68, "Skills", "Bật dùng skill đánh quái", "Tắt dùng skill đánh quái",
                () => { if (_cboxSkillOnOff != null) _cboxSkillOnOff.Checked = true; LogT("Bật nhanh: Dùng Skill"); },
                () => { if (_cboxSkillOnOff != null) _cboxSkillOnOff.Checked = false; LogT("Tắt nhanh: Dùng Skill"); });

            var lblSpeed = new Label { Text = "Tốc độ", Location = new Point(316, 8), AutoSize = true };
            var numSpeed = new NumericUpDown { Location = new Point(364, 5), Width = 38, Minimum = 1, Maximum = 10, Value = 8, BackColor = Color.FromArgb(215, 232, 248) };
            _numSpeed = numSpeed;
            numSpeed.ValueChanged += (s, e) => { ApplyTimerInterval(); LogT("Đặt tốc độ quét: " + numSpeed.Value + " (" + _timer.Interval + "ms)"); };
            _toolTip.SetToolTip(numSpeed, "Điều chỉnh tốc độ phản hồi của Auto (1 = chậm/nhẹ máy, 10 = nhanh nhất). Mặc định 8 = 180ms.");

            var lblGroup = new Label { Text = "Nhóm số", Location = new Point(310, 35), AutoSize = true };
            var numGroup = new NumericUpDown { Location = new Point(364, 32), Width = 38, Minimum = 1, Maximum = 20, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            _numGroup = numGroup;
            _toolTip.SetToolTip(numGroup, "Đặt số hiệu nhóm để đồng bộ thao tác (Triệu tập, Mời đội theo nhóm, Đánh theo Key) giữa các nhân vật cùng nhóm.");

            var bMuaGio = new Button { Text = "Mua giờ", Location = new Point(332, 60), Size = new Size(70, 24), BackColor = Color.FromArgb(255, 75, 10), ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            bMuaGio.Click += (s, e) => MessageBox.Show("Phiên bản " + AppTitle + " miễn phí hoàn toàn.", "Thông tin");
            _toolTip.SetToolTip(bMuaGio, "Thông tin bản quyền (Miễn phí cho Kiếm Long 3D).");

            _pnlQuickBar.Controls.AddRange(new Control[] { b11, bTen, bMoiDoi, bTrieuTap, _chkTuTheo, lblSpeed, numSpeed, lblGroup, numGroup, bMuaGio });
            Controls.Add(_pnlQuickBar);
        }

        private void AddQuickToggleRow(Panel parent, int x, int y, string label, string tipOn, string tipOff, Action onEnable, Action onDisable)
        {
            var lbl = new Label { Text = label, Location = new Point(x, y + 2), Size = new Size(42, 16), TextAlign = ContentAlignment.MiddleRight };
            var btnOn = new Button { Text = "✔", Location = new Point(x + 48, y), Size = new Size(20, 18), BackColor = Color.FromArgb(76, 175, 80), ForeColor = Color.White, FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7f, FontStyle.Bold) };
            var btnOff = new Button { Text = "✖", Location = new Point(x + 76, y), Size = new Size(20, 18), BackColor = Color.FromArgb(211, 47, 47), ForeColor = Color.White, FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7f, FontStyle.Bold) };
            btnOn.Click += (s, e) => onEnable();
            btnOff.Click += (s, e) => onDisable();
            _toolTip.SetToolTip(btnOn, tipOn);
            _toolTip.SetToolTip(btnOff, tipOff);
            parent.Controls.AddRange(new Control[] { lbl, btnOn, btnOff });
        }

        private void BuildTabs()
        {
            _tabMain = new TabControl
            {
                Location = new Point(4, 177),
                Size = new Size(434, 368)
            };

            _tabMain.TabPages.Add(BuildTabTongHop());
            _tabMain.TabPages.Add(BuildTabKyNang());
            _tabMain.TabPages.Add(BuildTabVatPham());
            _tabMain.TabPages.Add(BuildTabThuongNhan());
            _tabMain.TabPages.Add(BuildTabNhiemVu());
            _tabMain.TabPages.Add(BuildTabTienIch());
            _tabMain.TabPages.Add(BuildTabThoiTrang());

            Controls.Add(_tabMain);
        }

        private TabPage BuildTabTongHop()
        {
            var tab = new TabPage("Tổng hợp");
            Color blueBg = Color.FromArgb(215, 232, 248);

            _cboxDanhQuai = new CheckBox { Text = "Đánh quái", Location = new Point(8, 8), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _cboxBanKinh = new CheckBox { Text = "Bán kính", Location = new Point(108, 8), AutoSize = true };
            _numBanKinh = new NumericUpDown { Location = new Point(178, 6), Width = 48, Maximum = 300, Value = 25, BackColor = blueBg };
            _toolTip.SetToolTip(_numBanKinh, "Giữ nhân vật đánh trong bán kính này quanh tọa độ bãi (X, Y).");
            var lblTam = new Label { Text = "Tâm đánh", Location = new Point(242, 9), AutoSize = true };
            _numTamDanh = new NumericUpDown { Location = new Point(304, 6), Width = 48, Minimum = 5, Maximum = 100, Value = 20, BackColor = blueBg };
            _toolTip.SetToolTip(_numTamDanh, "Phạm vi tìm quái quanh nhân vật khi bật chế độ ->Tên.");
            tab.Controls.AddRange(new Control[] { _cboxDanhQuai, _cboxBanKinh, _numBanKinh, lblTam, _numTamDanh });

            var pnlMode = new Panel { Location = new Point(4, 30), Size = new Size(294, 26) };
            _rdio11 = new RadioButton { Text = "1:1", Checked = true, Location = new Point(2, 3), AutoSize = true };
            _toolTip.SetToolTip(_rdio11, "Tự động đánh từng quái trong khu vực (1:1).");
            _rdioGom = new RadioButton { Text = "Gom", Location = new Point(42, 3), AutoSize = true };
            _toolTip.SetToolTip(_rdioGom, "Đánh luân phiên tối đa N quái xung quanh để gom quái AOE.");
            _numGom = new NumericUpDown { Location = new Point(86, 2), Width = 34, Minimum = 1, Maximum = 10, Value = 3, BackColor = blueBg };
            _toolTip.SetToolTip(_numGom, "Số quái gom luân phiên (1-10).");
            _rdioKey = new RadioButton { Text = "Key", Location = new Point(122, 3), AutoSize = true };
            _toolTip.SetToolTip(_rdioKey, "Đánh đúng mục tiêu của đội trưởng tổ đội. Đội trưởng chưa đánh thì đứng chờ, không đánh người chơi.");
            _rdioTen = new RadioButton { Text = "Tên", Location = new Point(164, 3), AutoSize = true };
            _toolTip.SetToolTip(_rdioTen, "Chỉ nhắm đánh quái có tên khớp ô bên cạnh trong phạm vi Tâm đánh.");
            _txtTargetName = new TextBox { Location = new Point(206, 2), Width = 46, BackColor = blueBg };
            _cboxOnlyPet = new CheckBox { Text = "Pet", Location = new Point(254, 4), AutoSize = true };
            _toolTip.SetToolTip(_cboxOnlyPet, "Only pet: chỉ để Pet đánh / AOE, nhân vật không tung skill đánh quái.");
            // Thêm control mới ở cuối danh sách để giữ nguyên chỉ số legacy .ini cho 4 control cũ
            pnlMode.Controls.AddRange(new Control[] { _rdio11, _rdioTen, _txtTargetName, _cboxOnlyPet, _rdioGom, _numGom, _rdioKey });
            tab.Controls.Add(pnlMode);

            var lblMap = new Label { Text = "Map", Location = new Point(8, 63), AutoSize = true };
            _cboMap = new ComboBox { Location = new Point(36, 59), Width = 114, DropDownStyle = ComboBoxStyle.DropDown, BackColor = blueBg };
            _cboMap.Items.AddRange(new object[]
            {
                "0 - Lạc Dương", "1 - Tô Châu", "2 - Đại Lý", "3 - Tung Sơn", "4 - Thái Hồ", "5 - Kính Hồ",
                "6 - Vô Lượng Sơn", "7 - Kiếm Các", "8 - Đôn Hoàng", "18 - Nhạn Nam", "19 - Nhạn Bắc",
                "20 - Thảo Nguyên", "21 - Liêu Tây", "22 - Trường Bạch Sơn", "23 - Hoàng Long Phủ",
                "24 - Nhĩ Hải", "25 - Thương Sơn", "26 - Thạch Lâm", "27 - Ngọc Khê", "28 - Nam Chiêu",
                "29 - Miêu Cương", "30 - Tây Hồ", "31 - Long Tuyền", "32 - Võ Di", "33 - Mai Lĩnh",
                "34 - Nam Hải", "35 - Quỳnh Châu", "121 - Dạ Tây Hồ", "158 - Thánh Thú Sơn",
                "164 - Yến Vương Cổ Mộ T6", "166 - Yến Vương Cổ Mộ T8", "170 - Ma Nhai Động", "179 - Tuyết Lang Hồ"
            });
            _numTrainX = new NumericUpDown { Location = new Point(154, 59), Width = 42, Maximum = 1024, Value = 255, BackColor = blueBg };
            _numTrainY = new NumericUpDown { Location = new Point(198, 59), Width = 42, Maximum = 1024, Value = 255, BackColor = blueBg };
            var btnLayToaDo = new Button { Text = "Lấy tọa độ", Location = new Point(244, 58), Size = new Size(66, 22), BackColor = Color.FromArgb(255, 224, 178), FlatStyle = FlatStyle.Flat };
            btnLayToaDo.Click += (s, e) => FetchCurrentMapAndCoords();
            var btnLenBai = new Button { Text = "Lên bãi", Location = new Point(312, 58), Size = new Size(52, 22), BackColor = Color.FromArgb(200, 230, 201), FlatStyle = FlatStyle.Flat };
            btnLenBai.Click += (s, e) => MoveToTrainSpot();
            var btnHoiPhuc = new Button { Text = "Hồi phục", Location = new Point(366, 58), Size = new Size(54, 22), BackColor = Color.FromArgb(200, 230, 201), FlatStyle = FlatStyle.Flat };
            btnHoiPhuc.Click += (s, e) => TriggerManualHeal();
            tab.Controls.AddRange(new Control[] { lblMap, _cboMap, _numTrainX, _numTrainY, btnLayToaDo, btnLenBai, btnHoiPhuc });

            var pnlFollow = new Panel { Location = new Point(4, 88), Size = new Size(416, 26) };
            _cboxTheoSau = new CheckBox { Text = "Theo sau", Location = new Point(4, 4), AutoSize = true };
            _rdioTheoDoiTruong = new RadioButton { Text = "Đội trưởng", Checked = true, Location = new Point(82, 4), AutoSize = true };
            _rdioTheoTen = new RadioButton { Text = "Tên", Location = new Point(168, 4), AutoSize = true };
            _txtFollowName = new TextBox { Location = new Point(212, 2), Width = 198, BackColor = blueBg };
            pnlFollow.Controls.AddRange(new Control[] { _cboxTheoSau, _rdioTheoDoiTruong, _rdioTheoTen, _txtFollowName });
            tab.Controls.Add(pnlFollow);

            var grpPet = new GroupBox { Text = "Phục Hồi và Chăm sóc Pet", Location = new Point(4, 114), Size = new Size(416, 94) };
            var lblHP = new Label { Text = "HP", Location = new Point(8, 18), AutoSize = true };
            _numHP = new NumericUpDown { Location = new Point(32, 15), Width = 44, Maximum = 99, Value = 0, BackColor = blueBg };
            _toolTip.SetToolTip(_numHP, "Mốc %HP tự ăn máu (0 = tắt).");
            _cboxCongSinh = new CheckBox { Text = "C.Sinh", Location = new Point(86, 17), AutoSize = true };
            _toolTip.SetToolTip(_cboxCongSinh, "Tự động dùng kỹ năng Cộng Sinh của Pet CS để hồi máu.");
            _cboPetCS = new ComboBox { Location = new Point(146, 14), Width = 94, DropDownStyle = ComboBoxStyle.DropDownList, BackColor = blueBg };
            _cboPetCS.Items.AddRange(new object[] { "Không có" }); _cboPetCS.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboPetCS, "Chọn Pet dùng kỹ năng Cộng Sinh.");
            var lblXuat = new Label { Text = "Xuất Pet", Location = new Point(248, 18), AutoSize = true };
            _cboXuatPet = new ComboBox { Location = new Point(306, 14), Width = 102, DropDownStyle = ComboBoxStyle.DropDownList, BackColor = blueBg };
            _cboXuatPet.Items.AddRange(new object[] { "Không xuất" }); _cboXuatPet.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboXuatPet, "Chọn Pet tự động xuất chiến (mặc định: Không xuất).");

            var lblMP = new Label { Text = "MP", Location = new Point(8, 42), AutoSize = true };
            _numMP = new NumericUpDown { Location = new Point(32, 39), Width = 44, Maximum = 99, Value = 0, BackColor = blueBg };
            _toolTip.SetToolTip(_numMP, "Mốc %MP tự ăn mana (0 = tắt).");
            _cboxHuyetTe = new CheckBox { Text = "H. Tế", Location = new Point(86, 41), AutoSize = true };
            _toolTip.SetToolTip(_cboxHuyetTe, "Tự động dùng kỹ năng Huyết Tế của Pet HT để hồi mana.");
            _cboPetHT = new ComboBox { Location = new Point(146, 38), Width = 94, DropDownStyle = ComboBoxStyle.DropDownList, BackColor = blueBg };
            _cboPetHT.Items.AddRange(new object[] { "Không có" }); _cboPetHT.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboPetHT, "Chọn Pet dùng kỹ năng Huyết Tế.");
            var lblPet = new Label { Text = "Pet", Location = new Point(248, 42), AutoSize = true };
            _numPetHP = new NumericUpDown { Location = new Point(276, 39), Width = 44, Maximum = 99, Value = 0, BackColor = blueBg };
            _toolTip.SetToolTip(_numPetHP, "Mốc %HP tự hồi máu cho Pet (0 = tắt).");
            _cboxTuAOE = new CheckBox { Text = "Tự AOE", Location = new Point(330, 41), AutoSize = true };
            _toolTip.SetToolTip(_cboxTuAOE, "Tự động kích hoạt kỹ năng AOE / Gầm của Pet khi đánh quái.");
            var lblPetLv = new Label { Text = "Tự thu Pet khi đạt cấp >=", Location = new Point(8, 67), AutoSize = true };
            _numPetMaxLv = new NumericUpDown { Location = new Point(156, 64), Width = 48, Minimum = 0, Maximum = 150, Value = 0, BackColor = blueBg };
            _toolTip.SetToolTip(_numPetMaxLv, "Tự động thu Pet đang xuất nếu đạt từ cấp này trở lên (0 = tắt, tránh lên cấp vượt cấp chủ).");
            grpPet.Controls.AddRange(new Control[] { lblHP, _numHP, _cboxCongSinh, _cboPetCS, lblXuat, _cboXuatPet, lblMP, _numMP, _cboxHuyetTe, _cboPetHT, lblPet, _numPetHP, _cboxTuAOE, lblPetLv, _numPetMaxLv });
            tab.Controls.Add(grpPet);

            var grpNM = new GroupBox { Location = new Point(4, 210), Size = new Size(416, 130) };
            _cboxNMBuff = new CheckBox { Text = "Buff Nga My", Location = new Point(8, 11), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _toolTip.SetToolTip(_cboxNMBuff, "Bật/tắt chế độ tự động Buff máu Nga My (Thanh Tâm / Phật Quang).");
            _cboxNMChonMucTieu = new CheckBox { Text = "Chọn mục tiêu khi Buff", Location = new Point(116, 11), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMChonMucTieu, "Giữ mục tiêu là đồng đội/Pet sau khi buff. Bỏ tích = buff xong tự chọn lại mục tiêu (quái) cũ.");
            var lblPV = new Label { Text = "Phạm vi", Location = new Point(286, 12), AutoSize = true };
            _numNMPhamVi = new NumericUpDown { Location = new Point(342, 9), Width = 50, Maximum = 100, Value = 25, BackColor = blueBg };
            _toolTip.SetToolTip(_numNMPhamVi, "Phạm vi tối đa (mét) để tìm đồng đội cần buff.");

            _cboxNMBanThan = new CheckBox { Text = "Ư.tiên b.thân", Location = new Point(8, 34), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMBanThan, "Tích = ưu tiên buff bản thân trước tổ đội.\nBỏ tích = vẫn tự buff bản thân nhưng xếp sau tổ đội (hoặc theo %HP thấp nhất nếu tích Ư.tiên bọc).");
            _numNMBanThan = new NumericUpDown { Location = new Point(100, 32), Width = 44, Maximum = 99, Value = 80, BackColor = blueBg };
            var lblPty = new Label { Text = "Party", Location = new Point(152, 35), AutoSize = true };
            _numNMParty = new NumericUpDown { Location = new Point(188, 32), Width = 44, Maximum = 99, Value = 80, BackColor = blueBg };
            _toolTip.SetToolTip(_numNMParty, "Ngưỡng %HP của thành viên tổ đội cần buff.");
            _cboxNMPet = new CheckBox { Text = "Pet", Location = new Point(240, 34), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMPet, "Tự động buff máu cho Pet khi %HP Pet xuống dưới ngưỡng.");
            _numNMPet = new NumericUpDown { Location = new Point(282, 32), Width = 44, Maximum = 99, Value = 65, BackColor = blueBg };
            _cboxNMCustomList = new CheckBox { Text = "", Location = new Point(338, 34), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMCustomList, "Bật buff ưu tiên theo danh sách phụ.");
            var btnNmCustom = new Button { Text = "DS", Location = new Point(360, 32), Size = new Size(32, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnNmCustom.Click += (s, e) => EditItemListDialog("Danh sách phụ Buff Nga My (cách nhau dấu phẩy)", ref _nmCustomBuffList, "list.nmCustom");
            _toolTip.SetToolTip(btnNmCustom, "Cài đặt danh sách nhân vật ưu tiên buff thêm.");

            _cboxNMDanhSach = new CheckBox { Text = "D.sách", Location = new Point(8, 58), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMDanhSach, "Chỉ buff cho các nhân vật trong danh sách riêng.");
            var btnNmDs = new Button { Text = "DS", Location = new Point(70, 56), Size = new Size(32, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnNmDs.Click += (s, e) => EditItemListDialog("Danh sách nhân vật Buff Nga My (cách nhau dấu phẩy)", ref _nmBuffList, "list.nmBuff");
            _toolTip.SetToolTip(btnNmDs, "Mở danh sách nhân vật cần Buff Nga My.");
            _cboxNMPQuang = new CheckBox { Text = "P.Quang", Location = new Point(116, 58), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMPQuang, "Tự động thi triển Phật Quang Phổ Chiếu (406) theo chu kỳ giây khi bản thân hoặc đồng đội trong phạm vi 7 ô tụt máu dưới ngưỡng.");
            _numNMPQuangSec = new NumericUpDown { Location = new Point(182, 56), Width = 44, Maximum = 300, Value = 80, BackColor = blueBg };
            var lblSec = new Label { Text = "s", Location = new Point(228, 59), AutoSize = true };
            _cboxNMUuTienBoc = new CheckBox { Text = "Ư.tiên bọc (HP thấp nhất)", Location = new Point(250, 58), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMUuTienBoc, "Quét cả tổ đội và ưu tiên buff người đang có %HP thấp nhất trước.");

            _cboxNMRevive = new CheckBox { Text = "Tự hồi sinh đồng đội", Location = new Point(8, 82), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMRevive, "Tìm đồng đội tử vong trong phạm vi (tối thiểu 10m), tự chạy tới sát xác (<= 2m theo tầm chiêu 408 của game) rồi niệm Khởi Tử Hồi Sinh (10s).");
            _cboxNMCungMay = new CheckBox { Text = "Ưu tiên acc cùng máy", Location = new Point(168, 82), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMCungMay, "Tự động ưu tiên buff máu & hồi sinh cho các nhân vật khác đang chạy trên cùng Auto này.");
            _cboNMSkill = new ComboBox { Location = new Point(312, 80), Width = 96, DropDownWidth = 240, DropDownStyle = ComboBoxStyle.DropDownList, BackColor = blueBg };
            _cboNMSkill.Items.Add("Tự động");
            _cboNMSkill.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboNMSkill, "Chiêu dùng để buff máu. Tự động = Thanh Tâm nếu đã học, không thì Xung Hư Dưỡng Khí. Danh sách lấy từ kỹ năng đã học (nút Nạp từ game ở tab Kỹ năng).");

            _cboxNMXuongNgua = new CheckBox { Text = "Xuống ngựa để buff", Location = new Point(8, 106), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMXuongNgua, "Tự động xuống ngựa khi có người cần buff máu / hồi sinh (mặc định tắt).");

            grpNM.Controls.AddRange(new Control[] {
                _cboxNMBuff, _cboxNMChonMucTieu, lblPV, _numNMPhamVi,
                _cboxNMBanThan, _numNMBanThan, lblPty, _numNMParty, _cboxNMPet, _numNMPet, _cboxNMCustomList, btnNmCustom,
                _cboxNMDanhSach, btnNmDs, _cboxNMPQuang, _numNMPQuangSec, lblSec, _cboxNMUuTienBoc,
                _cboxNMRevive, _cboxNMCungMay, _cboNMSkill, _cboxNMXuongNgua
            });
            tab.Controls.Add(grpNM);

            // FIGHT-01 (46g): thêm vào CUỐI tab.Controls để không lệch chỉ số ô .ini cũ
            _btnMobFilter = new Button
            {
                Text = "Ưu tiên/Bỏ qua...",
                Location = new Point(300, 32),
                Size = new Size(120, 22),
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.FromArgb(255, 243, 205),
                Font = new Font("Tahoma", 7.25f)
            };
            _toolTip.SetToolTip(_btnMobFilter, "Thiết lập danh sách quái Ưu tiên đánh trước và Bỏ qua cho nhân vật đang chọn.");
            _btnMobFilter.Click += (s, e) => ShowMobFilterDialog();
            tab.Controls.Add(_btnMobFilter);

            return tab;
        }

        private TabPage BuildTabKyNang()
        {
            var tab = new TabPage("Kỹ năng");
            // Giữ _cboxFSlots làm backing control tương thích cấu hình INI cũ
            for (int i = 0; i < 10; i++)
                _cboxFSlots[i] = new CheckBox { Text = "F" + (i + 1), Checked = (i < 5), Visible = false };

            // ---------------- Khối 1: Kỹ năng đánh quái (kiểu iAuto + ưu tiên GAuto) ----------------
            var pnlHdr1 = new Panel { Location = new Point(4, 4), Size = new Size(416, 24), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxSkillOnOff = new CheckBox { Text = "Dùng skill đánh quái", Checked = true, Location = new Point(6, 4), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            var lblD = new Label { Text = "Nhịp(ms):", Location = new Point(150, 5), AutoSize = true };
            _numSkillDelay = new NumericUpDown { Location = new Point(204, 2), Width = 54, Minimum = 200, Maximum = 10000, Increment = 100, Value = 900 };
            _toolTip.SetToolTip(_numSkillDelay, "Khoảng cách tối thiểu giữa 2 lần tung chiêu (ms) để tránh spam lag.");
            var btnNap = new Button { Text = "Nạp từ game", Location = new Point(263, 2), Size = new Size(86, 20), BackColor = Color.FromArgb(225, 240, 255), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7.5f) };
            btnNap.Click += (s, e) => LoadSkillsFromGame(ActiveAccount, true);
            _toolTip.SetToolTip(btnNap, "Đọc toàn bộ kỹ năng nhân vật đang chọn đã học từ game (kèm F1..F10), giữ nguyên các ô đã tích và delay.");
            var btnUp = new Button { Text = "▲", Location = new Point(353, 2), Size = new Size(28, 20), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7.25f) };
            var btnDn = new Button { Text = "▼", Location = new Point(383, 2), Size = new Size(28, 20), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7.25f) };
            btnUp.Click += (s, e) => MoveAttackSkill(-1);
            btnDn.Click += (s, e) => MoveAttackSkill(1);
            _toolTip.SetToolTip(btnUp, "Tăng độ ưu tiên chiêu đang chọn (đánh trước khi hết hồi).");
            _toolTip.SetToolTip(btnDn, "Giảm độ ưu tiên chiêu đang chọn.");
            pnlHdr1.Controls.AddRange(new Control[] { _cboxSkillOnOff, lblD, _numSkillDelay, btnNap, btnUp, btnDn });

            var pnlAtk = new Panel { Location = new Point(4, 28), Size = new Size(416, 166), BorderStyle = BorderStyle.FixedSingle };
            _lvAttackSkills = new ListView
            {
                Location = new Point(2, 2),
                Size = new Size(410, 134),
                View = View.Details,
                CheckBoxes = true,
                FullRowSelect = true,
                GridLines = true,
                HideSelection = false,
                MultiSelect = false
            };
            _lvAttackSkills.Columns.Add("Tên kỹ năng", 232);
            _lvAttackSkills.Columns.Add("Delay (s)", 66);
            _lvAttackSkills.Columns.Add("Nguồn", 86);
            _lvAttackSkills.ItemChecked += (s, e) =>
            {
                if (_suppressSkillUi || _suppressUiSync || e == null || e.Item == null) return;
                var ent = e.Item.Tag as SkillEntry;
                if (ent != null && ent.Enabled == e.Item.Checked) return;
                SaveAttackSkillsFromUi();
            };
            _lvAttackSkills.SelectedIndexChanged += (s, e) =>
            {
                if (_suppressSkillUi || _lvAttackSkills.SelectedItems.Count == 0) return;
                var ent = _lvAttackSkills.SelectedItems[0].Tag as SkillEntry;
                if (ent != null && _numSkillItemDelay != null)
                    _numSkillItemDelay.Value = Math.Max(_numSkillItemDelay.Minimum, Math.Min(_numSkillItemDelay.Maximum, ent.DelaySec));
            };

            var lblRowD = new Label { Text = "Delay (s):", Location = new Point(4, 141), AutoSize = true };
            _numSkillItemDelay = new NumericUpDown { Location = new Point(62, 138), Width = 46, Minimum = 0, Maximum = 3600, Value = 0 };
            var btnSetD = new Button { Text = "Đặt", Location = new Point(112, 138), Size = new Size(36, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 245, 254) };
            btnSetD.Click += (s, e) => ApplySelectedSkillDelay();
            var lblHint = new Label { Text = "0s: xoay | >0s: ưu tiên", Location = new Point(152, 142), AutoSize = true, ForeColor = Color.DimGray, Font = new Font("Tahoma", 7.25f) };
            _cboxShowAllSkills = new CheckBox { Text = "Hiện tất cả", Checked = false, Location = new Point(326, 140), AutoSize = true, Font = new Font("Tahoma", 7.5f) };
            _toolTip.SetToolTip(_cboxShowAllSkills, "Hiện cả chiêu bị động, chiêu chung, hồi máu và buff trong khung đánh.");
            _cboxShowAllSkills.CheckedChanged += (s, e) => RefreshSkillListsUi();
            pnlAtk.Controls.AddRange(new Control[] { _lvAttackSkills, lblRowD, _numSkillItemDelay, btnSetD, lblHint, _cboxShowAllSkills });

            // ---------------- Khối 2: Buff hỗ trợ định kỳ (kiểu GAuto) ----------------
            var pnlHdr2 = new Panel { Location = new Point(4, 198), Size = new Size(416, 24), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxBuffHoTro = new CheckBox { Text = "Buff hỗ trợ", Checked = true, Location = new Point(6, 4), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _toolTip.SetToolTip(_cboxBuffHoTro, "Tự động buff định kỳ theo thời gian của chiêu và giữ thế không hạn, không lẫn với vòng chiêu đánh quái.");
            _cboBuffPick = new ComboBox { Location = new Point(98, 2), Width = 172, DropDownStyle = ComboBoxStyle.DropDownList };
            _numBuffSec = new NumericUpDown { Location = new Point(273, 2), Width = 48, Minimum = 0, Maximum = 3600, Increment = 10, Value = 0 };
            _toolTip.SetToolTip(_numBuffSec, "0 = tự động theo thời gian của chiêu (buff có hạn tự buff lại khi sắp hết; thế không hạn chỉ bật khi mất). Nhập > 0 để đặt chu kỳ riêng (giây).");
            var lblBs = new Label { Text = "s", Location = new Point(322, 5), AutoSize = true };
            var btnBuffAdd = new Button { Text = "Thêm", Location = new Point(333, 2), Size = new Size(42, 20), BackColor = Color.FromArgb(210, 245, 210), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7.25f) };
            var btnBuffDel = new Button { Text = "Xóa", Location = new Point(377, 2), Size = new Size(36, 20), BackColor = Color.FromArgb(255, 224, 224), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7.25f) };
            btnBuffAdd.Click += (s, e) => AddBuffSkillFromUi();
            btnBuffDel.Click += (s, e) => DeleteSelectedBuffSkill();
            pnlHdr2.Controls.AddRange(new Control[] { _cboxBuffHoTro, _cboBuffPick, _numBuffSec, lblBs, btnBuffAdd, btnBuffDel });

            var pnlBuff = new Panel { Location = new Point(4, 222), Size = new Size(416, 88), BorderStyle = BorderStyle.FixedSingle };
            _lvBuffSkills = new ListView
            {
                Location = new Point(2, 2),
                Size = new Size(410, 82),
                View = View.Details,
                CheckBoxes = true,
                FullRowSelect = true,
                GridLines = true,
                HideSelection = false,
                MultiSelect = false
            };
            _lvBuffSkills.Columns.Add("Kỹ năng Buff", 214);
            _lvBuffSkills.Columns.Add("Thời gian", 88);
            _lvBuffSkills.Columns.Add("Nguồn", 82);
            _lvBuffSkills.ItemChecked += (s, e) =>
            {
                if (_suppressSkillUi || _suppressUiSync || e == null || e.Item == null) return;
                var ent = e.Item.Tag as SkillEntry;
                if (ent != null && ent.Enabled == e.Item.Checked) return;
                if (ent != null && e.Item.Checked)
                    ApplyTheExclusionOnUi(ent.Key);
                SaveBuffSkillsFromUi();
                CheckBuffSessionWarnings(ActiveAccount);
            };
            pnlBuff.Controls.Add(_lvBuffSkills);

            // ---------------- Khối 3: Tự vệ / Skill PK ----------------
            var pnlHdr3 = new Panel { Location = new Point(4, 314), Size = new Size(416, 22), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxAutoPK = new CheckBox { Text = "Tự vệ đánh trả và Skill khi PK (chưa hỗ trợ trên Kiếm Long)", Location = new Point(6, 3), AutoSize = true, Font = new Font("Tahoma", 8.0f, FontStyle.Bold) };
            Off(_cboxAutoPK, _toolTip, "Chưa hỗ trợ trên Kiếm Long: game không mở API đọc người đang tấn công mình.");
            pnlHdr3.Controls.Add(_cboxAutoPK);

            tab.Controls.AddRange(new Control[] { pnlHdr1, pnlAtk, pnlHdr2, pnlBuff, pnlHdr3 });
            RefreshSkillListsUi();
            return tab;
        }

        private TabPage BuildTabVatPham()
        {
            var tab = new TabPage("Vật phẩm");

            _cboxTuNhatVatPham = new CheckBox { Text = "Tự nhặt vật phẩm", Checked = true, Location = new Point(8, 10), AutoSize = true };
            _toolTip.SetToolTip(_cboxTuNhatVatPham, "Bật tắt chức năng tự nhặt bọc");
            _numNhatRange = new NumericUpDown { Location = new Point(128, 8), Width = 44, Maximum = 100, Value = 30, BackColor = Color.FromArgb(215, 232, 248) };
            _toolTip.SetToolTip(_numNhatRange, "Phạm vi tự chạy lại nhặt bọc (mét).");

            _rdioNhatHet = new RadioButton { Text = "Nhặt hết", Checked = true, Location = new Point(22, 34), AutoSize = true };
            _toolTip.SetToolTip(_rdioNhatHet, "Nhặt toàn bộ vật phẩm rơi ra từ quái.");

            _rdioNhatHetTru = new RadioButton { Text = "Nhặt hết trừ", Location = new Point(22, 58), AutoSize = true };
            _toolTip.SetToolTip(_rdioNhatHetTru, "Nhặt tất cả vật phẩm ngoại trừ các món trong danh sách loại trừ.");
            var btnDsTru = new Button { Text = "DS", Location = new Point(146, 56), Size = new Size(26, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsTru.Click += (s, e) => EditItemListDialog("Danh sách không nhặt (đúng tên; thêm * để khớp một phần; cách nhau dấu phẩy)", ref _lootExcludeList, "list.lootExclude");
            _toolTip.SetToolTip(btnDsTru, "Mở danh sách vật phẩm không nhặt.");

            _rdioNhatTheoDS = new RadioButton { Text = "Theo danh sách", Location = new Point(22, 82), AutoSize = true };
            _toolTip.SetToolTip(_rdioNhatTheoDS, "Chỉ nhặt những vật phẩm có tên nằm trong danh sách.");
            var btnDsNhat = new Button { Text = "DS", Location = new Point(146, 80), Size = new Size(26, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsNhat.Click += (s, e) => EditItemListDialog("Danh sách chỉ nhặt (cách nhau dấu phẩy)", ref _lootIncludeList, "list.lootInclude");
            _toolTip.SetToolTip(btnDsNhat, "Mở danh sách vật phẩm cần nhặt.");

            _cboxHuyVatPham = new CheckBox { Text = "Hủy vật phẩm", Location = new Point(8, 110), AutoSize = true };
            _toolTip.SetToolTip(_cboxHuyVatPham, "Tự động hủy các vật phẩm nằm trong danh sách hủy khi đang train.");
            var btnHuyNgay = new Button { Text = "Hủy", Location = new Point(112, 107), Size = new Size(34, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(210, 245, 210) };
            btnHuyNgay.Click += (s, e) => RunDiscardItemsNow();
            _toolTip.SetToolTip(btnHuyNgay, "Bấm nút này auto sẽ lập tức hủy các vật phẩm trong danh sách cài đặt kế bên");
            var btnDsHuy = new Button { Text = "DS", Location = new Point(148, 107), Size = new Size(26, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsHuy.Click += (s, e) => EditItemListDialog("Danh sách vật phẩm cần Hủy (đúng tên; thêm * để khớp một phần; cách nhau dấu phẩy)", ref _discardList, "list.discard");
            _toolTip.SetToolTip(btnDsHuy, "Cài đặt danh sách tên vật phẩm tự động hủy.");

            _cboxDanhSachBan = new CheckBox { Text = "Danh sách bán", Location = new Point(8, 136), AutoSize = true };
            _toolTip.SetToolTip(_cboxDanhSachBan, "Tự động bán các vật phẩm trong danh sách khi mở NPC Thương tiệm.");
            var btnBanNgay = new Button { Text = "Bán", Location = new Point(112, 133), Size = new Size(34, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(210, 245, 210) };
            // Sửa lỗi: bản cũ gọi RecycleShop_EnterSell (sạp thu mua của người chơi) và bỏ qua danh sách bán.
            btnBanNgay.Click += (s, e) => RunSellItemsNow(true);
            _toolTip.SetToolTip(btnBanNgay, "Bấm nút này để bán ngay các vật phẩm trong danh sách (khi đang mở tiệm tạp hóa).");
            var btnDsBan = new Button { Text = "DS", Location = new Point(148, 133), Size = new Size(26, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsBan.Click += (s, e) => EditItemListDialog("Danh sách vật phẩm cần Bán (đúng tên; thêm * để khớp một phần; cách nhau dấu phẩy)", ref _sellList, "list.sell");
            _toolTip.SetToolTip(btnDsBan, "Cài đặt danh sách tên vật phẩm tự động bán.");

            _cboxHuyDoDom = new CheckBox { Text = "Hủy trang bị dỏm", Location = new Point(8, 162), AutoSize = true };
            _toolTip.SetToolTip(_cboxHuyDoDom, "Tự động hủy trang bị trắng/phẩm chất thấp rơi ra.");
            _cboxGiuVK = new CheckBox { Text = "Giữ VK", Location = new Point(122, 162), AutoSize = true };
            _toolTip.SetToolTip(_cboxGiuVK, "Không hủy vũ khí khi bật Hủy trang bị dỏm.");
            _cboxDayThungVeThanh = new CheckBox { Text = "Đầy thùng về thành", Location = new Point(8, 188), AutoSize = true };
            _toolTip.SetToolTip(_cboxDayThungVeThanh, "Túi đầy: ngưng đánh và chạy về Thành đã chọn (tab Tiện ích) để bán/sửa/mua đồ.");
            _cboxDayNgung = new CheckBox { Text = "Đầy - ngưng", Location = new Point(8, 214), AutoSize = true };
            _toolTip.SetToolTip(_cboxDayNgung, "Tạm ngưng đánh khi thùng đồ đầy trong số phút cài đặt.");
            _numDayNgungPhut = new NumericUpDown { Location = new Point(98, 212), Width = 40, Minimum = 1, Maximum = 60, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            var lblPhut = new Label { Text = "phút", Location = new Point(142, 215), AutoSize = true };

            var grpVP = new GroupBox { Text = "Vật phẩm", Location = new Point(182, 8), Size = new Size(238, 324) };
            var btnMuaDo = new Button { Text = "+", Location = new Point(10, 22), Size = new Size(18, 18), FlatStyle = FlatStyle.Flat };
            var lblMua = new Label { Text = "Mua đồ", Location = new Point(32, 24), AutoSize = true };
            btnMuaDo.Click += (s, e) => EditItemListDialog("Danh sách Mua đồ (dạng: Tên vật phẩm:Số lượng, cách nhau dấu phẩy)", ref _buyList, "list.buy");
            _toolTip.SetToolTip(btnMuaDo, "Mở danh sách vật phẩm cần mua khi về thành (cú pháp: Tên:Số lượng, mặc định 1).");
            _toolTip.SetToolTip(lblMua, "Mở danh sách vật phẩm cần mua khi về thành (cú pháp: Tên:Số lượng, mặc định 1).");

            _cboxDungItem = new CheckBox { Text = "Dùng item theo thời gian", Location = new Point(10, 48), AutoSize = true };
            _toolTip.SetToolTip(_cboxDungItem, "Tự động bấm dùng vật phẩm trong túi theo chu kỳ phút (bấm nút DS bên cạnh để cài danh sách).");
            var btnDsTimed = new Button { Text = "DS", Location = new Point(174, 46), Size = new Size(28, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsTimed.Click += (s, e) => EditItemListDialog("Dùng item theo thời gian (dạng: Tên vật phẩm:Số phút, cách nhau dấu phẩy)\nVí dụ: Thiên Linh Đan:60, Rương quà:15", ref _timedItemsList, "list.timedItems");
            _toolTip.SetToolTip(btnDsTimed, "Cài đặt danh sách vật phẩm cần tự dùng theo chu kỳ phút (Tên:Phút).");
            var lblTimedHint = new Label { Text = "Cú pháp DS: Tên vật phẩm:Phút\nVD: Thiên Linh Đan:60", Location = new Point(12, 72), AutoSize = true, ForeColor = Color.DimGray, Font = new Font("Tahoma", 7.25f) };
            _cboxTuSuaDo = new CheckBox { Text = "Tự sửa trang bị khi mở shop", Location = new Point(10, 106), AutoSize = true };
            _toolTip.SetToolTip(_cboxTuSuaDo, "Khi mở bất kỳ cửa hàng NPC nào, tự gọi NpcShop:RepairAll() sửa toàn bộ trang bị đang mặc.");

            _cboxKhongNhatPB = new CheckBox { Text = "Không nhặt trong phó bản", Location = new Point(10, 130), AutoSize = true };
            _toolTip.SetToolTip(_cboxKhongNhatPB, "Tạm dừng tự nhặt bọc khi đang ở trong phó bản.");
            _cboxVeThieuDo = new CheckBox { Text = "Về thành khi hết đồ DS Mua", Location = new Point(10, 154), AutoSize = true };
            _toolTip.SetToolTip(_cboxVeThieuDo, "Khi đang đánh quái và món trong danh sách Mua đồ còn 0 trong túi thì tự về thành mua.");
            _cboxVeSuaDo = new CheckBox { Text = "Về sửa khi độ bền <", Location = new Point(10, 178), AutoSize = true };
            _toolTip.SetToolTip(_cboxVeSuaDo, "Khi đang đánh quái và độ bền trang bị xuống dưới mức này thì tự về thành sửa.");
            _numVeSuaPct = new NumericUpDown { Location = new Point(142, 176), Width = 44, Minimum = 1, Maximum = 99, Value = 20, BackColor = Color.FromArgb(215, 232, 248) };
            var lblVeSuaPct = new Label { Text = "%", Location = new Point(190, 179), AutoSize = true };
            _cboxVeTriLieu = new CheckBox { Text = "Về trị liệu khi máu <", Location = new Point(10, 202), AutoSize = true };
            _toolTip.SetToolTip(_cboxVeTriLieu, "Khi đang đánh quái và máu dưới mức này liên tục 5 giây thì tự về thành trị liệu.");
            _numVeTriLieuPct = new NumericUpDown { Location = new Point(142, 200), Width = 44, Minimum = 1, Maximum = 90, Value = 30, BackColor = Color.FromArgb(215, 232, 248) };
            var lblVeTriLieuPct = new Label { Text = "%", Location = new Point(190, 203), AutoSize = true };
            var btnProtect = new Button { Text = "Không hủy/bán", Location = new Point(10, 228), Size = new Size(116, 22), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 245, 225) };
            btnProtect.Click += (s, e) => EditItemListDialog("Danh sách Không hủy/bán (đúng tên; thêm * để khớp một phần; cách nhau dấu phẩy)", ref _protectList, "list.protect");
            _toolTip.SetToolTip(btnProtect, "Các vật phẩm trong danh sách này sẽ không bao giờ bị hủy hay bán.");
            var btnNpcBan = new Button { Text = "NPC bán", Location = new Point(10, 258), Size = new Size(68, 22), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 240, 255) };
            btnNpcBan.Click += (s, e) => FetchVeThanhNpc("NPC bán", "list.npcBan");
            _toolTip.SetToolTip(btnNpcBan, "Đang mở cửa hàng NPC: bấm để nhớ NPC bán đồ cho nhân vật đang chọn. Chưa mở cửa hàng: hỏi xóa NPC đã nhớ.");
            var btnNpcSua = new Button { Text = "NPC sửa", Location = new Point(84, 258), Size = new Size(68, 22), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 240, 255) };
            btnNpcSua.Click += (s, e) => FetchVeThanhNpc("NPC sửa", "list.npcSua");
            _toolTip.SetToolTip(btnNpcSua, "Đang mở cửa hàng NPC: bấm để nhớ NPC sửa đồ cho nhân vật đang chọn. Chưa mở cửa hàng: hỏi xóa NPC đã nhớ.");
            var btnNpcMua = new Button { Text = "NPC mua", Location = new Point(158, 258), Size = new Size(68, 22), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 240, 255) };
            btnNpcMua.Click += (s, e) => FetchVeThanhNpc("NPC mua", "list.npcMua");
            _toolTip.SetToolTip(btnNpcMua, "Đang mở cửa hàng NPC: bấm để nhớ NPC mua đồ cho nhân vật đang chọn. Chưa mở cửa hàng: hỏi xóa NPC đã nhớ.");

            grpVP.Controls.AddRange(new Control[] {
                btnMuaDo, lblMua, _cboxDungItem, btnDsTimed, lblTimedHint, _cboxTuSuaDo,
                _cboxKhongNhatPB, _cboxVeThieuDo, _cboxVeSuaDo, _numVeSuaPct, lblVeSuaPct,
                _cboxVeTriLieu, _numVeTriLieuPct, lblVeTriLieuPct, btnProtect, btnNpcBan, btnNpcSua, btnNpcMua
            });

            tab.Controls.AddRange(new Control[] {
                _cboxTuNhatVatPham, _numNhatRange, _rdioNhatHet, _rdioNhatHetTru, btnDsTru, _rdioNhatTheoDS, btnDsNhat,
                _cboxHuyVatPham, btnHuyNgay, btnDsHuy, _cboxDanhSachBan, btnBanNgay, btnDsBan,
                _cboxHuyDoDom, _cboxGiuVK, _cboxDayThungVeThanh, _cboxDayNgung, _numDayNgungPhut, lblPhut, grpVP
            });
            return tab;
        }

        private TabPage BuildTabThuongNhan()
        {
            var tab = new TabPage("Thương nhân") { BackColor = Color.FromArgb(224, 247, 250) };

            var grpTN = new GroupBox { Text = "Chạy Thương Nhân", Location = new Point(4, 4), Size = new Size(392, 326) };
            _cboxTNFullAuto = new CheckBox { Text = "Tự chạy thương nhân", Location = new Point(8, 20), AutoSize = true };
            _cboxTNFixKetThanh = new CheckBox { Text = "Fix kẹt thành", Location = new Point(150, 14), AutoSize = true };
            _cboxTNTuNhanPhieu = new CheckBox { Text = "Tự nhận phiếu", Location = new Point(150, 34), AutoSize = true };
            var lblChay = new Label { Text = "Chạy", Location = new Point(258, 15), AutoSize = true };
            _numTNLuot = new NumericUpDown { Location = new Point(292, 12), Width = 34, Minimum = 1, Maximum = 8, Value = 8 };
            var lblLuot = new Label { Text = "lượt", Location = new Point(330, 15), AutoSize = true };

            var btnDi = new Button { Text = "ĐI", Location = new Point(8, 56), Size = new Size(46, 28), BackColor = Color.LightGreen, FlatStyle = FlatStyle.Flat };
            btnDi.Click += (s, e) =>
            {
                ExecSafeLua("if ModThuongNhan and ModThuongNhan.StartGo then ModThuongNhan.StartGo() end");
                _cboxTNFullAuto.Checked = true;
                EnableActiveAccountAuto();
                PushModuleConfig(true);
                RefreshThuongNhanGuiInfo(ActiveAccount);
                LogT("Thương nhân: BẮT ĐẦU Chiều ĐI.");
                if (_cboxTNRunOnly != null && _cboxTNRunOnly.Checked)
                    LogT("Cảnh báo Thương nhân: đang tích \"Chỉ chạy\" => KHÔNG lĩnh phiếu, KHÔNG mua bán, KHÔNG trả phiếu.");
            };
            var btnHuong = new Button { Text = "Hướng nào?", Location = new Point(58, 56), Size = new Size(82, 28), BackColor = Color.FromArgb(225, 245, 254), FlatStyle = FlatStyle.Flat };
            var btnDung = new Button { Text = "Dừng", Location = new Point(144, 56), Size = new Size(56, 28), BackColor = Color.OrangeRed, ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            btnDung.Click += (s, e) => { _cboxTNFullAuto.Checked = false; ResetTempMemory(ActiveAccount, "dung"); PushModuleConfig(true); RefreshThuongNhanGuiInfo(ActiveAccount); LogT("Thương nhân: DỪNG (giữ chiều hiện tại)."); };
            btnHuong.Click += (s, e) =>
            {
                var acc = ActiveAccount;
                if (acc == null || !EnsureAutoLuaLoaded(acc)) { AppendLog("Chưa nạp được AutoLua vào game."); return; }
                ShowThuongNhanPathPopup(acc, (int)_numHomeCity.Value, (int)_numFriendCity.Value);
            };
            var btnVe = new Button { Text = "VỀ", Location = new Point(204, 56), Size = new Size(46, 28), BackColor = Color.LightGreen, FlatStyle = FlatStyle.Flat };
            var btnXoa = new Button { Text = "Xóa dữ liệu", Location = new Point(254, 56), Size = new Size(82, 28), BackColor = Color.FromArgb(225, 245, 254), FlatStyle = FlatStyle.Flat };
            btnVe.Click += (s, e) =>
            {
                ExecSafeLua("if ModThuongNhan and ModThuongNhan.StartBack then ModThuongNhan.StartBack() end");
                _cboxTNFullAuto.Checked = true;
                EnableActiveAccountAuto();
                PushModuleConfig(true);
                RefreshThuongNhanGuiInfo(ActiveAccount);
                LogT("Thương nhân: BẮT ĐẦU Chiều VỀ.");
                if (_cboxTNRunOnly != null && _cboxTNRunOnly.Checked)
                    LogT("Cảnh báo Thương nhân: đang tích \"Chỉ chạy\" => KHÔNG lĩnh phiếu, KHÔNG mua bán, KHÔNG trả phiếu.");
            };
            btnXoa.Click += (s, e) => { ExecSafeLua("if ModThuongNhan and ModThuongNhan.Reset then ModThuongNhan.Reset() end"); RefreshThuongNhanGuiInfo(ActiveAccount); LogT("Thương nhân: đã xóa dữ liệu lượt chạy."); };

            _cboxTNRunOnly = new CheckBox { Text = "Chỉ chạy", Location = new Point(8, 94), AutoSize = true };
            _toolTip.SetToolTip(_cboxTNRunOnly, "Chỉ chạy qua lại giữa 2 thành, không nhận phiếu, không mua bán (GAutoFree: cboxTNRunOnly).");
            var lblNpc = new Label { Text = "NPC X/Y", Location = new Point(150, 96), AutoSize = true };
            _numTNNpcX = new NumericUpDown { Location = new Point(204, 93), Width = 46, Maximum = 1024, Value = 149 };
            _numTNNpcY = new NumericUpDown { Location = new Point(254, 93), Width = 46, Maximum = 1024, Value = 56 };
            _toolTip.SetToolTip(lblNpc, "Tọa độ NPC thương nhân trong thành bang (GAutoFree mặc định 149, 56).");

            _rdioTNAutoChon = new RadioButton { Text = "Auto tự chọn món mua", Checked = true, Location = new Point(8, 126), AutoSize = true };
            _rdioTNChiDinh = new RadioButton { Text = "Mua theo chỉ định", Location = new Point(165, 126), AutoSize = true };
            _toolTip.SetToolTip(_rdioTNAutoChon, "Mua món có chênh lệch giá giữa 2 thành cao nhất (theo giá đã ghi nhận). Chưa có giá thì mua món đắt nhất còn mua được.");
            _toolTip.SetToolTip(_rdioTNChiDinh, "Chỉ mua món đã chọn trong ô của từng thành.");
            _toolTip.SetToolTip(_cboxTNFixKetThanh, "Phát hiện kẹt nhanh hơn (2,5s) và tự bấm xác nhận khi kẹt ở cổng thành.");
            _toolTip.SetToolTip(_cboxTNTuNhanPhieu, "Chưa có ngân phiếu thì tự về thành mình nhận phiếu ở NPC thương nhân.");
            _toolTip.SetToolTip(_numTNLuot, "Số lượt chạy liên tiếp trong đợt này (tối đa 8 lượt/ngày).");

            var grpMinh = new GroupBox { Text = "Thành bang của mình", Location = new Point(6, 152), Size = new Size(186, 118), BackColor = Color.FromArgb(255, 224, 178) };
            var lblIdMinh = new Label { Text = "ID bản đồ", Location = new Point(8, 18), AutoSize = true };
            _numHomeCity = new NumericUpDown { Location = new Point(112, 14), Width = 54, Minimum = -1, Maximum = 9999, Value = -1 };
            _cboTNMinhItem = new ComboBox { Location = new Point(8, 40), Width = 170, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboTNMinhItem.Items.AddRange(TNItems); _cboTNMinhItem.SelectedIndex = 0;
            _cboxTNMinhGiaCao = new CheckBox { Text = "Giá cao hơn", Location = new Point(8, 70), AutoSize = true };
            _numTNMinhGia = new NumericUpDown { Location = new Point(100, 68), Width = 78, Maximum = 99999999, Value = 0 };
            grpMinh.Controls.AddRange(new Control[] { lblIdMinh, _numHomeCity, _cboTNMinhItem, _cboxTNMinhGiaCao, _numTNMinhGia });

            var grpBan = new GroupBox { Text = "Thành bang bạn", Location = new Point(198, 152), Size = new Size(188, 118), BackColor = Color.FromArgb(255, 224, 178) };
            var lblIdBan = new Label { Text = "ID bản đồ", Location = new Point(8, 18), AutoSize = true };
            _numFriendCity = new NumericUpDown { Location = new Point(122, 14), Width = 54, Minimum = -1, Maximum = 9999, Value = -1 };
            _cboTNFriendItem = new ComboBox { Location = new Point(8, 40), Width = 172, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboTNFriendItem.Items.AddRange(TNItems); _cboTNFriendItem.SelectedIndex = 0;
            _cboxTNFriendGiaCao = new CheckBox { Text = "Giá cao hơn", Location = new Point(8, 70), AutoSize = true };
            _numTNFriendGia = new NumericUpDown { Location = new Point(100, 68), Width = 80, Maximum = 99999999, Value = 0 };
            grpBan.Controls.AddRange(new Control[] { lblIdBan, _numFriendCity, _cboTNFriendItem, _cboxTNFriendGiaCao, _numTNFriendGia });
            foreach (var n in new[] { _numHomeCity, _numFriendCity })
                _toolTip.SetToolTip(n, "ID bản đồ (scene) của thành bang. Đứng trong thành rồi bấm \"Lấy tọa độ\" ở tab Tổng hợp để xem ID. -1 = chưa nhập.");
            foreach (var c in new Control[] { _cboxTNMinhGiaCao, _cboxTNFriendGiaCao, _numTNMinhGia, _numTNFriendGia })
                _toolTip.SetToolTip(c, "Mua theo chỉ định: chỉ mua khi giá món đã chọn từ mức này trở lên (giống GAutoFree).");

            grpTN.Controls.AddRange(new Control[] {
                _cboxTNFullAuto, _cboxTNFixKetThanh, _cboxTNTuNhanPhieu, lblChay, _numTNLuot, lblLuot,
                btnDi, btnHuong, btnDung, btnVe, btnXoa, _cboxTNRunOnly, lblNpc, _numTNNpcX, _numTNNpcY,
                _rdioTNAutoChon, _rdioTNChiDinh, grpMinh, grpBan
            });
            // 05/12 (Sandy chọn): bán bằng gói tin như GAutoFree. Thêm vào CUỐI nhóm để không lệch thứ tự ô .ini kiểu cũ.
            _cboxTNBanGoiTin = new CheckBox { Text = "Bán bằng gói tin", Checked = true, Location = new Point(8, 280), AutoSize = true };
            _toolTip.SetToolTip(_cboxTNBanGoiTin, "Bán hàng thương nhân bằng gói bán của chính game (CGShopSell, như GAutoFree) - bỏ qua bước game tự chặn ở máy khách.\nRỦI RO: server có thể nhận ra, có thể bị khóa tài khoản. Bỏ tích = bán bằng chuột phải như người chơi.\nCần Core.dll mới (tắt game, chạy Build_Auto.bat).");
            grpTN.Controls.Add(_cboxTNBanGoiTin);
            // 10/12 (Sandy): hiển thị lượt đã chạy trong ngày (tối đa 8) và chiều ĐI/VỀ cho từng account — đặt ở CUỐI grpTN
            _lblTNHomNay = new Label { Text = "Hôm nay: 0/8", Location = new Point(258, 35), AutoSize = true, ForeColor = Color.DarkBlue, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _lblTNChieu = new Label { Text = "Chiều: ĐI | Đợt: 0/8", Location = new Point(138, 282), AutoSize = true, ForeColor = Color.DarkGreen, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            grpTN.Controls.Add(_lblTNHomNay);
            grpTN.Controls.Add(_lblTNChieu);
            tab.Controls.Add(grpTN);
            return tab;
        }

        private static readonly string[] AcBaPhaiItems =
        {
            "Theo tin hệ thống",
            "Tinh Túc", "Tiêu Diêu", "Thiếu Lâm", "Thiên Sơn", "Thiên Long", "Nga Mi", "Võ Đương", "Minh Giáo", "Cái Bang",
            "Mộ Dung", "Đường Môn", "Quỷ Cốc", "Đào Hoa Đảo", "Vạn Kiếm Cốc", "Ác Nhân Cốc"
        };
        private static readonly int[] AcBaPhaiMap = { 0, 16, 14, 9, 17, 13, 15, 12, 11, 10, 435, 495, 197, 720, 318, 437 };

        private static int AcBaPhaiMapFromName(string s)
        {
            int idx = Array.IndexOf(AcBaPhaiItems, (s ?? "").Trim());
            return idx >= 0 ? AcBaPhaiMap[idx] : 0;
        }

        private static readonly string[] AcTacMapItems =
        {
            "Ngẫu nhiên",
            "Vô Lượng Sơn", "Kính Hồ", "Kiếm Các", "Thái Hồ", "Tung Sơn", "Đôn Hoàng"
        };
        private static readonly int[] AcTacMapIds = { 0, 6, 5, 7, 4, 3, 8 };

        private static int AcTacMapFromName(string s)
        {
            int idx = Array.IndexOf(AcTacMapItems, (s ?? "").Trim());
            return idx >= 0 ? AcTacMapIds[idx] : 0;
        }

        private Panel AddRowPanel(TabPage tab, ref int y, bool grayBg, int height = 24)
        {
            var p = new Panel { Location = new Point(2, y), Size = new Size(420, height), BackColor = grayBg ? Color.FromArgb(200, 200, 200) : SystemColors.Control };
            tab.Controls.Add(p);
            y += height + 1;
            return p;
        }

        private TabPage BuildTabNhiemVu()
        {
            var tab = new TabPage("Nhiệm vụ") { AutoScroll = true };

            _cboxDatLich = new CheckBox { Text = "Đặt lịch", Location = new Point(24, 6), AutoSize = true, ForeColor = Color.Magenta, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _cboxNVAutoPK = new CheckBox { Text = "Auto PK", Location = new Point(140, 6), AutoSize = true, ForeColor = Color.Magenta, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            tab.Controls.AddRange(new Control[] { _cboxDatLich, _cboxNVAutoPK });

            int y = 30;
            // --- TRẮNG ---
            // Hàng 1: Khoáng
            var p1 = AddRowPanel(tab, ref y, false);
            _cboxKhoangDuoc = new CheckBox { Text = "Khoáng + Dược", Location = new Point(24, 3), AutoSize = true };
            _cboxDungIm = new CheckBox { Text = "Đứng im", Location = new Point(140, 3), AutoSize = true };
            _cboxTrongTrot = new CheckBox { Text = "Trồng Trọt", Location = new Point(225, 3), AutoSize = true };
            var btnKnsExpand = new Button { Text = "+", Location = new Point(396, 2), Size = new Size(20, 18), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(200, 230, 201), Font = new Font("Tahoma", 7.5f, FontStyle.Bold) };
            _cboxCheDuoc = new CheckBox { Text = "Chế Dược", Location = new Point(308, 3), AutoSize = true };
            p1.Controls.AddRange(new Control[] { _cboxKhoangDuoc, _cboxDungIm, _cboxTrongTrot, btnKnsExpand, _cboxCheDuoc });
            _toolTip.SetToolTip(btnKnsExpand, "Mở rộng / đóng cài đặt Kỹ năng sống (Khai khoáng, Hái dược, Trồng trọt, Chế Dược).");
            _toolTip.SetToolTip(_cboxCheDuoc, "Tự chế dược / nghề môn phái theo công thức đã chọn (bấm + để chọn nghề, vật phẩm, số lượng và lò luyện đan).");

            // Hàng 2: Ác Tặc / Ác Bá
            var p2 = AddRowPanel(tab, ref y, true);
            _cboxAcTac = new CheckBox { Text = "Ác Tặc", Location = new Point(24, 3), AutoSize = true };
            _cboAcTacMap = new ComboBox { Location = new Point(86, 1), Width = 98, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboAcTacMap.Items.AddRange(AcTacMapItems);
            _cboAcTacMap.SelectedIndex = 0;
            _cboxAcBa = new CheckBox { Text = "Ác Bá", Location = new Point(192, 3), AutoSize = true };
            _cboAcBaPhai = new ComboBox { Location = new Point(250, 1), Width = 140, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboAcBaPhai.Items.AddRange(AcBaPhaiItems);
            _cboAcBaPhai.SelectedIndex = 0;
            p2.Controls.AddRange(new Control[] { _cboxAcTac, _cboxAcBa, _cboAcBaPhai, _cboAcTacMap });

            // Hàng 3: Kỳ Cuộc / Túc Cầu
            var p3 = AddRowPanel(tab, ref y, false);
            _cboxKyCuoc = new CheckBox { Text = "Kỳ Cuộc (Thường)", Location = new Point(24, 3), AutoSize = true };
            _cboxKCSieuToc = new CheckBox { Text = "Siêu tốc", Location = new Point(150, 3), AutoSize = true };
            _cboxTucCau = new CheckBox { Text = "Túc Cầu", Location = new Point(268, 3), AutoSize = true };
            p3.Controls.AddRange(new Control[] { _cboxKyCuoc, _cboxKCSieuToc, _cboxTucCau });

            // Hàng 4: Sư Môn (cao 48)
            var p4 = AddRowPanel(tab, ref y, true, 48);
            _cboxQSM = new CheckBox { Text = "Quest Sư Môn", Location = new Point(24, 3), AutoSize = true };
            var lblSMVong = new Label { Text = "SM:", Location = new Point(8, 28), AutoSize = true };
            _numSMSoVong = new NumericUpDown { Location = new Point(32, 25), Width = 42, Minimum = 0, Maximum = 100, Value = 60 };
            var lblSMVongUnit = new Label { Text = "vòng", Location = new Point(76, 28), AutoSize = true };
            _cboxSMTuMua = new CheckBox { Text = "Tự mua đồ", Checked = true, Location = new Point(110, 27), AutoSize = true };
            // Hủy Q bắt pet: tích = gặp Q bắt pet thì hủy Q (chờ 15 phút); không tích = đứng yên chờ tự làm
            _cboxSMBatThu = new CheckBox { Text = "Hủy Q bắt pet", Checked = false, Location = new Point(140, 3), AutoSize = true };
            _cboxSMHuy = new CheckBox { Text = "Hủy Q không làm được", Checked = true, Location = new Point(200, 27), AutoSize = true };
            p4.Controls.AddRange(new Control[] { _cboxQSM, lblSMVong, _numSMSoVong, lblSMVongUnit, _cboxSMTuMua, _cboxSMBatThu, _cboxSMHuy });

            // Hàng 5: Tàng Bảo Đồ (cao 48)
            var p5 = AddRowPanel(tab, ref y, false, 48);
            _cboxBTD = new CheckBox { Text = "Tàng Bảo Đồ", Location = new Point(24, 3), AutoSize = true };
            _cboxMoBTD = new CheckBox { Text = "Mở Bảo Tàng Đồ", Location = new Point(140, 3), AutoSize = true };
            var lblBTDVong = new Label { Text = "BTĐ:", Location = new Point(24, 28), AutoSize = true };
            _numBTDSoVong = new NumericUpDown { Location = new Point(56, 25), Width = 42, Minimum = 1, Maximum = 50, Value = 10 };
            var lblBTDVongUnit = new Label { Text = "vòng", Location = new Point(100, 28), AutoSize = true };
            // Giữ _cboxBTDMoBanDo ẩn để không lệch chỉ số ô lưu trong KL3DAuto.ini cũ; thay bằng nút "Sắp xếp BTĐ"
            _cboxBTDMoBanDo = new CheckBox { Text = "Mở BTĐ nhặt được", Checked = false, Visible = false, Location = new Point(140, 27), AutoSize = true };
            _btnBTDSapXep = new Button { Text = "Sắp xếp BTĐ", Location = new Point(140, 24), Size = new Size(96, 22), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(230, 244, 255) };
            _btnBTDSapXep.Click += (s, e) => TriggerSortBtd();
            p5.Controls.AddRange(new Control[] { _cboxBTD, _cboxMoBTD, lblBTDVong, _numBTDSoVong, lblBTDVongUnit, _cboxBTDMoBanDo, _btnBTDSapXep });

            // Hàng 6: Q1-Q3
            var p6 = AddRowPanel(tab, ref y, true);
            _cboxQ1 = new CheckBox { Text = "Q1", Location = new Point(24, 3), AutoSize = true };
            _cboxQ2 = new CheckBox { Text = "Q2", Location = new Point(70, 3), AutoSize = true };
            _cboxQ3 = new CheckBox { Text = "Q3", Location = new Point(116, 3), AutoSize = true };
            _cboxQ12Nhan = new CheckBox { Text = "Tự nhận Q", Checked = true, Location = new Point(172, 3), AutoSize = true };
            _cboxQ12Tra = new CheckBox { Text = "Tự trả Q", Checked = true, Location = new Point(268, 3), AutoSize = true };
            _numQ12SoVong = new NumericUpDown { Location = new Point(340, 1), Width = 40, Minimum = 1, Maximum = 10, Value = 5 };
            var lblQ12Vong = new Label { Text = "vòng", Location = new Point(383, 4), AutoSize = true };
            p6.Controls.AddRange(new Control[] { _cboxQ1, _cboxQ2, _cboxQ3, _cboxQ12Nhan, _cboxQ12Tra, _numQ12SoVong, lblQ12Vong });

            // Hàng 7: Q Bang hội (giữ cuối phần TRẮNG, _pnlQBDetail vẫn ở (2,55))
            BuildQBangUi(tab, ref y);

            // --- DEMO ---
            // Hàng 8: Linh Thú
            var p8 = AddRowPanel(tab, ref y, true);
            _cboxLinhThu = new CheckBox { Text = "Linh Thú (demo)", Location = new Point(24, 3), AutoSize = true };
            p8.Controls.Add(_cboxLinhThu);

            // --- VÀNG ---
            // Hàng 9
            var p9 = AddRowPanel(tab, ref y, false);
            _cboxNhatTuyet = new CheckBox { Text = "Nhặt tuyết", Location = new Point(24, 3), AutoSize = true };
            _cboxTanThu = new CheckBox { Text = "Q Tân Thủ", Location = new Point(120, 3), AutoSize = true };
            _cboxLuyenKim = new CheckBox { Text = "Luyện Kim", Location = new Point(216, 3), AutoSize = true };
            _cboxTuBaoBon = new CheckBox { Text = "Tụ Bảo Bồn", Location = new Point(312, 3), AutoSize = true };
            _cboxTrungAc = new CheckBox { Text = "Trừng Ác (demo)", Location = new Point(24, 3), AutoSize = true, Visible = false, Checked = false };
            p9.Controls.AddRange(new Control[] { _cboxNhatTuyet, _cboxTanThu, _cboxLuyenKim, _cboxTuBaoBon, _cboxTrungAc });

            // Hàng 10
            var p10 = AddRowPanel(tab, ref y, true);
            _cboxBachHoaDuyen = new CheckBox { Text = "Bách Hoa Duyên", Location = new Point(24, 3), AutoSize = true };
            _cboxTuDuongCon = new CheckBox { Text = "Tu Dưỡng Con", Location = new Point(150, 3), AutoSize = true };
            _cboxTangKinhCac = new CheckBox { Text = "Tàng Kinh Các", Location = new Point(268, 3), AutoSize = true };
            _cboxXayDung = new CheckBox { Text = "Xây Dựng", Location = new Point(140, 3), AutoSize = true, Visible = false, Checked = false };
            p10.Controls.AddRange(new Control[] { _cboxBachHoaDuyen, _cboxTuDuongCon, _cboxTangKinhCac, _cboxXayDung });

            // Hàng 11
            var p11 = AddRowPanel(tab, ref y, false);
            _cboxPHLM = new CheckBox { Text = "PHLM", Location = new Point(24, 3), AutoSize = true };
            _cboxCauPhuc = new CheckBox { Text = "Cầu Phúc", Location = new Point(120, 3), AutoSize = true };
            _cboxCauNguyen = new CheckBox { Text = "Cầu Nguyện", Location = new Point(216, 3), AutoSize = true };
            _cboxYTO = new CheckBox { Text = "YTO", Location = new Point(312, 3), AutoSize = true };
            p11.Controls.AddRange(new Control[] { _cboxPHLM, _cboxCauPhuc, _cboxCauNguyen, _cboxYTO });

            // Hàng 12
            var p12 = AddRowPanel(tab, ref y, true);
            _cboxDoatBaoRuong = new CheckBox { Text = "Đoạt Bảo Rương", Location = new Point(24, 3), AutoSize = true };
            _cboxPMP = new CheckBox { Text = "Phiêu Miễu Phong", Location = new Point(150, 3), AutoSize = true };
            _cboxLLTB = new CheckBox { Text = "LL Tầm Bảo", Location = new Point(290, 3), AutoSize = true };
            p12.Controls.AddRange(new Control[] { _cboxDoatBaoRuong, _cboxPMP, _cboxLLTB });

            // 06/12 (Sandy: "check các mục với các auto, mục nào chưa làm thì tham chiếu và tiêm"): đối chiếu GAutoFree
            // (NhiemVu* trong GAuto_Auto_None.exe) với Tiên nhân chỉ lộ của Kiếm Long. Mục không có NPC / scene vào được
            // trong thế giới chính thì khóa, tooltip ghi lý do (PHAN_TICH_NHIEM_VU.md, THAY_DOI 39).
            const string KHONG_NPC = "Chưa mở trên Kiếm Long: Tiên nhân chỉ lộ không có NPC / cổng vào trong thế giới chính.\n";
            var locked = new Dictionary<CheckBox, string>
            {
                { _cboxDatLich, "Đặt lịch: chưa làm (GAutoFree đặt lịch theo giờ cho PMP / Kỳ Cuộc...)." },
                { _cboxNVAutoPK, "Auto PK trong nhiệm vụ: chưa làm." },
                { _cboxNhatTuyet, "Nhặt tuyết: sự kiện mùa đông của GAutoFree, Kiếm Long chưa thấy NPC / vật phẩm." },
                { _cboxTanThu, "Q Tân Thủ (Lv28-40): chưa có trên bản Kiếm Long này." },
                { _cboxLuyenKim, "Luyện Kim (GAutoFree: Q bang, nộp nguyên liệu / điểm hành động): chưa biết NPC Luyện Kim trong thành bang Kiếm Long (scene 417 không có trong Tiên nhân chỉ lộ).\nCó Q Bang hội (8 chữ) ở cuối tab." },
                { _cboxTuBaoBon, KHONG_NPC + "GAutoFree: đào khoáng Tụ Bảo Bồn, đổi phỉ thúy." },
                { _cboxBachHoaDuyen, KHONG_NPC + "GAutoFree: hái hoa Thái Hồ / tìm đồ môn phái / đánh quái, đọc Q qua Alt+Q." },
                { _cboxTuDuongCon, KHONG_NPC + "GAutoFree: Q nuôi con (Tu Dưỡng Con)." },
                { _cboxTangKinhCac, KHONG_NPC + "GAutoFree: tổ đội tới bản đồ TKC, tìm \"Thiếu Lâm Vân Du Võ Tăng\" để vào, đánh Ác Tăng. Kiếm Long không có Võ Tăng;\nscene Tàng Kinh Các 183/185 là phó bản môn phái (Ác Hầu, Tâm Ma) = ô Ác Bá." },
                { _cboxPHLM, KHONG_NPC + "GAutoFree: tổ đội tới Phụng Hoàng Cổ Thành, tìm Mô Kim Hiệu Úy. Kiếm Long chỉ có tên scene 442/443." },
                { _cboxCauPhuc, "Cầu Phúc: chưa chạy được trên Kiếm Long (đang làm)." },
                { _cboxCauNguyen, KHONG_NPC + "GAutoFree: Cầu Nguyện có giới hạn lượt / ngày." },
                { _cboxDoatBaoRuong, KHONG_NPC + "GAutoFree: sự kiện rương ở nhiều bản đồ (Tây Hồ, Thạch Lâm, Kiếm Các...)." },
                { _cboxPMP, KHONG_NPC + "GAutoFree: tổ đội tập trung ở Lâu Lan, vào PMP (Lý Thu Thủy, Ô Lão Đại...). Lâu Lan của Kiếm Long (scene 186) là phó bản môn phái." },
                { _cboxLLTB, KHONG_NPC + "GAutoFree: Lâu Lan Tầm Bảo. NPC Tầm Bảo Hiệu Úy chỉ ở scene lạ \"Điền vực 1\", không nối vào." },
                { _cboxYTO, KHONG_NPC + "GAutoFree: chạy tới Thái Hồ vào Yến Tử Ổ, khinh công lên tàu, đánh Mộ Dung Phục. Kiếm Long có scene 37/69 nhưng không có cổng / NPC vào.\nPhần mua giờ / gia hạn bằng GG của GAutoFree không làm." },
            };
            foreach (var kv in locked)
            {
                Off(kv.Key, _toolTip, kv.Value);
            }
            _toolTip.SetToolTip(_cboxLinhThu, "(demo) Linh Thú (GAutoFree: vòng Dã Trư): Dã Trư ở Nha Môn (scene 112, 127,254) của Kiếm Long.\nNgoài Nha Môn: tới Thân Tình \"Người chỉ đạo Trân Thú\" (Đại Lý 256,127) bấm dòng nha môn / trân thú. Trong Nha Môn: auto đánh quanh Dã Trư, nhặt bọc.\nKhông vào được thì dừng và ghi các dòng hội thoại ra log.");
            _toolTip.SetToolTip(_cboxBTD, "Tàng Bảo Đồ (BTD-6): nhận Q Trừng hung đả đồ (229020) ở Ngô Giới (Tô Châu), mỗi vòng 1000 tiền,\nđi tới điểm dùng Trừng ác lệnh, giết quái, nhặt Bảo tàng đồ, về trả Q. Đủ số vòng thì dừng.");
            _toolTip.SetToolTip(_cboxMoBTD, "Mở Bảo Tàng Đồ (BTD-6): mở cố định từ trái qua phải, từ trên xuống dưới tay nải (ô 0 → cuối),\ntự đọc toạ độ (RAM + hội thoại _INFOAIM), xuống ngựa, đánh quái canh bảo, nhặt đồ, bỏ qua cổng kho báu (229021).");
            _toolTip.SetToolTip(_btnBTDSapXep, "Sắp xếp tất cả Bảo Tàng Đồ (30000000) trong tay nải theo thứ tự cụm 3 thành:\nLạc Dương → các map từ Lạc Dương → Tô Châu → các map từ Tô Châu → Đại Lý → các map từ Đại Lý.\nChỉ đổi chỗ giữa các ô đang chứa BTĐ (giữ nguyên vị trí các vật phẩm khác).");
            _toolTip.SetToolTip(_numBTDSoVong, "Số vòng Q Trừng hung đả đồ tại Ngô Giới (1–50, mặc định 10).");
            _toolTip.SetToolTip(lblBTDVong, "Số vòng Q Trừng hung đả đồ tại Ngô Giới (1–50, mặc định 10).");
            _toolTip.SetToolTip(lblBTDVongUnit, "Số vòng Q Trừng hung đả đồ tại Ngô Giới (1–50, mặc định 10).");
            _toolTip.SetToolTip(_cboxBTDMoBanDo, "Sau khi đủ số vòng Q Ngô Giới, tự động mở Bảo tàng đồ (30000000) đã nhặt được trong túi rồi mới dừng.");
            const string q12Tip = "Chỉ nhận/trả Q ở NPC Tô Châu. Không vào phó bản, không đánh. Chủ nhóm tự dẫn đội.";
            _toolTip.SetToolTip(_cboxQ1, "Q1 Tô Châu (Tiền Hoành Vũ 62,162): " + q12Tip);
            _toolTip.SetToolTip(_cboxQ2, "Q2 Tô Châu (Hoa Kiếm Vũ 251,108): " + q12Tip);
            _toolTip.SetToolTip(_cboxQ3, "Q3 Tô Châu (Tiền Hoành Vũ 62,162): " + q12Tip);
            _toolTip.SetToolTip(_cboxQ12Nhan, q12Tip);
            _toolTip.SetToolTip(_cboxQ12Tra, q12Tip);
            const string q12VongTip = "Số vòng mỗi Q mỗi ngày (server cho 10). Trả đủ số vòng thì tự bỏ tích ô Q đó.";
            _toolTip.SetToolTip(_numQ12SoVong, q12VongTip);
            _toolTip.SetToolTip(lblQ12Vong, q12VongTip);
            _toolTip.SetToolTip(_cboxKhoangDuoc, "Tuần tra các điểm khoáng/dược (bảng KhoangDuoc) trên bản đồ đã chọn.");
            _toolTip.SetToolTip(_cboxDungIm, "Chỉ đứng tại điểm khoáng/dược gần nhất, không tuần tra.");
            _toolTip.SetToolTip(_cboxTrongTrot, "Tự trồng trọt xen kẽ 2 NPC Người Rơm (bấm + để chọn cây & lấy tọa độ NPC 1, NPC 2).");
            _toolTip.SetToolTip(_cboxAcTac, "Ác Tặc (game mở 13h, 15h, 17h, 19h, 21h, 2h; Auto không xét giờ, tích là chạy): đi map đã chọn (hoặc ngẫu nhiên 3/4/6/7/8), tới (100,100), tìm \"Ác Tặc Tạo Phản\" (bỏ NPC bấm không vào) hoặc đi ngẫu nhiên điểm [MAP].\nTrong phó bản: xuống ngựa trước khi đánh trong 18 ô, boss chết (quái có danh hiệu, HP=0) chờ 12 s rồi lên ngựa chờ ra; 40 s không có quái sống thì đi điểm tiếp.\nNPC từ chối (hết lượt) hoặc 5 NPC liền không vào được thì tự bỏ tích riêng Ác Tặc (không ảnh hưởng Ác Bá).");
            _toolTip.SetToolTip(_cboAcTacMap, "Map đi Ác Tặc: 'Ngẫu nhiên' = bốc ngẫu nhiên trong Tung Sơn / Thái Hồ / Vô Lượng Sơn / Kiếm Các / Đôn Hoàng (không có Kính Hồ). Chọn map = đi thẳng map đó.");
            _toolTip.SetToolTip(_cboxAcBa, "Ác Bá (game mở 0h, 4h, 10h, 12h, 16h, 20h, 22h; Auto không xét giờ, tích là chạy): đi phái chọn trên GUI, hoặc theo danh sách tin hệ thống (mới nhất trước, xong lượt bỏ tin), hết tin về phái mình; tìm \"Giang hồ tà đạo\" (bỏ NPC bấm không vào).\nTrong phó bản: xuống ngựa trước khi đánh trong 18 ô, boss chết (tên \"Ác Bá\", HP=0) chờ 15 s rồi lên ngựa chờ ra; 40 s không có quái sống thì đi điểm tiếp.\nNPC từ chối (hết lượt) hoặc 5 NPC liền không vào được thì tự bỏ tích riêng Ác Bá (không ảnh hưởng Ác Tặc).");
            _toolTip.SetToolTip(_cboAcBaPhai, "Ác Bá đi phái nào: 'Theo tin hệ thống' = nghe tin Giang hồ tà đạo, chưa có tin thì về phái mình. Chọn phái = đi thẳng tới phái đó (dịch trạm) tìm Giang hồ tà đạo.");
            _toolTip.SetToolTip(_cboxQSM, "Quest Sư Môn (SM-02): nhận/trả tại NPC phái theo script ID, xử lý đủ 9 loại Q (tìm vật/mua đồ, đưa thư, dùng vật phẩm tại vùng,\nphó bản phái, bắt thú thử nghiệm, thu thập 5 món, khai quang, phó bản phái khác, diệt quái). Tự chờ 15 phút khi hủy Q hoặc game báo chờ.");
            _toolTip.SetToolTip(lblSMVong, "Mặc định 60 = tối đa 1 ngày (server). 0 = tới khi game báo hết lượt.");
            _toolTip.SetToolTip(_numSMSoVong, "Mặc định 60 = tối đa 1 ngày (server). 0 = tới khi game báo hết lượt.");
            _toolTip.SetToolTip(lblSMVongUnit, "Mặc định 60 = tối đa 1 ngày (server). 0 = tới khi game báo hết lượt.");
            _toolTip.SetToolTip(_cboxSMTuMua, "Q tìm vật (loại 1) có nơi bán trong sổ Q: tự tới NPC mở shop và mua 1 món (tắt thì hủy hoặc dừng).");
            _toolTip.SetToolTip(_cboxSMBatThu, "Xử lý Q Sư Môn bắt trân thú (loại 5): tích = gặp Q bắt pet thì tự hủy Q (chờ ~15 phút nhận Q mới).\nKhông tích = gặp Q bắt pet thì đứng yên không làm gì, chờ bạn tự bắt rồi auto tự trả Q.");
            _toolTip.SetToolTip(_cboxSMHuy, "Gặp Q không làm được (thiếu tiền, tắt tự mua, không thấy nơi mua/điểm giao, kẹt 3 lần...): tự hủy Q rồi chờ 15 phút nhận lại.");
            _toolTip.SetToolTip(_cboxKyCuoc, "Trân Long Kỳ Cuộc: tới Vương Tích Tân Lạc Dương (271,88), đánh và rảnh 20 s đi ±40 ô như iAuto; boss \"Viễn Cổ Kỳ Hồn\" chết (HP=0) chờ 20 s rồi mở bảng Tế Thánh (40,40) ra.\nRa ngoài tự quay lại NPC đi lượt tiếp; chỉ dừng khi NPC từ chối (hết lượt) hoặc 5 lần liền không vào được. Tích \"Siêu tốc\" để đi nhanh.");
            _toolTip.SetToolTip(_cboxKCSieuToc, "Kỳ Cuộc đi Siêu tốc (iAuto: Nhanh, dòng 90/112). Bỏ tích = Thường/Chậm (90/113), mặc định.");
            _toolTip.SetToolTip(_cboxTucCau, "Túc Cầu: tới Vu Thiên Thiên Tô Châu (187,147) bấm 'Hoành Tảo Mẫu Đơn Uyển', trong Mẫu Đơn Uyển chỉ đánh (không đi lang thang, như iAuto).\nRa ngoài tự quay lại Vu Thiên Thiên đi lượt tiếp; chỉ dừng khi NPC từ chối (hết lượt) hoặc 5 lần liền không vào được.");

            // Panel mở rộng Kỹ năng sống (Khai khoáng, Hái dược, Trồng trọt) theo GAuto/GAutoFree
            _pnlKnsDetail = new WheelScrollPanel
            {
                Location = new Point(2, 55),
                Size = new Size(418, 280),
                BackColor = Color.FromArgb(242, 249, 255),
                BorderStyle = BorderStyle.FixedSingle,
                Visible = false,
                AutoScroll = true
            };

            var grpKK = new GroupBox { Text = "Khai khoáng & Hái dược (GAuto)", Location = new Point(6, 4), Size = new Size(382, 74) };
            _cboxKhaiKhoang = new CheckBox { Text = "Khai khoáng", Location = new Point(10, 20), AutoSize = true };
            _cboxHaiDuoc = new CheckBox { Text = "Hái dược", Location = new Point(112, 20), AutoSize = true };
            var btnResetKd = new Button { Text = "Reset điểm", Location = new Point(292, 16), Size = new Size(80, 22), BackColor = Color.FromArgb(255, 224, 178), FlatStyle = FlatStyle.Flat };
            btnResetKd.Click += (s, e) => { ExecSafeLua("if ModKyNangSong and ModKyNangSong.ResetKhoangDuoc then ModKyNangSong.ResetKhoangDuoc() end"); LogT("Kỹ năng sống: đã Reset vòng tuần tra Khoáng/Dược."); };
            var lblKdMap = new Label { Text = "Bản đồ:", Location = new Point(10, 47), AutoSize = true };
            _cboKhoangDuocMaps = new ComboBox { Location = new Point(56, 44), Width = 170, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboKhoangDuocMaps.Items.AddRange(new object[]
            {
                "-1 - Theo Tab Tổng hợp / Hiện tại",
                "0 - Lạc Dương", "3 - Tung Sơn", "4 - Thái Hồ", "5 - Kính Hồ", "6 - Vô Lượng Sơn",
                "7 - Kiếm Các", "8 - Đôn Hoàng", "9 - Thiếu Lâm Tự", "10 - Cái Bang Tổng Đà",
                "11 - Quang Minh Điện", "12 - Võ Đang Sơn", "13 - Thiên Long Tự", "14 - Lăng Ba Động",
                "15 - Nga Mi Sơn", "16 - Tinh Túc Hải", "17 - Thiên Sơn", "18 - Nhạn Nam",
                "19 - Nhạn Bắc", "20 - Thảo Nguyên", "24 - Nhĩ Hải", "25 - Thương Sơn",
                "26 - Thạch Lâm", "30 - Tây Hồ", "31 - Long Tuyền", "32 - Võ Di",
                "158 - Thánh Thú Sơn", "188 - Ngân Ngai Tuyết Nguyên", "195 - Mộ Dung Sơn Trang",
                "423 - Hỏa Diệm Sơn", "424 - Cao Xương", "443 - Phụng Hoàng Bình Nguyên", "495 - Đường Gia Bảo"
            });
            _cboKhoangDuocMaps.SelectedIndex = 0;
            // Bộ lọc dược như GAutoFree (cboLocDuoc): chỉ hái đúng 1 loại dược theo mã bọc.
            _cboKDLocDuoc = new ComboBox { Location = new Point(190, 17), Width = 98, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboKDLocDuoc.Items.AddRange(new object[] { "0 - Mọi dược", "118 - Quế Tâm", "117 - Đương Qui", "119 - Hương Phụ", "112 - Thương Thuật" });
            _cboKDLocDuoc.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboKDLocDuoc, "Lọc dược khi Hái dược (GAutoFree). Cần Core.dll mới để thọc bọc.");
            grpKK.Controls.AddRange(new Control[] { _cboxKhaiKhoang, _cboxHaiDuoc, btnResetKd, lblKdMap, _cboKhoangDuocMaps, _cboKDLocDuoc });
            // Thú cưỡi (thêm vào CUỐI nhóm để không lệch thứ tự ô của .ini kiểu cũ)
            _cboxKDNgua = new CheckBox { Text = "Ngựa khi xa >", Checked = true, Location = new Point(232, 46), AutoSize = true };
            _numKDNguaDist = new NumericUpDown { Location = new Point(330, 44), Width = 42, Minimum = 8, Maximum = 200, Value = 25 };
            _toolTip.SetToolTip(_cboxKDNgua, "Bọc / điểm tuần tra kế tiếp xa hơn số ô này thì gọi thú cưỡi (kỹ năng Triệu Hồi Thú Cưỡi) rồi mới chạy; gần thì đi bộ. Tới cạnh bọc tự xuống ngựa. (Thương nhân không dùng ngựa.)");
            _toolTip.SetToolTip(_numKDNguaDist, "Khoảng cách (ô) để gọi ngựa. Gọi ngựa mất ~2,5 giây, ngựa nhanh hơn đi bộ ~1,7 lần nên dưới ~25 ô đi bộ nhanh hơn.");
            grpKK.Controls.AddRange(new Control[] { _cboxKDNgua, _numKDNguaDist });

            var grpTT = new GroupBox { Text = "Trồng trọt (2 NPC Người Rơm)", Location = new Point(6, 82), Size = new Size(382, 162) };
            var lblTtMap = new Label { Text = "Thành:", Location = new Point(8, 22), AutoSize = true };
            _cboTTMap = new ComboBox { Location = new Point(50, 18), Width = 128, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboTTMap.Items.AddRange(new object[] { "-1 - Hiện tại", "0 - Lạc Dương", "1 - Tô Châu", "2 - Đại Lý", "186 - Lâu Lan", "420 - Thúc Hà Cổ Trấn", "480 - Phụng Minh Trấn" });
            _cboTTMap.SelectedIndex = 0;

            var lblTtPlant = new Label { Text = "Cây:", Location = new Point(184, 22), AutoSize = true };
            _cboTTPlant = new ComboBox { Location = new Point(216, 18), Width = 158, DropDownStyle = ComboBoxStyle.DropDownList };
            // Cấp kỹ năng Trồng trọt cần cho từng cây: bảng TrongTrot (Name, Cap, Som, Muon) trong TLBB.db của GAuto/GAutoFree
            // (cùng bảng với lua/gauto_specs_data.lua). Ô chỉ hiện "Tên (Cấp N)"; cấu hình vẫn lưu và gửi Lua đúng tên cây.
            foreach (var cp in TTCrops) _cboTTPlant.Items.Add(new CropItem(cp.Key, cp.Value));
            _cboTTPlant.SelectedIndex = 0;

            _rdioTTSom = new RadioButton { Text = "Sớm (~5p)", Checked = true, Location = new Point(10, 48), AutoSize = true };
            _rdioTTMuon = new RadioButton { Text = "Muộn (~70p)", Location = new Point(98, 48), AutoSize = true };
            _cboxTTThuHoach = new CheckBox { Text = "Thu hoạch khi chín", Checked = true, Location = new Point(196, 48), AutoSize = true };
            var btnResetTt = new Button { Text = "Reset", Location = new Point(324, 45), Size = new Size(50, 22), BackColor = Color.FromArgb(255, 224, 178), FlatStyle = FlatStyle.Flat };
            btnResetTt.Click += (s, e) => { ExecSafeLua("if ModKyNangSong and ModKyNangSong.ResetTrongTrot then ModKyNangSong.ResetTrongTrot() end"); LogT("Trồng trọt: đã reset trạng thái 2 NPC."); };

            var lblNpc1 = new Label { Text = "NPC 1:", Location = new Point(8, 80), AutoSize = true };
            _txtTTNpc1Name = new TextBox { Location = new Point(52, 76), Width = 128, BackColor = Color.FromArgb(215, 232, 248) };
            _numTTNpc1X = new NumericUpDown { Location = new Point(186, 76), Width = 54, Maximum = 1024, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            _numTTNpc1Y = new NumericUpDown { Location = new Point(244, 76), Width = 54, Maximum = 1024, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            var btnLayNpc1 = new Button { Text = "Lấy 1", Location = new Point(304, 75), Size = new Size(70, 22), BackColor = Color.FromArgb(200, 230, 201), FlatStyle = FlatStyle.Flat };
            btnLayNpc1.Click += (s, e) => FetchTrongTrotNpc(1);

            var lblNpc2 = new Label { Text = "NPC 2:", Location = new Point(8, 112), AutoSize = true };
            _txtTTNpc2Name = new TextBox { Location = new Point(52, 108), Width = 128, BackColor = Color.FromArgb(215, 232, 248) };
            _numTTNpc2X = new NumericUpDown { Location = new Point(186, 108), Width = 54, Maximum = 1024, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            _numTTNpc2Y = new NumericUpDown { Location = new Point(244, 108), Width = 54, Maximum = 1024, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            var btnLayNpc2 = new Button { Text = "Lấy 2", Location = new Point(304, 107), Size = new Size(70, 22), BackColor = Color.FromArgb(200, 230, 201), FlatStyle = FlatStyle.Flat };
            btnLayNpc2.Click += (s, e) => FetchTrongTrotNpc(2);

            var lblTtHint = new Label { Text = "Chọn mục tiêu Người Rơm trong game rồi bấm Lấy 1 / Lấy 2.", Location = new Point(8, 138), AutoSize = true, ForeColor = Color.DimGray };
            grpTT.Controls.AddRange(new Control[]
            {
                lblTtMap, _cboTTMap, lblTtPlant, _cboTTPlant,
                _rdioTTSom, _rdioTTMuon, _cboxTTThuHoach, btnResetTt,
                lblNpc1, _txtTTNpc1Name, _numTTNpc1X, _numTTNpc1Y, btnLayNpc1,
                lblNpc2, _txtTTNpc2Name, _numTTNpc2X, _numTTNpc2Y, btnLayNpc2,
                lblTtHint
            });

            LoadCheDuocRecipes();
            var grpCD = new GroupBox { Text = "Chế Dược", Location = new Point(6, 248), Size = new Size(382, 138) };
            var lblCdNghe = new Label { Text = "Nghề:", Location = new Point(8, 22), AutoSize = true };
            _cboCDNghe = new ComboBox { Location = new Point(50, 18), Width = 224, DropDownStyle = ComboBoxStyle.DropDownList };
            foreach (var ab in _cdAbilities) _cboCDNghe.Items.Add(ab.Value);
            if (_cboCDNghe.Items.Count > 0) _cboCDNghe.SelectedIndex = 0;

            var lblCdItem = new Label { Text = "Vật phẩm:", Location = new Point(8, 48), AutoSize = true };
            _cboCDItem = new ComboBox { Location = new Point(66, 44), Width = 208, DropDownWidth = 280, DropDownStyle = ComboBoxStyle.DropDownList };
            var lblCdSl = new Label { Text = "SL:", Location = new Point(278, 48), AutoSize = true };
            _numCDCount = new NumericUpDown { Location = new Point(300, 44), Width = 74, Minimum = 0, Maximum = 99999, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            _toolTip.SetToolTip(_numCDCount, "Số lượng cần chế (0 = chế tới khi hết nguyên liệu hoặc hoạt lực).");

            var lblCdLo = new Label { Text = "Lò:", Location = new Point(8, 76), AutoSize = true };
            _cboCDLoMap = new ComboBox { Location = new Point(36, 72), Width = 126, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboCDLoMap.Items.AddRange(new object[] { "-1 - Hiện tại", "0 - Lạc Dương", "1 - Tô Châu", "2 - Đại Lý", "186 - Lâu Lan", "420 - Thúc Hà Cổ Trấn", "480 - Phụng Minh Trấn" });
            _cboCDLoMap.SelectedIndex = 0;
            _numCDLoX = new NumericUpDown { Location = new Point(166, 72), Width = 52, Maximum = 1024, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            _numCDLoY = new NumericUpDown { Location = new Point(222, 72), Width = 52, Maximum = 1024, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            _btnCDLayLo = new Button { Text = "Lấy lò", Location = new Point(280, 71), Size = new Size(94, 22), BackColor = Color.FromArgb(200, 230, 201), FlatStyle = FlatStyle.Flat };
            _btnCDLayLo.Click += (s, e) => FetchCheDuocLo();
            _toolTip.SetToolTip(_btnCDLayLo, "Đứng cạnh lò luyện đan trong game rồi bấm để lưu bản đồ, tọa độ và chữ ký lò (chỉ cần cho nghề Chế Dược).");

            var btnDocCD = new Button { Text = "Đọc từ game", Location = new Point(280, 17), Size = new Size(94, 22), BackColor = Color.FromArgb(225, 240, 255), FlatStyle = FlatStyle.Flat };
            btnDocCD.Click += (s, e) => FetchCheDuocLearned();
            _toolTip.SetToolTip(btnDocCD, "Đọc các công thức nhân vật đã học từ game và đánh dấu ✓ trước tên (không đổi lựa chọn hiện tại).");

            var lblCdHint = new Label { Text = "SL = 0: tới hết NL/HL. Chế Dược: đứng cạnh lò rồi bấm Lấy lò.", Location = new Point(8, 102), Size = new Size(366, 28), ForeColor = Color.DimGray };
            grpCD.Controls.AddRange(new Control[]
            {
                lblCdNghe, _cboCDNghe, lblCdItem, _cboCDItem, lblCdSl, _numCDCount,
                lblCdLo, _cboCDLoMap, _numCDLoX, _numCDLoY, _btnCDLayLo, btnDocCD, lblCdHint
            });
            _cboCDNghe.SelectedIndexChanged += (s, e) =>
            {
                if (_suppressCdUi) return;
                PopulateCheDuocItemsForSelectedAbility(ActiveAccount, 0);
                UpdateCheDuocLoEnabled();
            };
            PopulateCheDuocItemsForSelectedAbility(null, 0);
            UpdateCheDuocLoEnabled();

            var btnCloseKns = new Button { Text = "Đóng cài đặt K.N.Sống", Location = new Point(246, 392), Size = new Size(142, 24), BackColor = Color.FromArgb(225, 240, 255), FlatStyle = FlatStyle.Flat };
            btnCloseKns.Click += (s, e) => { _pnlKnsDetail.Visible = false; btnKnsExpand.Text = "+"; };
            btnKnsExpand.Click += (s, e) =>
            {
                _pnlKnsDetail.Visible = !_pnlKnsDetail.Visible;
                if (_pnlKnsDetail.Visible)
                {
                    if (_pnlQBDetail != null) _pnlQBDetail.Visible = false;
                    int hMax = tab.ClientSize.Height - _pnlKnsDetail.Top - 4;
                    if (hMax > 100) _pnlKnsDetail.Height = Math.Min(280, hMax);
                    _pnlKnsDetail.AutoScrollMinSize = new Size(0, 424);
                    _pnlKnsDetail.AutoScrollPosition = new Point(0, 0);
                    _pnlKnsDetail.BringToFront();
                }
                btnKnsExpand.Text = _pnlKnsDetail.Visible ? "-" : "+";
            };
            var btnDoBoc = new Button { Text = "Dò bọc quanh đây", Location = new Point(6, 392), Size = new Size(120, 24), BackColor = Color.FromArgb(255, 243, 205), FlatStyle = FlatStyle.Flat };
            _toolTip.SetToolTip(btnDoBoc, "In ra log danh sách bọc khoáng/dược/nông sản quanh nhân vật (đọc từ bộ nhớ game qua Core.dll).");
            btnDoBoc.Click += (s, e) => DiagTrippers();
            _pnlKnsDetail.Controls.AddRange(new Control[] { grpKK, grpTT, btnCloseKns, btnDoBoc, grpCD });
            tab.Controls.Add(_pnlKnsDetail);

            // SEQ-01 (B1, B3): thêm vào CUỐI tab Nhiệm vụ (quy tắc 5: không lệch thứ tự ô .ini cũ)
            _cboxSeqOn = new CheckBox
            {
                Text = "Chạy tuần tự",
                Checked = false,
                Location = new Point(225, 6),
                AutoSize = true,
                ForeColor = Color.DarkBlue,
                Font = new Font("Tahoma", 8.25f, FontStyle.Bold)
            };
            _btnSeqOrder = new Button
            {
                Text = "Thứ tự chạy...",
                Location = new Point(332, 3),
                Size = new Size(88, 22),
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.FromArgb(225, 240, 255)
            };
            _btnSeqOrder.Click += (s, e) => ShowSeqOrderForm();
            _txtSeqOrder = new TextBox { Visible = false, Text = string.Join(",", SeqDefaultOrder) };
            _toolTip.SetToolTip(_cboxSeqOn, "Chạy tuần tự từng nhiệm vụ theo bảng thứ tự của nhân vật này.\nGiữ một việc tới khi xong/tắt rồi mới sang việc kế; việc nền (Kỹ năng sống, Cầu Phúc) luôn chạy sau cùng.\nTắt (mặc định): chạy theo ưu tiên cũ.");
            _toolTip.SetToolTip(_btnSeqOrder, "Mở bảng xếp thứ tự và xem trạng thái các nhiệm vụ của nhân vật đang chọn.");
            tab.Controls.AddRange(new Control[] { _cboxSeqOn, _btnSeqOrder, _txtSeqOrder });

            return tab;
        }

        private static readonly string[] QBChuIds = { "XayDung", "NghienCuu", "KhuyechTruong", "ThuongNghiep", "CongTrinh", "KyThuat", "PhatTrien", "QuocPhong" };
        private static readonly string[] QBChuText = { "Nha - Xây Dựng", "Nha - Nghiên Cứu", "Trường - Khuếch Trương", "Thương - Thương Nghiệp", "Công - Công Trình", "Thư - Kỹ Thuật", "Lật - Phát Triển", "Binh - Quốc Phòng" };

        private void BuildQBangUi(TabPage tab, ref int y)
        {
            _cboxQBang = AddQuestRow(tab, ref y, false, "Q Bang hội", 24);
            _cboxQBang.ForeColor = Color.DarkGreen;
            _toolTip.SetToolTip(_cboxQBang, "Nhiệm vụ Bang hội theo 8 chữ, làm từng Q theo iAuto (QB-2): vào thành bang qua NPC bang ở Lạc Dương / Tô Châu / Đại Lý,\n" +
                "nhận - làm - trả từng chữ đã chọn (bấm + để chọn chữ). Đánh quái dùng cấu hình đánh hiện tại. Chết / hết lượt thì tự bỏ tích.\n" +
                "1 nhân vật 1 lúc, cài riêng từng nhân vật, đi một mình. Toạ độ NPC & lời thoại lấy theo iAuto (TLBB) nên có thể lệch trên Kiếm Long.");
            var btnQBExpand = new Button { Text = "+", Location = new Point(396, 2), Size = new Size(20, 18), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(200, 230, 201), Font = new Font("Tahoma", 7.5f, FontStyle.Bold) };
            _cboxQBang.Parent.Controls.Add(btnQBExpand);
            _toolTip.SetToolTip(btnQBExpand, "Mở rộng / đóng cài đặt Q Bang hội (chọn chữ).");

            // 08/12 (Sandy: mở rộng Q bang không lăn chuột xuống được): khung nhận focus khi rê chuột vào để con lăn cuộn
            // khung (trước đó con lăn đi vào ô đang focus ở chỗ khác), và chiều cao co theo tab để thanh cuộn không bị cắt.
            _pnlQBDetail = new WheelScrollPanel { Location = new Point(2, 55), Size = new Size(418, 280), BackColor = Color.FromArgb(242, 255, 242), BorderStyle = BorderStyle.FixedSingle, Visible = false, AutoScroll = true };
            // Danh sách chữ như menu "Q Bang" của iAuto: tick chữ cần làm, ▲▼ đổi thứ tự chạy (chữ trên làm trước, hết lượt thì sang chữ dưới).
            var grp = new GroupBox { Text = "Q Bang hội - chọn chữ, thứ tự chạy (theo iAuto)", Location = new Point(6, 4), Size = new Size(384, 22 + QBChuIds.Length * 23) };
            _cboxQBChu = new CheckBox[QBChuIds.Length];
            for (int i = 0; i < QBChuIds.Length; i++)
            {
                _cboxQBChu[i] = new CheckBox { Text = QBChuText[i], Checked = true, Location = new Point(10, 18 + i * 23), Size = new Size(230, 20), Tag = QBChuIds[i] };
                _toolTip.SetToolTip(_cboxQBChu[i], "Làm chữ " + QBChuText[i] + " (theo iAuto). Thứ tự: chữ ở trên làm trước; nhận hụt 2 lần (hết lượt) thì sang chữ dưới.");
                grp.Controls.Add(_cboxQBChu[i]);
            }
            for (int i = 0; i < QBChuIds.Length; i++)
            {
                var cb = _cboxQBChu[i];
                var up = new Button { Text = "▲", Size = new Size(26, 20), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7f), Tag = cb };
                var dn = new Button { Text = "▼", Size = new Size(26, 20), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7f), Tag = cb };
                up.Click += (s, e) => MoveQBChu((CheckBox)((Control)s).Tag, -1);
                dn.Click += (s, e) => MoveQBChu((CheckBox)((Control)s).Tag, +1);
                grp.Controls.Add(up);
                grp.Controls.Add(dn);
                cb.LocationChanged += (s, e) => { up.Location = new Point(300, cb.Top); dn.Location = new Point(328, cb.Top); };
                up.Location = new Point(300, cb.Top);
                dn.Location = new Point(328, cb.Top);
            }
            int yb = grp.Bottom + 4;
            _cboxQBHuy600032 = new CheckBox { Text = "Hủy Q Binh Môn Phái (600032)", Location = new Point(8, yb), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBHuy600032, "Như iAuto: gặp Q Quốc Phòng 600032 thì hủy để nhận Q khác (hủy luôn Q thất bại).");
            var lblCity = new Label { Text = "Scene thành bang (-1 = tự học):", Location = new Point(8, yb + 148), AutoSize = true };
            _numQBCityScene = new NumericUpDown { Location = new Point(196, yb + 145), Width = 60, Minimum = -1, Maximum = 9999, Value = -1, BackColor = Color.FromArgb(215, 232, 248) };
            _toolTip.SetToolTip(_numQBCityScene, "-1: tự ghi nhớ scene sau khi bấm \"Vào thành\" ở NPC bang (và chấp nhận dải 501-545 như iAuto).\nĐiền số nếu thành bang Kiếm Long khác.");
            var lblHint = new Label
            {
                Text = "Toạ độ NPC, scene phó bản Q lấy theo iAuto (TLBB): có thể lệch trên Kiếm Long.\nXem log \"Q bang: ...\" để biết đang ở bước nào.",
                Location = new Point(8, yb + 172), Size = new Size(366, 30), ForeColor = Color.DimGray
            };
            int yBtn = yb + 206;
            var btnScan = new Button { Text = "Xem Q bang", Location = new Point(6, yBtn), Size = new Size(90, 24), BackColor = Color.FromArgb(255, 243, 205), FlatStyle = FlatStyle.Flat };
            btnScan.Click += (s, e) =>
            {
                var acc = ActiveAccount;
                if (acc == null || !acc.Mem.IsCoreInjected()) { AppendLog("Q bang: chưa gắn kết game."); return; }
                EnsureAutoLuaLoaded(acc);
                string r = acc.Mem.QueryLua("if ModQBang and ModQBang.Scan then local ok, v = pcall(ModQBang.Scan) __KL3D_OUT = tostring(v) end");
                AppendLog("[" + acc.CharName + "] Q bang: " + (string.IsNullOrEmpty(r) ? "(không đọc được)" : r));
            };
            _toolTip.SetToolTip(btnScan, "In ra log Q bang đang giữ trong sổ nhiệm vụ (khớp chữ nào, toạ độ mục tiêu, thứ tự chạy). Không thao tác gì.");
            var btnReset = new Button { Text = "Reset", Location = new Point(100, yBtn), Size = new Size(60, 24), BackColor = Color.FromArgb(255, 224, 178), FlatStyle = FlatStyle.Flat };
            btnReset.Click += (s, e) => { ExecSafeLua("if ModQBang and ModQBang.Reset then ModQBang.Reset() end"); LogT("Q bang: đã xoá trạng thái (lượt, thành bang đã học)."); };
            var btnClose = new Button { Text = "Đóng cài đặt Q Bang", Location = new Point(230, yBtn), Size = new Size(142, 24), BackColor = Color.FromArgb(225, 240, 255), FlatStyle = FlatStyle.Flat };
            btnClose.Click += (s, e) => { _pnlQBDetail.Visible = false; btnQBExpand.Text = "+"; };
            btnQBExpand.Click += (s, e) =>
            {
                _pnlQBDetail.Visible = !_pnlQBDetail.Visible;
                if (_pnlQBDetail.Visible)
                {
                    if (_pnlKnsDetail != null) _pnlKnsDetail.Visible = false;
                    int hMax = tab.ClientSize.Height - _pnlQBDetail.Top - 4;
                    if (hMax > 100) _pnlQBDetail.Height = Math.Min(280, hMax);
                    _pnlQBDetail.AutoScrollMinSize = new Size(0, yBtn + 34);
                    _pnlQBDetail.BringToFront();
                    _pnlQBDetail.AutoScrollPosition = new Point(0, 0);
                }
                btnQBExpand.Text = _pnlQBDetail.Visible ? "-" : "+";
            };
            _pnlQBDetail.Controls.AddRange(new Control[] { grp, _cboxQBHuy600032, lblCity, _numQBCityScene, lblHint, btnScan, btnReset, btnClose });
            // Ô mới thêm vào CUỐI khung (quy tắc 5: không lệch thứ tự ô của .ini kiểu cũ)
            _cboxQBHuyNguyenLieu = new CheckBox { Text = "Hủy Q Bang Nguyên Liệu (Tìm / Đáp đúng)", Location = new Point(8, yb + 24), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBHuyNguyenLieu, "Có sẵn món trong túi thì trả Q, không thì huỷ mọi Q \"Tìm...\" / \"Đáp đúng...\" thay vì mua, hái hay trả lời; huỷ làm số vòng của chữ đó về 0.");
            _cboxQBTuMua = new CheckBox { Text = "Tự mua đồ Q (Thương hội, Hà Sinh Tài) như iAuto", Checked = true, Location = new Point(8, yb + 48), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBTuMua, "Như iAuto: Q cần đồ thì tự mua - Thương hội (lật 11 trang tìm món có tên trong Q) hoặc Hà Sinh Tài (món #Y..#). TỐN TIỀN.\nBỏ tích: gặp Q mua đồ thì dừng để làm tay.");
            _txtQBOrder = new TextBox { Visible = false, Text = string.Join(",", QBChuIds) };
            _txtQBOrder.TextChanged += (s, e) => LayoutQBChu();
            _pnlQBDetail.Controls.AddRange(new Control[] { _cboxQBHuyNguyenLieu, _cboxQBTuMua, _txtQBOrder });
            // 4 tùy chọn di chuyển Q bang — thêm vào CUỐI _pnlQBDetail (quy tắc 5)
            _cboxQBDichTram = new CheckBox { Text = "Dịch trạm 3 thành", Checked = true, Location = new Point(8, yb + 72), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBDichTram, "Dùng NPC dịch trạm Lạc Dương (Ngô Đức Xương), Tô Châu (Lý Thừa Phong), Đại Lý (Thôi Phùng Cửu) để rút ngắn đường. Tự tắt khi đang chạy Thương nhân.");
            _cboxQBLuonCuoi = new CheckBox { Text = "Luôn cưỡi ngựa (>8 ô)", Checked = true, Location = new Point(196, yb + 72), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBLuonCuoi, "Tự lên ngựa khi chạy Q bang xa hơn 8 ô; tự xuống ngựa khi đánh quái. Bỏ tích để đi bộ.");
            _cboxQBDungPhu = new CheckBox { Text = "Dùng phù dịch chuyển", Checked = true, Location = new Point(8, yb + 96), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBDungPhu, "Dùng phù dịch chuyển trong túi (nếu đã cấu hình bảng GAutoAdapter.PHU) khi rút ngắn ít nhất 2 chặng.");
            _cboxQBXaPhu = new CheckBox { Text = "Dùng Xa phu (tốn tiền)", Checked = false, Location = new Point(196, yb + 96), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBXaPhu, "Cho phép nói chuyện với Xa phu đi map xa (tốn bạc). Mặc định tắt.");
            _pnlQBDetail.Controls.AddRange(new Control[] { _cboxQBDichTram, _cboxQBDungPhu, _cboxQBXaPhu, _cboxQBLuonCuoi });
            // QB-17: ô Tự hái / đào nguyên liệu Q bang — thêm vào CUỐI _pnlQBDetail bằng Add (giữ thứ tự ô .ini cũ)
            _cboxQBTuHai = new CheckBox { Text = "Tự hái / đào nguyên liệu Q bang (khi đủ kỹ năng)", Checked = false, Location = new Point(8, yb + 120), AutoSize = true };
            _toolTip.SetToolTip(_cboxQBTuHai, "Đủ kỹ năng thì tự tới bãi hái thuốc / đào khoáng; không đủ thì giữ Q, báo tên món và làm chữ khác; món nấu ăn, trồng trọt vẫn làm tay.");
            _pnlQBDetail.Controls.Add(_cboxQBTuHai);
            tab.Controls.Add(_pnlQBDetail);
        }

        private CheckBox AddQuestRow(TabPage tab, ref int y, bool grayBg, string t1, int x1)
        {
            var p = new Panel { Location = new Point(2, y), Size = new Size(420, 24), BackColor = grayBg ? Color.FromArgb(200, 200, 200) : SystemColors.Control };
            var c1 = new CheckBox { Text = t1, Location = new Point(x1, 3), AutoSize = true };
            p.Controls.Add(c1);
            tab.Controls.Add(p);
            y += 25;
            return c1;
        }

        // 06/12 (Sandy: "Check lại tiện ích, cần giống với GAutoFree"): tab Tiện ích dựng lại theo tabTienIch của
        // GAutoFree 2.4.3.8 (đọc IL + resources, không chạy exe): 6 khung thu gọn được, cùng tên, thứ tự, chữ, vị trí:
        //   [Tự rao chat] - Tùy chọn - Tốc độ train - Về thành - Hỗ trợ tổ đội - Sau khi chết.
        // Ô chưa làm được trên Kiếm Long: khoá + tooltip lý do (biến cục bộ => không lưu vào .ini).
        // Bỏ: "Quảng bá GAuto" (quảng cáo của GAutoFree), "VIP PM" / "Support" (GAutoFree cũng ẩn).
        // Thêm khung "Khác (LinhNXAuto)" ở cuối: thư mục game, đồng bộ AutoLua, bảng mã (GAutoFree không có).
        private readonly List<GroupBox> _tiGroups = new List<GroupBox>();
        private readonly Dictionary<GroupBox, int> _tiGroupH = new Dictionary<GroupBox, int>();
        private readonly Dictionary<GroupBox, bool> _tiGroupOpen = new Dictionary<GroupBox, bool>();
        private readonly Dictionary<GroupBox, Button> _tiGroupBtn = new Dictionary<GroupBox, Button>();
        private TabPage _tabTienIch;
        private DateTime? _shutdownAt;
        private Button _btnShutdown;

        private GroupBox TiGroup(string title, int openH, bool collapsible, bool open)
        {
            var g = new GroupBox { Text = (collapsible ? "      " : "") + title, Width = 398, Height = open ? openH : 22 };
            _tiGroups.Add(g); _tiGroupH[g] = openH; _tiGroupOpen[g] = open || !collapsible;
            if (collapsible)
            {
                var b = new Button { Text = open ? "-" : "+", Location = new Point(4, 0), Size = new Size(18, 18), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7f, FontStyle.Bold), Padding = Padding.Empty };
                b.FlatAppearance.BorderSize = 1;
                b.Click += (s, e) => { _tiGroupOpen[g] = !_tiGroupOpen[g]; b.Text = _tiGroupOpen[g] ? "-" : "+"; TiRelayout(); };
                g.Controls.Add(b);
                _tiGroupBtn[g] = b;
            }
            return g;
        }

        private void TiRelayout()
        {
            if (_tabTienIch != null) _tabTienIch.SuspendLayout();
            int scrollY = (_tabTienIch != null) ? _tabTienIch.AutoScrollPosition.Y : 0;
            int y = 4;
            foreach (var g in _tiGroups)
            {
                bool isOpen = _tiGroupOpen[g];
                Button toggleBtn;
                _tiGroupBtn.TryGetValue(g, out toggleBtn);
                g.Location = new Point(4, y + scrollY);
                g.Height = isOpen ? _tiGroupH[g] : 22;
                foreach (Control c in g.Controls)
                {
                    if (c == toggleBtn || c == _cboxAutoChat || c == _lblNextChat) continue;
                    c.Visible = isOpen;
                }
                y += g.Height + 3;
            }
            if (_tabTienIch != null)
            {
                _tabTienIch.AutoScrollMinSize = new Size(0, y + 6);
                _tabTienIch.ResumeLayout(true);
            }
        }

        private static readonly Color PendingTextColor = Color.FromArgb(195, 135, 0);

        private static Control Off(Control c, ToolTip tt, string why)
        {
            c.ForeColor = PendingTextColor;
            var cb = c as CheckBox;
            if (cb != null)
            {
                cb.AutoCheck = false;
                cb.Checked = false;
            }
            else if (c is TextBox)
            {
                ((TextBox)c).ReadOnly = true;
            }
            else if (c is NumericUpDown)
            {
                var n = (NumericUpDown)c;
                n.ReadOnly = true;
                n.InterceptArrowKeys = false;
                n.Increment = 0;
            }
            if (tt != null && !string.IsNullOrEmpty(why)) tt.SetToolTip(c, why);
            return c;
        }

        private TabPage BuildTabThoiTrang()
        {
            var tab = new TabPage("Thời trang") { BackColor = Color.FromArgb(243, 229, 245) };
            var grp = new GroupBox { Text = "Mặc thử Thời trang 3D trong game (Nam / Nữ)", Location = new Point(4, 4), Size = new Size(418, 334) };

            var txtSearch = new TextBox { Location = new Point(8, 20), Size = new Size(210, 22) };
            var lblHint = new Label { Text = "Tìm tên / ID...", Location = new Point(224, 23), AutoSize = true, ForeColor = Color.DimGray };

            var rdNu = new RadioButton { Text = "Nữ (0)", Location = new Point(8, 48), AutoSize = true, Checked = true };
            var rdNam = new RadioButton { Text = "Nam (1)", Location = new Point(78, 48), AutoSize = true };
            var rdChar = new RadioButton { Text = "Theo NV", Location = new Point(156, 48), AutoSize = true };

            var btnPreview = new Button { Text = "Mặc thử 3D", Location = new Point(236, 44), Size = new Size(88, 26), BackColor = Color.LightGreen, FlatStyle = FlatStyle.Flat };
            var btnClose = new Button { Text = "Đóng", Location = new Point(328, 44), Size = new Size(80, 26), BackColor = Color.MistyRose, FlatStyle = FlatStyle.Flat };

            var lst = new ListBox { Location = new Point(8, 76), Size = new Size(400, 212) };
            var btnCaptureOne = new Button { Text = "Chụp 1 bộ (Nam + Nữ)", Location = new Point(8, 294), Size = new Size(140, 28), BackColor = Color.FromArgb(225, 245, 254), FlatStyle = FlatStyle.Flat };
            var btnCaptureAll = new Button { Text = "Chụp tất cả (hàng loạt)", Location = new Point(152, 294), Size = new Size(144, 28), BackColor = Color.FromArgb(255, 243, 224), FlatStyle = FlatStyle.Flat };
            var lblCount = new Label { Text = "0 bộ", Location = new Point(300, 301), AutoSize = true };

            var allItems = new List<string[]>();
            string listPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "fashion_list.txt");
            if (!File.Exists(listPath))
                listPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "..", "bin", "fashion_list.txt");
            if (!File.Exists(listPath) && !string.IsNullOrEmpty(EmbeddedRuntime.RuntimeDir))
                listPath = Path.Combine(EmbeddedRuntime.RuntimeDir, "fashion_list.txt");
            if (File.Exists(listPath))
            {
                foreach (string line in File.ReadAllLines(listPath, Encoding.UTF8))
                {
                    if (string.IsNullOrWhiteSpace(line)) continue;
                    string[] p = line.Split('|');
                    if (p.Length >= 3) allItems.Add(p);
                }
            }

            // 46e: game vẽ thời trang theo Visual ID (cột 3 của fashion_list.txt), không theo mã vật phẩm.
            // FIT-08: visInfo (null = chưa biết) lưu mã 0/4..7 từ bảng 0x13D/0x12D của game.
            Dictionary<int, int> visInfo = null;
            bool visInfoWarned = false;
            int lastWithModel = 0;

            Func<string[], int> visOf = (fx) => { int vv; return (fx.Length > 2 && int.TryParse(fx[2].Trim(), out vv)) ? vv : 0; };
            Func<int, int> getVisCode = (v) =>
            {
                if (visInfo == null) return -1;
                int c;
                return visInfo.TryGetValue(v, out c) ? c : 0;
            };
            Func<int, int, bool> hasModel = (code, race) =>
            {
                if (code < 0) return true;
                if (race == 0) return code == 5 || code == 7;
                if (race == 1) return code == 6 || code == 7;
                return code == 5 || code == 6 || code == 7;
            };
            Action updateCountLabel = () =>
            {
                lblCount.Text = visInfo != null
                    ? string.Format("{0} bộ ({1} có hình)", lst.Items.Count, lastWithModel)
                    : (lst.Items.Count + " bộ");
            };

            Action refreshList = () =>
            {
                string selId = null;
                if (lst.SelectedIndex >= 0 && lst.SelectedItem != null)
                    selId = lst.SelectedItem.ToString().Split('|')[0].Trim();
                string q = (txtSearch.Text ?? "").Trim().ToLowerInvariant();
                var normal = new List<string>();
                var no3d = new List<string>();
                int withModel = 0;
                foreach (var it in allItems)
                {
                    int code = getVisCode(visOf(it));
                    bool staticK3d = it.Length >= 5 && it[4].Trim() == "K3D";
                    bool isNo3d = (code == 0 || code == 4) || (code < 0 && staticK3d);
                    string disp = string.Format("{0} | {1} (Vis:{2})", it[0], it[1], it[2]);
                    if (isNo3d) disp += " [không có 3D]";
                    else if (code == 5) disp += " [chỉ Nữ]";
                    else if (code == 6) disp += " [chỉ Nam]";
                    if (q.Length == 0 || disp.ToLowerInvariant().Contains(q))
                    {
                        if (isNo3d) no3d.Add(disp);
                        else
                        {
                            normal.Add(disp);
                            if (code >= 0) withModel++;
                        }
                    }
                }
                lst.BeginUpdate();
                lst.Items.Clear();
                foreach (string s in normal) lst.Items.Add(s);
                foreach (string s in no3d) lst.Items.Add(s);
                if (selId != null)
                {
                    int keep = -1;
                    for (int i = 0; i < lst.Items.Count; i++)
                    {
                        if (lst.Items[i].ToString().Split('|')[0].Trim() == selId) { keep = i; break; }
                    }
                    if (keep >= 0) lst.SelectedIndex = keep;
                }
                if (lst.Items.Count > 0 && lst.SelectedIndex < 0) lst.SelectedIndex = 0;
                lst.EndUpdate();
                lastWithModel = withModel;
                updateCountLabel();
            };
            txtSearch.TextChanged += (s, e) => refreshList();
            refreshList();

            Action<AccountContext> loadVisInfo = (acc) =>
            {
                if (visInfo != null) return;
                if (acc == null || !acc.Mem.IsCoreInjected() || !EnsureUiHelpersLoaded(acc)) return;
                var uniqVis = new List<int>();
                var seen = new HashSet<int>();
                foreach (var it in allItems)
                {
                    int v = visOf(it);
                    if (seen.Add(v)) uniqVis.Add(v);
                }
                var map = new Dictionary<int, int>();
                bool okAll = true;
                string errText = "";
                for (int off = 0; off < uniqVis.Count && okAll; off += 1000)
                {
                    int len = Math.Min(1000, uniqVis.Count - off);
                    var parts = new string[len];
                    for (int k = 0; k < len; k++)
                        parts[k] = uniqVis[off + k].ToString(System.Globalization.CultureInfo.InvariantCulture);
                    string csv = string.Join(",", parts);
                    string r = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.FitVisInfo then KL3DUI.FitVisInfo('{0}') end", csv));
                    if (r != null && r.StartsWith("OK:"))
                    {
                        string bits = r.Substring(3);
                        if (bits.Length == len)
                        {
                            for (int k = 0; k < len; k++)
                            {
                                char ch = bits[k];
                                if (ch != '0' && (ch < '4' || ch > '7'))
                                {
                                    okAll = false;
                                    errText = "BAD_DATA";
                                    break;
                                }
                                map[uniqVis[off + k]] = ch - '0';
                            }
                        }
                        else
                        {
                            okAll = false;
                            errText = "LEN_SAI";
                        }
                    }
                    else
                    {
                        okAll = false;
                        errText = string.IsNullOrEmpty(r) ? acc.Mem.LastLuaError : r;
                    }
                }
                if (okAll)
                {
                    visInfo = map;
                    refreshList();
                }
                else if (!visInfoWarned)
                {
                    visInfoWarned = true;
                    AppendLog("Không đọc được bảng thời trang 3D từ game (" + errText + "), hiển thị danh sách như cũ.");
                }
            };

            _tabMain.SelectedIndexChanged += (s, e) =>
            {
                if (_tabMain.SelectedTab == tab)
                {
                    var acc = ActiveAccount;
                    if (acc != null && acc.Mem.IsCoreInjected()) loadVisInfo(acc);
                }
            };

            Func<int> getRace = () => rdNu.Checked ? 0 : (rdNam.Checked ? 1 : -1);
            Func<string[]> getSelected = () =>
            {
                if (lst.SelectedIndex < 0) return null;
                string sel = lst.SelectedItem.ToString();
                string id = sel.Split('|')[0].Trim();
                foreach (var it in allItems) if (it[0] == id) return it;
                return null;
            };

            Func<string, AccountContext, string> fitErrText = (r, acc) =>
            {
                if (string.IsNullOrEmpty(r))
                {
                    string le = acc != null ? acc.Mem.LastLuaError : "";
                    return string.IsNullOrEmpty(le) ? "không nhận được phản hồi từ game" : le;
                }
                if (r == "CORE_CU") return "Core.dll cũ chưa có hàm Thời trang mới: tắt game & Auto, chạy Build_Auto.bat rồi mở lại.";
                if (r.StartsWith("SIG_SAI")) return "Mặc thử 3D tự tắt: địa chỉ hàm Thời trang trong game không khớp (" + r + "), có thể game vừa cập nhật bản mới.";
                if (r.StartsWith("VIS_KHONG_CO")) return "bộ này không có dữ liệu 3D trong game (" + r + ")";
                if (r == "NO_KHUNG") return "không có khung Thử đồ (Shop_Fitting) trong game; chỉ mặc thử ngoài nhân vật";
                if (r == "NO_MYSELF") return "chưa vào nhân vật (NO_MYSELF)";
                return r;
            };

            AccountContext fitAcc = null;
            int fitEmptyStreak = 0;
            bool fitCapturing = false;
            bool batchCancel = false;
            bool closeAfterCapture = false;
            Action<AccountContext> closeFitOn = (a) =>
            {
                if (a != null && EnsureUiHelpersLoaded(a))
                    a.Mem.ExecuteLua("if KL3DUI and KL3DUI.ClosePreviewOutfit then KL3DUI.ClosePreviewOutfit() end");
            };
            var fitWatchTimer = new Timer { Interval = 1000 };
            fitWatchTimer.Tick += (s, e) =>
            {
                if (fitCapturing || fitAcc == null) { fitWatchTimer.Stop(); return; }
                string w = fitAcc.Mem.QueryLua("if KL3DUI and KL3DUI.FitWatch then KL3DUI.FitWatch() end");
                if (w == "DA_DONG" || w == "NGHI")
                {
                    fitWatchTimer.Stop();
                    fitEmptyStreak = 0;
                    if (w == "DA_DONG") fitAcc = null;
                }
                else if (string.IsNullOrEmpty(w))
                {
                    fitEmptyStreak++;
                    if (fitEmptyStreak >= 5) { fitWatchTimer.Stop(); fitEmptyStreak = 0; }
                }
                else
                {
                    fitEmptyStreak = 0;
                }
            };
            FormClosed += (s, e) => fitWatchTimer.Stop();

            Action<string[]> doPreview = (it) =>
            {
                if (fitCapturing) { AppendLog("Đang chụp, bấm Dừng chụp trước."); return; }
                var acc = ActiveAccount;
                if (acc == null || !EnsureUiHelpersLoaded(acc)) { AppendLog("Chưa gắn vào cửa sổ game nào."); return; }
                loadVisInfo(acc);
                int race = getRace();
                int vis = visOf(it);
                int code = getVisCode(vis);
                if (!hasModel(code, race))
                {
                    string raceText = race == 0 ? "Nữ" : (race == 1 ? "Nam" : "Nam/Nữ");
                    AppendLog(string.Format("Bộ {0} (Vis:{1}) không có hình 3D cho {2} trong game, mặc thử sẽ chỉ ra đồ gốc.", it[1], vis, raceText));
                    return;
                }
                string r = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.PreviewOutfit then KL3DUI.PreviewOutfit({0}, {1}, {2}) end", it[0], race, vis));
                if (r == "OK" || r == "NO_KHUNG")
                {
                    if (fitAcc != null && fitAcc != acc)
                    {
                        fitWatchTimer.Stop();
                        closeFitOn(fitAcc);
                    }
                    fitAcc = acc;
                    fitEmptyStreak = 0;
                    if (r == "OK" && !fitCapturing) fitWatchTimer.Start();
                }
                if (r != "OK")
                    AppendLog("Mặc thử 3D: " + fitErrText(r, acc));
            };

            btnPreview.Click += (s, e) => { var it = getSelected(); if (it != null) doPreview(it); };
            lst.DoubleClick += (s, e) => { var it = getSelected(); if (it != null) doPreview(it); };
            btnClose.Click += (s, e) =>
            {
                if (fitCapturing)
                {
                    batchCancel = true;
                    closeAfterCapture = true;
                    return;
                }
                var acc = fitAcc ?? ActiveAccount;
                fitWatchTimer.Stop();
                fitEmptyStreak = 0;
                fitAcc = null;
                closeFitOn(acc);
            };

            Func<AccountContext, string, string[], bool> captureWindowTo = (acc, outPng, whyOut) =>
            {
                whyOut[0] = "";
                if (acc == null || acc.Mem.WindowHandle == IntPtr.Zero) { whyOut[0] = "không có cửa sổ game"; return false; }
                IntPtr hwnd = acc.Mem.WindowHandle;
                if (IsIconic(hwnd)) { whyOut[0] = "cửa sổ game đang bị thu nhỏ"; return false; }
                if (!IsWindowVisible(hwnd)) { whyOut[0] = "cửa sổ game đang bị ẩn"; return false; }
                SetForegroundWindow(hwnd);
                System.Threading.Thread.Sleep(250);
                if (IsIconic(hwnd)) { whyOut[0] = "cửa sổ game đang bị thu nhỏ"; return false; }
                if (!IsWindowVisible(hwnd)) { whyOut[0] = "cửa sổ game đang bị ẩn"; return false; }
                if (GetForegroundWindow() != hwnd) { whyOut[0] = "cửa sổ game không ở trên cùng (bị che)"; return false; }
                RECT rc;
                if (!GetWindowRect(hwnd, out rc)) { whyOut[0] = "không đọc được vị trí cửa sổ game"; return false; }
                if (rc.Left < -10000 || rc.Top < -10000) { whyOut[0] = string.Format("toạ độ cửa sổ game bất thường ({0},{1})", rc.Left, rc.Top); return false; }
                int w = rc.Right - rc.Left, h = rc.Bottom - rc.Top;
                if (w <= 0 || h <= 0) { whyOut[0] = "kích thước cửa sổ game không hợp lệ"; return false; }
                using (var bmp = new Bitmap(w, h))
                using (var g = Graphics.FromImage(bmp))
                {
                    g.CopyFromScreen(rc.Left, rc.Top, 0, 0, new Size(w, h));
                    Directory.CreateDirectory(Path.GetDirectoryName(outPng));
                    bmp.Save(outPng, System.Drawing.Imaging.ImageFormat.Png);
                }
                return true;
            };

            Action<List<string[]>, bool> startCapture = (items, isBatch) =>
            {
                if (fitCapturing) { batchCancel = true; return; }
                var acc = ActiveAccount;
                if (items == null || items.Count == 0 || acc == null || !EnsureUiHelpersLoaded(acc))
                {
                    AppendLog(isBatch ? "Chưa gắn vào cửa sổ game nào." : "Chọn 1 bộ và gắn vào game trước.");
                    return;
                }
                loadVisInfo(acc);
                var visSnap = visInfo;
                fitWatchTimer.Stop();
                fitEmptyStreak = 0;
                if (fitAcc != null && fitAcc != acc) closeFitOn(fitAcc);
                fitAcc = acc;
                fitCapturing = true;
                batchCancel = false;
                closeAfterCapture = false;
                if (isBatch) { btnCaptureOne.Enabled = false; btnCaptureAll.Text = "Dừng chụp"; }
                else { btnCaptureAll.Enabled = false; btnCaptureOne.Text = "Dừng chụp"; }
                string outDir = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "fashion_3d");
                System.Threading.Tasks.Task.Factory.StartNew(() =>
                {
                    int done = 0;
                    int skipped = 0;
                    bool firstShot = true;
                    string err = null;
                    string[] whyBuf = new string[1];
                    try
                    {
                        foreach (var it in items)
                        {
                            if (batchCancel) break;
                            int vis = visOf(it);
                            int code = -1;
                            if (visSnap != null)
                            {
                                if (!visSnap.TryGetValue(vis, out code)) code = 0;
                            }
                            int takenItem = 0;
                            foreach (var pair in new[] { Tuple.Create(0, "Nu"), Tuple.Create(1, "Nam") })
                            {
                                if (batchCancel) break;
                                if (!hasModel(code, pair.Item1)) { skipped++; continue; }
                                string r = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.PreviewOutfit then KL3DUI.PreviewOutfit({0}, {1}, {2}) end", it[0], pair.Item1, vis));
                                if (r != "OK")
                                {
                                    if (isBatch && r.StartsWith("VIS_KHONG_CO"))
                                    {
                                        skipped++;
                                        break;
                                    }
                                    err = "Dừng chụp (" + pair.Item2 + "): " + fitErrText(r, acc);
                                    batchCancel = true;
                                    break;
                                }
                                int waitMs = firstShot ? 2500 : 1200;
                                firstShot = false;
                                for (int waited = 0; waited < waitMs && !batchCancel; waited += 100)
                                    System.Threading.Thread.Sleep(Math.Min(100, waitMs - waited));
                                if (batchCancel) break;
                                string p = Path.Combine(outDir, string.Format("{0}_Vis{1}_{2}.png", it[0], it[2], pair.Item2));
                                if (!captureWindowTo(acc, p, whyBuf))
                                {
                                    err = "Dừng chụp (" + it[1] + " - " + pair.Item2 + "): " + whyBuf[0];
                                    batchCancel = true;
                                    break;
                                }
                                takenItem++;
                            }
                            if (takenItem > 0 && !batchCancel) done++;
                            int shown = done;
                            if (isBatch && shown > 0 && shown % 10 == 0) BeginInvoke((Action)(() => lblCount.Text = shown + "/" + items.Count));
                        }
                    }
                    catch (Exception ex) { err = "Dừng chụp do lỗi: " + ex.Message; }
                    finally
                    {
                        int total = done;
                        int skipTotal = skipped;
                        string e2 = err;
                        bool cancelled = batchCancel;
                        try
                        {
                            BeginInvoke((Action)(() =>
                            {
                                fitCapturing = false;
                                btnCaptureOne.Enabled = true;
                                btnCaptureAll.Enabled = true;
                                btnCaptureOne.Text = "Chụp 1 bộ (Nam + Nữ)";
                                btnCaptureAll.Text = "Chụp tất cả (hàng loạt)";
                                updateCountLabel();
                                if (closeAfterCapture)
                                {
                                    closeAfterCapture = false;
                                    var aClose = fitAcc ?? acc;
                                    fitWatchTimer.Stop();
                                    fitEmptyStreak = 0;
                                    fitAcc = null;
                                    closeFitOn(aClose);
                                }
                                else if (fitAcc != null)
                                {
                                    fitEmptyStreak = 0;
                                    fitWatchTimer.Start();
                                }
                                if (e2 != null) AppendLog(e2);
                                if (isBatch)
                                {
                                    if (skipTotal > 0)
                                        AppendLog(string.Format("Hoàn tất chụp 3D: {0} bộ (bỏ qua {1} lượt không có hình) -> fashion_3d/", total, skipTotal));
                                    else
                                        AppendLog("Hoàn tất chụp 3D: " + total + " bộ -> fashion_3d/");
                                }
                                else if (e2 == null && !cancelled)
                                {
                                    if (skipTotal > 0)
                                        AppendLog(string.Format("Đã chụp 3D (bỏ qua {0} lượt không có hình): {1} -> fashion_3d/", skipTotal, items[0][1]));
                                    else
                                        AppendLog("Đã chụp 3D Nam & Nữ: " + items[0][1] + " -> fashion_3d/");
                                }
                            }));
                        }
                        catch { } // form đã đóng
                    }
                });
            };

            btnCaptureOne.Click += (s, e) =>
            {
                if (fitCapturing) { batchCancel = true; return; }
                var it = getSelected();
                startCapture(it != null ? new List<string[]> { it } : null, false);
            };

            btnCaptureAll.Click += (s, e) =>
            {
                if (fitCapturing) { batchCancel = true; return; }
                startCapture(new List<string[]>(allItems), true);
            };

            grp.Controls.AddRange(new Control[] { txtSearch, lblHint, rdNu, rdNam, rdChar, btnPreview, btnClose, lst, btnCaptureOne, btnCaptureAll, lblCount });
            tab.Controls.Add(grp);
            return tab;
        }

        private TabPage BuildTabTienIch()
        {
            var tab = new TabPage("Tiện ích") { AutoScroll = true };
            _tabTienIch = tab;
            var tt = _toolTip;
            const string CHUA = "Chưa hỗ trợ trên Kiếm Long: ";
            // ---------------- Tự rao chat ----------------
            var gChat = TiGroup("", 138, true, false);
            _cboxAutoChat = new CheckBox { Text = "Tự rao chat", Location = new Point(26, 1), AutoSize = true };
            _lblNextChat = new Label { Text = "", Location = new Point(306, 2), AutoSize = true };
            _txtChatMsg = new TextBox { Location = new Point(6, 21), Size = new Size(386, 62), Multiline = true, ScrollBars = ScrollBars.Vertical, BackColor = Color.FromArgb(215, 232, 248) };
            tt.SetToolTip(_txtChatMsg, "Nội dung tự rao. Nhiều dòng sẽ được nối thành một câu khi gửi.");
            var cboxSaved = Off(new CheckBox { Text = "Nội dung lưu", Location = new Point(150, 87), AutoSize = true }, tt, "GAutoFree cũng khoá ô này.");
            _lbChatTimes = new Label { Text = "Đã rao 0 lần", Location = new Point(300, 89), AutoSize = true };
            _cboKenhChat = new ComboBox { Location = new Point(6, 108), Width = 80, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboKenhChat.Items.AddRange(new object[] { "Thế giới", "Gần", "Bang", "Liên Minh" });
            _cboKenhChat.SelectedIndex = 1;
            tt.SetToolTip(_cboKenhChat, "Kênh rao. Kênh của game Kiếm Long: Thế giới = \"scene\", Gần = \"near\" (đã đọc từ Talk:GetChannel).\nBang / Liên Minh: (demo) tên kênh \"guild\" / \"league\" chưa xác nhận, gửi không được thì log báo.");
            var lblMoi = new Label { Text = "Rao mỗi", Location = new Point(92, 111), AutoSize = true };
            _numChatSec = new NumericUpDown { Location = new Point(146, 109), Width = 46, Minimum = 10, Maximum = 3600, Value = 180, BackColor = Color.FromArgb(215, 232, 248) };
            var lblS = new Label { Text = "s", Location = new Point(193, 111), AutoSize = true };
            var btnXoa = new Button { Text = "&Xóa", Location = new Point(212, 106), Size = new Size(45, 23) };
            btnXoa.Click += (s, e) => _txtChatMsg.Text = "";
            var btnLay = Off(new Button { Text = "&Lấy", Location = new Point(260, 106), Size = new Size(45, 23) }, tt, CHUA + "chưa đọc được dòng chat đã gửi từ game.");
            var btnGui = new Button { Text = "Gửi", Location = new Point(320, 106), Size = new Size(55, 23) };
            btnGui.Click += (s, e) => SendChatNow(ActiveAccount);
            gChat.Controls.AddRange(new Control[] { _cboxAutoChat, _lblNextChat, _txtChatMsg, cboxSaved, _lbChatTimes, _cboKenhChat, lblMoi, _numChatSec, lblS, btnXoa, btnLay, btnGui });
            _cboxAutoChat.BringToFront();

            // ---------------- Tùy chọn ----------------
            var gOpt = TiGroup("Tùy chọn", 205, true, false);
            _cboxTuUpLevel = new CheckBox { Text = "Tự lên cấp", Location = new Point(6, 19), AutoSize = true };
            _numUpLevel = new NumericUpDown { Location = new Point(84, 18), Width = 42, Minimum = 1, Maximum = 150, Value = 89, BackColor = Color.FromArgb(215, 232, 248) };
            tt.SetToolTip(_cboxTuUpLevel, "(demo) Đủ kinh nghiệm (EXP >= NEEDEXP) và cấp còn nhỏ hơn số bên cạnh thì gọi hàm lên cấp của game (AskLevelUp), 30 giây / lần.\nGame có bảng mã xác nhận khi lên cấp thì người chơi tự nhập - auto không trả lời thay.");
            var cboxAnHien = new CheckBox { Text = "Ẩn/hiện cửa sổ game", Location = new Point(6, 42), AutoSize = true };
            cboxAnHien.CheckedChanged += (s, e) => { if (!_suppressUiSync) ToggleGameWindow(ActiveAccount, cboxAnHien.Checked); };
            tt.SetToolTip(cboxAnHien, "Ẩn / hiện cửa sổ game của nhân vật đang chọn (giống Ctrl+PageDown (đổi được ở cột phím tắt)).");
            _anHienBox = cboxAnHien;
            var cbTNAlert = Off(new CheckBox { Text = "Báo động câu hỏi", Location = new Point(6, 65), AutoSize = true }, tt, CHUA + "chưa xác định khung câu hỏi xác minh của game. Auto không tự trả lời câu hỏi xác minh.");
            var cbCaptcha = Off(new CheckBox { Text = "Thoát nếu ko trả lời", Location = new Point(6, 87), AutoSize = true }, tt, CHUA + "đi kèm \"Báo động câu hỏi\".");
            var cbAlertPK = Off(new CheckBox { Text = "Báo động PK", Location = new Point(6, 109), AutoSize = true }, tt, CHUA + "game không mở API đọc người đang tấn công mình.");
            var cbPass2 = Off(new CheckBox { Text = "Mở pass 2", Location = new Point(6, 132), AutoSize = true }, tt, CHUA + "cần lưu mật khẩu cấp 2 mã hoá như L-Login; chờ Sandy xác nhận.");
            var txtPass2 = Off(new TextBox { Location = new Point(84, 130), Width = 57, UseSystemPasswordChar = true }, tt, CHUA + "mật khẩu cấp 2.");
            var lblTat = new Label { Text = "Tắt máy", Location = new Point(150, 134), AutoSize = true };
            _numShutdownH = new NumericUpDown { Location = new Point(196, 132), Width = 34, Maximum = 23, BackColor = Color.FromArgb(215, 232, 248) };
            var lblH = new Label { Text = "h", Location = new Point(231, 135), AutoSize = true };
            _numShutdownM = new NumericUpDown { Location = new Point(244, 132), Width = 34, Maximum = 59, BackColor = Color.FromArgb(215, 232, 248) };
            var lblM = new Label { Text = "m", Location = new Point(279, 135), AutoSize = true };
            _btnShutdown = new Button { Text = "Shutdown", Location = new Point(300, 131), Size = new Size(70, 21) };
            _btnShutdown.Click += (s, e) => ToggleShutdownAt();
            tt.SetToolTip(_btnShutdown, "Hẹn giờ tắt máy (giờ:phút trong ngày; đã qua thì là ngày mai). Bấm lần nữa để huỷ.");
            var cbKhongReset = Off(new CheckBox { Text = "Không reset giờ", Location = new Point(6, 155), AutoSize = true }, tt, CHUA + "chưa rõ GAutoFree reset giờ gì trên Kiếm Long.");
            var btnResetGio = new Button { Text = "Reset ngay", Location = new Point(110, 154), Size = new Size(69, 21) };
            btnResetGio.Click += (s, e) => { var a = ActiveAccount; if (a != null) a.OnlineSince = DateTime.Now; };
            tt.SetToolTip(btnResetGio, "Đếm lại thời gian online của nhân vật đang chọn.");
            var lblOnl = new Label { Text = "Đã online", Location = new Point(190, 158), AutoSize = true };
            _lblTimeOnline = new Label { Text = "0 ngày 00:00:00", Location = new Point(245, 158), AutoSize = true };
            _cboxChayNhanh = new CheckBox { Text = "Skill chạy nhanh", Location = new Point(176, 18), AutoSize = true };
            tt.SetToolTip(_cboxChayNhanh, "(demo) Khi các module (Q bang, Kỹ năng sống, Nhiệm vụ, Ác Tặc/Ác Bá) chạy đường dài thì dùng khinh công môn phái (bảng RunFastTN của GAuto).");
            var cbX2 = Off(new CheckBox { Text = "Tự ăn x2", Location = new Point(176, 42), AutoSize = true }, tt, CHUA + "chưa có danh sách vật phẩm nhân đôi kinh nghiệm của Kiếm Long (nhận x2 ở NPC Lĩnh 2 lần kinh nghiệm).");
            var cbX4 = Off(new CheckBox { Text = "Tự ăn x4", Location = new Point(176, 65), AutoSize = true }, tt, CHUA + "như Tự ăn x2.");
            var cbTLC = Off(new CheckBox { Text = "Dùng T.L.Châu", Location = new Point(176, 89), AutoSize = true }, tt, CHUA + "chưa xác định vật phẩm trên Kiếm Long.");
            var cbClickYes = new CheckBox { Text = "Tự bấm bảng đồng ý", Location = new Point(176, 111), AutoSize = true, Checked = _mAutoConfirmScene == null || _mAutoConfirmScene.Checked };
            cbClickYes.CheckedChanged += (s, e) => { if (_mAutoConfirmScene != null && _mAutoConfirmScene.Checked != cbClickYes.Checked) _mAutoConfirmScene.Checked = cbClickYes.Checked; };
            if (_mAutoConfirmScene != null) _mAutoConfirmScene.CheckedChanged += (s, e) => { if (cbClickYes.Checked != _mAutoConfirmScene.Checked) cbClickYes.Checked = _mAutoConfirmScene.Checked; };
            tt.SetToolTip(cbClickYes, "Cùng ô với menu Thiết lập > \"Tự bấm đồng ý chuyển cảnh\" (DoConfirm của game).");
            _cboxAnKhongThuNho = new CheckBox { Text = "Ẩn game kiểu không thu nhỏ (giữ game chạy đủ nhịp)", Checked = true, Location = new Point(6, 178), AutoSize = true };
            tt.SetToolTip(_cboxAnKhongThuNho, "Bật: dời cửa sổ game ra ngoài màn hình thay vì thu nhỏ để Direct3D không ngủ khi chạy Q bang/đánh quái. Tắt: thu nhỏ + ẩn kiểu cũ.");
            gOpt.Controls.AddRange(new Control[] { _cboxTuUpLevel, _numUpLevel, cboxAnHien, cbTNAlert, cbCaptcha, cbAlertPK, cbPass2, txtPass2,
                lblTat, _numShutdownH, lblH, _numShutdownM, lblM, _btnShutdown, cbKhongReset, btnResetGio, lblOnl, _lblTimeOnline,
                _cboxChayNhanh, cbX2, cbX4, cbTLC, cbClickYes, _cboxAnKhongThuNho });

            // ---------------- Tốc độ train ----------------
            var gSpeed = TiGroup("Tốc độ train", 100, true, false);
            _lblTrainSpeed3 = new Label { Text = "Train 00:00:00, được 0 exp.", Location = new Point(6, 21), AutoSize = true };
            _lblTrainSpeed4 = new Label { Text = "Đã train 00:00:00, được 0 kinh nghiệm.", Location = new Point(6, 40), AutoSize = true };
            _lblTrainSpeed = new Label { Text = "Mỗi giờ bạn có thêm 0% exp ~ 0", Location = new Point(6, 59), AutoSize = true };
            _lblTrainSpeed2 = new Label { Text = "Với tốc độ này, bạn sẽ up lên level ... trong ...", Location = new Point(6, 77), AutoSize = true };
            _cboTrainExpMode = new ComboBox { Location = new Point(270, 18), Width = 115, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboTrainExpMode.Items.AddRange(new object[] { "Tính theo giờ", "Tính theo mỗi 5 phút", "Tính theo mỗi 1 phút" });
            _cboTrainExpMode.SelectedIndex = 0;
            var btnSpReset = new Button { Text = "Reset", Location = new Point(305, 51), Size = new Size(66, 21) };
            btnSpReset.Click += (s, e) => { var a = ActiveAccount; if (a != null) { a.TrainResetAt = DateTime.Now; a.ExpGainReset = 0; a.ExpBaseTick = 0; a.ExpPerHour = 0; } };
            gSpeed.Controls.AddRange(new Control[] { _lblTrainSpeed3, _lblTrainSpeed4, _lblTrainSpeed, _lblTrainSpeed2, _cboTrainExpMode, btnSpReset });

            // ---------------- Về thành / Mua Shop Điểm Tặng ----------------
            var gHome = TiGroup("Về thành", 68, true, false);
            const string ZD_TIP = "Mua thẳng tại chỗ từ Shop Điểm Tặng -> Tiệm Tạp Hóa (Kim Đan Hồ Lô 5 ĐT, Ngọc Dịch Bảo Bình 5 ĐT, Trân Thú Tư Bổ Đan 3 ĐT) qua gói CGShopBuy.";
            _cboxBuyHpMp = new CheckBox { Text = "HP <", Location = new Point(6, 19), AutoSize = true };
            tt.SetToolTip(_cboxBuyHpMp, ZD_TIP + "\nTích để tự mua khi số bình HP/MP trong túi ít hơn mức đặt.");
            _numBuyHpMin = new NumericUpDown { Location = new Point(56, 19), Width = 38, Minimum = 0, Maximum = 99, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            tt.SetToolTip(_numBuyHpMin, "Mua thêm Kim Đan Hồ Lô (5 Điểm Tặng) khi túi còn ít hơn số này (0 = không mua HP).");
            var lblMp = new Label { Text = "MP <", Location = new Point(104, 21), AutoSize = true };
            _numBuyMpMin = new NumericUpDown { Location = new Point(138, 19), Width = 38, Minimum = 0, Maximum = 99, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            tt.SetToolTip(_numBuyMpMin, "Mua thêm Ngọc Dịch Bảo Bình (5 Điểm Tặng) khi túi còn ít hơn số này (0 = không mua MP).");
            var lblThanh = new Label { Text = "Thành", Location = new Point(190, 23), AutoSize = true };
            _cboThanhQuayVe = new ComboBox { Location = new Point(232, 19), Width = 110, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboThanhQuayVe.Items.AddRange(new object[] { "Lạc Dương", "Tô Châu", "Đại Lý" });
            _cboThanhQuayVe.SelectedIndex = 0;
            tt.SetToolTip(_cboThanhQuayVe, "Thành quay về khi đầy túi (Vật phẩm > Đầy túi về thành). GAutoFree có thêm Lâu Lan / Phụng Minh Trấn / Thúc Hà Cổ Trấn: Kiếm Long chưa mở nên bỏ.");
            _cboxBuyPetFood = new CheckBox { Text = "Khi hết", Location = new Point(6, 42), AutoSize = true };
            tt.SetToolTip(_cboxBuyPetFood, ZD_TIP + "\nTích để tự mua Trân Thú Tư Bổ Đan (3 Điểm Tặng) khi hết thức ăn pet trong túi.");
            _cboBuyPetFood = new ComboBox { Location = new Point(70, 41), Width = 84, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboBuyPetFood.Items.AddRange(new object[] { "Thức ăn pet", "Đan Dược", "Thịt", "Cỏ", "Côn Trùng", "Ngũ Cốc" });
            _cboBuyPetFood.SelectedIndex = 0;
            tt.SetToolTip(_cboBuyPetFood, "Mặc định mua Trân Thú Tư Bổ Đan (3 Điểm Tặng) tại Shop Điểm Tặng.");
            var cbBNM = Off(new CheckBox { Text = "Bóng nhiều màu", Location = new Point(166, 42), AutoSize = true }, tt, CHUA + "chưa xác định vật phẩm trên Kiếm Long.");
            var cbDuY = Off(new CheckBox { Text = "Hồi phục", Location = new Point(280, 42), AutoSize = true }, tt, CHUA + "chưa có chức năng hồi phục ở NPC Giang hồ du y.");
            gHome.Controls.AddRange(new Control[] { _cboxBuyHpMp, _numBuyHpMin, lblMp, _numBuyMpMin, lblThanh, _cboThanhQuayVe, _cboxBuyPetFood, _cboBuyPetFood, cbBNM, cbDuY });

            // ---------------- Hỗ trợ tổ đội ----------------
            var gTeam = TiGroup("Hỗ trợ tổ đội", 114, true, false);
            _cboxPTLv = new CheckBox { Text = "Level >=", Location = new Point(7, 19), AutoSize = true };
            tt.SetToolTip(_cboxPTLv, "Chỉ đồng ý / nhận vào tổ đội người có cấp lớn hơn hoặc bằng mốc bên cạnh.");
            _numPTLv = new NumericUpDown { Location = new Point(78, 17), Width = 42, Maximum = 150, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            _cboxPTTuVao = new CheckBox { Text = "Đồng ý lời mời", Location = new Point(126, 19), AutoSize = true };
            tt.SetToolTip(_cboxPTTuVao, "Tự động đồng ý lời mời vào tổ đội (để trống DS = đồng ý tất cả trừ DS cấm).");
            var bAccept = new Button { Text = "...", Location = new Point(225, 17), Size = new Size(24, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 240, 255) };
            bAccept.Click += (s, e) => EditItemListDialog("Danh sách tự động Đồng ý lời mời PT (cách nhau dấu phẩy, để trống = tất cả)", ref _ptAcceptList, "list.ptAccept");
            _cboxPTChoVao = new CheckBox { Text = "Cho vào pt", Location = new Point(7, 42), AutoSize = true };
            tt.SetToolTip(_cboxPTChoVao, "Khi là đội trưởng: tự duyệt đơn xin vào tổ đội (để trống DS = duyệt tất cả trừ DS cấm).");
            var bChoVao = new Button { Text = "...", Location = new Point(90, 40), Size = new Size(24, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 240, 255) };
            bChoVao.Click += (s, e) => EditItemListDialog("Danh sách tự động Cho vào PT (cách nhau dấu phẩy, để trống = tất cả)", ref _ptAllowList, "list.ptAllow");
            var lblCam = new Label { Text = "D. sách cấm pt", Location = new Point(126, 45), AutoSize = true };
            var bCam = new Button { Text = "...", Location = new Point(225, 42), Size = new Size(24, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224) };
            bCam.Click += (s, e) => EditItemListDialog("Danh sách CẤM PT (tự từ chối lời mời / đơn xin vào)", ref _ptBanList, "list.ptBan");
            _cboxPTMoiCungMay = new CheckBox { Text = "Tự lập đội && mời các acc cùng máy", Location = new Point(7, 66), AutoSize = true };
            tt.SetToolTip(_cboxPTMoiCungMay, "Tự tạo tổ đội (nếu chưa có) và định kỳ mời các nhân vật khác đang chạy trên cùng Auto này vào đội.");
            _cboxPTAccAuto = new CheckBox { Text = "Tự đồng ý mời đội từ acc trong Auto", Location = new Point(7, 88), AutoSize = true, Checked = true };
            tt.SetToolTip(_cboxPTAccAuto, "Chỉ nhận lời mời từ nhân vật đang mở trong Auto này (so đúng tên). Không phụ thuộc cài đặt tự đồng ý tổ đội trong game. Người lạ: bỏ qua, không đồng ý, không từ chối.");
            gTeam.Controls.AddRange(new Control[] { _cboxPTLv, _numPTLv, _cboxPTTuVao, bAccept, _cboxPTChoVao, bChoVao, lblCam, bCam, _cboxPTMoiCungMay, _cboxPTAccAuto });

            // ---------------- Sau khi chết (luôn mở) ----------------
            var gDead = TiGroup("Sau khi chết", 68, false, true);
            _rdioChetTreo = new RadioButton { Text = "Treo", Location = new Point(9, 19), AutoSize = true };
            _rdioChetOut = new RadioButton { Text = "Out game", Location = new Point(66, 19), AutoSize = true };
            _rdioChetLenBai = new RadioButton { Text = "Lên bãi", Checked = true, Location = new Point(150, 19), AutoSize = true };
            _cboxThoatXacSau = new CheckBox { Text = "Thoát xác sau", Location = new Point(230, 18), AutoSize = true };
            _numThoatXacSec = new NumericUpDown { Location = new Point(328, 17), Width = 42, Maximum = 300, Value = 20, BackColor = Color.FromArgb(215, 232, 248) };
            var lblXs = new Label { Text = "s", Location = new Point(372, 19), AutoSize = true };
            _cboxNhanHoiSinh = new CheckBox { Text = "Nhận hồi sinh", Location = new Point(9, 43), AutoSize = true };
            tt.SetToolTip(_cboxNhanHoiSinh, "Tự gửi yêu cầu nhận hồi sinh khi chết (có thể tốn món hồi sinh trong túi).");
            var lblNhanHsNote = new Label { Text = "(có thể tốn món hồi sinh trong túi)", Location = new Point(114, 45), AutoSize = true, ForeColor = Color.DimGray, Font = new Font("Tahoma", 7.5f) };
            gDead.Controls.AddRange(new Control[] { _rdioChetTreo, _rdioChetOut, _rdioChetLenBai, _cboxThoatXacSau, _numThoatXacSec, lblXs, _cboxNhanHoiSinh, lblNhanHsNote });

            // ---------------- Khác (LinhNXAuto) ----------------
            var gKhac = TiGroup("Khác (LinhNXAuto)", 142, true, true);
            var lblDir = new Label { Text = "Thư mục Kiếm Long:", Location = new Point(6, 20), AutoSize = true };
            _txtGameDir = new TextBox { Text = "", Location = new Point(6, 36), Width = 344 };
            var btnGameDir = new Button { Text = "...", Location = new Point(354, 34), Size = new Size(32, 23) };
            btnGameDir.Click += (s, e) => SelectGameFolder();
            tt.SetToolTip(_txtGameDir, "Thư mục game Kiếm Long (thư mục chứa BinRelease). Gõ tay hoặc bấm ... để chọn. Auto dùng đúng thư mục này để Mở thêm game; chỉ tự điền khi ô đang trống.");
            var btnSync = new Button { Text = "Đồng bộ AutoLua && Cấu hình vào Game", Location = new Point(6, 62), Size = new Size(245, 24), BackColor = Color.FromArgb(225, 240, 255) };
            btnSync.Click += (s, e) => DeployLuaConfig(true);
            var lblEnc = new Label { Text = "Bảng mã chuỗi game:", Location = new Point(6, 91), AutoSize = true };
            _cboEncoding = new ComboBox { Location = new Point(124, 87), Width = 200, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboEncoding.Items.AddRange(new object[] { "VISCII - Kiếm Long (mặc định)", "ANSI hệ thống", "UTF-8", "Latin-1 thô (1252)" });
            _cboEncoding.SelectedIndex = 0;
            _cboEncoding.SelectedIndexChanged += (s, e) => ApplyEncoding();
            tt.SetToolTip(_cboEncoding, "Đổi nếu tên nhân vật/vật phẩm hiển thị sai dấu hoặc danh sách nhặt/hủy/bán không khớp tên trong game.");
            _cboxAutoStat = new CheckBox { Text = "Tự cộng điểm tiềm năng:", Location = new Point(6, 116), AutoSize = true };
            tt.SetToolTip(_cboxAutoStat, "Khi nhân vật có điểm tiềm năng dư (POINT_REMAIN > 0), tự động cộng hết vào thuộc tính đã chọn (Player:SendAskManualAttr).");
            _cboAutoStat = new ComboBox { Location = new Point(164, 113), Width = 110, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboAutoStat.Items.AddRange(new object[] { "Thể lực", "Cường lực", "Nội lực", "Trí lực", "Thân pháp" });
            _cboAutoStat.SelectedIndex = 0;
            var btnDonBoNhoTam = new Button { Text = "Dọn bộ nhớ tạm", Location = new Point(256, 62), Size = new Size(130, 24), BackColor = Color.FromArgb(255, 243, 224), FlatStyle = FlatStyle.Flat };
            btnDonBoNhoTam.Click += (s, e) =>
            {
                var acc = ActiveAccount;
                if (acc == null || !acc.Mem.IsCoreInjected()) { AppendLog("Dọn bộ nhớ tạm: chưa gắn vào game."); return; }
                ResetTempMemory(acc, "thu_cong");
                AppendLog("[" + acc.CharName + "] Đã dọn bộ nhớ tạm (giữ lượt trong ngày).");
            };
            tt.SetToolTip(btnDonBoNhoTam, "Xoá trạng thái tạm trong game (điểm kẹt, hệ số toạ độ tự học, bước dở Q bang/KNS/Thương nhân), vẫn giữ số lượt đã làm trong ngày.");
            var btnDiagBank = new Button { Text = "Dò thương khố", Location = new Point(280, 112), Size = new Size(106, 23), BackColor = Color.FromArgb(255, 248, 220), FlatStyle = FlatStyle.Flat };
            btnDiagBank.Click += (s, e) => DiagBank();
            tt.SetToolTip(btnDiagBank, "[SAFE-05 bước 1] Chẩn đoán thương khố: kiểm tra BankTable/Bank, Bank_Env, dòng hội thoại NPC đang mở, và thử DoAction 1 món rẻ nếu cửa sổ thương khố đang mở.");
            gKhac.Controls.AddRange(new Control[] { lblDir, _txtGameDir, btnGameDir, btnSync, lblEnc, _cboEncoding, _cboxAutoStat, _cboAutoStat, btnDonBoNhoTam, btnDiagBank });

            // ---------------- Báo động (SAFE-01, 46c - thêm vào CUỐI tab Tiện ích) ----------------
            var gAlarm = TiGroup("Báo động", 118, true, true);
            _cboxAlarmOn = new CheckBox { Text = "Báo động", Checked = true, Location = new Point(6, 19), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            tt.SetToolTip(_cboxAlarmOn, "Bật/tắt toàn bộ báo động (mất kết nối, tử vong, đứng im) cho nhân vật này.");
            _cboxAlarmMute = new CheckBox { Text = "Tắt âm báo động", Checked = false, Location = new Point(176, 19), AutoSize = true };
            tt.SetToolTip(_cboxAlarmMute, "Tắt âm thanh Exclamation khi có báo động (vẫn ghi log và hiện dòng báo động ở góc dưới).");
            _cboxAlarmDisconnect = new CheckBox { Text = "Mất kết nối", Checked = true, Location = new Point(20, 42), AutoSize = true };
            tt.SetToolTip(_cboxAlarmDisconnect, "Báo động khi game bị tắt hoặc nhân vật bị văng về màn đăng nhập.");
            _cboxAlarmDead = new CheckBox { Text = "Tử vong", Checked = true, Location = new Point(126, 42), AutoSize = true };
            tt.SetToolTip(_cboxAlarmDead, "Báo động khi nhân vật chết (không ảnh hưởng chế độ Sau khi chết).");
            _cboxAlarmIdle = new CheckBox { Text = "Đứng im quá", Checked = true, Location = new Point(20, 65), AutoSize = true };
            tt.SetToolTip(_cboxAlarmIdle, "Giám sát khi Auto đang bật module mà nhân vật không đổi map/tọa độ/trạng thái quá N phút (bỏ qua các trạng thái chờ hợp lệ).");
            _numAlarmIdleMin = new NumericUpDown { Location = new Point(116, 63), Width = 46, Minimum = 3, Maximum = 60, Value = 10, BackColor = Color.FromArgb(215, 232, 248) };
            var lblAlarmPhut = new Label { Text = "phút", Location = new Point(166, 66), AutoSize = true };
            var lblAlarmAct = new Label { Text = "Khi đứng im:", Location = new Point(20, 92), AutoSize = true };
            _cboAlarmIdleAction = new ComboBox { Location = new Point(98, 88), Width = 132, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboAlarmIdleAction.Items.AddRange(new object[] { "Chỉ báo", "Dừng module", "Thoát game" });
            _cboAlarmIdleAction.SelectedIndex = 0;
            tt.SetToolTip(_cboAlarmIdleAction, "Hành động khi đứng im quá N phút: Auto tự gỡ 3 lần trước, sau đó mới làm theo lựa chọn.\n\"Dừng module\" chỉ bỏ tích việc đang kẹt để việc khác chạy tiếp (trừ khi Thương nhân đang cầm ngân phiếu hoặc hết việc).\n\"Thoát game\" chỉ có tác dụng khi profile L-Login của cửa sổ này có bật Tự đăng nhập lại; nếu không sẽ tự chuyển sang Dừng module.");
            gAlarm.Controls.AddRange(new Control[] { _cboxAlarmOn, _cboxAlarmMute, _cboxAlarmDisconnect, _cboxAlarmDead, _cboxAlarmIdle, _numAlarmIdleMin, lblAlarmPhut, lblAlarmAct, _cboAlarmIdleAction });

            foreach (var g in _tiGroups) tab.Controls.Add(g);
            TiRelayout();
            return tab;
        }

        private static int ComboIdx(string text, ComboBox cbo, int def)
        {
            if (string.IsNullOrEmpty(text)) return def;
            int i = cbo.Items.IndexOf(text);
            return i >= 0 ? i : def;
        }

        /// <summary>Kênh chat của game theo ô Kênh (GAutoFree: Thế giới, Gần, Bang, Liên Minh).</summary>
        private static string ChatChannel(int idx)
        {
            switch (idx) { case 0: return "scene"; case 2: return "guild"; case 3: return "league"; default: return "near"; }
        }

        private void SendChatNow(AccountContext acc)
        {
            if (acc == null || !acc.Mem.IsCoreInjected() || !EnsureUiHelpersLoaded(acc)) { AppendLog("Gửi chat: chưa gắn vào game."); return; }
            string msg = (_txtChatMsg.Text ?? "").Replace("\r", " ").Replace("\n", " ").Trim();
            if (msg == "") { AppendLog("Gửi chat: chưa có nội dung."); return; }
            string r = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.SendChat then pcall(KL3DUI.SendChat, {0}, {1}) end", LuaStr(msg), LuaStr(ChatChannel(_cboKenhChat.SelectedIndex))));
            if (r == "OK") { acc.ChatCount++; acc.LastChatTick = NowMs(); }
            else AppendLog("[" + acc.CharName + "] Gửi chat không được (" + r + ").");
        }

        private void ToggleShutdownAt()
        {
            if (_shutdownAt.HasValue)
            {
                _shutdownAt = null;
                _btnShutdown.Text = "Shutdown";
                AppendLog("Đã huỷ hẹn giờ tắt máy.");
                return;
            }
            var now = DateTime.Now;
            var at = now.Date.AddHours((int)_numShutdownH.Value).AddMinutes((int)_numShutdownM.Value);
            if (at <= now) at = at.AddDays(1);
            _shutdownAt = at;
            _btnShutdown.Text = "Huỷ";
            AppendLog("Hẹn tắt máy lúc " + at.ToString("HH:mm dd/MM") + ".");
        }

        private static string FmtSpan(TimeSpan t)
        {
            if (t < TimeSpan.Zero) t = TimeSpan.Zero;
            return string.Format("{0:00}:{1:00}:{2:00}", (int)t.TotalHours, t.Minutes, t.Seconds);
        }

        /// <summary>Cập nhật các nhãn của tab Tiện ích theo nhân vật đang chọn (gọi mỗi nhịp, nhẹ).</summary>
        private void UpdateTienIchLabels(AccountContext acc, AccountRuntimeConfig cfg)
        {
            if (_lblTimeOnline == null || acc == null) return;
            var on = DateTime.Now - acc.OnlineSince;
            _lblTimeOnline.Text = string.Format("{0} ngày {1:00}:{2:00}:{3:00}", on.Days, on.Hours, on.Minutes, on.Seconds);
            _lbChatTimes.Text = "Đã rao " + acc.ChatCount + " lần";
            if (cfg.AutoChat && acc.LastChatTick != 0)
            {
                int left = cfg.ChatSec - unchecked(NowMs() - acc.LastChatTick) / 1000;
                _lblNextChat.Text = Math.Max(0, left) + " giây.";
            }
            else _lblNextChat.Text = "";
            _lblTrainSpeed3.Text = "Train " + FmtSpan(DateTime.Now - acc.TrainResetAt) + ", được " + acc.ExpGainReset.ToString("N0") + " exp.";
            _lblTrainSpeed4.Text = "Đã train " + FmtSpan(on) + ", được " + acc.ExpGainTotal.ToString("N0") + " kinh nghiệm.";
            int mode = _cboTrainExpMode.SelectedIndex;
            double per = acc.ExpPerHour / (mode == 1 ? 12.0 : (mode == 2 ? 60.0 : 1.0));
            string unit = mode == 1 ? "5 phút" : (mode == 2 ? "phút" : "giờ");
            double pct = acc.NeedExp > 0 ? per * 100.0 / acc.NeedExp : 0;
            _lblTrainSpeed.Text = string.Format("Mỗi {0} bạn có thêm {1:0.##}% exp ~ {2}", unit, pct, ShortNum(per));
            if (acc.ExpPerHour > 0 && acc.NeedExp > 0)
            {
                double h = Math.Max(0, acc.NeedExp - acc.CurExp) / acc.ExpPerHour;
                string eta = h >= 48 ? string.Format("{0:0.#} ngày", h / 24) : string.Format("{0}h{1:00}", (int)h, (int)((h - (int)h) * 60));
                _lblTrainSpeed2.Text = "Với tốc độ này, bạn sẽ up lên level " + (acc.Level + 1) + " trong " + eta;
            }
            else _lblTrainSpeed2.Text = "Với tốc độ này, bạn sẽ up lên level ... (đang đo)";
            bool hidden = acc.GameHidden;
            var ah = _anHienBox as CheckBox;
            if (ah != null && ah.Checked != hidden)
            {
                bool old = _suppressUiSync; _suppressUiSync = true;
                try { ah.Checked = hidden; } finally { _suppressUiSync = old; }
            }
        }

        private static string ShortNum(double v)
        {
            if (v >= 1e9) return (v / 1e9).ToString("0.##") + "B";
            if (v >= 1e6) return (v / 1e6).ToString("0.##") + "M";
            if (v >= 1e3) return (v / 1e3).ToString("0.##") + "K";
            return v.ToString("0");
        }

        private void BuildLogPanel()
        {
            _txtLog = new TextBox
            {
                Location = new Point(4, 548),
                Size = new Size(434, 76),
                Multiline = true,
                ReadOnly = true,
                ScrollBars = ScrollBars.Vertical,
                BackColor = Color.FromArgb(255, 255, 210),
                ForeColor = Color.FromArgb(0, 30, 140),
                Font = new Font("Tahoma", 8.0f),
                BorderStyle = BorderStyle.FixedSingle
            };
            _toolTip.SetToolTip(_txtLog, "Nhật ký hoạt động của Auto (bật/tắt tại Help -> Hiện/Ẩn log hoặc Ctrl+Shift+L).");
            Controls.Add(_txtLog);
        }

        private void RelayoutForm()
        {
            SuspendLayout();
            // Thu khung tài khoản (Ctrl+Shift+G): danh sách nhân vật chỉ còn tiêu đề + 1 dòng.
            int listH = _accFrameCollapsed ? 40 : 126;
            if (_lvChars != null) _lvChars.Height = listH;
            int btnY = 26 + listH + 2;
            if (_btnQuickToggle != null) _btnQuickToggle.Top = btnY;
            if (_btnCollapseToggle != null) _btnCollapseToggle.Top = btnY;
            if (_lblEditing != null) _lblEditing.Top = btnY + 3;
            if (_btnCopyCfg != null) _btnCopyCfg.Top = btnY;
            int y = btnY + 24;
            if (_pnlQuickBar != null)
            {
                _pnlQuickBar.Visible = _quickBarExpanded;
                if (_quickBarExpanded)
                {
                    _pnlQuickBar.Location = new Point(4, y);
                    y += _pnlQuickBar.Height + 4;
                }
            }
            if (_tabMain != null)
            {
                _tabMain.Visible = !_compactMode;
                if (!_compactMode)
                {
                    _tabMain.Location = new Point(4, y);
                    y += _tabMain.Height + 4;
                }
            }
            if (_txtLog != null && _mShowLog != null)
            {
                _txtLog.Visible = _mShowLog.Checked;
                if (_mShowLog.Checked)
                {
                    _txtLog.Location = new Point(4, y);
                    y += _txtLog.Height + 4;
                }
            }
            if (_pnlAlarms != null)
            {
                bool hasAlarms = _pnlAlarms.Controls.Count > 0;
                _pnlAlarms.Visible = hasAlarms;
                if (hasAlarms)
                {
                    int ah = Math.Min(92, _pnlAlarms.Controls.Count * 22 + 4);
                    _pnlAlarms.Location = new Point(4, y);
                    _pnlAlarms.Size = new Size(434, ah);
                    y += ah + 4;
                }
            }
            int statusH = (_statusStrip != null && _statusStrip.Height > 0) ? _statusStrip.Height : 22;
            ClientSize = new Size(442 + GetHotkeyExtraWidth(), y + statusH);
            RelayoutHotkeyPanel(y);
            ResumeLayout(true);
        }

        private void AppendLog(string message)
        {
            if (string.IsNullOrEmpty(message)) return;
            string line = string.Format("{0:yyyy-MM-dd HH:mm:ss}: {1}", DateTime.Now, message);
            if (_txtLog != null && !_txtLog.IsDisposed)
            {
                if (_txtLog.TextLength > 12000)
                    _txtLog.Clear();
                _txtLog.AppendText((_txtLog.TextLength > 0 ? "\r\n" : "") + line);
            }
            for (int i = 0; i < _accounts.Count; i++)
            {
                var acc = _accounts[i];
                if (LineBelongsToAccount(line, acc))
                {
                    acc.RecentLog.Enqueue(line);
                    while (acc.RecentLog.Count > 40) acc.RecentLog.Dequeue();
                }
            }
            WriteLogFile(line);
        }

        private static bool LineBelongsToAccount(string line, AccountContext acc)
        {
            if (acc == null || string.IsNullOrEmpty(line)) return false;
            if (!string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("(") && line.IndexOf("[" + acc.CharName + "]", StringComparison.Ordinal) >= 0)
                return true;
            if (!string.IsNullOrEmpty(acc.ProfileCharName) && !acc.ProfileCharName.StartsWith("(") && line.IndexOf("[" + acc.ProfileCharName + "]", StringComparison.Ordinal) >= 0)
                return true;
            string pidStr = acc.Pid.ToString(System.Globalization.CultureInfo.InvariantCulture);
            if (line.IndexOf("PID " + pidStr + "]", StringComparison.Ordinal) >= 0) return true;
            if (line.IndexOf("PID " + pidStr + ")", StringComparison.Ordinal) >= 0) return true;
            if (line.IndexOf("PID=" + pidStr + ")", StringComparison.Ordinal) >= 0) return true;
            return false;
        }

        private void UpdateErrorLogPhien()
        {
            ErrorLog.SetPhien(
                Application.ExecutablePath,
                ResolveCoreDllPath(),
                FindLuaDir(),
                IsPackagedRuntime() ? "1file" : "dev");
        }

        private void WriteLogFile(string line)
        {
            ErrorLog.WriteAuto(line);
        }

        private void ShowLogPackDialog()
        {
            ErrorLog.Flush(true);
            var users = new List<string>();
            if (_glogin != null && _glogin.Profiles != null)
            {
                for (int i = 0; i < _glogin.Profiles.Count; i++)
                {
                    var p = _glogin.Profiles[i];
                    if (p != null && !string.IsNullOrEmpty(p.User))
                        users.Add(p.User);
                }
            }
            var charLines = new List<string>();
            for (int i = 0; i < _accounts.Count; i++)
            {
                var acc = _accounts[i];
                if (acc == null) continue;
                var cfg = ReadConfigForAccount(acc);
                string mapStr = string.Empty;
                if (!string.IsNullOrEmpty(acc.LastSceneName)) mapStr = acc.LastSceneName;
                else if (acc.LastSceneId >= 0) mapStr = "map " + acc.LastSceneId;
                if (acc.LastPosX != 0 || acc.LastPosY != 0)
                {
                    string coord = string.Format("({0},{1})", acc.LastPosX, acc.LastPosY);
                    mapStr = string.IsNullOrEmpty(mapStr) ? coord : (mapStr + " " + coord);
                }
                charLines.Add(string.Format(
                    "- {0} | map={1} | trangthai={2} | module={3}",
                    AlarmCharName(acc),
                    mapStr,
                    acc.ModuleStatus ?? string.Empty,
                    ActiveModules(cfg)));
            }
            using (var dlg = new LogPackForm(
                ErrorLog.LogDir,
                ErrorLog.PhienLine,
                ErrorLog.NhanMay(),
                charLines,
                users,
                delegate { ErrorLog.Flush(true); },
                Icon))
            {
                dlg.ShowDialog(this);
            }
        }

        private void BuildStatusBar()
        {
            _statusStrip = new StatusStrip();
            _lblStatus = new ToolStripStatusLabel("Vị trí: Đang tìm KL3DClient.exe (WuXiaShiJie WndClass)...");
            _statusStrip.Items.Add(_lblStatus);
            Controls.Add(_statusStrip);
        }

        /// <summary>Gửi lệnh Lua tới (các) nhân vật đang chọn.</summary>
        private void ExecSafeLua(string code)
        {
            foreach (var acc in GetTargetAccounts())
            {
                if (!acc.Mem.IsCoreInjected()) continue;
                if (!acc.Mem.ExecuteLua(code) && !string.IsNullOrEmpty(acc.Mem.LastLuaError))
                    AppendLog("[" + acc.CharName + "] Lua: " + acc.Mem.LastLuaError);
            }
        }

        private void ClearAllAccounts()
        {
            CloseAllHotkeyMappings();
            foreach (var a in _accounts) a.Dispose();
            _accounts.Clear();
            _lvChars.Items.Clear();
            _selectedPid = 0;
        }

        /// <summary>True khi đang chạy bản đóng gói (EmbeddedRuntime.RuntimeDir khác rỗng và cạnh exe không có KL3DAuto.Core.dll / ..\lua).</summary>
        private static bool IsPackagedRuntime()
        {
            if (string.IsNullOrEmpty(EmbeddedRuntime.RuntimeDir)) return false;
            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            if (File.Exists(Path.Combine(baseDir, "KL3DAuto.Core.dll"))) return false;
            try
            {
                string devLua = Path.GetFullPath(Path.Combine(baseDir, @"..\lua"));
                if (File.Exists(Path.Combine(devLua, "kl3d_ui_helpers.lua"))) return false;
            }
            catch { }
            return true;
        }

        private static string ResolveCoreDllPath()
        {
            string local = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KL3DAuto.Core.dll");
            if (IsPackagedRuntime() && !string.IsNullOrEmpty(EmbeddedRuntime.CoreDllPath) && File.Exists(EmbeddedRuntime.CoreDllPath))
                return EmbeddedRuntime.CoreDllPath;
            if (File.Exists(local)) return local;
            if (!string.IsNullOrEmpty(EmbeddedRuntime.CoreDllPath) && File.Exists(EmbeddedRuntime.CoreDllPath))
                return EmbeddedRuntime.CoreDllPath;
            return local;
        }

        /// <summary>Tìm thư mục lua của Auto theo vị trí tương đối với thư mục chạy.</summary>
        private string FindLuaDir()
        {
            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            string embLua = EmbeddedRuntime.LuaDir ?? "";
            string gameLua = Path.Combine(_txtGameDir != null ? _txtGameDir.Text.Trim() : "", @"BinRelease\AutoLua");
            string[] candidates = IsPackagedRuntime()
                ? new[]
                {
                    embLua,
                    Path.Combine(baseDir, @"..\lua"),
                    Path.Combine(baseDir, "lua"),
                    Path.Combine(baseDir, @"..\..\lua"),
                    Path.Combine(baseDir, @"..\..\..\lua"),
                    gameLua
                }
                : new[]
                {
                    Path.Combine(baseDir, @"..\lua"),
                    Path.Combine(baseDir, "lua"),
                    Path.Combine(baseDir, @"..\..\lua"),
                    Path.Combine(baseDir, @"..\..\..\lua"),
                    embLua,
                    gameLua
                };
            foreach (string c in candidates)
            {
                if (string.IsNullOrEmpty(c)) continue;
                try
                {
                    string full = Path.GetFullPath(c);
                    if (File.Exists(Path.Combine(full, "kl3d_ui_helpers.lua"))) return full;
                }
                catch { }
            }
            return null;
        }

        private bool LoadLuaFileIntoGame(AccountContext acc, string luaDir, string relPath)
        {
            string path = Path.Combine(luaDir, relPath);
            if (!File.Exists(path)) { AppendLog("Thiếu file Lua: " + path); return false; }
            bool ok = acc.Mem.ExecuteLuaFile(path);
            if (!ok) AppendLog(string.Format("[PID {0}] Nạp {1} thất bại: {2}", acc.Pid, relPath, acc.Mem.LastLuaError));
            return ok;
        }

        private bool EnsureUiHelpersLoaded(AccountContext acc)
        {
            if (acc == null || !acc.Mem.IsCoreInjected()) return false;
            if (acc.UiHelperBootstrapped) return true;
            int now = NowMs();
            if (acc.HelperRetryAt != 0 && now < acc.HelperRetryAt) return false;
            acc.HelperRetryAt = now + 5000;

            string luaDir = FindLuaDir();
            if (luaDir == null)
            {
                AppendLog("Không tìm thấy thư mục lua (kl3d_ui_helpers.lua). Kiểm tra lại thư mục Auto.");
                return false;
            }
            acc.Mem.QueryLua("if KL3DUI then KL3DUI.Version = nil end __KL3D_LOADERR = nil __KL3D_OUT = 'x'");
            LoadLuaFileIntoGame(acc, luaDir, "kl3d_ui_helpers.lua");
            string chk = acc.Mem.QueryLua("__KL3D_OUT = (KL3DUI and KL3DUI.FightStep and KL3DUI.Version and 'OK') or ('FAIL ' .. tostring(__KL3D_LOADERR))");
            string ver = acc.Mem.QueryLua("__KL3D_OUT = tostring(KL3DUI and KL3DUI.Version)");
            acc.UiHelperBootstrapped = (chk == "OK");
            if (acc.UiHelperBootstrapped)
            {
                string dumpDir = AppDomain.CurrentDomain.BaseDirectory;
                if (!dumpDir.EndsWith("\\")) dumpDir += "\\";
                string luaDirSlash = luaDir.EndsWith("\\") ? luaDir : (luaDir + "\\");
                acc.Mem.ExecuteLua("if KL3DUI then KL3DUI.DumpDir = " + LuaStr(dumpDir) + "; KL3DUI.LuaDir = " + LuaStr(luaDirSlash) + " end");
            }
            acc.LuaStamp = LuaDirStamp();
            string rtTag = !string.IsNullOrEmpty(EmbeddedRuntime.RuntimeDir)
                ? (" [pkg:" + Path.GetFileName(EmbeddedRuntime.RuntimeDir) + "]")
                : "";
            AppendLog(acc.UiHelperBootstrapped
                ? string.Format("[PID {0}] Đã nạp KL3DUI bản {1}{2} vào game.", acc.Pid, ver, rtTag)
                : string.Format("[PID {0}] Lỗi nạp kl3d_ui_helpers.lua: {1}", acc.Pid, string.IsNullOrEmpty(chk) ? acc.Mem.LastLuaError : chk));
            if (acc.UiHelperBootstrapped)
            {
                acc.HelperRetryAt = 0;
                if (!acc.CoreVerAsked)
                {
                    acc.CoreVerAsked = true;
                    string cver = acc.Mem.QueryLua("if KL3D_CoreVer then __KL3D_OUT = KL3D_CoreVer() end");
                    if (!string.IsNullOrEmpty(cver))
                    {
                        acc.CoreCoLastSeh = true;
                        AppendLog(string.Format("[PID {0}] Core trong game: {1}", acc.Pid, cver));
                    }
                    else
                    {
                        acc.CoreCoLastSeh = false;
                        AppendLog(string.Format("[PID {0}] Core trong game: bản cũ", acc.Pid));
                    }
                }
            }
            return acc.UiHelperBootstrapped;
        }

        private bool EnsureAutoLuaLoaded(AccountContext acc)
        {
            if (acc == null) return false;
            if (acc.LuaBootstrapped) return true;
            if (!EnsureUiHelpersLoaded(acc)) return false;
            int now = NowMs();
            if (acc.AutoLuaRetryAt != 0 && now < acc.AutoLuaRetryAt) return false;
            acc.AutoLuaRetryAt = now + 10000;

            string luaDir = FindLuaDir();
            if (luaDir == null) return false;
            string[] files =
            {
                "gauto_specs_data.lua", "kl_map_graph.lua", "gauto_adapter.lua",
                // Các module lấy KLQuest ngay lúc nạp nên kl_quest phải nạp trước.
                @"modules\kl_quest.lua", @"modules\mod_thuong_nhan.lua", @"modules\mod_ky_nang_song.lua", @"modules\mod_ac_tac_ac_ba.lua", @"modules\mod_q_bang.lua", @"modules\mod_trung_ac.lua", @"modules\mod_su_mon.lua", @"modules\mod_ky_cuoc.lua", @"modules\mod_tuc_cau.lua", @"modules\mod_linh_thu.lua", @"modules\mod_cau_phuc.lua", @"modules\mod_q12_to_chau.lua", @"modules\mod_tang_bao_do.lua", @"modules\mod_chinh_tuyen.lua", @"modules\mod_che_duoc.lua", @"modules\mod_ve_thanh.lua",
                "kl3d_auto_main.lua"
            };
            foreach (string f in files)
                if (!LoadLuaFileIntoGame(acc, luaDir, f)) return false;

            string chk = acc.Mem.QueryLua("if KL3DAuto and KL3DAuto.Init then pcall(KL3DAuto.Init) end; " +
                "__KL3D_OUT = (GAutoSpecs and GAutoAdapter and ModThuongNhan and ModKyNangSong and KL3DAuto and KL3DAuto.Step) and 'OK' or 'FAIL'");
            acc.LuaBootstrapped = chk == "OK";
            AppendLog(acc.LuaBootstrapped
                ? string.Format("[PID {0}] Đã nạp AutoLua (dữ liệu GAuto + module) vào game.", acc.Pid)
                : string.Format("[PID {0}] Nạp AutoLua thất bại ({1}).", acc.Pid, chk));
            if (acc.LuaBootstrapped)
            {
                acc.AutoLuaRetryAt = 0;
                acc.LastModuleCfg = string.Empty;
                if (!acc.ResetTamOnFirstLoadDone)
                {
                    acc.ResetTamOnFirstLoadDone = true;
                    ResetTempMemory(acc, "hot_reload");
                }
            }
            return acc.LuaBootstrapped;
        }

        private void PollGameStatus(AccountContext acc)
        {
            if (!EnsureUiHelpersLoaded(acc)) return;
            string raw = acc.Mem.QueryLua("if KL3DUI and KL3DUI.GetStatusString then pcall(KL3DUI.GetStatusString) end");
            if (string.IsNullOrEmpty(raw)) return;

            string[] parts = raw.Split('|');
            if (parts.Length < 9) return;

            int mp;
            if (int.TryParse(parts[1], out mp)) acc.MpPct = mp;
            int.TryParse(parts[2], out acc.LastSceneId);
            acc.LastSceneName = parts[3];
            int.TryParse(parts[4], out acc.LastPosX);
            int.TryParse(parts[5], out acc.LastPosY);

            int petHp, activeIdx;
            int.TryParse(parts[6], out petHp);
            int.TryParse(parts[7], out activeIdx);
            string petListStr = parts[8];

            if (parts.Length >= 13)
            {
                int.TryParse(parts[9], out acc.BagUsed);
                int.TryParse(parts[10], out acc.BagMax);
                acc.IsDead = parts[11] == "1";
                IsDeadConfirmed(acc.IsDead, DateTime.Now, ref acc.DeadSince, 3.0);
                acc.AutoTrainOn = parts[12] == "1";
            }

            if (activeIdx >= 0)
                acc.PetHpText = petHp >= 0 ? (petHp + "%") : "Xuất";
            else
                acc.PetHpText = string.IsNullOrEmpty(petListStr) ? "--" : "Nghỉ";

            if (petListStr != acc.LastPetSignature)
            {
                acc.LastPetSignature = petListStr;
                if (acc == ActiveAccount) UpdatePetComboBoxes(petListStr);
            }
        }

        // ------------------------------------------------------------------
        // Cấu hình theo TỪNG tài khoản (mô hình GAutoFree):
        // - Mỗi ô trên giao diện có khóa cố định theo tên biến ("ui.cboxDanhQuai"), không theo vị trí ô.
        // - Người dùng đổi ô nào thì chỉ ghi ô đó vào (các) tài khoản đang chọn. Vòng chạy chỉ đọc acc.Settings.
        // - Nhân vật mới nhận cấu hình mặc định. Đổi dòng thì đưa màn hình về mặc định rồi mới áp hồ sơ.
        // - Ô dùng chung cho cả Auto (Tốc độ, Bảng mã, Thư mục game, các mục menu) lưu ở khu chung của .ini.
        // ------------------------------------------------------------------
        private const string IniVersion = "2";
        private readonly Dictionary<string, string> _defaults = new Dictionary<string, string>();
        private readonly Dictionary<string, string> _legacyKeyMap = new Dictionary<string, string>();
        private readonly Dictionary<string, string> _legacyKeyMapAlt = new Dictionary<string, string>();
        private readonly HashSet<Control> _globalControls = new HashSet<Control>();
        private AccountContext _writeOnly = null;
        private bool _settingsDirty = false;
        private bool _settingsLoadFailed = false;
        private bool _settingsSaveBlockedLogged = false;
        private readonly Dictionary<int, string> _followLeaders = new Dictionary<int, string>();
        private bool _selSettlePending = false;
        private Label _lblEditing;
        private Button _btnCopyCfg;
        private CheckBox _chkTuTheo;
        private static readonly string[] ListKeys = { "list.lootExclude", "list.lootInclude", "list.discard", "list.sell", "list.nmBuff", "list.nmCustom", "list.attackSkills", "list.buffSkills", "list.skillInfo", "list.timedItems", "list.ptAccept", "list.ptAllow", "list.ptBan", "list.mobPriority", "list.mobIgnore", "list.buy", "list.protect", "list.npcBan", "list.npcSua", "list.npcMua" };

        private static bool IsSettingControl(Control c)
        {
            return c is CheckBox || c is RadioButton || c is NumericUpDown || c is ComboBox || c is TextBox;
        }

        /// <summary>Khóa cố định cho từng ô theo tên biến trong MainForm (thêm/bớt ô không làm lệch khóa).</summary>
        private void BuildControlKeyIndex()
        {
            _controlKeys.Clear();
            var flags = System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic;
            foreach (var f in typeof(MainForm).GetFields(flags))
            {
                object v = f.GetValue(this);
                string baseName = f.Name.TrimStart('_');
                var c = v as Control;
                if (c != null && IsSettingControl(c))
                {
                    if (c == _txtLog || c == _chkTuTheo) continue;
                    _controlKeys[c] = "ui." + baseName;
                    continue;
                }
                var arr = v as CheckBox[];
                if (arr != null)
                    for (int i = 0; i < arr.Length; i++)
                        if (arr[i] != null) _controlKeys[arr[i]] = "ui." + baseName + "." + i;
            }
            _globalControls.Clear();
            foreach (Control g in new Control[] { _numSpeed, _cboEncoding, _txtGameDir })
                if (g != null) { _globalControls.Add(g); _controlKeys[g] = "g." + _controlKeys[g].Substring(3); }
            _moduleKeyLabels.Clear();
            RegisterModuleKey(_cboxQBang, "Q bang hội");
            RegisterModuleKey(_cboxTNFullAuto, "Thương nhân");
            RegisterModuleKey(_cboxTrongTrot, "Trồng trọt");
            RegisterModuleKey(_cboxKhoangDuoc, "Khoáng + Dược");
            RegisterModuleKey(_cboxKhaiKhoang, "Khai khoáng");
            RegisterModuleKey(_cboxHaiDuoc, "Hái dược");
            RegisterModuleKey(_cboxCheDuoc, "Chế Dược");
            RegisterModuleKey(_cboxAcTac, "Ác Tặc");
            RegisterModuleKey(_cboxAcBa, "Ác Bá");
            RegisterModuleKey(_cboxQSM, "Quest Sư Môn");
            RegisterModuleKey(_cboxKyCuoc, "Kỳ Cuộc");
            RegisterModuleKey(_cboxTucCau, "Túc Cầu");
            RegisterModuleKey(_cboxLinhThu, "Linh Thú");
            RegisterModuleKey(_cboxBTD, "Tàng Bảo Đồ");
            RegisterModuleKey(_cboxMoBTD, "Mở Bảo Tàng Đồ");
            RegisterModuleKey(_cboxCauPhuc, "Cầu Phúc");
            RegisterModuleKey(_cboxQ1, "Q1 Tô Châu");
            RegisterModuleKey(_cboxQ2, "Q2 Tô Châu");
            RegisterModuleKey(_cboxQ3, "Q3 Tô Châu");
            RegisterModuleKey(_cboxTrungAc, "Trừng Ác");
            RegisterModuleKey(_cboxTanThu, "Lv28-40");
        }

        private void RegisterModuleKey(Control c, string label)
        {
            string k;
            if (c != null && _controlKeys.TryGetValue(c, out k))
                _moduleKeyLabels[k] = label;
        }

        /// <summary>Bảng đổi khóa .ini kiểu cũ (đường dẫn số thứ tự ô) sang khóa mới. Phải gọi trước khi thêm ô mới vào form.</summary>
        private void BuildLegacyKeyMaps()
        {
            _legacyKeyMap.Clear();
            _legacyKeyMapAlt.Clear();
            CollectLegacy(this, "", _legacyKeyMap);
            // Bản cũ đưa khung "K.N.Sống" lên đầu khi bấm [+] nên có .ini lưu theo thứ tự đó.
            var parent = _pnlKnsDetail != null ? _pnlKnsDetail.Parent : null;
            if (parent != null)
            {
                int oldIdx = parent.Controls.GetChildIndex(_pnlKnsDetail);
                parent.Controls.SetChildIndex(_pnlKnsDetail, 0);
                CollectLegacy(this, "", _legacyKeyMapAlt);
                parent.Controls.SetChildIndex(_pnlKnsDetail, oldIdx);
            }
        }

        private void CollectLegacy(Control parent, string prefix, Dictionary<string, string> map)
        {
            int i = 0;
            foreach (Control c in parent.Controls)
            {
                string key = prefix + "/" + i + c.GetType().Name;
                string nk;
                if (IsSettingControl(c) && _controlKeys.TryGetValue(c, out nk)) map[key] = nk;
                if (c.HasChildren && !(c is NumericUpDown)) CollectLegacy(c, key, map);
                i++;
            }
        }

        private void HookSettingEvents()
        {
            foreach (var kv in _controlKeys)
            {
                Control c = kv.Key;
                if (_globalControls.Contains(c)) { c.TextChanged += (s, e) => { if (!_suppressUiSync) _settingsDirty = true; }; continue; }
                if (c is CheckBox) ((CheckBox)c).CheckedChanged += OnSettingChanged;
                else if (c is RadioButton) ((RadioButton)c).CheckedChanged += OnSettingChanged;
                else if (c is NumericUpDown) ((NumericUpDown)c).ValueChanged += OnSettingChanged;
                else if (c is ComboBox) { ((ComboBox)c).SelectedIndexChanged += OnSettingChanged; c.TextChanged += OnSettingChanged; }
                else c.TextChanged += OnSettingChanged;
            }
            foreach (var mi in new[] { _mUseF1Skill, _mLightMode, _mAutoConfirmScene, _mKMNH, _mAutoPackUpBag, _mExitWhenQuestDone, _mResetAtMidnight, _mAutoHealRepair, _mAutoSwitchPet, _mShowLog })
                mi.CheckedChanged += (s, e) => { if (!_suppressUiSync) _settingsDirty = true; };
        }

        private string ReadControlValue(Control c)
        {
            if (c is CheckBox) return ((CheckBox)c).Checked ? "1" : "0";
            if (c is RadioButton) return ((RadioButton)c).Checked ? "1" : "0";
            if (c is NumericUpDown) return ((NumericUpDown)c).Value.ToString(System.Globalization.CultureInfo.InvariantCulture);
            if (c == _cboTTPlant) return "#" + CropName(((ComboBox)c).Text);
            if (c == _cboCDItem)
            {
                var ci = ((ComboBox)c).SelectedItem as CraftRecipeItem;
                return "#" + (ci != null ? ci.Recipe.Id.ToString(System.Globalization.CultureInfo.InvariantCulture) : "0");
            }
            if (c is ComboBox) return ((ComboBox)c).DropDownStyle == ComboBoxStyle.DropDownList ? "#" + ((ComboBox)c).Text : ((ComboBox)c).Text;
            return c.Text;
        }

        private void ApplyControlValue(Control c, string v)
        {
            try
            {
                if (c is CheckBox) ((CheckBox)c).Checked = v == "1";
                else if (c is RadioButton) { if (v == "1") ((RadioButton)c).Checked = true; }
                else if (c is NumericUpDown)
                {
                    var n = (NumericUpDown)c;
                    decimal d;
                    if (decimal.TryParse(v, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out d))
                        n.Value = Math.Max(n.Minimum, Math.Min(n.Maximum, d));
                }
                else if (c == _cboCDItem)
                {
                    int pid = ParseRecipeId(v);
                    SelectCheDuocRecipeById(pid, ActiveAccount);
                }
                else if (c == _cboCDLoMap)
                {
                    var cb = (ComboBox)c;
                    string txt = v.StartsWith("#") ? v.Substring(1) : v;
                    int idx = cb.Items.IndexOf(txt);
                    if (idx < 0)
                    {
                        int wantId = ParseMapComboId(txt, -999);
                        if (wantId != -999)
                        {
                            for (int i = 0; i < cb.Items.Count; i++)
                                if (ParseMapComboId(cb.Items[i].ToString(), -999) == wantId) { idx = i; break; }
                        }
                        if (idx < 0 && !string.IsNullOrEmpty(txt))
                            idx = cb.Items.Add(txt);
                    }
                    if (idx >= 0) cb.SelectedIndex = idx;
                    else if (cb.Items.Count > 0) cb.SelectedIndex = 0;
                }
                else if (c is ComboBox)
                {
                    var cb = (ComboBox)c;
                    if (v.StartsWith("#"))
                    {
                        int idx = cb.Items.IndexOf(v.Substring(1));
                        if (idx < 0)
                        {
                            // Ô Cây hiện "Gạo (Cấp 2)" nhưng lưu "Gạo"; ô pet lưu chuỗi có thể đã đổi.
                            string want = CropName(v.Substring(1));
                            for (int i = 0; i < cb.Items.Count; i++)
                                if (CropName(cb.Items[i].ToString()) == want) { idx = i; break; }
                        }
                        if (idx >= 0) cb.SelectedIndex = idx;
                        else if (cb.Items.Count > 0) cb.SelectedIndex = 0;
                    }
                    else cb.Text = v;
                }
                else c.Text = v;
            }
            catch { }
        }

        /// <summary>Ghi cấu hình mặc định (giao diện lúc vừa dựng) để làm hồ sơ cho nhân vật mới.</summary>
        private void CaptureDefaults()
        {
            _defaults.Clear();
            foreach (var kv in _controlKeys)
                if (!_globalControls.Contains(kv.Key)) _defaults[kv.Value] = ReadControlValue(kv.Key);
            foreach (string k in ListKeys) _defaults[k] = "";
            _defaults[KeyCDLoSig] = "";
        }

        private void ResetToDefaults(AccountContext acc, bool keepQ12Dem = true)
        {
            string q12Dem = null;
            if (keepQ12Dem) acc.Settings.TryGetValue(KeyQ12Dem, out q12Dem);
            acc.Settings.Clear();
            foreach (var kv in _defaults) acc.Settings[kv.Key] = kv.Value;
            // Danh sách chiêu vừa bị xoá / đổi nhân vật: cho nạp lại từ game
            acc.SkillsAutoLoaded = false;
            acc.LastSkillCount = -1;
            acc.BuffInAtkWarned = false;
            acc.KmnhMocDonWarned = false;
            acc.FSlotNames.Clear();
            acc.SeqStopReasons.Clear();
            acc.SeqTnThieuIdSince = DateTime.MinValue;
            acc.SeqWaitSince = DateTime.MinValue;
            acc.SeqWaitStatus = string.Empty;
            acc.SeqWaitAlarmed = false;
            acc.SeqDeathPaused = false;
            acc.SeqHadAnyModule = false;
            if (!string.IsNullOrEmpty(q12Dem)) acc.Settings[KeyQ12Dem] = q12Dem;
        }

        private string GetListField(string key)
        {
            switch (key)
            {
                case "list.lootExclude": return _lootExcludeList;
                case "list.lootInclude": return _lootIncludeList;
                case "list.discard": return _discardList;
                case "list.sell": return _sellList;
                case "list.nmBuff": return _nmBuffList;
                case "list.attackSkills": return _attackSkillsList;
                case "list.buffSkills": return _buffSkillsList;
                case "list.skillInfo": return _skillInfoList;
                case "list.timedItems": return _timedItemsList;
                case "list.ptAccept": return _ptAcceptList;
                case "list.ptAllow": return _ptAllowList;
                case "list.ptBan": return _ptBanList;
                case "list.mobPriority": return _mobPriorityList;
                case "list.mobIgnore": return _mobIgnoreList;
                case "list.buy": return _buyList;
                case "list.protect": return _protectList;
                case "list.npcBan": return _npcBanSpec;
                case "list.npcSua": return _npcSuaSpec;
                case "list.npcMua": return _npcMuaSpec;
                default: return _nmCustomBuffList;
            }
        }

        private void SetListField(string key, string v)
        {
            switch (key)
            {
                case "list.lootExclude": _lootExcludeList = v; break;
                case "list.lootInclude": _lootIncludeList = v; break;
                case "list.discard": _discardList = v; break;
                case "list.sell": _sellList = v; break;
                case "list.nmBuff": _nmBuffList = v; break;
                case "list.attackSkills": _attackSkillsList = v; break;
                case "list.buffSkills": _buffSkillsList = v; break;
                case "list.skillInfo": _skillInfoList = v; break;
                case "list.timedItems": _timedItemsList = v; break;
                case "list.ptAccept": _ptAcceptList = v; break;
                case "list.ptAllow": _ptAllowList = v; break;
                case "list.ptBan": _ptBanList = v; break;
                case "list.mobPriority": _mobPriorityList = v; break;
                case "list.mobIgnore": _mobIgnoreList = v; break;
                case "list.buy": _buyList = v; break;
                case "list.protect": _protectList = v; break;
                case "list.npcBan": _npcBanSpec = v; break;
                case "list.npcSua": _npcSuaSpec = v; break;
                case "list.npcMua": _npcMuaSpec = v; break;
                default: _nmCustomBuffList = v; break;
            }
        }

        /// <summary>Các tài khoản nhận thay đổi: các dòng đang chọn (bôi xanh) trong danh sách nhân vật.</summary>
        private List<AccountContext> GetTargetAccounts()
        {
            var list = new List<AccountContext>();
            if (_writeOnly != null) { list.Add(_writeOnly); return list; }
            if (_lvChars != null)
                foreach (ListViewItem it in _lvChars.Items)
                    if (it.Selected && it.Tag is int)
                    {
                        var a = GetAccountByPid((int)it.Tag);
                        if (a != null && !list.Contains(a)) list.Add(a);
                    }
            if (list.Count == 0)
            {
                var a = ActiveAccount;
                if (a != null) list.Add(a);
            }
            return list;
        }

        private string TargetNames()
        {
            var names = new List<string>();
            foreach (var a in GetTargetAccounts()) names.Add(a.CharName);
            return names.Count == 0 ? "chưa có nhân vật" : string.Join(", ", names.ToArray());
        }

        /// <summary>Log kèm tên (các) nhân vật đang chọn.</summary>
        private void LogT(string message)
        {
            AppendLog("[" + TargetNames() + "] " + message);
        }

        private void OnSettingChanged(object sender, EventArgs e)
        {
            if (_suppressUiSync) return;
            var c = sender as Control;
            string key;
            if (c == null || !_controlKeys.TryGetValue(c, out key)) return;
            string v = ReadControlValue(c);
            string modLabel;
            bool isModule = _moduleKeyLabels.TryGetValue(key, out modLabel);
            foreach (var a in GetTargetAccounts())
            {
                string prev;
                bool hadPrev = a.Settings.TryGetValue(key, out prev);
                bool prevOn = hadPrev && prev == "1";
                bool newOn = v == "1";
                a.Settings[key] = v;
                if (c == _cboxQBang && !newOn) { a.RetryWaitLastQB = 0; a.RetryWaitAlarmedQB = false; }
                if (c == _cboxQSM && !newOn) { a.RetryWaitLastSM = 0; a.RetryWaitAlarmedSM = false; }
                if (newOn)
                {
                    string seqSub = SeqSubKeyForBox(c);
                    if (seqSub != null) a.SeqStopReasons.Remove(seqSub);
                }
                if (isModule && (!hadPrev || prevOn != newOn))
                    AppendLog(FormatModuleToggleLog(a.CharName, modLabel, newOn, "người dùng", null));
            }
            _settingsDirty = true;
        }

        private void WriteListToTargets(string key)
        {
            string v = GetListField(key);
            foreach (var a in GetTargetAccounts())
            {
                // Chọn nhiều nhân vật khác phái: chỉ chép dấu tích và giây của buff mà nhân vật đó có, không đè cả danh sách
                string own;
                if (key == "list.buffSkills" && a != ActiveAccount && a.Settings.TryGetValue(key, out own))
                    a.Settings[key] = SerializeSkillEntries(MergeBuffTicks(ParseSkillEntries(own), ParseSkillEntries(v)));
                else
                    a.Settings[key] = v;
            }
            _settingsDirty = true;
        }

        /// <summary>Hiện cấu hình của một tài khoản lên giao diện: về mặc định trước, rồi áp hồ sơ.</summary>
        private void ApplyAccountToUi(AccountContext acc)
        {
            _suppressUiSync = true;
            try
            {
                if (acc != null) UpdatePetComboBoxes(acc.LastPetSignature);
                var merged = new Dictionary<string, string>(_defaults);
                if (acc != null) foreach (var kv in acc.Settings) merged[kv.Key] = kv.Value;
                foreach (var kv in _controlKeys)
                {
                    if (_globalControls.Contains(kv.Key)) continue;
                    string v;
                    if (merged.TryGetValue(kv.Value, out v)) ApplyControlValue(kv.Key, v);
                }
                foreach (string k in ListKeys)
                {
                    string v;
                    SetListField(k, merged.TryGetValue(k, out v) ? v : "");
                }
                if (_chkTuTheo != null) _chkTuTheo.Checked = _cboxTheoSau.Checked;
                if (_cboxTrungAc != null) _cboxTrungAc.Checked = false;
                if (_cboxXayDung != null) _cboxXayDung.Checked = false;
                if (_cboxTanThu != null) _cboxTanThu.Checked = false;
                if (_numBuffSec != null) _numBuffSec.Value = 0; // .ini cũ lưu 300: không để nút Thêm đặt nhầm chu kỳ
                RefreshSkillListsUi();
                UpdateMobFilterButtonText(acc);
                // Đảm bảo combo Chế Dược áp đúng công thức & dấu ✓ theo nhân vật (không phụ thuộc thứ tự duyệt _controlKeys)
                if (_cboCDItem != null)
                {
                    string cdKey, cdVal;
                    int wantPid = (_controlKeys.TryGetValue(_cboCDItem, out cdKey) && merged.TryGetValue(cdKey, out cdVal)) ? ParseRecipeId(cdVal) : 0;
                    SelectCheDuocRecipeById(wantPid, acc);
                    UpdateCheDuocLoEnabled();
                }
            }
            finally
            {
                _suppressUiSync = false;
            }
        }

        private void SwitchSelectedAccount(int newPid)
        {
            _selectedPid = newPid;
            var next = ActiveAccount;
            if (next != null)
            {
                ApplyAccountToUi(next);
                AppendLog("Đang chỉnh cấu hình nhân vật: " + next.CharName + " (PID=" + next.Pid + ")");
                RefreshThuongNhanGuiInfo(next);
            }
            UpdateEditingLabel();
            if (_seqOrderRefresh != null) _seqOrderRefresh();
        }

        private void RefreshThuongNhanGuiInfo(AccountContext acc)
        {
            if (_lblTNHomNay == null || _lblTNChieu == null) return;
            if (acc == null || !acc.LuaBootstrapped || acc.Mem == null)
            {
                _lblTNHomNay.Text = "Hôm nay: 0/8";
                _lblTNChieu.Text = "Chiều: --";
                _lblTNChieu.ForeColor = Color.DimGray;
                return;
            }
            try
            {
                string r = acc.Mem.QueryLua("__KL3D_OUT = (ModThuongNhan and ModThuongNhan.GuiInfo) and ModThuongNhan.GuiInfo() or ''");
                if (string.IsNullOrEmpty(r)) return;
                string[] p = r.Split('|');
                if (p.Length >= 4)
                {
                    bool isBack = (p[0] == "BACK");
                    _lblTNHomNay.Text = "Hôm nay: " + p[1] + "/8";
                    _lblTNChieu.Text = (isBack ? "Chiều: VỀ" : "Chiều: ĐI") + " | Đợt: " + p[2] + "/" + p[3];
                    _lblTNChieu.ForeColor = isBack ? Color.DarkOrange : Color.DarkGreen;
                }
            }
            catch { }
        }

        private TabPage BuildThuongNhanPathTab(string tabTitle, string raw, out int stepCount, out string plainText)
        {
            stepCount = 0;
            var sb = new StringBuilder();
            sb.AppendLine("=== " + tabTitle + " ===");

            var page = new TabPage(tabTitle);
            string trimmed = (raw ?? string.Empty).Trim();

            var lblTotal = new Label
            {
                Dock = DockStyle.Bottom,
                Height = 24,
                TextAlign = ContentAlignment.MiddleLeft,
                Padding = new Padding(6, 0, 0, 0),
                Font = new Font(this.Font, FontStyle.Bold)
            };

            if (string.IsNullOrEmpty(trimmed) || trimmed == "NO_PATH" || trimmed == "SAME" || trimmed == "BAD")
            {
                string msg;
                if (trimmed == "BAD") msg = "Chưa nhập ID thành bang hợp lệ.";
                else if (trimmed == "SAME") msg = "Đang ở map đích.";
                else if (trimmed == "NO_PATH") msg = "Không có đường đi giữa 2 map này.";
                else msg = "Không có dữ liệu lộ trình (kiểm tra lại AutoLua).";

                var lblMsg = new Label
                {
                    Dock = DockStyle.Fill,
                    Text = msg,
                    TextAlign = ContentAlignment.MiddleCenter,
                    ForeColor = Color.DarkRed,
                    Font = new Font(this.Font.FontFamily, 9.5f, FontStyle.Regular)
                };
                lblTotal.Text = "Tổng: 0 bước";
                page.Controls.Add(lblMsg);
                page.Controls.Add(lblTotal);
                sb.AppendLine(msg);
                plainText = sb.ToString();
                return page;
            }

            var lv = new ListView
            {
                Dock = DockStyle.Fill,
                View = View.Details,
                FullRowSelect = true,
                GridLines = true,
                HideSelection = false
            };
            lv.Columns.Add("Bước", 44);
            lv.Columns.Add("Đang ở map", 132);
            lv.Columns.Add("Cách đi", 112);
            lv.Columns.Add("Tọa độ cổng/NPC", 98);
            lv.Columns.Add("Sang map", 132);
            lv.Columns.Add("Ghi chú", 110);

            string[] lines = trimmed.Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries);
            for (int i = 0; i < lines.Length; i++)
            {
                string line = lines[i].Trim('\r');
                if (string.IsNullOrEmpty(line)) continue;
                string[] p = line.Split('|');
                if (p.Length < 9) continue;
                stepCount++;
                string curMap = string.Format("{0} ({1})", p[2], p[1]);
                string coord = string.Format("({0}, {1})", p[5], p[6]);
                string nextMap = string.Format("{0} ({1})", p[8], p[7]);
                var item = new ListViewItem(p[0]);
                item.SubItems.Add(curMap);
                item.SubItems.Add(p[3]);
                item.SubItems.Add(coord);
                item.SubItems.Add(nextMap);
                item.SubItems.Add(p[4]);
                lv.Items.Add(item);

                string notePart = string.IsNullOrEmpty(p[4]) ? string.Empty : (" [" + p[4] + "]");
                sb.AppendLine(string.Format("Bước {0}: {1} -> {2} {3} -> {4}{5}", p[0], curMap, p[3], coord, nextMap, notePart));
            }

            lblTotal.Text = string.Format("Tổng: {0} bước", stepCount);
            sb.AppendLine(lblTotal.Text);
            page.Controls.Add(lv);
            page.Controls.Add(lblTotal);
            plainText = sb.ToString();
            return page;
        }

        private void ShowThuongNhanPathPopup(AccountContext acc, int homeId, int friendId)
        {
            string goRaw = acc.Mem.QueryLua(string.Format("__KL3D_OUT = GAutoAdapter.DescribePathEx({0}, {1}, true)", homeId, friendId));
            string backRaw = acc.Mem.QueryLua(string.Format("__KL3D_OUT = GAutoAdapter.DescribePathEx({0}, {1}, true)", friendId, homeId));

            string curSceneStr = acc.Mem.QueryLua("__KL3D_OUT = tostring(GetSceneID and GetSceneID() or -1)");
            int curScene = -1;
            int.TryParse((curSceneStr ?? string.Empty).Trim(), out curScene);

            string guiInfo = acc.Mem.QueryLua("__KL3D_OUT = (ModThuongNhan and ModThuongNhan.GuiInfo) and ModThuongNhan.GuiInfo() or ''");
            bool isBack = !string.IsNullOrEmpty(guiInfo) && guiInfo.StartsWith("BACK|");

            bool hasCurTab = (curScene >= 0 && homeId >= 0 && friendId >= 0 && curScene != homeId && curScene != friendId);
            int curTarget = isBack ? friendId : homeId;
            string curRaw = hasCurTab
                ? acc.Mem.QueryLua(string.Format("__KL3D_OUT = GAutoAdapter.DescribePathEx({0}, {1}, true)", curScene, curTarget))
                : null;

            int goSteps, backSteps, curSteps = 0;
            string goText, backText, curText = string.Empty;

            var tc = new TabControl { Dock = DockStyle.Fill };
            tc.TabPages.Add(BuildThuongNhanPathTab("Chiều ĐI", goRaw, out goSteps, out goText));
            tc.TabPages.Add(BuildThuongNhanPathTab("Chiều VỀ", backRaw, out backSteps, out backText));
            if (hasCurTab)
            {
                string curTitle = string.Format("Từ chỗ đang đứng ({0} -> {1})", curScene, curTarget);
                tc.TabPages.Add(BuildThuongNhanPathTab(curTitle, curRaw, out curSteps, out curText));
            }

            AppendLog(string.Format("Đường đi ĐI: {0} bước, VỀ: {1} bước (Thành mình {2} <-> Thành bạn {3}).", goSteps, backSteps, homeId, friendId));

            var copyAll = new StringBuilder();
            copyAll.AppendLine(string.Format("Thành mình: {0} -> Thành bạn: {1}", homeId, friendId));
            copyAll.AppendLine("Chế độ Thương nhân: không dùng dịch trạm / NPC truyền tống (trừ cổng thành bang)");
            copyAll.AppendLine();
            copyAll.AppendLine(goText);
            copyAll.AppendLine(backText);
            if (hasCurTab) copyAll.AppendLine(curText);
            string fullCopyText = copyAll.ToString();

            string charLabel = string.IsNullOrEmpty(acc.CharName) ? ("PID " + acc.Pid) : acc.CharName;
            using (var dlg = new Form())
            {
                dlg.Text = "Lộ trình Thương nhân - " + charLabel;
                dlg.Size = new Size(668, 440);
                dlg.FormBorderStyle = FormBorderStyle.FixedDialog;
                dlg.StartPosition = FormStartPosition.CenterParent;
                dlg.MaximizeBox = false;
                dlg.MinimizeBox = false;
                dlg.Font = this.Font;

                var pnlTop = new Panel { Dock = DockStyle.Top, Height = 44, Padding = new Padding(10, 6, 10, 4) };
                var lblCities = new Label
                {
                    Text = string.Format("Thành mình: {0}  ->  Thành bạn: {1}", homeId, friendId),
                    Location = new Point(10, 6),
                    AutoSize = true,
                    Font = new Font(this.Font, FontStyle.Bold)
                };
                var lblNote = new Label
                {
                    Text = "Chế độ Thương nhân: không dùng dịch trạm / NPC truyền tống (trừ cổng thành bang)",
                    Location = new Point(10, 24),
                    AutoSize = true,
                    ForeColor = Color.DimGray
                };
                pnlTop.Controls.Add(lblCities);
                pnlTop.Controls.Add(lblNote);

                var pnlBottom = new Panel { Dock = DockStyle.Bottom, Height = 42 };
                var btnCopy = new Button
                {
                    Text = "Sao chép",
                    Size = new Size(92, 28),
                    Location = new Point(456, 7),
                    FlatStyle = FlatStyle.Flat,
                    BackColor = Color.FromArgb(225, 245, 254)
                };
                var btnClose = new Button
                {
                    Text = "Đóng",
                    Size = new Size(84, 28),
                    Location = new Point(556, 7),
                    DialogResult = DialogResult.Cancel
                };
                btnCopy.Click += (s2, e2) =>
                {
                    try
                    {
                        Clipboard.SetText(fullCopyText);
                        btnCopy.Text = "Đã sao chép";
                    }
                    catch { }
                };
                btnClose.Click += (s2, e2) => dlg.Close();
                pnlBottom.Controls.Add(btnCopy);
                pnlBottom.Controls.Add(btnClose);

                var pnlCenter = new Panel { Dock = DockStyle.Fill, Padding = new Padding(8, 2, 8, 2) };
                pnlCenter.Controls.Add(tc);

                dlg.Controls.Add(pnlCenter);
                dlg.Controls.Add(pnlTop);
                dlg.Controls.Add(pnlBottom);
                dlg.CancelButton = btnClose;
                dlg.ShowDialog(this);
            }
        }

        private void EnableActiveAccountAuto()
        {
            var acc = ActiveAccount;
            if (acc == null || acc.IsAutoEnabled) return;
            acc.IsAutoEnabled = true;
            var row = FindRow(acc.Pid);
            if (row != null && !row.Checked) row.Checked = true;
        }

        private ListViewItem FindRow(int pid)
        {
            foreach (ListViewItem it in _lvChars.Items)
                if (it.Tag is int && (int)it.Tag == pid) return it;
            return null;
        }

        /// <summary>Chạy sau khi ListView đổi xong vùng chọn (gom nhiều sự kiện SelectedIndexChanged làm một).</summary>
        private List<ListViewItem> SelectedRows()
        {
            var rows = new List<ListViewItem>();
            foreach (ListViewItem it in _lvChars.Items) if (it.Selected) rows.Add(it);
            return rows;
        }

        private void SettleSelection()
        {
            _selSettlePending = false;
            var rows = SelectedRows();
            if (rows.Count == 0)
            {
                // Luôn giữ ít nhất 1 dòng được chọn để biết đang chỉnh ai.
                var row = FindRow(_selectedPid);
                if (row == null && _lvChars.Items.Count > 0) row = _lvChars.Items[0];
                if (row != null)
                {
                    _suppressPauseLog = true;
                    row.Selected = true;
                    _suppressPauseLog = false;
                    if (row.Tag is int && (int)row.Tag != _selectedPid) SwitchSelectedAccount((int)row.Tag);
                }
                UpdateEditingLabel();
                return;
            }
            int primary = 0;
            var f = _lvChars.FocusedItem;
            if (f != null && f.Selected && f.Tag is int) primary = (int)f.Tag;
            else
            {
                var cur = FindRow(_selectedPid);
                if (cur != null && cur.Selected) primary = _selectedPid;
                else if (rows[0].Tag is int) primary = (int)rows[0].Tag;
            }
            if (primary != 0 && primary != _selectedPid) SwitchSelectedAccount(primary);
            else UpdateEditingLabel();
        }

        private void UpdateEditingLabel()
        {
            if (_lblEditing == null) return;
            var t = GetTargetAccounts();
            string txt;
            Color col;
            if (t.Count == 0) { txt = "Chưa có nhân vật (thay đổi chưa lưu vào ai)"; col = Color.DimGray; }
            else if (t.Count == 1)
            {
                var a0 = t[0];
                bool loggedOut = string.IsNullOrEmpty(a0.CharName) || a0.CharName.StartsWith("(");
                txt = loggedOut && !string.IsNullOrEmpty(a0.ProfileCharName)
                    ? "Đang chỉnh: " + a0.ProfileCharName + " (đã thoát nhân vật)"
                    : "Đang chỉnh: " + a0.CharName;
                col = Color.DarkGreen;
            }
            else
            {
                var names = new List<string>();
                foreach (var a in t) names.Add(a.CharName);
                txt = "Đang chỉnh " + t.Count + " NV: " + string.Join(", ", names.ToArray());
                col = Color.OrangeRed;
            }
            if (_lblEditing.Text != txt) _lblEditing.Text = txt;
            if (_lblEditing.ForeColor != col) _lblEditing.ForeColor = col;
            _toolTip.SetToolTip(_lblEditing, t.Count > 1
                ? "Đang chọn nhiều dòng: mọi thay đổi và nút bấm áp cho TẤT CẢ: " + txt.Substring(txt.IndexOf(':') + 2) + ". Giao diện đang hiện cấu hình của " + (ActiveAccount != null ? ActiveAccount.CharName : "") + "."
                : "Thay đổi trên giao diện chỉ ghi vào nhân vật này. Giữ Ctrl để chọn nhiều dòng.");
        }

        private void BuildEditingBar()
        {
            _lblEditing = new Label { Location = new Point(28, 157), Size = new Size(276, 16), AutoEllipsis = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold), ForeColor = Color.DimGray, Text = "Chưa có nhân vật" };
            _btnCopyCfg = new Button { Text = "Chép cấu hình từ…", Location = new Point(308, 154), Size = new Size(106, 20), FlatStyle = FlatStyle.Flat, Font = new Font("Tahoma", 7.25f), BackColor = Color.FromArgb(225, 240, 255) };
            _toolTip.SetToolTip(_btnCopyCfg, "Chép toàn bộ cấu hình của một nhân vật khác vào (các) nhân vật đang chọn.");
            _btnCopyCfg.Click += (s, e) => ShowCopyMenu();
            Controls.Add(_lblEditing);
            Controls.Add(_btnCopyCfg);
        }

        private void ShowCopyMenu()
        {
            var targets = GetTargetAccounts();
            if (targets.Count == 0) { AppendLog("Chưa có nhân vật nào để chép cấu hình vào."); return; }
            var menu = new ContextMenuStrip();
            var seen = new HashSet<string>();
            foreach (var a in _accounts)
            {
                if (targets.Contains(a) || a.CharName.StartsWith("(")) continue;
                seen.Add(a.CharName);
                var src = a;
                menu.Items.Add(a.CharName + " (đang mở)", null, (s, e) => CopyConfigFrom(src.CharName, new Dictionary<string, string>(src.Settings)));
            }
            foreach (var kv in _savedCharProfiles)
            {
                if (seen.Contains(kv.Key)) continue;
                bool isTarget = false;
                foreach (var t in targets) if (t.CharName == kv.Key) isTarget = true;
                if (isTarget) continue;
                var name = kv.Key;
                var prof = kv.Value;
                menu.Items.Add(name + " (đã lưu)", null, (s, e) => CopyConfigFrom(name, new Dictionary<string, string>(prof)));
            }
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add("Đặt lại MẶC ĐỊNH", null, (s, e) => CopyConfigFrom("mặc định", new Dictionary<string, string>(_defaults)));
            menu.Show(_btnCopyCfg, new Point(0, _btnCopyCfg.Height));
        }

        private void CopyConfigFrom(string srcName, Dictionary<string, string> src)
        {
            var targets = GetTargetAccounts();
            var names = new List<string>();
            foreach (var t in targets) names.Add(t.CharName);
            string who = string.Join(", ", names.ToArray());
            if (MessageBox.Show("Ghi đè TOÀN BỘ cấu hình của: " + who + "\nbằng cấu hình của: " + srcName + "?", "Chép cấu hình",
                    MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
            foreach (var t in targets)
            {
                var prevMods = new Dictionary<string, bool>();
                foreach (var mk in _moduleKeyLabels)
                {
                    string pv;
                    prevMods[mk.Key] = t.Settings.TryGetValue(mk.Key, out pv) && pv == "1";
                }
                ResetToDefaults(t);
                foreach (var kv in src) if (!kv.Key.StartsWith("g.") && !kv.Key.StartsWith("menu.") && !kv.Key.StartsWith("auto.reset0h.") && kv.Key != KeyQ12Dem) t.Settings[kv.Key] = kv.Value;
                foreach (var mk in _moduleKeyLabels)
                {
                    string nv;
                    bool newOn = t.Settings.TryGetValue(mk.Key, out nv) && nv == "1";
                    bool oldOn;
                    prevMods.TryGetValue(mk.Key, out oldOn);
                    if (newOn != oldOn)
                        AppendLog(FormatModuleToggleLog(t.CharName, mk.Value, newOn, "người dùng", "chép cấu hình từ " + srcName));
                }
            }
            ApplyAccountToUi(ActiveAccount);
            _settingsDirty = true;
            AppendLog("Đã chép cấu hình " + srcName + " => " + who);
        }

        private void SwitchProfile(AccountContext acc)
        {
            string oldName = acc.ProfileCharName;
            _savedCharProfiles[oldName] = new Dictionary<string, string>(acc.Settings);
            Dictionary<string, string> prof;
            ResetToDefaults(acc, false);
            bool had = _savedCharProfiles.TryGetValue(acc.CharName, out prof);
            if (had) foreach (var kv in prof) acc.Settings[kv.Key] = kv.Value;
            acc.ProfileCharName = acc.CharName;
            _savedCharProfiles[acc.CharName] = new Dictionary<string, string>(acc.Settings);
            _settingsDirty = true;

            // Trạng thái chạy của nhân vật cũ không được mang sang
            acc.ModuleStatus = string.Empty;
            acc.LastModuleCfg = string.Empty;   // buộc đẩy lại cấu hình module của nhân vật mới
            acc.IsDead = false;
            acc.DeadSince = DateTime.MinValue;
            acc.LastDeathState = string.Empty;
            acc.RetryWaitLastQB = 0;
            acc.RetryWaitAlarmedQB = false;
            acc.RetryWaitLastSM = 0;
            acc.RetryWaitAlarmedSM = false;
            acc.SoftExitRequestedAt = DateTime.MinValue;
            acc.SoftExitReason = string.Empty;
            acc.PauseFightUntil = 0;
            acc.AutoTrainOn = false;
            ResetIdleTrack(acc);
            acc.IdleLogSince = DateTime.MinValue;
            acc.IdleLogSig = string.Empty;
            acc.IdleLogged = false;
            acc.CoreBanSince = DateTime.MinValue;
            acc.CoreBanLogged = false;
            acc.DeathAlarmed = false;
            acc.TeamAcceptAt = DateTime.MinValue;
            acc.TeamStrangerLogged = string.Empty;
            acc.TeamAcceptErrAt = DateTime.MinValue;
            acc.MySelfGapSinceName = false;
            acc.GhostSince = DateTime.MinValue;
            acc.GhostName = string.Empty;
            acc.GhostAlarmed = false;
            if (acc.GhostTest)
                AppendLog(string.Format("[GHOST][TEST] Hủy thử ({0}): đổi nhân vật", oldName));
            acc.GhostTest = false;
            acc.GhostTestEnding = false;
            acc.GhostTestStart = DateTime.MinValue;
            acc.GhostTestSceneAt = DateTime.MinValue;
            acc.GhostTestPollAt = 0;
            acc.LearnedCraftIds.Clear();
            acc.SummonMap = -1;
            acc.SummonX = 0;
            acc.SummonY = 0;
            acc.SummonUntil = DateTime.MinValue;
            acc.NoGroupKeyLogged = false;
            acc.HotkeyPrevFightMode = string.Empty;
            ClearGoState(acc, "GO: dừng đi tới " + acc.GoName + " (đổi nhân vật).");
            try
            {
                if (acc.Mem.IsCoreInjected())
                    acc.Mem.ExecuteLua("if KL3DUI and KL3DUI.SetAutoTrain then pcall(KL3DUI.SetAutoTrain, false) end; " +
                        "if ModThuongNhan and ModThuongNhan.Reset then pcall(ModThuongNhan.Reset) end; " +
                        "if ModKyNangSong then if ModKyNangSong.ResetKhoangDuoc then pcall(ModKyNangSong.ResetKhoangDuoc) end; if ModKyNangSong.ResetTrongTrot then pcall(ModKyNangSong.ResetTrongTrot) end end; " +
                        "if ModQBang and ModQBang.Reset then pcall(ModQBang.Reset) end; " +
                        "if ModTangBaoDo and ModTangBaoDo.Reset then pcall(ModTangBaoDo.Reset) end; " +
                        "if ModCheDuoc and ModCheDuoc.Reset then pcall(ModCheDuoc.Reset) end");
            }
            catch { }
            AppendLog(string.Format("[PID {0}] Đổi nhân vật {1} -> {2}: đã cất hồ sơ {1}, {3}.", acc.Pid, oldName, acc.CharName,
                had ? "nạp hồ sơ riêng của " + acc.CharName : acc.CharName + " chưa có hồ sơ nên dùng cấu hình MẶC ĐỊNH"));
            if (acc == ActiveAccount) ApplyAccountToUi(acc);
        }

        private void RememberProfile(AccountContext acc)
        {
            // Lưu theo nhân vật SỞ HỮU cấu hình (ProfileCharName), không theo tên đang đọc được:
            // lúc đăng xuất / đã đổi sang nhân vật khác thì tên đang đọc không còn là chủ của Settings.
            if (acc == null || string.IsNullOrEmpty(acc.ProfileCharName) || !acc.HasLoadedSavedProfile) return;
            _savedCharProfiles[acc.ProfileCharName] = new Dictionary<string, string>(acc.Settings);
        }

        private void SaveSettings()
        {
            if (_settingsLoadFailed)
            {
                if (!_settingsSaveBlockedLogged)
                {
                    _settingsSaveBlockedLogged = true;
                    AppendLog("Bỏ qua lưu cấu hình vì đọc KL3DAuto.ini thất bại lúc khởi động.");
                }
                _settingsDirty = false;
                return;
            }
            foreach (var acc in _accounts) RememberProfile(acc);

            if (File.Exists(_settingsPath) && !File.Exists(_settingsPath + ".bak"))
            {
                try { File.Copy(_settingsPath, _settingsPath + ".bak"); } catch { }
            }

            var sb = new StringBuilder();
            sb.Append("ini.version=").Append(IniVersion).Append("\r\n");
            foreach (var g in _globalControls)
                sb.Append(_controlKeys[g]).Append('=').Append(Escape(ReadControlValue(g))).Append("\r\n");
            sb.Append("menu.useF1=").Append(_mUseF1Skill.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.light=").Append(_mLightMode.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.confirm=").Append(_mAutoConfirmScene.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.kmnh=").Append(_mKMNH.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.autopackup=").Append(_mAutoPackUpBag != null && _mAutoPackUpBag.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.exitdone=").Append(_mExitWhenQuestDone != null && _mExitWhenQuestDone.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.reset0h=").Append(_mResetAtMidnight != null && _mResetAtMidnight.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.healrepair=").Append(_mAutoHealRepair != null && _mAutoHealRepair.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.autoswitchpet=").Append(_mAutoSwitchPet != null && _mAutoSwitchPet.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.bankstore=").Append((_bankStoreNames ?? "").Replace("\r", "").Replace("\n", "")).Append("\r\n");
            sb.Append("menu.trainspeed=").Append(_mTrainSpeed.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.accframe=").Append(_accFrameCollapsed ? "1" : "0").Append("\r\n");
            sb.Append("menu.log=").Append(_mShowLog.Checked ? "1" : "0").Append("\r\n");
            foreach (var kv in _groupKeys)
                if (!string.IsNullOrEmpty(kv.Value))
                    sb.Append("group.key.").Append(kv.Key).Append('=').Append(Escape(kv.Value)).Append("\r\n");

            WriteHotkeyIniSection(sb);

            foreach (var prof in _savedCharProfiles)
            {
                sb.Append("[Char:").Append(Escape(prof.Key)).Append("]\r\n");
                foreach (var kv in prof.Value)
                    sb.Append(kv.Key).Append('=').Append(Escape(kv.Value)).Append("\r\n");
            }
            string tmp = _settingsPath + ".tmp";
            File.WriteAllText(tmp, sb.ToString(), Encoding.UTF8);
            if (File.Exists(_settingsPath))
                File.Replace(tmp, _settingsPath, _settingsPath + ".bak");
            else
                File.Move(tmp, _settingsPath);
            _settingsDirty = false;
        }

        private static string Escape(string v) { return (v ?? "").Replace("\\", "\\\\").Replace("\r", "").Replace("\n", "\\n"); }
        private static string Unescape(string v)
        {
            if (string.IsNullOrEmpty(v)) return "";
            var sb = new StringBuilder(v.Length);
            for (int i = 0; i < v.Length; i++)
            {
                char c = v[i];
                if (c == '\\' && i + 1 < v.Length)
                {
                    char next = v[i + 1];
                    if (next == 'n') { sb.Append('\n'); i++; continue; }
                    if (next == '\\') { sb.Append('\\'); i++; continue; }
                }
                sb.Append(c);
            }
            return sb.ToString();
        }

        /// <summary>Đổi một bộ khóa kiểu cũ (đường dẫn số) sang khóa mới. Chỉ giữ ô riêng của nhân vật (bỏ ô chung, menu).</summary>
        private Dictionary<string, string> MigrateLegacy(Dictionary<string, string> raw, bool keepGlobal)
        {
            var res = new Dictionary<string, string>();
            // Thứ tự bố cục phụ trước, bố cục chuẩn sau (ghi đè) để ưu tiên bố cục chuẩn.
            foreach (var map in new[] { _legacyKeyMapAlt, _legacyKeyMap })
                foreach (var kv in raw)
                {
                    string nk;
                    if (!map.TryGetValue(kv.Key, out nk)) continue;
                    bool isGlobal = nk.StartsWith("g.");
                    if (isGlobal == keepGlobal) res[nk] = kv.Value;
                }
            foreach (var kv in raw)
            {
                if (!keepGlobal && kv.Key.StartsWith("list.")) res[kv.Key] = kv.Value;
                if (keepGlobal && (kv.Key.StartsWith("menu.") || kv.Key.StartsWith("group.key."))) res[kv.Key] = kv.Value;
            }
            return res;
        }

        private void LoadSettings()
        {
            try
            {
                if (!File.Exists(_settingsPath)) return;
                var globalMap = new Dictionary<string, string>();
                var hotkeyMap = new Dictionary<string, string>();
                var rawProfiles = new Dictionary<string, Dictionary<string, string>>();
                Dictionary<string, string> targetMap = globalMap;
                foreach (string line in File.ReadAllLines(_settingsPath, Encoding.UTF8))
                {
                    if (line == "[Hotkey]")
                    {
                        targetMap = hotkeyMap;
                        continue;
                    }
                    if (line.StartsWith("[Char:") && line.EndsWith("]"))
                    {
                        string cname = Unescape(line.Substring(6, line.Length - 7));
                        targetMap = new Dictionary<string, string>();
                        rawProfiles[cname] = targetMap;
                        continue;
                    }
                    int eq = line.IndexOf('=');
                    if (eq > 0) targetMap[line.Substring(0, eq)] = Unescape(line.Substring(eq + 1));
                }

                string ver;
                bool legacy = !globalMap.TryGetValue("ini.version", out ver) || ver != IniVersion;
                if (legacy)
                {
                    try { File.Copy(_settingsPath, _settingsPath + ".bak", true); } catch { }
                    globalMap = MigrateLegacy(globalMap, true);
                    foreach (var p in rawProfiles)
                    {
                        var prof = new Dictionary<string, string>(_defaults);
                        foreach (var kv in MigrateLegacy(p.Value, false)) prof[kv.Key] = kv.Value;
                        _savedCharProfiles[p.Key] = prof;
                    }
                    _settingsDirty = true;
                    AppendLog("Đã chuyển KL3DAuto.ini sang kiểu mới (lưu theo tên ô, riêng từng nhân vật). Bản cũ: KL3DAuto.ini.bak");
                }
                else
                {
                    foreach (var p in rawProfiles)
                    {
                        var prof = new Dictionary<string, string>(_defaults);
                        foreach (var kv in p.Value) prof[kv.Key] = kv.Value;
                        _savedCharProfiles[p.Key] = prof;
                    }
                }

                _suppressUiSync = true;
                try
                {
                    foreach (var g in _globalControls)
                    {
                        string v;
                        if (globalMap.TryGetValue(_controlKeys[g], out v)) ApplyControlValue(g, v);
                    }
                    string s;
                    if (globalMap.TryGetValue("menu.useF1", out s)) _mUseF1Skill.Checked = s == "1";
                    if (globalMap.TryGetValue("menu.light", out s)) _mLightMode.Checked = s == "1";
                    if (globalMap.TryGetValue("menu.confirm", out s)) _mAutoConfirmScene.Checked = s == "1";
                    if (globalMap.TryGetValue("menu.kmnh", out s)) _mKMNH.Checked = s == "1";
                    if (_mAutoPackUpBag != null && globalMap.TryGetValue("menu.autopackup", out s)) _mAutoPackUpBag.Checked = s == "1";
                    if (_mExitWhenQuestDone != null && globalMap.TryGetValue("menu.exitdone", out s)) _mExitWhenQuestDone.Checked = s == "1";
                    if (_mResetAtMidnight != null && globalMap.TryGetValue("menu.reset0h", out s)) _mResetAtMidnight.Checked = s == "1";
                    if (_mExitWhenQuestDone != null && _mResetAtMidnight != null && _mExitWhenQuestDone.Checked && _mResetAtMidnight.Checked)
                        _mExitWhenQuestDone.Checked = false;
                    if (_mAutoHealRepair != null && globalMap.TryGetValue("menu.healrepair", out s)) _mAutoHealRepair.Checked = s == "1";
                    if (_mAutoSwitchPet != null && globalMap.TryGetValue("menu.autoswitchpet", out s)) _mAutoSwitchPet.Checked = s == "1";
                    if (globalMap.TryGetValue("menu.bankstore", out s)) _bankStoreNames = s ?? "";
                    if (globalMap.TryGetValue("menu.trainspeed", out s)) _mTrainSpeed.Checked = s == "1";
                    if (globalMap.TryGetValue("menu.accframe", out s)) _accFrameCollapsed = s == "1";
                    if (globalMap.TryGetValue("menu.log", out s)) _mShowLog.Checked = s == "1";
                    _groupKeys.Clear();
                    foreach (var kv in globalMap)
                    {
                        if (kv.Key.StartsWith("group.key."))
                        {
                            int gNo;
                            if (int.TryParse(kv.Key.Substring("group.key.".Length), out gNo) && gNo > 0 && !string.IsNullOrEmpty(kv.Value))
                                _groupKeys[gNo] = kv.Value;
                        }
                    }
                    ApplyEncoding();
                    ApplyLoadedHotkeys(hotkeyMap);
                }
                finally { _suppressUiSync = false; }
                RelayoutForm();
                AppendLog("Đã nạp cấu hình: " + _settingsPath + " (" + _savedCharProfiles.Count + " hồ sơ nhân vật)");
            }
            catch (Exception ex)
            {
                _settingsLoadFailed = true;
                AppendLog("Không đọc được cấu hình: " + ex.Message + " (tắt lưu đè cấu hình trong phiên này).");
            }
        }

        private void UpdatePetComboBoxes(string petListStr)
        {
            bool old = _suppressUiSync;
            _suppressUiSync = true;
            try
            {
                var acc = ActiveAccount;
                string prevXuat = PetPref(acc, _cboXuatPet, "Không xuất");
                string prevCS = PetPref(acc, _cboPetCS, "Không có");
                string prevHT = PetPref(acc, _cboPetHT, "Không có");

                _cboXuatPet.Items.Clear();
                _cboXuatPet.Items.Add("Không xuất");
                _cboPetCS.Items.Clear();
                _cboPetCS.Items.Add("Không có");
                _cboPetHT.Items.Clear();
                _cboPetHT.Items.Add("Không có");

                if (!string.IsNullOrEmpty(petListStr))
                {
                    foreach (string entry in petListStr.Split(';'))
                    {
                        if (string.IsNullOrEmpty(entry)) continue;
                        _cboXuatPet.Items.Add(entry);
                        _cboPetCS.Items.Add(entry);
                        _cboPetHT.Items.Add(entry);
                    }
                }

                int idxXuat = _cboXuatPet.Items.IndexOf(prevXuat);
                _cboXuatPet.SelectedIndex = idxXuat >= 0 ? idxXuat : 0;
                int idxCs = _cboPetCS.Items.IndexOf(prevCS);
                _cboPetCS.SelectedIndex = idxCs >= 0 ? idxCs : 0;
                int idxHt = _cboPetHT.Items.IndexOf(prevHT);
                _cboPetHT.SelectedIndex = idxHt >= 0 ? idxHt : 0;
            }
            finally { _suppressUiSync = old; }
        }

        /// <summary>Pet đã chọn của nhân vật (theo hồ sơ của nhân vật, không theo màn hình).</summary>
        private string PetPref(AccountContext acc, ComboBox cbo, string none)
        {
            if (acc != null)
            {
                string s = GetS(acc.Settings, cbo, "");
                if (!string.IsNullOrEmpty(s)) return s;
            }
            return cbo.SelectedItem != null ? cbo.SelectedItem.ToString() : none;
        }

        /// <summary>Chỉ số pet trong hồ sơ: "2:Tên" -> 2; không chọn -> -1.</summary>
        private int GetPetIdx(Dictionary<string, string> map, ComboBox cbo, AccountContext acc)
        {
            string s = GetS(map, cbo, "");
            if (string.IsNullOrEmpty(s) || s.StartsWith("Không")) return -1;
            int colon = s.IndexOf(':');
            int idx;
            if (colon > 0 && int.TryParse(s.Substring(0, colon), out idx)) return idx;
            if (acc != null && !string.IsNullOrEmpty(acc.LastPetSignature))
            {
                int i = 0;
                foreach (string entry in acc.LastPetSignature.Split(';'))
                {
                    if (string.IsNullOrEmpty(entry)) continue;
                    if (entry == s) return i;
                    i++;
                }
            }
            return -1;
        }

        private static int ParseMapComboId(string txt, int fallback)
        {
            if (string.IsNullOrEmpty(txt)) return fallback;
            int dash = txt.IndexOf('-');
            string numPart = dash > 0 ? txt.Substring(0, dash).Trim() : txt.Trim();
            int id;
            return int.TryParse(numPart, out id) ? id : fallback;
        }

        private void FetchCurrentMapAndCoords()
        {
            var acc = ActiveAccount;
            if (acc == null || !acc.Mem.IsCoreInjected())
            {
                AppendLog("Chưa gắn kết vào game để lấy tọa độ.");
                return;
            }
            PollGameStatus(acc);
            _writeOnly = acc;
            try
            {
            if (acc.LastSceneId >= 0)
            {
                string mapLabel = string.IsNullOrEmpty(acc.LastSceneName)
                    ? acc.LastSceneId.ToString()
                    : string.Format("{0} - {1}", acc.LastSceneId, acc.LastSceneName);
                if (!_cboMap.Items.Contains(mapLabel))
                    _cboMap.Items.Insert(0, mapLabel);
                _cboMap.Text = mapLabel;
            }
            _numTrainX.Value = Math.Max(_numTrainX.Minimum, Math.Min(_numTrainX.Maximum, acc.LastPosX));
            _numTrainY.Value = Math.Max(_numTrainY.Minimum, Math.Min(_numTrainY.Maximum, acc.LastPosY));
            }
            finally { _writeOnly = null; }
            string msg = string.Format("[{0}] Lấy tọa độ: {1} ({2}, {3})", acc.CharName, _cboMap.Text, _numTrainX.Value, _numTrainY.Value);
            AppendLog(msg);
        }

        private void FetchTrongTrotNpc(int slot)
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureAutoLuaLoaded(acc))
            {
                AppendLog("Chưa gắn kết vào game để lấy thông tin NPC Trồng trọt.");
                return;
            }
            string raw = acc.Mem.QueryLua("if ModKyNangSong and ModKyNangSong.GetTargetNpcInfo then pcall(ModKyNangSong.GetTargetNpcInfo) end");
            if (string.IsNullOrEmpty(raw))
            {
                AppendLog("Không đọc được thông tin NPC Trồng trọt.");
                return;
            }
            string[] p = raw.Split('|');
            if (p.Length < 3) return;
            if (p[0] == "ERR")
            {
                AppendLog(string.Format("[{0}] Lấy NPC {1}: không tìm thấy Người Rơm đang chọn / đang mở hội thoại (trong vòng 12 ô). Hãy đứng cạnh Người Rơm, bấm chọn nó rồi bấm Lấy {1}.", acc.CharName, slot));
                return;
            }
            int x = 0, y = 0;
            int.TryParse(p[1], out x);
            int.TryParse(p[2], out y);
            _writeOnly = acc;   // tọa độ NPC chỉ ghi vào nhân vật vừa đọc, kể cả khi đang chọn nhiều dòng
            try
            {
            if (slot == 1)
            {
                _txtTTNpc1Name.Text = p[0];
                _numTTNpc1X.Value = Math.Max(_numTTNpc1X.Minimum, Math.Min(_numTTNpc1X.Maximum, x));
                _numTTNpc1Y.Value = Math.Max(_numTTNpc1Y.Minimum, Math.Min(_numTTNpc1Y.Maximum, y));
            }
            else
            {
                _txtTTNpc2Name.Text = p[0];
                _numTTNpc2X.Value = Math.Max(_numTTNpc2X.Minimum, Math.Min(_numTTNpc2X.Maximum, x));
                _numTTNpc2Y.Value = Math.Max(_numTTNpc2Y.Minimum, Math.Min(_numTTNpc2Y.Maximum, y));
            }
            }
            finally { _writeOnly = null; }
            string src = p.Length >= 5 ? p[4] : "";
            AppendLog(string.Format("[{0}] Trồng trọt NPC {1}: {2} ({3}, {4}){5}", acc.CharName, slot, string.IsNullOrEmpty(p[0]) ? "(gần nhất)" : p[0], x, y,
                src == "core_cu" ? " - Core.dll cũ: tọa độ là vị trí nhân vật, nên tắt game và mở lại để dùng Core mới"
                : (string.IsNullOrEmpty(src) ? "" : " - nguồn: " + src)));
        }

        private void DiagTrippers()
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureAutoLuaLoaded(acc))
            {
                AppendLog("Chưa gắn kết vào game để dò bọc.");
                return;
            }
            string raw = acc.Mem.QueryLua("if ModKyNangSong and ModKyNangSong.DiagTrippers then pcall(ModKyNangSong.DiagTrippers) end");
            if (string.IsNullOrEmpty(raw))
                AppendLog("Dò bọc: không có kết quả (Lua chưa nạp bản mới?).");
            else if (raw.Contains("Core=NOAPI"))
                AppendLog("Dò bọc: Core.dll trong game là bản cũ. Tắt game, chạy Build_Auto.bat rồi mở lại game. (" + raw + ")");
            else
                AppendLog("Dò bọc: " + raw);
        }

        private void DiagBank()
        {
            var acc = ActiveAccount;
            if (acc == null || !acc.Mem.IsCoreInjected())
            {
                AppendLog("Dò thương khố: chưa gắn kết vào game.");
                return;
            }
            acc.LuaStampCheckAt = 0;
            CheckLuaFilesChanged(acc);
            acc.HelperRetryAt = 0;
            if (!EnsureUiHelpersLoaded(acc))
            {
                AppendLog("Dò thương khố: chưa nạp được kl3d_ui_helpers.lua.");
                return;
            }
            string raw = acc.Mem.QueryLua("if KL3DUI and KL3DUI.DiagBank then pcall(KL3DUI.DiagBank) end");
            if (string.IsNullOrEmpty(raw))
            {
                AppendLog("[" + acc.CharName + "] Dò thương khố: không có kết quả (Lua chưa nạp bản mới?).");
                return;
            }
            bool needCheck = false;
            foreach (string line in raw.Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries))
            {
                string trimmed = line.Trim('\r');
                if (trimmed == "DIAG_BANK_PENDING") { needCheck = true; continue; }
                if (!string.IsNullOrEmpty(trimmed))
                    AppendLog("[" + acc.CharName + "] [DiagBank] " + trimmed);
            }
            if (needCheck)
            {
                int targetPid = acc.Pid;
                var t = new Timer { Interval = 2200 };
                t.Tick += (s2, e2) =>
                {
                    t.Stop();
                    t.Dispose();
                    if (IsDisposed) return;
                    var a2 = GetAccountByPid(targetPid);
                    if (a2 == null || !a2.Mem.IsCoreInjected()) return;
                    string chk = a2.Mem.QueryLua("if KL3DUI and KL3DUI.DiagBankCheck then pcall(KL3DUI.DiagBankCheck) end");
                    if (string.IsNullOrEmpty(chk))
                    {
                        AppendLog("[" + a2.CharName + "] [DiagBank] Sau 2s: không đọc được kết quả kiểm tra.");
                        return;
                    }
                    foreach (string line in chk.Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries))
                    {
                        string trimmed = line.Trim('\r');
                        if (!string.IsNullOrEmpty(trimmed))
                            AppendLog("[" + a2.CharName + "] [DiagBank] " + trimmed);
                    }
                };
                t.Start();
            }
        }

        /// <summary>Lên bãi: mỗi nhân vật đang chọn chạy tới bãi trong cấu hình RIÊNG của nó.</summary>
        private void MoveToTrainSpot()
        {
            var targets = GetTargetAccounts();
            if (targets.Count == 0) { AppendLog("Chưa gắn kết vào game để lên bãi."); return; }
            foreach (var acc in targets)
            {
                if (!acc.Mem.IsCoreInjected()) { AppendLog("[" + acc.CharName + "] Chưa gắn kết vào game để lên bãi."); continue; }
                var cfg = ReadConfigFromDict(acc.Settings, acc);
                int targetMap = cfg.TrainMap;
                int tx = cfg.TrainX, ty = cfg.TrainY;
                if (targetMap < 0 || targetMap == acc.LastSceneId)
                {
                    acc.Mem.ExecuteLua(string.Format("if type(AutoRunToTarget)=='function' then pcall(AutoRunToTarget, {0}, {1}, (type(GetSceneID)=='function' and GetSceneID()) or 0) end", tx, ty));
                    AppendLog(string.Format("[{0}] Đang chạy lên bãi ({1}, {2}) trong bản đồ hiện tại.", acc.CharName, tx, ty));
                }
                else
                {
                    EnsureAutoLuaLoaded(acc);
                    acc.Mem.ExecuteLua(string.Format("if GAutoAdapter and GAutoAdapter.MoveTo then pcall(GAutoAdapter.MoveTo, {0}, {1}, {2}, {3}) elseif type(AutoRunToTarget)=='function' then pcall(AutoRunToTarget, {0}, {1}, {2}) end", tx, ty, targetMap, NowMs()));
                    AppendLog(string.Format("[{0}] Đang di chuyển tới Map {1} ({2}, {3}).", acc.CharName, targetMap, tx, ty));
                }
            }
        }

        private void TriggerManualHeal()
        {
            var acc = ActiveAccount;
            if (acc == null) { AppendLog("Chưa có nhân vật nào để hồi phục."); return; }
            acc.LuaStampCheckAt = 0;
            CheckLuaFilesChanged(acc);
            acc.HelperRetryAt = 0;
            if (!EnsureUiHelpersLoaded(acc)) return;
            int hpT = _numHP.Value > 0 ? (int)_numHP.Value : 99;
            int mpT = _numMP.Value > 0 ? (int)_numMP.Value : 99;
            int petT = _numPetHP.Value > 0 ? (int)_numPetHP.Value : 99;
            string used = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoEat then pcall(KL3DUI.AutoEat, {0}, {1}, {2}, {3}, true) end", hpT, mpT, petT, NowMs()));
            if (used == "MOUNTED")
                AppendLog("Đang cưỡi ngựa, xuống ngựa rồi mới uống được thuốc.");
            else
                AppendLog(string.IsNullOrEmpty(used) ? "Chưa thấy thuốc hồi phục phù hợp." : "Đã dùng hồi phục: " + used);
        }

        private void EditItemListDialog(string title, ref string currentCsv, string listKey)
        {
            using (var dlg = new Form { Text = title, Size = new Size(340, 170), StartPosition = FormStartPosition.CenterParent, FormBorderStyle = FormBorderStyle.FixedDialog, MaximizeBox = false, MinimizeBox = false })
            {
                var txt = new TextBox { Location = new Point(10, 10), Size = new Size(304, 76), Multiline = true, Text = currentCsv };
                var btnOk = new Button { Text = "Lưu", DialogResult = DialogResult.OK, Location = new Point(156, 96), Width = 75 };
                var btnCancel = new Button { Text = "Hủy", DialogResult = DialogResult.Cancel, Location = new Point(239, 96), Width = 75 };
                dlg.Controls.AddRange(new Control[] { txt, btnOk, btnCancel });
                dlg.AcceptButton = btnOk;
                if (dlg.ShowDialog(this) == DialogResult.OK)
                {
                    currentCsv = txt.Text.Trim();
                    WriteListToTargets(listKey);
                    LogT("Đã cập nhật " + title);
                }
            }
        }

        // ---- FIGHT-01 (46g): Ưu tiên / Bỏ qua quái theo nhân vật ----
        private static string NormalizeMobList(string raw)
        {
            if (string.IsNullOrEmpty(raw)) return string.Empty;
            var items = new List<string>();
            foreach (string line in raw.Split(new[] { '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
            {
                string t = line.Replace("|", "").Trim();
                if (t.Length > 0) items.Add(t);
            }
            return string.Join("|", items.ToArray());
        }

        private static int CountPipeItems(string pipeList)
        {
            if (string.IsNullOrEmpty(pipeList)) return 0;
            int n = 0;
            foreach (string part in pipeList.Split('|'))
                if (!string.IsNullOrEmpty(part.Trim())) n++;
            return n;
        }

        private void UpdateMobFilterButtonText(AccountContext acc)
        {
            if (_btnMobFilter == null) return;
            string prio = acc != null ? GetL(acc.Settings, "list.mobPriority") : _mobPriorityList;
            string ign = acc != null ? GetL(acc.Settings, "list.mobIgnore") : _mobIgnoreList;
            int nPrio = CountPipeItems(prio);
            int nIgn = CountPipeItems(ign);
            _btnMobFilter.Text = (nPrio == 0 && nIgn == 0)
                ? "Ưu tiên/Bỏ qua..."
                : string.Format("Ưu tiên {0} / Bỏ qua {1}", nPrio, nIgn);
        }

        private void ShowMobFilterDialog()
        {
            var acc = ActiveAccount;
            if (acc == null)
            {
                AppendLog("Ưu tiên/Bỏ qua: hãy chọn một nhân vật trước.");
                return;
            }
            string curPrio = GetL(acc.Settings, "list.mobPriority").Replace("|", "\r\n");
            string curIgn = GetL(acc.Settings, "list.mobIgnore").Replace("|", "\r\n");
            using (var dlg = new Form
            {
                Text = "Ưu tiên / Bỏ qua quái - " + acc.CharName,
                ClientSize = new Size(360, 274),
                StartPosition = FormStartPosition.CenterParent,
                FormBorderStyle = FormBorderStyle.FixedDialog,
                MaximizeBox = false,
                MinimizeBox = false,
                ShowInTaskbar = false,
                Font = Font
            })
            {
                var lblPrio = new Label { Text = "Ưu tiên (mỗi dòng 1 tên)", Location = new Point(10, 10), AutoSize = true };
                var txtPrio = new TextBox { Location = new Point(10, 28), Size = new Size(340, 90), Multiline = true, AcceptsReturn = true, ScrollBars = ScrollBars.Vertical, Text = curPrio };
                var lblIgn = new Label { Text = "Bỏ qua (mỗi dòng 1 tên)", Location = new Point(10, 126), AutoSize = true };
                var txtIgn = new TextBox { Location = new Point(10, 144), Size = new Size(340, 90), Multiline = true, AcceptsReturn = true, ScrollBars = ScrollBars.Vertical, Text = curIgn };
                var btnSave = new Button { Text = "Lưu", DialogResult = DialogResult.OK, Location = new Point(194, 242), Size = new Size(74, 24) };
                var btnCancel = new Button { Text = "Huỷ", DialogResult = DialogResult.Cancel, Location = new Point(276, 242), Size = new Size(74, 24) };
                dlg.Controls.AddRange(new Control[] { lblPrio, txtPrio, lblIgn, txtIgn, btnSave, btnCancel });
                dlg.CancelButton = btnCancel;
                if (dlg.ShowDialog(this) == DialogResult.OK)
                {
                    string newPrio = NormalizeMobList(txtPrio.Text);
                    string newIgn = NormalizeMobList(txtIgn.Text);
                    acc.Settings["list.mobPriority"] = newPrio;
                    acc.Settings["list.mobIgnore"] = newIgn;
                    _mobPriorityList = newPrio;
                    _mobIgnoreList = newIgn;
                    _settingsDirty = true;
                    RememberProfile(acc);
                    try { SaveSettings(); } catch (Exception ex) { AppendLog("Không lưu được cấu hình: " + ex.Message); }
                    UpdateMobFilterButtonText(acc);
                    AppendLog(string.Format("[{0}] Đã lưu danh sách quái: Ưu tiên {1} / Bỏ qua {2}.", acc.CharName, CountPipeItems(newPrio), CountPipeItems(newIgn)));
                }
            }
        }

        // ---- GO-01 (46h): Menu Go tự khai điểm đến ----
        private void EnsureGoFileExists()
        {
            try
            {
                if (!File.Exists(_goFilePath))
                {
                    string sample = "# Menu Go: mỗi dòng  Tên hiển thị|mapId|x|y\r\n" +
                                    "# Ví dụ: Tô Châu - Tiền trang|1|200|150\r\n";
                    File.WriteAllText(_goFilePath, sample, Encoding.UTF8);
                }
            }
            catch (Exception ex)
            {
                AppendLog("GO: không tạo được file KL3DAuto.Go.txt: " + ex.Message);
            }
        }

        private void PopulateGoMenu(ToolStripMenuItem mGo)
        {
            if (mGo == null) return;
            mGo.DropDownItems.Clear();
            EnsureGoFileExists();
            try
            {
                if (File.Exists(_goFilePath))
                {
                    string[] lines = File.ReadAllLines(_goFilePath, Encoding.UTF8);
                    for (int i = 0; i < lines.Length; i++)
                    {
                        string trimmed = (lines[i] ?? string.Empty).Trim();
                        if (trimmed.Length == 0 || trimmed.StartsWith("#")) continue;
                        string[] parts = trimmed.Split('|');
                        int mapId = -1, gx = 0, gy = 0;
                        string name = parts.Length >= 1 ? parts[0].Trim() : string.Empty;
                        bool ok = parts.Length == 4
                            && name.Length > 0
                            && int.TryParse(parts[1].Trim(), out mapId) && mapId >= 0
                            && int.TryParse(parts[2].Trim(), out gx)
                            && int.TryParse(parts[3].Trim(), out gy);
                        if (!ok)
                        {
                            if (_goBadLinesLogged.Add(trimmed))
                                AppendLog("GO: bỏ qua dòng sai định dạng trong KL3DAuto.Go.txt: " + trimmed);
                            continue;
                        }
                        string capName = name;
                        int capMap = mapId, capX = gx, capY = gy;
                        string label = string.Format("{0} ({1} {2},{3})", capName, capMap, capX, capY);
                        mGo.DropDownItems.Add(label, null, (s, e) => StartGoTo(capName, capMap, capX, capY));
                    }
                }
            }
            catch (Exception ex)
            {
                AppendLog("GO: không đọc được file KL3DAuto.Go.txt: " + ex.Message);
            }

            mGo.DropDownItems.Add(new ToolStripSeparator());
            mGo.DropDownItems.Add("Thêm vị trí hiện tại...", null, (s, e) => AddCurrentGoLocation());
            mGo.DropDownItems.Add("Sửa danh sách...", null, (s, e) => OpenGoFileInNotepad());
            mGo.DropDownItems.Add("Dừng đi", null, (s, e) => StopGoForActiveAccount());
        }

        private string PromptTextDialog(string title, string prompt, string defaultValue)
        {
            using (var dlg = new Form
            {
                Text = title,
                ClientSize = new Size(340, 108),
                StartPosition = FormStartPosition.CenterParent,
                FormBorderStyle = FormBorderStyle.FixedDialog,
                MaximizeBox = false,
                MinimizeBox = false,
                ShowInTaskbar = false,
                Font = Font
            })
            {
                var lbl = new Label { Text = prompt, Location = new Point(10, 10), AutoSize = true };
                var txt = new TextBox { Location = new Point(10, 32), Width = 320, Text = defaultValue ?? string.Empty };
                var btnOk = new Button { Text = "Lưu", DialogResult = DialogResult.OK, Location = new Point(174, 72), Size = new Size(74, 24) };
                var btnCancel = new Button { Text = "Huỷ", DialogResult = DialogResult.Cancel, Location = new Point(256, 72), Size = new Size(74, 24) };
                dlg.Controls.AddRange(new Control[] { lbl, txt, btnOk, btnCancel });
                dlg.AcceptButton = btnOk;
                dlg.CancelButton = btnCancel;
                return dlg.ShowDialog(this) == DialogResult.OK ? txt.Text : null;
            }
        }

        private void AddCurrentGoLocation()
        {
            var acc = ActiveAccount;
            if (acc == null)
            {
                AppendLog("GO: hãy chọn nhân vật trước khi thêm vị trí.");
                return;
            }
            if (acc.LastSceneId < 0)
            {
                AppendLog("[" + acc.CharName + "] GO: chưa đọc được bản đồ/tọa độ hiện tại.");
                return;
            }
            string defName = !string.IsNullOrEmpty(acc.LastSceneName) ? acc.LastSceneName : ("Map " + acc.LastSceneId);
            string input = PromptTextDialog("Thêm vị trí Go",
                string.Format("Tên hiển thị cho ({0} {1},{2}):", acc.LastSceneId, acc.LastPosX, acc.LastPosY), defName);
            if (input == null) return;
            string name = input.Replace("|", "").Replace("\r", "").Replace("\n", "").Trim();
            if (name.Length == 0)
            {
                AppendLog("GO: tên điểm đến rỗng, không thêm.");
                return;
            }
            EnsureGoFileExists();
            try
            {
                string line = string.Format("{0}|{1}|{2}|{3}\r\n", name, acc.LastSceneId, acc.LastPosX, acc.LastPosY);
                File.AppendAllText(_goFilePath, line, Encoding.UTF8);
                AppendLog(string.Format("[{0}] GO: đã thêm điểm đến \"{1}\" ({2} {3},{4}).", acc.CharName, name, acc.LastSceneId, acc.LastPosX, acc.LastPosY));
            }
            catch (Exception ex)
            {
                AppendLog("GO: không ghi được file KL3DAuto.Go.txt: " + ex.Message);
            }
        }

        private void OpenGoFileInNotepad()
        {
            EnsureGoFileExists();
            try
            {
                Process.Start("notepad.exe", _goFilePath);
            }
            catch (Exception ex)
            {
                AppendLog("GO: không mở được Notepad: " + ex.Message);
            }
        }

        private void StartGoTo(string name, int mapId, int gx, int gy)
        {
            var acc = ActiveAccount;
            if (acc == null)
            {
                AppendLog("GO: hãy chọn nhân vật trước khi đi.");
                return;
            }
            if (acc.IsAutoEnabled)
            {
                AppendLog("[" + acc.CharName + "] GO: hãy Tạm dừng nhân vật trước khi đi");
                return;
            }
            if (acc.IsDead)
            {
                AppendLog("[" + acc.CharName + "] GO: nhân vật đang chết, không thể đi.");
                return;
            }
            if (acc.Mem == null || !acc.Mem.IsCoreInjected())
            {
                AppendLog("[" + acc.CharName + "] GO: chưa gắn Core vào game.");
                return;
            }
            if (!acc.UiHelperBootstrapped && !EnsureUiHelpersLoaded(acc))
            {
                AppendLog("[" + acc.CharName + "] GO: chưa nạp được KL3DUI.");
                return;
            }
            if (!acc.LuaBootstrapped)
            {
                acc.AutoLuaRetryAt = 0;
                if (!EnsureAutoLuaLoaded(acc))
                {
                    AppendLog("[" + acc.CharName + "] GO: chưa nạp được AutoLua (GAutoAdapter).");
                    return;
                }
            }
            acc.GoName = name;
            acc.GoMap = mapId;
            acc.GoX = gx;
            acc.GoY = gy;
            acc.GoSince = DateTime.Now;
            AppendLog(string.Format("[{0}] GO: bắt đầu đi tới {1} ({2} {3},{4})", acc.CharName, name, mapId, gx, gy));
        }

        private void StopGoForActiveAccount()
        {
            var acc = ActiveAccount;
            if (acc == null)
            {
                AppendLog("GO: chưa có nhân vật đang chọn.");
                return;
            }
            if (acc.GoMap < 0)
            {
                AppendLog("[" + acc.CharName + "] GO: không có chuyến đi nào đang chạy.");
                return;
            }
            ClearGoState(acc, "GO: đã dừng đi tới " + acc.GoName + ".");
        }

        private void ClearGoState(AccountContext acc, string logMessage)
        {
            if (acc == null || acc.GoMap < 0) return;
            acc.GoName = string.Empty;
            acc.GoMap = -1;
            acc.GoX = 0;
            acc.GoY = 0;
            acc.GoSince = DateTime.MinValue;
            if (!string.IsNullOrEmpty(logMessage))
                AppendLog("[" + acc.CharName + "] " + logMessage);
        }

        private void FetchVeThanhNpc(string label, string listKey)
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureUiHelpersLoaded(acc))
            {
                AppendLog("Chưa gắn kết vào game để lấy thông tin " + label + ".");
                return;
            }
            string raw = acc.Mem.QueryLua("if KL3DUI and KL3DUI.NpcGanNhat then pcall(KL3DUI.NpcGanNhat) end");
            if (raw == "CHUA_MO_SHOP")
            {
                string cur = GetL(acc.Settings, listKey);
                string msg = string.IsNullOrEmpty(cur)
                    ? "Chưa mở cửa hàng NPC. Bạn có muốn xóa " + label + " đã nhớ (dùng mặc định) không?"
                    : ("Chưa mở cửa hàng NPC.\n" + label + " hiện nhớ: " + cur + "\nBạn có muốn xóa để dùng mặc định không?");
                if (MessageBox.Show(this, msg, label, MessageBoxButtons.YesNo, MessageBoxIcon.Question) == DialogResult.Yes)
                {
                    _writeOnly = acc;
                    try
                    {
                        SetListField(listKey, "");
                        WriteListToTargets(listKey);
                    }
                    finally { _writeOnly = null; }
                    acc.LastModuleCfg = string.Empty;
                    AppendLog("[" + acc.CharName + "] Đã xóa " + label + " đã nhớ (dùng mặc định).");
                }
                return;
            }
            if (string.IsNullOrEmpty(raw) || !raw.StartsWith("OK|"))
            {
                AppendLog(string.Format("[{0}] Lấy {1}: không tìm thấy NPC gần nhất ({2}).", acc.CharName, label, string.IsNullOrEmpty(raw) ? "trống" : raw));
                return;
            }
            string spec = raw.Substring(3);
            _writeOnly = acc;
            try
            {
                SetListField(listKey, spec);
                WriteListToTargets(listKey);
            }
            finally { _writeOnly = null; }
            acc.LastModuleCfg = string.Empty;
            AppendLog(string.Format("[{0}] Đã nhớ {1}: {2}", acc.CharName, label, spec));
        }

        private static string ProtectCsv(AccountRuntimeConfig cfg)
        {
            if (cfg == null) return string.Empty;
            var parts = new List<string>();
            if (!string.IsNullOrWhiteSpace(cfg.ProtectList))
                parts.Add(cfg.ProtectList.Trim());
            AddItemNamesBeforeColon(parts, cfg.BuyList);
            AddItemNamesBeforeColon(parts, cfg.TimedItemsList);
            return string.Join(",", parts.ToArray());
        }

        private static void AddItemNamesBeforeColon(List<string> dst, string csv)
        {
            if (string.IsNullOrWhiteSpace(csv)) return;
            foreach (string raw in csv.Split(new[] { ',', ';', '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
            {
                string tok = raw.Trim();
                if (tok.Length == 0) continue;
                int colon = tok.LastIndexOf(':');
                string name = (colon >= 0 ? tok.Substring(0, colon) : tok).Trim();
                if (name.Length > 0) dst.Add(name);
            }
        }

        private static bool ParseItemCountResult(string raw, out int count, out string detail)
        {
            count = 0;
            detail = string.Empty;
            if (string.IsNullOrEmpty(raw)) return false;
            int sep = raw.IndexOf('|');
            string numPart = sep >= 0 ? raw.Substring(0, sep) : raw;
            if (!int.TryParse(numPart, out count)) { count = 0; return false; }
            if (sep >= 0 && sep + 1 < raw.Length) detail = raw.Substring(sep + 1).Trim();
            return true;
        }

        private static string FormatVeThanhStatus(string st)
        {
            if (st == "VT_DI_THANH") return "Về thành: Đi thành";
            if (st == "VT_TRI_LIEU") return "Về thành: Trị liệu";
            if (st == "VT_BAN") return "Về thành: Bán đồ";
            if (st == "VT_SUA") return "Về thành: Sửa đồ";
            if (st == "VT_MUA") return "Về thành: Mua đồ";
            if (st == "VT_TUI_VAN_DAY") return "Về thành: Túi vẫn đầy";
            if (st == "VT_VE_BAI") return "Về thành: Về bãi";
            return "Về thành: " + (st.StartsWith("VT_") ? st.Substring(3) : st);
        }

        private void RunDiscardItemsNow()
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureUiHelpersLoaded(acc)) return;
            var cfg = ReadConfigForAccount(acc);
            string res = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.DiscardItems then pcall(KL3DUI.DiscardItems, {0}, {1}, {2}, {3}) end",
                LuaStr(_discardList), B(_cboxHuyDoDom.Checked), B(_cboxGiuVK.Checked), LuaStr(ProtectCsv(cfg))));
            int cnt;
            string names;
            ParseItemCountResult(res, out cnt, out names);
            AppendLog(cnt > 0 && !string.IsNullOrEmpty(names)
                ? string.Format("Hủy vật phẩm hoàn tất (đã hủy {0} món: {1}).", cnt, names)
                : string.Format("Hủy vật phẩm hoàn tất (đã hủy: {0} món).", cnt));
        }

        private static int NowMs() { return Environment.TickCount & 0x7FFFFFFF; }
        private static string B(bool v) { return v ? "true" : "false"; }

        /// <summary>Chuỗi Lua an toàn (sửa lỗi: bản cũ chỉ xóa dấu ' nên tên chứa \ hoặc xuống dòng làm hỏng lệnh).</summary>
        private static string LuaStr(string v)
        {
            if (v == null) v = string.Empty;
            var sb = new StringBuilder(v.Length + 2);
            sb.Append('"');
            foreach (char c in v)
            {
                if (c == '\\' || c == '"') { sb.Append('\\').Append(c); }
                else if (c == '\r') { }
                else if (c == '\n') { sb.Append(','); }
                else sb.Append(c);
            }
            sb.Append('"');
            return sb.ToString();
        }

        private void ApplyTimerInterval()
        {
            int speed = _numSpeed != null ? (int)_numSpeed.Value : 8;
            int ms = Math.Max(120, 380 - speed * 25);   // 8 => 180ms (chu kỳ chuẩn)
            if (_mLightMode != null && _mLightMode.Checked) ms *= 2;
            _timer.Interval = ms;
        }

        private Encoding SelectedEncoding()
        {
            int i = _cboEncoding != null ? _cboEncoding.SelectedIndex : 0;
            return i == 1 ? Encoding.Default : (i == 2 ? Encoding.UTF8 : (i == 3 ? Encoding.GetEncoding(1252) : (Encoding)new VisciiEncoding()));
        }

        private void ApplyEncoding()
        {
            Encoding enc = SelectedEncoding();
            foreach (var acc in _accounts)
            {
                acc.Mem.LuaEncoding = enc;
                acc.LastPetSignature = string.Empty;
            }
        }

        private DateTime LuaDirStamp()
        {
            DateTime newest = DateTime.MinValue;
            try
            {
                string dir = FindLuaDir();
                if (dir == null) return newest;
                foreach (string f in Directory.GetFiles(dir, "*.lua", SearchOption.AllDirectories))
                {
                    DateTime t = File.GetLastWriteTimeUtc(f);
                    if (t > newest) newest = t;
                }
            }
            catch { }
            return newest;
        }

        private DateTime _lastPhienLuaStamp = DateTime.MinValue;

        private void CheckLuaFilesChanged(AccountContext acc)
        {
            int now = NowMs();
            if (acc.LuaStampCheckAt != 0 && now < acc.LuaStampCheckAt && now > acc.LuaStampCheckAt - 10000) return;
            acc.LuaStampCheckAt = now + 3000;
            DateTime st = LuaDirStamp();
            if (acc.LuaStamp != DateTime.MinValue && st != acc.LuaStamp && (acc.UiHelperBootstrapped || acc.LuaBootstrapped))
            {
                acc.ResetLuaState();
                if (st != _lastPhienLuaStamp)
                {
                    _lastPhienLuaStamp = st;
                    UpdateErrorLogPhien();
                }
                AppendLog(string.Format("[PID {0}] Phát hiện file Lua thay đổi => nạp lại vào game.", acc.Pid));
            }
            acc.LuaStamp = st;
        }

        private sealed class AccountRuntimeConfig
        {
            public bool DanhQuai, BanKinh, DanhTheoTen, DanhTheoKey, DanhGom, OnlyPet;
            public int BanKinhVal, TamDanhVal, GomCount, GroupNo, TrainMap, TrainX, TrainY;
            public string TargetName = "";
            public bool TheoSau, TheoTen, TheoDoiTruong;
            public string FollowName = "";
            public int HpThresh, MpThresh, PetHpThresh;
            public bool CongSinh, HuyetTe, TuAOE;
            public int PetCS, PetHT, XuatPet, PetMaxLv;
            public bool NMBuff, NMChonMucTieu, NMBanThan, NMPet, NMPQuang, NMDanhSach, NMCustomList, NMUuTienBoc, NMRevive, NMCungMay, NMXuongNgua;
            public int NMPhamVi, NMBanThanPct, NMPartyPct, NMPetPct, NMPQuangSec, NMSkillId;
            public string NMBuffList = "", NMCustomBuffList = "";
            public bool DungItem, TuSuaDo, AutoStat, PTLvOn, PTTuVao, PTChoVao, PTMoiCungMay, PTAccAuto = true;
            public int PTLvMin = 1, AutoStatIdx = 3;
            public string TimedItemsList = "", PTAcceptList = "", PTAllowList = "", PTBanList = "";
            public bool SkillOnOff, BuffHoTro;
            public bool[] FSlots = new bool[10];
            public int SkillDelay;
            public string AttackSkills = "", BuffSkills = "";
            public int NhatRange;
            public bool TuNhat, NhatTheoDS, NhatHetTru, HuyVatPham, HuyDoDom, GiuVK, DanhSachBan, DayThungVeThanh, DayNgung;
            public bool KhongNhatPB, VeThieuDo, VeSuaDo, VeTriLieu;
            public int DayNgungPhut, VeSuaPct = 20, VeTriLieuPct = 30;
            public string LootInclude = "", LootExclude = "", DiscardList = "", SellList = "", BuyList = "", ProtectList = "", NpcBan = "", NpcSua = "", NpcMua = "";
            public bool TNFullAuto, TNFixKetThanh, TNTuNhanPhieu, TNRunOnly, TNChiDinh, TNMinhGiaCao, TNFriendGiaCao;
            public int HomeCity, FriendCity, TNLuot, TNMinhItem, TNFriendItem, TNMinhGia, TNFriendGia, TNNpcX, TNNpcY;
            public bool KhoangDuoc, KhaiKhoang, HaiDuoc, DungIm, TrongTrot, CheDuoc, AcTac, AcBa, QSM, KyCuoc, TucCau, KCSieuToc;
            public int CDPrescr, CDCount, CDLoMap = -1, CDLoX, CDLoY;
            public string CDLoSig = "";
            public int QSMSoVong = 0;
            public int AcBaPhai;
            public int AcTacMap;
            public bool QSMTuMua = true, QSMBatThu = false, QSMHuy = true;
            public bool LinhThu, BTD, MoBTD, CauPhuc, Q1, Q2, Q3;   // 06/12 đợt 2; Q1/Q2/Q3 cập nhật Q12-02/03; BTD-5
            public int BTDSoVong = 10;
            public bool Q12Nhan = true, Q12Tra = true;
            public int Q12SoVong = 5, Q12Dem1, Q12Dem2, Q12Dem3;
            public int KDMapId, KDHerbType, TTMapId, TTNpc1X, TTNpc1Y, TTNpc2X, TTNpc2Y;
            public bool KDNgua = true, TNBanGoiTin = true;
            public int KDNguaDist = 25;
            public string TTPlantName = "Lúa mì", TTNpc1Name = "", TTNpc2Name = "";
            public bool TTEarly, TTHarvest;
            public bool AutoChat, ThoatXacSau, NhanHoiSinh, TuUpLevel, ChayNhanh, BuyHpMp, BuyPetFood;
            public int ChatChannel = 1, UpLevel = 89, VeThanhCity, BuyHpMin = 1, BuyMpMin = 1;
            public int ChatSec, DeathMode, ThoatXacSec;
            public string ChatMsg = "";
            public bool AlarmOn = true, AlarmDisconnect = true, AlarmDead = true, AlarmIdle = true, AlarmMute = false;
            public int AlarmIdleMin = 10, AlarmIdleAction = 0;
            public bool QBang, QBHuy600032, QBHuyNguyenLieu, QBTuMua = true, QBTuHai = false, QBDichTram = true, QBDungPhu = true, QBXaPhu, QBLuonCuoi = true;
            public bool[] QBChu = new bool[8];
            public string QBOrder = "";
            public int QBCityScene = -1;
            public bool SeqOn;
            public string SeqOrder = "";
            public bool AnyModuleOn { get { return QBang || TNFullAuto || TrongTrot || KhoangDuoc || KhaiKhoang || HaiDuoc || CheDuoc || AcTac || AcBa || QSM || KyCuoc || TucCau || LinhThu || BTD || MoBTD || CauPhuc || Q1 || Q2 || Q3; } }
        }

        private bool GetB(Dictionary<string, string> map, Control c, bool defVal = false)
        {
            string k, v;
            return (_controlKeys.TryGetValue(c, out k) && map.TryGetValue(k, out v)) ? v == "1" : defVal;
        }

        private int GetI(Dictionary<string, string> map, Control c, int defVal = 0)
        {
            string k, v;
            decimal d;
            if (_controlKeys.TryGetValue(c, out k) && map.TryGetValue(k, out v) &&
                decimal.TryParse(v, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out d))
                return (int)d;
            return defVal;
        }

        // Cây trồng và cấp kỹ năng Trồng trọt cần có (bảng TrongTrot của GAuto/GAutoFree), xếp theo cấp như GAutoFree.
        private static readonly KeyValuePair<string, int>[] TTCrops =
        {
            new KeyValuePair<string, int>("Lúa mì", 1), new KeyValuePair<string, int>("Trữ Ma", 1),
            new KeyValuePair<string, int>("Gạo", 2), new KeyValuePair<string, int>("Thảo Miên", 2),
            new KeyValuePair<string, int>("Ngô", 3), new KeyValuePair<string, int>("Á Ma", 3),
            new KeyValuePair<string, int>("Đậu phụng", 4), new KeyValuePair<string, int>("Mộc Miên", 4),
            new KeyValuePair<string, int>("Khoai lang", 5), new KeyValuePair<string, int>("Hoàng Ma", 5),
            new KeyValuePair<string, int>("Cao lương", 6), new KeyValuePair<string, int>("Vân Miên", 6),
            new KeyValuePair<string, int>("Mè", 7), new KeyValuePair<string, int>("Cẩn Ma", 7),
            new KeyValuePair<string, int>("Đậu xanh", 8), new KeyValuePair<string, int>("Nhung Miên", 8),
            new KeyValuePair<string, int>("Đậu nành", 9), new KeyValuePair<string, int>("Thanh Ma", 9),
            new KeyValuePair<string, int>("Đậu tằm", 10), new KeyValuePair<string, int>("Thái Miên", 10),
        };

        private sealed class CropItem
        {
            public readonly string Name;
            public readonly int Cap;
            public CropItem(string name, int cap) { Name = name; Cap = cap; }
            public override string ToString() { return Name + " (Cấp " + Cap + ")"; }
        }

        private sealed class CraftRecipe
        {
            public int Id, AbId, Cap, HoatLuc, TinhLuc, TimeMs;
            public string AbName = "", Name = "";
            public bool CanLo;
        }

        private sealed class CraftRecipeItem
        {
            public readonly CraftRecipe Recipe;
            public bool Learned;
            public CraftRecipeItem(CraftRecipe recipe, bool learned) { Recipe = recipe; Learned = learned; }
            public override string ToString()
            {
                return (Learned ? "✓ " : "") + Recipe.Name + " (Cấp " + Recipe.Cap + ", HL " + Recipe.HoatLuc + ")";
            }
        }

        private static int ParseRecipeId(string v)
        {
            if (string.IsNullOrEmpty(v)) return 0;
            string s = v.StartsWith("#") ? v.Substring(1).Trim() : v.Trim();
            int id;
            return int.TryParse(s, out id) ? id : 0;
        }

        private CraftRecipe FindCraftRecipe(int id)
        {
            if (id <= 0) return null;
            for (int i = 0; i < _cdRecipes.Count; i++)
                if (_cdRecipes[i].Id == id) return _cdRecipes[i];
            return null;
        }

        private void LoadCheDuocRecipes()
        {
            _cdRecipes.Clear();
            _cdAbilities.Clear();
            string luaDir = FindLuaDir();
            string path = !string.IsNullOrEmpty(luaDir) ? Path.Combine(Path.Combine(luaDir, "data"), "che_duoc_recipes.txt") : null;
            if (string.IsNullOrEmpty(path) || !File.Exists(path))
            {
                _cdLoadWarn = "Chế Dược: không tìm thấy file dữ liệu công thức (" + (path ?? "lua\\data\\che_duoc_recipes.txt") + ").";
                return;
            }
            try
            {
                var abSeen = new Dictionary<int, string>();
                foreach (string raw in File.ReadAllLines(path, Encoding.UTF8))
                {
                    string line = (raw ?? "").Trim();
                    if (line.Length == 0 || line.StartsWith("#")) continue;
                    string[] p = line.Split('|');
                    if (p.Length < 9) continue;
                    int id, abId, cap, hl, tl, tms, canLo;
                    if (!int.TryParse(p[0].Trim(), out id) || id <= 0) continue;
                    if (!int.TryParse(p[1].Trim(), out abId)) continue;
                    int.TryParse(p[3].Trim(), out cap);
                    int.TryParse(p[4].Trim(), out hl);
                    int.TryParse(p[5].Trim(), out tl);
                    if (!int.TryParse(p[6].Trim(), out tms) || tms <= 0) tms = 3000;
                    int.TryParse(p[7].Trim(), out canLo);
                    string abName = p[2].Trim();
                    string name = p[8].Trim();
                    _cdRecipes.Add(new CraftRecipe
                    {
                        Id = id,
                        AbId = abId,
                        AbName = abName,
                        Cap = cap,
                        HoatLuc = hl,
                        TinhLuc = tl,
                        TimeMs = tms,
                        CanLo = (canLo == 1),
                        Name = name
                    });
                    if (!abSeen.ContainsKey(abId))
                    {
                        abSeen[abId] = abName;
                        _cdAbilities.Add(new KeyValuePair<int, string>(abId, abName));
                    }
                }
                _cdAbilities.Sort((a, b) => a.Key.CompareTo(b.Key));
            }
            catch (Exception ex)
            {
                _cdLoadWarn = "Chế Dược: lỗi đọc file công thức: " + ex.Message;
            }
        }

        private int SelectedCheDuocAbilityId()
        {
            if (_cboCDNghe == null || _cboCDNghe.SelectedIndex < 0 || _cboCDNghe.SelectedIndex >= _cdAbilities.Count)
                return -1;
            return _cdAbilities[_cboCDNghe.SelectedIndex].Key;
        }

        private void PopulateCheDuocItemsForSelectedAbility(AccountContext acc, int keepRecipeId)
        {
            if (_cboCDItem == null) return;
            int abId = SelectedCheDuocAbilityId();
            var list = new List<CraftRecipe>();
            for (int i = 0; i < _cdRecipes.Count; i++)
                if (_cdRecipes[i].AbId == abId) list.Add(_cdRecipes[i]);
            list.Sort((a, b) => a.Cap != b.Cap ? a.Cap.CompareTo(b.Cap) : a.Id.CompareTo(b.Id));

            bool oldCd = _suppressCdUi;
            _suppressCdUi = true;
            try
            {
                _cboCDItem.BeginUpdate();
                _cboCDItem.Items.Clear();
                int selIdx = -1;
                for (int i = 0; i < list.Count; i++)
                {
                    bool learned = acc != null && acc.LearnedCraftIds.Contains(list[i].Id);
                    int idx = _cboCDItem.Items.Add(new CraftRecipeItem(list[i], learned));
                    if (keepRecipeId > 0 && list[i].Id == keepRecipeId) selIdx = idx;
                }
                _cboCDItem.EndUpdate();
                if (_cboCDItem.Items.Count > 0)
                    _cboCDItem.SelectedIndex = selIdx >= 0 ? selIdx : 0;
            }
            finally { _suppressCdUi = oldCd; }
        }

        private void SelectCheDuocRecipeById(int pid, AccountContext acc)
        {
            if (_cboCDNghe == null || _cboCDItem == null) return;
            bool oldCd = _suppressCdUi;
            _suppressCdUi = true;
            try
            {
                CraftRecipe rec = FindCraftRecipe(pid);
                if (rec != null)
                {
                    for (int i = 0; i < _cdAbilities.Count; i++)
                    {
                        if (_cdAbilities[i].Key == rec.AbId)
                        {
                            if (_cboCDNghe.SelectedIndex != i) _cboCDNghe.SelectedIndex = i;
                            break;
                        }
                    }
                }
                PopulateCheDuocItemsForSelectedAbility(acc, rec != null ? rec.Id : 0);
            }
            finally { _suppressCdUi = oldCd; }
        }

        private void UpdateCheDuocLoEnabled()
        {
            if (_cboCDLoMap == null) return;
            int abId = SelectedCheDuocAbilityId();
            bool needLo = false;
            for (int i = 0; i < _cdRecipes.Count; i++)
            {
                if (_cdRecipes[i].AbId == abId && _cdRecipes[i].CanLo) { needLo = true; break; }
            }
            _cboCDLoMap.Enabled = needLo;
            if (_numCDLoX != null) _numCDLoX.Enabled = needLo;
            if (_numCDLoY != null) _numCDLoY.Enabled = needLo;
            if (_btnCDLayLo != null) _btnCDLayLo.Enabled = needLo;
        }

        private void FetchCheDuocLearned()
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureAutoLuaLoaded(acc))
            {
                AppendLog("Chế Dược: chưa gắn kết vào game để đọc công thức đã học.");
                return;
            }
            string raw = acc.Mem.QueryLua("if ModCheDuoc and ModCheDuoc.ListLearned then pcall(ModCheDuoc.ListLearned) end");
            acc.LearnedCraftIds.Clear();
            if (!string.IsNullOrEmpty(raw))
            {
                foreach (string line in raw.Split(new[] { '\n', '\r' }, StringSplitOptions.RemoveEmptyEntries))
                {
                    string[] p = line.Split('|');
                    int pid;
                    if (p.Length >= 1 && int.TryParse(p[0].Trim(), out pid) && pid > 0)
                        acc.LearnedCraftIds.Add(pid);
                }
            }
            int keepId = (_cboCDItem != null && _cboCDItem.SelectedItem is CraftRecipeItem)
                ? ((CraftRecipeItem)_cboCDItem.SelectedItem).Recipe.Id : 0;
            bool oldSync = _suppressUiSync;
            _suppressUiSync = true;
            try { PopulateCheDuocItemsForSelectedAbility(acc, keepId); }
            finally { _suppressUiSync = oldSync; }
            AppendLog(string.Format("[{0}] Chế Dược: đã đọc {1} công thức đã học từ game.", acc.CharName, acc.LearnedCraftIds.Count));
        }

        private void FetchCheDuocLo()
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureAutoLuaLoaded(acc))
            {
                AppendLog("Chế Dược: chưa gắn kết vào game để lấy lò luyện đan.");
                return;
            }
            string raw = acc.Mem.QueryLua("if ModCheDuoc and ModCheDuoc.CaptureLo then pcall(ModCheDuoc.CaptureLo) end");
            if (string.IsNullOrEmpty(raw))
            {
                AppendLog("[" + acc.CharName + "] Lấy lò: không đọc được kết quả từ game.");
                return;
            }
            string[] p = raw.Split('|');
            if (p.Length < 4 || (p[0] != "OK" && p[0] != "POS"))
            {
                AppendLog("[" + acc.CharName + "] Lấy lò: kết quả không hợp lệ (" + raw + ").");
                return;
            }
            int mapId = -1, lx = 0, ly = 0;
            int.TryParse(p[1], out mapId);
            int.TryParse(p[2], out lx);
            int.TryParse(p[3], out ly);
            string sig = (p[0] == "OK" && p.Length >= 5) ? p[4].Trim() : "";

            _writeOnly = acc;
            try
            {
                if (_cboCDLoMap != null)
                {
                    int foundIdx = -1;
                    for (int i = 0; i < _cboCDLoMap.Items.Count; i++)
                    {
                        if (ParseMapComboId(_cboCDLoMap.Items[i].ToString(), -999) == mapId) { foundIdx = i; break; }
                    }
                    if (foundIdx < 0 && mapId >= 0)
                    {
                        string label = string.IsNullOrEmpty(acc.LastSceneName) ? mapId.ToString() : (mapId + " - " + acc.LastSceneName);
                        foundIdx = _cboCDLoMap.Items.Add(label);
                    }
                    if (foundIdx >= 0) _cboCDLoMap.SelectedIndex = foundIdx;
                }
                if (_numCDLoX != null) _numCDLoX.Value = Math.Max(_numCDLoX.Minimum, Math.Min(_numCDLoX.Maximum, lx));
                if (_numCDLoY != null) _numCDLoY.Value = Math.Max(_numCDLoY.Minimum, Math.Min(_numCDLoY.Maximum, ly));
            }
            finally { _writeOnly = null; }

            acc.Settings[KeyCDLoSig] = sig;
            _settingsDirty = true;
            acc.LastModuleCfg = string.Empty;

            if (p[0] == "OK")
                AppendLog(string.Format("[{0}] Chế Dược - Lấy lò: map {1} ({2}, {3}) sig=[{4}]", acc.CharName, mapId, lx, ly, sig));
            else
                AppendLog(string.Format("[{0}] Chế Dược - Lấy lò: không thấy lò trong 8 ô, đã lấy vị trí nhân vật map {1} ({2}, {3})", acc.CharName, mapId, lx, ly));
        }

        // "Gạo (Cấp 2)" -> "Gạo"; tên cũ không có phần cấp thì giữ nguyên.
        private static string CropName(string s)
        {
            s = (s ?? "").Trim();
            int i = s.LastIndexOf(" (Cấp ", StringComparison.Ordinal);
            return i > 0 && s.EndsWith(")") ? s.Substring(0, i).Trim() : s;
        }

        private string GetS(Dictionary<string, string> map, Control c, string defVal = "")
        {
            string k, v;
            if (_controlKeys.TryGetValue(c, out k) && map.TryGetValue(k, out v))
                return v.StartsWith("#") ? v.Substring(1) : v;
            return defVal;
        }

        private static string GetL(Dictionary<string, string> map, string key, string defVal = "")
        {
            string v;
            return map.TryGetValue(key, out v) ? v : defVal;
        }

        private AccountRuntimeConfig ReadConfigFromDict(Dictionary<string, string> map, AccountContext acc)
        {
            string mapTxt = GetS(map, _cboMap, "");
            string kdMapTxt = GetS(map, _cboKhoangDuocMaps, "");
            var cfg = new AccountRuntimeConfig
            {
                DanhQuai = GetB(map, _cboxDanhQuai),
                BanKinh = GetB(map, _cboxBanKinh),
                BanKinhVal = GetI(map, _numBanKinh, 25),
                TamDanhVal = GetI(map, _numTamDanh, 20),
                DanhTheoTen = GetB(map, _rdioTen),
                DanhTheoKey = _rdioKey != null && GetB(map, _rdioKey),
                DanhGom = _rdioGom != null && GetB(map, _rdioGom),
                GomCount = _numGom != null ? GetI(map, _numGom, 1) : 1,
                GroupNo = _numGroup != null ? GetI(map, _numGroup, 1) : 1,
                TargetName = GetS(map, _txtTargetName, "").Trim(),
                OnlyPet = GetB(map, _cboxOnlyPet),
                TrainMap = ParseMapComboId(mapTxt, acc.LastSceneId),
                TrainX = GetI(map, _numTrainX, 255),
                TrainY = GetI(map, _numTrainY, 255),
                TheoSau = GetB(map, _cboxTheoSau),
                TheoTen = GetB(map, _rdioTheoTen),
                TheoDoiTruong = GetB(map, _rdioTheoDoiTruong, true),
                FollowName = GetS(map, _txtFollowName).Trim(),
                HpThresh = GetI(map, _numHP),
                MpThresh = GetI(map, _numMP),
                PetHpThresh = GetI(map, _numPetHP),
                CongSinh = GetB(map, _cboxCongSinh),
                HuyetTe = GetB(map, _cboxHuyetTe),
                TuAOE = GetB(map, _cboxTuAOE),
                PetCS = GetPetIdx(map, _cboPetCS, acc),
                PetHT = GetPetIdx(map, _cboPetHT, acc),
                XuatPet = GetPetIdx(map, _cboXuatPet, acc),
                PetMaxLv = GetI(map, _numPetMaxLv),
                NMBuff = GetB(map, _cboxNMBuff),
                NMChonMucTieu = GetB(map, _cboxNMChonMucTieu),
                NMPhamVi = GetI(map, _numNMPhamVi, 25),
                NMBanThan = GetB(map, _cboxNMBanThan),
                NMBanThanPct = GetI(map, _numNMBanThan, 80),
                NMPartyPct = GetI(map, _numNMParty, 80),
                NMPet = GetB(map, _cboxNMPet),
                NMPetPct = GetI(map, _numNMPet, 65),
                NMPQuang = GetB(map, _cboxNMPQuang),
                NMPQuangSec = GetI(map, _numNMPQuangSec, 80),
                NMDanhSach = GetB(map, _cboxNMDanhSach),
                NMCustomList = GetB(map, _cboxNMCustomList),
                NMUuTienBoc = GetB(map, _cboxNMUuTienBoc),
                NMRevive = GetB(map, _cboxNMRevive),
                NMCungMay = GetB(map, _cboxNMCungMay),
                NMXuongNgua = GetB(map, _cboxNMXuongNgua),
                NMBuffList = GetL(map, "list.nmBuff"),
                NMCustomBuffList = GetL(map, "list.nmCustom"),
                NMSkillId = ParseMapComboId(GetS(map, _cboNMSkill), 0),
                DungItem = GetB(map, _cboxDungItem),
                TuSuaDo = GetB(map, _cboxTuSuaDo),
                AutoStat = GetB(map, _cboxAutoStat),
                AutoStatIdx = StatComboToIdx(ComboIdx(GetS(map, _cboAutoStat), _cboAutoStat, 0)),
                TimedItemsList = GetL(map, "list.timedItems"),
                PTLvOn = GetB(map, _cboxPTLv),
                PTLvMin = GetI(map, _numPTLv, 1),
                PTTuVao = GetB(map, _cboxPTTuVao),
                PTChoVao = GetB(map, _cboxPTChoVao),
                PTMoiCungMay = GetB(map, _cboxPTMoiCungMay),
                PTAccAuto = GetB(map, _cboxPTAccAuto, true),
                PTAcceptList = GetL(map, "list.ptAccept"),
                PTAllowList = GetL(map, "list.ptAllow"),
                PTBanList = GetL(map, "list.ptBan"),
                SkillOnOff = GetB(map, _cboxSkillOnOff, true),
                BuffHoTro = GetB(map, _cboxBuffHoTro, true),
                SkillDelay = GetI(map, _numSkillDelay, 900),
                AttackSkills = GetL(map, "list.attackSkills"),
                BuffSkills = GetL(map, "list.buffSkills"),
                TuNhat = GetB(map, _cboxTuNhatVatPham, true),
                NhatRange = GetI(map, _numNhatRange, 30),
                NhatTheoDS = GetB(map, _rdioNhatTheoDS),
                NhatHetTru = GetB(map, _rdioNhatHetTru),
                HuyVatPham = GetB(map, _cboxHuyVatPham),
                HuyDoDom = GetB(map, _cboxHuyDoDom),
                GiuVK = GetB(map, _cboxGiuVK),
                DanhSachBan = GetB(map, _cboxDanhSachBan),
                DayThungVeThanh = GetB(map, _cboxDayThungVeThanh),
                DayNgung = GetB(map, _cboxDayNgung),
                DayNgungPhut = GetI(map, _numDayNgungPhut, 1),
                KhongNhatPB = GetB(map, _cboxKhongNhatPB),
                VeThieuDo = GetB(map, _cboxVeThieuDo),
                VeSuaDo = GetB(map, _cboxVeSuaDo),
                VeSuaPct = GetI(map, _numVeSuaPct, 20),
                VeTriLieu = GetB(map, _cboxVeTriLieu),
                VeTriLieuPct = GetI(map, _numVeTriLieuPct, 30),
                LootInclude = GetL(map, "list.lootInclude"),
                LootExclude = GetL(map, "list.lootExclude"),
                DiscardList = GetL(map, "list.discard"),
                SellList = GetL(map, "list.sell"),
                BuyList = GetL(map, "list.buy"),
                ProtectList = GetL(map, "list.protect"),
                NpcBan = GetL(map, "list.npcBan"),
                NpcSua = GetL(map, "list.npcSua"),
                NpcMua = GetL(map, "list.npcMua"),
                TNFullAuto = GetB(map, _cboxTNFullAuto),
                TNFixKetThanh = GetB(map, _cboxTNFixKetThanh),
                TNTuNhanPhieu = GetB(map, _cboxTNTuNhanPhieu),
                TNRunOnly = GetB(map, _cboxTNRunOnly),
                TNChiDinh = GetB(map, _rdioTNChiDinh),
                TNMinhGiaCao = GetB(map, _cboxTNMinhGiaCao),
                TNFriendGiaCao = GetB(map, _cboxTNFriendGiaCao),
                HomeCity = GetI(map, _numHomeCity, -1),
                FriendCity = GetI(map, _numFriendCity, -1),
                TNLuot = GetI(map, _numTNLuot, 8),
                TNMinhItem = ParseMapComboId(GetS(map, _cboTNMinhItem), 0),
                TNFriendItem = ParseMapComboId(GetS(map, _cboTNFriendItem), 0),
                TNMinhGia = GetI(map, _numTNMinhGia),
                TNFriendGia = GetI(map, _numTNFriendGia),
                TNNpcX = GetI(map, _numTNNpcX, 149),
                TNNpcY = GetI(map, _numTNNpcY, 56),
                KhoangDuoc = GetB(map, _cboxKhoangDuoc),
                KhaiKhoang = GetB(map, _cboxKhaiKhoang),
                HaiDuoc = GetB(map, _cboxHaiDuoc),
                DungIm = GetB(map, _cboxDungIm),
                TrongTrot = GetB(map, _cboxTrongTrot),
                CheDuoc = _cboxCheDuoc != null && GetB(map, _cboxCheDuoc),
                CDPrescr = _cboCDItem != null ? ParseRecipeId(GetS(map, _cboCDItem, "0")) : 0,
                CDCount = _numCDCount != null ? GetI(map, _numCDCount, 0) : 0,
                CDLoMap = _cboCDLoMap != null ? ParseMapComboId(GetS(map, _cboCDLoMap), -1) : -1,
                CDLoX = _numCDLoX != null ? GetI(map, _numCDLoX, 0) : 0,
                CDLoY = _numCDLoY != null ? GetI(map, _numCDLoY, 0) : 0,
                CDLoSig = GetL(map, KeyCDLoSig),
                AcTac = GetB(map, _cboxAcTac),
                AcBa = GetB(map, _cboxAcBa),
                AcBaPhai = AcBaPhaiMapFromName(GetS(map, _cboAcBaPhai)),
                AcTacMap = AcTacMapFromName(GetS(map, _cboAcTacMap)),
                QSM = GetB(map, _cboxQSM),
                QSMSoVong = GetI(map, _numSMSoVong, 0),
                QSMTuMua = GetB(map, _cboxSMTuMua, true),
                QSMBatThu = GetB(map, _cboxSMBatThu, false),
                QSMHuy = GetB(map, _cboxSMHuy, true),
                KyCuoc = GetB(map, _cboxKyCuoc),
                TucCau = GetB(map, _cboxTucCau),
                KCSieuToc = GetB(map, _cboxKCSieuToc),
                LinhThu = GetB(map, _cboxLinhThu), BTD = GetB(map, _cboxBTD), MoBTD = GetB(map, _cboxMoBTD),
                BTDSoVong = GetI(map, _numBTDSoVong, 10),
                CauPhuc = GetB(map, _cboxCauPhuc), Q1 = GetB(map, _cboxQ1), Q2 = GetB(map, _cboxQ2), Q3 = GetB(map, _cboxQ3),
                Q12Nhan = GetB(map, _cboxQ12Nhan, true), Q12Tra = GetB(map, _cboxQ12Tra, true),
                Q12SoVong = GetI(map, _numQ12SoVong, 5),
                KDMapId = ParseMapComboId(kdMapTxt, -1),
                KDHerbType = ParseMapComboId(GetS(map, _cboKDLocDuoc), 0),
                KDNgua = GetB(map, _cboxKDNgua, true),
                TNBanGoiTin = GetB(map, _cboxTNBanGoiTin, true),
                QBang = GetB(map, _cboxQBang),
                QBHuy600032 = GetB(map, _cboxQBHuy600032),
                QBCityScene = GetI(map, _numQBCityScene, -1),
                QBChu = QBChuFrom(map),
                QBHuyNguyenLieu = GetB(map, _cboxQBHuyNguyenLieu),
                QBTuMua = GetB(map, _cboxQBTuMua, true),
                QBTuHai = GetB(map, _cboxQBTuHai, false),
                QBDichTram = GetB(map, _cboxQBDichTram, true),
                QBDungPhu = GetB(map, _cboxQBDungPhu, true),
                QBXaPhu = GetB(map, _cboxQBXaPhu, false),
                QBLuonCuoi = GetB(map, _cboxQBLuonCuoi, true),
                QBOrder = GetS(map, _txtQBOrder, ""),
                SeqOn = _cboxSeqOn != null && GetB(map, _cboxSeqOn, false),
                SeqOrder = _txtSeqOrder != null ? GetS(map, _txtSeqOrder, "") : "",
                KDNguaDist = GetI(map, _numKDNguaDist, 25),
                TTMapId = ParseMapComboId(GetS(map, _cboTTMap), -1),
                TTPlantName = CropName(GetS(map, _cboTTPlant, "Lúa mì")),
                TTEarly = GetB(map, _rdioTTSom, true),
                TTHarvest = GetB(map, _cboxTTThuHoach, true),
                TTNpc1Name = GetS(map, _txtTTNpc1Name).Trim(),
                TTNpc1X = GetI(map, _numTTNpc1X),
                TTNpc1Y = GetI(map, _numTTNpc1Y),
                TTNpc2Name = GetS(map, _txtTTNpc2Name).Trim(),
                TTNpc2X = GetI(map, _numTTNpc2X),
                TTNpc2Y = GetI(map, _numTTNpc2Y),
                AutoChat = GetB(map, _cboxAutoChat),
                ChatChannel = ComboIdx(GetS(map, _cboKenhChat), _cboKenhChat, 1),
                TuUpLevel = GetB(map, _cboxTuUpLevel),
                UpLevel = GetI(map, _numUpLevel, 89),
                ChayNhanh = GetB(map, _cboxChayNhanh),
                VeThanhCity = ComboIdx(GetS(map, _cboThanhQuayVe), _cboThanhQuayVe, 0),
                BuyHpMp = GetB(map, _cboxBuyHpMp, false),
                BuyHpMin = GetI(map, _numBuyHpMin, 1),
                BuyMpMin = GetI(map, _numBuyMpMin, 1),
                BuyPetFood = GetB(map, _cboxBuyPetFood, false),
                ChatSec = GetI(map, _numChatSec, 180),
                ChatMsg = GetS(map, _txtChatMsg).Trim(),
                DeathMode = GetB(map, _rdioChetOut) ? 1 : (GetB(map, _rdioChetLenBai, true) ? 2 : 0),
                ThoatXacSau = GetB(map, _cboxThoatXacSau),
                ThoatXacSec = GetI(map, _numThoatXacSec, 20),
                NhanHoiSinh = GetB(map, _cboxNhanHoiSinh),
                AlarmOn = GetB(map, _cboxAlarmOn, true),
                AlarmDisconnect = GetB(map, _cboxAlarmDisconnect, true),
                AlarmDead = GetB(map, _cboxAlarmDead, true),
                AlarmIdle = GetB(map, _cboxAlarmIdle, true),
                AlarmMute = GetB(map, _cboxAlarmMute, false),
                AlarmIdleMin = GetI(map, _numAlarmIdleMin, 10),
                AlarmIdleAction = ComboIdx(GetS(map, _cboAlarmIdleAction), _cboAlarmIdleAction, 0),
            };
            if (cfg.KDMapId < 0 && !string.IsNullOrEmpty(mapTxt.Trim()))
                cfg.KDMapId = ParseMapComboId(mapTxt, -1);
            ParseQ12Dem(map, out cfg.Q12Dem1, out cfg.Q12Dem2, out cfg.Q12Dem3);
            for (int i = 0; i < 10; i++) cfg.FSlots[i] = GetB(map, _cboxFSlots[i], i < 5);
            return cfg;
        }

        private const string KeyQ12Dem = "Q12Dem";

        private static void ParseQ12Dem(Dictionary<string, string> map, out int d1, out int d2, out int d3)
        {
            d1 = 0; d2 = 0; d3 = 0;
            if (map == null) return;
            string raw;
            if (!map.TryGetValue(KeyQ12Dem, out raw) || string.IsNullOrEmpty(raw)) return;
            string today = DateTime.Now.ToString("yyyy-MM-dd");
            string[] parts = raw.Split('|');
            if (parts.Length < 4 || parts[0] != today) return;
            int.TryParse(parts[1], out d1);
            int.TryParse(parts[2], out d2);
            int.TryParse(parts[3], out d3);
            if (d1 < 0) d1 = 0;
            if (d2 < 0) d2 = 0;
            if (d3 < 0) d3 = 0;
        }

        private void IncrementQ12Dem(AccountContext acc, string qName)
        {
            if (acc == null) return;
            int d1, d2, d3;
            ParseQ12Dem(acc.Settings, out d1, out d2, out d3);
            if (qName == "Q1") d1++;
            else if (qName == "Q2") d2++;
            else if (qName == "Q3") d3++;
            else return;
            string today = DateTime.Now.ToString("yyyy-MM-dd");
            acc.Settings[KeyQ12Dem] = string.Format("{0}|{1}|{2}|{3}", today, d1, d2, d3);
            acc.LastModuleCfg = string.Empty;
            _settingsDirty = true;
            try { SaveSettings(); } catch { }
        }

        private AccountRuntimeConfig ReadConfigForAccount(AccountContext acc)
        {
            // Chỉ đọc hồ sơ của chính nhân vật đó, không bao giờ đọc màn hình (màn hình có thể đang hiện nhân vật khác).
            if (acc.Settings.Count == 0) ResetToDefaults(acc);
            return ReadConfigFromDict(acc.Settings, acc);
        }

        private void Timer_Tick(object sender, EventArgs e)
        {
            try { TickCore(); }
            catch (Exception ex)
            {
                AppendLog("Lỗi chu kỳ: " + ex.Message);
                ErrorLog.ReportException("Lỗi chu kỳ", ex);
            }
        }

        private sealed class PendingGameExit
        {
            public DyingProcess Dying;
            public int Pid;
            public ErrorInfo Snapshot;
            public bool AutoClosed;
            public DateTime DetectedAt;
            public bool HasExitCode;
            public uint ExitCode;
            public string LastCmd;
            public DateTime EventLookupAt;
            public bool EventLookupStarted;
            public DateTime EventLookupStartedAt;
            public volatile bool EventLookupDone;
            public volatile string EventLookupResult;
            // FIX-27 F3: quyết định báo động mất kết nối khi có mã thoát (hoặc quá 5s / Dying == null)
            public bool NeedAlarmCheck;
            public bool AlarmDecided;
            public bool NormalUserClose;
            public string AlarmName;
            public bool AlarmEnabled;
            public bool AlarmMute;
            public bool NotInGameBeforeExit;
            public bool HadRecentTcp;
        }

        private readonly List<PendingGameExit> _choMaThoat = new List<PendingGameExit>();
        private int _lastFlushTick = 0;
        private int _lastTcpPollTick = 0;

        // FIX-27 F3.3: Đọc bảng TCP IPv4 theo PID (chỉ đọc, 1 lần cho mọi game mỗi 3 giây).
        private const int AF_INET = 2;
        private const int TCP_TABLE_OWNER_PID_ALL = 5;
        private const uint MIB_TCP_STATE_ESTAB = 5;

        [DllImport("iphlpapi.dll", SetLastError = true)]
        private static extern uint GetExtendedTcpTable(
            IntPtr pTcpTable,
            ref int dwOutBufLen,
            bool sort,
            int ipVersion,
            int tblClass,
            uint reserved);

        private static HashSet<int> ReadEstablishedTcpPids()
        {
            try
            {
                int bufLen = 0;
                uint ret = GetExtendedTcpTable(IntPtr.Zero, ref bufLen, false, AF_INET, TCP_TABLE_OWNER_PID_ALL, 0);
                if (bufLen <= 4) return null;
                bufLen += 4096;
                IntPtr ptr = Marshal.AllocHGlobal(bufLen);
                try
                {
                    ret = GetExtendedTcpTable(ptr, ref bufLen, false, AF_INET, TCP_TABLE_OWNER_PID_ALL, 0);
                    if (ret != 0) return null;
                    int count = Marshal.ReadInt32(ptr);
                    if (count < 0 || 4L + (long)count * 24L > bufLen) return null;
                    var pids = new HashSet<int>();
                    for (int i = 0; i < count; i++)
                    {
                        int rowOff = 4 + i * 24;
                        uint state = (uint)Marshal.ReadInt32(ptr, rowOff);
                        if (state == MIB_TCP_STATE_ESTAB)
                        {
                            int pid = Marshal.ReadInt32(ptr, rowOff + 20);
                            if (pid > 0) pids.Add(pid);
                        }
                    }
                    return pids;
                }
                finally
                {
                    Marshal.FreeHGlobal(ptr);
                }
            }
            catch
            {
                return null;
            }
        }

        private void DecideGameExitAlarm(PendingGameExit p, bool formClosing)
        {
            if (p == null || p.AlarmDecided) return;
            p.AlarmDecided = true;

            bool normalClose = p.NeedAlarmCheck
                && p.HasExitCode
                && p.ExitCode == 0u
                && !p.NotInGameBeforeExit
                && p.HadRecentTcp;
            p.NormalUserClose = normalClose;

            if (!p.NeedAlarmCheck) return;

            if (normalClose)
            {
                AppendLog(string.Format("[PID {0}][{1}] game đã đóng (mã thoát 0, TCP bình thường).", p.Pid, p.AlarmName));
                return;
            }

            if (formClosing || IsDisposed || Disposing) return;
            if (p.AlarmEnabled)
            {
                AppendLog(string.Format("[BÁO ĐỘNG][{0}] MẤT KẾT NỐI", p.AlarmName));
                AddAlarmRow(p.Pid, p.AlarmName, "MẤT KẾT NỐI");
                if (!p.AlarmMute)
                {
                    try { System.Media.SystemSounds.Exclamation.Play(); } catch { }
                }
            }
        }

        private static void MarkAutoClosed(AccountContext acc)
        {
            if (acc == null) return;
            int tick = Environment.TickCount;
            acc.AutoClosedAt = (tick == 0) ? 1 : tick;
        }

        private static bool IsAutoClosed(AccountContext acc)
        {
            if (acc == null) return false;
            int now = Environment.TickCount;
            if (acc.AutoClosedAt != 0 && (uint)unchecked(now - acc.AutoClosedAt) < 180000u) return true;
            if (acc.ManualExitAt != 0 && (uint)unchecked(now - acc.ManualExitAt) < 180000u) return true;
            return false;
        }

        private static string ActiveModules(AccountRuntimeConfig cfg)
        {
            if (cfg == null) return string.Empty;
            var list = new List<string>();
            if (cfg.QBang) list.Add("QBang");
            if (cfg.TNFullAuto) list.Add("TNFullAuto");
            if (cfg.TrongTrot) list.Add("TrongTrot");
            if (cfg.KhoangDuoc) list.Add("KhoangDuoc");
            if (cfg.KhaiKhoang) list.Add("KhaiKhoang");
            if (cfg.HaiDuoc) list.Add("HaiDuoc");
            if (cfg.CheDuoc) list.Add("CheDuoc");
            if (cfg.AcTac) list.Add("AcTac");
            if (cfg.AcBa) list.Add("AcBa");
            if (cfg.QSM) list.Add("QSM");
            if (cfg.KyCuoc) list.Add("KyCuoc");
            if (cfg.TucCau) list.Add("TucCau");
            if (cfg.LinhThu) list.Add("LinhThu");
            if (cfg.BTD) list.Add("BTD");
            if (cfg.MoBTD) list.Add("MoBTD");
            if (cfg.CauPhuc) list.Add("CauPhuc");
            if (cfg.Q1) list.Add("Q1");
            if (cfg.Q2) list.Add("Q2");
            if (cfg.Q3) list.Add("Q3");
            return string.Join(",", list.ToArray());
        }

        private static ErrorInfo BuildErrorInfo(string loai, AccountContext acc, AccountRuntimeConfig cfg, string chiTiet, bool khongGop)
        {
            string map = string.Empty;
            string toaDo = string.Empty;
            if (acc != null)
            {
                if (!string.IsNullOrEmpty(acc.LastSceneName)) map = acc.LastSceneName;
                else if (acc.LastSceneId >= 0) map = "map " + acc.LastSceneId;
                toaDo = acc.LastPosX + "," + acc.LastPosY;
            }
            return new ErrorInfo
            {
                Loai = loai,
                NhanVat = acc != null ? AlarmCharName(acc) : string.Empty,
                Map = map,
                ToaDo = toaDo,
                TrangThai = acc != null ? (acc.ModuleStatus ?? string.Empty) : string.Empty,
                Module = ActiveModules(cfg),
                ChiTiet = chiTiet ?? string.Empty,
                LogGanNhat = acc != null ? new List<string>(acc.RecentLog) : null,
                KhongGop = khongGop
            };
        }

        private void ReportError(string loai, AccountContext acc, AccountRuntimeConfig cfg, string chiTiet)
        {
            ErrorLog.Report(BuildErrorInfo(loai, acc, cfg, chiTiet, false));
        }

        internal static bool TachLoi(string line, out string loai, out string msg)
        {
            loai = null;
            msg = line;
            if (string.IsNullOrEmpty(line) || !line.StartsWith("[LOI:", StringComparison.Ordinal))
                return false;
            int close = line.IndexOf(']', 5);
            if (close < 0) return false;
            int len = close - 5;
            if (len < 1 || len > 40) return false;
            for (int i = 5; i < close; i++)
            {
                char c = line[i];
                bool ok = (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_';
                if (!ok) return false;
            }
            loai = line.Substring(5, len);
            int start = close + 1;
            if (start < line.Length && line[start] == ' ') start++;
            msg = line.Substring(start);
            return true;
        }

        private void NhanLogLua(AccountContext acc, AccountRuntimeConfig cfg, string line)
        {
            string loai, msg;
            if (!TachLoi(line, out loai, out msg))
            {
                AppendLog("[" + acc.CharName + "] " + line);
                return;
            }
            if (_glogin != null)
                msg = LogMask.MaskNames(msg, _glogin.AllKnownUsers());
            AppendLog("[" + acc.CharName + "] " + msg);
            ReportError(loai, acc, cfg, msg);
        }

        private static bool ShouldReportModuleStop(string why)
        {
            if (string.IsNullOrEmpty(why)) return false;
            if (why.IndexOf("_XONG", StringComparison.Ordinal) >= 0) return false;
            if (why.IndexOf("_DU_VONG", StringComparison.Ordinal) >= 0) return false;
            if (why.IndexOf("_HET_LUOT", StringComparison.Ordinal) >= 0) return false;
            if (string.Equals(why, "đủ số vòng", StringComparison.Ordinal)) return false;
            return true;
        }

        private void ProcessPendingGameExits(HashSet<int> pidSet)
        {
            if (_choMaThoat.Count == 0) return;
            DateTime now = DateTime.Now;
            for (int i = _choMaThoat.Count - 1; i >= 0; i--)
            {
                var p = _choMaThoat[i];
                if (!p.HasExitCode)
                {
                    uint code;
                    if (p.Dying != null && p.Dying.TryGetExitCode(out code))
                    {
                        p.HasExitCode = true;
                        p.ExitCode = code;
                        p.LastCmd = p.Dying.ReadLastCommand();
                        p.Dying.Dispose();
                        p.Dying = null;
                        p.EventLookupAt = now.AddSeconds(5.0);
                        DecideGameExitAlarm(p, false);
                    }
                    else if (pidSet != null && pidSet.Contains(p.Pid))
                    {
                        if (p.Dying != null) p.Dying.Dispose();
                        _choMaThoat.RemoveAt(i);
                        AppendLog(string.Format("[PID {0}] Tiến trình quay lại, bỏ theo dõi mã thoát.", p.Pid));
                    }
                    else
                    {
                        if (!p.AlarmDecided && (p.Dying == null || (now - p.DetectedAt).TotalSeconds >= 5.0))
                        {
                            DecideGameExitAlarm(p, false);
                        }
                        if ((now - p.DetectedAt).TotalSeconds >= 30.0)
                        {
                            if (p.Dying != null)
                            {
                                p.LastCmd = p.Dying.ReadLastCommand();
                                p.Dying.Dispose();
                                p.Dying = null;
                            }
                            FinalizeGameExit(p, null);
                            _choMaThoat.RemoveAt(i);
                        }
                    }
                }
                else if (!p.EventLookupStarted)
                {
                    if (now >= p.EventLookupAt)
                    {
                        p.EventLookupStarted = true;
                        p.EventLookupStartedAt = now;
                        PendingGameExit item = p;
                        int targetPid = p.Pid;
                        DateTime detectedAt = p.DetectedAt;
                        System.Threading.ThreadPool.QueueUserWorkItem(delegate
                        {
                            string res = QueryWindowsEventLog(targetPid, detectedAt);
                            item.EventLookupResult = res;
                            item.EventLookupDone = true;
                        });
                    }
                }
                else if (p.EventLookupDone || (now - p.EventLookupStartedAt).TotalSeconds >= 20.0)
                {
                    string winInfo = p.EventLookupDone
                        ? (string.IsNullOrEmpty(p.EventLookupResult) ? "Windows không ghi nhận" : p.EventLookupResult)
                        : "không đọc được";
                    FinalizeGameExit(p, winInfo);
                    _choMaThoat.RemoveAt(i);
                }
            }
        }

        private void FinalizeGameExit(PendingGameExit p, string winInfo)
        {
            bool isCrash = p.HasExitCode && (
                ((p.ExitCode & 0xF0000000u) == 0xC0000000u)
                || p.ExitCode == 0xE06D7363u
                || p.ExitCode == 0x80000003u);
            string loai = isCrash ? "GAME_CRASH" : "GAME_TAT";

            string detail;
            if (p.HasExitCode)
                detail = string.Format("mã thoát 0x{0:X8}; Windows: {1}", p.ExitCode, string.IsNullOrEmpty(winInfo) ? "không đọc được" : winInfo);
            else
                detail = "tiến trình chưa thoát";

            if (!string.IsNullOrEmpty(p.LastCmd))
                detail += "; lệnh cuối chưa xong: " + p.LastCmd;
            if (isCrash && p.AutoClosed)
                detail += " (Auto đang tự đóng)";

            string nv = p.Snapshot != null ? p.Snapshot.NhanVat : string.Empty;
            AppendLog(string.Format("[PID {0}] {1} ({2}): {3}", p.Pid, loai, nv, detail));

            if (!isCrash && p.AutoClosed) return;
            if (!isCrash && p.NormalUserClose) return;
            if (p.Snapshot != null)
            {
                p.Snapshot.Loai = loai;
                p.Snapshot.ChiTiet = detail;
                p.Snapshot.KhongGop = true;
                ErrorLog.Report(p.Snapshot);
            }
        }

        private static string QueryWindowsEventLog(int pid, DateTime detectedAt)
        {
            try
            {
                DateTime minTime = detectedAt.AddMinutes(-2.0);
                using (var el = new EventLog("Application"))
                {
                    EventLogEntryCollection entries = el.Entries;
                    int count = entries.Count;
                    int scanned = 0;
                    for (int i = count - 1; i >= 0 && scanned < 2000; i--, scanned++)
                    {
                        EventLogEntry entry;
                        try { entry = entries[i]; }
                        catch { continue; }
                        if (entry == null) continue;
                        if (entry.TimeGenerated < minTime) break;

                        string src = entry.Source ?? string.Empty;
                        bool isAppErr = string.Equals(src, "Application Error", StringComparison.OrdinalIgnoreCase);
                        bool isAppHang = string.Equals(src, "Application Hang", StringComparison.OrdinalIgnoreCase);
                        bool isWer = string.Equals(src, "Windows Error Reporting", StringComparison.OrdinalIgnoreCase);
                        if (!isAppErr && !isAppHang && !isWer) continue;

                        string[] rs = entry.ReplacementStrings;
                        string msg = string.Empty;
                        try { msg = entry.Message ?? string.Empty; }
                        catch { }

                        bool mentionsClient = msg.IndexOf("KL3DClient.exe", StringComparison.OrdinalIgnoreCase) >= 0;
                        if (!mentionsClient && rs != null)
                        {
                            for (int k = 0; k < rs.Length; k++)
                            {
                                if (rs[k] != null && rs[k].IndexOf("KL3DClient.exe", StringComparison.OrdinalIgnoreCase) >= 0)
                                {
                                    mentionsClient = true;
                                    break;
                                }
                            }
                        }
                        if (!mentionsClient) continue;

                        if (isAppErr && rs != null && rs.Length > 8)
                        {
                            string pidHex = (rs[8] ?? string.Empty).Trim();
                            if (pidHex.StartsWith("0x", StringComparison.OrdinalIgnoreCase))
                                pidHex = pidHex.Substring(2);
                            uint evPid;
                            if (!string.IsNullOrEmpty(pidHex) && uint.TryParse(pidHex, System.Globalization.NumberStyles.HexNumber, System.Globalization.CultureInfo.InvariantCulture, out evPid))
                            {
                                if ((int)evPid != pid) continue;
                            }
                            string mod = rs[3] ?? string.Empty;
                            string exCode = rs[6] ?? string.Empty;
                            string offset = rs[7] ?? string.Empty;
                            return string.Format("Application Error: module={0}, ma={1}, offset={2}", mod, exCode, offset);
                        }

                        string flat = msg.Replace("\r\n", " / ").Replace("\n", " / ").Replace("\r", " / ").Trim();
                        if (flat.Length > 300) flat = flat.Substring(0, 300);
                        return src + ": " + flat;
                    }
                }
                return "Windows không ghi nhận";
            }
            catch
            {
                return "không đọc được";
            }
        }

        private void TickCore()
        {
            int[] pids;
            try { pids = KL3DMemory.EnumerateGameProcessIds(); }
            catch
            {
                _shutdownGuard.ResetEmpty();
                throw;
            }
            _lastGameAlive = pids.Length > 0;
            var pidSet = new HashSet<int>(pids);

            // FIX-27 F3.3: Quét bảng TCP ESTABLISHED một lần cho mọi game, mỗi 3 giây.
            int tcpPollTick = Environment.TickCount;
            if (_accounts.Count > 0 && (_lastTcpPollTick == 0 || (uint)unchecked(tcpPollTick - _lastTcpPollTick) >= 3000u))
            {
                _lastTcpPollTick = tcpPollTick;
                var tcpPids = ReadEstablishedTcpPids();
                if (tcpPids != null)
                {
                    DateTime tcpNow = DateTime.Now;
                    for (int ti = 0; ti < _accounts.Count; ti++)
                    {
                        if (tcpPids.Contains(_accounts[ti].Pid))
                            _accounts[ti].LastTcpEstablishedAt = tcpNow;
                    }
                }
            }

            // Gỡ bỏ các cửa sổ game đã tắt
            for (int i = _accounts.Count - 1; i >= 0; i--)
            {
                if (!pidSet.Contains(_accounts[i].Pid))
                {
                    var goneAcc = _accounts[i];
                    goneAcc.IdleExitRequestedAt = DateTime.MinValue;
                    ClearGoState(goneAcc, "GO: dừng đi tới " + goneAcc.GoName + " (mất kết nối).");
                    int gonePid = goneAcc.Pid;
                    string goneName = goneAcc.CharName;
                    var goneCfg = ReadConfigForAccount(goneAcc);
                    bool autoClosed = IsAutoClosed(goneAcc);
                    bool manualMenuExit = (goneAcc.ManualExitAt != 0 && (uint)unchecked(Environment.TickCount - goneAcc.ManualExitAt) < 180000u);
                    bool needAlarmCheck = goneAcc.WasInGame && !goneAcc.DisconnectAlarmed && !autoClosed;
                    if (goneAcc.WasInGame && !goneAcc.DisconnectAlarmed && manualMenuExit)
                    {
                        AppendLog(string.Format("[Menu][{0}] đang thoát theo lệnh, bỏ qua báo mất kết nối", AlarmCharName(goneAcc)));
                    }
                    DateTime detectedAt = DateTime.Now;
                    bool hadRecentTcp = (goneAcc.LastTcpEstablishedAt != DateTime.MinValue
                        && (detectedAt - goneAcc.LastTcpEstablishedAt).TotalSeconds <= 10.0);
                    bool notInGameBeforeExit = (goneAcc.NotInGameSince != DateTime.MinValue);
                    string alarmName = AlarmCharName(goneAcc);
                    goneAcc.WasInGame = false;
                    ResetIdleTrack(goneAcc);
                    ResetIdleLogTrack(goneAcc);
                    var dying = goneAcc.Mem.TakeDying();
                    var exitSnap = BuildErrorInfo("GAME_TAT", goneAcc, goneCfg, string.Empty, true);
                    _choMaThoat.Add(new PendingGameExit
                    {
                        Dying = dying,
                        Pid = gonePid,
                        Snapshot = exitSnap,
                        AutoClosed = autoClosed,
                        DetectedAt = detectedAt,
                        NeedAlarmCheck = needAlarmCheck,
                        AlarmName = alarmName,
                        AlarmEnabled = (goneCfg != null && goneCfg.AlarmOn && goneCfg.AlarmDisconnect),
                        AlarmMute = (goneCfg != null && goneCfg.AlarmMute),
                        NotInGameBeforeExit = notInGameBeforeExit,
                        HadRecentTcp = hadRecentTcp
                    });
                    RememberProfile(goneAcc);
                    _settingsDirty = true;
                    CloseHotkeyMapping(gonePid);
                    goneAcc.Dispose();
                    _accounts.RemoveAt(i);
                    for (int r = _lvChars.Items.Count - 1; r >= 0; r--)
                    {
                        if (_lvChars.Items[r].Tag is int && (int)_lvChars.Items[r].Tag == gonePid)
                            _lvChars.Items.RemoveAt(r);
                    }
                    AppendLog("Đã ngắt kết nối: " + goneName + " (PID=" + gonePid + ")");
                }
            }
            if (_selectedPid != 0 && GetAccountByPid(_selectedPid) == null)
            {
                // Nhân vật đang chỉnh đã thoát: chuyển sang nhân vật đầu tiên còn lại.
                int np = _accounts.Count > 0 ? _accounts[0].Pid : 0;
                var row = np != 0 ? FindRow(np) : null;
                if (row != null) { _suppressPauseLog = true; row.Selected = true; row.Focused = true; _suppressPauseLog = false; }
                if (np != 0) SwitchSelectedAccount(np); else { _selectedPid = 0; UpdateEditingLabel(); UpdateMobFilterButtonText(null); }
            }

            // Gắn kết các cửa sổ game mới mở
            foreach (int pid in pids)
            {
                if (GetAccountByPid(pid) != null) continue;
                var acc = new AccountContext(pid);
                if (acc.Mem.TryAutoAttach(pid))
                {
                    acc.Mem.LuaEncoding = SelectedEncoding();
                    ResetToDefaults(acc);   // nhân vật mới: cấu hình mặc định, không chép từ màn hình
                    _accounts.Add(acc);
                    if (_selectedPid == 0) _selectedPid = pid;
                }
                else
                {
                    if (!string.IsNullOrEmpty(acc.Mem.LastErrorMessage))
                        _lblStatus.Text = acc.Mem.LastErrorMessage;
                    acc.Dispose();
                }
            }

            if (_glogin != null)
            {
                try { _glogin.Tick(); }
                catch (Exception ex)
                {
                    AppendLog("L-Login lỗi: " + ex.Message);
                    ErrorLog.ReportException("L-Login", ex);
                }
            }

            ProcessPendingGameExits(pidSet);
            int flushTick = Environment.TickCount;
            if (_lastFlushTick == 0 || (uint)unchecked(flushTick - _lastFlushTick) >= 5000u)
            {
                _lastFlushTick = flushTick;
                ErrorLog.Flush(false);
            }

            if (_shutdownAt.HasValue && DateTime.Now >= _shutdownAt.Value)
            {
                _shutdownAt = null;
                if (_btnShutdown != null) _btnShutdown.Text = "Shutdown";
                if (_shutdownGuard.StartSchedule())
                    ShowShutdownCountdown();
                else
                    UpdateShutdownCountdownText();
            }
            bool shutdownArmed = _mShutdownWhenNoGame != null && _mShutdownWhenNoGame.Checked;
            bool shutdownLoginPending = _glogin != null && _glogin.HasPendingLogin();
            if (_shutdownGuard.Tick(_shutdownClock.ElapsedMilliseconds, shutdownArmed, pids.Length > 0, _choMaThoat.Count > 0, shutdownLoginPending) == ShutdownAction.StartCountdown)
                ShowShutdownCountdown();

            if (_accounts.Count == 0)
            {
                _lblStatus.Text = "Vị trí: Chưa tìm thấy KL3DClient.exe (WuXiaShiJie WndClass)";
                _lvChars.Columns[0].Text = "Tên nhân vật (0)";
                _selectedPid = 0;
                return;
            }

            _tickCount++;
            int now = NowMs();
            int onlineCount = 0;

            foreach (var acc in _accounts)
            {
                if (!acc.Mem.TryAutoAttach(acc.Pid)) continue;
                CheckLuaFilesChanged(acc);

                var snap = acc.Mem.ReadPlayerSnapshot();
                if (acc.Mem.ObjectManagerSource != null && acc.Mem.ObjectManagerSource != acc.ObjMgrSourceLogged)
                {
                    acc.ObjMgrSourceLogged = acc.Mem.ObjectManagerSource;
                    AppendLog(string.Format("[PID {0}] Đọc nhân vật qua CObjectManager: {1}.", acc.Pid, acc.ObjMgrSourceLogged));
                }
                // GHOST-01 (46w): theo dõi khoảng MySelf rỗng để phân biệt đổi nhân vật thật với lỗi "hiện thành quái".
                // GHOST-02 (26/12): chế độ thử giả lập tên "GHOST_TEST" đi qua đúng luồng GHOST-01.
                string readName;
                if (snap.PlayerMySelfPtr == IntPtr.Zero)
                {
                    if (acc.GhostTest)
                    {
                        AppendLog(string.Format("[GHOST][TEST] Hủy thử ({0}): MySelf rỗng", acc.ProfileCharName ?? acc.CharName));
                        acc.GhostTest = false;
                        acc.GhostTestEnding = (acc.GhostSince != DateTime.MinValue);
                        acc.GhostTestStart = DateTime.MinValue;
                        acc.GhostTestSceneAt = DateTime.MinValue;
                        acc.GhostTestPollAt = 0;
                    }
                    acc.MySelfGapSinceName = true;
                    acc.GhostLuaSynced = false;
                    readName = "(Chọn NV)";
                    acc.CharName = readName;
                }
                else
                {
                    readName = string.IsNullOrEmpty(snap.Name) ? "(Đang đọc)" : snap.Name;
                    bool validRead = !string.IsNullOrEmpty(readName) && !readName.StartsWith("(");
                    if (acc.GhostTest)
                    {
                        if (validRead && readName == acc.ProfileCharName)
                        {
                            readName = "GHOST_TEST";
                        }
                        else if (validRead)
                        {
                            AppendLog(string.Format("[GHOST][TEST] Hủy thử ({0}): tên đọc được khác tên thật ({1})", acc.ProfileCharName, readName));
                            acc.GhostTest = false;
                            acc.GhostTestEnding = false;
                            acc.GhostTestStart = DateTime.MinValue;
                            acc.GhostTestSceneAt = DateTime.MinValue;
                            acc.GhostTestPollAt = 0;
                            if (acc.GhostSince != DateTime.MinValue && acc.GhostName == "GHOST_TEST")
                            {
                                acc.GhostSince = DateTime.MinValue;
                                acc.GhostName = string.Empty;
                                acc.GhostAlarmed = false;
                            }
                        }
                    }
                    bool isGhost = validRead
                        && acc.HasLoadedSavedProfile
                        && !string.IsNullOrEmpty(acc.ProfileCharName)
                        && !acc.ProfileCharName.StartsWith("(")
                        && readName != acc.ProfileCharName
                        && (!acc.MySelfGapSinceName || (acc.GhostSince != DateTime.MinValue && readName == acc.GhostName));

                    if (isGhost)
                    {
                        // Giả đổi nhân vật: giữ nguyên Settings, ModuleStatus, trạng thái module và tên thật.
                        acc.CharName = acc.ProfileCharName;
                        DateTime nowDt = DateTime.Now;
                        if (acc.GhostSince == DateTime.MinValue)
                        {
                            acc.GhostSince = nowDt;
                            acc.GhostName = readName;
                            acc.GhostAlarmed = false;
                            if (!acc.GhostTest)
                            {
                                string today = nowDt.ToString("yyyy-MM-dd");
                                if (acc.GhostCountDate != today)
                                {
                                    acc.GhostCountDate = today;
                                    acc.GhostCountToday = 0;
                                }
                                acc.GhostCountToday++;
                            }

                            string scTxt = "?", xTxt = "?", yTxt = "?", ids = "?", mobs = string.Empty;
                            if (acc.Mem.IsCoreInjected())
                            {
                                if (acc.GhostTest && !acc.LuaBootstrapped)
                                    EnsureAutoLuaLoaded(acc);
                                try
                                {
                                    string sp = acc.Mem.QueryLua(
                                        "local s,x,y='?','?','?'; " +
                                        "pcall(function() if GetSceneID then s=tostring(GetSceneID()) end end); " +
                                        "pcall(function() if KL3DUI and KL3DUI.GetPos then local a,b=KL3DUI.GetPos(); x=tostring(math.floor((tonumber(a) or 0)+0.5)); y=tostring(math.floor((tonumber(b) or 0)+0.5)) end end); " +
                                        "__KL3D_OUT = s .. '|' .. x .. '|' .. y");
                                    if (!string.IsNullOrEmpty(sp))
                                    {
                                        string[] parts = sp.Split('|');
                                        if (parts.Length >= 3) { scTxt = parts[0]; xTxt = parts[1]; yTxt = parts[2]; }
                                    }
                                }
                                catch { }
                                try
                                {
                                    string idRes = acc.Mem.QueryLua("if KL3D_SelfIds then __KL3D_OUT = KL3D_SelfIds() end");
                                    if (!string.IsNullOrEmpty(idRes)) ids = idRes;
                                }
                                catch { }
                                try
                                {
                                    string mr = acc.Mem.QueryLua("if KL3D_ListMobs then local m = KL3D_ListMobs(); __KL3D_OUT = tostring(m or '') end");
                                    if (!string.IsNullOrEmpty(mr))
                                        mobs = mr.Length > 300 ? mr.Substring(0, 300) : mr;
                                }
                                catch { }
                                try
                                {
                                    // Khi thử GHOST-02, truyền chuỗi rỗng để Lua không tự tắt sớm vì Player:GetName() vẫn là tên thật.
                                    string beginName = acc.GhostTest ? string.Empty : acc.ProfileCharName;
                                    acc.Mem.ExecuteLua("if KL3DAuto and KL3DAuto.GhostBegin then pcall(KL3DAuto.GhostBegin, " + LuaStr(beginName) + ") end");
                                }
                                catch { }
                            }
                            if (acc.GhostTest)
                            {
                                AppendLog(string.Format("[GHOST][TEST] Hiện thành quái: {0} -> {1}, map {2}, toạ độ ({3},{4}), ids={5}",
                                    acc.ProfileCharName, readName, scTxt, xTxt, yTxt, ids));
                                AppendLog(string.Format("[GHOST][TEST] Quái gần ({0}): {1}", acc.ProfileCharName, string.IsNullOrEmpty(mobs) ? "(trống)" : mobs));
                            }
                            else
                            {
                                AppendLog(string.Format("[GHOST] Hiện thành quái: {0} -> {1}, map {2}, toạ độ ({3},{4}), lần thứ {5} trong ngày, ids={6}",
                                    acc.ProfileCharName, readName, scTxt, xTxt, yTxt, acc.GhostCountToday, ids));
                                AppendLog(string.Format("[GHOST] Quái gần ({0}): {1}", acc.ProfileCharName, string.IsNullOrEmpty(mobs) ? "(trống)" : mobs));
                            }
                        }
                        else if (!acc.GhostAlarmed && (nowDt - acc.GhostSince).TotalSeconds >= 180.0)
                        {
                            if (acc.GhostTest)
                            {
                                AppendLog(string.Format("[GHOST][TEST] Quá 3 phút chưa đổi được cảnh - hủy thử ({0})", acc.ProfileCharName));
                                acc.GhostTest = false;
                                acc.GhostTestEnding = true;
                                acc.GhostTestStart = DateTime.MinValue;
                                acc.GhostTestSceneAt = DateTime.MinValue;
                                acc.GhostTestPollAt = 0;
                            }
                            else
                            {
                                acc.GhostAlarmed = true;
                                var ghostCfg = ReadConfigForAccount(acc);
                                string ghostMsg = "Nhân vật hiện thành quái (" + acc.GhostName + ") quá 3 phút, đã đứng im";
                                ReportError("HIEN_THANH_QUAI", acc, ghostCfg, ghostMsg);
                                RaiseAlarm(acc, ghostCfg, ghostMsg);
                                if (acc.Mem.IsCoreInjected())
                                {
                                    try { acc.Mem.ExecuteLua("if KL3DAuto and KL3DAuto.GhostStop then pcall(KL3DAuto.GhostStop) end"); }
                                    catch { }
                                }
                            }
                        }

                        // GHOST-02 (mục 5): theo dõi phase của Lua mỗi ~1 s để kết thúc giả lập sau 20 s đổi cảnh hoặc khi DUNG.
                        if (acc.GhostTest && acc.GhostSince != DateTime.MinValue)
                        {
                            if (acc.GhostTestPollAt == 0 || unchecked(now - acc.GhostTestPollAt) >= 1000)
                            {
                                acc.GhostTestPollAt = now;
                                if (acc.Mem.IsCoreInjected())
                                {
                                    string phase = null;
                                    try
                                    {
                                        phase = acc.Mem.QueryLua("if KL3DAuto and KL3DAuto.Ghost then __KL3D_OUT = tostring(KL3DAuto.Ghost.phase) end");
                                    }
                                    catch { }
                                    if (phase == "DA_DOI")
                                    {
                                        if (acc.GhostTestSceneAt == DateTime.MinValue)
                                        {
                                            acc.GhostTestSceneAt = nowDt;
                                            AppendLog(string.Format("[GHOST][TEST] Đã đổi cảnh, 20 giây nữa giả lập hết lỗi ({0})", acc.ProfileCharName));
                                        }
                                    }
                                    else if (phase == "DUNG")
                                    {
                                        AppendLog(string.Format("[GHOST][TEST] Lua dừng (phase=DUNG) - kết thúc thử ({0})", acc.ProfileCharName));
                                        acc.GhostTest = false;
                                        acc.GhostTestEnding = true;
                                        acc.GhostTestStart = DateTime.MinValue;
                                        acc.GhostTestSceneAt = DateTime.MinValue;
                                        acc.GhostTestPollAt = 0;
                                    }
                                }
                            }
                            if (acc.GhostTest && acc.GhostTestSceneAt != DateTime.MinValue && (nowDt - acc.GhostTestSceneAt).TotalSeconds >= 20.0)
                            {
                                acc.GhostTest = false;
                                acc.GhostTestEnding = true;
                                acc.GhostTestStart = DateTime.MinValue;
                                acc.GhostTestSceneAt = DateTime.MinValue;
                                acc.GhostTestPollAt = 0;
                            }
                        }
                    }
                    else if (validRead && acc.HasLoadedSavedProfile && readName == acc.ProfileCharName)
                    {
                        acc.MySelfGapSinceName = false;
                        if (acc.GhostSince != DateTime.MinValue)
                        {
                            double secs = (DateTime.Now - acc.GhostSince).TotalSeconds;
                            string oldGhost = acc.GhostName;
                            string ids = "?";
                            if (acc.Mem.IsCoreInjected())
                            {
                                try
                                {
                                    string idRes = acc.Mem.QueryLua("if KL3D_SelfIds then __KL3D_OUT = KL3D_SelfIds() end");
                                    if (!string.IsNullOrEmpty(idRes)) ids = idRes;
                                }
                                catch { }
                                try
                                {
                                    acc.Mem.ExecuteLua("if KL3DAuto and KL3DAuto.GhostEnd then pcall(KL3DAuto.GhostEnd) end");
                                    acc.GhostLuaSynced = true;
                                }
                                catch { }
                            }
                            string endTag = (acc.GhostTest || acc.GhostTestEnding) ? "[GHOST][TEST]" : "[GHOST]";
                            AppendLog(string.Format("{0} Hết hiện thành quái sau {1:0} s ({2}), ids={3}", endTag, secs, oldGhost, ids));
                            acc.GhostSince = DateTime.MinValue;
                            acc.GhostName = string.Empty;
                            acc.GhostAlarmed = false;
                            acc.GhostTest = false;
                            acc.GhostTestEnding = false;
                            acc.GhostTestStart = DateTime.MinValue;
                            acc.GhostTestSceneAt = DateTime.MinValue;
                            acc.GhostTestPollAt = 0;
                        }
                        else if (!acc.GhostLuaSynced && acc.Mem.IsCoreInjected())
                        {
                            try
                            {
                                acc.Mem.ExecuteLua("if KL3DAuto and KL3DAuto.Ghost and KL3DAuto.Ghost.on then pcall(KL3DAuto.GhostEnd) end");
                            }
                            catch { }
                            acc.GhostLuaSynced = true;
                        }
                        acc.CharName = readName;
                    }
                    else if (validRead && acc.HasLoadedSavedProfile && acc.GhostSince != DateTime.MinValue && acc.MySelfGapSinceName && readName != acc.GhostName && readName != acc.ProfileCharName)
                    {
                        // Đang ghost mà đọc được tên mới khác cả GhostName lẫn ProfileCharName sau khoảng MySelf rỗng => đổi nhân vật thật.
                        if (acc.Mem.IsCoreInjected())
                        {
                            try { acc.Mem.ExecuteLua("if KL3DAuto and KL3DAuto.GhostEnd then pcall(KL3DAuto.GhostEnd) end"); }
                            catch { }
                        }
                        acc.GhostSince = DateTime.MinValue;
                        acc.GhostName = string.Empty;
                        acc.GhostAlarmed = false;
                        acc.GhostTest = false;
                        acc.GhostTestEnding = false;
                        acc.GhostTestStart = DateTime.MinValue;
                        acc.GhostTestSceneAt = DateTime.MinValue;
                        acc.GhostTestPollAt = 0;
                        acc.CharName = readName;
                    }
                    else if (!validRead && acc.GhostSince != DateTime.MinValue)
                    {
                        acc.CharName = acc.ProfileCharName;
                    }
                    else
                    {
                        acc.CharName = readName;
                    }
                }
                acc.HpPct = snap.TargetHPPercent <= 1.0f ? snap.TargetHPPercent * 100.0f : snap.TargetHPPercent;
                if (snap.PlayerMySelfPtr != IntPtr.Zero) onlineCount++;

                // Tự động nạp hồ sơ cấu hình riêng nếu nhân vật này đã từng lưu
                // Đăng xuất rồi vào nhân vật KHÁC trong cùng cửa sổ game (05/12, Sandy): cất hồ sơ nhân vật cũ,
                // nạp hồ sơ của nhân vật mới (chưa có thì dùng mặc định), xoá trạng thái module của nhân vật cũ.
                if (acc.HasLoadedSavedProfile && !string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("(")
                    && acc.ProfileCharName != null && acc.ProfileCharName != acc.CharName)
                {
                    SwitchProfile(acc);
                }
                if (!acc.HasLoadedSavedProfile && !string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("("))
                {
                    acc.HasLoadedSavedProfile = true;
                    acc.ProfileCharName = acc.CharName;
                    Dictionary<string, string> prof;
                    if (_savedCharProfiles.TryGetValue(acc.CharName, out prof))
                    {
                        ResetToDefaults(acc);
                        foreach (var kv in prof) acc.Settings[kv.Key] = kv.Value;
                        AppendLog("Đã nạp hồ sơ riêng cho nhân vật: " + acc.CharName);
                    }
                    else
                    {
                        // Giữ mặc định (cùng các thay đổi bạn đã chỉnh cho dòng này trước khi đọc được tên).
                        AppendLog("Nhân vật mới " + acc.CharName + ": dùng cấu hình MẶC ĐỊNH (bấm \"Chép cấu hình từ…\" nếu muốn chép từ nhân vật khác).");
                    }
                    RememberProfile(acc);
                    _settingsDirty = true;
                    if (acc == ActiveAccount) ApplyAccountToUi(acc);
                }

                var cfg = ReadConfigForAccount(acc);
                bool inGameNow = snap.PlayerMySelfPtr != IntPtr.Zero && !string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("(");
                if (inGameNow)
                {
                    DateTime nowDt = DateTime.Now;
                    if (acc.InGameSince == DateTime.MinValue) acc.InGameSince = nowDt;
                    acc.NotInGameSince = DateTime.MinValue;
                    acc.WasInGame = true;
                    if ((nowDt - acc.InGameSince).TotalSeconds >= 60.0)
                        acc.DisconnectAlarmed = false;
                }
                else if (snap.PlayerMySelfPtr != IntPtr.Zero && acc.CharName == "(Đang đọc)")
                {
                    // Đang đọc tên nhân vật: coi như vẫn trong game, bỏ qua tick này.
                }
                else if (acc.WasInGame)
                {
                    DateTime nowDt = DateTime.Now;
                    acc.InGameSince = DateTime.MinValue;
                    if (acc.NotInGameSince == DateTime.MinValue) acc.NotInGameSince = nowDt;
                    if ((nowDt - acc.NotInGameSince).TotalSeconds >= 20.0)
                        NotifyDisconnected(acc, cfg, true);
                }
                TickAccount(acc, snap, cfg, now);
            }

            _lvChars.Columns[0].Text = string.Format("Tên nhân vật ({0})", onlineCount > 0 ? onlineCount : _accounts.Count);
            if (_tickCount % 5 == 0) UpdateEditingLabel();
            // Tự lưu .ini khi có thay đổi (khoảng 30 giây một lần), khỏi mất cấu hình nếu Auto bị tắt ngang.
            if (_settingsDirty && _tickCount % 160 == 0)
            {
                try { SaveSettings(); } catch (Exception ex) { AppendLog("Không lưu được cấu hình: " + ex.Message); }
            }
        }

        private void TickAccount(AccountContext acc, KL3DPlayerSnapshot snap, AccountRuntimeConfig cfg, int now)
        {
            // Giữ trạng thái Ẩn cửa sổ game kể cả khi nhân vật Tạm dừng (chống game tự hiện lại khi đổi map/reset D3D)
            // Bỏ nén RAM định kỳ (160 tick) để tránh khựng khi đang Q bang/đánh; chỉ nén 1 lần lúc ẩn.
            if (acc.GameHidden && acc.Mem.WindowHandle != IntPtr.Zero)
            {
                if (_tickCount % 8 == 0)
                {
                    if (acc.HiddenOffscreenMode)
                    {
                        RECT r;
                        if (GetWindowRect(acc.Mem.WindowHandle, out r) && r.Left > -10000 && r.Top > -10000)
                        {
                            SetWindowPos(acc.Mem.WindowHandle, IntPtr.Zero, -32000, -32000, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
                            AppendLog("[" + acc.CharName + "] Ẩn game");
                        }
                    }
                    else if (IsWindowVisible(acc.Mem.WindowHandle))
                    {
                        ShowWindow(acc.Mem.WindowHandle, 7);
                        ShowWindow(acc.Mem.WindowHandle, 0);
                        AppendLog("[" + acc.CharName + "] Ẩn game");
                    }
                }
                // C2: đo xem game có bị "ngủ" khi ẩn không (mỗi 30s)
                if (acc.UiHelperBootstrapped && acc.Mem.IsCoreInjected() &&
                    (acc.HiddenLastRealTick == 0 || unchecked(now - acc.HiddenLastRealTick) >= 30000))
                {
                    string pr = acc.Mem.QueryLua("if KL3DUI and KL3DUI.HiddenSleepProbe then pcall(KL3DUI.HiddenSleepProbe) end");
                    if (!string.IsNullOrEmpty(pr))
                    {
                        string[] ps = pr.Split('|');
                        long gTick; double px, py; int act;
                        if (ps.Length >= 4 &&
                            long.TryParse(ps[0], out gTick) &&
                            double.TryParse(ps[1], System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out px) &&
                            double.TryParse(ps[2], System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out py) &&
                            int.TryParse(ps[3], out act))
                        {
                            if (acc.HiddenLastRealTick != 0)
                            {
                                int dReal = unchecked(now - acc.HiddenLastRealTick);
                                long dGame = gTick - acc.HiddenLastGameTick;
                                double dx = px - acc.HiddenLastPosX, dy = py - acc.HiddenLastPosY;
                                double dPos = Math.Sqrt(dx * dx + dy * dy);
                                AppendLog(string.Format(System.Globalization.CultureInfo.InvariantCulture,
                                    "[{0}] Ẩn: đồng hồ game +{1} ms / thực +{2} ms, vị trí đổi {3:0.0} ô, act={4}",
                                    acc.CharName, dGame, dReal, dPos, act));
                                if (act == 2 && dPos < 0.5) acc.HiddenAct2StuckCount++;
                                else acc.HiddenAct2StuckCount = 0;
                                if (acc.HiddenAct2StuckCount >= 2)
                                    AppendLog("[" + acc.CharName + "] Game ngủ khi ẩn");
                            }
                            acc.HiddenLastRealTick = now;
                            acc.HiddenLastGameTick = gTick;
                            acc.HiddenLastPosX = px;
                            acc.HiddenLastPosY = py;
                        }
                    }
                }
            }

            string modeText = (cfg.AcTac || cfg.AcBa) ? "AT/AB"
                : cfg.KyCuoc ? "Kỳ Cuộc"
                : cfg.TucCau ? "Túc Cầu"
                : cfg.TNFullAuto ? "T.Nhân"
                : cfg.CheDuoc ? "Chế Dược"
                : (cfg.TrongTrot || cfg.KhoangDuoc || cfg.KhaiKhoang || cfg.HaiDuoc) ? "K.N.Sống"
                : (cfg.DanhQuai ? (cfg.BanKinh ? "Quanh điểm" : "Train") : "Tự do");

            string stateText;
            if (snap.PlayerMySelfPtr == IntPtr.Zero) stateText = (_glogin != null ? _glogin.StatusForPid(acc.Pid) : null) ?? "Login";
            else if (acc.GhostSince != DateTime.MinValue) stateText = "GHOST: " + acc.GhostName;
            else if (!acc.IsAutoEnabled) stateText = (acc.GoMap >= 0 && !string.IsNullOrEmpty(acc.GoName)) ? ("Go: " + acc.GoName) : "Tạm dừng";
            else if (acc.IsDead) stateText = "Đã chết";
            else if (!string.IsNullOrEmpty(acc.VeThanhStatus)) stateText = FormatVeThanhStatus(acc.VeThanhStatus);
            else if (!string.IsNullOrEmpty(acc.ModuleStatus) && cfg.AnyModuleOn) stateText = acc.ModuleStatus;
            else if (cfg.DanhQuai)
            {
                if (cfg.DanhTheoKey && !string.IsNullOrEmpty(acc.KeyStatus))
                {
                    if (acc.KeyStatus == "TRAIN" && !string.IsNullOrEmpty(acc.KeyTargetName)) stateText = "Theo Key: " + acc.KeyTargetName;
                    else if (acc.KeyStatus == "KEY_CHO") stateText = "Chờ Key đánh";
                    else if (acc.KeyStatus == "THEO_KEY" || acc.KeyStatus == "KEY_DI_TOI") stateText = "Chạy tới Key";
                    else if (acc.KeyStatus == "KEY_XA") stateText = "Key ở xa";
                    else stateText = acc.AutoTrainOn ? "Đánh quái" : "Lên bãi";
                }
                else
                {
                    stateText = acc.AutoTrainOn ? "Đánh quái" : "Lên bãi";
                }
            }
            else stateText = "Đứng yên";

            if (acc == ActiveAccount)
            {
                string bagTxt = acc.BagMax > 0 ? string.Format(" | Túi {0}/{1}", acc.BagUsed, acc.BagMax) : "";
                _lblStatus.Text = string.IsNullOrEmpty(acc.LastSceneName)
                    ? string.Format("[{0}] PID={1} | Base=0x{2:X8} | {3}ms", acc.CharName, snap.ProcessId, snap.BaseAddress.ToInt32(), _timer.Interval)
                    : string.Format("[{0}] {1} ({2}, {3}) | PID={4}{5}", acc.CharName, acc.LastSceneName, acc.LastPosX, acc.LastPosY, snap.ProcessId, bagTxt);
                if (_mTrainSpeed != null && _mTrainSpeed.Checked && !string.IsNullOrEmpty(acc.TrainSpeedText))
                    _lblStatus.Text += " | " + acc.TrainSpeedText;
                UpdateTienIchLabels(acc, cfg);
            }

            string hpStr = string.Format("{0:0}%", acc.HpPct);
            string mpStr = acc.MpPct + "%";
            string hideStr = acc.GameHidden ? "Có" : "Không";

            ListViewItem item = null;
            foreach (ListViewItem it in _lvChars.Items)
            {
                if (it.Tag is int && (int)it.Tag == acc.Pid) { item = it; break; }
            }
            if (item == null)
            {
                _suppressPauseLog = true;
                item = new ListViewItem(acc.CharName) { Checked = acc.IsAutoEnabled, Tag = acc.Pid };
                item.SubItems.Add(hpStr);
                item.SubItems.Add(mpStr);
                item.SubItems.Add(acc.PetHpText);
                item.SubItems.Add(modeText);
                item.SubItems.Add(stateText);
                item.SubItems.Add(hideStr);
                if (_lvChars.Items.Count == 0) item.Selected = true;
                _lvChars.Items.Add(item);
                _suppressPauseLog = false;
                AppendLog("Đã gắn kết nhân vật: " + acc.CharName + " (PID=" + snap.ProcessId + ")");
            }
            else
            {
                if (item.Text != acc.CharName) item.Text = acc.CharName;
                if (item.SubItems[1].Text != hpStr) item.SubItems[1].Text = hpStr;
                if (item.SubItems[2].Text != mpStr) item.SubItems[2].Text = mpStr;
                if (item.SubItems[3].Text != acc.PetHpText) item.SubItems[3].Text = acc.PetHpText;
                if (item.SubItems[4].Text != modeText) item.SubItems[4].Text = modeText;
                if (item.SubItems[5].Text != stateText) item.SubItems[5].Text = stateText;
                if (item.SubItems[6].Text != hideStr) item.SubItems[6].Text = hideStr;
            }

            if (snap.PlayerMySelfPtr == IntPtr.Zero) { acc.DeadSince = DateTime.MinValue; acc.IdleExitRequestedAt = DateTime.MinValue; ResetIdleTrack(acc); ResetIdleLogTrack(acc); ClearGoState(acc, "GO: dừng đi tới " + acc.GoName + " (ra màn đăng nhập)."); return; }

            string coreDll = ResolveCoreDllPath();
            if (!acc.Mem.EnsureCoreInjected(coreDll)) return;

            if (_tickCount % 5 == 1)
            {
                PollGameStatus(acc);
                CheckDeathAlarm(acc, cfg);
            }
            if (acc == ActiveAccount)
                UpdateTrainSpeed(acc);   // nhãn tab Tiện ích > Tốc độ train; menu "Dự đoán tốc độ train" chỉ bật/tắt chữ ở thanh trạng thái

            // Tự lên cấp (tab Tiện ích, demo): đủ EXP và cấp < ngưỡng => hàm lên cấp của game AskLevelUp, 30 s / lần
            if (cfg.TuUpLevel && acc.IsAutoEnabled && (acc.LevelUpAt == 0 || unchecked(NowMs() - acc.LevelUpAt) >= 30000))
            {
                acc.LevelUpAt = NowMs();
                string lu = acc.Mem.QueryLua(string.Format(System.Globalization.CultureInfo.InvariantCulture,
                    "local lv, e, n = 0, 0, 0; pcall(function() lv = tonumber(Player:GetData('LEVEL')) or 0; e = tonumber(Player:GetData('EXP')) or 0; n = tonumber(Player:GetData('NEEDEXP')) or 0 end); " +
                    "__KL3D_OUT = 'NO'; if lv > 0 and lv < {0} and n > 0 and e >= n and type(AskLevelUp) == 'function' then pcall(AskLevelUp); __KL3D_OUT = 'UP' .. lv end", cfg.UpLevel));
                if (lu != null && lu.StartsWith("UP")) AppendLog("[" + acc.CharName + "] Tự lên cấp: gọi lên cấp từ level " + lu.Substring(2) + ".");
            }

            // GO-01 (46h): tự di chuyển tới điểm đến khi đang Tạm dừng
            if (acc.GoMap >= 0)
            {
                if (acc.IsAutoEnabled)
                {
                    ClearGoState(acc, "GO: dừng đi tới " + acc.GoName + " (đã bật lại auto).");
                }
                else if (acc.IsDead)
                {
                    ClearGoState(acc, "GO: dừng đi tới " + acc.GoName + " (nhân vật đã chết).");
                }
                else if (acc.GoSince != DateTime.MinValue && (DateTime.Now - acc.GoSince).TotalMinutes >= 10.0)
                {
                    ClearGoState(acc, "GO: quá 10 phút chưa tới " + acc.GoName + ", dừng");
                }
                else if (_tickCount % 5 == 1)
                {
                    string gr = acc.Mem.QueryLua(string.Format(
                        "if GAutoAdapter and GAutoAdapter.MoveTo then local ok, a, b = pcall(GAutoAdapter.MoveTo, {0}, {1}, {2}, {3}) __KL3D_OUT = tostring(ok) .. '|' .. tostring(a) .. '|' .. tostring(b) else __KL3D_OUT = 'NOADAPTER' end",
                        acc.GoX, acc.GoY, acc.GoMap, now));
                    if (!string.IsNullOrEmpty(gr))
                    {
                        if (gr.Contains("ARRIVED"))
                            ClearGoState(acc, "GO: đã tới " + acc.GoName);
                        else if (gr == "NOADAPTER")
                            ClearGoState(acc, "GO: dừng đi tới " + acc.GoName + " (thiếu GAutoAdapter).");
                    }
                }
            }

            // 46m: Tự đồng ý lời mời đội từ nhân vật đang mở trong Auto (chạy cả khi Tạm dừng)
            if (cfg.PTAccAuto && !acc.IsDead && acc.UiHelperBootstrapped && acc.Mem != null && acc.Mem.IsCoreInjected()
                && !string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("(")
                && (DateTime.Now - acc.TeamAcceptAt).TotalMilliseconds >= 1000)
            {
                acc.TeamAcceptAt = DateTime.Now;
                string others = GetSamePcOtherNames(acc);
                if (!string.IsNullOrEmpty(others))
                {
                    string kq = null;
                    try
                    {
                        kq = acc.Mem.QueryLua("if KL3DUI and KL3DUI.AutoAcceptTeam then KL3DUI.AutoAcceptTeam(" + LuaStr(others) + ", " + now + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end");
                    }
                    catch (Exception ex)
                    {
                        kq = "LOI|" + ex.Message;
                    }
                    if (!string.IsNullOrEmpty(kq))
                    {
                        if (kq.StartsWith("OK|"))
                        {
                            acc.TeamStrangerLogged = string.Empty;
                            AppendLog("[Đội][" + AlarmCharName(acc) + "] đã đồng ý vào đội của " + kq.Substring(3));
                        }
                        else if (kq.StartsWith("BO_QUA|nguoi la:"))
                        {
                            string stranger = kq.Substring("BO_QUA|nguoi la:".Length);
                            if (stranger != acc.TeamStrangerLogged)
                            {
                                acc.TeamStrangerLogged = stranger;
                                AppendLog("[Đội][" + AlarmCharName(acc) + "] lời mời từ " + stranger + ": không phải acc trong Auto, bỏ qua");
                            }
                        }
                        else if (kq.StartsWith("LOI|"))
                        {
                            DateTime nowDt = DateTime.Now;
                            if (acc.TeamAcceptErrAt == DateTime.MinValue || (nowDt - acc.TeamAcceptErrAt).TotalMinutes >= 5.0)
                            {
                                acc.TeamAcceptErrAt = nowDt;
                                AppendLog("[Đội][" + AlarmCharName(acc) + "] tự đồng ý đội lỗi: " + kq);
                            }
                        }
                    }
                }
            }

            if (!acc.IsAutoEnabled)
            {
                ResetIdleTrack(acc);
                ResetIdleLogTrack(acc);
                StopFightIfNeeded(acc);
                return;
            }
            if (!EnsureUiHelpersLoaded(acc)) return;

            // 0. Sau khi chết
            if (_tickCount % 5 == 3)
            {
                string ds = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.HandleDeath then pcall(KL3DUI.HandleDeath, {0}, {1}, {2}, {3}, {4}) end",
                    cfg.DeathMode, B(cfg.ThoatXacSau), cfg.ThoatXacSec, now, B(cfg.NhanHoiSinh)));
                if (ds != acc.LastDeathState && !string.IsNullOrEmpty(ds))
                {
                    if (ds == "DEAD") AppendLog("[" + acc.CharName + "] Nhân vật đã chết.");
                    else if (ds == "RELEASE") AppendLog("[" + acc.CharName + "] Thoát xác (về điểm hồi sinh).");
                    else if (ds.StartsWith("OUT"))
                    {
                        if (ds.Contains("LOI"))
                            AppendLog("[" + acc.CharName + "] Đã chết => thoát ra chọn máy chủ thất bại: " + ds);
                        else if (ds != "OUT|CHO")
                            AppendLog("[" + acc.CharName + "] Đã chết => thoát ra chọn máy chủ (" + ds + ").");
                    }
                    else if (ds == "REVIVED")
                    {
                        AppendLog("[" + acc.CharName + "] Nhân vật đã sống lại.");
                        if (cfg.DeathMode == 2 && (cfg.DanhQuai || cfg.BanKinh))
                        {
                            EnsureAutoLuaLoaded(acc);
                            acc.Mem.ExecuteLua(string.Format("if GAutoAdapter and GAutoAdapter.MoveTo then pcall(GAutoAdapter.MoveTo, {0}, {1}, {2}, {3}) end",
                                cfg.TrainX, cfg.TrainY, cfg.TrainMap, now));
                        }
                    }
                    acc.LastDeathState = ds;
                }
                acc.IsDead = ds == "DEAD" || ds == "RELEASE" || (ds != null && ds.StartsWith("OUT"));
                bool deadConfirmed = IsDeadConfirmed(acc.IsDead, DateTime.Now, ref acc.DeadSince, 3.0);
                CheckDeathAlarm(acc, cfg);
                if (deadConfirmed && cfg.QBang) StopQBang(acc, "QB_DUNG_CHET");
                if (UpdateSeqDeathPauseState(cfg.SeqOn, deadConfirmed, acc.IsDead, ref acc.SeqDeathPaused))
                    PauseAccountForSeqDeath(acc);
            }
            if (acc.IsDead) { ResetIdleTrack(acc); ResetIdleLogTrack(acc); acc.FightWasOn = false; acc.VeThanhStatus = string.Empty; return; }

            // 0b. 46o: Kinh Mạch Nghịch Hành (Tinh Túc, ưu tiên trước tự ăn bình khí)
            if (_mKMNH.Checked && (_tickCount % 3 == 0))
            {
                if (!acc.LuaBootstrapped) EnsureAutoLuaLoaded(acc);
                string kmnhRes = acc.Mem.QueryLua(string.Format(
                    "if KL3DUI and KL3DUI.KMNHStep then KL3DUI.KMNHStep({0}, {1}, {2}) end",
                    KMNH_KHI, KMNH_MAU, now));
                if (!string.IsNullOrEmpty(kmnhRes) && kmnhRes != "KMNH_CHUA_TINH_TUC")
                {
                    string kmnhMsg;
                    if (kmnhRes.StartsWith("KMNH_DUNG"))
                    {
                        string mpPart = "";
                        int eq = kmnhRes.IndexOf('=');
                        if (eq >= 0 && eq + 1 < kmnhRes.Length)
                            mpPart = kmnhRes.Substring(eq + 1);
                        kmnhMsg = string.IsNullOrEmpty(mpPart)
                            ? "dùng Kinh Mạch Nghịch Hành"
                            : ("dùng Kinh Mạch Nghịch Hành (khí " + mpPart + ")");
                    }
                    else if (kmnhRes == "KMNH_KHI_KHONG_TANG")
                        kmnhMsg = "khí không tăng, có thể chưa ở Thủy Độn / thiếu kỹ năng, nghỉ 30 s";
                    else if (kmnhRes == "KMNH_THIEU_447")
                        kmnhMsg = "nhân vật chưa học kỹ năng 447";
                    else
                        kmnhMsg = kmnhRes;
                    AppendLog("[KMNH][" + acc.CharName + "] " + kmnhMsg);
                }
            }

            // 1. Tự ăn máu / mana / máu pet
            if ((cfg.HpThresh > 0 || cfg.MpThresh > 0 || cfg.PetHpThresh > 0) && (_tickCount % 3 == 0))
            {
                string used = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoEat then pcall(KL3DUI.AutoEat, {0}, {1}, {2}, {3}) end",
                    cfg.HpThresh, cfg.MpThresh, cfg.PetHpThresh, now));
                if (!string.IsNullOrEmpty(used))
                    AppendLog("[" + acc.CharName + "] Tự hồi phục: " + used);
            }

            // 2. Tự xuất / thu Pet (kèm tự thu Pet khi đạt cấp >= PetMaxLv)
            if (_tickCount % 10 == 0)
            {
                if (cfg.XuatPet >= 0 || cfg.PetMaxLv > 0)
                {
                    bool chiKhiTrong = (_mAutoSwitchPet != null && _mAutoSwitchPet.Checked);
                    acc.Mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.EnsurePet then pcall(KL3DUI.EnsurePet, {0}, {1}, {2}) end", cfg.XuatPet, cfg.PetMaxLv, B(chiKhiTrong)));
                    if (cfg.XuatPet >= 0) acc.PetWasOut = true;
                }
                else if (acc.PetWasOut)
                {
                    acc.Mem.ExecuteLua("if KL3DUI and KL3DUI.RecallPet then pcall(KL3DUI.RecallPet) end");
                    acc.PetWasOut = false;
                }
            }

            // 3. Chăm sóc Pet
            bool runAoe = cfg.TuAOE && acc.AutoTrainOn;
            if ((cfg.CongSinh || cfg.HuyetTe || runAoe) && (_tickCount % 5 == 0))
            {
                acc.Mem.ExecuteLua(string.Format(
                    "if KL3DUI and KL3DUI.RunPetCare then pcall(KL3DUI.RunPetCare, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}) end",
                    B(cfg.CongSinh), cfg.PetCS, B(cfg.HuyetTe), cfg.PetHT, B(runAoe), cfg.XuatPet, cfg.HpThresh, cfg.MpThresh, now));
            }

            // 4. Buff Nga My (kèm Tự hồi sinh đồng đội & Ưu tiên acc cùng máy)
            if (cfg.NMBuff && (_tickCount % 4 == 0))
            {
                bool customOn = cfg.NMCustomList;
                string customCsv = customOn ? cfg.NMCustomBuffList : "";
                if (cfg.NMCungMay)
                {
                    string samePc = GetSamePcOtherNames(acc);
                    if (!string.IsNullOrEmpty(samePc))
                    {
                        customOn = true;
                        customCsv = string.IsNullOrEmpty(customCsv) ? samePc : (customCsv + "," + samePc);
                    }
                }
                acc.Mem.ExecuteLua(string.Format(
                    "if KL3DUI and KL3DUI.RunNgaMyBuff then pcall(KL3DUI.RunNgaMyBuff, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}, {10}, {11}, {12}, {13}, {14}, {15}, {16}, {17}) end",
                    B(cfg.NMChonMucTieu), cfg.NMPhamVi, B(cfg.NMBanThan), cfg.NMBanThanPct, cfg.NMPartyPct,
                    B(cfg.NMPet), cfg.NMPetPct, B(cfg.NMPQuang), cfg.NMPQuangSec, now,
                    B(cfg.NMDanhSach), LuaStr(cfg.NMBuffList), B(customOn), LuaStr(customCsv), B(cfg.NMUuTienBoc), B(cfg.NMRevive), cfg.NMSkillId, B(cfg.NMXuongNgua)));
            }

            // 4b. Hỗ trợ tổ đội (Tự đồng ý lời mời, tự duyệt xin vào PT, tự lập đội & mời acc cùng máy)
            if ((cfg.PTTuVao || cfg.PTChoVao || cfg.PTMoiCungMay) && (_tickCount % 12 == 5))
            {
                string samePc = cfg.PTMoiCungMay ? GetSamePcOtherNames(acc) : "";
                acc.Mem.ExecuteLua(string.Format(
                    "if KL3DUI and KL3DUI.RunTeamHelper then pcall(KL3DUI.RunTeamHelper, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}) end",
                    B(cfg.PTLvOn), cfg.PTLvMin, B(cfg.PTTuVao), LuaStr(cfg.PTAcceptList),
                    B(cfg.PTChoVao), LuaStr(cfg.PTAllowList), LuaStr(cfg.PTBanList),
                    B(cfg.PTMoiCungMay), LuaStr(samePc), now));
            }

            // 4c. Dùng vật phẩm theo thời gian (tab Vật phẩm)
            if (cfg.DungItem && !acc.IsDead && !cfg.TNFullAuto && (_tickCount % 15 == 9))
                RunTimedItems(acc, cfg, now);

            // 4d. Tự sửa trang bị khi mở shop NPC & Tự cộng điểm tiềm năng
            if (cfg.TuSuaDo && !acc.IsDead && (_tickCount % 12 == 7))
                acc.Mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.AutoRepairAll then pcall(KL3DUI.AutoRepairAll, {0}) end", now));
            if (cfg.AutoStat && !acc.IsDead && (_tickCount % 30 == 11))
                acc.Mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.AutoAddStats then pcall(KL3DUI.AutoAddStats, {0}, {1}) end", cfg.AutoStatIdx, now));

            string protCsv = ProtectCsv(cfg);
            bool veThanhActive = !string.IsNullOrEmpty(acc.VeThanhStatus);

            // 5. Nhặt bọc + lọc
            if (acc.LootFilterPending && (_tickCount % 6 == 3))
            {
                string removed = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.ApplyLootFilter then pcall(KL3DUI.ApplyLootFilter, {0}) end", now));
                if (!string.IsNullOrEmpty(removed)) AppendLog("[" + acc.CharName + "] Bỏ vật phẩm: " + removed);
                acc.LootFilterPending = false;
            }
            if (!veThanhActive && cfg.TuNhat && (_tickCount % 6 == 0))
            {
                int lootMode = cfg.NhatTheoDS ? 1 : (cfg.NhatHetTru ? 2 : 0);
                string ls = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoLoot then pcall(KL3DUI.AutoLoot, {0}, {1}, {2}, {3}, {4}, {5}, {6}) end",
                    lootMode, LuaStr(cfg.LootInclude), LuaStr(cfg.LootExclude), cfg.NhatRange, now, LuaStr(protCsv), B(cfg.KhongNhatPB)));
                if (ls != null && ls.StartsWith("NHAT_MO_") && ls != acc.LastLootState)
                    AppendLog("[" + acc.CharName + "] Tự nhặt: mở bọc => " + ls.Substring(8));
                acc.LastLootState = ls;
                acc.LootFilterPending = lootMode != 0;
            }

            // 6. Hủy vật phẩm / đồ dỏm
            if ((cfg.HuyVatPham || cfg.HuyDoDom) && (_tickCount % 25 == 0))
            {
                string listCsv = cfg.HuyVatPham ? cfg.DiscardList : "";
                string dr = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.DiscardItems then pcall(KL3DUI.DiscardItems, {0}, {1}, {2}, {3}) end",
                    LuaStr(listCsv), B(cfg.HuyDoDom), B(cfg.GiuVK), LuaStr(protCsv)));
                int dCnt;
                string dNames;
                if (ParseItemCountResult(dr, out dCnt, out dNames) && dCnt > 0)
                    AppendLog(string.Format("[{0}] Tự hủy {1} món{2}.", acc.CharName, dCnt, string.IsNullOrEmpty(dNames) ? "" : (": " + dNames)));
            }

            // 7. Tự bán
            if (!veThanhActive && cfg.DanhSachBan && (_tickCount % 17 == 0))
            {
                string sr = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.SellItems then pcall(KL3DUI.SellItems, {0}, {1}) end",
                    LuaStr(cfg.SellList), LuaStr(protCsv)));
                int sCnt;
                string sNames;
                if (sr != "NOSHOP" && ParseItemCountResult(sr, out sCnt, out sNames) && sCnt > 0)
                    AppendLog(string.Format("[{0}] Tự bán {1} món{2}.", acc.CharName, sCnt, string.IsNullOrEmpty(sNames) ? "" : (": " + sNames)));
            }

            // 7b. Tự mua HP / MP / Thức ăn pet từ Shop Điểm Tặng -> Tiệm Tạp Hóa khi thiếu
            if (!veThanhActive && (cfg.BuyHpMp || cfg.BuyPetFood) && !acc.IsDead && !(acc.BagMax > 0 && acc.BagUsed >= acc.BagMax) && (_tickCount % 35 == 7))
            {
                int hpMin = cfg.BuyHpMp ? cfg.BuyHpMin : 0;
                int mpMin = cfg.BuyHpMp ? cfg.BuyMpMin : 0;
                if (hpMin > 0 || mpMin > 0 || cfg.BuyPetFood)
                {
                    string br = acc.Mem.QueryLua(string.Format(
                        "if KL3DUI and KL3DUI.AutoBuyZengDian then pcall(KL3DUI.AutoBuyZengDian, {0}, {1}, {2}, {3}) end",
                        hpMin, mpMin, B(cfg.BuyPetFood), now));
                    if (!string.IsNullOrEmpty(br) && br != "ENOUGH" && br != "WAIT" && br != "BUSY")
                        AppendLog("[" + acc.CharName + "] Shop Điểm Tặng: " + br);
                }
            }

            // FIX-21c (A4) / KEEP-01 mục 12: Kiểm tra thoát mềm sau 10 s (CloseMainWindow -> Kill nếu chưa thoát, không chặn UI)
            if (acc.SoftExitRequestedAt != DateTime.MinValue)
            {
                DateTime nowExit = DateTime.Now;
                if (nowExit < acc.SoftExitRequestedAt)
                    acc.SoftExitRequestedAt = nowExit;
                var exitCheckCfg = ReadConfigForAccount(acc);
                if (ShouldCancelSoftExit(acc.SoftExitReason, exitCheckCfg.AnyModuleOn))
                {
                    acc.SoftExitRequestedAt = DateTime.MinValue;
                    acc.SoftExitReason = string.Empty;
                    acc.DisconnectAlarmed = acc.SoftExitPrevDisconnectAlarmed;
                    acc.AutoClosedAt = acc.SoftExitPrevAutoClosedAt;
                    if (_glogin != null) _glogin.UnmarkClosedOnPurpose(acc.Pid);
                    AppendLog("[" + acc.CharName + "] Huỷ hẹn tự thoát game (xong ngày): có module đang bật (" + ActiveModules(exitCheckCfg) + ").");
                }
                else if ((nowExit - acc.SoftExitRequestedAt).TotalSeconds >= 10.0)
                {
                    bool isDoneDayExit = string.Equals(acc.SoftExitReason, "XONG_NGAY", StringComparison.Ordinal);
                    acc.SoftExitRequestedAt = DateTime.MinValue;
                    acc.SoftExitReason = string.Empty;
                    try
                    {
                        using (var proc = Process.GetProcessById(acc.Pid))
                        {
                            if (!proc.HasExited)
                            {
                                MarkAutoClosed(acc);
                                if (isDoneDayExit && _glogin != null) _glogin.MarkClosedOnPurpose(acc.Pid);
                                proc.Kill();
                                AppendLog("[" + acc.CharName + "] Tự thoát game: sau 10 s tiến trình chưa thoát -> đã Kill (PID=" + acc.Pid + ").");
                            }
                        }
                    }
                    catch (Exception ex)
                    {
                        if (isDoneDayExit && _glogin != null)
                        {
                            bool stillAlive = false;
                            try
                            {
                                using (var pCheck = Process.GetProcessById(acc.Pid))
                                    stillAlive = !pCheck.HasExited;
                            }
                            catch (ArgumentException)
                            {
                                stillAlive = false;
                            }
                            catch
                            {
                                stillAlive = true;
                            }
                            if (stillAlive) _glogin.UnmarkClosedOnPurpose(acc.Pid);
                        }
                        AppendLog("[" + acc.CharName + "] Tự thoát game: lỗi Kill tiến trình (" + ex.Message + ").");
                    }
                    return;
                }
            }

            // 8. Túi đầy
            bool bagFull = acc.BagMax > 0 && acc.BagUsed >= acc.BagMax;
            if (bagFull && !acc.BagFullLogged)
            {
                acc.BagFullLogged = true;
                if (cfg.DayNgung)
                {
                    acc.PauseFightUntil = now + cfg.DayNgungPhut * 60000;
                    AppendLog(string.Format("[{0}] Túi đầy => ngưng đánh {1} phút.", acc.CharName, cfg.DayNgungPhut));
                }
                if (cfg.DayThungVeThanh)
                    AppendLog("[" + acc.CharName + "] Túi đầy => về thành.");
            }
            if (!bagFull) acc.BagFullLogged = false;
            bool fightPaused = acc.PauseFightUntil != 0 && now < acc.PauseFightUntil;
            if (acc.PauseFightUntil != 0 && !fightPaused) acc.PauseFightUntil = 0;

            // FIX-21c (B2): Triệu tập theo nhóm (còn hạn thì gọi MoveTo mỗi 3 nhịp, tạm không chạy FightStep)
            bool summoning = false;
            if (acc.SummonMap >= 0)
            {
                if (DateTime.Now >= acc.SummonUntil)
                {
                    AppendLog(string.Format("[{0}] Triệu tập: hết hạn 3 phút chưa tới ({1} {2},{3}), hủy đích.", acc.CharName, acc.SummonMap, acc.SummonX, acc.SummonY));
                    acc.SummonMap = -1;
                    acc.SummonX = 0;
                    acc.SummonY = 0;
                    acc.SummonUntil = DateTime.MinValue;
                }
                else
                {
                    summoning = true;
                    EnsureAutoLuaLoaded(acc);
                    StopFightIfNeeded(acc);
                    if (acc.LuaBootstrapped && (_tickCount % 3 == 0))
                    {
                        string sr = acc.Mem.QueryLua(string.Format(
                            "if GAutoAdapter and GAutoAdapter.MoveTo then local ok, a, b = pcall(GAutoAdapter.MoveTo, {0}, {1}, {2}, {3}, 3) __KL3D_OUT = tostring(b or '') else __KL3D_OUT = 'NOADAPTER' end",
                            acc.SummonX, acc.SummonY, acc.SummonMap, now));
                        if (sr == "ARRIVED")
                        {
                            AppendLog(string.Format("[{0}] Triệu tập: đã tới đích ({1} {2},{3}).", acc.CharName, acc.SummonMap, acc.SummonX, acc.SummonY));
                            acc.SummonMap = -1;
                            acc.SummonX = 0;
                            acc.SummonY = 0;
                            acc.SummonUntil = DateTime.MinValue;
                            summoning = false;
                        }
                    }
                }
            }

            // 9. AutoLua modules
            bool btdSorting = _btdSortPids.Contains(acc.Pid);
            bool vtOn = (cfg.DayThungVeThanh || cfg.VeThieuDo || cfg.VeSuaDo || cfg.VeTriLieu)
                && acc.GhostSince == DateTime.MinValue && !summoning;
            bool needAutoLua = cfg.AnyModuleOn || btdSorting || vtOn || (cfg.DanhQuai && cfg.BanKinh) || acc.GhostSince != DateTime.MinValue || summoning;
            if (needAutoLua) EnsureAutoLuaLoaded(acc);
            if (acc.LuaBootstrapped) PushModuleConfig(acc, cfg, false);

            if (btdSorting && acc.LuaBootstrapped && (_tickCount % 2 == 0))
            {
                string sr = acc.Mem.QueryLua(string.Format("if ModTangBaoDo and ModTangBaoDo.StepSort then __KL3D_OUT = ModTangBaoDo.StepSort({0}) end", now));
                string glSort = acc.Mem.QueryLua("if GAutoAdapter and GAutoAdapter.PopLog then GAutoAdapter.PopLog() end");
                if (!string.IsNullOrEmpty(glSort))
                    foreach (string line in glSort.Split('\n'))
                        if (!string.IsNullOrWhiteSpace(line)) NhanLogLua(acc, cfg, line.Trim());
                if (sr == "SORT_XONG" || sr == "SORT_LOI" || sr == "SORT_IDLE")
                    _btdSortPids.Remove(acc.Pid);
            }

            if (vtOn)
            {
                if (acc.LuaBootstrapped && (_tickCount % 3 == 0))
                {
                    string vtRes = acc.Mem.QueryLua(string.Format(
                        "if ModVeThanh and ModVeThanh.Step then local ok, r = pcall(ModVeThanh.Step, {0}, {1}, {2}, {3}); if not ok then __KL3D_OUT = 'LUA_ERR:' .. tostring(r) else __KL3D_OUT = tostring(r or '') end else __KL3D_OUT = '' end",
                        now, B(cfg.DanhQuai), B(cfg.AnyModuleOn), B(cfg.BanKinh)));
                    if (!string.IsNullOrEmpty(vtRes) && vtRes.StartsWith("LUA_ERR:"))
                    {
                        AppendLog("[" + acc.CharName + "] Lỗi Lua ModVeThanh: " + vtRes.Substring(8));
                        acc.VeThanhStatus = string.Empty;
                    }
                    else if (!string.IsNullOrEmpty(vtRes) && vtRes.StartsWith("VT_"))
                    {
                        acc.VeThanhStatus = vtRes;
                    }
                    else
                    {
                        acc.VeThanhStatus = string.Empty;
                    }
                    string glVt = acc.Mem.QueryLua("if GAutoAdapter and GAutoAdapter.PopLog then GAutoAdapter.PopLog() end");
                    if (!string.IsNullOrEmpty(glVt))
                        foreach (string line in glVt.Split('\n'))
                            if (line.Length > 0) NhanLogLua(acc, cfg, line);
                }
            }
            else if (!string.IsNullOrEmpty(acc.VeThanhStatus))
            {
                if (acc.LuaBootstrapped)
                    acc.Mem.ExecuteLua("if ModVeThanh and ModVeThanh.Reset then pcall(ModVeThanh.Reset) end");
                acc.VeThanhStatus = string.Empty;
            }
            veThanhActive = !string.IsNullOrEmpty(acc.VeThanhStatus);

            if (!cfg.QBang) { acc.RetryWaitLastQB = 0; acc.RetryWaitAlarmedQB = false; }
            if (!cfg.QSM) { acc.RetryWaitLastSM = 0; acc.RetryWaitAlarmedSM = false; }
            if (!cfg.SeqOn || !cfg.TNFullAuto) acc.SeqTnThieuIdSince = DateTime.MinValue;
            if (!cfg.SeqOn || !cfg.AnyModuleOn)
            {
                acc.SeqWaitSince = DateTime.MinValue;
                acc.SeqWaitStatus = string.Empty;
                acc.SeqWaitAlarmed = false;
            }
            if (UpdateSeqHetViecTrigger(cfg.SeqOn, cfg.AnyModuleOn, ref acc.SeqHadAnyModule))
            {
                if (acc.LuaBootstrapped)
                    acc.Mem.ExecuteLua("if KL3DAuto and KL3DAuto.SeqHetViec then pcall(KL3DAuto.SeqHetViec) end");
            }

            if (veThanhActive)
            {
                StopFightIfNeeded(acc);
            }
            else if (cfg.AnyModuleOn || acc.GhostSince != DateTime.MinValue)
            {
                // 04/12: mỗi 3 nhịp (~0,5 s) thay vì 5 (~0,9 s) để module phản ứng nhanh khi tới điểm / thu xong bọc.
                // QB-12 (3.3): khi đang đánh quái trong phó bản Q bang (QB_..._PB_DANH), gọi mỗi nhịp (~180 ms) để đổi mục tiêu nhanh.
                bool qbPbFast = !string.IsNullOrEmpty(acc.ModuleStatus)
                    && acc.ModuleStatus.StartsWith("QB_")
                    && acc.ModuleStatus.Contains("_PB_DANH");
                if (acc.LuaBootstrapped && (_tickCount % 3 == 0 || qbPbFast))
                {
                    string st = acc.Mem.QueryLua(string.Format("if KL3DAuto and KL3DAuto.Step then local ok, err = pcall(KL3DAuto.Step, {0}); if not ok then __KL3D_OUT = 'LUA_ERR:' .. tostring(err) end end", now));
                    string stepLuaErr = acc.Mem.LastLuaError;
                    if (!string.IsNullOrEmpty(stepLuaErr))
                    {
                        DateTime nowBan = DateTime.Now;
                        if (acc.CoreBanSince == DateTime.MinValue)
                        {
                            acc.CoreBanSince = nowBan;
                            acc.CoreBanLogged = false;
                        }
                        else if (!acc.CoreBanLogged && (nowBan - acc.CoreBanSince).TotalSeconds >= 10.0)
                        {
                            acc.CoreBanLogged = true;
                            ReportError("CORE_BAN", acc, cfg, stepLuaErr);
                        }
                    }
                    else
                    {
                        acc.CoreBanSince = DateTime.MinValue;
                        acc.CoreBanLogged = false;
                    }
                    if (st != null && st.StartsWith("LUA_ERR:"))
                    {
                        string errBody = st.Substring(8);
                        AppendLog("[" + acc.CharName + "] Lỗi Lua Step: " + errBody);
                        ReportError("LUA_ERR", acc, cfg, errBody);
                    }
                    else if (st != null && st.StartsWith("SEH_ERR:"))
                    {
                        string errBody = st.Substring(8);
                        AppendLog("[" + acc.CharName + "] CANH BAO C++ SEH trong Lua Step: " + errBody);
                        ReportError("SEH_ERR", acc, cfg, errBody);
                    }
                    // GHOST-01 (46w): không ghi đè ModuleStatus khi đang xử lý ghost / đọc lại map
                    if (!string.IsNullOrEmpty(st) && !st.StartsWith("GHOST_"))
                    {
                        if (st.StartsWith("SEH_ERR:"))
                        {
                            int spIdx = st.IndexOf(' ');
                            acc.ModuleStatus = spIdx > 0 ? st.Substring(0, spIdx) : st;
                        }
                        else
                        {
                            acc.ModuleStatus = st;
                            if (st != "DEAD_CHO_XAC_NHAN")
                                CheckRetryWaitAlarm(acc, cfg, st);
                        }
                    }
                    if (cfg.SeqOn)
                    {
                        DateTime nowSeq = DateTime.Now;
                        if (UpdateSeqTnThieuIdState(cfg.SeqOn, cfg.TNFullAuto, st, nowSeq, ref acc.SeqTnThieuIdSince, 30.0))
                        {
                            if (StopQuestBox(acc, _cboxTNFullAuto, "ModThuongNhan", "Thương nhân", "TN_DUNG_THIEU_ID"))
                            {
                                ReportError("MODULE_DUNG", acc, cfg, "Thương nhân: TN_DUNG_THIEU_ID");
                                RaiseAlarm(acc, cfg, "Chạy tuần tự: Thương nhân thiếu ID thành bang 30 giây -> đã bỏ tích để chạy tiếp");
                            }
                        }
                        if (UpdateSeqWaitAlarmState(cfg.SeqOn, st, nowSeq, ref acc.SeqWaitSince, ref acc.SeqWaitStatus, ref acc.SeqWaitAlarmed, 60.0))
                        {
                            string waitMsg = st == "SEQ_CHO_RA_PHO_BAN"
                                ? "Chạy tuần tự: chờ ra khỏi phó bản quá 60 giây"
                                : "Chạy tuần tự: chờ nạp bản đồ quá 60 giây";
                            RaiseAlarm(acc, cfg, waitMsg);
                        }
                    }
                    if (st != null && st.StartsWith("QB_DUNG"))
                    {
                        if (StopQBang(acc, st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Q bang hội: " + st);
                    }
                    if (st != null && (st.StartsWith("TN_XONG") || st.StartsWith("TN_DUNG")))
                    {
                        if (StopQuestBox(acc, _cboxTNFullAuto, "ModThuongNhan", "Thương nhân", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Thương nhân: " + st);
                    }
                    if (_tickCount % 15 == 0 && acc == ActiveAccount) RefreshThuongNhanGuiInfo(acc);
                    if (st != null && st.StartsWith("TA_DUNG"))
                    {
                        if (StopQuestBox(acc, _cboxTrungAc, "ModTrungAc", "Trừng Ác", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Trừng Ác: " + st);
                    }
                    if (st != null && st.StartsWith("SM_DUNG_"))
                    {
                        bool smDoneDay = (st == "SM_DUNG_HET_LUOT_NGAY" || st == "SM_DUNG_DU_VONG");
                        if (StopQuestBox(acc, _cboxQSM, "ModSuMon", "Quest Sư Môn", st, null, smDoneDay) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Quest Sư Môn: " + st);
                    }
                    if (st != null && st.StartsWith("KC_DUNG"))
                    {
                        if (StopQuestBox(acc, _cboxKyCuoc, "ModKyCuoc", "Kỳ Cuộc", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Kỳ Cuộc: " + st);
                    }
                    if (st != null && st.StartsWith("TC_DUNG"))
                    {
                        if (StopQuestBox(acc, _cboxTucCau, "ModTucCau", "Túc Cầu", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Túc Cầu: " + st);
                    }
                    if (st != null && st.StartsWith("ATAB_DUNG_AT"))
                    {
                        if (StopQuestBox(acc, _cboxAcTac, "ModAcTacAcBa", "Ác Tặc", st, "ModAcTacAcBa.Config.EnabledAcTac = false") && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Ác Tặc: " + st);
                    }
                    if (st != null && st.StartsWith("ATAB_DUNG_AB"))
                    {
                        if (StopQuestBox(acc, _cboxAcBa, "ModAcTacAcBa", "Ác Bá", st, "ModAcTacAcBa.Config.EnabledAcBa = false") && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Ác Bá: " + st);
                    }
                    if (st != null && st.StartsWith("LT_DUNG"))
                    {
                        if (StopQuestBox(acc, _cboxLinhThu, "ModLinhThu", "Linh Thú", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Linh Thú: " + st);
                    }
                    if (st != null && st.StartsWith("CP_DUNG"))
                    {
                        if (StopQuestBox(acc, _cboxCauPhuc, "ModCauPhuc", "Cầu Phúc", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Cầu Phúc: " + st);
                    }
                    if (st != null && st.StartsWith("BTD_DUNG"))
                    {
                        if (cfg.BTD && StopQuestBox(acc, _cboxBTD, "ModTangBaoDo", "Tàng Bảo Đồ", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Tàng Bảo Đồ: " + st);
                        if (cfg.MoBTD && StopQuestBox(acc, _cboxMoBTD, "ModTangBaoDo", "Mở Bảo Tàng Đồ", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Mở Bảo Tàng Đồ: " + st);
                    }
                    if (st != null && st.StartsWith("CT_DUNG"))
                    {
                        if (StopQuestBox(acc, _cboxTanThu, "ModChinhTuyen", "Lv28-40", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Lv28-40: " + st);
                    }
                    if (st != null && (st == "CD_XONG" || st.StartsWith("CD_DUNG_")))
                    {
                        if (StopQuestBox(acc, _cboxCheDuoc, "ModCheDuoc", "Chế Dược", st) && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Chế Dược: " + st);
                    }
                    // FIX-22.3: Trồng trọt dừng -> chỉ bỏ tích Trồng trọt, giữ Khai khoáng / Hái dược chạy kèm
                    if (st != null && st.StartsWith("TT_DUNG"))
                    {
                        if (StopQuestBox(acc, _cboxTrongTrot, "ModKyNangSong", "Trồng trọt", st, "ModKyNangSong.Config.TrongTrot = false") && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Trồng trọt: " + st);
                    }
                    if (st == "Q12_Q1_DA_TRA") IncrementQ12Dem(acc, "Q1");
                    else if (st == "Q12_Q2_DA_TRA") IncrementQ12Dem(acc, "Q2");
                    else if (st == "Q12_Q3_DA_TRA") IncrementQ12Dem(acc, "Q3");
                    if (st == "Q12_XONG_Q1") StopQuestBox(acc, _cboxQ1, "ModQ12", "Q1 Tô Châu", "đủ số vòng", "ModQ12.Config.Q1 = false");
                    else if (st == "Q12_XONG_Q2") StopQuestBox(acc, _cboxQ2, "ModQ12", "Q2 Tô Châu", "đủ số vòng", "ModQ12.Config.Q2 = false");
                    else if (st == "Q12_XONG_Q3") StopQuestBox(acc, _cboxQ3, "ModQ12", "Q3 Tô Châu", "đủ số vòng", "ModQ12.Config.Q3 = false");
                    else if (st == "Q12_Q3_KHONG_RA_DUOC")
                    {
                        if (StopQuestBox(acc, _cboxQ3, "ModQ12", "Q3 Tô Châu", st, "ModQ12.Config.Q3 = false") && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Q3 Tô Châu: " + st);
                    }
                    if (st != null && (st.StartsWith("Q12_DUNG") || st.StartsWith("Q12_DU_VONG")))
                    {
                        const string q12Off = "ModQ12.Config.Q1 = false; ModQ12.Config.Q2 = false; ModQ12.Config.Q3 = false";
                        bool q12Stopped = StopQuestBox(acc, _cboxQ1, "ModQ12", "Q1 Tô Châu", st, q12Off);
                        q12Stopped |= StopQuestBox(acc, _cboxQ2, "ModQ12", "Q2 Tô Châu", st, q12Off);
                        q12Stopped |= StopQuestBox(acc, _cboxQ3, "ModQ12", "Q3 Tô Châu", st, q12Off);
                        if (q12Stopped && ShouldReportModuleStop(st))
                            ReportError("MODULE_DUNG", acc, cfg, "Q12 Tô Châu: " + st);
                    }
                    // Q bang đang đánh quái (QB_<chữ>_DANH_TRAIN...): bật xoay kỹ năng F theo cấu hình đánh quái của nhân vật
                    acc.AutoTrainOn = st != null && (st.StartsWith("QB_") || st.StartsWith("TA_") || st.StartsWith("SM_") || st.StartsWith("KC_") || st.StartsWith("TC_") || st.StartsWith("ATAB_") || st.StartsWith("LT_") || st.StartsWith("CT_") || st.StartsWith("Q12_") || st.StartsWith("BTD_")) && st.Contains("_DANH_TRAIN");
                    string ev = acc.Mem.QueryLua("if ModKyNangSong and ModKyNangSong._evLog and ModKyNangSong._evLog ~= '' then __KL3D_OUT = ModKyNangSong._evLog; ModKyNangSong._evLog = nil end");
                    if (!string.IsNullOrEmpty(ev)) AppendLog("[" + acc.CharName + "] NPC Options: " + ev);
                    string gl = acc.Mem.QueryLua("if GAutoAdapter and GAutoAdapter.PopLog then GAutoAdapter.PopLog() end");
                    if (!string.IsNullOrEmpty(gl))
                        foreach (string line in gl.Split('\n'))
                            if (line.Length > 0) NhanLogLua(acc, cfg, line);
                    if (acc.CoreCoLastSeh)
                    {
                        string lastSeh = acc.Mem.QueryLua("if KL3D_LastSeh then __KL3D_OUT = KL3D_LastSeh() end");
                        if (!string.IsNullOrEmpty(lastSeh))
                        {
                            AppendLog("[" + acc.CharName + "] CANH BAO C++ SEH (wParam=0): " + lastSeh);
                            ReportError("SEH_ERR", acc, cfg, lastSeh);
                        }
                    }
                }
                int qbTicksPerCast = Math.Max(1, cfg.SkillDelay / Math.Max(1, _timer.Interval));
                if (cfg.SkillOnOff && acc.AutoTrainOn && (_tickCount % qbTicksPerCast == 0))
                    CastNextAttackSkill(acc, cfg, now);
                acc.FightWasOn = true;
            }
            else if (cfg.DanhQuai && !fightPaused && !summoning)
            {
                bool runFightTick = cfg.DanhTheoKey ? (_tickCount % 2 == 0) : (_tickCount % 5 == 2);
                if (runFightTick)
                {
                    string wantMob = cfg.DanhTheoTen ? cfg.TargetName : "";
                    string prio = GetL(acc.Settings, "list.mobPriority");
                    string ignore = GetL(acc.Settings, "list.mobIgnore");
                    int gomCnt = cfg.DanhGom ? Math.Max(2, cfg.GomCount) : 0;
                    string keyLeader = cfg.DanhTheoKey ? FindGroupLeaderName(acc, cfg.GroupNo) : "";
                    acc.NoGroupKeyLogged = false;
                    bool keySameMachine = false;
                    int keyMap = -1, keyX = 0, keyY = 0;
                    if (cfg.DanhTheoKey)
                    {
                        string lookupName = !string.IsNullOrEmpty(acc.KeyTargetName) ? acc.KeyTargetName : keyLeader;
                        keySameMachine = TryGetSameMachinePos(acc, lookupName, out keyMap, out keyX, out keyY);
                    }
                    string fs;
                    if (cfg.DanhTheoKey)
                    {
                        string rawFs = acc.Mem.QueryLua(string.Format(
                            "if KL3DUI and KL3DUI.FightStep then pcall(KL3DUI.FightStep, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}, {10}, {11}, {12}, {13}, {14}, {15}, {16}, {17}); __KL3D_OUT = tostring(__KL3D_OUT or '') .. '|' .. tostring(KL3DUI._keyName or '') end",
                            B(cfg.BanKinh), cfg.BanKinhVal, cfg.TrainMap, cfg.TrainX, cfg.TrainY, now,
                            LuaStr(wantMob), cfg.TamDanhVal, B(cfg.OnlyPet), LuaStr(prio), LuaStr(ignore), gomCnt, LuaStr(keyLeader),
                            B(true), B(keySameMachine), keyMap, keyX, keyY));
                        string kn = string.Empty;
                        if (!string.IsNullOrEmpty(rawFs))
                        {
                            int sep = rawFs.IndexOf('|');
                            if (sep >= 0)
                            {
                                fs = rawFs.Substring(0, sep);
                                kn = rawFs.Substring(sep + 1);
                            }
                            else fs = rawFs;
                        }
                        else fs = string.Empty;
                        acc.KeyTargetName = kn;
                        if (fs == "KEY_CHO" || fs == "THEO_KEY" || fs == "KEY_DI_TOI" || fs == "KEY_XA" || (fs == "TRAIN" && !string.IsNullOrEmpty(kn)))
                            acc.KeyStatus = fs;
                        else
                            acc.KeyStatus = string.Empty;
                    }
                    else
                    {
                        acc.KeyStatus = string.Empty;
                        acc.KeyTargetName = string.Empty;
                        fs = acc.Mem.QueryLua(string.Format(
                            "if KL3DUI and KL3DUI.FightStep then pcall(KL3DUI.FightStep, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}, {10}, {11}, {12}, {13}, {14}, {15}, {16}, {17}) end",
                            B(cfg.BanKinh), cfg.BanKinhVal, cfg.TrainMap, cfg.TrainX, cfg.TrainY, now,
                            LuaStr(wantMob), cfg.TamDanhVal, B(cfg.OnlyPet), LuaStr(prio), LuaStr(ignore), gomCnt, LuaStr(keyLeader),
                            B(false), B(false), -1, 0, 0));
                    }
                    acc.AutoTrainOn = fs == "TRAIN";
                    acc.FightWasOn = true;
                    if (!string.IsNullOrEmpty(prio) || !string.IsNullOrEmpty(ignore) || !string.IsNullOrEmpty(keyLeader) || cfg.DanhTheoKey)
                    {
                        string fl = acc.Mem.QueryLua("if KL3DUI and KL3DUI._fightLog and KL3DUI._fightLog ~= '' then __KL3D_OUT = KL3DUI._fightLog; KL3DUI._fightLog = '' end");
                        if (!string.IsNullOrEmpty(fl))
                        {
                            foreach (string line in fl.Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries))
                            {
                                string trimmed = line.Trim('\r');
                                if (!string.IsNullOrEmpty(trimmed))
                                    AppendLog("[" + acc.CharName + "] " + trimmed);
                            }
                        }
                    }
                }
                int ticksPerCast = Math.Max(1, cfg.SkillDelay / Math.Max(1, _timer.Interval));
                if (!cfg.OnlyPet && cfg.SkillOnOff && acc.AutoTrainOn && (_tickCount % ticksPerCast == 0))
                    CastNextAttackSkill(acc, cfg, now);
            }
            else
            {
                StopFightIfNeeded(acc);
            }

            // 10b. Tự động nạp lại danh sách kỹ năng 1 lần mỗi phiên khi vào game, và nạp lại mỗi 60 s nếu số chiêu đổi
            if (acc.UiHelperBootstrapped && !string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("("))
            {
                if (!acc.SkillsAutoLoaded)
                {
                    acc.SkillsAutoLoaded = true;
                    acc.LastSkillCountCheckTick = now;
                    LoadSkillsFromGame(acc, false);
                }
                else if (acc.LastSkillCountCheckTick == 0 || unchecked(now - acc.LastSkillCountCheckTick) >= 60000)
                {
                    acc.LastSkillCountCheckTick = now;
                    string cntRaw = acc.Mem.QueryLua("if type(GetActionNum) == \"function\" then __KL3D_OUT = tostring(GetActionNum(\"skill\") or 0) end");
                    int cnt;
                    if (!string.IsNullOrEmpty(cntRaw) && int.TryParse(cntRaw.Trim(), out cnt) && cnt > 0)
                    {
                        // Lần kiểm đầu (-1) cũng nạp lại: lần nạp đầu phiên có thể rơi vào lúc game còn tải
                        if (cnt != acc.LastSkillCount)
                            LoadSkillsFromGame(acc, false);
                        acc.LastSkillCount = cnt;
                    }
                }
            }

            // 10c. Buff hỗ trợ định kỳ (kiểu GAuto: tách riêng khỏi vòng đánh quái, dùng chu kỳ giây thật)
            if (cfg.BuffHoTro && !acc.IsDead && !cfg.TNFullAuto && acc.UiHelperBootstrapped && (_tickCount % 6 == 3))
                RunPeriodicBuffs(acc, cfg, now);

            // 11. Theo sau
            if (cfg.TheoSau && !veThanhActive && !cfg.AnyModuleOn && !acc.IsDead && !(cfg.DanhQuai && cfg.DanhTheoKey) && (_tickCount % 5 == 0))
            {
                string followMode = cfg.TheoTen ? "TEN" : (cfg.TheoDoiTruong ? "DOI" : "");
                if (!string.IsNullOrEmpty(followMode))
                {
                    string leaderLookup = "";
                    if (followMode == "TEN")
                    {
                        leaderLookup = cfg.FollowName ?? "";
                    }
                    else
                    {
                        string prevLeader;
                        if (_followLeaders.TryGetValue(acc.Pid, out prevLeader))
                            leaderLookup = prevLeader ?? "";
                    }
                    int fMap, fX, fY;
                    bool fSameMachine = TryGetSameMachinePos(acc, leaderLookup, out fMap, out fX, out fY);
                    if (fSameMachine && !acc.LuaBootstrapped) EnsureAutoLuaLoaded(acc);
                    string fRes = acc.Mem.QueryLua(string.Format(
                        "if KL3DUI and KL3DUI.FollowStep then KL3DUI.FollowStep({0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}) end",
                        LuaStr(followMode), LuaStr(followMode == "TEN" ? (cfg.FollowName ?? "") : ""),
                        B(cfg.DanhQuai && acc.AutoTrainOn), B(fSameMachine), fMap, fX, fY, now));
                    if (followMode == "DOI" && !string.IsNullOrEmpty(fRes))
                    {
                        int sep = fRes.IndexOf('|');
                        if (sep >= 0)
                        {
                            string ln = fRes.Substring(sep + 1).Trim();
                            if (!string.IsNullOrEmpty(ln)) _followLeaders[acc.Pid] = ln;
                        }
                    }
                }
            }

            // 11b. Q3-01 (R4): xử lý bảng xác nhận rời phụ bản độc lập với Step và không phụ thuộc ô Tự bấm đồng ý chuyển cảnh
            if (cfg.Q3 && acc.LuaBootstrapped && (_tickCount % 4 == 1))
                acc.Mem.ExecuteLua("if ModQ12 and type(ModQ12.ExitConfirmGate)=='function' then pcall(ModQ12.ExitConfirmGate) end");

            // 12. Tự đồng ý chuyển cảnh
            if (_mAutoConfirmScene.Checked && (_tickCount % 12 == 0))
            {
                if (!acc.LuaBootstrapped) EnsureAutoLuaLoaded(acc);
                if (acc.LuaBootstrapped)
                    acc.Mem.ExecuteLua("if ModQ12 and type(ModQ12.AutoConfirmScene)=='function' then pcall(ModQ12.AutoConfirmScene) end");
            }

            // 12b. GĐ 1 / FIX-21c (B6): Tự sắp xếp tay nải định kỳ (5 phút/lần)
            if (_mAutoPackUpBag != null && _mAutoPackUpBag.Checked && acc.UiHelperBootstrapped)
            {
                if (acc.LastPackUpTick == 0 || unchecked(now - acc.LastPackUpTick) >= 300000 || now < acc.LastPackUpTick)
                {
                    acc.LastPackUpTick = now;
                    acc.Mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.PackUpBag then pcall(KL3DUI.PackUpBag, false, {0}) end", now));
                }
            }

            // 12d. GĐ 2 / FIX-21c (B1): Tự trị liệu & sửa đồ khi rảnh ở 3 thành chính
            if (_mAutoHealRepair != null && _mAutoHealRepair.Checked && acc.UiHelperBootstrapped && !cfg.DanhQuai && !cfg.AnyModuleOn && (_tickCount % 15 == 0))
            {
                if (acc.HpPct < 65f || acc.MpPct < 65)
                {
                    if (!acc.LuaBootstrapped) EnsureAutoLuaLoaded(acc);
                    acc.Mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.HealAndRepairAtCity then pcall(KL3DUI.HealAndRepairAtCity, {0}, {1}, {2}) end",
                        (int)acc.HpPct, acc.MpPct, now));
                }
            }

            // 12e. GĐ 3: Tự đổi Pet luyện cấp khi đạt mốc Lv 30
            if (_mAutoSwitchPet != null && _mAutoSwitchPet.Checked && acc.UiHelperBootstrapped && (_tickCount % 20 == 0))
            {
                string sw = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoSwitchPet then pcall(KL3DUI.AutoSwitchPet, 30, {0}) end", now));
                if (!string.IsNullOrEmpty(sw) && sw.StartsWith("SWITCHED|"))
                    AppendLog("[" + acc.CharName + "] Đã tự đổi Pet luyện cấp: " + sw.Substring(9));
                else if (sw == "SWITCH_FAIL")
                    AppendLog("[" + acc.CharName + "] Tự đổi Pet thất bại sau 3 lần thử, đã xuất lại Pet cũ.");
            }

            // 12c. GĐ 1 / FIX-21c (A4): Tự chạy lại sau 00:05 (Reset ngày, đọc/ghi cờ trong acc.Settings)
            bool resetSm = acc.AutoResetMidnightSM || GetL(acc.Settings, "auto.reset0h.sm") == "1";
            bool resetTn = acc.AutoResetMidnightTN || GetL(acc.Settings, "auto.reset0h.tn") == "1";
            if (_mResetAtMidnight != null && _mResetAtMidnight.Checked && (resetSm || resetTn))
            {
                DateTime dtNow = DateTime.Now;
                string today = dtNow.ToString("yyyy-MM-dd");
                string lastDate = !string.IsNullOrEmpty(acc.LastMidnightResetDate) ? acc.LastMidnightResetDate : GetL(acc.Settings, "auto.reset0h.date");
                if ((dtNow.Hour > 0 || dtNow.Minute >= 5) && lastDate != today)
                {
                    acc.LastMidnightResetDate = today;
                    acc.Settings["auto.reset0h.date"] = today;
                    _settingsDirty = true;
                    if (resetSm)
                    {
                        acc.AutoResetMidnightSM = false;
                        acc.Settings["auto.reset0h.sm"] = "0";
                        string kSm;
                        if (_controlKeys.TryGetValue(_cboxQSM, out kSm))
                        {
                            string prevSm;
                            bool wasSmOn = acc.Settings.TryGetValue(kSm, out prevSm) && prevSm == "1";
                            acc.Settings[kSm] = "1";
                            _settingsDirty = true;
                            acc.LastModuleCfg = string.Empty;
                            if (acc == ActiveAccount)
                            {
                                bool old = _suppressUiSync;
                                _suppressUiSync = true;
                                try { _cboxQSM.Checked = true; } finally { _suppressUiSync = old; }
                            }
                            if (!wasSmOn)
                                AppendLog(FormatModuleToggleLog(acc.CharName, "Quest Sư Môn", true, "Auto", "reset 00:05 ngày mới " + today));
                        }
                    }
                    if (resetTn)
                    {
                        acc.AutoResetMidnightTN = false;
                        acc.Settings["auto.reset0h.tn"] = "0";
                        string kTn;
                        if (_controlKeys.TryGetValue(_cboxTNFullAuto, out kTn))
                        {
                            string prevTn;
                            bool wasTnOn = acc.Settings.TryGetValue(kTn, out prevTn) && prevTn == "1";
                            acc.Settings[kTn] = "1";
                            _settingsDirty = true;
                            acc.LastModuleCfg = string.Empty;
                            if (acc == ActiveAccount)
                            {
                                bool old = _suppressUiSync;
                                _suppressUiSync = true;
                                try { _cboxTNFullAuto.Checked = true; } finally { _suppressUiSync = old; }
                            }
                            if (!wasTnOn)
                                AppendLog(FormatModuleToggleLog(acc.CharName, "Thương nhân", true, "Auto", "reset 00:05 ngày mới " + today));
                        }
                    }
                }
            }

            // 13. Tự rao chat
            if (cfg.AutoChat && !string.IsNullOrEmpty(cfg.ChatMsg))
            {
                if (acc.LastChatTick == 0 || unchecked(now - acc.LastChatTick) >= cfg.ChatSec * 1000 || now < acc.LastChatTick)
                {
                    acc.LastChatTick = now;
                    string msg = cfg.ChatMsg.Replace("\r", " ").Replace("\n", " ").Trim();
                    string r = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.SendChat then pcall(KL3DUI.SendChat, {0}, {1}) end", LuaStr(msg), LuaStr(ChatChannel(cfg.ChatChannel))));
                    if (r == "OK") acc.ChatCount++;
                    if (r == "NOAPI") AppendLog("[" + acc.CharName + "] Tự rao chat: game không có hàm gửi chat phù hợp.");
                }
            }

            // 13b. SAFE-01 (46f): Kiểm tra thoát thật sau khi ExitToServer báo OK
            if (acc.IdleExitRequestedAt != DateTime.MinValue && (DateTime.Now - acc.IdleExitRequestedAt).TotalSeconds >= 30.0)
            {
                acc.IdleExitRequestedAt = DateTime.MinValue;
                try
                {
                    using (var p = Process.GetProcessById(acc.Pid))
                    {
                        MarkAutoClosed(acc);
                        p.Kill();
                    }
                    AppendLog(string.Format("[BÁO ĐỘNG][{0}] ExitToServer báo OK nhưng sau 30 s vẫn trong game -> Process.Kill (PID={1}).", AlarmCharName(acc), acc.Pid));
                }
                catch (Exception ex)
                {
                    acc.DisconnectAlarmed = false;
                    AppendLog(string.Format("[BÁO ĐỘNG][{0}] ExitToServer báo OK nhưng sau 30 s vẫn trong game, Process.Kill thất bại ({1}) -> chuyển sang Dừng module.", AlarmCharName(acc), ex.Message));
                    StopActiveModulesForIdle(acc, cfg, "SAFE_DUNG_IM");
                }
                return;
            }

            // 14. SAFE-01 (46c): Giám sát đứng im khi đang bật module
            CheckIdleReport(acc, cfg);
            CheckIdleAlarm(acc, cfg);
        }

        private void StopFightIfNeeded(AccountContext acc)
        {
            acc.KeyStatus = string.Empty;
            acc.KeyTargetName = string.Empty;
            if (!acc.FightWasOn) return;
            acc.FightWasOn = false;
            acc.AutoTrainOn = false;
            if (acc.Mem.IsCoreInjected())
                acc.Mem.ExecuteLua("if KL3DUI and KL3DUI.SetAutoTrain then pcall(KL3DUI.SetAutoTrain, false) end");
        }

        private void RunSellItemsNow(bool manual)
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureUiHelpersLoaded(acc)) return;
            var cfg = ReadConfigForAccount(acc);
            string res = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.SellItems then pcall(KL3DUI.SellItems, {0}, {1}) end",
                LuaStr(_sellList), LuaStr(ProtectCsv(cfg))));
            if (res == "NOSHOP") { if (manual) AppendLog("Chưa mở cửa hàng NPC: hãy nói chuyện với NPC bán hàng trước."); }
            else
            {
                int cnt;
                string names;
                if (ParseItemCountResult(res, out cnt, out names) && cnt > 0)
                    AppendLog(string.IsNullOrEmpty(names)
                        ? string.Format("Đã bán {0} món theo danh sách.", cnt)
                        : string.Format("Đã bán {0} món: {1}.", cnt, names));
                else if (manual) AppendLog("Không có món nào trong danh sách bán.");
            }
        }

        private string BuildModuleConfigLua(AccountRuntimeConfig cfg)
        {
            string knsMode = cfg.TrongTrot ? "TRONG_TROT" : "KHAI_KHOANG";
            // c.Enabled = chỉ ô "Khoáng + Dược". Trồng trọt có cờ riêng c.TrongTrot; nếu gộp chung
            // thì lúc chờ cây chín module sẽ tự đi khai khoáng dù người dùng không bật.
            bool knsEnabled = cfg.KhoangDuoc;
            // Q đánh quái (Trừng Ác, Sư Môn, Kỳ Cuộc) dùng bán kính đánh của nhân vật; 0 = mặc định 15 ô
            string bk = (cfg.BanKinhVal > 0 ? cfg.BanKinhVal : 15).ToString(System.Globalization.CultureInfo.InvariantCulture);
            CraftRecipe cdRec = FindCraftRecipe(cfg.CDPrescr);
            bool cdNeedLo = cdRec != null && cdRec.CanLo;
            int cdTimeMs = (cdRec != null && cdRec.TimeMs > 0) ? cdRec.TimeMs : 3000;
            return string.Format(System.Globalization.CultureInfo.InvariantCulture,
                "if ModThuongNhan then local c = ModThuongNhan.Config; c.Enabled = {0}; c.HomeCityMapId = {1}; c.FriendCityMapId = {2}; " +
                "c.Turns = {3}; c.FixKetThanh = {4}; c.TuNhanPhieu = {5}; " +
                "c.RunOnly = {12}; c.BuyMode = {13}; c.HomeItem = {14}; c.FriendItem = {15}; c.HomeMinPrice = {16}; c.FriendMinPrice = {17}; c.NpcX = {18}; c.NpcY = {19}; c.SellPacket = {36} end; " +
                "if ModKyNangSong then local c = ModKyNangSong.Config; c.Enabled = {6}; c.KhaiKhoang = {20}; c.HaiDuoc = {21}; c.TrongTrot = {22}; c.Mode = \"{7}\"; c.MapId = {8}; c.DungIm = {9}; " +
                "c.TTMapId = {23}; c.TTPlantName = {24}; c.TTEarly = {25}; c.TTHarvest = {26}; " +
                "c.TTNpc1Name = {27}; c.TTNpc1X = {28}; c.TTNpc1Y = {29}; c.TTNpc2Name = {30}; c.TTNpc2X = {31}; c.TTNpc2Y = {32}; c.HerbType = {33}; c.UseMount = {34}; c.MountDist = {35} end; " +
                "if ModAcTacAcBa then local c = ModAcTacAcBa.Config; c.EnabledAcTac = {10}; c.EnabledAcBa = {11}; c.AbPhai = {37}; c.AtMap = {38} end",
                B(cfg.TNFullAuto), cfg.HomeCity, cfg.FriendCity,
                cfg.TNLuot, B(cfg.TNFixKetThanh), B(cfg.TNTuNhanPhieu),
                B(knsEnabled), knsMode, cfg.KDMapId, B(cfg.DungIm),
                B(cfg.AcTac), B(cfg.AcBa),
                B(cfg.TNRunOnly), cfg.TNChiDinh ? 1 : 0, cfg.TNMinhItem, cfg.TNFriendItem,
                cfg.TNMinhGiaCao ? cfg.TNMinhGia : 0, cfg.TNFriendGiaCao ? cfg.TNFriendGia : 0,
                cfg.TNNpcX, cfg.TNNpcY,
                B(cfg.KhaiKhoang), B(cfg.HaiDuoc), B(cfg.TrongTrot),
                cfg.TTMapId, LuaStr(cfg.TTPlantName), B(cfg.TTEarly), B(cfg.TTHarvest),
                LuaStr(cfg.TTNpc1Name), cfg.TTNpc1X, cfg.TTNpc1Y,
                LuaStr(cfg.TTNpc2Name), cfg.TTNpc2X, cfg.TTNpc2Y, cfg.KDHerbType,
                B(cfg.KDNgua), cfg.KDNguaDist, B(cfg.TNBanGoiTin), cfg.AcBaPhai, cfg.AcTacMap) + "; " + BuildQBangLua(cfg) +
                "; if ModCheDuoc then local c = ModCheDuoc.Config; c.Enabled = " + B(cfg.CheDuoc) + "; c.PrescrId = " + cfg.CDPrescr + "; c.MaxCount = " + cfg.CDCount + "; c.LoMap = " + cfg.CDLoMap + "; c.LoX = " + cfg.CDLoX + "; c.LoY = " + cfg.CDLoY + "; c.LoSig = " + LuaStr(cfg.CDLoSig) + "; c.NeedLo = " + B(cdNeedLo) + "; c.TimeMs = " + cdTimeMs + " end" +
                "; if ModTrungAc then local c = ModTrungAc.Config; c.Enabled = false; c.BanKinh = " + bk + " end" +
                "; if ModSuMon then local c = ModSuMon.Config; c.Enabled = " + B(cfg.QSM) + "; c.BanKinh = " + bk + "; c.SoVong = " + cfg.QSMSoVong + "; c.TuMua = " + B(cfg.QSMTuMua) + "; c.BatThu = " + B(cfg.QSMBatThu) + "; c.Huy = " + B(cfg.QSMHuy) + " end" +
                "; if ModKyCuoc then local c = ModKyCuoc.Config; c.Enabled = " + B(cfg.KyCuoc) + "; c.BanKinh = " + bk + "; c.Nhanh = " + B(cfg.KCSieuToc) + " end" +
                "; if ModTucCau then local c = ModTucCau.Config; c.Enabled = " + B(cfg.TucCau) + "; c.BanKinh = " + bk + " end" +
                "; if ModLinhThu then local c = ModLinhThu.Config; c.Enabled = " + B(cfg.LinhThu) + "; c.BanKinh = " + bk + " end" +
                "; if ModChinhTuyen then local c = ModChinhTuyen.Config; c.Enabled = false; c.BanKinh = " + bk + " end" +
                "; if ModTangBaoDo then local c = ModTangBaoDo.Config; c.Enabled = " + B(cfg.BTD || cfg.MoBTD) + "; c.CheDo = \"" + ((!cfg.BTD && cfg.MoBTD) ? "MO_BAN_DO" : "Q_NGO_GIOI") + "\"; c.BanKinh = " + bk + "; c.SoVong = " + cfg.BTDSoVong + "; c.MoBanDo = false end" +
                "; if ModCauPhuc then ModCauPhuc.Config.Enabled = " + B(cfg.CauPhuc) + " end" +
                "; if ModQ12 then local c = ModQ12.Config; c.Q1 = " + B(cfg.Q1) + "; c.Q2 = " + B(cfg.Q2) + "; c.Q3 = " + B(cfg.Q3) + "; c.Nhan = " + B(cfg.Q12Nhan) + "; c.Tra = " + B(cfg.Q12Tra) + "; c.SoVong = " + cfg.Q12SoVong + "; c.Dem1 = " + cfg.Q12Dem1 + "; c.Dem2 = " + cfg.Q12Dem2 + "; c.Dem3 = " + cfg.Q12Dem3 + "; c.DemTra = true; c.CheDo = \"NHAN_TRA\" end" +
                "; if ModVeThanh then local c = ModVeThanh.Config; c.DayTui = " + B(cfg.DayThungVeThanh) + "; c.MuaThieu = " + B(cfg.VeThieuDo) + "; c.SuaDo = " + B(cfg.VeSuaDo) + "; c.TriLieu = " + B(cfg.VeTriLieu) + "; c.Ban = " + B(cfg.DanhSachBan) + "; c.City = " + cfg.VeThanhCity + "; c.SuaPct = " + cfg.VeSuaPct + "; c.TriLieuPct = " + cfg.VeTriLieuPct + "; c.SellList = " + LuaStr(cfg.SellList) + "; c.BuyList = " + LuaStr(cfg.BuyList) + "; c.Protect = " + LuaStr(ProtectCsv(cfg)) + "; c.NpcBan = " + LuaStr(cfg.NpcBan) + "; c.NpcSua = " + LuaStr(cfg.NpcSua) + "; c.NpcMua = " + LuaStr(cfg.NpcMua) + "; c.RideDist = " + (cfg.KDNgua ? cfg.KDNguaDist : 0) + " end" +
                "; if KL3DAuto then KL3DAuto.RunFast = " + B(cfg.ChayNhanh) + " end; " + BuildSeqLua(cfg);
        }

        private bool[] QBChuFrom(Dictionary<string, string> map)
        {
            var r = new bool[QBChuIds.Length];
            for (int i = 0; i < r.Length; i++) r[i] = map == null ? _cboxQBChu[i].Checked : GetB(map, _cboxQBChu[i], true);
            return r;
        }

        /// <summary>Thứ tự chữ đang lưu (id, phân cách dấu phẩy); thiếu chữ nào thì thêm vào cuối theo thứ tự iAuto.</summary>
        private static List<string> QBOrderList(string order)
        {
            var r = new List<string>();
            foreach (string t in (order ?? "").Split(','))
            {
                string id = t.Trim();
                if (Array.IndexOf(QBChuIds, id) >= 0 && !r.Contains(id)) r.Add(id);
            }
            foreach (string id in QBChuIds) if (!r.Contains(id)) r.Add(id);
            return r;
        }

        /// <summary>Xếp các ô chữ theo thứ tự trong _txtQBOrder.</summary>
        private void LayoutQBChu()
        {
            if (_cboxQBChu == null || _txtQBOrder == null) return;
            var order = QBOrderList(_txtQBOrder.Text);
            foreach (var cb in _cboxQBChu)
            {
                int pos = order.IndexOf((string)cb.Tag);
                cb.Location = new Point(10, 18 + pos * 23);
            }
        }

        private void MoveQBChu(CheckBox cb, int dir)
        {
            var order = QBOrderList(_txtQBOrder.Text);
            int i = order.IndexOf((string)cb.Tag);
            int j = i + dir;
            if (i < 0 || j < 0 || j >= order.Count) return;
            string t = order[i]; order[i] = order[j]; order[j] = t;
            _txtQBOrder.Text = string.Join(",", order.ToArray());
        }

        private string BuildQBangLua(AccountRuntimeConfig cfg)
        {
            var sb = new StringBuilder();
            // UI-01: ô Xây Dựng đã ẩn và luôn coi = false; muốn chạy Xây Dựng thì chọn chữ Xây Dựng trong cài đặt Q Bang hội
            sb.Append("if ModQBang then local c = ModQBang.Config; c.Enabled = ").Append(B(cfg.QBang));
            sb.Append("; c.HuyQP600032 = ").Append(B(cfg.QBHuy600032));
            sb.Append("; c.CityScene = ").Append(cfg.QBCityScene.ToString(System.Globalization.CultureInfo.InvariantCulture));
            sb.Append("; c.HuyNguyenLieu = ").Append(B(cfg.QBHuyNguyenLieu));
            sb.Append("; c.TuMua = ").Append(B(cfg.QBTuMua));
            sb.Append("; c.TuHai = ").Append(B(cfg.QBTuHai));
            sb.Append("; c.DichTram = ").Append(B(cfg.QBDichTram));
            sb.Append("; c.DungPhu = ").Append(B(cfg.QBDungPhu));
            sb.Append("; c.XaPhu = ").Append(B(cfg.QBXaPhu));
            sb.Append("; c.LuonCuoi = ").Append(B(cfg.QBLuonCuoi));
            // Q đánh quái dùng bán kính đánh của nhân vật (tab Đánh quái); 0 = mặc định 15 ô
            sb.Append("; c.BanKinh = ").Append(cfg.BanKinhVal > 0 ? cfg.BanKinhVal : 15);
            sb.Append("; c.Order = {");
            var ord = QBOrderList(cfg.QBOrder);
            for (int i = 0; i < ord.Count; i++) sb.Append(i > 0 ? ", \"" : " \"").Append(ord[i]).Append('"');
            sb.Append(" }; c.Chu = {");
            for (int i = 0; i < QBChuIds.Length; i++)
            {
                bool on = cfg.QBang && cfg.QBChu != null && i < cfg.QBChu.Length && cfg.QBChu[i];
                sb.Append(i > 0 ? ", " : " ").Append(QBChuIds[i]).Append(" = ").Append(B(on));
            }
            sb.Append(" } end");
            return sb.ToString();
        }

        /// <summary>Module Q bang báo QB_DUNG_* (chết, hết lượt, cần làm tay...) => bỏ tích Q bang của đúng nhân vật đó.</summary>
        private bool StopQBang(AccountContext acc, string why)
        {
            string k;
            if (acc == null || !_controlKeys.TryGetValue(_cboxQBang, out k)) return false;
            string cur;
            if (acc.Settings.TryGetValue(k, out cur) && cur == "0") return false;
            acc.Settings[k] = "0";
            acc.SeqStopReasons["QB"] = why ?? string.Empty;
            _settingsDirty = true;
            acc.LastModuleCfg = string.Empty;
            try { acc.Mem.ExecuteLua("if ModQBang then ModQBang.Config.Enabled = false end; if KL3DUI and KL3DUI.SetAutoTrain then pcall(KL3DUI.SetAutoTrain, false) end"); } catch { }
            if (acc == ActiveAccount)
            {
                bool old = _suppressUiSync;
                _suppressUiSync = true;
                try { _cboxQBang.Checked = false; } finally { _suppressUiSync = old; }
            }
            AppendLog(FormatModuleToggleLog(acc.CharName, "Q bang hội", false, "Auto", why));
            return true;
        }

        /// <summary>Module nhiệm vụ báo *_DUNG_* (Trừng Ác TA_, Sư Môn SM_, Kỳ Cuộc KC_: nhận hụt, Q thất bại, không có dòng Q...)
        /// => bỏ tích ô nhiệm vụ đó của đúng nhân vật, tắt Config.Enabled của module Lua.</summary>
        private bool StopQuestBox(AccountContext acc, CheckBox box, string luaModule, string label, string why, string luaOff = null, bool isDoneDay = false)
        {
            string k;
            if (acc == null || !_controlKeys.TryGetValue(box, out k)) return false;
            string cur;
            if (acc.Settings.TryGetValue(k, out cur) && cur == "0") return false;
            acc.Settings[k] = "0";
            string seqSub = SeqSubKeyForBox(box);
            if (seqSub != null) acc.SeqStopReasons[seqSub] = why ?? string.Empty;
            _settingsDirty = true;
            acc.LastModuleCfg = string.Empty;
            try { acc.Mem.ExecuteLua("if " + luaModule + " then " + (luaOff ?? (luaModule + ".Config.Enabled = false")) + " end; if KL3DUI and KL3DUI.SetAutoTrain then pcall(KL3DUI.SetAutoTrain, false) end"); } catch { }
            if (acc == ActiveAccount)
            {
                bool old = _suppressUiSync;
                _suppressUiSync = true;
                try { box.Checked = false; } finally { _suppressUiSync = old; }
            }
            string toggleWhy = isDoneDay ? ("xong ngày: " + why) : why;
            AppendLog(FormatModuleToggleLog(acc.CharName, label, false, "Auto", toggleWhy));
            bool doneDayReal = isDoneDay || (why != null && why.StartsWith("TN_XONG"));
            if (doneDayReal)
            {
                if (_mResetAtMidnight != null && _mResetAtMidnight.Checked)
                {
                    string todayStr = DateTime.Now.ToString("yyyy-MM-dd");
                    acc.LastMidnightResetDate = todayStr;
                    acc.Settings["auto.reset0h.date"] = todayStr;
                    if (box == _cboxQSM) { acc.AutoResetMidnightSM = true; acc.Settings["auto.reset0h.sm"] = "1"; }
                    if (box == _cboxTNFullAuto) { acc.AutoResetMidnightTN = true; acc.Settings["auto.reset0h.tn"] = "1"; }
                    _settingsDirty = true;
                }
                if (_mExitWhenQuestDone != null && _mExitWhenQuestDone.Checked)
                {
                    var afterCfg = ReadConfigForAccount(acc);
                    if (ShouldCancelSoftExit("XONG_NGAY", afterCfg.AnyModuleOn))
                    {
                        if (acc.SoftExitRequestedAt != DateTime.MinValue && string.Equals(acc.SoftExitReason, "XONG_NGAY", StringComparison.Ordinal))
                        {
                            acc.SoftExitRequestedAt = DateTime.MinValue;
                            acc.SoftExitReason = string.Empty;
                            acc.DisconnectAlarmed = acc.SoftExitPrevDisconnectAlarmed;
                            acc.AutoClosedAt = acc.SoftExitPrevAutoClosedAt;
                            if (_glogin != null) _glogin.UnmarkClosedOnPurpose(acc.Pid);
                        }
                        AppendLog("[" + acc.CharName + "] Xong ngày (" + label + ") nhưng vẫn còn module khác đang bật (" + ActiveModules(afterCfg) + "), chưa thoát game.");
                    }
                    else if (acc.SoftExitRequestedAt == DateTime.MinValue)
                    {
                        var recheckCfg = ReadConfigForAccount(acc);
                        if (ShouldCancelSoftExit("XONG_NGAY", recheckCfg.AnyModuleOn))
                        {
                            AppendLog("[" + acc.CharName + "] Huỷ hẹn tự thoát game (xong ngày " + label + "): có module đang bật (" + ActiveModules(recheckCfg) + ").");
                        }
                        else
                        {
                            AppendLog("[" + acc.CharName + "] Tự thoát game (đã xong ngày " + label + ", không còn module nào bật): gửi CloseMainWindow, chờ tối đa 10 s...");
                            acc.SoftExitPrevDisconnectAlarmed = acc.DisconnectAlarmed;
                            acc.SoftExitPrevAutoClosedAt = acc.AutoClosedAt;
                            acc.SoftExitReason = "XONG_NGAY";
                            acc.DisconnectAlarmed = true;
                            acc.SoftExitRequestedAt = DateTime.Now;
                            try
                            {
                                using (var proc = Process.GetProcessById(acc.Pid))
                                    if (!proc.HasExited)
                                    {
                                        MarkAutoClosed(acc);
                                        if (_glogin != null) _glogin.MarkClosedOnPurpose(acc.Pid);
                                        proc.CloseMainWindow();
                                    }
                            }
                            catch (Exception ex)
                            {
                                AppendLog("[" + acc.CharName + "] Tự thoát game: CloseMainWindow lỗi (" + ex.Message + "), sẽ kiểm tra sau 10 s.");
                            }
                        }
                    }
                }
            }
            return true;
        }

        private void PushModuleConfig(bool force)
        {
            foreach (var acc in GetTargetAccounts())
                PushModuleConfig(acc, ReadConfigFromDict(acc.Settings, acc), force);
        }

        private void PushModuleConfig(AccountContext acc, AccountRuntimeConfig cfg, bool force)
        {
            if (acc == null || !acc.Mem.IsCoreInjected()) return;
            if (force) EnsureAutoLuaLoaded(acc);
            if (!acc.LuaBootstrapped) return;
            string lua = BuildModuleConfigLua(cfg);
            if (!force && lua == acc.LastModuleCfg) return;
            if (acc.Mem.ExecuteLua(lua)) acc.LastModuleCfg = lua;
        }

        private int GetNextCheckedFSlot(AccountContext acc, AccountRuntimeConfig cfg)
        {
            for (int step = 0; step < 10; step++)
            {
                int idx = (acc.SkillCursor + step) % 10;
                if (idx == 0 && _mUseF1Skill != null && !_mUseF1Skill.Checked) continue;
                if (cfg.FSlots[idx])
                {
                    acc.SkillCursor = (idx + 1) % 10;
                    return idx + 1;
                }
            }
            return 0;
        }

        private static string SkillSourceLabel(string key)
        {
            if (string.IsNullOrEmpty(key)) return "";
            if (key.StartsWith("F:")) return "Phím F" + key.Substring(2);
            if (key.StartsWith("S:")) return "Skill #" + key.Substring(2);
            return key;
        }

        private static List<SkillEntry> DefaultFSlotEntries(bool[] fslots)
        {
            var list = new List<SkillEntry>();
            for (int i = 0; i < 10; i++)
            {
                bool on = (fslots != null && fslots.Length == 10) ? fslots[i] : (i < 5);
                list.Add(new SkillEntry { Enabled = on, Key = "F:" + (i + 1), DelaySec = 0, Name = "Phím F" + (i + 1) });
            }
            return list;
        }

        private static List<SkillEntry> ParseSkillEntries(string raw)
        {
            var list = new List<SkillEntry>();
            if (string.IsNullOrEmpty(raw)) return list;
            string[] items = raw.Split('|');
            for (int i = 0; i < items.Length; i++)
            {
                if (string.IsNullOrEmpty(items[i])) continue;
                string[] p = items[i].Split('~');
                if (p.Length < 4) continue;
                int d = 0;
                int.TryParse(p[2], out d);
                if (d < 0) d = 0;
                list.Add(new SkillEntry { Enabled = p[0] == "1", Key = p[1], DelaySec = d, Name = p[3] });
            }
            return list;
        }

        private static string SerializeSkillEntries(List<SkillEntry> list)
        {
            if (list == null || list.Count == 0) return "";
            var sb = new StringBuilder();
            for (int i = 0; i < list.Count; i++)
            {
                var e = list[i];
                if (string.IsNullOrEmpty(e.Key)) continue;
                if (sb.Length > 0) sb.Append('|');
                string nm = (e.Name ?? "").Replace("|", " ").Replace("~", " ").Replace("\r", " ").Replace("\n", " ").Trim();
                sb.Append(e.Enabled ? "1" : "0").Append('~').Append(e.Key).Append('~').Append(e.DelaySec).Append('~').Append(nm);
            }
            return sb.ToString();
        }

        internal static string NormVnSkillName(string s)
        {
            if (string.IsNullOrEmpty(s)) return "";
            return s.Trim().ToLowerInvariant().Replace("uỷ", "ủy");
        }

        internal static Dictionary<string, SkillMeta> ParseSkillInfo(string raw)
        {
            var map = new Dictionary<string, SkillMeta>();
            if (string.IsNullOrEmpty(raw)) return map;
            string[] items = raw.Split('|');
            for (int i = 0; i < items.Length; i++)
            {
                if (string.IsNullOrEmpty(items[i])) continue;
                string[] p = items[i].Split('~');
                if (p.Length < 2) continue;
                int id;
                if (!int.TryParse(p[0], out id) || id <= 0) continue;
                int sec = 0;
                if (p.Length >= 3) int.TryParse(p[2], out sec);
                if (sec < 0) sec = 0;
                map["S:" + id] = new SkillMeta
                {
                    Id = id,
                    Kind = (p[1] ?? "").Trim(),
                    Sec = sec,
                    Need = p.Length >= 4 ? (p[3] ?? "").Trim() : "",
                    Other = p.Length >= 5 ? (p[4] ?? "").Trim() : ""
                };
            }
            return map;
        }

        internal static string SerializeSkillInfo(List<SkillMeta> list)
        {
            if (list == null || list.Count == 0) return "";
            var sb = new StringBuilder();
            for (int i = 0; i < list.Count; i++)
            {
                var m = list[i];
                if (m == null || m.Id <= 0) continue;
                if (sb.Length > 0) sb.Append('|');
                string kind = (m.Kind ?? "").Replace("|", " ").Replace("~", " ").Trim();
                string need = (m.Need ?? "").Replace("|", " ").Replace("~", " ").Trim();
                string other = (m.Other ?? "").Replace("|", " ").Replace("~", " ").Trim();
                sb.Append(m.Id).Append('~').Append(kind).Append('~').Append(m.Sec).Append('~').Append(need).Append('~').Append(other);
            }
            return sb.ToString();
        }

        internal static string FormatBuffDuration(SkillEntry e, SkillMeta meta)
        {
            if (e != null && e.DelaySec > 0)
                return e.DelaySec + " s (tự đặt)";
            if (meta != null)
            {
                if (meta.Kind == "THE") return "Không hạn";
                if (meta.Sec > 0)
                {
                    if (meta.Sec >= 60 && meta.Sec % 60 == 0)
                        return (meta.Sec / 60) + " phút";
                    return meta.Sec + " s";
                }
            }
            if (e != null && !string.IsNullOrEmpty(e.Key) && e.Key.StartsWith("F:"))
                return "300 s";
            return "Tự động";
        }

        internal static bool ShouldShowInAttackList(SkillEntry e, Dictionary<string, SkillMeta> info, bool showAll)
        {
            if (e == null) return false;
            if (showAll) return true;
            if (info == null || info.Count == 0) return true;
            if (e.Enabled) return true;
            if (!string.IsNullOrEmpty(e.Key) && e.Key.StartsWith("F:")) return true;
            SkillMeta meta;
            if (!info.TryGetValue(e.Key ?? "", out meta) || meta == null) return true;
            return meta.Kind == "DANH" || meta.Kind == "NO" || meta.Kind == "LA";
        }

        internal static bool ShouldShowInBuffPicker(SkillEntry e, Dictionary<string, SkillMeta> info)
        {
            if (e == null || string.IsNullOrEmpty(e.Key)) return false;
            if (e.Key.StartsWith("F:")) return true;
            if (info == null || info.Count == 0) return true;
            SkillMeta meta;
            if (!info.TryGetValue(e.Key, out meta) || meta == null) return true;
            return meta.Kind == "BUFF" || meta.Kind == "THE" || meta.Kind == "LA";
        }

        internal static List<SkillEntry> MergeAttackSkillsWithHidden(List<SkillEntry> allExisting, List<SkillEntry> visibleEdited)
        {
            var result = new List<SkillEntry>();
            if (allExisting == null || allExisting.Count == 0)
            {
                if (visibleEdited != null) result.AddRange(visibleEdited);
                return result;
            }
            var visKeys = new HashSet<string>();
            if (visibleEdited != null)
            {
                for (int i = 0; i < visibleEdited.Count; i++)
                    if (visibleEdited[i] != null && !string.IsNullOrEmpty(visibleEdited[i].Key))
                        visKeys.Add(visibleEdited[i].Key);
            }
            int vi = 0;
            for (int i = 0; i < allExisting.Count; i++)
            {
                var cur = allExisting[i];
                if (cur != null && visKeys.Contains(cur.Key))
                {
                    if (visibleEdited != null && vi < visibleEdited.Count)
                        result.Add(visibleEdited[vi++]);
                }
                else if (cur != null)
                {
                    result.Add(cur);
                }
            }
            while (visibleEdited != null && vi < visibleEdited.Count)
                result.Add(visibleEdited[vi++]);
            return result;
        }

        internal static List<SkillEntry> MergeBuffTicks(List<SkillEntry> own, List<SkillEntry> src)
        {
            for (int i = 0; i < src.Count; i++)
            {
                var hit = own.Find(x => x.Key == src[i].Key);
                if (hit != null) { hit.Enabled = src[i].Enabled; hit.DelaySec = src[i].DelaySec; }
                else if (src[i].Key.StartsWith("F:")) own.Add(src[i]);
            }
            return own;
        }

        internal static void ApplyTheExclusion(List<SkillEntry> buffList, string checkedKey, Dictionary<string, SkillMeta> info)
        {
            if (buffList == null || string.IsNullOrEmpty(checkedKey) || info == null) return;
            SkillMeta checkedMeta;
            if (!info.TryGetValue(checkedKey, out checkedMeta) || checkedMeta == null || checkedMeta.Kind != "THE") return;
            string checkedOtherNorm = NormVnSkillName(checkedMeta.Other);
            string checkedNameNorm = "";
            for (int i = 0; i < buffList.Count; i++)
            {
                if (buffList[i].Key == checkedKey)
                {
                    checkedNameNorm = NormVnSkillName(buffList[i].Name);
                    break;
                }
            }
            for (int i = 0; i < buffList.Count; i++)
            {
                var e = buffList[i];
                if (e == null || e.Key == checkedKey || !e.Enabled) continue;
                SkillMeta m;
                if (!info.TryGetValue(e.Key ?? "", out m) || m == null || m.Kind != "THE") continue;
                string eNameNorm = NormVnSkillName(e.Name);
                string eOtherNorm = NormVnSkillName(m.Other);
                if ((!string.IsNullOrEmpty(checkedOtherNorm) && checkedOtherNorm == eNameNorm)
                    || (!string.IsNullOrEmpty(eOtherNorm) && !string.IsNullOrEmpty(checkedNameNorm) && eOtherNorm == checkedNameNorm))
                {
                    e.Enabled = false;
                }
            }
        }

        private static string DisplaySkillName(SkillEntry e, Dictionary<int, string> fSlotNames)
        {
            if (e == null) return "";
            if (!string.IsNullOrEmpty(e.Key) && e.Key.StartsWith("F:") && fSlotNames != null)
            {
                int slot;
                if (int.TryParse(e.Key.Substring(2), out slot))
                {
                    string fn;
                    if (fSlotNames.TryGetValue(slot, out fn))
                        return string.IsNullOrEmpty(fn) ? ("Phím F" + slot + ": (trống)") : ("Phím F" + slot + ": " + fn);
                }
            }
            return e.Name ?? "";
        }

        private void ApplyTheExclusionOnUi(string checkedKey)
        {
            if (_lvBuffSkills == null || string.IsNullOrEmpty(checkedKey)) return;
            var info = ParseSkillInfo(_skillInfoList);
            var list = new List<SkillEntry>();
            for (int i = 0; i < _lvBuffSkills.Items.Count; i++)
            {
                var it = _lvBuffSkills.Items[i];
                var e = it != null ? it.Tag as SkillEntry : null;
                if (e == null) continue;
                e.Enabled = it.Checked;
                list.Add(e);
            }
            ApplyTheExclusion(list, checkedKey, info);
            _suppressSkillUi = true;
            try
            {
                for (int i = 0; i < _lvBuffSkills.Items.Count; i++)
                {
                    var it = _lvBuffSkills.Items[i];
                    var e = it != null ? it.Tag as SkillEntry : null;
                    if (e != null && it.Checked != e.Enabled)
                        it.Checked = e.Enabled;
                }
            }
            finally { _suppressSkillUi = false; }
        }

        private void CheckBuffSessionWarnings(AccountContext acc)
        {
            if (acc == null || string.IsNullOrEmpty(acc.CharName) || acc.CharName.StartsWith("(")) return;
            string infoRaw, atkRaw, buffRaw;
            acc.Settings.TryGetValue("list.skillInfo", out infoRaw);
            acc.Settings.TryGetValue("list.attackSkills", out atkRaw);
            acc.Settings.TryGetValue("list.buffSkills", out buffRaw);
            var info = ParseSkillInfo(infoRaw);

            if (!acc.BuffInAtkWarned && info.Count > 0 && !string.IsNullOrEmpty(atkRaw))
            {
                var atk = ParseSkillEntries(atkRaw);
                var badNames = new List<string>();
                for (int i = 0; i < atk.Count; i++)
                {
                    var e = atk[i];
                    SkillMeta m;
                    if (e.Enabled && info.TryGetValue(e.Key ?? "", out m) && m != null && (m.Kind == "BUFF" || m.Kind == "THE"))
                        badNames.Add(e.Name);
                }
                if (badNames.Count > 0)
                {
                    acc.BuffInAtkWarned = true;
                    AppendLog("[" + acc.CharName + "] Gợi ý: chiêu buff (" + string.Join(", ", badNames.ToArray()) + ") đang tích ở khung đánh quái, nên chuyển sang khung Buff hỗ trợ.");
                }
            }

            if (!acc.KmnhMocDonWarned && _mKMNH != null && _mKMNH.Checked && !string.IsNullOrEmpty(buffRaw))
            {
                var buffs = ParseSkillEntries(buffRaw);
                for (int i = 0; i < buffs.Count; i++)
                {
                    if (buffs[i].Enabled && buffs[i].Key == "S:442")
                    {
                        acc.KmnhMocDonWarned = true;
                        AppendLog("[" + acc.CharName + "] Cảnh báo xung đột: đang bật Kinh Mạch Nghịch Hành (cần Thủy Độn) nhưng khung Buff đang tích Mộc Độn.");
                        break;
                    }
                }
            }
        }

        private sealed class SkillPickItem
        {
            public string Key;
            public string Name;
            public string Display;
            public override string ToString() { return (string.IsNullOrEmpty(Display) ? Name : Display) + " (" + SkillSourceLabel(Key) + ")"; }
        }

        private void RefreshSkillListsUi()
        {
            if (_lvAttackSkills == null || _lvBuffSkills == null) return;
            _suppressSkillUi = true;
            try
            {
                var atk = ParseSkillEntries(_attackSkillsList);
                if (atk.Count == 0)
                {
                    var f = new bool[10];
                    for (int i = 0; i < 10; i++) f[i] = _cboxFSlots[i] != null && _cboxFSlots[i].Checked;
                    atk = DefaultFSlotEntries(f);
                }
                var info = ParseSkillInfo(_skillInfoList);
                bool showAll = _cboxShowAllSkills != null && _cboxShowAllSkills.Checked;
                var fSlotNames = ActiveAccount != null ? ActiveAccount.FSlotNames : null;

                _lvAttackSkills.BeginUpdate();
                _lvAttackSkills.Items.Clear();
                for (int i = 0; i < atk.Count; i++)
                {
                    var e = atk[i];
                    if (!ShouldShowInAttackList(e, info, showAll)) continue;
                    var it = new ListViewItem(DisplaySkillName(e, fSlotNames)) { Checked = e.Enabled, Tag = e };
                    it.SubItems.Add(e.DelaySec.ToString());
                    it.SubItems.Add(SkillSourceLabel(e.Key));
                    _lvAttackSkills.Items.Add(it);
                }
                _lvAttackSkills.EndUpdate();

                if (_cboBuffPick != null)
                {
                    string prevKey = (_cboBuffPick.SelectedItem is SkillPickItem) ? ((SkillPickItem)_cboBuffPick.SelectedItem).Key : null;
                    _cboBuffPick.Items.Clear();
                    int selIdx = -1;
                    for (int i = 0; i < atk.Count; i++)
                    {
                        if (!ShouldShowInBuffPicker(atk[i], info)) continue;
                        var pk = new SkillPickItem { Key = atk[i].Key, Name = atk[i].Name, Display = DisplaySkillName(atk[i], fSlotNames) };
                        int idx = _cboBuffPick.Items.Add(pk);
                        if (prevKey != null && pk.Key == prevKey) selIdx = idx;
                    }
                    if (_cboBuffPick.Items.Count > 0) _cboBuffPick.SelectedIndex = selIdx >= 0 ? selIdx : 0;
                }

                if (_cboNMSkill != null)
                {
                    bool oldSync = _suppressUiSync;
                    _suppressUiSync = true;
                    try
                    {
                        string prev = PetPref(ActiveAccount, _cboNMSkill, "Tự động");
                        int prevId = ParseMapComboId(prev, 0);
                        _cboNMSkill.Items.Clear();
                        _cboNMSkill.Items.Add("Tự động");
                        var seenNm = new HashSet<int>();
                        int selIdx = -1;
                        int idMatchIdx = -1;
                        for (int i = 0; i < atk.Count; i++)
                        {
                            var e = atk[i];
                            if (string.IsNullOrEmpty(e.Key) || !e.Key.StartsWith("S:")) continue;
                            int skId;
                            if (!int.TryParse(e.Key.Substring(2), out skId) || skId <= 0 || skId == 411 || !seenNm.Add(skId)) continue;
                            string skNameLow = (e.Name ?? "").ToLowerInvariant();
                            if (skNameLow.Contains("hồi thiên") || skNameLow.Contains("hoi thien")) continue;
                            string label = skId + " - " + (e.Name ?? "");
                            int idx = _cboNMSkill.Items.Add(label);
                            if (label == prev) selIdx = idx;
                            else if (prevId > 0 && skId == prevId && idMatchIdx < 0) idMatchIdx = idx;
                        }
                        if (selIdx >= 0) _cboNMSkill.SelectedIndex = selIdx;
                        else if (idMatchIdx >= 0) _cboNMSkill.SelectedIndex = idMatchIdx;
                        else _cboNMSkill.SelectedIndex = 0;
                    }
                    finally { _suppressUiSync = oldSync; }
                }

                var buffs = ParseSkillEntries(_buffSkillsList);
                _lvBuffSkills.BeginUpdate();
                _lvBuffSkills.Items.Clear();
                for (int i = 0; i < buffs.Count; i++)
                {
                    var e = buffs[i];
                    SkillMeta meta;
                    info.TryGetValue(e.Key ?? "", out meta);
                    var it = new ListViewItem(DisplaySkillName(e, fSlotNames)) { Checked = e.Enabled, Tag = e };
                    it.SubItems.Add(FormatBuffDuration(e, meta));
                    it.SubItems.Add(SkillSourceLabel(e.Key));
                    _lvBuffSkills.Items.Add(it);
                }
                _lvBuffSkills.EndUpdate();
            }
            finally
            {
                _suppressSkillUi = false;
            }
        }

        private void SaveAttackSkillsFromUi()
        {
            if (_lvAttackSkills == null || _lvAttackSkills.Items == null || _accounts == null) return;
            var visible = new List<SkillEntry>();
            for (int i = 0; i < _lvAttackSkills.Items.Count; i++)
            {
                var it = _lvAttackSkills.Items[i];
                if (it == null) continue;
                var e = it.Tag as SkillEntry;
                if (e == null) continue;
                e.Enabled = it.Checked;
                visible.Add(e);
            }
            var merged = MergeAttackSkillsWithHidden(ParseSkillEntries(_attackSkillsList), visible);
            _attackSkillsList = SerializeSkillEntries(merged);
            WriteListToTargets("list.attackSkills");
        }

        private void SaveBuffSkillsFromUi()
        {
            if (_lvBuffSkills == null || _lvBuffSkills.Items == null || _accounts == null) return;
            var list = new List<SkillEntry>();
            for (int i = 0; i < _lvBuffSkills.Items.Count; i++)
            {
                var it = _lvBuffSkills.Items[i];
                if (it == null) continue;
                var e = it.Tag as SkillEntry;
                if (e == null) continue;
                e.Enabled = it.Checked;
                list.Add(e);
            }
            _buffSkillsList = SerializeSkillEntries(list);
            WriteListToTargets("list.buffSkills");
        }

        private void MoveAttackSkill(int delta)
        {
            if (_lvAttackSkills == null || _lvAttackSkills.SelectedItems.Count == 0) return;
            int idx = _lvAttackSkills.SelectedItems[0].Index;
            int next = idx + delta;
            if (next < 0 || next >= _lvAttackSkills.Items.Count) return;
            _suppressSkillUi = true;
            try
            {
                var item = _lvAttackSkills.Items[idx];
                _lvAttackSkills.Items.RemoveAt(idx);
                _lvAttackSkills.Items.Insert(next, item);
                item.Selected = true;
                item.Focused = true;
                item.EnsureVisible();
            }
            finally { _suppressSkillUi = false; }
            SaveAttackSkillsFromUi();
        }

        private void ApplySelectedSkillDelay()
        {
            if (_lvAttackSkills == null || _lvAttackSkills.SelectedItems.Count == 0 || _numSkillItemDelay == null) return;
            var it = _lvAttackSkills.SelectedItems[0];
            var e = it.Tag as SkillEntry;
            if (e == null) return;
            e.DelaySec = (int)_numSkillItemDelay.Value;
            it.SubItems[1].Text = e.DelaySec.ToString();
            SaveAttackSkillsFromUi();
        }

        private void AddBuffSkillFromUi()
        {
            if (_cboBuffPick == null || _numBuffSec == null || _lvBuffSkills == null) return;
            var pk = _cboBuffPick.SelectedItem as SkillPickItem;
            if (pk == null) return;
            int sec = (int)_numBuffSec.Value;
            var list = ParseSkillEntries(_buffSkillsList);
            bool found = false;
            for (int i = 0; i < list.Count; i++)
            {
                if (list[i].Key == pk.Key)
                {
                    list[i].DelaySec = sec;
                    list[i].Enabled = true;
                    list[i].Name = pk.Name;
                    found = true;
                    break;
                }
            }
            if (!found) list.Add(new SkillEntry { Enabled = true, Key = pk.Key, DelaySec = sec, Name = pk.Name });
            ApplyTheExclusion(list, pk.Key, ParseSkillInfo(_skillInfoList));
            _buffSkillsList = SerializeSkillEntries(list);
            WriteListToTargets("list.buffSkills");
            RefreshSkillListsUi();
            CheckBuffSessionWarnings(ActiveAccount);
        }

        private void DeleteSelectedBuffSkill()
        {
            if (_lvBuffSkills == null || _lvBuffSkills.SelectedItems.Count == 0) return;
            var e = _lvBuffSkills.SelectedItems[0].Tag as SkillEntry;
            if (e == null) return;
            var list = ParseSkillEntries(_buffSkillsList);
            var info = ParseSkillInfo(_skillInfoList);
            SkillMeta meta;
            bool isLearnedBuffOrThe = info.TryGetValue(e.Key ?? "", out meta) && meta != null && (meta.Kind == "BUFF" || meta.Kind == "THE");
            if (isLearnedBuffOrThe)
            {
                for (int i = 0; i < list.Count; i++)
                {
                    if (list[i].Key == e.Key)
                    {
                        list[i].Enabled = false;
                        list[i].DelaySec = 0;
                        break;
                    }
                }
            }
            else
            {
                list.RemoveAll(x => x.Key == e.Key);
            }
            _buffSkillsList = SerializeSkillEntries(list);
            WriteListToTargets("list.buffSkills");
            RefreshSkillListsUi();
        }

        private void LoadSkillsFromGame(AccountContext acc, bool verbose)
        {
            if (acc == null || acc.Mem == null || !acc.Mem.IsCoreInjected() || !EnsureUiHelpersLoaded(acc))
            {
                if (verbose) AppendLog("Nạp kỹ năng: chưa gắn vào game.");
                return;
            }
            string raw = acc.Mem.QueryLua("if KL3DUI and KL3DUI.ListSkills then KL3DUI.ListSkills() end");
            if (string.IsNullOrEmpty(raw))
            {
                if (verbose) AppendLog("[" + acc.CharName + "] Nạp kỹ năng: chưa đọc được kỹ năng nào từ game.");
                return;
            }
            string fRaw = acc.Mem.QueryLua("if KL3DUI and KL3DUI.ListFSlots then KL3DUI.ListFSlots() end");
            if (!string.IsNullOrEmpty(fRaw))
            {
                acc.FSlotNames.Clear();
                string[] fParts = fRaw.Split('|');
                for (int i = 0; i < fParts.Length; i++)
                {
                    string[] fk = fParts[i].Split('~');
                    int slot;
                    if (fk.Length >= 2 && int.TryParse(fk[0], out slot) && slot >= 1 && slot <= 10)
                        acc.FSlotNames[slot] = (fk[1] ?? "").Trim();
                }
            }

            string existingRaw;
            acc.Settings.TryGetValue("list.attackSkills", out existingRaw);
            var existing = ParseSkillEntries(existingRaw);
            var oldByKey = new Dictionary<string, SkillEntry>();
            for (int i = 0; i < existing.Count; i++) oldByKey[existing[i].Key] = existing[i];

            var merged = new List<SkillEntry>();
            var added = new HashSet<string>();
            // 1. Giữ nguyên thứ tự các chiêu cũ người dùng đã sắp xếp
            for (int i = 0; i < existing.Count; i++)
            {
                merged.Add(existing[i]);
                added.Add(existing[i].Key);
            }
            // 2. Thêm các kỹ năng đã học đọc từ game + thu thập skillInfo
            var metaList = new List<SkillMeta>();
            var learnedBuffs = new List<SkillEntry>();
            int gameCount = 0;
            string[] parts = raw.Split('|');
            for (int i = 0; i < parts.Length; i++)
            {
                string[] kv = parts[i].Split('~');
                if (kv.Length < 2) continue;
                int defId;
                if (!int.TryParse(kv[0], out defId) || defId <= 0) continue;
                string key = "S:" + defId;
                string nm = kv[1].Trim();
                if (nm == "") continue;
                gameCount++;
                SkillEntry prev;
                if (oldByKey.TryGetValue(key, out prev))
                {
                    prev.Name = nm;
                }
                else if (!added.Contains(key))
                {
                    merged.Add(new SkillEntry { Enabled = false, Key = key, DelaySec = 0, Name = nm });
                    added.Add(key);
                }
                if (kv.Length >= 3)
                {
                    string kind = (kv[2] ?? "").Trim();
                    int sec = 0;
                    if (kv.Length >= 4) int.TryParse(kv[3], out sec);
                    string need = kv.Length >= 5 ? (kv[4] ?? "").Trim() : "";
                    string other = kv.Length >= 6 ? (kv[5] ?? "").Trim() : "";
                    metaList.Add(new SkillMeta { Id = defId, Kind = kind, Sec = sec, Need = need, Other = other });
                    if (kind == "BUFF" || kind == "THE")
                        learnedBuffs.Add(new SkillEntry { Enabled = false, Key = key, DelaySec = 0, Name = nm });
                }
            }
            // 3. Luôn đảm bảo có đủ phím F1..F10 ở cuối để tương thích người dùng quen xếp phím
            for (int f = 1; f <= 10; f++)
            {
                string fkey = "F:" + f;
                if (!added.Contains(fkey))
                {
                    bool defOn = (existing.Count == 0 && f <= 5);
                    merged.Add(new SkillEntry { Enabled = defOn, Key = fkey, DelaySec = 0, Name = "Phím F" + f });
                    added.Add(fkey);
                }
            }
            string ser = SerializeSkillEntries(merged);
            acc.Settings["list.attackSkills"] = ser;

            string infoSer = SerializeSkillInfo(metaList);
            if (!string.IsNullOrEmpty(infoSer))
                acc.Settings["list.skillInfo"] = infoSer;

            // 4. Tự liệt kê mọi chiêu BUFF và THE đã học trong khung buff (mặc định không tích, giữ dấu tích & Delay cũ)
            string existingBuffRaw;
            acc.Settings.TryGetValue("list.buffSkills", out existingBuffRaw);
            var existingBuffs = ParseSkillEntries(existingBuffRaw);
            var oldBuffByKey = new Dictionary<string, SkillEntry>();
            // Bỏ chiêu của phái khác (do sao chép cấu hình) nếu không tích; chỉ khi đã đọc được loại chiêu
            if (learnedBuffs.Count > 0)
            {
                var learnedKeys = new HashSet<string>();
                for (int i = 0; i < metaList.Count; i++) learnedKeys.Add("S:" + metaList[i].Id);
                existingBuffs.RemoveAll(x => !x.Enabled && x.Key.StartsWith("S:") && !learnedKeys.Contains(x.Key));
            }
            for (int i = 0; i < existingBuffs.Count; i++) oldBuffByKey[existingBuffs[i].Key] = existingBuffs[i];
            for (int i = 0; i < learnedBuffs.Count; i++)
            {
                var lb = learnedBuffs[i];
                SkillEntry prevB;
                if (oldBuffByKey.TryGetValue(lb.Key, out prevB))
                {
                    prevB.Name = lb.Name;
                }
                else
                {
                    existingBuffs.Add(lb);
                    oldBuffByKey[lb.Key] = lb;
                }
            }
            string buffSer = SerializeSkillEntries(existingBuffs);
            acc.Settings["list.buffSkills"] = buffSer;

            _settingsDirty = true;
            if (acc == ActiveAccount)
            {
                _attackSkillsList = ser;
                _buffSkillsList = buffSer;
                if (!string.IsNullOrEmpty(infoSer)) _skillInfoList = infoSer;
                RefreshSkillListsUi();
            }
            CheckBuffSessionWarnings(acc);
            if (verbose) AppendLog(string.Format("[{0}] Đã nạp {1} kỹ năng từ game (kèm F1..F10).", acc.CharName, gameCount));
        }

        private bool TryGetSameMachinePos(AccountContext self, string targetName, out int mapId, out int posX, out int posY)
        {
            mapId = -1;
            posX = 0;
            posY = 0;
            if (self == null || string.IsNullOrEmpty(targetName)) return false;
            foreach (var other in _accounts)
            {
                if (other == null || other.Pid == self.Pid) continue;
                if (!other.WasInGame || other.NotInGameSince != DateTime.MinValue) continue;
                if (string.IsNullOrEmpty(other.CharName) || other.CharName.StartsWith("(")) continue;
                if (string.Equals(other.CharName, targetName, StringComparison.OrdinalIgnoreCase))
                {
                    if (other.LastSceneId >= 0 && (other.LastPosX > 0 || other.LastPosY > 0))
                    {
                        mapId = other.LastSceneId;
                        posX = other.LastPosX;
                        posY = other.LastPosY;
                        return true;
                    }
                    break;
                }
            }
            return false;
        }

        private void CastNextAttackSkill(AccountContext acc, AccountRuntimeConfig cfg, int nowMs)
        {
            var list = ParseSkillEntries(cfg.AttackSkills);
            if (list.Count == 0)
            {
                int slot = GetNextCheckedFSlot(acc, cfg);
                if (slot > 0)
                    acc.Mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.CastSlot then pcall(KL3DUI.CastSlot, {0}) end", slot));
                return;
            }
            // 1. Ưu tiên cao nhất: các chiêu có Delay > 0 đã hết hồi chiêu (duyệt từ trên xuống)
            var zeroDelay = new List<SkillEntry>();
            int calls = 0;
            for (int i = 0; i < list.Count; i++)
            {
                var e = list[i];
                if (!e.Enabled || string.IsNullOrEmpty(e.Key)) continue;
                if (e.Key == "F:1" && _mUseF1Skill != null && !_mUseF1Skill.Checked) continue;
                if (e.DelaySec > 0)
                {
                    if (calls >= 3) continue;
                    int lastAt;
                    bool hasLast = acc.SkillLastCast.TryGetValue(e.Key, out lastAt);
                    if (!hasLast || unchecked(nowMs - lastAt) >= e.DelaySec * 1000)
                    {
                        calls++;
                        string res = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.CastSkillKey then pcall(KL3DUI.CastSkillKey, {0}, {1}) end", LuaStr(e.Key), nowMs));
                        if (res == "OK")
                        {
                            acc.SkillLastCast[e.Key] = nowMs;
                            return;
                        }
                        // Ra hụt: thử lại sau 2 giây và cho chiêu kế tiếp trong danh sách
                        acc.SkillLastCast[e.Key] = unchecked(nowMs - (e.DelaySec * 1000) + 2000);
                        if (calls >= 3) return;
                    }
                }
                else
                {
                    zeroDelay.Add(e);
                }
            }
            // 2. Nếu không có chiêu ưu tiên nào sẵn sàng -> xoay vòng các chiêu Delay = 0s
            if (zeroDelay.Count > 0 && calls < 3)
            {
                int tried = 0;
                while (tried < zeroDelay.Count && calls < 3)
                {
                    int idx = acc.SkillCursor % zeroDelay.Count;
                    acc.SkillCursor = (idx + 1) % zeroDelay.Count;
                    var pick = zeroDelay[idx];
                    calls++;
                    tried++;
                    string res = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.CastSkillKey then pcall(KL3DUI.CastSkillKey, {0}, {1}) end", LuaStr(pick.Key), nowMs));
                    if (res == "OK")
                    {
                        acc.SkillLastCast[pick.Key] = nowMs;
                        return;
                    }
                }
            }
        }

        private void RunPeriodicBuffs(AccountContext acc, AccountRuntimeConfig cfg, int nowMs)
        {
            if (string.IsNullOrEmpty(cfg.BuffSkills)) return;
            var list = ParseSkillEntries(cfg.BuffSkills);
            var csvParts = new List<string>();
            for (int i = 0; i < list.Count; i++)
            {
                var e = list[i];
                if (!e.Enabled || string.IsNullOrEmpty(e.Key)) continue;
                csvParts.Add(e.Key + "~" + e.DelaySec);
            }
            if (csvParts.Count == 0) return;

            string csv = string.Join("|", csvParts.ToArray());
            string res = acc.Mem.QueryLua(string.Format(
                "if KL3DUI and KL3DUI.BuffStep then KL3DUI.BuffStep({0}, {1}) else __KL3D_OUT = \"NO_BUFFSTEP\" end",
                LuaStr(csv), nowMs));
            if (res == "NO_BUFFSTEP")
            {
                // Fallback cho bản Lua cũ chưa có BuffStep
                if (acc.LastBuffTick != 0 && unchecked(nowMs - acc.LastBuffTick) < 2500) return;
                for (int i = 0; i < list.Count; i++)
                {
                    var e = list[i];
                    if (!e.Enabled || string.IsNullOrEmpty(e.Key)) continue;
                    int periodMs = Math.Max(5, e.DelaySec > 0 ? e.DelaySec : 300) * 1000;
                    int lastAt;
                    bool hasLast = acc.BuffLastCast.TryGetValue(e.Key, out lastAt);
                    if (!hasLast || unchecked(nowMs - lastAt) >= periodMs)
                    {
                        acc.BuffLastCast[e.Key] = nowMs;
                        acc.LastBuffTick = nowMs;
                        acc.Mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.CastBuffKey then pcall(KL3DUI.CastBuffKey, {0}, {1}) end", LuaStr(e.Key), nowMs));
                        return;
                    }
                }
                return;
            }
            if (!string.IsNullOrEmpty(res))
                AppendLog("[" + acc.CharName + "] " + res);
        }

        private string GetSamePcOtherNames(AccountContext self)
        {
            if (_accounts == null) return "";
            var names = new List<string>();
            for (int i = 0; i < _accounts.Count; i++)
            {
                var a = _accounts[i];
                if (a == null || a == self) continue;
                if (string.IsNullOrEmpty(a.CharName) || a.CharName.StartsWith("(")) continue;
                if (!names.Contains(a.CharName)) names.Add(a.CharName);
            }
            return string.Join(",", names.ToArray());
        }

        private void RunTimedItems(AccountContext acc, AccountRuntimeConfig cfg, int nowMs)
        {
            if (string.IsNullOrEmpty(cfg.TimedItemsList)) return;
            string[] parts = cfg.TimedItemsList.Split(',');
            for (int i = 0; i < parts.Length; i++)
            {
                string tok = parts[i].Trim();
                if (tok == "") continue;
                int colon = tok.LastIndexOf(':');
                string itemName = colon > 0 ? tok.Substring(0, colon).Trim() : tok;
                int mins = 30;
                if (colon > 0) int.TryParse(tok.Substring(colon + 1).Trim(), out mins);
                if (mins < 1) mins = 1;
                if (itemName == "") continue;
                int lastAt;
                bool hasLast = acc.TimedItemLastUse.TryGetValue(itemName, out lastAt);
                if (!hasLast || unchecked(nowMs - lastAt) >= mins * 60000)
                {
                    string r = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.UseItemByName then KL3DUI.UseItemByName({0}) end", LuaStr(itemName)));
                    if (r == "OK")
                    {
                        acc.TimedItemLastUse[itemName] = nowMs;
                        AppendLog(string.Format("[{0}] Đã tự dùng vật phẩm: {1} (chu kỳ {2} phút).", acc.CharName, itemName, mins));
                    }
                    else if (r == "SHOP_OPEN")
                    {
                        acc.TimedItemLastUse.Remove(itemName);
                    }
                    else
                    {
                        acc.TimedItemLastUse[itemName] = unchecked(nowMs - (mins * 60000) + 60000);
                    }
                    return;
                }
            }
        }

        private void DeployLuaConfig(bool showPopup)
        {
            try
            {
                string srcLua = FindLuaDir();
                if (srcLua == null) throw new DirectoryNotFoundException("Không tìm thấy thư mục lua của Auto.");

                string targetDir = Path.Combine(_txtGameDir.Text.Trim(), @"BinRelease\AutoLua");
                CopyDirectory(srcLua, targetDir);

                var acc = ActiveAccount;
                var cfgObj = acc != null ? ReadConfigFromDict(acc.Settings, acc) : ReadConfigFromDict(new Dictionary<string, string>(_defaults), new AccountContext(0));
                string cfg = "-- Tự động sinh bởi " + AppTitle + "\r\n" + BuildModuleConfigLua(cfgObj).Replace("; ", "\r\n") + "\r\n";
                File.WriteAllText(Path.Combine(targetDir, "auto_config.lua"), cfg, Encoding.UTF8);
                if (showPopup)
                    MessageBox.Show("Đã đồng bộ AutoLua và auto_config.lua vào:\n" + targetDir, "Thành công", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                if (showPopup)
                    MessageBox.Show("Lỗi đồng bộ: " + ex.Message, "Lỗi", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        // 05/12 (Sandy): thư mục game do người dùng chọn (ô ở tab Tiện ích, nút ..., menu "Chọn lại đường dẫn").
        // - Ô có thư mục chứa KL3DClient.exe -> mở đúng exe đó, KHÔNG tự đổi ô.
        // - Ô trống -> lấy thư mục của game đang chạy điền vào (chỉ khi trống).
        // - Ô sai (không có exe) -> báo, gợi ý thư mục game đang chạy; không tự ghi đè.
        // Tham số dòng lệnh (vd "-fl") lấy theo game đang chạy cùng exe; không có thì dùng lần trước / "-fl".
        // WorkingDirectory = thư mục exe (game đọc dữ liệu theo đường dẫn tương đối).
        private int LaunchGame()
        {
            string runExe = null, runArgs = null;
            try
            {
                using (var q = new System.Management.ManagementObjectSearcher(
                    "SELECT ExecutablePath, CommandLine FROM Win32_Process WHERE Name='KL3DClient.exe'"))
                {
                    foreach (System.Management.ManagementObject mo in q.Get())
                    {
                        string p = mo["ExecutablePath"] as string;
                        if (string.IsNullOrEmpty(p) || !File.Exists(p)) continue;
                        runExe = p;
                        runArgs = SplitArgs(mo["CommandLine"] as string);
                        break;
                    }
                }
            }
            catch (Exception ex) { AppendLog("Mở game: không đọc được game đang chạy (" + ex.Message + ")."); }

            string dir = _txtGameDir.Text.Trim();
            if (dir.Length == 0 && runExe != null)
            {
                dir = GameRootOf(runExe);
                _txtGameDir.Text = dir;
                AppendLog("Mở game: ô thư mục trống, đã điền theo game đang chạy: " + dir);
            }
            string exe = null;
            if (dir.Length > 0)
                foreach (string c in new[] { Path.Combine(dir, @"BinRelease\KL3DClient.exe"), Path.Combine(dir, "KL3DClient.exe") })
                    if (File.Exists(c)) { exe = c; break; }

            if (exe == null)
            {
                string hint = runExe != null ? "\nGame đang chạy nằm ở: " + GameRootOf(runExe) : "";
                AppendLog("Mở game: KHÔNG thấy KL3DClient.exe trong \"" + dir + "\"." + (runExe != null ? " Game đang chạy ở " + GameRootOf(runExe) : ""));
                MessageBox.Show("Không thấy KL3DClient.exe trong thư mục:\n" + (dir.Length > 0 ? dir : "(trống)") + hint +
                    "\n\nVào tab Tiện ích, bấm nút ... cạnh ô Thư mục Kiếm Long để chọn đúng thư mục game.", "Mở thêm game");
                return 0;
            }
            if (runExe != null && runArgs != null && string.Equals(Path.GetFullPath(runExe), Path.GetFullPath(exe), StringComparison.OrdinalIgnoreCase))
                _launchArgs = runArgs;
            try
            {
                var psi = new ProcessStartInfo(exe, _launchArgs ?? "")
                {
                    WorkingDirectory = Path.GetDirectoryName(exe),
                    UseShellExecute = false
                };
                using (var proc = Process.Start(psi))
                {
                    AppendLog("Mở game: " + exe + " " + _launchArgs);
                    return proc != null ? proc.Id : 0;
                }
            }
            catch (Exception ex)
            {
                AppendLog("Mở game lỗi: " + ex.Message);
                return 0;
            }
        }

        // ---- G-Login (06/12, Sandy) ----
        private GLoginManager _glogin;
        private LoginProfileManagerForm _gloginForm;

        private void InitGLogin()
        {
            _glogin = new GLoginManager
            {
                GetAccounts = () => _accounts,
                LaunchGame = LaunchGame,
                GetGameDir = GLoginGameDir,
                GetLuaDir = FindLuaDir,
                Log = AppendLog,
                PauseRow = GLoginPauseRow,
                ResumeRow = GLoginResumeRow,
                OnDisconnected = GLoginOnDisconnected,
                OnAlarm = GLoginOnAlarm,
                CoreDll = ResolveCoreDllPath()
            };
        }

        // ---- SAFE-01 (46c/46f) & QB-21: Báo động mất kết nối / tử vong / đứng im ----
        private readonly Dictionary<string, KeyValuePair<DateTime, int>> _idleExitCount = new Dictionary<string, KeyValuePair<DateTime, int>>();

        private static readonly string[] IdleWhitelistPrefixes =
        {
            "QB_CHO_THU_LAI_",    // KEEP-01: mod_q_bang.lua chờ thử lại (QB_CHO_THU_LAI_<n>_<s>s)
            "SM_CHO_THU_LAI_",    // KEEP-01: mod_su_mon.lua chờ thử lại (SM_CHO_THU_LAI_<n>_<s>s)
            "KC_CHO_THU_LAI",     // QB-21: mod_ky_cuoc.lua chờ 3 s trước khi thử bấm vào lại
            "TC_CHO_THU_LAI",     // QB-21: mod_tuc_cau.lua chờ 3 s trước khi thử bấm vào lại
            "BTD_CHO_THU_LAI",    // QB-21: mod_tang_bao_do.lua chờ 1,5 s trước khi thử nhận/trả Q lại
            "QB_CHO_",            // mod_q_bang.lua: QB_CHO_NHAN_LAI_<n>s (chờ sau huỷ/nghỉ), QB_CHO_MON_<id> (chờ món/thiếu tiền)
            "TT_DOI_",            // mod_ky_nang_song.lua: TT_DOI_<n>s (trồng trọt chờ cây chín 5p / 70p; chỉ miễn khi không chứa '+' chạy kèm KNS)
            "TT_CHUA_CHIN_",      // mod_ky_nang_song.lua: cây còn đang lớn, chờ chín
            "TT_CHO_CAY_",        // mod_ky_nang_song.lua: TT_CHO_CAY_<idx> (chờ cây mọc), TT_CHO_CAY_MAT_<idx> (chờ cây tự mất)
            "TT_CHO_NPC",         // mod_ky_nang_song.lua: TT_CHO_NPC<idx>_<n>s (chờ Người Rơm 30s)
            "TT_CHO_LUOT_",       // QB-21: mod_ky_nang_song.lua chờ hết phút game báo không cho trồng liên tục
            "KNS_CHO_TINH_LUC",   // mod_ky_nang_song.lua: hết tinh lực/hoạt lực, chờ hồi
            "TN_CHO_",            // mod_thuong_nhan.lua: TN_CHO_GIA (chờ max giá), TN_CHO_HANG_CHINH (chờ hàng/giá thấp), TN_CHO_XAC_NHAN_MUA
            "TN_CHUA_PHIEU",      // mod_thuong_nhan.lua: chờ nhận ngân phiếu (khi tắt Tự nhận phiếu)
            "BTD_CHO_NHAN_LAI_",  // mod_tang_bao_do.lua: chờ 960s sau khi huỷ Q 229020 tại Ngô Giới
            "SM_CHO_15_PHUT",     // mod_su_mon.lua: chờ khung 15 phút sau hủy Q / server từ chối
            "SM_TT_",             // mod_su_mon.lua: nhặt điểm thu thập (đứng thao tác/chờ bảng nhặt)
            "Q12_CHO_CHU_NHOM",   // QB-21: mod_q12_to_chau.lua chờ chủ nhóm kéo vào phó bản
            "KEY_CHO",            // KEY-01: đứng chờ đội trưởng đánh
            "KEY_XA",             // KEY-01: đội trưởng ở xa (máy khác), đứng chờ
            "SEQ_CHO_",           // SEQ-01: kl3d_auto_main.lua chờ nạp map / chờ ra phó bản
            "SEQ_HET_VIEC",       // SEQ-01: kl3d_auto_main.lua hết việc
        };

        private static bool IsIdleWhitelisted(string status)
        {
            if (string.IsNullOrEmpty(status)) return false;
            if (status.StartsWith("TT_DOI_", StringComparison.Ordinal))
                return status.IndexOf('+') < 0;
            for (int i = 0; i < IdleWhitelistPrefixes.Length; i++)
                if (status.StartsWith(IdleWhitelistPrefixes[i], StringComparison.Ordinal)) return true;
            return false;
        }

        // ---- KEEP-01: các hàm quyết định thuần cho GUI (dễ kiểm thử trong GuiTests.cs) ----

        internal static bool TryParseRetryWaitStatus(string status, out string moduleKey, out int retryCount)
        {
            moduleKey = null;
            retryCount = 0;
            if (string.IsNullOrEmpty(status)) return false;
            string rest;
            if (status.StartsWith("QB_CHO_THU_LAI_", StringComparison.Ordinal))
            {
                moduleKey = "QB";
                rest = status.Substring("QB_CHO_THU_LAI_".Length);
            }
            else if (status.StartsWith("SM_CHO_THU_LAI_", StringComparison.Ordinal))
            {
                moduleKey = "SM";
                rest = status.Substring("SM_CHO_THU_LAI_".Length);
            }
            else
            {
                return false;
            }
            int us = rest.IndexOf('_');
            string numPart = us >= 0 ? rest.Substring(0, us) : rest;
            int n;
            if (!int.TryParse(numPart, out n) || n < 1)
            {
                moduleKey = null;
                return false;
            }
            retryCount = n;
            return true;
        }

        internal static bool UpdateRetryWaitAlarmState(string status, string targetModule, ref int lastN, ref bool alarmed)
        {
            string mod;
            int n;
            if (!TryParseRetryWaitStatus(status, out mod, out n) || !string.Equals(mod, targetModule, StringComparison.Ordinal))
                return false;
            if (n < lastN)
                alarmed = false;
            lastN = n;
            if (n >= 3 && !alarmed)
            {
                alarmed = true;
                return true;
            }
            return false;
        }

        internal static bool UpdateRetryWaitAlarmState(bool moduleEnabled, string status, string targetModule, ref int lastN, ref bool alarmed)
        {
            if (!moduleEnabled)
            {
                lastN = 0;
                alarmed = false;
                return false;
            }
            return UpdateRetryWaitAlarmState(status, targetModule, ref lastN, ref alarmed);
        }

        internal static bool IsDeadConfirmed(bool isDead, DateTime now, ref DateTime deadSince, double confirmSeconds)
        {
            if (!isDead)
            {
                deadSince = DateTime.MinValue;
                return false;
            }
            if (deadSince == DateTime.MinValue || now < deadSince)
            {
                deadSince = now;
                return false;
            }
            return (now - deadSince).TotalSeconds >= confirmSeconds;
        }

        internal static bool ShouldCancelSoftExit(string softExitReason, bool anyModuleOn)
        {
            return string.Equals(softExitReason, "XONG_NGAY", StringComparison.Ordinal) && anyModuleOn;
        }

        internal static string FormatModuleToggleLog(string charName, string moduleName, bool enabled, string source, string reason)
        {
            string who = string.IsNullOrEmpty(charName) ? "(NV)" : charName;
            string mod = string.IsNullOrEmpty(moduleName) ? "(module)" : moduleName;
            string state = enabled ? "BẬT" : "TẮT";
            string src = string.IsNullOrEmpty(source) ? "Auto" : source;
            if (!string.IsNullOrEmpty(reason))
                return string.Format("[{0}] Ô module {1}: {2} (nguồn: {3} - {4}).", who, mod, state, src, reason);
            return string.Format("[{0}] Ô module {1}: {2} (nguồn: {3}).", who, mod, state, src);
        }

        // ---- SEQ-01: Chạy tuần tự nhiều nhiệm vụ (B2, B3, B4, B5, B6, B9) ----

        internal static readonly string[] SeqDefaultOrder = { "ATAB", "KC", "TC", "QB", "TN", "SM", "Q12", "LT", "BTD", "CD", "KNS", "CP" };

        internal static bool IsSeqBgJob(string code)
        {
            return code == "KNS" || code == "CP";
        }

        internal static List<string> SeqOrderList(string order)
        {
            var norm = new List<string>();
            var bg = new List<string>();
            var seen = new HashSet<string>(StringComparer.Ordinal);
            if (!string.IsNullOrEmpty(order))
            {
                string[] parts = order.Split(new[] { ',', ';', ' ', '\t', '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries);
                for (int i = 0; i < parts.Length; i++)
                {
                    string id = parts[i].Trim();
                    if (Array.IndexOf(SeqDefaultOrder, id) < 0 || !seen.Add(id)) continue;
                    if (IsSeqBgJob(id)) bg.Add(id);
                    else norm.Add(id);
                }
            }
            for (int i = 0; i < SeqDefaultOrder.Length; i++)
            {
                string id = SeqDefaultOrder[i];
                if (!seen.Add(id)) continue;
                if (IsSeqBgJob(id)) bg.Add(id);
                else norm.Add(id);
            }
            var res = new List<string>(norm.Count + bg.Count);
            res.AddRange(norm);
            res.AddRange(bg);
            return res;
        }

        internal static string SeqMove(string order, string code, int dir)
        {
            var list = SeqOrderList(order);
            if (string.IsNullOrEmpty(code) || dir == 0) return string.Join(",", list.ToArray());
            int i = list.IndexOf(code);
            int step = dir < 0 ? -1 : 1;
            int j = i + step;
            if (i < 0 || j < 0 || j >= list.Count) return string.Join(",", list.ToArray());
            if (IsSeqBgJob(list[i]) != IsSeqBgJob(list[j])) return string.Join(",", list.ToArray());
            string tmp = list[i];
            list[i] = list[j];
            list[j] = tmp;
            return string.Join(",", list.ToArray());
        }

        private static string BuildSeqLua(AccountRuntimeConfig cfg)
        {
            var sb = new StringBuilder();
            sb.Append("if KL3DAuto then KL3DAuto.Seq = KL3DAuto.Seq or {}; KL3DAuto.Seq.on = ").Append(B(cfg.SeqOn));
            sb.Append("; KL3DAuto.Seq.order = {");
            var ord = SeqOrderList(cfg.SeqOrder);
            for (int i = 0; i < ord.Count; i++)
                sb.Append(i > 0 ? ", \"" : " \"").Append(ord[i]).Append('"');
            sb.Append(" } end");
            return sb.ToString();
        }

        private string SeqSubKeyForBox(Control c)
        {
            if (c == null) return null;
            if (c == _cboxAcTac) return "AT";
            if (c == _cboxAcBa) return "AB";
            if (c == _cboxKyCuoc) return "KC";
            if (c == _cboxTucCau) return "TC";
            if (c == _cboxQBang) return "QB";
            if (c == _cboxTNFullAuto) return "TN";
            if (c == _cboxCheDuoc) return "CD";
            if (c == _cboxQSM) return "SM";
            if (c == _cboxQ1) return "Q1";
            if (c == _cboxQ2) return "Q2";
            if (c == _cboxQ3) return "Q3";
            if (c == _cboxBTD) return "BTD";
            if (c == _cboxMoBTD) return "MOBTD";
            if (c == _cboxLinhThu) return "LT";
            if (c == _cboxKhoangDuoc) return "KNS_KD";
            if (c == _cboxKhaiKhoang) return "KNS_KK";
            if (c == _cboxHaiDuoc) return "KNS_HD";
            if (c == _cboxTrongTrot) return "KNS_TT";
            if (c == _cboxCauPhuc) return "CP";
            return null;
        }

        internal static string[] SeqSubKeysForJob(string code)
        {
            switch (code)
            {
                case "ATAB": return new[] { "AT", "AB" };
                case "KC": return new[] { "KC" };
                case "TC": return new[] { "TC" };
                case "QB": return new[] { "QB" };
                case "TN": return new[] { "TN" };
                case "CD": return new[] { "CD" };
                case "SM": return new[] { "SM" };
                case "Q12": return new[] { "Q1", "Q2", "Q3" };
                case "BTD": return new[] { "BTD", "MOBTD" };
                case "LT": return new[] { "LT" };
                case "KNS": return new[] { "KNS_KD", "KNS_KK", "KNS_HD", "KNS_TT" };
                case "CP": return new[] { "CP" };
                default: return new string[0];
            }
        }

        private static bool IsSeqJobEnabled(AccountRuntimeConfig cfg, string code)
        {
            if (cfg == null) return false;
            switch (code)
            {
                case "ATAB": return cfg.AcTac || cfg.AcBa;
                case "KC": return cfg.KyCuoc;
                case "TC": return cfg.TucCau;
                case "QB": return cfg.QBang;
                case "TN": return cfg.TNFullAuto;
                case "CD": return cfg.CheDuoc;
                case "SM": return cfg.QSM;
                case "Q12": return cfg.Q1 || cfg.Q2 || cfg.Q3;
                case "BTD": return cfg.BTD || cfg.MoBTD;
                case "LT": return cfg.LinhThu;
                case "KNS": return cfg.KhoangDuoc || cfg.KhaiKhoang || cfg.HaiDuoc || cfg.TrongTrot;
                case "CP": return cfg.CauPhuc;
                default: return false;
            }
        }

        private static string SeqJobDisplayName(string code)
        {
            switch (code)
            {
                case "ATAB": return "Ác Tặc / Ác Bá";
                case "KC": return "Kỳ Cuộc";
                case "TC": return "Túc Cầu";
                case "QB": return "Q Bang hội";
                case "TN": return "Thương nhân";
                case "CD": return "Chế Dược";
                case "SM": return "Quest Sư Môn";
                case "Q12": return "Q1 / Q2 / Q3 Tô Châu";
                case "BTD": return "Tàng Bảo Đồ / Mở BTĐ";
                case "LT": return "Linh Thú";
                case "KNS": return "[Nền] Kỹ năng sống";
                case "CP": return "[Nền] Cầu Phúc";
                default: return code ?? string.Empty;
            }
        }

        internal static string GetSeqJobStatus(string code, bool anyChecked, string curCode, IDictionary<string, string> stopReasons)
        {
            if (anyChecked)
                return string.Equals(curCode, code, StringComparison.Ordinal) ? "Đang làm" : "Chờ";
            if (stopReasons != null)
            {
                string[] subKeys = SeqSubKeysForJob(code);
                bool hasAnyStop = false;
                string firstErr = null;
                for (int i = 0; i < subKeys.Length; i++)
                {
                    string why;
                    if (stopReasons.TryGetValue(subKeys[i], out why) && !string.IsNullOrEmpty(why))
                    {
                        hasAnyStop = true;
                        if (firstErr == null && ShouldReportModuleStop(why))
                            firstErr = why;
                    }
                }
                if (firstErr != null) return "Lỗi: " + firstErr;
                if (hasAnyStop) return "Xong";
            }
            return "Không tích";
        }

        internal static bool UpdateSeqTnThieuIdState(bool seqOn, bool tnEnabled, string status, DateTime now, ref DateTime since, double timeoutSeconds)
        {
            if (!seqOn || !tnEnabled)
            {
                since = DateTime.MinValue;
                return false;
            }
            if (string.IsNullOrEmpty(status)) return false;
            if (!string.Equals(status, "TN_THIEU_ID", StringComparison.Ordinal))
            {
                since = DateTime.MinValue;
                return false;
            }
            if (since == DateTime.MinValue || now < since)
            {
                since = now;
                return false;
            }
            if ((now - since).TotalSeconds >= timeoutSeconds)
            {
                since = DateTime.MinValue;
                return true;
            }
            return false;
        }

        internal static bool UpdateSeqDeathPauseState(bool seqOn, bool deadConfirmed, bool isDead, ref bool pausedForDeath)
        {
            if (!isDead)
            {
                pausedForDeath = false;
                return false;
            }
            if (!seqOn || !deadConfirmed || pausedForDeath) return false;
            pausedForDeath = true;
            return true;
        }

        internal static bool UpdateSeqWaitAlarmState(bool seqOn, string status, DateTime now, ref DateTime since, ref string waitStatus, ref bool alarmed, double timeoutSeconds)
        {
            if (!seqOn)
            {
                since = DateTime.MinValue;
                waitStatus = string.Empty;
                alarmed = false;
                return false;
            }
            if (string.IsNullOrEmpty(status)) return false;
            bool isWait = string.Equals(status, "SEQ_CHO_RA_PHO_BAN", StringComparison.Ordinal)
                || string.Equals(status, "SEQ_CHO_NAP_MAP", StringComparison.Ordinal);
            if (!isWait)
            {
                since = DateTime.MinValue;
                waitStatus = string.Empty;
                alarmed = false;
                return false;
            }
            if (since == DateTime.MinValue || now < since || !string.Equals(waitStatus, status, StringComparison.Ordinal))
            {
                since = now;
                waitStatus = status;
                alarmed = false;
                return false;
            }
            if (!alarmed && (now - since).TotalSeconds >= timeoutSeconds)
            {
                alarmed = true;
                return true;
            }
            return false;
        }

        internal static bool UpdateSeqHetViecTrigger(bool seqOn, bool anyModuleOn, ref bool hadAnyModule)
        {
            if (!seqOn)
            {
                hadAnyModule = anyModuleOn;
                return false;
            }
            bool fire = hadAnyModule && !anyModuleOn;
            hadAnyModule = anyModuleOn;
            return fire;
        }

        private void PauseAccountForSeqDeath(AccountContext acc)
        {
            if (acc == null) return;
            acc.IsAutoEnabled = false;
            StopFightIfNeeded(acc);
            var row = FindRow(acc.Pid);
            if (row != null && row.Checked)
            {
                _suppressPauseLog = true;
                try { row.Checked = false; } finally { _suppressPauseLog = false; }
            }
            AppendLog("[" + acc.CharName + "] Chạy tuần tự: nhân vật đã chết, tạm dừng auto (giữ các việc còn lại) — hãy hồi sinh rồi bật lại bằng tay.");
        }

        private void ShowSeqOrderForm()
        {
            if (_seqOrderForm != null && !_seqOrderForm.IsDisposed)
            {
                if (_seqOrderForm.WindowState == FormWindowState.Minimized)
                    _seqOrderForm.WindowState = FormWindowState.Normal;
                _seqOrderForm.BringToFront();
                _seqOrderForm.Activate();
                if (_seqOrderRefresh != null) _seqOrderRefresh();
                return;
            }

            var dlg = new Form
            {
                Text = "Thứ tự chạy tuần tự",
                ClientSize = new Size(460, 390),
                FormBorderStyle = FormBorderStyle.FixedDialog,
                MaximizeBox = false,
                MinimizeBox = false,
                StartPosition = FormStartPosition.CenterParent,
                ShowInTaskbar = false,
                Font = Font,
                Icon = Icon
            };

            var lblChar = new Label
            {
                Location = new Point(10, 8),
                Size = new Size(440, 18),
                Font = new Font("Tahoma", 8.25f, FontStyle.Bold),
                ForeColor = Color.DarkBlue
            };

            var lv = new ListView
            {
                Location = new Point(10, 30),
                Size = new Size(440, 272),
                View = View.Details,
                FullRowSelect = true,
                MultiSelect = false,
                HideSelection = false,
                GridLines = true
            };
            lv.Columns.Add("STT", 38);
            lv.Columns.Add("Nhiệm vụ", 164);
            lv.Columns.Add("Trạng thái", 214);

            var lblNote = new Label
            {
                Location = new Point(10, 308),
                Size = new Size(440, 32),
                ForeColor = Color.DimGray,
                Text = "Việc nền (Kỹ năng sống, Cầu Phúc) luôn ở dưới, không kéo lên trên việc thường.\r\nChỉ việc nền đầu tiên đang bật được chạy khi hết việc thường."
            };

            var btnUp = new Button { Text = "Lên", Location = new Point(10, 350), Size = new Size(76, 26), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 240, 255) };
            var btnDown = new Button { Text = "Xuống", Location = new Point(92, 350), Size = new Size(76, 26), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(225, 240, 255) };
            var btnDefault = new Button { Text = "Mặc định", Location = new Point(174, 350), Size = new Size(88, 26), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 243, 205) };
            var btnClose = new Button { Text = "Đóng", Location = new Point(374, 350), Size = new Size(76, 26), FlatStyle = FlatStyle.Flat };
            btnClose.Click += (s, e) => dlg.Close();

            Action<string> setOrderForActive = newOrder =>
            {
                var acc = ActiveAccount;
                string key;
                if (acc == null || _txtSeqOrder == null || !_controlKeys.TryGetValue(_txtSeqOrder, out key)) return;
                acc.Settings[key] = newOrder;
                acc.LastModuleCfg = string.Empty;
                _settingsDirty = true;
                bool old = _suppressUiSync;
                _suppressUiSync = true;
                try { _txtSeqOrder.Text = newOrder; } finally { _suppressUiSync = old; }
            };

            Action refresh = () =>
            {
                if (dlg.IsDisposed) return;
                string selCode = lv.SelectedItems.Count > 0 ? (lv.SelectedItems[0].Tag as string) : null;
                var acc = ActiveAccount;
                if (acc == null)
                {
                    lblChar.Text = "Nhân vật: (chưa chọn)";
                    btnUp.Enabled = false;
                    btnDown.Enabled = false;
                    btnDefault.Enabled = false;
                    lv.BeginUpdate();
                    lv.Items.Clear();
                    var defOrd = SeqOrderList(string.Empty);
                    for (int i = 0; i < defOrd.Count; i++)
                    {
                        string code = defOrd[i];
                        var it = new ListViewItem((i + 1).ToString());
                        it.SubItems.Add(SeqJobDisplayName(code));
                        it.SubItems.Add("Không tích");
                        it.Tag = code;
                        if (IsSeqBgJob(code)) it.BackColor = Color.FromArgb(242, 246, 252);
                        lv.Items.Add(it);
                    }
                    lv.EndUpdate();
                    return;
                }

                var cfg = ReadConfigForAccount(acc);
                lblChar.Text = string.Format("Nhân vật: {0}  (Chạy tuần tự: {1})", acc.CharName, cfg.SeqOn ? "BẬT" : "TẮT");
                btnUp.Enabled = true;
                btnDown.Enabled = true;
                btnDefault.Enabled = true;

                string curCode = null;
                if (cfg.SeqOn && acc.LuaBootstrapped && acc.Mem != null && acc.Mem.IsCoreInjected())
                {
                    try
                    {
                        string r = acc.Mem.QueryLua("__KL3D_OUT = (KL3DAuto and KL3DAuto.Seq and KL3DAuto.Seq.cur) or ''");
                        if (!string.IsNullOrEmpty(r)) curCode = r.Trim();
                    }
                    catch { }
                }

                var order = SeqOrderList(cfg.SeqOrder);
                lv.BeginUpdate();
                lv.Items.Clear();
                ListViewItem toSelect = null;
                for (int i = 0; i < order.Count; i++)
                {
                    string code = order[i];
                    string st = GetSeqJobStatus(code, IsSeqJobEnabled(cfg, code), curCode, acc.SeqStopReasons);
                    var it = new ListViewItem((i + 1).ToString());
                    it.SubItems.Add(SeqJobDisplayName(code));
                    it.SubItems.Add(st);
                    it.Tag = code;
                    if (IsSeqBgJob(code)) it.BackColor = Color.FromArgb(242, 246, 252);
                    if (st == "Đang làm") it.ForeColor = Color.DarkGreen;
                    else if (st.StartsWith("Lỗi:", StringComparison.Ordinal)) it.ForeColor = Color.DarkRed;
                    else if (st == "Không tích") it.ForeColor = Color.Gray;
                    lv.Items.Add(it);
                    if (selCode != null && string.Equals(code, selCode, StringComparison.Ordinal))
                        toSelect = it;
                }
                if (toSelect != null)
                {
                    toSelect.Selected = true;
                    toSelect.Focused = true;
                }
                lv.EndUpdate();
            };

            Action<int> moveSel = dir =>
            {
                var acc = ActiveAccount;
                if (acc == null || lv.SelectedItems.Count == 0) return;
                string code = lv.SelectedItems[0].Tag as string;
                if (string.IsNullOrEmpty(code)) return;
                var cfg = ReadConfigForAccount(acc);
                string nextOrd = SeqMove(cfg.SeqOrder, code, dir);
                if (!string.Equals(nextOrd, string.Join(",", SeqOrderList(cfg.SeqOrder).ToArray()), StringComparison.Ordinal))
                {
                    setOrderForActive(nextOrd);
                    refresh();
                }
            };

            btnUp.Click += (s, e) => moveSel(-1);
            btnDown.Click += (s, e) => moveSel(+1);
            btnDefault.Click += (s, e) =>
            {
                setOrderForActive(string.Join(",", SeqDefaultOrder));
                refresh();
            };

            var tmr = new Timer { Interval = 1000 };
            tmr.Tick += (s, e) => refresh();
            dlg.FormClosed += (s, e) =>
            {
                tmr.Stop();
                tmr.Dispose();
                if (_seqOrderForm == dlg)
                {
                    _seqOrderForm = null;
                    _seqOrderRefresh = null;
                }
            };

            dlg.Controls.AddRange(new Control[] { lblChar, lv, lblNote, btnUp, btnDown, btnDefault, btnClose });
            dlg.CancelButton = btnClose;
            _seqOrderForm = dlg;
            _seqOrderRefresh = refresh;
            refresh();
            tmr.Start();
            dlg.Show(this);
        }

        private void CheckRetryWaitAlarm(AccountContext acc, AccountRuntimeConfig cfg, string status)
        {
            if (acc == null) return;
            bool qbOn = cfg != null && cfg.QBang;
            if (UpdateRetryWaitAlarmState(qbOn, status, "QB", ref acc.RetryWaitLastQB, ref acc.RetryWaitAlarmedQB))
                RaiseAlarm(acc, cfg, string.Format("Q bang hội thử lại nhiều lần (lần {0}), đang chờ thử lại", acc.RetryWaitLastQB));
            bool smOn = cfg != null && cfg.QSM;
            if (UpdateRetryWaitAlarmState(smOn, status, "SM", ref acc.RetryWaitLastSM, ref acc.RetryWaitAlarmedSM))
                RaiseAlarm(acc, cfg, string.Format("Quest Sư Môn thử lại nhiều lần (lần {0}), đang chờ thử lại", acc.RetryWaitLastSM));
        }

        private void BuildAlarmPanel()
        {
            _pnlAlarms = new Panel
            {
                Location = new Point(4, 628),
                Size = new Size(434, 24),
                BackColor = Color.FromArgb(255, 236, 236),
                BorderStyle = BorderStyle.FixedSingle,
                AutoScroll = true,
                Visible = false
            };
            Controls.Add(_pnlAlarms);
        }

        private void AddAlarmRow(int pid, string charName, string reason)
        {
            if (_pnlAlarms == null) return;
            while (_pnlAlarms.Controls.Count >= 20)
            {
                var oldest = _pnlAlarms.Controls[0];
                _pnlAlarms.Controls.RemoveAt(0);
                oldest.Dispose();
            }
            string timeStr = DateTime.Now.ToString("HH:mm:ss");
            string fullText = string.Format("[{0}] {1}: {2}", timeStr, charName, reason);

            var row = new Panel
            {
                Height = 20,
                Width = 412,
                BackColor = Color.FromArgb(255, 224, 224),
                Margin = new Padding(0),
                Cursor = Cursors.Hand
            };
            var lbl = new Label
            {
                Text = fullText,
                Location = new Point(4, 2),
                Size = new Size(386, 16),
                AutoEllipsis = true,
                ForeColor = Color.DarkRed,
                Font = new Font("Tahoma", 7.75f, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            var btnX = new Button
            {
                Text = "x",
                Location = new Point(392, 1),
                Size = new Size(18, 18),
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.FromArgb(240, 180, 180),
                ForeColor = Color.DarkRed,
                Font = new Font("Tahoma", 7f, FontStyle.Bold),
                Padding = Padding.Empty,
                TabStop = false
            };
            btnX.FlatAppearance.BorderSize = 0;
            _toolTip.SetToolTip(lbl, fullText + "\n(Bấm vào dòng để chọn nhân vật này)");
            _toolTip.SetToolTip(btnX, "Xoá dòng báo động này");

            EventHandler pickChar = (s, e) => SelectAccountForAlarm(pid, charName);
            row.Click += pickChar;
            lbl.Click += pickChar;
            btnX.Click += (s, e) =>
            {
                _pnlAlarms.Controls.Remove(row);
                row.Dispose();
                RelayoutAlarmRows();
                RelayoutForm();
            };

            row.Controls.Add(lbl);
            row.Controls.Add(btnX);
            _pnlAlarms.Controls.Add(row);
            RelayoutAlarmRows();
            RelayoutForm();
            try { _pnlAlarms.ScrollControlIntoView(row); } catch { }
        }

        private void RelayoutAlarmRows()
        {
            if (_pnlAlarms == null) return;
            int scrollY = _pnlAlarms.AutoScrollPosition.Y;
            int y = 2;
            for (int i = 0; i < _pnlAlarms.Controls.Count; i++)
            {
                var c = _pnlAlarms.Controls[i];
                c.Location = new Point(2, y + scrollY);
                y += 22;
            }
        }

        private void SelectAccountForAlarm(int pid, string charName)
        {
            if (_lvChars == null) return;
            ListViewItem target = FindRow(pid);
            if (target == null && !string.IsNullOrEmpty(charName))
            {
                foreach (ListViewItem it in _lvChars.Items)
                    if (string.Equals(it.Text, charName, StringComparison.OrdinalIgnoreCase)) { target = it; break; }
            }
            if (target == null || !(target.Tag is int)) return;
            _suppressPauseLog = true;
            try
            {
                foreach (ListViewItem it in _lvChars.Items) it.Selected = (it == target);
                target.Focused = true;
                target.EnsureVisible();
            }
            finally { _suppressPauseLog = false; }
            SwitchSelectedAccount((int)target.Tag);
        }

        private static string AlarmCharName(AccountContext acc)
        {
            if (acc == null) return "(NV)";
            if (!string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("(")) return acc.CharName;
            if (!string.IsNullOrEmpty(acc.ProfileCharName)) return acc.ProfileCharName;
            return !string.IsNullOrEmpty(acc.CharName) ? acc.CharName : ("PID " + acc.Pid);
        }

        private void RaiseAlarm(AccountContext acc, AccountRuntimeConfig cfg, string reason)
        {
            string name = AlarmCharName(acc);
            AppendLog(string.Format("[BÁO ĐỘNG][{0}] {1}", name, reason));
            AddAlarmRow(acc != null ? acc.Pid : 0, name, reason);
            if (cfg != null && !cfg.AlarmMute)
            {
                DateTime now = DateTime.Now;
                if (acc == null || acc.LastAlarmSoundAt == DateTime.MinValue || (now - acc.LastAlarmSoundAt).TotalSeconds >= 30.0)
                {
                    if (acc != null) acc.LastAlarmSoundAt = now;
                    try { System.Media.SystemSounds.Exclamation.Play(); } catch { }
                }
            }
        }

        private void NotifyDisconnected(AccountContext acc, AccountRuntimeConfig cfg, bool gameConChay)
        {
            if (acc == null) return;
            acc.WasInGame = false;
            acc.IdleExitRequestedAt = DateTime.MinValue;
            ResetIdleTrack(acc);
            ResetIdleLogTrack(acc);
            if (acc.DisconnectAlarmed) return;
            acc.DisconnectAlarmed = true;
            if (acc.ManualExitAt != 0 && (uint)unchecked(Environment.TickCount - acc.ManualExitAt) < 180000u)
            {
                AppendLog(string.Format("[Menu][{0}] đang thoát theo lệnh, bỏ qua báo mất kết nối", AlarmCharName(acc)));
                return;
            }
            if (gameConChay)
                ReportError("MAT_KET_NOI", acc, cfg, "Mất kết nối máy chủ (game còn chạy)");
            if (cfg != null && cfg.AlarmOn && cfg.AlarmDisconnect)
                RaiseAlarm(acc, cfg, "MẤT KẾT NỐI");
        }

        private void GLoginOnDisconnected(int pid, string profileName, bool alive)
        {
            if (!alive) return;   // trường hợp game tắt hẳn đã được TickCore xử lý lúc gỡ PID
            var acc = GetAccountByPid(pid);
            if (acc == null || acc.DisconnectAlarmed) return;
            var cfg = ReadConfigForAccount(acc);
            NotifyDisconnected(acc, cfg, true);
        }

        // FIX-27 F2.4: Báo động khi L-Login dừng vì chờ Launcher cập nhật quá hạn.
        private void GLoginOnAlarm(int pid, string profileName, string reason)
        {
            if (IsDisposed || Disposing) return;
            string name = !string.IsNullOrEmpty(profileName) ? profileName : ("PID " + pid);
            AppendLog(string.Format("[BÁO ĐỘNG][{0}] {1}", name, reason));
            AddAlarmRow(pid, name, reason);
            try { System.Media.SystemSounds.Exclamation.Play(); } catch { }
        }

        private void CheckDeathAlarm(AccountContext acc, AccountRuntimeConfig cfg)
        {
            if (acc == null) return;
            if (!acc.IsDead)
            {
                acc.DeathAlarmed = false;
                return;
            }
            if (acc.DeathAlarmed) return;
            acc.DeathAlarmed = true;
            string mapName = !string.IsNullOrEmpty(acc.LastSceneName) ? acc.LastSceneName : ("map " + acc.LastSceneId);
            ReportError("TU_VONG", acc, cfg, string.Format("Tử vong tại {0} ({1},{2})", mapName, acc.LastPosX, acc.LastPosY));
            if (cfg != null && cfg.AlarmOn && cfg.AlarmDead)
            {
                RaiseAlarm(acc, cfg, string.Format("TỬ VONG tại {0} ({1},{2})", mapName, acc.LastPosX, acc.LastPosY));
            }
        }

        private static void ResetIdleTrack(AccountContext acc)
        {
            if (acc == null) return;
            acc.Idle.Reset();
        }

        private static void ResetIdleLogTrack(AccountContext acc)
        {
            if (acc == null) return;
            acc.IdleLogSince = DateTime.MinValue;
            acc.IdleLogSig = string.Empty;
            acc.IdleLogged = false;
        }

        private void CheckIdleReport(AccountContext acc, AccountRuntimeConfig cfg)
        {
            if (acc == null || cfg == null || !acc.IsAutoEnabled || !cfg.AnyModuleOn || acc.IsDead || acc.GhostSince != DateTime.MinValue)
            {
                ResetIdleLogTrack(acc);
                return;
            }
            if (IsIdleWhitelisted(acc.ModuleStatus) || (cfg.DanhTheoKey && (acc.KeyStatus == "KEY_CHO" || acc.KeyStatus == "KEY_XA")))
            {
                ResetIdleLogTrack(acc);
                return;
            }
            string sig = string.Format("{0}|{1}|{2}|{3}", acc.LastSceneId, acc.LastPosX, acc.LastPosY, IdleGuard.NormalizeStatus(acc.ModuleStatus));
            DateTime now = DateTime.Now;
            if (sig != acc.IdleLogSig || acc.IdleLogSince == DateTime.MinValue)
            {
                acc.IdleLogSig = sig;
                acc.IdleLogSince = now;
                acc.IdleLogged = false;
                return;
            }
            if (acc.IdleLogged) return;
            int idleMin = Math.Max(3, Math.Min(60, cfg.AlarmIdleMin));
            if ((now - acc.IdleLogSince).TotalMinutes < idleMin) return;

            acc.IdleLogged = true;
            string mapName = !string.IsNullOrEmpty(acc.LastSceneName) ? acc.LastSceneName : ("map " + acc.LastSceneId);
            string st = string.IsNullOrEmpty(acc.ModuleStatus) ? "(trống)" : acc.ModuleStatus;
            string reason = string.Format("ĐỨNG IM {0} phút tại {1} ({2},{3}), trạng thái {4}", idleMin, mapName, acc.LastPosX, acc.LastPosY, st);
            ReportError("DUNG_IM", acc, cfg, reason);
        }

        private void CheckIdleAlarm(AccountContext acc, AccountRuntimeConfig cfg)
        {
            if (acc == null || cfg == null || !acc.IsAutoEnabled || !cfg.AnyModuleOn || acc.IsDead || acc.GhostSince != DateTime.MinValue || !cfg.AlarmOn || !cfg.AlarmIdle)
            {
                ResetIdleTrack(acc);
                return;
            }
            bool waiting = IsIdleWhitelisted(acc.ModuleStatus) || (cfg.DanhTheoKey && (acc.KeyStatus == "KEY_CHO" || acc.KeyStatus == "KEY_XA"));
            int idleMin = Math.Max(3, Math.Min(60, cfg.AlarmIdleMin));
            IdleGuard guard = acc.Idle;
            IdleStep step = guard.Update(DateTime.Now, acc.LastSceneId, acc.LastPosX, acc.LastPosY, acc.ModuleStatus, waiting, idleMin);
            if (step == IdleStep.None) return;

            string mapName = !string.IsNullOrEmpty(acc.LastSceneName) ? acc.LastSceneName : ("map " + acc.LastSceneId);
            string st = string.IsNullOrEmpty(acc.ModuleStatus) ? "(trống)" : acc.ModuleStatus;
            if (step == IdleStep.Unstick)
            {
                if (guard.FirstOfEpisode)
                {
                    string reason = string.Format("ĐỨNG IM {0} phút tại {1} ({2},{3}), trạng thái {4}", idleMin, mapName, acc.LastPosX, acc.LastPosY, st);
                    RaiseAlarm(acc, cfg, reason);
                }
                string viec = string.Empty;
                string kq = "chưa nạp Lua";
                if (acc.LuaBootstrapped && acc.Mem != null && acc.Mem.IsCoreInjected())
                {
                    try
                    {
                        string raw = acc.Mem.QueryLua(string.Format("if KL3DAuto and KL3DAuto.TuGo then KL3DAuto.TuGo({0}) else __KL3D_OUT = '|NO_TUGO' end", NowMs()));
                        if (string.IsNullOrEmpty(raw))
                        {
                            kq = "không có kết quả";
                        }
                        else
                        {
                            int sep = raw.IndexOf('|');
                            if (sep >= 0)
                            {
                                viec = raw.Substring(0, sep);
                                kq = raw.Substring(sep + 1);
                            }
                            else
                            {
                                kq = raw;
                            }
                        }
                    }
                    catch (Exception ex)
                    {
                        kq = "lỗi: " + ex.Message;
                    }
                }
                AppendLog(string.Format("[Đứng im][{0}] tự gỡ lần {1}/3: {2} - {3}, trạng thái {4}, ({5},{6})",
                    AlarmCharName(acc), guard.Count, string.IsNullOrEmpty(viec) ? "(không rõ)" : viec, kq, st, acc.LastPosX, acc.LastPosY));
                return;
            }

            string actReason = string.Format("ĐỨNG IM {0} phút tại {1} ({2},{3}), trạng thái {4} (đã tự gỡ 3 lần không được)", idleMin, mapName, acc.LastPosX, acc.LastPosY, st);
            RaiseAlarm(acc, cfg, actReason);
            HandleIdleAction(acc, cfg);
        }

        // QB-21: Xác định danh sách khoá ô cần bỏ tích khi đứng im (ưu tiên mã KL3DAuto.ViecDangChay(), sau đó tiền tố trạng thái).
        internal static List<string> IdleStopKeys(
            string code,
            string status,
            bool acTacOn = true,
            bool acBaOn = true,
            bool q1On = true,
            bool q2On = true,
            bool q3On = true,
            bool btdOn = true,
            bool moBtdOn = true,
            bool khoangDuocOn = true,
            bool khaiKhoangOn = true,
            bool haiDuocOn = true,
            bool trongTrotOn = true)
        {
            var res = new List<string>();
            string c = (code ?? string.Empty).Trim();
            string s = (status ?? string.Empty).Trim();

            if (c.Length > 0)
            {
                if (c == "QB" || c == "TN" || c == "SM" || c == "KC" || c == "TC" || c == "LT" || c == "CP" || c == "CD")
                {
                    res.Add(c);
                    return res;
                }
                if (c == "ATAB")
                {
                    if (s.StartsWith("ATAB_AT", StringComparison.Ordinal)) { res.Add("AT"); return res; }
                    if (s.StartsWith("ATAB_AB", StringComparison.Ordinal)) { res.Add("AB"); return res; }
                    if (acTacOn) res.Add("AT");
                    if (acBaOn) res.Add("AB");
                    return res;
                }
                if (c == "Q12")
                {
                    if (s.StartsWith("Q12_Q1", StringComparison.Ordinal)) { res.Add("Q1"); return res; }
                    if (s.StartsWith("Q12_Q2", StringComparison.Ordinal)) { res.Add("Q2"); return res; }
                    if (s.StartsWith("Q12_Q3", StringComparison.Ordinal)) { res.Add("Q3"); return res; }
                    if (q1On) res.Add("Q1");
                    if (q2On) res.Add("Q2");
                    if (q3On) res.Add("Q3");
                    return res;
                }
                if (c == "BTD")
                {
                    if (btdOn) res.Add("BTD");
                    if (moBtdOn) res.Add("MOBTD");
                    return res;
                }
                if (c == "KNS")
                {
                    if (s.StartsWith("TT_", StringComparison.Ordinal) && s.IndexOf("+KNS_", StringComparison.Ordinal) < 0)
                    {
                        res.Add("KNS_TT");
                        return res;
                    }
                    if (s.StartsWith("KNS_", StringComparison.Ordinal) || s.IndexOf("+KNS_", StringComparison.Ordinal) >= 0)
                    {
                        if (khoangDuocOn) res.Add("KNS_KD");
                        if (khaiKhoangOn) res.Add("KNS_KK");
                        if (haiDuocOn) res.Add("KNS_HD");
                        return res;
                    }
                    if (khoangDuocOn) res.Add("KNS_KD");
                    if (khaiKhoangOn) res.Add("KNS_KK");
                    if (haiDuocOn) res.Add("KNS_HD");
                    if (trongTrotOn) res.Add("KNS_TT");
                    return res;
                }
                return res;
            }

            if (s.Length == 0) return res;
            if (s.StartsWith("QB_", StringComparison.Ordinal)) { res.Add("QB"); return res; }
            if (s.StartsWith("TN_", StringComparison.Ordinal)) { res.Add("TN"); return res; }
            if (s.StartsWith("SM_", StringComparison.Ordinal)) { res.Add("SM"); return res; }
            if (s.StartsWith("KC_", StringComparison.Ordinal)) { res.Add("KC"); return res; }
            if (s.StartsWith("TC_", StringComparison.Ordinal)) { res.Add("TC"); return res; }
            if (s.StartsWith("ATAB_AT", StringComparison.Ordinal)) { res.Add("AT"); return res; }
            if (s.StartsWith("ATAB_AB", StringComparison.Ordinal)) { res.Add("AB"); return res; }
            if (s.StartsWith("ATAB_", StringComparison.Ordinal))
            {
                if (acTacOn) res.Add("AT");
                if (acBaOn) res.Add("AB");
                return res;
            }
            if (s.StartsWith("LT_", StringComparison.Ordinal)) { res.Add("LT"); return res; }
            if (s.StartsWith("CP_", StringComparison.Ordinal)) { res.Add("CP"); return res; }
            if (s.StartsWith("BTD_", StringComparison.Ordinal) || s.StartsWith("SORT_", StringComparison.Ordinal))
            {
                if (btdOn) res.Add("BTD");
                if (moBtdOn) res.Add("MOBTD");
                return res;
            }
            if (s.StartsWith("Q12_Q1", StringComparison.Ordinal)) { res.Add("Q1"); return res; }
            if (s.StartsWith("Q12_Q2", StringComparison.Ordinal)) { res.Add("Q2"); return res; }
            if (s.StartsWith("Q12_Q3", StringComparison.Ordinal)) { res.Add("Q3"); return res; }
            if (s.StartsWith("Q12_", StringComparison.Ordinal))
            {
                if (q1On) res.Add("Q1");
                if (q2On) res.Add("Q2");
                if (q3On) res.Add("Q3");
                return res;
            }
            if (s.StartsWith("CD_", StringComparison.Ordinal)) { res.Add("CD"); return res; }
            if (s.StartsWith("KNS_", StringComparison.Ordinal) || s.IndexOf("+KNS_", StringComparison.Ordinal) >= 0)
            {
                if (khoangDuocOn) res.Add("KNS_KD");
                if (khaiKhoangOn) res.Add("KNS_KK");
                if (haiDuocOn) res.Add("KNS_HD");
                return res;
            }
            if (s.StartsWith("TT_", StringComparison.Ordinal)) { res.Add("KNS_TT"); return res; }
            return res;
        }

        private void StopStuckModuleForIdle(AccountContext acc, AccountRuntimeConfig cfg, string why)
        {
            if (acc == null || cfg == null) return;
            string code = string.Empty;
            if (acc.LuaBootstrapped && acc.Mem != null && acc.Mem.IsCoreInjected())
            {
                try
                {
                    code = acc.Mem.QueryLua("if KL3DAuto and KL3DAuto.ViecDangChay then KL3DAuto.ViecDangChay() else __KL3D_OUT = '' end") ?? string.Empty;
                }
                catch { code = string.Empty; }
            }
            List<string> keys = IdleStopKeys(code, acc.ModuleStatus,
                cfg.AcTac, cfg.AcBa, cfg.Q1, cfg.Q2, cfg.Q3,
                cfg.BTD, cfg.MoBTD, cfg.KhoangDuoc, cfg.KhaiKhoang, cfg.HaiDuoc, cfg.TrongTrot);
            if (keys.Count == 0)
            {
                StopActiveModulesForIdle(acc, cfg, why, null);
                return;
            }
            if (keys.Contains("TN") && acc.LuaBootstrapped && acc.Mem != null && acc.Mem.IsCoreInjected())
            {
                bool camPhieu = false;
                try
                {
                    string r = acc.Mem.QueryLua(string.Format("if ModThuongNhan and ModThuongNhan.DangCamPhieu then __KL3D_OUT = ModThuongNhan.DangCamPhieu({0}) and '1' or '0' else __KL3D_OUT = '0' end", NowMs()));
                    camPhieu = (r == "1");
                }
                catch { camPhieu = false; }
                if (camPhieu)
                {
                    AppendLog(string.Format("[Đứng im][{0}] Thương nhân đang cầm ngân phiếu -> dừng tất cả module.", AlarmCharName(acc)));
                    StopActiveModulesForIdle(acc, cfg, why, null);
                    return;
                }
            }
            StopActiveModulesForIdle(acc, cfg, why, keys);
        }

        private void HandleIdleAction(AccountContext acc, AccountRuntimeConfig cfg)
        {
            if (acc == null || cfg == null || cfg.AlarmIdleAction == 0) return;   // 0 = Chỉ báo
            if (cfg.AlarmIdleAction == 1)
            {
                StopStuckModuleForIdle(acc, cfg, "SAFE_DUNG_IM");
                return;
            }
            // 2 = Thoát game (chỉ chạy khi profile L-Login của cửa sổ này có bật Tự đăng nhập lại)
            bool canRelog = _glogin != null && _glogin.HasAutoRelogForPid(acc.Pid);
            if (!canRelog)
            {
                AppendLog(string.Format("[BÁO ĐỘNG][{0}] Khi đứng im chọn \"Thoát game\" nhưng profile L-Login chưa bật Tự đăng nhập lại -> chuyển sang Dừng module.", AlarmCharName(acc)));
                StopStuckModuleForIdle(acc, cfg, "SAFE_DUNG_IM");
                return;
            }
            string charKey = AlarmCharName(acc);
            DateTime today = DateTime.Today;
            int todayCount = 0;
            KeyValuePair<DateTime, int> exitRec;
            if (_idleExitCount.TryGetValue(charKey, out exitRec) && exitRec.Key == today)
                todayCount = exitRec.Value;
            if (todayCount >= 2)
            {
                const string ketLapMsg = "KẸT LẶP: đã thoát do đứng im 2 lần hôm nay, dừng module";
                ReportError("DUNG_IM", acc, cfg, ketLapMsg);
                RaiseAlarm(acc, cfg, ketLapMsg);
                StopActiveModulesForIdle(acc, cfg, "SAFE_KET_LAP", null);
                return;
            }
            _idleExitCount[charKey] = new KeyValuePair<DateTime, int>(today, todayCount + 1);

            acc.DisconnectAlarmed = true;   // chủ động thoát do đứng im, không báo trùng MẤT KẾT NỐI
            string exitRes = "LOI|chua gan Core";
            bool exitedLua = false;
            if (acc.Mem != null && acc.Mem.IsCoreInjected())
            {
                try
                {
                    string res = acc.Mem.QueryLua("if KL3DUI and KL3DUI.ExitToServer then KL3DUI.ExitToServer() else __KL3D_OUT = 'LOI|chua nap KL3DUI' end");
                    exitRes = string.IsNullOrEmpty(res) ? "LOI|khong co ket qua" : res;
                    exitedLua = exitRes.StartsWith("OK");
                }
                catch (Exception ex)
                {
                    exitRes = "LOI|" + ex.Message;
                }
            }
            AppendLog(string.Format("[BÁO ĐỘNG][{0}] Thoát game do đứng im: {1}", charKey, exitRes));
            if (exitedLua)
            {
                MarkAutoClosed(acc);
                acc.IdleExitRequestedAt = DateTime.Now;
                return;
            }
            try
            {
                using (var p = Process.GetProcessById(acc.Pid))
                {
                    MarkAutoClosed(acc);
                    p.Kill();
                }
                AppendLog(string.Format("[BÁO ĐỘNG][{0}] Thoát game do đứng im: ExitToServer lỗi ({1}), đã đóng tiến trình bằng Process.Kill (PID={2}).", charKey, exitRes, acc.Pid));
            }
            catch (Exception ex)
            {
                acc.DisconnectAlarmed = false;
                AppendLog(string.Format("[BÁO ĐỘNG][{0}] Thoát game thất bại ({1}) -> chuyển sang Dừng module.", charKey, ex.Message));
                StopActiveModulesForIdle(acc, cfg, "SAFE_DUNG_IM", null);
            }
        }

        private void TriggerSortBtd()
        {
            var acc = ActiveAccount;
            if (acc == null || acc.Mem == null)
            {
                AppendLog("[Sắp xếp BTĐ] Chưa chọn nhân vật hoặc chưa kết nối game.");
                return;
            }
            EnsureAutoLuaLoaded(acc);
            if (!acc.LuaBootstrapped)
            {
                AppendLog("[" + acc.CharName + "] Chưa nạp được Lua để sắp xếp BTĐ.");
                return;
            }
            acc.Mem.ExecuteLua("if ModTangBaoDo and ModTangBaoDo.StartSort then ModTangBaoDo.StartSort() end");
            _btdSortPids.Add(acc.Pid);
            AppendLog("[" + acc.CharName + "] Đang sắp xếp BTĐ theo cụm Lạc Dương -> Tô Châu -> Đại Lý...");
        }

        private void StopActiveModulesForIdle(AccountContext acc, AccountRuntimeConfig cfg, string why, List<string> keys = null)
        {
            if (acc == null || cfg == null) return;
            bool stopAll = (keys == null);
            HashSet<string> target = stopAll ? null : new HashSet<string>(keys, StringComparer.Ordinal);
            var stoppedNames = new List<string>();

            if (cfg.QBang && (stopAll || target.Contains("QB")) && StopQBang(acc, why))
                stoppedNames.Add("Q bang hội");
            if (cfg.TNFullAuto && (stopAll || target.Contains("TN")) && StopQuestBox(acc, _cboxTNFullAuto, "ModThuongNhan", "Thương nhân", why))
                stoppedNames.Add("Thương nhân");
            if (cfg.KhoangDuoc && (stopAll || target.Contains("KNS_KD")) && StopQuestBox(acc, _cboxKhoangDuoc, "ModKyNangSong", "Khoáng + Dược", why))
                stoppedNames.Add("Khoáng + Dược");
            if (cfg.KhaiKhoang && (stopAll || target.Contains("KNS_KK")) && StopQuestBox(acc, _cboxKhaiKhoang, "ModKyNangSong", "Khai khoáng", why, "ModKyNangSong.Config.KhaiKhoang = false"))
                stoppedNames.Add("Khai khoáng");
            if (cfg.HaiDuoc && (stopAll || target.Contains("KNS_HD")) && StopQuestBox(acc, _cboxHaiDuoc, "ModKyNangSong", "Hái dược", why, "ModKyNangSong.Config.HaiDuoc = false"))
                stoppedNames.Add("Hái dược");
            if (cfg.TrongTrot && (stopAll || target.Contains("KNS_TT")) && StopQuestBox(acc, _cboxTrongTrot, "ModKyNangSong", "Trồng trọt", why, "ModKyNangSong.Config.TrongTrot = false"))
                stoppedNames.Add("Trồng trọt");
            if (cfg.CheDuoc && (stopAll || target.Contains("CD")) && StopQuestBox(acc, _cboxCheDuoc, "ModCheDuoc", "Chế Dược", why))
                stoppedNames.Add("Chế Dược");
            if (cfg.AcTac && (stopAll || target.Contains("AT")) && StopQuestBox(acc, _cboxAcTac, "ModAcTacAcBa", "Ác Tặc", why, "ModAcTacAcBa.Config.EnabledAcTac = false"))
                stoppedNames.Add("Ác Tặc");
            if (cfg.AcBa && (stopAll || target.Contains("AB")) && StopQuestBox(acc, _cboxAcBa, "ModAcTacAcBa", "Ác Bá", why, "ModAcTacAcBa.Config.EnabledAcBa = false"))
                stoppedNames.Add("Ác Bá");
            if (cfg.QSM && (stopAll || target.Contains("SM")) && StopQuestBox(acc, _cboxQSM, "ModSuMon", "Quest Sư Môn", why))
                stoppedNames.Add("Quest Sư Môn");
            if (cfg.KyCuoc && (stopAll || target.Contains("KC")) && StopQuestBox(acc, _cboxKyCuoc, "ModKyCuoc", "Kỳ Cuộc", why))
                stoppedNames.Add("Kỳ Cuộc");
            if (cfg.TucCau && (stopAll || target.Contains("TC")) && StopQuestBox(acc, _cboxTucCau, "ModTucCau", "Túc Cầu", why))
                stoppedNames.Add("Túc Cầu");
            if (cfg.LinhThu && (stopAll || target.Contains("LT")) && StopQuestBox(acc, _cboxLinhThu, "ModLinhThu", "Linh Thú", why))
                stoppedNames.Add("Linh Thú");
            if (cfg.BTD && (stopAll || target.Contains("BTD")) && StopQuestBox(acc, _cboxBTD, "ModTangBaoDo", "Tàng Bảo Đồ", why))
                stoppedNames.Add("Tàng Bảo Đồ");
            if (cfg.MoBTD && (stopAll || target.Contains("MOBTD")) && StopQuestBox(acc, _cboxMoBTD, "ModTangBaoDo", "Mở Bảo Tàng Đồ", why))
                stoppedNames.Add("Mở Bảo Tàng Đồ");
            if (cfg.CauPhuc && (stopAll || target.Contains("CP")) && StopQuestBox(acc, _cboxCauPhuc, "ModCauPhuc", "Cầu Phúc", why))
                stoppedNames.Add("Cầu Phúc");
            if (cfg.Q1 && (stopAll || target.Contains("Q1")) && StopQuestBox(acc, _cboxQ1, "ModQ12", "Q1 Tô Châu", why, "ModQ12.Config.Q1 = false"))
                stoppedNames.Add("Q1 Tô Châu");
            if (cfg.Q2 && (stopAll || target.Contains("Q2")) && StopQuestBox(acc, _cboxQ2, "ModQ12", "Q2 Tô Châu", why, "ModQ12.Config.Q2 = false"))
                stoppedNames.Add("Q2 Tô Châu");
            if (cfg.Q3 && (stopAll || target.Contains("Q3")) && StopQuestBox(acc, _cboxQ3, "ModQ12", "Q3 Tô Châu", why, "ModQ12.Config.Q3 = false"))
                stoppedNames.Add("Q3 Tô Châu");

            if (!stopAll)
            {
                if (stoppedNames.Count == 0)
                {
                    StopActiveModulesForIdle(acc, cfg, why, null);
                    return;
                }
                AccountRuntimeConfig afterCfg = ReadConfigForAccount(acc);
                if (afterCfg.AnyModuleOn)
                {
                    ResetIdleTrack(acc);
                    AppendLog(string.Format("[Đứng im][{0}] đã bỏ tích {1}, chạy tiếp: {2}.",
                        AlarmCharName(acc), string.Join(", ", stoppedNames.ToArray()), ActiveModules(afterCfg)));
                    return;
                }
            }

            acc.IsAutoEnabled = false;
            StopFightIfNeeded(acc);
            var row = FindRow(acc.Pid);
            if (row != null && row.Checked)
            {
                _suppressPauseLog = true;
                try { row.Checked = false; } finally { _suppressPauseLog = false; }
            }
        }

        private void ShowGLoginForm()
        {
            if (_gloginForm != null && !_gloginForm.IsDisposed) { _gloginForm.Activate(); return; }
            _gloginForm = new LoginProfileManagerForm(_glogin, GLoginGameDir, AppendLog);
            _gloginForm.Show(this);
        }

        // Sandy: vào game bằng G-Login thì chờ Sandy bấm, không tự chạy auto => để dòng ở Tạm dừng.
        private void GLoginPauseRow(int pid)
        {
            var acc = GetAccountByPid(pid);
            if (acc != null) acc.IsAutoEnabled = false;
            var row = FindRow(pid);
            if (row != null && row.Checked) row.Checked = false;
        }

        // SAFE-02 (46d): Tích lại dòng nhân vật để chạy tiếp auto sau khi L-Login tự đăng nhập lại.
        private void GLoginResumeRow(int pid)
        {
            var acc = GetAccountByPid(pid);
            if (acc == null) return;
            acc.IsAutoEnabled = true;
            ResetTempMemory(acc, "bat");
            var row = FindRow(pid);
            if (row != null && !row.Checked)
            {
                _suppressPauseLog = true;
                try { row.Checked = true; } finally { _suppressPauseLog = false; }
            }
        }

        // Thư mục game cho G-Login: ô ở tab Tiện ích; trống thì lấy theo game đang chạy (không tự ghi vào ô).
        private string GLoginGameDir()
        {
            string dir = _txtGameDir != null ? _txtGameDir.Text.Trim() : "";
            if (dir.Length > 0) return dir;
            foreach (var p in Process.GetProcessesByName("KL3DClient"))
            {
                try { return GameRootOf(p.MainModule.FileName); }
                catch { }
                finally { p.Dispose(); }
            }
            return "";
        }

        private static string GameRootOf(string exe)
        {
            string binDir = Path.GetDirectoryName(exe);
            return string.Equals(Path.GetFileName(binDir), "BinRelease", StringComparison.OrdinalIgnoreCase)
                ? Path.GetDirectoryName(binDir) : binDir;
        }

        // Tách phần tham số khỏi CommandLine ("\"C:\...\KL3DClient.exe\" -fl" -> "-fl").
        private static string SplitArgs(string cmd)
        {
            if (string.IsNullOrEmpty(cmd)) return null;
            cmd = cmd.Trim();
            int i;
            if (cmd.StartsWith("\"")) { i = cmd.IndexOf('"', 1); if (i < 0) return ""; i++; }
            else { i = cmd.IndexOf(' '); if (i < 0) return ""; }
            return cmd.Substring(i).Trim();
        }

        // ---- Tiện ích (06/12, theo GAutoFree) ----

        // Mở thêm nhiều game...: hỏi số game + giãn cách, mở lần lượt bằng LaunchGame (cùng thư mục, cùng tham số).
        private Timer _multiLaunchTimer;
        private int _multiLaunchLeft;
        private void LaunchManyGames()
        {
            if (_multiLaunchTimer != null)
            {
                if (MessageBox.Show(this, "Đang mở dở " + _multiLaunchLeft + " game. Dừng mở tiếp?", "Mở thêm nhiều game", MessageBoxButtons.YesNo) == DialogResult.Yes)
                    StopMultiLaunch("Đã dừng mở thêm nhiều game.");
                return;
            }
            using (var f = new Form { Text = "Mở thêm nhiều game", FormBorderStyle = FormBorderStyle.FixedDialog, MaximizeBox = false, MinimizeBox = false,
                                      StartPosition = FormStartPosition.CenterParent, ClientSize = new Size(250, 100), ShowInTaskbar = false, Font = Font })
            {
                f.Controls.Add(new Label { Text = "Số game:", Location = new Point(10, 12), AutoSize = true });
                var nCount = new NumericUpDown { Location = new Point(130, 10), Width = 60, Minimum = 1, Maximum = 10, Value = 2 };
                f.Controls.Add(nCount);
                f.Controls.Add(new Label { Text = "Cách nhau (giây):", Location = new Point(10, 40), AutoSize = true });
                var nGap = new NumericUpDown { Location = new Point(130, 38), Width = 60, Minimum = 5, Maximum = 120, Value = 20 };
                f.Controls.Add(nGap);
                var ok = new Button { Text = "Mở", Location = new Point(90, 68), Size = new Size(70, 24), DialogResult = DialogResult.OK };
                var cancel = new Button { Text = "Huỷ", Location = new Point(166, 68), Size = new Size(70, 24), DialogResult = DialogResult.Cancel };
                f.Controls.Add(ok); f.Controls.Add(cancel);
                f.AcceptButton = ok; f.CancelButton = cancel;
                if (f.ShowDialog(this) != DialogResult.OK) return;
                _multiLaunchLeft = (int)nCount.Value;
                if (LaunchGame() <= 0) { _multiLaunchLeft = 0; return; }
                _multiLaunchLeft--;
                if (_multiLaunchLeft <= 0) return;
                _multiLaunchTimer = new Timer { Interval = (int)nGap.Value * 1000 };
                _multiLaunchTimer.Tick += (s, e) =>
                {
                    if (LaunchGame() <= 0) { StopMultiLaunch("Mở thêm nhiều game: dừng vì mở game lỗi."); return; }
                    if (--_multiLaunchLeft <= 0) StopMultiLaunch("Mở thêm nhiều game: xong.");
                };
                _multiLaunchTimer.Start();
                AppendLog("Mở thêm nhiều game: còn " + _multiLaunchLeft + " game, cách nhau " + nGap.Value + " giây.");
            }
        }

        private void StopMultiLaunch(string msg)
        {
            if (_multiLaunchTimer != null) { _multiLaunchTimer.Stop(); _multiLaunchTimer.Dispose(); _multiLaunchTimer = null; }
            _multiLaunchLeft = 0;
            AppendLog(msg);
        }

        // OFF-01: lệnh tắt máy thật (chỉ gán trong hàm dựng chạy thật, ép đóng phần mềm khác).
        private static void RunRealShutdown()
        {
            Process.Start(new ProcessStartInfo("shutdown.exe", "/s /f /t 0") { CreateNoWindow = true, UseShellExecute = false });
        }

        private string ShutdownReasonText()
        {
            return _shutdownGuard.BySchedule ? "Tới giờ hẹn tắt máy." : "Đã thoát hết game.";
        }

        private void UpdateShutdownCountdownText()
        {
            if (_shutdownLabel == null || _shutdownLabel.IsDisposed) return;
            _shutdownLabel.Text = ShutdownReasonText()
                + "\r\nMáy sẽ tắt sau " + _shutdownGuard.Left + " giây."
                + "\r\nPhần mềm khác sẽ bị đóng, file chưa lưu sẽ mất.";
        }

        private void StopShutdownTimer()
        {
            if (_shutdownTimer != null)
            {
                _shutdownTimer.Stop();
                _shutdownTimer.Dispose();
                _shutdownTimer = null;
            }
        }

        private void CloseShutdownFormProgrammatic()
        {
            StopShutdownTimer();
            var f = _shutdownForm;
            if (f != null && !f.IsDisposed)
            {
                _shutdownProgrammaticClose = true;
                try { f.Close(); }
                finally { _shutdownProgrammaticClose = false; }
            }
            _shutdownForm = null;
            _shutdownLabel = null;
        }

        // OFF-01: bảng đếm ngược 60 giây, không owner, TopMost, có trên taskbar, chỉ 1 bảng tại một thời điểm.
        internal void ShowShutdownCountdown()
        {
            if (_shutdownForm != null && !_shutdownForm.IsDisposed)
            {
                UpdateShutdownCountdownText();
                return;
            }
            AppendLog(ShutdownReasonText() + " Tắt máy sau " + _shutdownGuard.Left + " giây (bấm Huỷ để thôi).");

            var f = new Form
            {
                Text = "Tắt máy",
                FormBorderStyle = FormBorderStyle.FixedDialog,
                MaximizeBox = false,
                MinimizeBox = false,
                StartPosition = FormStartPosition.CenterScreen,
                ClientSize = new Size(340, 118),
                TopMost = true,
                ShowInTaskbar = true,
                Icon = Icon,
                Font = Font
            };
            var lbl = new Label { Location = new Point(14, 12), Size = new Size(312, 60) };
            var bCancel = new Button { Text = "Huỷ tắt máy", Location = new Point(115, 80), Size = new Size(110, 26) };
            f.Controls.Add(lbl);
            f.Controls.Add(bCancel);
            f.CancelButton = bCancel;

            _shutdownForm = f;
            _shutdownLabel = lbl;
            UpdateShutdownCountdownText();

            bCancel.Click += (s, e) => f.Close();
            f.FormClosed += (s, e) =>
            {
                StopShutdownTimer();
                if (_shutdownForm == f)
                {
                    _shutdownForm = null;
                    _shutdownLabel = null;
                }
                if (!_shutdownProgrammaticClose)
                {
                    _shutdownGuard.UserCancel();
                    if (_mShutdownWhenNoGame != null && _mShutdownWhenNoGame.Checked)
                        _mShutdownWhenNoGame.Checked = false;
                    AppendLog("Đã huỷ tắt máy.");
                }
            };

            StopShutdownTimer();
            _shutdownTimer = new Timer { Interval = 1000 };
            _shutdownTimer.Tick += (s, e) =>
            {
                bool gameAlive = false;
                bool loginPending = false;
                if (!_shutdownGuard.BySchedule)
                {
                    try { gameAlive = KL3DMemory.EnumerateGameProcessIds().Length > 0; }
                    catch { gameAlive = true; }   // lỗi quét tiến trình = coi như còn game
                    loginPending = _glogin != null && _glogin.HasPendingLogin();
                }
                ShutdownCountdownStep(gameAlive, loginPending);
            };
            if (_enableTimers)
            {
                _shutdownTimer.Start();
                f.Show();
            }
            else
            {
                if (f.Handle == IntPtr.Zero) return;
            }
        }

        // OFF-01: xử lý mỗi giây của bảng đếm (tách hàm để test gọi trực tiếp không cần chờ đồng hồ thật).
        internal void ShutdownCountdownStep(bool gameAlive, bool loginPending)
        {
            ShutdownAction act = _shutdownGuard.CountdownSecond(gameAlive, loginPending);
            if (act == ShutdownAction.CancelCountdown)
            {
                CloseShutdownFormProgrammatic();
                AppendLog("Có game hoặc L-Login mở lại, tự huỷ tắt máy. Vẫn giữ dấu tích.");
                return;
            }
            if (act == ShutdownAction.RunShutdown)
            {
                CloseShutdownFormProgrammatic();
                if (_mShutdownWhenNoGame != null && _mShutdownWhenNoGame.Checked)
                    _mShutdownWhenNoGame.Checked = false;
                AppendLog("Hết thời gian đếm ngược, tiến hành tắt máy.");
                try { SaveSettings(); }
                catch (Exception ex) { AppendLog("Lưu cấu hình trước khi tắt máy lỗi: " + ex.Message); }
                if (_runShutdownCommand == null)
                {
                    AppendLog("Bỏ qua lệnh tắt máy (chưa gán lệnh tắt máy).");
                }
                else
                {
                    try { _runShutdownCommand(); }
                    catch (Exception ex) { AppendLog("Tắt máy lỗi: " + ex.Message); }
                }
                return;
            }
            UpdateShutdownCountdownText();
        }

        // Dự đoán tốc độ train: EXP/giờ trên cửa sổ trượt ~10 phút, lên cấp còn bao lâu (EXP, NEEDEXP của game).
        private void UpdateTrainSpeed(AccountContext acc)
        {
            int now = NowMs();
            if (acc.ExpNextAt != 0 && unchecked(now - acc.ExpNextAt) < 0) return;
            acc.ExpNextAt = now + 15000;
            string r = acc.Mem.QueryLua("local a, b, c = 0, 0, 0; pcall(function() a = Player:GetData('EXP'); b = Player:GetData('NEEDEXP'); c = Player:GetData('LEVEL') end); __KL3D_OUT = tostring(a) .. '|' .. tostring(b) .. '|' .. tostring(c)");
            string[] parts = (r ?? "").Split('|');
            long exp, need; int lv;
            if (parts.Length < 2 || !long.TryParse(parts[0], out exp) || !long.TryParse(parts[1], out need)) return;
            if (parts.Length > 2 && int.TryParse(parts[2], out lv)) acc.Level = lv;
            // Kinh nghiệm đã nhận (tab Tiện ích > Tốc độ train): cộng phần tăng; EXP tụt (vừa lên cấp) thì cộng EXP mới
            if (acc.CurExp > 0 || acc.NeedExp > 0)
            {
                long gain = exp >= acc.CurExp ? exp - acc.CurExp : exp;
                acc.ExpGainReset += gain; acc.ExpGainTotal += gain;
            }
            acc.CurExp = exp; acc.NeedExp = need;
            if (acc.ExpBaseTick == 0 || exp < acc.ExpLast || unchecked(now - acc.ExpBaseTick) > 600000)
            {
                // mới bắt đầu / vừa lên cấp (EXP về thấp) / quá 10 phút: lấy mốc mới, giữ con số cũ để hiện tiếp
                if (acc.ExpBaseTick != 0 && exp >= acc.ExpLast && unchecked(now - acc.ExpBaseTick) > 60000)
                    acc.ExpPerHour = (double)(exp - acc.ExpBase) * 3600000.0 / unchecked(now - acc.ExpBaseTick);
                acc.ExpBaseTick = now; acc.ExpBase = exp;
            }
            else if (unchecked(now - acc.ExpBaseTick) > 60000)
                acc.ExpPerHour = (double)(exp - acc.ExpBase) * 3600000.0 / unchecked(now - acc.ExpBaseTick);
            acc.ExpLast = exp;
            if (acc.ExpPerHour <= 0) { acc.TrainSpeedText = acc.ExpBaseTick != 0 ? "Train: đang đo..." : ""; return; }
            string eta = "";
            if (need > exp)
            {
                double h = (need - exp) / acc.ExpPerHour;
                eta = h > 999 ? ", lên cấp: rất lâu" : string.Format(", lên cấp ~{0}h{1:00}", (int)h, (int)((h - (int)h) * 60));
            }
            acc.TrainSpeedText = string.Format("Train ~{0:N0} EXP/giờ{1}", acc.ExpPerHour, eta);
        }

        private void SelectGameFolder()
        {
            using (var dlg = new FolderBrowserDialog { SelectedPath = _txtGameDir.Text.Trim() })
            {
                if (dlg.ShowDialog() == DialogResult.OK)
                    _txtGameDir.Text = dlg.SelectedPath;
            }
        }

        private void ToggleCompactMode()
        {
            _compactMode = !_compactMode;
            if (_btnCollapseToggle != null)
                _btnCollapseToggle.Text = _compactMode ? "+" : "-";
            RelayoutForm();
        }

        private void TestGameConnection()
        {
            var acc = ActiveAccount;
            if (acc == null || !acc.Mem.IsCoreInjected())
            {
                MessageBox.Show("Chưa gắn kết vào KL3DClient.exe.", "Test game");
                return;
            }
            ExecSafeLua("if ShowSystemInfo then ShowSystemInfo('[LinhNXAuto] Ket noi Lua thanh cong!') end");
            MessageBox.Show("Đã gửi lệnh kiểm tra vào khung chat hệ thống trong game cho " + acc.CharName + ".", "Test game");
        }

        private void ToggleGameWindow()
        {
            ToggleGameWindow(ActiveAccount, null);
        }

        /// <summary>Ẩn / hiện cửa sổ game của một nhân vật (hide = null: đảo trạng thái).</summary>
        private static int StatComboToIdx(int comboIdx)
        {
            // ComboBox: 0=Thể lực(3), 1=Cường lực(1), 2=Nội lực(2), 3=Trí lực(4), 4=Thân pháp(5)
            switch (comboIdx) { case 1: return 1; case 2: return 2; case 3: return 4; case 4: return 5; default: return 3; }
        }

        private static void TrimGameMemory(AccountContext acc)
        {
            if (acc == null || acc.Pid <= 0) return;
            try
            {
                using (var p = Process.GetProcessById(acc.Pid))
                    SetProcessWorkingSetSize(p.Handle, -1, -1);
            }
            catch { }
        }

        private void ResetTempMemory(AccountContext acc, string why)
        {
            if (acc == null || acc.Mem == null || !acc.Mem.IsCoreInjected() || !acc.UiHelperBootstrapped) return;
            try
            {
                acc.Mem.ExecuteLua("if KL3DUI and KL3DUI.ResetTamThoi then pcall(KL3DUI.ResetTamThoi, " + LuaStr(why) + ") end");
            }
            catch { }
        }

        private bool GetHideOffscreenMode(AccountContext acc)
        {
            if (_cboxAnKhongThuNho == null) return true;
            if (acc != null && acc != ActiveAccount && acc.HasLoadedSavedProfile)
                return GetB(acc.Settings, _cboxAnKhongThuNho, true);
            return _cboxAnKhongThuNho.Checked;
        }

        private void ToggleGameWindow(AccountContext acc, bool? hide)
        {
            if (acc == null || acc.Mem.WindowHandle == IntPtr.Zero) return;
            bool wasHidden = acc.GameHidden;
            acc.GameHidden = hide.HasValue ? hide.Value : !acc.GameHidden;
            IntPtr hwnd = acc.Mem.WindowHandle;
            if (acc.GameHidden)
            {
                acc.HiddenLastRealTick = 0;
                acc.HiddenAct2StuckCount = 0;
                if (GetHideOffscreenMode(acc))
                {
                    if (!acc.HasSavedWinPos)
                    {
                        RECT r;
                        if (GetWindowRect(hwnd, out r) && r.Left > -10000 && r.Top > -10000)
                        {
                            acc.SavedWinX = r.Left;
                            acc.SavedWinY = r.Top;
                        }
                        else
                        {
                            acc.SavedWinX = 100;
                            acc.SavedWinY = 100;
                        }
                        acc.SavedExStyle = GetWindowLong(hwnd, GWL_EXSTYLE);
                        acc.HasSavedWinPos = true;
                    }
                    int newEx = (acc.SavedExStyle | WS_EX_TOOLWINDOW) & ~WS_EX_APPWINDOW;
                    SetWindowLong(hwnd, GWL_EXSTYLE, newEx);
                    SetWindowPos(hwnd, IntPtr.Zero, -32000, -32000, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
                    acc.HiddenOffscreenMode = true;
                    TrimGameMemory(acc);
                }
                else
                {
                    acc.HiddenOffscreenMode = false;
                    // Kiểu cũ (iAuto Class534): thu nhỏ trước (SW_SHOWMINNOACTIVE=7), rồi ẩn (SW_HIDE=0) + nén RAM 1 lần.
                    ShowWindow(hwnd, 7);
                    ShowWindow(hwnd, 0);
                    TrimGameMemory(acc);
                }
            }
            else
            {
                acc.HiddenLastRealTick = 0;
                acc.HiddenAct2StuckCount = 0;
                if (acc.HiddenOffscreenMode)
                {
                    if (acc.HasSavedWinPos)
                    {
                        SetWindowLong(hwnd, GWL_EXSTYLE, acc.SavedExStyle);
                        SetWindowPos(hwnd, IntPtr.Zero, acc.SavedWinX, acc.SavedWinY, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED);
                    }
                    acc.HiddenOffscreenMode = false;
                    acc.HasSavedWinPos = false;
                    ShowWindow(hwnd, 5);
                    SetForegroundWindow(hwnd);
                }
                else
                {
                    ShowWindow(hwnd, 5);
                    ShowWindow(hwnd, 9);
                    SetForegroundWindow(hwnd);
                }
            }
            if (acc.GameHidden != wasHidden)
                AppendLog("[" + acc.CharName + "] " + (acc.GameHidden ? "Ẩn game" : "Hiện game"));
        }

        /// <summary>Lấy danh sách nhân vật của các dòng đang chọn (rỗng nếu không chọn dòng nào).</summary>
        private List<AccountContext> GetSelectedAccounts()
        {
            var list = new List<AccountContext>();
            if (_lvChars == null) return list;
            foreach (ListViewItem it in _lvChars.Items)
            {
                if (it.Selected && it.Tag is int)
                {
                    var a = GetAccountByPid((int)it.Tag);
                    if (a != null) list.Add(a);
                }
            }
            return list;
        }

        private static bool IsAccountReadyForLua(AccountContext acc)
        {
            return acc != null && acc.Mem != null && acc.Mem.IsCoreInjected() && acc.UiHelperBootstrapped;
        }

        private void BuildCharContextMenu()
        {
            _lvMenu = new ContextMenuStrip();
            _lvMenu.ShowItemToolTips = true;

            _miShowGame = new ToolStripMenuItem("Hiện game");
            _miShowGame.Click += (s, e) => MenuShowHideGame(false);

            _miHideGame = new ToolStripMenuItem("Ẩn game");
            _miHideGame.Click += (s, e) => MenuShowHideGame(true);

            _miCenterGame = new ToolStripMenuItem("Đưa ra giữa màn hình");
            _miCenterGame.Click += (s, e) => MenuCenterGames();

            _miMaximizeGame = new ToolStripMenuItem("Phóng to (Maximize)");
            _miMaximizeGame.Click += (s, e) => MenuMaximizeGames();

            _miPackUpBag = new ToolStripMenuItem("Sắp xếp tay nải");
            _miPackUpBag.Click += (s, e) => MenuPackUpBags();

            _miMountUp = new ToolStripMenuItem("Lên ngựa");
            _miMountUp.Click += (s, e) => MenuMount(true);

            _miMountDown = new ToolStripMenuItem("Xuống ngựa");
            _miMountDown.Click += (s, e) => MenuMount(false);

            _miPetOut = new ToolStripMenuItem("Xuất pet");
            _miPetOut.Click += (s, e) => MenuPet(true);

            _miPetIn = new ToolStripMenuItem("Thu pet");
            _miPetIn.Click += (s, e) => MenuPet(false);

            _miInviteTeam = new ToolStripMenuItem("Mời vào đội của");

            _miExitRelog = new ToolStripMenuItem("Thoát + đăng nhập lại");
            _miExitRelog.Click += (s, e) => MenuExitAndRelog();

            _miSetGroupKey = new ToolStripMenuItem("Đặt làm Key nhóm");
            _miSetGroupKey.Click += (s, e) => MenuSetGroupKey();

            _miGhostTest = new ToolStripMenuItem("Thử GHOST (giả lập hiện thành quái)");
            _miGhostTest.ToolTipText = "Giả lập lỗi hiện thành quái: Auto dừng module, qua cổng sang map kề, 20 giây sau khi đổi cảnh thì giả lập hết lỗi và chạy tiếp. Bấm lại khi đang thử = hủy thử.";
            _miGhostTest.Click += (s, e) => MenuGhostTest();

            _lvMenu.Items.AddRange(new ToolStripItem[]
            {
                _miShowGame,
                _miHideGame,
                _miCenterGame,
                _miMaximizeGame,
                new ToolStripSeparator(),
                _miPackUpBag,
                _miMountUp,
                _miMountDown,
                _miPetOut,
                _miPetIn,
                _miInviteTeam,
                new ToolStripSeparator(),
                _miExitRelog,
                new ToolStripSeparator(),
                _miSetGroupKey,
                new ToolStripSeparator(),
                _miGhostTest
            });
            _lvMenu.Opening += OnCharMenuOpening;
        }

        private void OnCharMenuOpening(object sender, System.ComponentModel.CancelEventArgs e)
        {
            var sel = GetSelectedAccounts();
            if (sel.Count == 0) { e.Cancel = true; return; }

            bool anyHwnd = false;
            bool anyReady = false;
            bool anyCanRelog = false;
            foreach (var acc in sel)
            {
                if (acc.Mem != null && acc.Mem.WindowHandle != IntPtr.Zero) anyHwnd = true;
                if (IsAccountReadyForLua(acc))
                {
                    anyReady = true;
                    if (_glogin != null && _glogin.HasAutoRelogForPid(acc.Pid)) anyCanRelog = true;
                }
            }

            _miShowGame.Enabled = anyHwnd;
            _miHideGame.Enabled = anyHwnd;
            _miCenterGame.Enabled = anyHwnd;
            if (_miMaximizeGame != null) _miMaximizeGame.Enabled = anyHwnd;
            if (_miPackUpBag != null) _miPackUpBag.Enabled = anyReady;

            _miMountUp.Enabled = anyReady;
            _miMountDown.Enabled = anyReady;
            _miPetOut.Enabled = anyReady;
            _miPetIn.Enabled = anyReady;
            _miInviteTeam.Enabled = anyReady;

            _miExitRelog.Enabled = anyReady && anyCanRelog;
            _miExitRelog.ToolTipText = !anyCanRelog ? "Cần profile G-Login bật Tự đăng nhập lại" : "";
            if (_miSetGroupKey != null)
                _miSetGroupKey.Enabled = sel.Count == 1 && !string.IsNullOrEmpty(sel[0].CharName) && !sel[0].CharName.StartsWith("(");

            _miInviteTeam.DropDownItems.Clear();
            if (anyReady)
            {
                var leaders = new List<AccountContext>();
                foreach (var a in _accounts)
                {
                    if (!IsAccountReadyForLua(a)) continue;
                    bool hasOtherSelected = false;
                    foreach (var s in sel)
                    {
                        if (s.Pid != a.Pid) { hasOtherSelected = true; break; }
                    }
                    if (hasOtherSelected) leaders.Add(a);
                }

                if (leaders.Count == 0)
                {
                    var empty = new ToolStripMenuItem("(không có nhân vật khác)");
                    empty.Enabled = false;
                    _miInviteTeam.DropDownItems.Add(empty);
                }
                else
                {
                    foreach (var leader in leaders)
                    {
                        AccountContext lAcc = leader;
                        var sub = new ToolStripMenuItem(AlarmCharName(lAcc));
                        sub.Click += (s2, e2) => MenuInviteToTeam(lAcc);
                        _miInviteTeam.DropDownItems.Add(sub);
                    }
                }
            }
            else
            {
                var empty = new ToolStripMenuItem("(không có nhân vật khác)");
                empty.Enabled = false;
                _miInviteTeam.DropDownItems.Add(empty);
            }
        }

        private void MenuShowHideGame(bool hide)
        {
            string cmd = hide ? "Ẩn game" : "Hiện game";
            foreach (var acc in GetSelectedAccounts())
            {
                string name = AlarmCharName(acc);
                if (acc.Mem == null || acc.Mem.WindowHandle == IntPtr.Zero)
                {
                    AppendLog(string.Format("[Menu][{0}] {1} => bỏ qua: không có cửa sổ game", name, cmd));
                    continue;
                }
                ToggleGameWindow(acc, hide);
                AppendLog(string.Format("[Menu][{0}] {1} => OK", name, cmd));
            }
        }

        private void MenuCenterGames()
        {
            foreach (var acc in GetSelectedAccounts())
            {
                string name = AlarmCharName(acc);
                if (acc.Mem == null || acc.Mem.WindowHandle == IntPtr.Zero)
                {
                    AppendLog(string.Format("[Menu][{0}] Đưa ra giữa màn hình => bỏ qua: không có cửa sổ game", name));
                    continue;
                }
                if (acc.GameHidden) ToggleGameWindow(acc, false);
                IntPtr hwnd = acc.Mem.WindowHandle;
                if (IsIconic(hwnd)) ShowWindow(hwnd, 9);
                RECT r;
                if (!GetWindowRect(hwnd, out r))
                {
                    AppendLog(string.Format("[Menu][{0}] Đưa ra giữa màn hình => LOI|GetWindowRect", name));
                    continue;
                }
                int w = r.Right - r.Left;
                int h = r.Bottom - r.Top;
                Rectangle wa = Screen.FromHandle(hwnd).WorkingArea;
                int x = wa.Left + (wa.Width - w) / 2;
                int y = wa.Top + (wa.Height - h) / 2;
                if (x < wa.Left) x = wa.Left;
                if (y < wa.Top) y = wa.Top;
                SetWindowPos(hwnd, IntPtr.Zero, x, y, 0, 0, SWP_NOSIZE | SWP_NOZORDER);
                SetForegroundWindow(hwnd);
                AppendLog(string.Format("[Menu][{0}] Đưa ra giữa màn hình => OK ({1},{2})", name, x, y));
            }
        }

        private void MenuMaximizeGames()
        {
            foreach (var acc in GetSelectedAccounts())
            {
                string name = AlarmCharName(acc);
                if (acc.Mem == null || acc.Mem.WindowHandle == IntPtr.Zero) continue;
                if (acc.GameHidden) ToggleGameWindow(acc, false);
                IntPtr hwnd = acc.Mem.WindowHandle;
                ShowWindow(hwnd, 3); // SW_MAXIMIZE
                SetForegroundWindow(hwnd);
                AppendLog(string.Format("[Menu][{0}] Phóng to => OK", name));
            }
        }

        private void SplitGameWindows(int cols, int rows)
        {
            var targets = new List<AccountContext>();
            foreach (var acc in _accounts)
            {
                if (acc.Mem != null && acc.Mem.WindowHandle != IntPtr.Zero)
                    targets.Add(acc);
            }
            if (targets.Count == 0) { AppendLog("Split View: chưa có cửa sổ game nào."); return; }
            if (cols <= 0 || rows <= 0)
            {
                cols = (int)Math.Ceiling(Math.Sqrt(targets.Count));
                rows = (int)Math.Ceiling((double)targets.Count / cols);
            }
            else if (targets.Count > cols * rows)
            {
                rows = (int)Math.Ceiling((double)targets.Count / cols);
            }
            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            int cellW = Math.Max(320, wa.Width / cols);
            int cellH = Math.Max(240, wa.Height / rows);
            for (int i = 0; i < targets.Count; i++)
            {
                var acc = targets[i];
                if (acc.GameHidden) ToggleGameWindow(acc, false);
                IntPtr hwnd = acc.Mem.WindowHandle;
                ShowWindow(hwnd, 9); // SW_RESTORE
                int c = i % cols;
                int r = (i / cols) % rows;
                int x = wa.Left + c * cellW;
                int y = wa.Top + r * cellH;
                SetWindowPos(hwnd, IntPtr.Zero, x, y, cellW, cellH, SWP_NOZORDER);
            }
            AppendLog(string.Format("Split View: đã xếp {0} cửa sổ game theo lưới {1}x{2}.", targets.Count, cols, rows));
        }

        private void MenuPackUpBags()
        {
            RunPackUpBagsForAccounts(GetSelectedAccounts(), "Menu");
        }

        private void RunPackUpBagsForAccounts(IList<AccountContext> accounts, string logTag)
        {
            if (accounts == null) return;
            for (int i = 0; i < accounts.Count; i++)
            {
                var acc = accounts[i];
                string name = AlarmCharName(acc);
                if (!IsAccountReadyForLua(acc)) continue;
                string res = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.PackUpBag then KL3DUI.PackUpBag(true, {0}) else __KL3D_OUT='NO_HELPER' end", NowMs()));
                AppendLog(string.Format("[{0}][{1}] Sắp xếp tay nải => {2}", logTag, name, string.IsNullOrEmpty(res) ? "OK" : res));
            }
        }

        private void MenuSetGroupKey()
        {
            var sel = GetSelectedAccounts();
            if (sel.Count != 1) return;
            var acc = sel[0];
            if (string.IsNullOrEmpty(acc.CharName) || acc.CharName.StartsWith("("))
            {
                AppendLog("Đặt làm Key nhóm: nhân vật chưa vào game.");
                return;
            }
            int gNo = _numGroup != null ? GetI(acc.Settings, _numGroup, 1) : 1;
            _groupKeys[gNo] = acc.CharName;
            _settingsDirty = true;
            foreach (var a in _accounts) a.NoGroupKeyLogged = false;
            try { SaveSettings(); } catch { }
            AppendLog(string.Format("[Nhóm #{0}] Đã đặt '{1}' làm Key nhóm (group.key.{0}={1}).", gNo, acc.CharName));
        }

        private void MenuGhostTest()
        {
            foreach (var acc in GetSelectedAccounts())
            {
                string name = AlarmCharName(acc);
                if (acc.GhostTest)
                {
                    acc.GhostTest = false;
                    acc.GhostTestEnding = (acc.GhostSince != DateTime.MinValue);
                    acc.GhostTestStart = DateTime.MinValue;
                    acc.GhostTestSceneAt = DateTime.MinValue;
                    acc.GhostTestPollAt = 0;
                    AppendLog(string.Format("[GHOST][TEST] Hủy thử ({0})", name));
                    continue;
                }
                if (acc.MySelfGapSinceName || string.IsNullOrEmpty(acc.CharName) || acc.CharName.StartsWith("("))
                {
                    AppendLog(string.Format("[GHOST][TEST] Bỏ qua ({0}): không trong game", name));
                    continue;
                }
                if (acc.Mem == null || !acc.Mem.IsCoreInjected())
                {
                    AppendLog(string.Format("[GHOST][TEST] Bỏ qua ({0}): chưa tiêm Core", name));
                    continue;
                }
                if (!acc.HasLoadedSavedProfile || string.IsNullOrEmpty(acc.ProfileCharName) || acc.ProfileCharName.StartsWith("("))
                {
                    AppendLog(string.Format("[GHOST][TEST] Bỏ qua ({0}): chưa nạp hồ sơ nhân vật", name));
                    continue;
                }
                if (acc.GhostSince != DateTime.MinValue && !acc.GhostTest)
                {
                    AppendLog(string.Format("[GHOST][TEST] Bỏ qua ({0}): đang bị hiện thành quái thật ({1})", name, acc.GhostName));
                    continue;
                }
                acc.GhostTest = true;
                acc.GhostTestEnding = false;
                acc.GhostTestStart = DateTime.Now;
                acc.GhostTestSceneAt = DateTime.MinValue;
                acc.GhostTestPollAt = 0;
                AppendLog(string.Format("[GHOST][TEST] Bắt đầu giả lập cho {0}", acc.ProfileCharName));
            }
        }

        private string FindGroupLeaderName(AccountContext self, int groupNo)
        {
            string keyName;
            if (!_groupKeys.TryGetValue(groupNo, out keyName) || string.IsNullOrEmpty(keyName))
                return string.Empty;
            if (self != null && string.Equals(self.CharName, keyName, StringComparison.OrdinalIgnoreCase))
                return string.Empty;
            return keyName;
        }

        private void SummonGroupToLeader()
        {
            RunSummonGroupToLeader(ActiveAccount, null);
        }

        private int RunSummonGroupToLeader(AccountContext leader, string logTag)
        {
            string prefix = string.IsNullOrEmpty(logTag) ? "" : ("[" + logTag + "] ");
            if (leader == null || !IsAccountReadyForLua(leader))
            {
                AppendLog(prefix + "Triệu tập: chưa chọn nhân vật đội trưởng hợp lệ.");
                return 0;
            }
            int leaderGroup = _numGroup != null ? GetI(leader.Settings, _numGroup, 1) : 1;
            int sc = leader.LastSceneId;
            int lx = leader.LastPosX;
            int ly = leader.LastPosY;
            if (sc < 0 || (lx <= 0 && ly <= 0))
            {
                AppendLog(prefix + "Triệu tập: chưa đọc được bản đồ/tọa độ của " + leader.CharName + ".");
                return 0;
            }
            DateTime until = DateTime.Now.AddMinutes(3);
            int sent = 0;
            foreach (var acc in _accounts)
            {
                if (acc.Pid == leader.Pid || !IsAccountReadyForLua(acc)) continue;
                int accGroup = _numGroup != null ? GetI(acc.Settings, _numGroup, 1) : 1;
                if (accGroup == leaderGroup)
                {
                    acc.SummonMap = sc;
                    acc.SummonX = lx;
                    acc.SummonY = ly;
                    acc.SummonUntil = until;
                    sent++;
                }
            }
            AppendLog(string.Format("{0}Triệu tập (nhóm #{1}): đặt đích cho {2} nhân vật về {3} ({4},{5}) theo {6} (hạn 3 phút).",
                prefix, leaderGroup, sent, string.IsNullOrEmpty(leader.LastSceneName) ? ("map " + sc) : leader.LastSceneName, lx, ly, leader.CharName));
            return sent;
        }

        private void MenuMount(bool up)
        {
            RunMountForAccounts(GetSelectedAccounts(), up, "Menu");
        }

        private void RunMountForAccounts(IList<AccountContext> accounts, bool up, string logTag)
        {
            if (accounts == null) return;
            string cmd = up ? "Lên ngựa" : "Xuống ngựa";
            int want = up ? 1 : 0;
            string lua = "if KL3DUI and KL3DUI.MenuMount then KL3DUI.MenuMount(" + want + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end";
            for (int i = 0; i < accounts.Count; i++)
            {
                var acc = accounts[i];
                string name = AlarmCharName(acc);
                if (!IsAccountReadyForLua(acc))
                {
                    AppendLog(string.Format("[{0}][{1}] bỏ qua: chưa nạp Core", logTag, name));
                    continue;
                }
                string res;
                try
                {
                    res = acc.Mem.QueryLua(lua);
                    if (string.IsNullOrEmpty(res)) res = "LOI|khong co ket qua";
                }
                catch (Exception ex)
                {
                    res = "LOI|" + ex.Message;
                }
                if (up && res.StartsWith("OK"))
                    AppendLog(string.Format("[{0}][{1}] {2} => {3} (đang niệm ~2,5 s, auto di chuyển có thể cắt ngang)", logTag, name, cmd, res));
                else
                    AppendLog(string.Format("[{0}][{1}] {2} => {3}", logTag, name, cmd, res));
            }
        }

        private void MenuPet(bool summon)
        {
            RunPetForAccounts(GetSelectedAccounts(), summon, "Menu");
        }

        private void RunPetForAccounts(IList<AccountContext> accounts, bool summon, string logTag)
        {
            if (accounts == null) return;
            string cmd = summon ? "Xuất pet" : "Thu pet";
            for (int i = 0; i < accounts.Count; i++)
            {
                var acc = accounts[i];
                string name = AlarmCharName(acc);
                if (!IsAccountReadyForLua(acc))
                {
                    AppendLog(string.Format("[{0}][{1}] bỏ qua: chưa nạp Core", logTag, name));
                    continue;
                }
                int cfgPetIdx = GetPetIdx(acc.Settings, _cboXuatPet, acc);
                int targetIdx = cfgPetIdx >= 0 ? cfgPetIdx : 0;
                string lua = summon
                    ? ("if KL3DUI and KL3DUI.MenuPet then KL3DUI.MenuPet(1, " + targetIdx + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end")
                    : "if KL3DUI and KL3DUI.MenuPet then KL3DUI.MenuPet(0, 0) else __KL3D_OUT='LOI|chua nap KL3DUI' end";
                string res;
                try
                {
                    res = acc.Mem.QueryLua(lua);
                    if (string.IsNullOrEmpty(res)) res = "LOI|khong co ket qua";
                }
                catch (Exception ex)
                {
                    res = "LOI|" + ex.Message;
                }
                if (logTag == "Phím" && res.StartsWith("OK"))
                    acc.PetHpText = summon ? "Xuất" : "Nghỉ";
                if (res == "KHONG_CO_PET")
                {
                    AppendLog(string.Format("[{0}][{1}] {2} => không có pet", logTag, name, cmd));
                }
                else if (!summon && cfgPetIdx >= 0)
                {
                    AppendLog(string.Format("[{0}][{1}] {2} => {3} (Auto đang bật Xuất Pet nên sẽ xuất lại; đổi ô Xuất Pet thành Không xuất nếu muốn thu hẳn.)", logTag, name, cmd, res));
                }
                else
                {
                    AppendLog(string.Format("[{0}][{1}] {2} => {3}", logTag, name, cmd, res));
                }
            }
        }

        private void MenuInviteToTeam(AccountContext leader)
        {
            RunInviteToTeam(leader, GetSelectedAccounts(), "Menu");
        }

        private void RunInviteToTeam(AccountContext leader, IList<AccountContext> candidates, string logTag)
        {
            if (leader == null) return;
            string leaderName = AlarmCharName(leader);
            if (!IsAccountReadyForLua(leader))
            {
                AppendLog(string.Format("[{0}][{1}] bỏ qua: chưa nạp Core", logTag, leaderName));
                return;
            }
            var targets = new List<AccountContext>();
            if (candidates != null)
            {
                for (int i = 0; i < candidates.Count; i++)
                {
                    var r = candidates[i];
                    if (r.Pid == leader.Pid) continue;
                    if (string.IsNullOrEmpty(r.CharName) || r.CharName.StartsWith("("))
                    {
                        AppendLog(string.Format("[{0}][{1}] Mời vào đội => bỏ qua {2} (chưa vào nhân vật)", logTag, leaderName, AlarmCharName(r)));
                        continue;
                    }
                    targets.Add(r);
                }
            }
            if (targets.Count == 0)
            {
                AppendLog(string.Format("[{0}][{1}] Mời vào đội => không có nhân vật mục tiêu khác", logTag, leaderName));
                return;
            }

            Action<AccountContext> sendOne = (target) =>
            {
                if (IsDisposed || !IsAccountReadyForLua(leader)) return;
                string lua = "if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam(" + LuaStr(target.CharName) + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end";
                string res;
                try
                {
                    res = leader.Mem.QueryLua(lua);
                    if (string.IsNullOrEmpty(res)) res = "LOI|khong co ket qua";
                }
                catch (Exception ex)
                {
                    res = "LOI|" + ex.Message;
                }
                AppendLog(string.Format("[{0}][{1}] Mời vào đội ({2}) => {3}", logTag, leaderName, target.CharName, res));
            };

            sendOne(targets[0]);
            if (targets.Count <= 1) return;

            int idx = 1;
            var inviteTimer = new System.Windows.Forms.Timer();
            inviteTimer.Interval = 300;
            inviteTimer.Tick += (s, e) =>
            {
                if (IsDisposed || idx >= targets.Count || !IsAccountReadyForLua(leader))
                {
                    inviteTimer.Stop();
                    inviteTimer.Dispose();
                    return;
                }
                sendOne(targets[idx]);
                idx++;
                if (idx >= targets.Count)
                {
                    inviteTimer.Stop();
                    inviteTimer.Dispose();
                }
            };
            inviteTimer.Start();
        }

        private void MenuExitAndRelog()
        {
            var sel = GetSelectedAccounts();
            var valid = new List<AccountContext>();
            var skippedNotReady = new List<AccountContext>();
            var skippedNoRelog = new List<AccountContext>();

            foreach (var acc in sel)
            {
                if (!IsAccountReadyForLua(acc))
                {
                    skippedNotReady.Add(acc);
                    continue;
                }
                if (_glogin == null || !_glogin.HasAutoRelogForPid(acc.Pid))
                {
                    skippedNoRelog.Add(acc);
                    continue;
                }
                valid.Add(acc);
            }

            if (valid.Count == 0)
            {
                foreach (var a in skippedNotReady)
                    AppendLog(string.Format("[Menu][{0}] bỏ qua: chưa nạp Core", AlarmCharName(a)));
                foreach (var a in skippedNoRelog)
                    AppendLog(string.Format("[Menu][{0}] Thoát + đăng nhập lại => bỏ qua: chưa bật Tự đăng nhập lại trong G-Login", AlarmCharName(a)));
                return;
            }

            string msg = string.Format("Thoát {0} nhân vật về màn chọn server rồi đăng nhập lại?", valid.Count);
            if (MessageBox.Show(this, msg, AppTitle, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
                return;

            foreach (var a in skippedNotReady)
                AppendLog(string.Format("[Menu][{0}] bỏ qua: chưa nạp Core", AlarmCharName(a)));
            foreach (var a in skippedNoRelog)
                AppendLog(string.Format("[Menu][{0}] Thoát + đăng nhập lại => bỏ qua: chưa bật Tự đăng nhập lại trong G-Login", AlarmCharName(a)));

            foreach (var acc in valid)
            {
                string name = AlarmCharName(acc);
                if (!IsAccountReadyForLua(acc))
                {
                    AppendLog(string.Format("[Menu][{0}] bỏ qua: chưa nạp Core", name));
                    continue;
                }
                int tick = Environment.TickCount;
                acc.ManualExitAt = (tick == 0) ? 1 : tick;
                string res;
                try
                {
                    res = acc.Mem.QueryLua("if KL3DUI and KL3DUI.ExitToServer then KL3DUI.ExitToServer() else __KL3D_OUT = 'LOI|chua nap KL3DUI' end");
                    if (string.IsNullOrEmpty(res)) res = "LOI|khong co ket qua";
                }
                catch (Exception ex)
                {
                    res = "LOI|" + ex.Message;
                }
                AppendLog(string.Format("[Menu][{0}] Thoát + đăng nhập lại => {1}", name, res));
            }
        }

        /// <summary>Phím tắt Ctrl+PageDown: ẩn / hiện game của các dòng đang chọn (không chọn dòng nào = mọi game).
        /// Còn game nào đang hiện thì ẩn hết; tất cả đã ẩn thì hiện lại.</summary>
        private void ToggleSelectedGames()
        {
            var list = GetSelectedAccounts();
            if (list.Count == 0) list.AddRange(_accounts);
            bool anyShown = false;
            foreach (var a in list) if (!a.GameHidden && a.Mem.WindowHandle != IntPtr.Zero) anyShown = true;
            foreach (var a in list) ToggleGameWindow(a, anyShown);
            AppendLog((anyShown ? "Đã ẨN " : "Đã HIỆN ") + list.Count + " cửa sổ game (" + GetHotkeyText(Hotkeys.ID_AN_HIEN) + ").");
        }

        [DllImport("user32.dll")]
        private static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

        [DllImport("user32.dll")]
        private static extern bool UnregisterHotKey(IntPtr hWnd, int id);

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            OnHotkeyHandleCreated();
        }

        protected override void OnHandleDestroyed(EventArgs e)
        {
            OnHotkeyHandleDestroyed();
            base.OnHandleDestroyed(e);
        }

        protected override void WndProc(ref Message m)
        {
            if (HandleHotkeyWndProc(ref m)) return;
            base.WndProc(ref m);
        }

        private void ShowBankStoreDialog()
        {
            var acc = ActiveAccount;
            if (acc == null || !EnsureUiHelpersLoaded(acc))
            {
                MessageBox.Show("Chưa chọn nhân vật hoặc chưa kết nối game.", AppTitle, MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            using (var dlg = new Form
            {
                Text = "Cất đồ vào Thương khố - " + acc.CharName,
                Size = new Size(420, 170),
                StartPosition = FormStartPosition.CenterParent,
                FormBorderStyle = FormBorderStyle.FixedDialog,
                MaximizeBox = false,
                MinimizeBox = false,
                Icon = Icon
            })
            {
                var lbl = new Label
                {
                    Location = new Point(12, 12),
                    Size = new Size(380, 32),
                    Text = "Mở Thương khố trong game rồi nhập từ khóa tên vật phẩm cần cất (ngăn cách bởi dấu phẩy):"
                };
                var txt = new TextBox { Location = new Point(12, 48), Size = new Size(380, 22), Text = _bankStoreNames ?? "" };
                var btnGo = new Button { Text = "Cất đồ ngay", Location = new Point(208, 86), Size = new Size(90, 26) };
                var btnClose = new Button { Text = "Đóng", DialogResult = DialogResult.Cancel, Location = new Point(304, 86), Size = new Size(88, 26) };
                btnGo.Click += (s, e) =>
                {
                    _bankStoreNames = txt.Text.Trim();
                    _settingsDirty = true;
                    string r = acc.Mem.QueryLua(string.Format("if KL3DUI and KL3DUI.BankStoreItems then pcall(KL3DUI.BankStoreItems, {0}, 15) end", LuaStr(_bankStoreNames)));
                    AppendLog("[" + acc.CharName + "] Cất Thương khố: " + (r ?? "nil"));
                    if (r == "BANK_CLOSED")
                        MessageBox.Show("Cửa sổ Thương khố trong game đang đóng. Hãy nói chuyện với NPC Thương khố trước.", AppTitle, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                };
                dlg.Controls.AddRange(new Control[] { lbl, txt, btnGo, btnClose });
                dlg.CancelButton = btnClose;
                dlg.ShowDialog(this);
            }
        }

        private static void CopyDirectory(string sourceDir, string destDir)
        {
            Directory.CreateDirectory(destDir);
            foreach (string file in Directory.GetFiles(sourceDir))
                File.Copy(file, Path.Combine(destDir, Path.GetFileName(file)), true);
            foreach (string dir in Directory.GetDirectories(sourceDir))
                CopyDirectory(dir, Path.Combine(destDir, Path.GetFileName(dir)));
        }

        protected override void OnFormClosed(FormClosedEventArgs e)
        {
            _shutdownGuard.UserCancel();
            CloseShutdownFormProgrammatic();
            if (_seqOrderForm != null && !_seqOrderForm.IsDisposed)
            {
                try { _seqOrderForm.Close(); } catch { }
            }
            OnHotkeyFormClosed();
            _timer.Stop();
            try { SaveSettings(); } catch { }
            foreach (var acc in _accounts)
            {
                try
                {
                    if (acc.GameHidden && acc.HiddenOffscreenMode && acc.Mem.WindowHandle != IntPtr.Zero)
                    {
                        if (acc.HasSavedWinPos)
                        {
                            SetWindowLong(acc.Mem.WindowHandle, GWL_EXSTYLE, acc.SavedExStyle);
                            SetWindowPos(acc.Mem.WindowHandle, IntPtr.Zero, acc.SavedWinX, acc.SavedWinY, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED);
                        }
                        acc.HiddenOffscreenMode = false;
                        acc.GameHidden = false;
                    }
                }
                catch { }
                try { if (acc.FightWasOn && acc.Mem.IsCoreInjected()) acc.Mem.ExecuteLua("if KL3DUI and KL3DUI.SetAutoTrain then pcall(KL3DUI.SetAutoTrain, false) end"); } catch { }
                acc.Dispose();
            }
            _accounts.Clear();
            for (int i = 0; i < _choMaThoat.Count; i++)
            {
                var p = _choMaThoat[i];
                try
                {
                    if (!p.HasExitCode && p.Dying != null)
                    {
                        uint code;
                        if (p.Dying.TryGetExitCode(out code))
                        {
                            p.HasExitCode = true;
                            p.ExitCode = code;
                        }
                        p.LastCmd = p.Dying.ReadLastCommand();
                    }
                    if (p.Dying != null) p.Dying.Dispose();
                    if (!p.AlarmDecided) DecideGameExitAlarm(p, true);
                    string winInfo = p.EventLookupDone ? p.EventLookupResult : "Auto đóng trước khi tra";
                    FinalizeGameExit(p, winInfo);
                }
                catch { }
            }
            _choMaThoat.Clear();
            ErrorLog.Flush(true);
            base.OnFormClosed(e);
        }

        [STAThread]
        private static void Main()
        {
            EmbeddedRuntime.EnsureExtracted();
            Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
            Application.ThreadException += delegate(object s, System.Threading.ThreadExceptionEventArgs e)
            {
                ErrorLog.ReportException("ThreadException", e != null ? e.Exception : null);
            };
            AppDomain.CurrentDomain.UnhandledException += delegate(object s, UnhandledExceptionEventArgs e)
            {
                ErrorLog.ReportException("UnhandledException", e != null ? (e.ExceptionObject as Exception) : null);
                ErrorLog.Flush(true);
            };
            ErrorLog.Clean();
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }

    /// <summary>
    /// Khung cuộn nhận con lăn chuột (08/12): rê chuột vào thì lấy focus (khi Windows gửi con lăn cho ô đang focus,
    /// không phải ô dưới chuột), con lăn trên ô con (trừ ô số / danh sách tự dùng con lăn) cũng cuộn khung.
    /// </summary>
    internal sealed class WheelScrollPanel : Panel
    {
        public WheelScrollPanel()
        {
            SetStyle(ControlStyles.Selectable, true);
            TabStop = false;
        }

        protected override void OnMouseEnter(EventArgs e)
        {
            base.OnMouseEnter(e);
            var f = FindForm();
            Control act = f != null ? f.ActiveControl : null;
            // không giật focus khỏi ô đang gõ / ô số trong chính khung
            if (act == null || !Contains(act)) Focus();
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            Focus();
        }

        protected override void OnControlAdded(ControlEventArgs e)
        {
            base.OnControlAdded(e);
            Wire(e.Control);
        }

        private void Wire(Control c)
        {
            c.MouseEnter += (s, e) =>
            {
                var f = FindForm();
                Control act = f != null ? f.ActiveControl : null;
                if (act == null || !Contains(act)) Focus();
            };
            c.ControlAdded += (s, e) => Wire(e.Control);
            foreach (Control k in c.Controls) Wire(k);
        }
    }
}
