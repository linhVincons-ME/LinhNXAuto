using System;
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
    public sealed class MainForm : Form
    {
        private readonly KL3DMemory _mem = new KL3DMemory();
        private readonly Timer _timer = new Timer();

        private ListView _lvChars;
        private TabControl _tabMain;
        private StatusStrip _statusStrip;
        private ToolStripStatusLabel _lblStatus;

        // Menu items có trạng thái check
        private ToolStripMenuItem _mLightMode, _mUseF1Skill, _mAutoConfirmScene, _mHideNames, _mShowLog;

        // Bảng thao tác nhanh [+], khung Log vàng & Tooltip
        private Button _btnQuickToggle, _btnCollapseToggle;
        private Panel _pnlQuickBar;
        private TextBox _txtLog;
        private readonly ToolTip _toolTip = new ToolTip { IsBalloon = true, AutoPopDelay = 8000, InitialDelay = 250, ReshowDelay = 150, ShowAlways = true };
        private string _lootExcludeList = "";
        private string _lootIncludeList = "";
        private string _discardList = "";
        private string _sellList = "";
        private bool _quickBarExpanded = false;
        private bool _uiHelperBootstrapped = false;
        private string _lastPetSignature = string.Empty;
        private int _lastSceneId = -1;
        private string _lastSceneName = string.Empty;
        private int _lastPosX = 0, _lastPosY = 0;
        private int _mpPct = 100;
        private string _petHpText = "--";
        private bool _suppressPauseLog = false;

        // Tab Tổng hợp
        private CheckBox _cboxDanhQuai, _cboxNoKS, _cboxBanKinh, _cboxOnlyPet, _cboxTheoSau;
        private RadioButton _rdio11, _rdioGom, _rdioKey, _rdioTen, _rdioTheoDoiTruong, _rdioTheoTen;
        private NumericUpDown _numBanKinh, _numTamDanh, _numGom, _numTheoSau, _numTrainX, _numTrainY;
        private ComboBox _cboMap;
        private TextBox _txtTargetName, _txtFollowName;
        private NumericUpDown _numHP, _numMP, _numPetHP;
        private CheckBox _cboxCongSinh, _cboxHuyetTe, _cboxTuAOE;
        private ComboBox _cboPetCS, _cboPetHT, _cboXuatPet;
        private CheckBox _cboxNMBuff, _cboxNMChonMucTieu, _cboxNMBanThan, _cboxNMPet, _cboxNMCustomList, _cboxNMDanhSach, _cboxNMQuanDoan, _cboxNMPQuang, _cboxNMUuTienBoc;
        private string _nmBuffList = "";
        private string _nmCustomBuffList = "";
        private NumericUpDown _numNMPhamVi, _numNMBanThan, _numNMParty, _numNMPet, _numNMPQuangSec;

        // Tab Kỹ năng (3 nhóm [+] mở rộng)
        private CheckBox _cboxSkillOnOff, _cboxBuffHoTro, _cboxAutoPK;
        private CheckBox[] _cboxFSlots = new CheckBox[10];
        private NumericUpDown _numSkillDelay;
        private int _skillCursor = 0;

        // Tab Vật phẩm
        private CheckBox _cboxTuNhatVatPham, _cboxHuyVatPham, _cboxDanhSachBan, _cboxHuyDoDom, _cboxGiuVK, _cboxDayThungVeThanh, _cboxDayNgung;
        private RadioButton _rdioNhatHet, _rdioNhatHetTru, _rdioNhatTheoDS;
        private NumericUpDown _numNhatRange, _numDayNgungPhut;

        // Tab Thương nhân (Ưu tiên 1)
        private CheckBox _cboxTNFullAuto, _cboxTNFixKetThanh, _cboxTNTuNhanPhieu, _cboxTNMinhGiaCao, _cboxTNFriendGiaCao;
        private NumericUpDown _numTNLuot, _numHomeCity, _numFriendCity, _numTNMinhGia, _numTNFriendGia, _numTNNpcX, _numTNNpcY;
        private CheckBox _cboxTNRunOnly;
        private ComboBox _cboTNMinhItem, _cboTNFriendItem;
        // Hàng thương nhân (bảng TNItem trong TLBB.db của GAutoFree)
        private static readonly string[] TNItems = { "20400001 - Đại Lý Thạch", "20400002 - Mạch Nha", "20400003 - Mẫu Đơn", "20400004 - Bì Cách", "20400005 - Muối", "20400006 - Đồng Dầu", "20400007 - Đồng Kính", "20400008 - Đường", "20400009 - Chỉ Trương", "20400010 - Lá Trà", "20400011 - Nến", "20400012 - Miên Bố", "20400013 - Mộc Tài", "20400014 - Nhiễm Liệu", "20400015 - Sinh Thiết", "20400016 - Bạch Tửu", "20400017 - Tàm Ti", "20400018 - Trần Tô", "20400019 - Phùng Y Châm", "20400020 - Tiêu Than", "20400021 - Lưu Huỳnh", "20400022 - Bì Thảo", "20400023 - Thanh Điền Thạch", "20400024 - Sinh Tất", "20400025 - Thục Đồng", "20400026 - Tích Khoáng Thạch", "20400027 - Tiêu Thạch", "20400028 - Từ Thạch", "20400029 - Đao Kiếm", "20400030 - Miêu Đao", "20400031 - Mặc", "20400032 - Rối", "20400033 - Thanh Từ", "20400034 - Thanh Đồng Khí", "20400035 - Dã Sơn Sâm", "20400036 - Trân Châu", "20400037 - Bạch Ngân", "20400038 - Biên Khánh", "20400039 - Biên Chung", "20400040 - Băng Tằm Ti", "20400041 - Đại Mạo Giáp", "20400042 - Độn Giáp Thiên Thư", "20400043 - Phỉ Thúy", "20400044 - Hổ Phách", "20400045 - Hoàng Kim", "20400046 - Lê Cụ Phệ Đà", "20400047 - Lầu Thuyền", "20400048 - Thiên Niên Hàn Ngọc", "20400049 - Thanh Nhượng Thư", "20400050 - San Hô", "20400051 - Thập Tự Giá", "20400052 - Thục Cẩm", "20400053 - Tứ Luân Xa", "20400054 - Tùng La", "20400055 - Tôn Tử Binh Pháp", "20400056 - Đàn Hương", "20400057 - Đồng Cổ", "20400058 - Tê Giác", "20400059 - Tiên Đậu", "20400060 - Tượng Nha", "20400061 - Tuyết Liên", "20400062 - Dạ Minh Châu", "20400063 - Tử Sa Hồ", "20400064 - Trừng Nễ Nghiễn", "20400065 - Phần Tửu", "20400066 - Hạch Đào", "20400067 - Hồng Tảo", "20400068 - Khoáng Thạch", "20400069 - Lương Thực", "20400070 - Lưu Ly", "20400071 - Lư Nhục", "20400072 - Diện Phấn", "20400073 - Sơ Thái", "20400074 - Thủy Quả", "20400075 - Gạo", "20400076 - Cổ Từ", "20400077 - Hỏa Thoái", "20400078 - Duẩn Can", "20400079 - Thái Hồ Trân Châu", "20400080 - Ngân Hạnh", "20400081 - Trà Long Tỉnh", "20400082 - Chỉ Tản", "20400083 - Ô Lạp Thảo", "20400084 - Đại Đậu", "20400085 - Phổ Nhĩ", "20400086 - Can Hoa", "20400087 - Hoàng Liên", "20400088 - Tất Khí", "20400089 - Trùng Thảo", "20400090 - Mã Não", "20400091 - Cốt Điêu", "20400092 - Trát Nhiễm", "20400093 - Tam Thất", "20400094 - Bạch Dược", "20400095 - Thảo Tịch", "20400096 - Dương Nhục", "20400097 - Nấm", "20400098 - Phong Mật", "20400099 - Hà Sáo Mật Qua", "20400100 - Phát Thái", "20400101 - Nhục Thung Dung", "20400102 - Dã Mã", "20400103 - Cảm Lãm", "20400104 - Ba La", "20400105 - Hương Bao", "20400106 - Đậu Thị", "20400107 - Đoan Nghiên", "20400108 - La Hán Quả", "20400109 - Mễ Tuyến", "20400110 - Nhĩ Ty", "20400111 - Thiên Ma", "20400112 - Bất Lão Thảo", "20400113 - Lộc Nhung", "20400114 - Hổ Cốt", "20400115 - Da Tử", "20400116 - Lệ Chi", "20400117 - Ngưu Giác Điêu", "20400118 - Khổ Đinh Trà", "20400119 - Thủy Tinh", "20400120 - Ngân Sức" };
        private RadioButton _rdioTNAutoChon, _rdioTNChiDinh;

        // Tab Nhiệm vụ (Ưu tiên 2 & 3 + đầy đủ danh sách GAutoFree)
        private CheckBox _cboxDatLich, _cboxNVAutoPK;
        private CheckBox _cboxKhoangDuoc, _cboxNhatTuyet, _cboxDungIm, _cboxTrongTrot;
        private CheckBox _cboxAcTac, _cboxAcBa, _cboxLinhThu;
        private CheckBox _cboxTrungAc, _cboxTanThu, _cboxBTD;
        private CheckBox _cboxLuyenKim, _cboxXayDung, _cboxTuBaoBon;
        private CheckBox _cboxBachHoaDuyen, _cboxTuDuongCon;
        private CheckBox _cboxTangKinhCac, _cboxKyCuoc, _cboxPHLM;
        private CheckBox _cboxQSM, _cboxCauPhuc, _cboxCauNguyen;
        private CheckBox _cboxDoatBaoRuong, _cboxPMP, _cboxLLTB;
        private CheckBox _cboxQ1, _cboxQ2, _cboxYTO;

        // Tab Tiện ích
        private CheckBox _cboxAutoChat, _cboxThoatXacSau;
        private RadioButton _rdioChetTreo, _rdioChetOut, _rdioChetLenBai;
        private NumericUpDown _numThoatXacSec;
        private TextBox _txtGameDir;

        private TextBox _txtChatMsg;
        private NumericUpDown _numChatSec;
        private ComboBox _cboEncoding;
        private NumericUpDown _numSpeed;

        // Trạng thái runtime
        private int _boundPid = 0;                 // PID mà Lua đã được nạp vào (đổi PID => nạp lại)
        private int _bagUsed = 0, _bagMax = 0;
        private bool _isDead = false, _autoTrainOn = false;
        private bool _fightWasOn = false;          // để tắt auto-train của game đúng 1 lần khi bỏ tích / tạm dừng
        private bool _lootFilterPending = false;
        private int _pauseFightUntil = 0;          // "Đầy - ngưng N phút"
        private bool _bagFullLogged = false;
        private int _lastChatTick = 0;
        private string _lastModuleCfg = string.Empty;
        private string _moduleStatus = string.Empty;
        private bool _petWasOut = false;
        private string _lastDeathState = string.Empty;
        private readonly string _settingsPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KL3DAuto.ini");

        private bool _gameHidden = false;
        private bool _compactMode = false;
        private int _tickCount = 0;
        private bool _luaBootstrapped = false;

        [DllImport("user32.dll")]
        private static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

        [DllImport("user32.dll")]
        private static extern bool SetForegroundWindow(IntPtr hWnd);

        public MainForm()
        {
            Text = "GAutoFree - Kiem Long 3D";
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
            RelayoutForm();
            LoadSettings();

            AppendLog("Khởi động GAutoFree - Kiếm Long 3D thành công.");

            // Chu kỳ tối ưu 180ms (150-200ms) tránh quá tải/crash
            ApplyTimerInterval();
            _timer.Tick += Timer_Tick;
            _timer.Start();
        }

        private void BuildMenu()
        {
            var menu = new MenuStrip();

            var mSys = new ToolStripMenuItem("Hệ thống");
            mSys.DropDownItems.Add("Ẩn / Hiện Game", null, (s, e) => ToggleGameWindow());
            mSys.DropDownItems.Add("Đưa Game lên trước", null, (s, e) => { if (_mem.WindowHandle != IntPtr.Zero) SetForegroundWindow(_mem.WindowHandle); });
            mSys.DropDownItems.Add(new ToolStripSeparator());
            mSys.DropDownItems.Add("Thoát", null, (s, e) => Close());

            var mUtil = new ToolStripMenuItem("Tiện ích");
            mUtil.DropDownItems.Add(new ToolStripMenuItem("Mở thêm game", null, (s, e) => LaunchGame(), Keys.Control | Keys.O));
            mUtil.DropDownItems.Add("Chọn lại đường dẫn KL3DClient.exe", null, (s, e) => SelectGameFolder());
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            mUtil.DropDownItems.Add("Ẩn auto", null, (s, e) => { WindowState = FormWindowState.Minimized; });
            _mHideNames = new ToolStripMenuItem("Ẩn danh hiệu, tên pet") { CheckOnClick = true };
            mUtil.DropDownItems.Add(_mHideNames);
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            mUtil.DropDownItems.Add(new ToolStripMenuItem("Thu gọn/mở rộng auto", null, (s, e) => ToggleCompactMode(), Keys.Control | Keys.M));

            var mCfg = new ToolStripMenuItem("Thiết lập");
            _mUseF1Skill = new ToolStripMenuItem("Sử dụng skill F1") { Checked = true, CheckOnClick = true };
            _mLightMode = new ToolStripMenuItem("Làm nhẹ auto (tăng delay)") { CheckOnClick = true };
            // Sửa lỗi: "Làm nhẹ" và "Tốc độ" trước đây ghi đè lẫn nhau. Giờ: chu kỳ theo Tốc độ, Làm nhẹ x2.
            _mLightMode.CheckedChanged += (s, e) => ApplyTimerInterval();
            _mAutoConfirmScene = new ToolStripMenuItem("Tự bấm đồng ý chuyển cảnh") { Checked = true, CheckOnClick = true };
            mCfg.DropDownItems.Add(_mUseF1Skill);
            mCfg.DropDownItems.Add(_mLightMode);
            mCfg.DropDownItems.Add(_mAutoConfirmScene);
            mCfg.DropDownItems.Add(new ToolStripSeparator());
            mCfg.DropDownItems.Add("Đồng bộ Lua && Cấu hình vào Game", null, (s, e) => DeployLuaConfig(true));
            mCfg.DropDownItems.Add("Test game", null, (s, e) => TestGameConnection());

            var mGLogin = new ToolStripMenuItem("G-Login");
            mGLogin.DropDownItems.Add("Quản lý profile...", null, (s, e) =>
                MessageBox.Show("Chế độ Kiếm Long 3D: Dùng Launcher.exe hoặc mở trực tiếp KL3DClient.exe để đăng nhập.", "G-Login"));

            var mHelp = new ToolStripMenuItem("Help");
            mHelp.DropDownItems.Add("Hướng dẫn sử dụng", null, (s, e) =>
                MessageBox.Show("1. Mở game Kiếm Long 3D.\n2. Mở Auto (chạy quyền Admin).\n3. Tích ô vuông trước tên nhân vật để Tạm dừng/Tiếp tục Auto.", "Hướng dẫn"));
            mHelp.DropDownItems.Add("Về chương trình", null, (s, e) =>
                MessageBox.Show("KiemLongAuto (GAutoFree UI)\nHỗ trợ: KL3DClient.exe (WuXiaShiJie WndClass)\nChống crash SEH + Lua Stack Guard", "Về chương trình"));
            mHelp.DropDownItems.Add(new ToolStripSeparator());
            _mShowLog = new ToolStripMenuItem("Hiện/Ẩn log")
            {
                Checked = true,
                CheckOnClick = true,
                ShortcutKeys = Keys.Control | Keys.Shift | Keys.L
            };
            _mShowLog.CheckedChanged += (s, e) => RelayoutForm();
            mHelp.DropDownItems.Add(_mShowLog);
            mHelp.DropDownItems.Add("Xóa bảng hash", null, (s, e) => { _lastPetSignature = ""; AppendLog("Đã xóa bảng cache trạng thái."); });
            mHelp.DropDownItems.Add("Xóa danh sách process", null, (s, e) => { _mem.Dispose(); ResetLuaState(); AppendLog("Đã làm mới kết nối tiến trình game."); });
            mHelp.DropDownItems.Add("Xuất file lỗi LoiDuLieu.txt", null, (s, e) => ExportLogFile());

            menu.Items.AddRange(new ToolStripItem[] { mSys, mUtil, mCfg, mGLogin, mHelp });
            MainMenuStrip = menu;
            Controls.Add(menu);
        }

        private void BuildTopCharPanel()
        {
            _lvChars = new ListView
            {
                Location = new Point(4, 26),
                Size = new Size(408, 126),
                View = View.Details,
                FullRowSelect = true,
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
                AppendLog(e.Item.Checked
                    ? "Đã BẬT auto cho nhân vật " + e.Item.Text
                    : "Đã TẠM DỪNG auto cho nhân vật " + e.Item.Text);
            };
            _toolTip.SetToolTip(_lvChars, "Tích ô vuông để BẬT auto cho nhân vật. Bỏ tích để TẠM DỪNG toàn bộ option.");
            Controls.Add(_lvChars);

            _btnQuickToggle = new Button { Text = "+", Location = new Point(4, 154), Size = new Size(20, 20), FlatStyle = FlatStyle.Flat };
            _btnQuickToggle.Click += (s, e) =>
            {
                _quickBarExpanded = !_quickBarExpanded;
                _btnQuickToggle.Text = _quickBarExpanded ? "-" : "+";
                RelayoutForm();
            };
            _toolTip.SetToolTip(_btnQuickToggle, "Mở rộng / ẩn bảng điều khiển nhanh (1:1, Gom, Mời đội, Bật/Tắt nhanh Nhặt/Pet/Theo/Skills).");

            _btnCollapseToggle = new Button { Text = "-", Location = new Point(392, 154), Size = new Size(20, 20), FlatStyle = FlatStyle.Flat };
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
                Size = new Size(408, 92),
                BackColor = Color.FromArgb(255, 250, 210),
                BorderStyle = BorderStyle.FixedSingle,
                Visible = false
            };

            Color orangeBtn = Color.FromArgb(245, 210, 150);
            Color pinkBtn = Color.FromArgb(238, 145, 240);

            var b11 = new Button { Text = "1:1", Location = new Point(4, 6), Size = new Size(48, 24), BackColor = orangeBtn, FlatStyle = FlatStyle.Flat };
            b11.Click += (s, e) => { _rdio11.Checked = true; AppendLog("Chế độ đánh: 1:1"); };
            _toolTip.SetToolTip(b11, "Đánh mục tiêu 1:1 (tập trung đánh từng quái một đến khi chết).");

            var bGom = new Button { Text = "Gom", Location = new Point(4, 34), Size = new Size(48, 24), BackColor = orangeBtn, FlatStyle = FlatStyle.Flat };
            bGom.Click += (s, e) => { _rdioGom.Checked = true; AppendLog("Chế độ đánh: Gom quái"); };
            _toolTip.SetToolTip(bGom, "Gom nhiều quái lại rồi đánh (theo số lượng đặt ở tab Tổng hợp).");

            var bKey = new Button { Text = "->Key", Location = new Point(56, 6), Size = new Size(50, 24), BackColor = orangeBtn, FlatStyle = FlatStyle.Flat };
            bKey.Click += (s, e) => { _rdioKey.Checked = true; AppendLog("Chế độ đánh: Theo Key (Đội trưởng)"); };
            _toolTip.SetToolTip(bKey, "Tự động đánh theo mục tiêu của Đội trưởng (Key).");

            var bTen = new Button { Text = "->Tên", Location = new Point(56, 34), Size = new Size(50, 24), BackColor = orangeBtn, FlatStyle = FlatStyle.Flat };
            bTen.Click += (s, e) => { _rdioTen.Checked = true; AppendLog("Chế độ đánh: Theo Tên chỉ định"); };
            _toolTip.SetToolTip(bTen, "Chỉ đánh quái hoặc mục tiêu có tên khớp ô ->Tên.");

            var bMoiDoi = new Button { Text = "Mời đội", Location = new Point(116, 6), Size = new Size(68, 24), BackColor = pinkBtn, FlatStyle = FlatStyle.Flat };
            bMoiDoi.Click += (s, e) =>
            {
                // Mời mục tiêu đang chọn vào đội (InviteTeam có trong bảng Lua API của KL3DClient)
                ExecSafeLua("pcall(function() local n = (type(GetCurrentSelectName)=='function') and GetCurrentSelectName() or nil; " +
                            "if n and n ~= '' and type(InviteTeam)=='function' then InviteTeam(n) end end)");
                AppendLog("Thực hiện: Mời mục tiêu đang chọn vào đội.");
            };
            _toolTip.SetToolTip(bMoiDoi, "Mời các nhân vật/mục tiêu xung quanh vào tổ đội.");

            var bTrieuTap = new Button { Text = "Triệu tập", Location = new Point(116, 34), Size = new Size(68, 24), BackColor = pinkBtn, FlatStyle = FlatStyle.Flat };
            bTrieuTap.Click += (s, e) => { ExecSafeLua("if Player and type(Player.GetPos)=='function' then local x,y=Player:GetPos(); if ShowSystemInfo then ShowSystemInfo(string.format('[GAutoFree] Trieu tap ve (%.0f, %.0f)', x or 0, y or 0)) end end"); AppendLog("Thực hiện: Triệu tập đồng đội về tọa độ hiện tại."); };
            _toolTip.SetToolTip(bTrieuTap, "Gọi các thành viên đang bật Tự theo di chuyển về vị trí của bạn.");

            var chkTuTheo = new CheckBox { Text = "Tự theo", Location = new Point(116, 64), AutoSize = true, Checked = _cboxTheoSau != null && _cboxTheoSau.Checked };
            chkTuTheo.CheckedChanged += (s, e) => { if (_cboxTheoSau != null) _cboxTheoSau.Checked = chkTuTheo.Checked; };
            _toolTip.SetToolTip(chkTuTheo, "Bật/tắt nhanh chế độ tự động theo sau Đội trưởng hoặc người chỉ định.");

            AddQuickToggleRow(_pnlQuickBar, 192, 5, "Nhặt", "Bật nhanh Tự nhặt vật phẩm", "Tắt nhanh Tự nhặt vật phẩm",
                () => { if (_cboxTuNhatVatPham != null) _cboxTuNhatVatPham.Checked = true; AppendLog("Bật nhanh: Tự nhặt vật phẩm"); },
                () => { if (_cboxTuNhatVatPham != null) _cboxTuNhatVatPham.Checked = false; AppendLog("Tắt nhanh: Tự nhặt vật phẩm"); });

            AddQuickToggleRow(_pnlQuickBar, 192, 26, "Pet", "Xuất Pet đang chọn", "Thu Pet (Không xuất)",
                () => { if (_cboXuatPet != null && _cboXuatPet.Items.Count > 1 && _cboXuatPet.SelectedIndex == 0) _cboXuatPet.SelectedIndex = 1; AppendLog("Bật nhanh: Tự xuất Pet"); },
                () => { if (_cboXuatPet != null) _cboXuatPet.SelectedIndex = 0; AppendLog("Tắt nhanh: Không xuất Pet"); });

            AddQuickToggleRow(_pnlQuickBar, 192, 47, "Theo", "Bật theo sau", "Tắt theo sau",
                () => { if (_cboxTheoSau != null) _cboxTheoSau.Checked = true; chkTuTheo.Checked = true; AppendLog("Bật nhanh: Theo sau"); },
                () => { if (_cboxTheoSau != null) _cboxTheoSau.Checked = false; chkTuTheo.Checked = false; AppendLog("Tắt nhanh: Theo sau"); });

            AddQuickToggleRow(_pnlQuickBar, 192, 68, "Skills", "Bật dùng skill đánh quái", "Tắt dùng skill đánh quái",
                () => { if (_cboxSkillOnOff != null) _cboxSkillOnOff.Checked = true; AppendLog("Bật nhanh: Dùng Skill"); },
                () => { if (_cboxSkillOnOff != null) _cboxSkillOnOff.Checked = false; AppendLog("Tắt nhanh: Dùng Skill"); });

            var lblSpeed = new Label { Text = "Tốc độ", Location = new Point(316, 8), AutoSize = true };
            var numSpeed = new NumericUpDown { Location = new Point(364, 5), Width = 38, Minimum = 1, Maximum = 10, Value = 8, BackColor = Color.FromArgb(215, 232, 248) };
            _numSpeed = numSpeed;
            numSpeed.ValueChanged += (s, e) => { ApplyTimerInterval(); AppendLog("Đặt tốc độ quét: " + numSpeed.Value + " (" + _timer.Interval + "ms)"); };
            _toolTip.SetToolTip(numSpeed, "Điều chỉnh tốc độ phản hồi của Auto (1 = chậm/nhẹ máy, 10 = nhanh nhất). Mặc định 8 = 180ms.");

            var lblGroup = new Label { Text = "Nhóm số", Location = new Point(310, 35), AutoSize = true };
            var numGroup = new NumericUpDown { Location = new Point(364, 32), Width = 38, Minimum = 1, Maximum = 20, Value = 4, BackColor = Color.FromArgb(215, 232, 248) };
            _toolTip.SetToolTip(numGroup, "Đặt số hiệu nhóm để đồng bộ thao tác nhiều nhân vật cùng nhóm.");

            var bMuaGio = new Button { Text = "Mua giờ", Location = new Point(332, 60), Size = new Size(70, 24), BackColor = Color.FromArgb(255, 75, 10), ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            bMuaGio.Click += (s, e) => MessageBox.Show("Phiên bản GAutoFree - Kiếm Long 3D miễn phí hoàn toàn.", "Thông tin");
            _toolTip.SetToolTip(bMuaGio, "Thông tin bản quyền (Miễn phí cho Kiếm Long 3D).");

            _pnlQuickBar.Controls.AddRange(new Control[] { b11, bGom, bKey, bTen, bMoiDoi, bTrieuTap, chkTuTheo, lblSpeed, numSpeed, lblGroup, numGroup, bMuaGio });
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
                Size = new Size(410, 368)
            };

            _tabMain.TabPages.Add(BuildTabTongHop());
            _tabMain.TabPages.Add(BuildTabKyNang());
            _tabMain.TabPages.Add(BuildTabVatPham());
            _tabMain.TabPages.Add(BuildTabThuongNhan());
            _tabMain.TabPages.Add(BuildTabNhiemVu());
            _tabMain.TabPages.Add(BuildTabTienIch());

            Controls.Add(_tabMain);
        }

        private TabPage BuildTabTongHop()
        {
            var tab = new TabPage("Tổng hợp");

            _cboxDanhQuai = new CheckBox { Text = "Đánh quái", Location = new Point(8, 8), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _cboxNoKS = new CheckBox { Text = "KS", Checked = true, Location = new Point(108, 8), AutoSize = true };
            _cboxBanKinh = new CheckBox { Text = "Bán kính", Location = new Point(150, 8), AutoSize = true };
            _numBanKinh = new NumericUpDown { Location = new Point(220, 6), Width = 44, Maximum = 300, Value = 0, BackColor = Color.FromArgb(215, 232, 248) };
            var lblTam = new Label { Text = "Tâm đánh", Location = new Point(272, 9), AutoSize = true };
            _numTamDanh = new NumericUpDown { Location = new Point(332, 6), Width = 48, Maximum = 300, Value = 20, BackColor = Color.FromArgb(215, 232, 248) };
            tab.Controls.AddRange(new Control[] { _cboxDanhQuai, _cboxNoKS, _cboxBanKinh, _numBanKinh, lblTam, _numTamDanh });

            var pnlMode = new Panel { Location = new Point(4, 30), Size = new Size(394, 26) };
            _rdio11 = new RadioButton { Text = "1:1", Checked = true, Location = new Point(4, 3), AutoSize = true };
            _rdioGom = new RadioButton { Text = "Gom", Location = new Point(48, 3), AutoSize = true };
            _numGom = new NumericUpDown { Location = new Point(96, 1), Width = 38, Minimum = 1, Maximum = 20, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            _rdioKey = new RadioButton { Text = "->Key", Location = new Point(140, 3), AutoSize = true };
            _rdioTen = new RadioButton { Text = "->Tên", Location = new Point(195, 3), AutoSize = true };
            _txtTargetName = new TextBox { Location = new Point(248, 2), Width = 72, BackColor = Color.FromArgb(215, 232, 248) };
            _cboxOnlyPet = new CheckBox { Text = "Only pet", Location = new Point(325, 4), AutoSize = true };
            pnlMode.Controls.AddRange(new Control[] { _rdio11, _rdioGom, _numGom, _rdioKey, _rdioTen, _txtTargetName, _cboxOnlyPet });
            tab.Controls.Add(pnlMode);

            var lblMap = new Label { Text = "Map", Location = new Point(8, 63), AutoSize = true };
            _cboMap = new ComboBox { Location = new Point(36, 59), Width = 78, DropDownStyle = ComboBoxStyle.DropDown, BackColor = Color.FromArgb(215, 232, 248) };
            _cboMap.Items.AddRange(new object[]
            {
                "0 - Lạc Dương", "1 - Tô Châu", "2 - Đại Lý", "4 - Thái Hồ", "5 - Kính Hồ",
                "6 - Vô Lượng Sơn", "7 - Kiếm Các", "8 - Đôn Hoàng", "18 - Nhạn Nam",
                "19 - Nhạn Bắc", "20 - Thảo Nguyên", "24 - Nhĩ Hải", "186 - Lâu Lan"
            });
            _numTrainX = new NumericUpDown { Location = new Point(116, 59), Width = 42, Maximum = 1024, Value = 255, BackColor = Color.FromArgb(215, 232, 248) };
            _numTrainY = new NumericUpDown { Location = new Point(160, 59), Width = 42, Maximum = 1024, Value = 255, BackColor = Color.FromArgb(215, 232, 248) };
            var btnLayToaDo = new Button { Text = "Lấy tọa độ", Location = new Point(204, 58), Size = new Size(68, 22), BackColor = Color.FromArgb(255, 224, 178), FlatStyle = FlatStyle.Flat };
            btnLayToaDo.Click += (s, e) => FetchCurrentMapAndCoords();
            var btnLenBai = new Button { Text = "Lên bãi", Location = new Point(275, 58), Size = new Size(58, 22), BackColor = Color.FromArgb(200, 230, 201), FlatStyle = FlatStyle.Flat };
            btnLenBai.Click += (s, e) => MoveToTrainSpot();
            var btnHoiPhuc = new Button { Text = "Hồi phục", Location = new Point(336, 58), Size = new Size(62, 22), BackColor = Color.FromArgb(200, 230, 201), FlatStyle = FlatStyle.Flat };
            btnHoiPhuc.Click += (s, e) => TriggerManualHeal();
            tab.Controls.AddRange(new Control[] { lblMap, _cboMap, _numTrainX, _numTrainY, btnLayToaDo, btnLenBai, btnHoiPhuc });

            var pnlFollow = new Panel { Location = new Point(4, 88), Size = new Size(394, 26) };
            _cboxTheoSau = new CheckBox { Text = "Theo sau", Location = new Point(4, 4), AutoSize = true };
            _numTheoSau = new NumericUpDown { Location = new Point(78, 2), Width = 42, Minimum = 1, Maximum = 100, Value = 10 };
            _rdioTheoDoiTruong = new RadioButton { Text = "Đội trưởng", Checked = true, Location = new Point(126, 4), AutoSize = true };
            _rdioTheoTen = new RadioButton { Text = "Tên", Location = new Point(210, 4), AutoSize = true };
            _txtFollowName = new TextBox { Location = new Point(256, 2), Width = 132, BackColor = Color.FromArgb(215, 232, 248) };
            pnlFollow.Controls.AddRange(new Control[] { _cboxTheoSau, _numTheoSau, _rdioTheoDoiTruong, _rdioTheoTen, _txtFollowName });
            tab.Controls.Add(pnlFollow);

            Color blueBg = Color.FromArgb(215, 232, 248);

            var grpPet = new GroupBox { Text = "Phục Hồi và Chăm sóc Pet", Location = new Point(6, 118), Size = new Size(390, 82) };
            var lblHP = new Label { Text = "HP", Location = new Point(8, 22), AutoSize = true };
            _numHP = new NumericUpDown { Location = new Point(32, 19), Width = 42, Maximum = 99, Value = 0, BackColor = blueBg };
            _toolTip.SetToolTip(_numHP, "Mốc %HP tự ăn máu (0 = tắt).");
            _cboxCongSinh = new CheckBox { Text = "C.Sinh", Location = new Point(82, 21), AutoSize = true };
            _toolTip.SetToolTip(_cboxCongSinh, "Tự động dùng kỹ năng Cộng Sinh của Pet CS để hồi máu.");
            _cboPetCS = new ComboBox { Location = new Point(142, 18), Width = 86, DropDownStyle = ComboBoxStyle.DropDownList, BackColor = blueBg };
            _cboPetCS.Items.AddRange(new object[] { "Không có" }); _cboPetCS.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboPetCS, "Chọn Pet dùng kỹ năng Cộng Sinh.");
            var lblXuat = new Label { Text = "Xuất Pet", Location = new Point(234, 22), AutoSize = true };
            _cboXuatPet = new ComboBox { Location = new Point(290, 18), Width = 92, DropDownStyle = ComboBoxStyle.DropDownList, BackColor = blueBg };
            _cboXuatPet.Items.AddRange(new object[] { "Không xuất" }); _cboXuatPet.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboXuatPet, "Chọn Pet tự động xuất chiến (mặc định: Không xuất).");

            var lblMP = new Label { Text = "MP", Location = new Point(8, 50), AutoSize = true };
            _numMP = new NumericUpDown { Location = new Point(32, 47), Width = 42, Maximum = 99, Value = 0, BackColor = blueBg };
            _toolTip.SetToolTip(_numMP, "Mốc %MP tự ăn mana (0 = tắt).");
            _cboxHuyetTe = new CheckBox { Text = "H. Tế", Location = new Point(82, 49), AutoSize = true };
            _toolTip.SetToolTip(_cboxHuyetTe, "Tự động dùng kỹ năng Huyết Tế của Pet HT để hồi mana.");
            _cboPetHT = new ComboBox { Location = new Point(142, 46), Width = 86, DropDownStyle = ComboBoxStyle.DropDownList, BackColor = blueBg };
            _cboPetHT.Items.AddRange(new object[] { "Không có" }); _cboPetHT.SelectedIndex = 0;
            _toolTip.SetToolTip(_cboPetHT, "Chọn Pet dùng kỹ năng Huyết Tế.");
            var lblPet = new Label { Text = "Pet", Location = new Point(234, 50), AutoSize = true };
            _numPetHP = new NumericUpDown { Location = new Point(262, 47), Width = 42, Maximum = 99, Value = 0, BackColor = blueBg };
            _toolTip.SetToolTip(_numPetHP, "Mốc %HP tự hồi máu cho Pet (0 = tắt).");
            _cboxTuAOE = new CheckBox { Text = "Tự AOE", Location = new Point(312, 49), AutoSize = true };
            _toolTip.SetToolTip(_cboxTuAOE, "Tự động kích hoạt kỹ năng AOE / Gầm của Pet khi đánh quái.");
            grpPet.Controls.AddRange(new Control[] { lblHP, _numHP, _cboxCongSinh, _cboPetCS, lblXuat, _cboXuatPet, lblMP, _numMP, _cboxHuyetTe, _cboPetHT, lblPet, _numPetHP, _cboxTuAOE });
            tab.Controls.Add(grpPet);

            var grpNM = new GroupBox { Location = new Point(6, 204), Size = new Size(390, 108) };
            _cboxNMBuff = new CheckBox { Text = "Buff Nga My", Location = new Point(8, 14), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _toolTip.SetToolTip(_cboxNMBuff, "Bật/tắt chế độ tự động Buff máu Nga My (Thanh Tâm / Phật Quang).");
            _cboxNMChonMucTieu = new CheckBox { Text = "Chọn mục tiêu khi Buff", Location = new Point(112, 14), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMChonMucTieu, "Tự chọn mục tiêu đồng đội hoặc Pet trước khi thi triển Thanh Tâm.");
            var lblPV = new Label { Text = "Phạm vi", Location = new Point(276, 15), AutoSize = true };
            _numNMPhamVi = new NumericUpDown { Location = new Point(328, 12), Width = 48, Maximum = 100, Value = 25, BackColor = blueBg };
            _toolTip.SetToolTip(_numNMPhamVi, "Phạm vi tối đa (mét) để tìm đồng đội cần buff.");

            _cboxNMBanThan = new CheckBox { Text = "Ư.tiên b.thân", Location = new Point(8, 42), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMBanThan, "Ưu tiên buff máu bản thân trước khi buff đồng đội.");
            _numNMBanThan = new NumericUpDown { Location = new Point(100, 39), Width = 42, Maximum = 99, Value = 80, BackColor = blueBg };
            var lblPty = new Label { Text = "Party", Location = new Point(148, 43), AutoSize = true };
            _numNMParty = new NumericUpDown { Location = new Point(182, 39), Width = 42, Maximum = 99, Value = 80, BackColor = blueBg };
            _toolTip.SetToolTip(_numNMParty, "Ngưỡng %HP của thành viên tổ đội cần buff.");
            _cboxNMPet = new CheckBox { Text = "Pet", Location = new Point(232, 42), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMPet, "Tự động buff máu cho Pet khi %HP Pet xuống dưới ngưỡng.");
            _numNMPet = new NumericUpDown { Location = new Point(276, 39), Width = 42, Maximum = 99, Value = 65, BackColor = blueBg };
            _cboxNMCustomList = new CheckBox { Text = "", Location = new Point(332, 42), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMCustomList, "Bật buff theo danh sách phụ.");
            var btnNmCustom = new Button { Text = "DS", Location = new Point(352, 39), Size = new Size(26, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnNmCustom.Click += (s, e) => EditItemListDialog("Danh sách phụ Buff Nga My (cách nhau dấu phẩy)", ref _nmCustomBuffList);
            _toolTip.SetToolTip(btnNmCustom, "Cài đặt danh sách nhân vật ưu tiên buff thêm.");

            _cboxNMDanhSach = new CheckBox { Text = "D.sách", Location = new Point(8, 70), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMDanhSach, "Buff cho các nhân vật trong danh sách riêng.");
            var btnNmDs = new Button { Text = "DS", Location = new Point(70, 68), Size = new Size(24, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnNmDs.Click += (s, e) => EditItemListDialog("Danh sách nhân vật Buff Nga My (cách nhau dấu phẩy)", ref _nmBuffList);
            _toolTip.SetToolTip(btnNmDs, "Mở danh sách nhân vật cần Buff Nga My.");
            _cboxNMQuanDoan = new CheckBox { Text = "Q.đoàn", Location = new Point(100, 70), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMQuanDoan, "Tự động buff cho người cùng bang / quân đoàn.");
            _cboxNMPQuang = new CheckBox { Text = "P.Quang", Location = new Point(164, 70), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMPQuang, "Tự động thi triển Phật Quang Phổ Chiếu theo chu kỳ giây.");
            _numNMPQuangSec = new NumericUpDown { Location = new Point(228, 67), Width = 42, Maximum = 300, Value = 80, BackColor = blueBg };
            var lblSec = new Label { Text = "s", Location = new Point(272, 71), AutoSize = true };
            _cboxNMUuTienBoc = new CheckBox { Text = "Ư.tiên bọc", Location = new Point(288, 70), AutoSize = true };
            _toolTip.SetToolTip(_cboxNMUuTienBoc, "Ưu tiên giữ máu / bọc cho mục tiêu yếu nhất.");

            grpNM.Controls.AddRange(new Control[] {
                _cboxNMBuff, _cboxNMChonMucTieu, lblPV, _numNMPhamVi,
                _cboxNMBanThan, _numNMBanThan, lblPty, _numNMParty, _cboxNMPet, _numNMPet, _cboxNMCustomList, btnNmCustom,
                _cboxNMDanhSach, btnNmDs, _cboxNMQuanDoan, _cboxNMPQuang, _numNMPQuangSec, lblSec, _cboxNMUuTienBoc
            });
            tab.Controls.Add(grpNM);

            return tab;
        }

        private TabPage BuildTabKyNang()
        {
            var tab = new TabPage("Kỹ năng");

            var pnlHdr1 = new Panel { Location = new Point(4, 6), Size = new Size(392, 24), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxSkillOnOff = new CheckBox { Text = "Dùng skill đánh quái (F1 - F10)", Checked = true, Location = new Point(8, 3), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            pnlHdr1.Controls.Add(_cboxSkillOnOff);

            var pnlF = new Panel { Location = new Point(4, 32), Size = new Size(392, 92), BorderStyle = BorderStyle.FixedSingle };
            for (int i = 0; i < 10; i++)
            {
                _cboxFSlots[i] = new CheckBox
                {
                    Text = "F" + (i + 1),
                    Checked = (i < 5),
                    Location = new Point(12 + (i % 5) * 74, 8 + (i / 5) * 26),
                    AutoSize = true
                };
                pnlF.Controls.Add(_cboxFSlots[i]);
            }
            var lblD = new Label { Text = "Delay giữa các chiêu (ms):", Location = new Point(12, 64), AutoSize = true };
            _numSkillDelay = new NumericUpDown { Location = new Point(165, 61), Width = 68, Minimum = 200, Maximum = 10000, Increment = 100, Value = 900 };
            pnlF.Controls.AddRange(new Control[] { lblD, _numSkillDelay });

            var pnlHdr2 = new Panel { Location = new Point(4, 130), Size = new Size(392, 24), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxBuffHoTro = new CheckBox { Text = "Buff hỗ trợ", Checked = true, Location = new Point(8, 3), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _toolTip.SetToolTip(_cboxBuffHoTro, "Buff hỗ trợ: đặt kỹ năng buff vào ô F6-F10 và tích ô tương ứng để Auto tự xoay vòng.");
            pnlHdr2.Controls.Add(_cboxBuffHoTro);

            var pnlHdr3 = new Panel { Location = new Point(4, 158), Size = new Size(392, 24), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxAutoPK = new CheckBox { Text = "Tự vệ đánh trả và Skill khi PK", Location = new Point(8, 3), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _toolTip.SetToolTip(_cboxAutoPK, "Chưa hỗ trợ trên Kiếm Long: game không mở API đọc người đang tấn công mình.");
            _cboxAutoPK.Enabled = false;
            pnlHdr3.Controls.Add(_cboxAutoPK);

            tab.Controls.AddRange(new Control[] { pnlHdr1, pnlF, pnlHdr2, pnlHdr3 });
            return tab;
        }

        private TabPage BuildTabVatPham()
        {
            var tab = new TabPage("Vật phẩm");

            _cboxTuNhatVatPham = new CheckBox { Text = "Tự nhặt vật phẩm", Location = new Point(8, 10), AutoSize = true };
            _toolTip.SetToolTip(_cboxTuNhatVatPham, "Bật tắt chức năng tự nhặt bọc");
            _numNhatRange = new NumericUpDown { Location = new Point(128, 8), Width = 44, Maximum = 100, Value = 30, BackColor = Color.FromArgb(215, 232, 248) };
            _toolTip.SetToolTip(_numNhatRange, "Phạm vi tự chạy lại nhặt bọc (mét).");

            _rdioNhatHet = new RadioButton { Text = "Nhặt hết", Checked = true, Location = new Point(22, 34), AutoSize = true };
            _toolTip.SetToolTip(_rdioNhatHet, "Nhặt toàn bộ vật phẩm rơi ra từ quái.");

            _rdioNhatHetTru = new RadioButton { Text = "Nhặt hết trừ", Location = new Point(22, 58), AutoSize = true };
            _toolTip.SetToolTip(_rdioNhatHetTru, "Nhặt tất cả vật phẩm ngoại trừ các món trong danh sách loại trừ.");
            var btnDsTru = new Button { Text = "DS", Location = new Point(146, 56), Size = new Size(26, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsTru.Click += (s, e) => EditItemListDialog("Danh sách không nhặt (cách nhau dấu phẩy)", ref _lootExcludeList);
            _toolTip.SetToolTip(btnDsTru, "Mở danh sách vật phẩm không nhặt.");

            _rdioNhatTheoDS = new RadioButton { Text = "Theo danh sách", Location = new Point(22, 82), AutoSize = true };
            _toolTip.SetToolTip(_rdioNhatTheoDS, "Chỉ nhặt những vật phẩm có tên nằm trong danh sách.");
            var btnDsNhat = new Button { Text = "DS", Location = new Point(146, 80), Size = new Size(26, 20), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsNhat.Click += (s, e) => EditItemListDialog("Danh sách chỉ nhặt (cách nhau dấu phẩy)", ref _lootIncludeList);
            _toolTip.SetToolTip(btnDsNhat, "Mở danh sách vật phẩm cần nhặt.");

            _cboxHuyVatPham = new CheckBox { Text = "Hủy vật phẩm", Location = new Point(8, 110), AutoSize = true };
            _toolTip.SetToolTip(_cboxHuyVatPham, "Tự động hủy các vật phẩm nằm trong danh sách hủy khi đang train.");
            var btnHuyNgay = new Button { Text = "Hủy", Location = new Point(112, 107), Size = new Size(34, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(210, 245, 210) };
            btnHuyNgay.Click += (s, e) => RunDiscardItemsNow();
            _toolTip.SetToolTip(btnHuyNgay, "Bấm nút này auto sẽ lập tức hủy các vật phẩm trong danh sách cài đặt kế bên");
            var btnDsHuy = new Button { Text = "DS", Location = new Point(148, 107), Size = new Size(26, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsHuy.Click += (s, e) => EditItemListDialog("Danh sách vật phẩm cần Hủy (cách nhau dấu phẩy)", ref _discardList);
            _toolTip.SetToolTip(btnDsHuy, "Cài đặt danh sách tên vật phẩm tự động hủy.");

            _cboxDanhSachBan = new CheckBox { Text = "Danh sách bán", Location = new Point(8, 136), AutoSize = true };
            _toolTip.SetToolTip(_cboxDanhSachBan, "Tự động bán các vật phẩm trong danh sách khi mở NPC Thương tiệm.");
            var btnBanNgay = new Button { Text = "Bán", Location = new Point(112, 133), Size = new Size(34, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(210, 245, 210) };
            // Sửa lỗi: bản cũ gọi RecycleShop_EnterSell (sạp thu mua của người chơi) và bỏ qua danh sách bán.
            btnBanNgay.Click += (s, e) => RunSellItemsNow(true);
            _toolTip.SetToolTip(btnBanNgay, "Bấm nút này để bán ngay các vật phẩm trong danh sách (khi đang mở tiệm tạp hóa).");
            var btnDsBan = new Button { Text = "DS", Location = new Point(148, 133), Size = new Size(26, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsBan.Click += (s, e) => EditItemListDialog("Danh sách vật phẩm cần Bán (cách nhau dấu phẩy)", ref _sellList);
            _toolTip.SetToolTip(btnDsBan, "Cài đặt danh sách tên vật phẩm tự động bán.");

            _cboxHuyDoDom = new CheckBox { Text = "Hủy trang bị dỏm", Location = new Point(8, 162), AutoSize = true };
            _toolTip.SetToolTip(_cboxHuyDoDom, "Tự động hủy trang bị trắng/phẩm chất thấp rơi ra.");
            _cboxGiuVK = new CheckBox { Text = "Giữ VK", Location = new Point(122, 162), AutoSize = true };
            _toolTip.SetToolTip(_cboxGiuVK, "Không hủy vũ khí khi bật Hủy trang bị dỏm.");
            _cboxDayThungVeThanh = new CheckBox { Text = "Đầy thùng về thành", Location = new Point(8, 188), AutoSize = true };
            _toolTip.SetToolTip(_cboxDayThungVeThanh, "Túi đầy: ngưng đánh và chạy về Thành của mình (số bản đồ ở tab Thương nhân).");
            _cboxDayNgung = new CheckBox { Text = "Đầy - ngưng", Location = new Point(8, 214), AutoSize = true };
            _toolTip.SetToolTip(_cboxDayNgung, "Tạm ngưng đánh khi thùng đồ đầy trong số phút cài đặt.");
            _numDayNgungPhut = new NumericUpDown { Location = new Point(98, 212), Width = 40, Minimum = 1, Maximum = 60, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            var lblPhut = new Label { Text = "phút", Location = new Point(142, 215), AutoSize = true };

            var grpVP = new GroupBox { Text = "Vật phẩm", Location = new Point(182, 8), Size = new Size(212, 290) };
            var btnMuaDo = new Button { Text = "+", Location = new Point(10, 22), Size = new Size(18, 18), FlatStyle = FlatStyle.Flat };
            var lblMua = new Label { Text = "Mua đồ", Location = new Point(32, 24), AutoSize = true };
            btnMuaDo.Click += (s, e) => MessageBox.Show("Chưa hỗ trợ trên Kiếm Long: cần dữ liệu cửa hàng NPC.", "Mua đồ");
            _toolTip.SetToolTip(btnMuaDo, "Mở rộng cài đặt tự mua vật phẩm (máu, mana, phù) khi về thành.");

            var btnDungItem = new Button { Text = "+", Location = new Point(10, 48), Size = new Size(18, 18), FlatStyle = FlatStyle.Flat };
            var lblDung = new Label { Text = "Dùng item theo thời gian", Location = new Point(32, 50), AutoSize = true };
            btnDungItem.Click += (s, e) => MessageBox.Show("Chưa hỗ trợ trên Kiếm Long.", "Dùng item theo thời gian");
            _toolTip.SetToolTip(btnDungItem, "Mở rộng cài đặt tự động sử dụng vật phẩm theo thời gian.");
            grpVP.Controls.AddRange(new Control[] { btnMuaDo, lblMua, btnDungItem, lblDung });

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
            var lblChay = new Label { Text = "Chạy", Location = new Point(260, 22), AutoSize = true };
            _numTNLuot = new NumericUpDown { Location = new Point(296, 19), Width = 42, Maximum = 99, Value = 8 };
            var lblLuot = new Label { Text = "lượt", Location = new Point(342, 22), AutoSize = true };

            var btnDi = new Button { Text = "ĐI", Location = new Point(8, 56), Size = new Size(46, 28), BackColor = Color.LightGreen, FlatStyle = FlatStyle.Flat };
            btnDi.Click += (s, e) => { _cboxTNFullAuto.Checked = true; PushModuleConfig(true); AppendLog("Thương nhân: BẮT ĐẦU chạy."); };
            var btnHuong = new Button { Text = "Hướng nào?", Location = new Point(58, 56), Size = new Size(82, 28), BackColor = Color.FromArgb(225, 245, 254), FlatStyle = FlatStyle.Flat };
            var btnDung = new Button { Text = "Dừng", Location = new Point(144, 56), Size = new Size(56, 28), BackColor = Color.OrangeRed, ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            btnDung.Click += (s, e) => { _cboxTNFullAuto.Checked = false; PushModuleConfig(true); AppendLog("Thương nhân: DỪNG."); };
            btnHuong.Click += (s, e) =>
            {
                if (!EnsureAutoLuaLoaded()) { AppendLog("Chưa nạp được AutoLua vào game."); return; }
                string r = _mem.QueryLua(string.Format("__KL3D_OUT = GAutoAdapter.DescribePath({0}, {1})", (int)_numHomeCity.Value, (int)_numFriendCity.Value));
                AppendLog("Đường đi: " + (string.IsNullOrEmpty(r) ? "(không có dữ liệu)" : r));
            };
            var btnVe = new Button { Text = "VỀ", Location = new Point(204, 56), Size = new Size(46, 28), BackColor = Color.LightGreen, FlatStyle = FlatStyle.Flat };
            var btnXoa = new Button { Text = "Xóa dữ liệu", Location = new Point(254, 56), Size = new Size(82, 28), BackColor = Color.FromArgb(225, 245, 254), FlatStyle = FlatStyle.Flat };
            btnVe.Click += (s, e) => { ExecSafeLua("if ModThuongNhan and ModThuongNhan.GoHome then ModThuongNhan.GoHome() end"); AppendLog("Thương nhân: quay VỀ thành của mình."); };
            btnXoa.Click += (s, e) => { ExecSafeLua("if ModThuongNhan and ModThuongNhan.Reset then ModThuongNhan.Reset() end"); AppendLog("Thương nhân: đã xóa dữ liệu lượt chạy."); };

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
            _toolTip.SetToolTip(_numTNLuot, "Số lượt trả phiếu (0 = không giới hạn).");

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
            tab.Controls.Add(grpTN);
            return tab;
        }

        private TabPage BuildTabNhiemVu()
        {
            var tab = new TabPage("Nhiệm vụ");

            _cboxDatLich = new CheckBox { Text = "Đặt lịch", Location = new Point(24, 6), AutoSize = true, ForeColor = Color.Magenta, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _cboxNVAutoPK = new CheckBox { Text = "Auto PK", Location = new Point(140, 6), AutoSize = true, ForeColor = Color.Magenta, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            tab.Controls.AddRange(new Control[] { _cboxDatLich, _cboxNVAutoPK });

            int y = 30;
            _cboxKhoangDuoc = AddQuestRow(tab, ref y, false, "Khoáng + Dược", 24, out _cboxNhatTuyet, "Nhặt tuyết", 140, out _cboxDungIm, "Đứng im", 225, out _cboxTrongTrot, "Trồng Trọt", 295);
            _cboxAcTac = AddQuestRow(tab, ref y, true, "Ác Tặc", 24, out _cboxAcBa, "Ác Bá (môn phái)", 140, out _cboxLinhThu, "Linh Thú", 268);
            _cboxTrungAc = AddQuestRow(tab, ref y, false, "Trừng Ác", 24, out _cboxTanThu, "Lv28 - 40", 140, out _cboxBTD, "Mở Tàng Bảo Đồ", 268);
            _cboxLuyenKim = AddQuestRow(tab, ref y, true, "Luyện Kim", 24, out _cboxXayDung, "Xây Dựng", 140, out _cboxTuBaoBon, "Tụ Bảo Bồn", 268);
            _cboxBachHoaDuyen = AddQuestRow(tab, ref y, false, "Bách Hoa Duyên", 24, out _cboxTuDuongCon, "Tu Dưỡng Con", 268);
            _cboxTangKinhCac = AddQuestRow(tab, ref y, true, "Tàng Kinh Các", 24, out _cboxKyCuoc, "Kỳ Cuộc", 140, out _cboxPHLM, "PHLM", 268);
            _cboxQSM = AddQuestRow(tab, ref y, false, "Quest Sư Môn", 24, out _cboxCauPhuc, "Cầu Phúc", 140, out _cboxCauNguyen, "Cầu Nguyện", 268);
            _cboxDoatBaoRuong = AddQuestRow(tab, ref y, true, "Đoạt Bảo Rương", 24, out _cboxPMP, "Phiêu Miễu Phong", 140, out _cboxLLTB, "LL Tầm Bảo", 268);
            _cboxQ1 = AddQuestRow(tab, ref y, false, "Q1 Tô Châu", 24, out _cboxQ2, "Q2 Tô Châu", 140);
            _cboxYTO = AddQuestRow(tab, ref y, true, "YTO", 24);

            // Các nhiệm vụ của GAuto/GAutoFree cần kịch bản hội thoại NPC riêng của TLBB, chưa có dữ liệu cho Kiếm Long
            // => khóa lại để không gây hiểu nhầm là đang chạy.
            foreach (var cb in new[] { _cboxDatLich, _cboxNVAutoPK, _cboxNhatTuyet, _cboxLinhThu, _cboxTrungAc, _cboxTanThu, _cboxBTD,
                                       _cboxLuyenKim, _cboxXayDung, _cboxTuBaoBon, _cboxBachHoaDuyen, _cboxTuDuongCon, _cboxTangKinhCac,
                                       _cboxKyCuoc, _cboxPHLM, _cboxQSM, _cboxCauPhuc, _cboxCauNguyen, _cboxDoatBaoRuong, _cboxPMP,
                                       _cboxLLTB, _cboxQ1, _cboxQ2, _cboxYTO })
            {
                cb.Enabled = false;
                _toolTip.SetToolTip(cb, "Chưa hỗ trợ trên Kiếm Long (cần dữ liệu NPC & hội thoại nhiệm vụ).");
            }
            _toolTip.SetToolTip(_cboxKhoangDuoc, "Tuần tra các điểm khoáng/dược (bảng KhoangDuoc) trên bản đồ đang chọn ở tab Tổng hợp.");
            _toolTip.SetToolTip(_cboxDungIm, "Chỉ đứng tại điểm khoáng/dược gần nhất, không tuần tra.");
            _toolTip.SetToolTip(_cboxTrongTrot, "Chưa tự trồng được: game không mở API ô ruộng.");
            _toolTip.SetToolTip(_cboxAcTac, "Tuần tra & đánh tại các điểm Ác Tặc (bảng ATAB).");
            _toolTip.SetToolTip(_cboxAcBa, "Tuần tra & đánh tại các điểm Ác Bá thuộc bản đồ môn phái hiện tại.");

            return tab;
        }

        private CheckBox AddQuestRow(TabPage tab, ref int y, bool grayBg, string t1, int x1)
        {
            var p = new Panel { Location = new Point(2, y), Size = new Size(396, 24), BackColor = grayBg ? Color.FromArgb(200, 200, 200) : SystemColors.Control };
            var c1 = new CheckBox { Text = t1, Location = new Point(x1, 3), AutoSize = true };
            p.Controls.Add(c1);
            tab.Controls.Add(p);
            y += 25;
            return c1;
        }

        private CheckBox AddQuestRow(TabPage tab, ref int y, bool grayBg, string t1, int x1, out CheckBox c2, string t2, int x2)
        {
            var p = new Panel { Location = new Point(2, y), Size = new Size(396, 24), BackColor = grayBg ? Color.FromArgb(200, 200, 200) : SystemColors.Control };
            var c1 = new CheckBox { Text = t1, Location = new Point(x1, 3), AutoSize = true };
            c2 = new CheckBox { Text = t2, Location = new Point(x2, 3), AutoSize = true };
            p.Controls.AddRange(new Control[] { c1, c2 });
            tab.Controls.Add(p);
            y += 25;
            return c1;
        }

        private CheckBox AddQuestRow(TabPage tab, ref int y, bool grayBg, string t1, int x1, out CheckBox c2, string t2, int x2, out CheckBox c3, string t3, int x3)
        {
            var p = new Panel { Location = new Point(2, y), Size = new Size(396, 24), BackColor = grayBg ? Color.FromArgb(200, 200, 200) : SystemColors.Control };
            var c1 = new CheckBox { Text = t1, Location = new Point(x1, 3), AutoSize = true };
            c2 = new CheckBox { Text = t2, Location = new Point(x2, 3), AutoSize = true };
            c3 = new CheckBox { Text = t3, Location = new Point(x3, 3), AutoSize = true };
            p.Controls.AddRange(new Control[] { c1, c2, c3 });
            tab.Controls.Add(p);
            y += 25;
            return c1;
        }

        private CheckBox AddQuestRow(TabPage tab, ref int y, bool grayBg, string t1, int x1, out CheckBox c2, string t2, int x2, out CheckBox c3, string t3, int x3, out CheckBox c4, string t4, int x4)
        {
            var p = new Panel { Location = new Point(2, y), Size = new Size(396, 24), BackColor = grayBg ? Color.FromArgb(200, 200, 200) : SystemColors.Control };
            var c1 = new CheckBox { Text = t1, Location = new Point(x1, 3), AutoSize = true };
            c2 = new CheckBox { Text = t2, Location = new Point(x2, 3), AutoSize = true };
            c3 = new CheckBox { Text = t3, Location = new Point(x3, 3), AutoSize = true };
            c4 = new CheckBox { Text = t4, Location = new Point(x4, 3), AutoSize = true };
            p.Controls.AddRange(new Control[] { c1, c2, c3, c4 });
            tab.Controls.Add(p);
            y += 25;
            return c1;
        }

        private TabPage BuildTabTienIch()
        {
            var tab = new TabPage("Tiện ích");

            var p1 = new Panel { Location = new Point(4, 6), Size = new Size(392, 24), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxAutoChat = new CheckBox { Text = "Tự rao chat mỗi", Location = new Point(10, 3), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            _numChatSec = new NumericUpDown { Location = new Point(132, 1), Width = 48, Minimum = 10, Maximum = 3600, Value = 180, BackColor = Color.FromArgb(215, 232, 248) };
            var lblChatS = new Label { Text = "giây", Location = new Point(184, 5), AutoSize = true };
            _txtChatMsg = new TextBox { Location = new Point(218, 1), Width = 168, BackColor = Color.FromArgb(215, 232, 248) };
            _toolTip.SetToolTip(_txtChatMsg, "Nội dung tự rao (kênh lân cận).");
            p1.Controls.AddRange(new Control[] { _cboxAutoChat, _numChatSec, lblChatS, _txtChatMsg });

            var grpDead = new GroupBox { Text = "Sau khi chết", Location = new Point(4, 38), Size = new Size(392, 54), BackColor = Color.FromArgb(215, 215, 215) };
            _rdioChetTreo = new RadioButton { Text = "Treo", Location = new Point(12, 22), AutoSize = true };
            _rdioChetOut = new RadioButton { Text = "Out game", Location = new Point(74, 22), AutoSize = true };
            _rdioChetLenBai = new RadioButton { Text = "Lên bãi", Checked = true, Location = new Point(156, 22), AutoSize = true };
            _cboxThoatXacSau = new CheckBox { Text = "Thoát xác sau", Location = new Point(226, 22), AutoSize = true };
            _numThoatXacSec = new NumericUpDown { Location = new Point(324, 20), Width = 42, Maximum = 300, Value = 20, BackColor = Color.FromArgb(215, 232, 248) };
            grpDead.Controls.AddRange(new Control[] { _rdioChetTreo, _rdioChetOut, _rdioChetLenBai, _cboxThoatXacSau, _numThoatXacSec });

            var lblDir = new Label { Text = "Thư mục Kiếm Long:", Location = new Point(6, 108), AutoSize = true };
            _txtGameDir = new TextBox { Text = @"D:\AI\KiemLong3DFULL", Location = new Point(6, 126), Width = 388 };
            var btnSync = new Button { Text = "Đồng bộ AutoLua && Cấu hình vào Game", Location = new Point(6, 158), Size = new Size(245, 32), BackColor = Color.FromArgb(225, 240, 255) };
            btnSync.Click += (s, e) => DeployLuaConfig(true);
            var btnToggle = new Button { Text = "Ẩn / Hiện Game", Location = new Point(260, 158), Size = new Size(134, 32) };
            btnToggle.Click += (s, e) => ToggleGameWindow();

            var lblEnc = new Label { Text = "Bảng mã chuỗi game:", Location = new Point(6, 202), AutoSize = true };
            _cboEncoding = new ComboBox { Location = new Point(124, 198), Width = 200, DropDownStyle = ComboBoxStyle.DropDownList };
            _cboEncoding.Items.AddRange(new object[] { "VISCII - Kiếm Long (mặc định)", "ANSI hệ thống", "UTF-8", "Latin-1 thô (1252)" });
            _cboEncoding.SelectedIndex = 0;
            _cboEncoding.SelectedIndexChanged += (s, e) => ApplyEncoding();
            _toolTip.SetToolTip(_cboEncoding, "Đổi nếu tên nhân vật/vật phẩm hiển thị sai dấu hoặc danh sách nhặt/hủy/bán không khớp tên trong game.");

            tab.Controls.AddRange(new Control[] { p1, grpDead, lblDir, _txtGameDir, btnSync, btnToggle, lblEnc, _cboEncoding });
            return tab;
        }

        private void BuildLogPanel()
        {
            _txtLog = new TextBox
            {
                Location = new Point(4, 548),
                Size = new Size(408, 76),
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
            int y = 178;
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
            int statusH = (_statusStrip != null && _statusStrip.Height > 0) ? _statusStrip.Height : 22;
            ClientSize = new Size(418, y + statusH);
        }

        private void AppendLog(string message)
        {
            if (_txtLog == null || string.IsNullOrEmpty(message)) return;
            string line = string.Format("{0:yyyy-MM-dd HH:mm:ss}: {1}", DateTime.Now, message);
            if (_txtLog.TextLength > 12000)
                _txtLog.Clear();
            _txtLog.AppendText((_txtLog.TextLength > 0 ? "\r\n" : "") + line);
        }

        private void ExportLogFile()
        {
            try
            {
                string path = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "LoiDuLieu.txt");
                File.WriteAllText(path, _txtLog != null ? _txtLog.Text : "", Encoding.UTF8);
                AppendLog("Đã xuất file log ra: " + path);
                MessageBox.Show("Đã xuất file log tại:\n" + path, "Xuất file log");
            }
            catch (Exception ex)
            {
                MessageBox.Show("Lỗi xuất log: " + ex.Message, "Lỗi");
            }
        }

        private void BuildStatusBar()
        {
            _statusStrip = new StatusStrip();
            _lblStatus = new ToolStripStatusLabel("Vị trí: Đang tìm KL3DClient.exe (WuXiaShiJie WndClass)...");
            _statusStrip.Items.Add(_lblStatus);
            Controls.Add(_statusStrip);
        }

        private void ExecSafeLua(string code)
        {
            if (!_mem.IsCoreInjected()) return;
            if (!_mem.ExecuteLua(code) && !string.IsNullOrEmpty(_mem.LastLuaError))
                AppendLog("Lua: " + _mem.LastLuaError);
        }

        /// <summary>Tìm thư mục lua của Auto (bỏ đường dẫn cứng D:\DevV2\... chỉ đúng trên 1 máy).</summary>
        private string FindLuaDir()
        {
            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            string[] candidates =
            {
                Path.Combine(baseDir, @"..\lua"),
                Path.Combine(baseDir, "lua"),
                Path.Combine(baseDir, @"..\..\..\lua"),
                Path.Combine(_txtGameDir != null ? _txtGameDir.Text.Trim() : "", @"BinRelease\AutoLua"),
                @"D:\DevV2\Auto_Free\Auto_free_mk_123456\Auto\lua"
            };
            foreach (string c in candidates)
            {
                try
                {
                    string full = Path.GetFullPath(c);
                    if (File.Exists(Path.Combine(full, "kl3d_ui_helpers.lua"))) return full;
                }
                catch { }
            }
            return null;
        }

        private bool LoadLuaFileIntoGame(string luaDir, string relPath)
        {
            string path = Path.Combine(luaDir, relPath);
            if (!File.Exists(path)) { AppendLog("Thiếu file Lua: " + path); return false; }
            bool ok = _mem.ExecuteLuaFile(path);
            if (!ok) AppendLog("Nạp " + relPath + " thất bại: " + _mem.LastLuaError);
            return ok;
        }

        private int _helperRetryAt = 0;
        private bool EnsureUiHelpersLoaded()
        {
            if (!_mem.IsCoreInjected()) return false;
            if (_uiHelperBootstrapped) return true;
            int now = NowMs();
            if (_helperRetryAt != 0 && now < _helperRetryAt) return false;   // không spam nạp lại mỗi 180ms khi lỗi
            _helperRetryAt = now + 5000;

            string luaDir = FindLuaDir();
            if (luaDir == null)
            {
                AppendLog("Không tìm thấy thư mục lua (kl3d_ui_helpers.lua). Kiểm tra lại thư mục Auto.");
                return false;
            }
            // Gửi nguyên văn byte file (giống dofile), tự chia nhỏ nếu > 32KB.
            // Sửa lỗi: bản cũ đọc UTF-8 rồi đổi sang ANSI => mất dấu tiếng Việt trong từ khóa, và cắt cụt file lớn.
            // Xóa dấu phiên bản cũ trước khi nạp: nếu bản mới lỗi thì không bị nhầm là đã nạp bản mới.
            _mem.QueryLua("if KL3DUI then KL3DUI.Version = nil end __KL3D_LOADERR = nil __KL3D_OUT = 'x'");
            LoadLuaFileIntoGame(luaDir, "kl3d_ui_helpers.lua");
            string chk = _mem.QueryLua("__KL3D_OUT = (KL3DUI and KL3DUI.FightStep and KL3DUI.Version and 'OK') or ('FAIL ' .. tostring(__KL3D_LOADERR))");
            string ver = _mem.QueryLua("__KL3D_OUT = tostring(KL3DUI and KL3DUI.Version)");
            _uiHelperBootstrapped = (chk == "OK");
            _luaStamp = LuaDirStamp();
            AppendLog(_uiHelperBootstrapped
                ? "Đã nạp KL3DUI bản " + ver + " vào game."
                : "Lỗi nạp kl3d_ui_helpers.lua: " + (string.IsNullOrEmpty(chk) ? _mem.LastLuaError : chk));
            if (_uiHelperBootstrapped) _helperRetryAt = 0;
            return _uiHelperBootstrapped;
        }

        private int _autoLuaRetryAt = 0;
        /// <summary>
        /// Nạp dữ liệu specs + adapter + module + vòng chính trực tiếp vào game.
        /// Sửa lỗi: bản cũ dofile từ BinRelease\AutoLua (bắt buộc phải bấm Đồng bộ trước) và KHÔNG nạp
        /// gauto_specs_data.lua => tìm đường liên map / RunFastTN / tọa độ KNS-ATAB luôn rỗng.
        /// </summary>
        private bool EnsureAutoLuaLoaded()
        {
            if (_luaBootstrapped) return true;
            if (!EnsureUiHelpersLoaded()) return false;
            int now = NowMs();
            if (_autoLuaRetryAt != 0 && now < _autoLuaRetryAt) return false;
            _autoLuaRetryAt = now + 10000;

            string luaDir = FindLuaDir();
            if (luaDir == null) return false;
            string[] files =
            {
                "gauto_specs_data.lua", "gauto_adapter.lua",
                @"modules\mod_thuong_nhan.lua", @"modules\mod_ky_nang_song.lua", @"modules\mod_ac_tac_ac_ba.lua",
                "kl3d_auto_main.lua"
            };
            foreach (string f in files)
                if (!LoadLuaFileIntoGame(luaDir, f)) return false;

            string chk = _mem.QueryLua("if KL3DAuto and KL3DAuto.Init then pcall(KL3DAuto.Init) end; " +
                "__KL3D_OUT = (GAutoSpecs and GAutoAdapter and ModThuongNhan and KL3DAuto and KL3DAuto.Step) and 'OK' or 'FAIL'");
            _luaBootstrapped = chk == "OK";
            AppendLog(_luaBootstrapped ? "Đã nạp AutoLua (dữ liệu GAuto + module) vào game." : "Nạp AutoLua thất bại (" + chk + ").");
            if (_luaBootstrapped) { _autoLuaRetryAt = 0; _lastModuleCfg = string.Empty; }
            return _luaBootstrapped;
        }

        private void PollGameStatus()
        {
            if (!EnsureUiHelpersLoaded()) return;
            string raw = _mem.QueryLua("if KL3DUI and KL3DUI.GetStatusString then pcall(KL3DUI.GetStatusString) end");
            if (string.IsNullOrEmpty(raw)) return;

            string[] parts = raw.Split('|');
            if (parts.Length < 9) return;

            int mp;
            if (int.TryParse(parts[1], out mp)) _mpPct = mp;
            int.TryParse(parts[2], out _lastSceneId);
            _lastSceneName = parts[3];
            int.TryParse(parts[4], out _lastPosX);
            int.TryParse(parts[5], out _lastPosY);

            int petHp, activeIdx;
            int.TryParse(parts[6], out petHp);
            int.TryParse(parts[7], out activeIdx);
            string petListStr = parts[8];

            if (parts.Length >= 13)
            {
                int.TryParse(parts[9], out _bagUsed);
                int.TryParse(parts[10], out _bagMax);
                _isDead = parts[11] == "1";
                _autoTrainOn = parts[12] == "1";
            }

            if (activeIdx >= 0)
                _petHpText = petHp >= 0 ? (petHp + "%") : "Xuất";
            else
                _petHpText = string.IsNullOrEmpty(petListStr) ? "--" : "Nghỉ";

            if (petListStr != _lastPetSignature)
            {
                _lastPetSignature = petListStr;
                UpdatePetComboBoxes(petListStr);
            }
        }

        // ------------------------------------------------------------------
        // Lưu / nạp cấu hình (GAutoFree lưu AutoSettings; bản cũ mất hết cài đặt mỗi lần tắt Auto)
        // Khóa = đường dẫn chỉ số control trong cây giao diện + kiểu control.
        // ------------------------------------------------------------------
        private void CollectControls(Control parent, string prefix, System.Collections.Generic.List<System.Collections.Generic.KeyValuePair<string, Control>> list)
        {
            int i = 0;
            foreach (Control c in parent.Controls)
            {
                string key = prefix + "/" + i + c.GetType().Name;
                if (c is CheckBox || c is RadioButton || c is NumericUpDown || c is ComboBox || (c is TextBox && c != _txtLog))
                    list.Add(new System.Collections.Generic.KeyValuePair<string, Control>(key, c));
                if (c.HasChildren) CollectControls(c, key, list);
                i++;
            }
        }

        private void SaveSettings()
        {
            var list = new System.Collections.Generic.List<System.Collections.Generic.KeyValuePair<string, Control>>();
            CollectControls(this, "", list);
            var sb = new StringBuilder();
            foreach (var kv in list)
            {
                Control c = kv.Value;
                string v;
                if (c is CheckBox) v = ((CheckBox)c).Checked ? "1" : "0";
                else if (c is RadioButton) v = ((RadioButton)c).Checked ? "1" : "0";
                else if (c is NumericUpDown) v = ((NumericUpDown)c).Value.ToString(System.Globalization.CultureInfo.InvariantCulture);
                else if (c is ComboBox) v = ((ComboBox)c).DropDownStyle == ComboBoxStyle.DropDownList ? "#" + ((ComboBox)c).Text : ((ComboBox)c).Text;
                else v = c.Text;
                sb.Append(kv.Key).Append('=').Append(Escape(v)).Append("\r\n");
            }
            sb.Append("list.lootExclude=").Append(Escape(_lootExcludeList)).Append("\r\n");
            sb.Append("list.lootInclude=").Append(Escape(_lootIncludeList)).Append("\r\n");
            sb.Append("list.discard=").Append(Escape(_discardList)).Append("\r\n");
            sb.Append("list.sell=").Append(Escape(_sellList)).Append("\r\n");
            sb.Append("list.nmBuff=").Append(Escape(_nmBuffList)).Append("\r\n");
            sb.Append("list.nmCustom=").Append(Escape(_nmCustomBuffList)).Append("\r\n");
            sb.Append("menu.useF1=").Append(_mUseF1Skill.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.light=").Append(_mLightMode.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.confirm=").Append(_mAutoConfirmScene.Checked ? "1" : "0").Append("\r\n");
            sb.Append("menu.log=").Append(_mShowLog.Checked ? "1" : "0").Append("\r\n");
            File.WriteAllText(_settingsPath, sb.ToString(), Encoding.UTF8);
        }

        private static string Escape(string v) { return (v ?? "").Replace("\\", "\\\\").Replace("\r", "").Replace("\n", "\\n"); }
        private static string Unescape(string v) { return (v ?? "").Replace("\\n", "\n").Replace("\\\\", "\\"); }

        private void LoadSettings()
        {
            try
            {
                if (!File.Exists(_settingsPath)) return;
                var map = new System.Collections.Generic.Dictionary<string, string>();
                foreach (string line in File.ReadAllLines(_settingsPath, Encoding.UTF8))
                {
                    int eq = line.IndexOf('=');
                    if (eq > 0) map[line.Substring(0, eq)] = Unescape(line.Substring(eq + 1));
                }
                var list = new System.Collections.Generic.List<System.Collections.Generic.KeyValuePair<string, Control>>();
                CollectControls(this, "", list);
                foreach (var kv in list)
                {
                    string v;
                    if (!map.TryGetValue(kv.Key, out v)) continue;
                    Control c = kv.Value;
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
                        else if (c is ComboBox)
                        {
                            var cb = (ComboBox)c;
                            if (v.StartsWith("#"))
                            {
                                int idx = cb.Items.IndexOf(v.Substring(1));
                                if (idx >= 0) cb.SelectedIndex = idx;
                            }
                            else cb.Text = v;
                        }
                        else c.Text = v;
                    }
                    catch { }
                }
                string s;
                if (map.TryGetValue("list.lootExclude", out s)) _lootExcludeList = s;
                if (map.TryGetValue("list.lootInclude", out s)) _lootIncludeList = s;
                if (map.TryGetValue("list.discard", out s)) _discardList = s;
                if (map.TryGetValue("list.sell", out s)) _sellList = s;
                if (map.TryGetValue("list.nmBuff", out s)) _nmBuffList = s;
                if (map.TryGetValue("list.nmCustom", out s)) _nmCustomBuffList = s;
                if (map.TryGetValue("menu.useF1", out s)) _mUseF1Skill.Checked = s == "1";
                if (map.TryGetValue("menu.light", out s)) _mLightMode.Checked = s == "1";
                if (map.TryGetValue("menu.confirm", out s)) _mAutoConfirmScene.Checked = s == "1";
                if (map.TryGetValue("menu.log", out s)) _mShowLog.Checked = s == "1";
                ApplyEncoding();
                AppendLog("Đã nạp cấu hình: " + _settingsPath);
            }
            catch (Exception ex)
            {
                AppendLog("Không đọc được cấu hình: " + ex.Message);
            }
        }

        private void UpdatePetComboBoxes(string petListStr)
        {
            string prevXuat = _cboXuatPet.SelectedItem != null ? _cboXuatPet.SelectedItem.ToString() : "Không xuất";
            string prevCS = _cboPetCS.SelectedItem != null ? _cboPetCS.SelectedItem.ToString() : "Không có";
            string prevHT = _cboPetHT.SelectedItem != null ? _cboPetHT.SelectedItem.ToString() : "Không có";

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

        private int GetSelectedPetIndex(ComboBox cbo)
        {
            if (cbo == null || cbo.SelectedIndex <= 0 || cbo.SelectedItem == null) return -1;
            string s = cbo.SelectedItem.ToString();
            int colon = s.IndexOf(':');
            int idx;
            if (colon > 0 && int.TryParse(s.Substring(0, colon), out idx)) return idx;
            return cbo.SelectedIndex - 1;
        }

        private int ParseSelectedMapId()
        {
            string txt = _cboMap.Text.Trim();
            if (string.IsNullOrEmpty(txt)) return _lastSceneId;
            int dash = txt.IndexOf('-');
            string numPart = dash > 0 ? txt.Substring(0, dash).Trim() : txt;
            int id;
            return int.TryParse(numPart, out id) ? id : _lastSceneId;
        }

        private void FetchCurrentMapAndCoords()
        {
            if (!_mem.IsCoreInjected())
            {
                AppendLog("Chưa gắn kết vào game để lấy tọa độ.");
                return;
            }
            PollGameStatus();
            if (_lastSceneId >= 0)
            {
                string mapLabel = string.IsNullOrEmpty(_lastSceneName)
                    ? _lastSceneId.ToString()
                    : string.Format("{0} - {1}", _lastSceneId, _lastSceneName);
                if (!_cboMap.Items.Contains(mapLabel))
                    _cboMap.Items.Insert(0, mapLabel);
                _cboMap.Text = mapLabel;
            }
            _numTrainX.Value = Math.Max(_numTrainX.Minimum, Math.Min(_numTrainX.Maximum, _lastPosX));
            _numTrainY.Value = Math.Max(_numTrainY.Minimum, Math.Min(_numTrainY.Maximum, _lastPosY));
            string msg = string.Format("Lấy tọa độ: {0} ({1}, {2})", _cboMap.Text, _numTrainX.Value, _numTrainY.Value);
            AppendLog(msg);
            ExecSafeLua(string.Format("if ShowSystemInfo then ShowSystemInfo({0}) end", LuaStr("[GAutoFree] " + msg)));
        }

        private void MoveToTrainSpot()
        {
            if (!_mem.IsCoreInjected())
            {
                AppendLog("Chưa gắn kết vào game để lên bãi.");
                return;
            }
            int targetMap = ParseSelectedMapId();
            int tx = (int)_numTrainX.Value;
            int ty = (int)_numTrainY.Value;

            if (targetMap < 0 || targetMap == _lastSceneId)
            {
                ExecSafeLua(string.Format("if type(AutoRunToTarget)=='function' then pcall(AutoRunToTarget, {0}, {1}, (type(GetSceneID)=='function' and GetSceneID()) or 0) end", tx, ty));
                AppendLog(string.Format("Đang chạy lên bãi ({0}, {1}) trong bản đồ hiện tại.", tx, ty));
            }
            else
            {
                EnsureAutoLuaLoaded();
                ExecSafeLua(string.Format("if GAutoAdapter and GAutoAdapter.MoveTo then pcall(GAutoAdapter.MoveTo, {0}, {1}, {2}, {3}) elseif type(AutoRunToTarget)=='function' then pcall(AutoRunToTarget, {0}, {1}, {2}) end", tx, ty, targetMap, NowMs()));
                AppendLog(string.Format("Đang di chuyển tới Map {0} ({1}, {2}).", targetMap, tx, ty));
            }
        }

        private void TriggerManualHeal()
        {
            _luaStampCheckAt = 0;
            CheckLuaFilesChanged();   // bấm tay luôn kiểm tra file Lua mới trước
            _helperRetryAt = 0;
            if (!EnsureUiHelpersLoaded()) return;
            int hpT = _numHP.Value > 0 ? (int)_numHP.Value : 99;
            int mpT = _numMP.Value > 0 ? (int)_numMP.Value : 99;
            int petT = _numPetHP.Value > 0 ? (int)_numPetHP.Value : 99;
            string used = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoEat then pcall(KL3DUI.AutoEat, {0}, {1}, {2}, {3}, true) end", hpT, mpT, petT, NowMs()));
            AppendLog(string.IsNullOrEmpty(used) ? "Chưa thấy thuốc hồi phục phù hợp." : "Đã dùng hồi phục: " + used);
            // Luôn in chẩn đoán khi bấm tay: món trong túi, phương thức của vật phẩm, nút giao diện tìm được
            uint oldTimeout = _mem.LuaTimeoutMs;
            _mem.LuaTimeoutMs = 15000;   // chẩn đoán quét nhiều, cho game thêm thời gian
            string bag = _mem.QueryLua("if KL3DUI and KL3DUI.DebugBagSummary then local ok, e = pcall(KL3DUI.DebugBagSummary) if not ok then __KL3D_OUT = 'LOI chan doan: ' .. tostring(e) end end");
            _mem.LuaTimeoutMs = oldTimeout;
            if (string.IsNullOrEmpty(bag))
            {
                string why = _mem.LastLuaError;
                string part = _mem.QueryLua("if KL3DUI and KL3DUI.DiagPartial then pcall(KL3DUI.DiagPartial) end");
                bag = "(trống) " + why + " | " + part;
            }
            AppendLog("Chẩn đoán: " + bag);
        }

        private void EditItemListDialog(string title, ref string currentCsv)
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
                    AppendLog("Đã cập nhật " + title);
                }
            }
        }

        private void RunDiscardItemsNow()
        {
            if (!EnsureUiHelpersLoaded()) return;
            string res = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.DiscardItems then pcall(KL3DUI.DiscardItems, {0}, {1}, {2}) end",
                LuaStr(_discardList), B(_cboxHuyDoDom.Checked), B(_cboxGiuVK.Checked)));
            AppendLog("Hủy vật phẩm hoàn tất (đã hủy: " + (string.IsNullOrEmpty(res) ? "0" : res) + " món).");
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

        private void ApplyEncoding()
        {
            int i = _cboEncoding != null ? _cboEncoding.SelectedIndex : 0;
            _mem.LuaEncoding = i == 1 ? Encoding.Default : (i == 2 ? Encoding.UTF8 : (i == 3 ? Encoding.GetEncoding(1252) : (Encoding)new VisciiEncoding()));
            _lastPetSignature = string.Empty;
        }

        private DateTime _luaStamp = DateTime.MinValue;
        private int _luaStampCheckAt = 0;

        private DateTime LuaDirStamp()
        {
            DateTime newest = DateTime.MinValue;
            try
            {
                string dir = FindLuaDir();
                if (dir == null) return newest;
                foreach (string f in System.IO.Directory.GetFiles(dir, "*.lua", System.IO.SearchOption.AllDirectories))
                {
                    DateTime t = System.IO.File.GetLastWriteTimeUtc(f);
                    if (t > newest) newest = t;
                }
            }
            catch { }
            return newest;
        }

        private void CheckLuaFilesChanged()
        {
            int now = NowMs();
            if (_luaStampCheckAt != 0 && now < _luaStampCheckAt && now > _luaStampCheckAt - 10000) return;
            _luaStampCheckAt = now + 3000;
            DateTime st = LuaDirStamp();
            if (_luaStamp != DateTime.MinValue && st != _luaStamp && (_uiHelperBootstrapped || _luaBootstrapped))
            {
                int pid = _boundPid;
                ResetLuaState();
                _boundPid = pid;
                AppendLog("Phát hiện file Lua thay đổi => nạp lại vào game.");
            }
            _luaStamp = st;
        }

        private void ResetLuaState()
        {
            _luaBootstrapped = false;
            _uiHelperBootstrapped = false;
            _lastModuleCfg = string.Empty;
            _lastPetSignature = string.Empty;
            _fightWasOn = false;
            _lootFilterPending = false;
            _boundPid = 0;
        }

        private bool AnyModuleOn()
        {
            return _cboxTNFullAuto.Checked || _cboxTrongTrot.Checked || _cboxKhoangDuoc.Checked || _cboxAcTac.Checked || _cboxAcBa.Checked;
        }

        private void Timer_Tick(object sender, EventArgs e)
        {
            try { TickCore(); }
            catch (Exception ex)
            {
                // Sửa lỗi: ngoại lệ trong Timer trước đây làm sập toàn bộ Auto.
                AppendLog("Lỗi chu kỳ: " + ex.Message);
            }
        }

        private void TickCore()
        {
            if (!_mem.TryAutoAttach())
            {
                _lblStatus.Text = string.IsNullOrEmpty(_mem.LastErrorMessage)
                    ? "Vị trí: Chưa tìm thấy KL3DClient.exe (WuXiaShiJie WndClass)"
                    : _mem.LastErrorMessage;
                _lvChars.Items.Clear();
                _lvChars.Columns[0].Text = "Tên nhân vật (0)";
                ResetLuaState();
                return;
            }

            // Sửa lỗi: game tắt rồi mở lại giữa 2 chu kỳ => PID mới nhưng cờ "đã nạp Lua" vẫn true.
            if (_boundPid != _mem.ProcessId)
            {
                ResetLuaState();
                _boundPid = _mem.ProcessId;
                _lvChars.Items.Clear();
            }

            // Tự nạp lại Lua khi file trong thư mục lua\ thay đổi (không cần tắt/mở Auto sau mỗi lần sửa).
            CheckLuaFilesChanged();

            var snap = _mem.ReadPlayerSnapshot();
            string charName = snap.PlayerMySelfPtr == IntPtr.Zero
                ? "(Chọn NV)"
                : (string.IsNullOrEmpty(snap.Name) ? "(Đang đọc)" : snap.Name);
            float hpPct = snap.TargetHPPercent <= 1.0f ? snap.TargetHPPercent * 100.0f : snap.TargetHPPercent;
            bool isAutoEnabled = _lvChars.Items.Count == 0 ? true : _lvChars.Items[0].Checked;

            string modeText = _cboxTNFullAuto.Checked ? "T.Nhân"
                : (_cboxTrongTrot.Checked || _cboxKhoangDuoc.Checked) ? "K.N.Sống"
                : (_cboxAcTac.Checked || _cboxAcBa.Checked) ? "AT/AB"
                : (_cboxDanhQuai.Checked ? (_cboxBanKinh.Checked ? "Quanh điểm" : "Train") : "Tự do");

            string stateText;
            if (snap.PlayerMySelfPtr == IntPtr.Zero) stateText = "Login";
            else if (!isAutoEnabled) stateText = "Tạm dừng";
            else if (_isDead) stateText = "Đã chết";
            else if (!string.IsNullOrEmpty(_moduleStatus) && AnyModuleOn()) stateText = _moduleStatus;
            else if (_cboxDanhQuai.Checked) stateText = _autoTrainOn ? "Đánh quái" : "Lên bãi";
            else stateText = "Đứng yên";

            _lvChars.Columns[0].Text = snap.PlayerMySelfPtr != IntPtr.Zero ? "Tên nhân vật (1)" : "Tên nhân vật (0)";
            string bagTxt = _bagMax > 0 ? string.Format(" | Túi {0}/{1}", _bagUsed, _bagMax) : "";
            _lblStatus.Text = string.IsNullOrEmpty(_lastSceneName)
                ? string.Format("Vị trí: PID={0} | Base=0x{1:X8} | {2}ms", snap.ProcessId, snap.BaseAddress.ToInt32(), _timer.Interval)
                : string.Format("Vị trí: {0} ({1}, {2}) | PID={3}{4}", _lastSceneName, _lastPosX, _lastPosY, snap.ProcessId, bagTxt);

            string hpStr = string.Format("{0:0}%", hpPct);
            string mpStr = _mpPct + "%";
            string hideStr = _gameHidden ? "Có" : "Không";
            if (_lvChars.Items.Count == 0)
            {
                _suppressPauseLog = true;
                var item = new ListViewItem(charName) { Checked = true };
                item.SubItems.Add(hpStr);
                item.SubItems.Add(mpStr);
                item.SubItems.Add(_petHpText);
                item.SubItems.Add(modeText);
                item.SubItems.Add(stateText);
                item.SubItems.Add(hideStr);
                _lvChars.Items.Add(item);
                _suppressPauseLog = false;
                AppendLog("Đã gắn kết nhân vật: " + charName + " (PID=" + snap.ProcessId + ")");
            }
            else
            {
                var item = _lvChars.Items[0];
                if (item.Text != charName) item.Text = charName;
                if (item.SubItems[1].Text != hpStr) item.SubItems[1].Text = hpStr;
                if (item.SubItems[2].Text != mpStr) item.SubItems[2].Text = mpStr;
                if (item.SubItems[3].Text != _petHpText) item.SubItems[3].Text = _petHpText;
                if (item.SubItems[4].Text != modeText) item.SubItems[4].Text = modeText;
                if (item.SubItems[5].Text != stateText) item.SubItems[5].Text = stateText;
                if (item.SubItems[6].Text != hideStr) item.SubItems[6].Text = hideStr;
            }

            if (snap.PlayerMySelfPtr == IntPtr.Zero) return;

            string coreDll = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KL3DAuto.Core.dll");
            if (!_mem.EnsureCoreInjected(coreDll)) return;

            _tickCount++;
            int now = NowMs();

            // Đọc trạng thái thực tế MP, Pet, Map, Tọa độ, Túi, Chết định kỳ (~900ms)
            if (_tickCount % 5 == 1)
                PollGameStatus();

            // Chuẩn GAutoFree (_isAIEnabled): Bỏ tích ô vuông -> Tạm dừng, mọi option không thực hiện
            if (!isAutoEnabled)
            {
                StopFightIfNeeded();
                return;
            }
            if (!EnsureUiHelpersLoaded()) return;

            // 0. Sau khi chết (Treo / Out game / Lên bãi, Thoát xác sau N giây)
            if (_tickCount % 5 == 3)
            {
                int deathMode = _rdioChetOut.Checked ? 1 : (_rdioChetLenBai.Checked ? 2 : 0);
                string ds = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.HandleDeath then pcall(KL3DUI.HandleDeath, {0}, {1}, {2}, {3}) end",
                    deathMode, B(_cboxThoatXacSau.Checked), (int)_numThoatXacSec.Value, now));
                if (ds != _lastDeathState && !string.IsNullOrEmpty(ds))
                {
                    if (ds == "DEAD") AppendLog("Nhân vật đã chết.");
                    else if (ds == "RELEASE") AppendLog("Thoát xác (về điểm hồi sinh).");
                    else if (ds == "OUT") AppendLog("Đã chết => thoát ra màn hình chọn máy chủ (Out game).");
                    else if (ds == "REVIVED")
                    {
                        AppendLog("Nhân vật đã sống lại.");
                        if (deathMode == 2 && (_cboxDanhQuai.Checked || _cboxBanKinh.Checked)) MoveToTrainSpot();
                    }
                    _lastDeathState = ds;
                }
                _isDead = ds == "DEAD" || ds == "RELEASE" || ds == "OUT";
            }
            if (_isDead) { _fightWasOn = false; return; }

            // 1. Tự ăn máu / mana / máu pet theo mốc người dùng điền
            if ((_numHP.Value > 0 || _numMP.Value > 0 || _numPetHP.Value > 0) && (_tickCount % 3 == 0))
            {
                string used = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoEat then pcall(KL3DUI.AutoEat, {0}, {1}, {2}, {3}) end",
                    (int)_numHP.Value, (int)_numMP.Value, (int)_numPetHP.Value, now));
                if (!string.IsNullOrEmpty(used))
                    AppendLog("Tự hồi phục: " + used);
            }

            // 2. Tự xuất Pet theo lựa chọn (Index 0 = Không xuất => thu pet nếu Auto đã xuất trước đó)
            int targetPet = GetSelectedPetIndex(_cboXuatPet);
            if (_tickCount % 10 == 0)
            {
                if (targetPet >= 0)
                {
                    _mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.EnsurePet then pcall(KL3DUI.EnsurePet, {0}) end", targetPet));
                    _petWasOut = true;
                }
                else if (_petWasOut)
                {
                    _mem.ExecuteLua("if KL3DUI and KL3DUI.RecallPet then pcall(KL3DUI.RecallPet) end");
                    _petWasOut = false;
                }
            }

            // 3. Chăm sóc Pet: Cộng Sinh, Huyết Tế, Tự AOE
            if ((_cboxCongSinh.Checked || _cboxHuyetTe.Checked || _cboxTuAOE.Checked) && (_tickCount % 5 == 0))
            {
                _mem.ExecuteLua(string.Format(
                    "if KL3DUI and KL3DUI.RunPetCare then pcall(KL3DUI.RunPetCare, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}) end",
                    B(_cboxCongSinh.Checked), GetSelectedPetIndex(_cboPetCS),
                    B(_cboxHuyetTe.Checked), GetSelectedPetIndex(_cboPetHT),
                    B(_cboxTuAOE.Checked), targetPet,
                    (int)_numHP.Value, (int)_numMP.Value, now));
            }

            // 4. Buff Nga My
            if (_cboxNMBuff.Checked && (_tickCount % 4 == 0))
            {
                _mem.ExecuteLua(string.Format(
                    "if KL3DUI and KL3DUI.RunNgaMyBuff then pcall(KL3DUI.RunNgaMyBuff, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}, {10}, {11}, {12}, {13}) end",
                    B(_cboxNMChonMucTieu.Checked), (int)_numNMPhamVi.Value,
                    B(_cboxNMBanThan.Checked), (int)_numNMBanThan.Value,
                    (int)_numNMParty.Value,
                    B(_cboxNMPet.Checked), (int)_numNMPet.Value,
                    B(_cboxNMPQuang.Checked), (int)_numNMPQuangSec.Value,
                    now,
                    B(_cboxNMDanhSach.Checked), LuaStr(_nmBuffList),
                    B(_cboxNMCustomList.Checked), LuaStr(_nmCustomBuffList)));
            }

            // 5. Nhặt bọc theo chế độ (Nhặt hết / Theo danh sách / Nhặt hết trừ) + lọc chu kỳ sau
            if (_lootFilterPending && (_tickCount % 6 == 3))
            {
                string removed = _mem.QueryLua("if KL3DUI and KL3DUI.ApplyLootFilter then pcall(KL3DUI.ApplyLootFilter) end");
                if (!string.IsNullOrEmpty(removed)) AppendLog("Bỏ vật phẩm không nằm trong bộ lọc nhặt: " + removed);
                _lootFilterPending = false;
            }
            if (_cboxTuNhatVatPham.Checked && (_tickCount % 6 == 0))
            {
                int lootMode = _rdioNhatTheoDS.Checked ? 1 : (_rdioNhatHetTru.Checked ? 2 : 0);
                _mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.AutoLoot then pcall(KL3DUI.AutoLoot, {0}, {1}, {2}) end",
                    lootMode, LuaStr(_lootIncludeList), LuaStr(_lootExcludeList)));
                _lootFilterPending = lootMode != 0;
            }

            // 6. Hủy vật phẩm theo danh sách / trang bị dỏm
            if ((_cboxHuyVatPham.Checked || _cboxHuyDoDom.Checked) && (_tickCount % 25 == 0))
            {
                string listCsv = _cboxHuyVatPham.Checked ? _discardList : "";
                _mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.DiscardItems then pcall(KL3DUI.DiscardItems, {0}, {1}, {2}) end",
                    LuaStr(listCsv), B(_cboxHuyDoDom.Checked), B(_cboxGiuVK.Checked)));
            }

            // 7. Tự bán theo danh sách khi đang mở cửa hàng NPC
            if (_cboxDanhSachBan.Checked && (_tickCount % 17 == 0))
                RunSellItemsNow(false);

            // 8. Túi đầy: Đầy - ngưng N phút / Đầy thùng về thành
            bool bagFull = _bagMax > 0 && _bagUsed >= _bagMax;
            if (bagFull && !_bagFullLogged)
            {
                _bagFullLogged = true;
                if (_cboxDayNgung.Checked)
                {
                    _pauseFightUntil = now + (int)_numDayNgungPhut.Value * 60000;
                    AppendLog(string.Format("Túi đầy => ngưng đánh {0} phút.", _numDayNgungPhut.Value));
                }
                if (_cboxDayThungVeThanh.Checked)
                    AppendLog("Túi đầy => về thành Lạc Dương.");
            }
            if (!bagFull) _bagFullLogged = false;
            bool fightPaused = _pauseFightUntil != 0 && now < _pauseFightUntil;
            if (_pauseFightUntil != 0 && !fightPaused) _pauseFightUntil = 0;
            bool goHomeBagFull = bagFull && _cboxDayThungVeThanh.Checked;

            // 9. AutoLua: Thương nhân / Kỹ năng sống / Ác Tặc - Ác Bá (ưu tiên hơn đánh quái thường)
            bool needAutoLua = AnyModuleOn() || goHomeBagFull || (_cboxDanhQuai.Checked && _cboxBanKinh.Checked);
            if (needAutoLua) EnsureAutoLuaLoaded();
            if (_luaBootstrapped) PushModuleConfig(false);

            if (goHomeBagFull)
            {
                StopFightIfNeeded();
                if (_tickCount % 5 == 0 && _luaBootstrapped)
                    _mem.ExecuteLua(string.Format("pcall(GAutoAdapter.GoToMap, {0}, {1})", VeThanhMapId, now));
            }
            else if (AnyModuleOn())
            {
                if (_tickCount % 5 == 0 && _luaBootstrapped)
                {
                    string st = _mem.QueryLua(string.Format("if KL3DAuto and KL3DAuto.Step then pcall(KL3DAuto.Step, {0}) end", now));
                    if (!string.IsNullOrEmpty(st)) _moduleStatus = st;
                }
                _fightWasOn = true; // module có thể đã bật auto-train
            }
            else if (_cboxDanhQuai.Checked && !fightPaused)
            {
                // 10. Đánh quái: bật auto-train của game, giữ trong bán kính quanh tâm (Lên bãi khi ra ngoài)
                if (_tickCount % 5 == 2)
                {
                    int map = ParseSelectedMapId();
                    string fs = _mem.QueryLua(string.Format(
                        "if KL3DUI and KL3DUI.FightStep then pcall(KL3DUI.FightStep, {0}, {1}, {2}, {3}, {4}, {5}) end",
                        B(_cboxBanKinh.Checked), (int)_numBanKinh.Value, map, (int)_numTrainX.Value, (int)_numTrainY.Value, now));
                    _autoTrainOn = fs == "TRAIN";
                    _fightWasOn = true;
                }
                int ticksPerCast = Math.Max(1, (int)_numSkillDelay.Value / Math.Max(1, _timer.Interval));
                if (_cboxSkillOnOff.Checked && _autoTrainOn && (_tickCount % ticksPerCast == 0))
                {
                    int slot = GetNextCheckedFSlot();
                    if (slot > 0)
                        _mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.CastSlot then pcall(KL3DUI.CastSlot, {0}) end", slot));
                }
            }
            else
            {
                StopFightIfNeeded();
            }

            // 11. Theo sau
            if (_cboxTheoSau.Checked && (_tickCount % 10 == 0))
            {
                if (_rdioTheoTen.Checked && !string.IsNullOrEmpty(_txtFollowName.Text.Trim()))
                    _mem.ExecuteLua(string.Format("if type(SetAutoRunTargetNPCName)=='function' then pcall(SetAutoRunTargetNPCName, {0}) end", LuaStr(_txtFollowName.Text.Trim())));
                else if (_rdioTheoDoiTruong.Checked)
                    _mem.ExecuteLua("pcall(function() if type(InTeamFollowMode)=='function' and not InTeamFollowMode() and type(SendAgreeTeamFollow)=='function' then SendAgreeTeamFollow() end end)");
            }

            // 12. Tự đồng ý chuyển cảnh / xác nhận
            if (_mAutoConfirmScene.Checked && (_tickCount % 12 == 0))
                _mem.ExecuteLua("if type(DoConfirm)=='function' then pcall(DoConfirm) end");

            // 13. Tự rao chat
            if (_cboxAutoChat.Checked && !string.IsNullOrEmpty(_txtChatMsg.Text.Trim()))
            {
                if (_lastChatTick == 0 || unchecked(now - _lastChatTick) >= (int)_numChatSec.Value * 1000 || now < _lastChatTick)
                {
                    _lastChatTick = now;
                    string r = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.SendChat then pcall(KL3DUI.SendChat, {0}) end", LuaStr(_txtChatMsg.Text.Trim())));
                    if (r == "NOAPI") AppendLog("Tự rao chat: game không có hàm gửi chat phù hợp.");
                }
            }
        }

        private void StopFightIfNeeded()
        {
            if (!_fightWasOn) return;
            _fightWasOn = false;
            _autoTrainOn = false;
            if (_mem.IsCoreInjected())
                _mem.ExecuteLua("if KL3DUI and KL3DUI.SetAutoTrain then pcall(KL3DUI.SetAutoTrain, false) end");
        }

        private void RunSellItemsNow(bool manual)
        {
            if (!EnsureUiHelpersLoaded()) return;
            string res = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.SellItems then pcall(KL3DUI.SellItems, {0}) end", LuaStr(_sellList)));
            if (res == "NOSHOP") { if (manual) AppendLog("Chưa mở cửa hàng NPC: hãy nói chuyện với NPC bán hàng trước."); }
            else if (!string.IsNullOrEmpty(res) && res != "0") AppendLog("Đã bán " + res + " món theo danh sách.");
            else if (manual) AppendLog("Không có món nào trong danh sách bán.");
        }

        /// <summary>Cấu hình các module Lua (Thương nhân / KNS / AT-AB) dạng câu lệnh Lua.</summary>
        private string BuildModuleConfigLua()
        {
            string knsMode = _cboxTrongTrot.Checked ? "TRONG_TROT" : "KHAI_KHOANG";
            bool knsEnabled = _cboxTrongTrot.Checked || _cboxKhoangDuoc.Checked;
            return string.Format(System.Globalization.CultureInfo.InvariantCulture,
                "if ModThuongNhan then local c = ModThuongNhan.Config; c.Enabled = {0}; c.HomeCityMapId = {1}; c.FriendCityMapId = {2}; " +
                "c.Turns = {3}; c.FixKetThanh = {4}; c.TuNhanPhieu = {5}; " +
                "c.RunOnly = {12}; c.BuyMode = {13}; c.HomeItem = {14}; c.FriendItem = {15}; c.HomeMinPrice = {16}; c.FriendMinPrice = {17}; c.NpcX = {18}; c.NpcY = {19} end; " +
                "if ModKyNangSong then local c = ModKyNangSong.Config; c.Enabled = {6}; c.Mode = \"{7}\"; c.MapId = {8}; c.DungIm = {9} end; " +
                "if ModAcTacAcBa then local c = ModAcTacAcBa.Config; c.EnabledAcTac = {10}; c.EnabledAcBa = {11} end",
                B(_cboxTNFullAuto.Checked), (int)_numHomeCity.Value, (int)_numFriendCity.Value,
                (int)_numTNLuot.Value, B(_cboxTNFixKetThanh.Checked), B(_cboxTNTuNhanPhieu.Checked),
                B(knsEnabled), knsMode, string.IsNullOrEmpty(_cboMap.Text.Trim()) ? -1 : ParseSelectedMapId(), B(_cboxDungIm.Checked),
                B(_cboxAcTac.Checked), B(_cboxAcBa.Checked),
                B(_cboxTNRunOnly.Checked), _rdioTNChiDinh.Checked ? 1 : 0, TNItemId(_cboTNMinhItem), TNItemId(_cboTNFriendItem),
                _cboxTNMinhGiaCao.Checked ? (int)_numTNMinhGia.Value : 0, _cboxTNFriendGiaCao.Checked ? (int)_numTNFriendGia.Value : 0,
                (int)_numTNNpcX.Value, (int)_numTNNpcY.Value);
        }

        /// <summary>Thành để về khi túi đầy (GAuto VETHANH): Lạc Dương. Không dùng ID thành bang của Thương nhân.</summary>
        private const int VeThanhMapId = 0;

        private static int TNItemId(ComboBox cbo)
        {
            string t = cbo.SelectedItem as string ?? cbo.Text ?? "";
            int dash = t.IndexOf(' ');
            int id;
            return (dash > 0 && int.TryParse(t.Substring(0, dash), out id)) ? id : 0;
        }

        /// <summary>Đẩy cấu hình module vào game khi có thay đổi (trước đây chỉ có hiệu lực sau khi bấm "Đồng bộ").</summary>
        private void PushModuleConfig(bool force)
        {
            if (!_mem.IsCoreInjected()) return;
            if (force) EnsureAutoLuaLoaded();
            if (!_luaBootstrapped) return;
            string cfg = BuildModuleConfigLua();
            if (!force && cfg == _lastModuleCfg) return;
            if (_mem.ExecuteLua(cfg)) _lastModuleCfg = cfg;
        }

        private int GetNextCheckedFSlot()
        {
            for (int step = 0; step < 10; step++)
            {
                int idx = (_skillCursor + step) % 10;
                if (idx == 0 && _mUseF1Skill != null && !_mUseF1Skill.Checked) continue;   // menu "Sử dụng skill F1"
                if (_cboxFSlots[idx] != null && _cboxFSlots[idx].Checked)
                {
                    _skillCursor = (idx + 1) % 10;
                    return idx + 1;
                }
            }
            return 0;
        }

        private void DeployLuaConfig(bool showPopup)
        {
            try
            {
                string srcLua = FindLuaDir();
                if (srcLua == null) throw new DirectoryNotFoundException("Không tìm thấy thư mục lua của Auto.");

                string targetDir = Path.Combine(_txtGameDir.Text.Trim(), @"BinRelease\AutoLua");
                CopyDirectory(srcLua, targetDir);

                string cfg = "-- Tự động sinh bởi GAutoFree - Kiem Long 3D\r\n" + BuildModuleConfigLua().Replace("; ", "\r\n") + "\r\n";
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

        private void LaunchGame()
        {
            string exe = Path.Combine(_txtGameDir.Text.Trim(), @"BinRelease\KL3DClient.exe");
            if (File.Exists(exe)) Process.Start(exe);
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
            if (!_mem.IsCoreInjected())
            {
                MessageBox.Show("Chưa gắn kết vào KL3DClient.exe.", "Test game");
                return;
            }
            ExecSafeLua("if ShowSystemInfo then ShowSystemInfo('[GAutoFree-KL3D] Ket noi Lua thanh cong!') end");
            MessageBox.Show("Đã gửi lệnh kiểm tra vào khung chat hệ thống trong game.", "Test game");
        }

        private void ToggleGameWindow()
        {
            if (_mem.WindowHandle == IntPtr.Zero) return;
            _gameHidden = !_gameHidden;
            ShowWindow(_mem.WindowHandle, _gameHidden ? 0 : 5);
            if (!_gameHidden) SetForegroundWindow(_mem.WindowHandle);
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
            _timer.Stop();
            try { SaveSettings(); } catch { }
            try { if (_fightWasOn && _mem.IsCoreInjected()) _mem.ExecuteLua("if KL3DUI and KL3DUI.SetAutoTrain then pcall(KL3DUI.SetAutoTrain, false) end"); } catch { }
            _mem.Dispose();
            base.OnFormClosed(e);
        }

        [STAThread]
        private static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
