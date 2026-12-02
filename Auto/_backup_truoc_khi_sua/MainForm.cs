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
        private NumericUpDown _numTNLuot, _numHomeCity, _numFriendCity;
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

            AppendLog("Khởi động GAutoFree - Kiếm Long 3D thành công.");

            // Chu kỳ tối ưu 180ms (150-200ms) tránh quá tải/crash
            _timer.Interval = 180;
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
            mUtil.DropDownItems.Add("Mở thêm game (Ctrl+O)", null, (s, e) => LaunchGame());
            mUtil.DropDownItems.Add("Chọn lại đường dẫn KL3DClient.exe", null, (s, e) => SelectGameFolder());
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            mUtil.DropDownItems.Add("Ẩn auto", null, (s, e) => { WindowState = FormWindowState.Minimized; });
            _mHideNames = new ToolStripMenuItem("Ẩn danh hiệu, tên pet") { CheckOnClick = true };
            mUtil.DropDownItems.Add(_mHideNames);
            mUtil.DropDownItems.Add(new ToolStripSeparator());
            mUtil.DropDownItems.Add("Thu gọn/mở rộng auto (Ctrl+M)", null, (s, e) => ToggleCompactMode());

            var mCfg = new ToolStripMenuItem("Thiết lập");
            _mUseF1Skill = new ToolStripMenuItem("Sử dụng skill F1") { Checked = true, CheckOnClick = true };
            _mLightMode = new ToolStripMenuItem("Làm nhẹ auto (tăng delay)") { CheckOnClick = true };
            _mLightMode.CheckedChanged += (s, e) => { _timer.Interval = _mLightMode.Checked ? 350 : 180; };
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
            mHelp.DropDownItems.Add("Xóa danh sách process", null, (s, e) => { _mem.Dispose(); AppendLog("Đã làm mới kết nối tiến trình game."); });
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
            bMoiDoi.Click += (s, e) => { ExecSafeLua("if ShowSystemInfo then ShowSystemInfo('[GAutoFree] Da gui yeu cau moi doi!') end"); AppendLog("Thực hiện: Mời đội."); };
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
            var numSpeed = new NumericUpDown { Location = new Point(364, 5), Width = 38, Minimum = 1, Maximum = 10, Value = 2, BackColor = Color.FromArgb(215, 232, 248) };
            numSpeed.ValueChanged += (s, e) => { _timer.Interval = Math.Max(120, 360 - (int)numSpeed.Value * 25); AppendLog("Đặt tốc độ quét: " + numSpeed.Value + " (" + _timer.Interval + "ms)"); };
            _toolTip.SetToolTip(numSpeed, "Điều chỉnh tốc độ phản hồi của Auto (1 = chậm/nhẹ máy, 10 = nhanh nhất).");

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
            pnlHdr2.Controls.Add(_cboxBuffHoTro);

            var pnlHdr3 = new Panel { Location = new Point(4, 158), Size = new Size(392, 24), BackColor = Color.FromArgb(224, 224, 224) };
            _cboxAutoPK = new CheckBox { Text = "Tự vệ đánh trả và Skill khi PK", Location = new Point(8, 3), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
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
            btnBanNgay.Click += (s, e) => { ExecSafeLua("if type(RecycleShop_EnterSell)=='function' then pcall(RecycleShop_EnterSell) end"); AppendLog("Đã gửi lệnh bán vật phẩm trong danh sách."); };
            _toolTip.SetToolTip(btnBanNgay, "Bấm nút này để bán ngay các vật phẩm trong danh sách (khi đang mở tiệm tạp hóa).");
            var btnDsBan = new Button { Text = "DS", Location = new Point(148, 133), Size = new Size(26, 21), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(255, 224, 224), Font = new Font("Tahoma", 7f) };
            btnDsBan.Click += (s, e) => EditItemListDialog("Danh sách vật phẩm cần Bán (cách nhau dấu phẩy)", ref _sellList);
            _toolTip.SetToolTip(btnDsBan, "Cài đặt danh sách tên vật phẩm tự động bán.");

            _cboxHuyDoDom = new CheckBox { Text = "Hủy trang bị dỏm", Location = new Point(8, 162), AutoSize = true };
            _toolTip.SetToolTip(_cboxHuyDoDom, "Tự động hủy trang bị trắng/phẩm chất thấp rơi ra.");
            _cboxGiuVK = new CheckBox { Text = "Giữ VK", Location = new Point(122, 162), AutoSize = true };
            _toolTip.SetToolTip(_cboxGiuVK, "Không hủy vũ khí khi bật Hủy trang bị dỏm.");
            _cboxDayThungVeThanh = new CheckBox { Text = "Đầy thùng về thành", Location = new Point(8, 188), AutoSize = true };
            _toolTip.SetToolTip(_cboxDayThungVeThanh, "Tự động dùng thổ linh phù / chạy về thành khi túi đồ đầy.");
            _cboxDayNgung = new CheckBox { Text = "Đầy - ngưng", Location = new Point(8, 214), AutoSize = true };
            _toolTip.SetToolTip(_cboxDayNgung, "Tạm ngưng đánh khi thùng đồ đầy trong số phút cài đặt.");
            _numDayNgungPhut = new NumericUpDown { Location = new Point(98, 212), Width = 40, Minimum = 1, Maximum = 60, Value = 1, BackColor = Color.FromArgb(215, 232, 248) };
            var lblPhut = new Label { Text = "phút", Location = new Point(142, 215), AutoSize = true };

            var grpVP = new GroupBox { Text = "Vật phẩm", Location = new Point(182, 8), Size = new Size(212, 290) };
            var btnMuaDo = new Button { Text = "+", Location = new Point(10, 22), Size = new Size(18, 18), FlatStyle = FlatStyle.Flat };
            var lblMua = new Label { Text = "Mua đồ", Location = new Point(32, 24), AutoSize = true };
            btnMuaDo.Click += (s, e) => MessageBox.Show("Mở shop NPC để tự động mua máu/mana/mồi pet theo cấu hình.", "Mua đồ");
            _toolTip.SetToolTip(btnMuaDo, "Mở rộng cài đặt tự mua vật phẩm (máu, mana, phù) khi về thành.");

            var btnDungItem = new Button { Text = "+", Location = new Point(10, 48), Size = new Size(18, 18), FlatStyle = FlatStyle.Flat };
            var lblDung = new Label { Text = "Dùng item theo thời gian", Location = new Point(32, 50), AutoSize = true };
            btnDungItem.Click += (s, e) => MessageBox.Show("Chọn vật phẩm (ví dụ x2 kinh nghiệm, đan dược) để tự dùng theo chu kỳ.", "Dùng item theo thời gian");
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
            btnDi.Click += (s, e) => { _cboxTNFullAuto.Checked = true; DeployLuaConfig(false); };
            var btnHuong = new Button { Text = "Hướng nào?", Location = new Point(58, 56), Size = new Size(82, 28), BackColor = Color.FromArgb(225, 245, 254), FlatStyle = FlatStyle.Flat };
            var btnDung = new Button { Text = "Dừng", Location = new Point(144, 56), Size = new Size(56, 28), BackColor = Color.OrangeRed, ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            btnDung.Click += (s, e) => { _cboxTNFullAuto.Checked = false; };
            var btnVe = new Button { Text = "VỀ", Location = new Point(204, 56), Size = new Size(46, 28), BackColor = Color.LightGreen, FlatStyle = FlatStyle.Flat };
            var btnXoa = new Button { Text = "Xóa dữ liệu", Location = new Point(254, 56), Size = new Size(82, 28), BackColor = Color.FromArgb(225, 245, 254), FlatStyle = FlatStyle.Flat };

            _rdioTNAutoChon = new RadioButton { Text = "Auto tự chọn món mua", Checked = true, Location = new Point(8, 126), AutoSize = true };
            _rdioTNChiDinh = new RadioButton { Text = "Mua theo chỉ định", Location = new Point(165, 126), AutoSize = true };

            var grpMinh = new GroupBox { Text = "Thành của mình", Location = new Point(6, 152), Size = new Size(186, 118), BackColor = Color.FromArgb(255, 224, 178) };
            _numHomeCity = new NumericUpDown { Location = new Point(112, 14), Width = 54, Maximum = 999, Value = 1 };
            _cboxTNMinhGiaCao = new CheckBox { Text = "Mua giá cao hơn", Location = new Point(8, 66), AutoSize = true };
            grpMinh.Controls.AddRange(new Control[] { _numHomeCity, _cboxTNMinhGiaCao });

            var grpBan = new GroupBox { Text = "Thành thông thường", Location = new Point(198, 152), Size = new Size(188, 118), BackColor = Color.FromArgb(255, 224, 178) };
            _numFriendCity = new NumericUpDown { Location = new Point(122, 14), Width = 54, Maximum = 999, Value = 2 };
            _cboxTNFriendGiaCao = new CheckBox { Text = "Mua giá cao hơn", Location = new Point(8, 66), AutoSize = true };
            grpBan.Controls.AddRange(new Control[] { _numFriendCity, _cboxTNFriendGiaCao });

            grpTN.Controls.AddRange(new Control[] {
                _cboxTNFullAuto, _cboxTNFixKetThanh, _cboxTNTuNhanPhieu, lblChay, _numTNLuot, lblLuot,
                btnDi, btnHuong, btnDung, btnVe, btnXoa, _rdioTNAutoChon, _rdioTNChiDinh, grpMinh, grpBan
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
            _cboxAutoChat = new CheckBox { Text = "Tự rao chat (180 giây)", Location = new Point(10, 3), AutoSize = true, Font = new Font("Tahoma", 8.25f, FontStyle.Bold) };
            p1.Controls.Add(_cboxAutoChat);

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

            tab.Controls.AddRange(new Control[] { p1, grpDead, lblDir, _txtGameDir, btnSync, btnToggle });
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
            _mem.ExecuteLua(code);
        }

        private bool EnsureUiHelpersLoaded()
        {
            if (!_mem.IsCoreInjected()) return false;
            if (_uiHelperBootstrapped) return true;

            string helperPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, @"..\lua\kl3d_ui_helpers.lua");
            if (!File.Exists(helperPath))
                helperPath = Path.Combine(_txtGameDir.Text.Trim(), @"BinRelease\AutoLua\kl3d_ui_helpers.lua");
            if (!File.Exists(helperPath))
                helperPath = @"D:\DevV2\Auto_Free\Auto_free_mk_123456\Auto\lua\kl3d_ui_helpers.lua";

            if (File.Exists(helperPath))
            {
                // Gửi thẳng mã nguồn Lua (không phụ thuộc dofile trong KL3DClient.exe)
                string luaCode = File.ReadAllText(helperPath, Encoding.UTF8);
                _mem.ExecuteLua(luaCode);
                string chk = _mem.QueryLua("__KL3D_OUT = (KL3DUI and 'OK') or 'FAIL'");
                _uiHelperBootstrapped = (chk == "OK");
                AppendLog(_uiHelperBootstrapped
                    ? "Đã nạp KL3DUI thành công vào game."
                    : "Cảnh báo: Không nhận được phản hồi QueryLua từ game (" + (chk ?? "null") + ").");
            }
            return _uiHelperBootstrapped;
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
            ExecSafeLua(string.Format("if ShowSystemInfo then ShowSystemInfo('[GAutoFree] {0}') end", msg.Replace("'", "")));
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
                ExecSafeLua(string.Format("if type(AutoRunToTarget)=='function' then pcall(AutoRunToTarget, {0}, {1}, GetSceneID and GetSceneID() or 0) end", tx, ty));
                AppendLog(string.Format("Đang chạy lên bãi ({0}, {1}) trong bản đồ hiện tại.", tx, ty));
            }
            else
            {
                ExecSafeLua(string.Format("if GAutoAdapter and GAutoAdapter.MoveTo then pcall(GAutoAdapter.MoveTo, {0}, {1}, {2}) elseif type(AutoRunToTarget)=='function' then pcall(AutoRunToTarget, {0}, {1}, {2}) end", tx, ty, targetMap));
                AppendLog(string.Format("Đang di chuyển tới Map {0} ({1}, {2}).", targetMap, tx, ty));
            }
        }

        private void TriggerManualHeal()
        {
            if (!EnsureUiHelpersLoaded()) return;
            int hpT = _numHP.Value > 0 ? (int)_numHP.Value : 99;
            int mpT = _numMP.Value > 0 ? (int)_numMP.Value : 99;
            int petT = _numPetHP.Value > 0 ? (int)_numPetHP.Value : 99;
            string used = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoEat then pcall(KL3DUI.AutoEat, {0}, {1}, {2}, {3}) end", hpT, mpT, petT, _tickCount + 100));
            if (string.IsNullOrEmpty(used))
            {
                string bag = _mem.QueryLua("if KL3DUI and KL3DUI.DebugBagSummary then pcall(KL3DUI.DebugBagSummary) end");
                AppendLog("Chưa thấy thuốc hồi phục phù hợp. Túi đồ: " + (string.IsNullOrEmpty(bag) ? "(trống)" : bag));
            }
            else
            {
                AppendLog("Đã dùng hồi phục: " + used);
            }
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
            string safeCsv = _discardList.Replace("'", "");
            string res = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.DiscardItems then pcall(KL3DUI.DiscardItems, '{0}', {1}, {2}) end",
                safeCsv, _cboxHuyDoDom.Checked ? "true" : "false", _cboxGiuVK.Checked ? "true" : "false"));
            AppendLog("Hủy vật phẩm hoàn tất (đã hủy: " + (string.IsNullOrEmpty(res) ? "0" : res) + " món).");
        }

        private void Timer_Tick(object sender, EventArgs e)
        {
            if (!_mem.TryAutoAttach())
            {
                _lblStatus.Text = string.IsNullOrEmpty(_mem.LastErrorMessage)
                    ? "Vị trí: Chưa tìm thấy KL3DClient.exe (WuXiaShiJie WndClass)"
                    : _mem.LastErrorMessage;
                _lvChars.Items.Clear();
                _lvChars.Columns[0].Text = "Tên nhân vật (0)";
                _luaBootstrapped = false;
                _uiHelperBootstrapped = false;
                return;
            }

            var snap = _mem.ReadPlayerSnapshot();
            string charName = snap.PlayerMySelfPtr == IntPtr.Zero
                ? "(Chọn NV)"
                : (string.IsNullOrEmpty(snap.Name) ? "(Đang đọc)" : snap.Name);
            float hpPct = snap.TargetHPPercent <= 1.0f ? snap.TargetHPPercent * 100.0f : snap.TargetHPPercent;
            bool isAutoEnabled = _lvChars.Items.Count == 0 ? true : _lvChars.Items[0].Checked;

            string modeText = _cboxTNFullAuto.Checked ? "T.Nhân"
                : (_cboxTrongTrot.Checked || _cboxKhoangDuoc.Checked) ? "K.N.Sống"
                : (_cboxAcTac.Checked || _cboxAcBa.Checked) ? "AT/AB"
                : (_cboxDanhQuai.Checked ? "Train" : "Tự do");

            string stateText;
            if (snap.PlayerMySelfPtr == IntPtr.Zero)
                stateText = "Login";
            else if (!isAutoEnabled)
                stateText = "Tạm dừng";
            else if (_cboxDanhQuai.Checked)
                stateText = "Đánh quái";
            else if (_cboxTNFullAuto.Checked || _cboxTrongTrot.Checked || _cboxKhoangDuoc.Checked || _cboxAcTac.Checked || _cboxAcBa.Checked)
                stateText = "Đang chạy";
            else
                stateText = "Đứng yên";

            _lvChars.Columns[0].Text = snap.PlayerMySelfPtr != IntPtr.Zero ? "Tên nhân vật (1)" : "Tên nhân vật (0)";
            _lblStatus.Text = string.IsNullOrEmpty(_lastSceneName)
                ? string.Format("Vị trí: PID={0} | Base=0x{1:X8} | {2}ms", snap.ProcessId, snap.BaseAddress.ToInt32(), _timer.Interval)
                : string.Format("Vị trí: {0} ({1}, {2}) | PID={3}", _lastSceneName, _lastPosX, _lastPosY, snap.ProcessId);

            if (_lvChars.Items.Count == 0)
            {
                _suppressPauseLog = true;
                var item = new ListViewItem(charName) { Checked = true };
                item.SubItems.Add(string.Format("{0:0}%", hpPct));
                item.SubItems.Add(_mpPct + "%");
                item.SubItems.Add(_petHpText);
                item.SubItems.Add(modeText);
                item.SubItems.Add(stateText);
                item.SubItems.Add(_gameHidden ? "Có" : "Không");
                _lvChars.Items.Add(item);
                _suppressPauseLog = false;
                AppendLog("Đã gắn kết nhân vật: " + charName + " (PID=" + snap.ProcessId + ")");
            }
            else
            {
                var item = _lvChars.Items[0];
                string hpStr = string.Format("{0:0}%", hpPct);
                string mpStr = _mpPct + "%";
                string hideStr = _gameHidden ? "Có" : "Không";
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

            // Đọc trạng thái thực tế MP, Pet, Map, Tọa độ định kỳ (~900ms)
            if (_tickCount % 5 == 1)
                PollGameStatus();

            // Chuẩn GAutoFree (_isAIEnabled): Bỏ tích ô vuông -> Tạm dừng, mọi option không thực hiện
            if (!isAutoEnabled) return;

            // Tự ăn máu / mana / máu pet theo mốc người dùng điền
            if ((_numHP.Value > 0 || _numMP.Value > 0 || _numPetHP.Value > 0) && (_tickCount % 3 == 0) && EnsureUiHelpersLoaded())
            {
                string used = _mem.QueryLua(string.Format("if KL3DUI and KL3DUI.AutoEat then pcall(KL3DUI.AutoEat, {0}, {1}, {2}, {3}) end",
                    (int)_numHP.Value, (int)_numMP.Value, (int)_numPetHP.Value, _tickCount));
                if (!string.IsNullOrEmpty(used))
                    AppendLog("Tự hồi phục: " + used);
            }

            // Tự xuất Pet theo lựa chọn (mặc định Index 0 = Không xuất)
            int targetPet = GetSelectedPetIndex(_cboXuatPet);
            if (targetPet >= 0 && (_tickCount % 10 == 0) && EnsureUiHelpersLoaded())
            {
                _mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.EnsurePet then pcall(KL3DUI.EnsurePet, {0}) end", targetPet));
            }

            // Chăm sóc Pet: Cộng Sinh (C.Sinh), Huyết Tế (H.Tế), Tự AOE
            if ((_cboxCongSinh.Checked || _cboxHuyetTe.Checked || _cboxTuAOE.Checked) && (_tickCount % 5 == 0) && EnsureUiHelpersLoaded())
            {
                _mem.ExecuteLua(string.Format(
                    "if KL3DUI and KL3DUI.RunPetCare then pcall(KL3DUI.RunPetCare, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}) end",
                    _cboxCongSinh.Checked ? "true" : "false", GetSelectedPetIndex(_cboPetCS),
                    _cboxHuyetTe.Checked ? "true" : "false", GetSelectedPetIndex(_cboPetHT),
                    _cboxTuAOE.Checked ? "true" : "false", targetPet,
                    (int)_numHP.Value, (int)_numMP.Value, _tickCount));
            }

            // Buff Nga My (Thanh Tâm / Phật Quang Phổ Chiếu / Party / Pet)
            if (_cboxNMBuff.Checked && (_tickCount % 4 == 0) && EnsureUiHelpersLoaded())
            {
                _mem.ExecuteLua(string.Format(
                    "if KL3DUI and KL3DUI.RunNgaMyBuff then pcall(KL3DUI.RunNgaMyBuff, {0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}) end",
                    _cboxNMChonMucTieu.Checked ? "true" : "false", (int)_numNMPhamVi.Value,
                    _cboxNMBanThan.Checked ? "true" : "false", (int)_numNMBanThan.Value,
                    (int)_numNMParty.Value,
                    _cboxNMPet.Checked ? "true" : "false", (int)_numNMPet.Value,
                    _cboxNMPQuang.Checked ? "true" : "false", (int)_numNMPQuangSec.Value,
                    _tickCount));
            }

            // Tự nhặt bọc & hủy vật phẩm theo danh sách
            if (_cboxTuNhatVatPham.Checked && (_tickCount % 6 == 0) && EnsureUiHelpersLoaded())
            {
                _mem.ExecuteLua("if KL3DUI and KL3DUI.AutoLoot then pcall(KL3DUI.AutoLoot, 0) end");
            }
            if ((_cboxHuyVatPham.Checked || _cboxHuyDoDom.Checked) && (_tickCount % 25 == 0) && EnsureUiHelpersLoaded())
            {
                _mem.ExecuteLua(string.Format("if KL3DUI and KL3DUI.DiscardItems then pcall(KL3DUI.DiscardItems, '{0}', {1}, {2}) end",
                    _discardList.Replace("'", ""), _cboxHuyDoDom.Checked ? "true" : "false", _cboxGiuVK.Checked ? "true" : "false"));
            }

            // Chỉ nạp AutoLua khi bật Thương Nhân / Kỹ năng sống / Ác Tặc / Ác Bá (tránh nạp file lớn gây crash)
            bool needAutoLua = _cboxTNFullAuto.Checked || _cboxTrongTrot.Checked || _cboxKhoangDuoc.Checked || _cboxAcTac.Checked || _cboxAcBa.Checked;
            if (needAutoLua && !_luaBootstrapped)
            {
                string autoLuaDir = Path.Combine(_txtGameDir.Text.Trim(), @"BinRelease\AutoLua").Replace("\\", "/");
                if (Directory.Exists(autoLuaDir))
                {
                    _mem.ExecuteLua(string.Format(
                        "pcall(dofile, '{0}/gauto_adapter.lua'); " +
                        "pcall(dofile, '{0}/modules/mod_thuong_nhan.lua'); " +
                        "pcall(dofile, '{0}/modules/mod_ky_nang_song.lua'); " +
                        "pcall(dofile, '{0}/modules/mod_ac_tac_ac_ba.lua'); " +
                        "pcall(dofile, '{0}/kl3d_auto_main.lua'); " +
                        "pcall(dofile, '{0}/auto_config.lua'); " +
                        "if KL3DAuto then pcall(KL3DAuto.Init) end", autoLuaDir));
                }
                _luaBootstrapped = true;
            }

            // 1. Đánh quái & Xoay vòng chiêu thức F1..F10
            if (_cboxDanhQuai.Checked)
            {
                if (_tickCount % 15 == 1)
                {
                    _mem.ExecuteLua("if type(AutoHit)=='function' then pcall(AutoHit, 1) end");
                }
                int ticksPerCast = Math.Max(1, (int)_numSkillDelay.Value / _timer.Interval);
                if (_cboxSkillOnOff.Checked && (_tickCount % ticksPerCast == 0))
                {
                    int slot = GetNextCheckedFSlot();
                    if (slot > 0)
                    {
                        _mem.ExecuteLua(string.Format(
                            "pcall(function() local i={0}; " +
                            "if type(MainMenuBar_Clicked)=='function' then MainMenuBar_Clicked(i) " +
                            "elseif type(EnumAction)=='function' then local a=EnumAction(i-1,'skill'); if a and type(a.DoAction)=='function' then a:DoAction() end end end)", slot));
                    }
                }
            }
            else if (needAutoLua && (_tickCount % 30 == 0))
            {
                _mem.ExecuteLua("if KL3DAuto and KL3DAuto.Step then pcall(KL3DAuto.Step) end");
            }

            // 2. Theo sau (an toàn)
            if (_cboxTheoSau.Checked && _rdioTheoTen.Checked && !string.IsNullOrEmpty(_txtFollowName.Text.Trim()) && (_tickCount % 10 == 0))
            {
                _mem.ExecuteLua(string.Format("if type(SetAutoRunTargetNPCName)=='function' then pcall(SetAutoRunTargetNPCName, '{0}') end", _txtFollowName.Text.Trim().Replace("'", "")));
            }

            // 3. Tự đồng ý chuyển cảnh / xác nhận
            if (_mAutoConfirmScene.Checked && (_tickCount % 12 == 0))
            {
                _mem.ExecuteLua("if type(DoConfirm)=='function' then pcall(DoConfirm) end");
            }
        }

        private int GetNextCheckedFSlot()
        {
            for (int step = 0; step < 10; step++)
            {
                int idx = (_skillCursor + step) % 10;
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
                string srcLua = Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, @"..\lua"));
                if (!Directory.Exists(srcLua))
                    srcLua = Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, @"..\..\..\lua"));
                if (!Directory.Exists(srcLua))
                    srcLua = @"D:\DevV2\Auto_Free\Auto_free_mk_123456\Auto\lua";

                string targetDir = Path.Combine(_txtGameDir.Text.Trim(), @"BinRelease\AutoLua");
                CopyDirectory(srcLua, targetDir);

                string knsMode = _cboxTrongTrot.Checked ? "TRONG_TROT" : "KHAI_KHOANG";
                bool knsEnabled = _cboxTrongTrot.Checked || _cboxKhoangDuoc.Checked;

                string cfg = string.Format(
                    "-- Tự động sinh bởi GAutoFree - Kiem Long 3D\r\n" +
                    "if ModThuongNhan then\r\n" +
                    "  ModThuongNhan.Config.Enabled = {0}\r\n" +
                    "  ModThuongNhan.Config.HomeCityMapId = {1}\r\n" +
                    "  ModThuongNhan.Config.FriendCityMapId = {2}\r\n" +
                    "end\r\n" +
                    "if ModKyNangSong then\r\n" +
                    "  ModKyNangSong.Config.Enabled = {3}\r\n" +
                    "  ModKyNangSong.Config.Mode = \"{4}\"\r\n" +
                    "end\r\n" +
                    "if ModAcTacAcBa then\r\n" +
                    "  ModAcTacAcBa.Config.EnabledAcTac = {5}\r\n" +
                    "  ModAcTacAcBa.Config.EnabledAcBa = {6}\r\n" +
                    "end\r\n",
                    _cboxTNFullAuto.Checked ? "true" : "false",
                    (int)_numHomeCity.Value,
                    (int)_numFriendCity.Value,
                    knsEnabled ? "true" : "false",
                    knsMode,
                    _cboxAcTac.Checked ? "true" : "false",
                    _cboxAcBa.Checked ? "true" : "false");

                File.WriteAllText(Path.Combine(targetDir, "auto_config.lua"), cfg, Encoding.UTF8);
                _luaBootstrapped = false;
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
